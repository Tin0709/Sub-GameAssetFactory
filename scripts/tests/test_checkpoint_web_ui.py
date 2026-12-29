"""Exercise the local UI transport without starting Chromium or touching Git."""
from contextlib import closing
import http.client
import json
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from checkpoint_manager.web_ui import LocalUI


class LocalUITests(unittest.TestCase):
    def setUp(self):
        self.ui = LocalUI()
        self.addCleanup(self.ui.close)
        self.ui.publish({'ready': True})

    def request(self, method, path, headers=None, payload=None):
        with closing(http.client.HTTPConnection('127.0.0.1', self.ui.port, timeout=3)) as client:
            client.request(method, path, body=json.dumps(payload) if payload else None, headers=headers or {})
            response = client.getresponse()
            return response.status, response.read()

    def test_state_requires_session_token_and_local_host(self):
        self.assertEqual(self.request('GET', '/state')[0], 403)
        headers = {'X-Checkpoint-Token': self.ui.token}
        self.assertEqual(self.request('GET', '/state', headers), (200, b'{"ready": true}'))
        self.assertEqual(self.request('GET', '/state', dict(headers, Host='example.com'))[0], 403)

    def test_actions_reject_cross_origin_and_arbitrary_commands(self):
        headers = {'X-Checkpoint-Token': self.ui.token, 'Content-Type': 'application/json'}
        payload = {'action': 'godot'}
        self.assertEqual(self.request('POST', '/action', dict(headers, Origin='https://example.com'), payload)[0], 403)
        self.assertTrue(self.ui.actions.empty())
        headers['Origin'] = self.ui.origin
        self.assertEqual(self.request('POST', '/action', headers, {'action': 'exec', 'command': 'example'})[0], 400)
        for action in ('repo-refresh', 'changes', 'push', 'commit'):
            self.assertEqual(self.request('POST', '/action', headers, {'action': action, 'repo': 'MD2 Research'})[0], 400)
        self.assertEqual(self.request('POST', '/action', headers, payload)[0], 202)
        self.assertEqual(self.ui.actions.get_nowait(), payload)
        for action in ('mechanic-lab', 'the-creek', 'building-lab', 'evergreen-lab', 'art-direction-lab', 'art-direction-v3', 'art-direction-v2', 'wilderness', 'first-morning', 'architecture', 'creek-cp13', 'creek-cp14', 'eastgate', 'greyford-v2', 'greyford-lab'):
            payload = {'action': action}
            self.assertEqual(self.request('POST', '/action', headers, payload)[0], 202)
            self.assertEqual(self.ui.actions.get_nowait(), payload)
        for action in ('copy-godot', 'copy-mechanic-lab', 'copy-the-creek', 'copy-building-lab', 'copy-evergreen-lab', 'copy-art-direction-lab', 'copy-art-direction-v3', 'copy-art-direction-v2', 'copy-wilderness', 'copy-first-morning', 'copy-architecture', 'copy-creek-cp13', 'copy-creek-cp14', 'copy-eastgate', 'copy-greyford-v2', 'copy-greyford-lab'):
            payload = {'action': action}
            self.assertEqual(self.request('POST', '/action', headers, dict(payload, path='ignored'))[0], 400)
            self.assertEqual(self.request('POST', '/action', headers, payload)[0], 202)
            self.assertEqual(self.ui.actions.get_nowait(), payload)

    def test_local_library_shortcuts_route_open_and_copy(self):
        headers = {'X-Checkpoint-Token': self.ui.token, 'Content-Type': 'application/json',
                   'Origin': self.ui.origin}
        status, html = self.request('GET', '/')
        self.assertEqual(status, 200)
        status, script = self.request('GET', '/app.js')
        self.assertEqual(status, 200)
        for label, key in (('Zombies', 'zombies'), ('Building', 'building'), ('Player Asset', 'player_asset')):
            self.assertIn(f"'{label}': '{key}'".encode(), script)
            for action in ('shortcut', 'copy-shortcut'):
                with self.subTest(view=key, action=action):
                    self.assertIn(f'data-action="{action}" data-name="{label}"'.encode(), html)
                    payload = {'action': action, 'view': key}
                    self.assertEqual(self.request('POST', '/action', headers, payload)[0], 202)
                    self.assertEqual(self.ui.actions.get_nowait(), payload)

    def test_godot_and_architecture_shortcuts_outside_collapsed_labs(self):
        status, html = self.request('GET', '/')
        self.assertEqual(status, 200)
        godot = html.decode().split('<article class="launch-card godot">', 1)[1].split('</article>', 1)[0]
        self.assertEqual(godot.count('data-action='), 4)
        for key in ('mechanic-lab', 'godot'):
            self.assertIn(f'data-action="{key}"', godot)
            self.assertIn(f'data-action="copy-{key}"', godot)
        panel = html.decode().split('aria-labelledby="architecture-title">', 1)[1].split('</section>', 1)[0]
        featured, other = panel.split('<details class="other-labs">')
        self.assertIn('data-action="architecture"', featured)
        self.assertIn('data-action="copy-architecture"', featured)
        self.assertIn('data-action="creek-cp13"', featured)
        self.assertIn('data-action="copy-creek-cp13"', featured)
        self.assertIn('data-action="creek-cp14"', featured)
        self.assertIn('data-action="copy-creek-cp14"', featured)
        self.assertIn('Mở The Creek CP14', featured)
        self.assertEqual(featured.count('data-action='), 6)
        folded = other.split('</details>')[0]
        labs = ('map-and-gameplay', 'evergreen-lab', 'building-lab', 'the-creek', 'art-direction-lab', 'art-direction-v2',
                'art-direction-v3', 'wilderness', 'eastgate', 'greyford-v2', 'greyford-lab')
        self.assertIn(f'{len(labs)} lab khác</summary>', folded)
        self.assertEqual(folded.count('class="shortcut-item"'), len(labs))
        for key in labs:
            for action in (key, 'copy-' + key):
                self.assertIn(f'data-action="{action}"', folded)
                self.assertEqual(html.count(f'data-action="{action}"'.encode()), 1)

    def test_assets_do_not_include_the_session_token(self):
        status, body = self.request('GET', '/')
        self.assertEqual(status, 200)
        self.assertIn(b'<title>DevDock</title>', body)
        self.assertIn(b'data-action="mechanic-lab"', body)
        self.assertIn(b'data-action="copy-mechanic-lab"', body)
        self.assertIn(b'data-action="copy-godot"', body)
        self.assertIn(b'data-action="the-creek"', body)
        self.assertIn(b'data-action="copy-the-creek"', body)
        self.assertIn(b'data-action="evergreen-lab"', body)
        self.assertIn(b'data-action="art-direction-lab"', body)
        self.assertIn(b'data-action="art-direction-v3"', body)
        self.assertIn(b'data-action="art-direction-v2"', body)
        self.assertIn(b'data-action="wilderness"', body)
        self.assertIn(b'data-action="architecture"', body)
        self.assertIn(b'data-action="copy-architecture"', body)
        self.assertIn(b'data-action="eastgate"', body)
        self.assertIn(b'data-action="greyford-v2"', body)
        self.assertIn(b'data-action="greyford-lab"', body)
        self.assertIn(b'data-action="copy-evergreen-lab"', body)
        self.assertIn(b'data-action="copy-art-direction-lab"', body)
        self.assertIn(b'data-action="copy-art-direction-v3"', body)
        self.assertIn(b'data-action="copy-art-direction-v2"', body)
        self.assertIn(b'data-action="copy-wilderness"', body)
        self.assertIn(b'data-action="copy-eastgate"', body)
        self.assertIn(b'data-action="copy-greyford-v2"', body)
        self.assertIn(b'data-action="copy-greyford-lab"', body)
        self.assertIn(b'data-action="building-lab"', body)
        self.assertIn(b'data-action="copy-building-lab"', body)
        self.assertNotIn(b'data-repo="md2"', body)
        self.assertIn(b'data-name="Animation MD2"', body)
        self.assertNotIn(self.ui.token.encode(), body)
        status, icon = self.request('GET', '/devdock.ico')
        self.assertEqual(status, 200)
        self.assertTrue(icon.startswith(b'\x00\x00\x01\x00'))
        self.assertEqual(self.request('GET', '/../../desktop.py')[0], 404)
