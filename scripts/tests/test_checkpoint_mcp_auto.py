"""No tests use the user's Startup folder or start a real Blender."""
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import Mock, patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from checkpoint_manager.blender_bridge import BlenderBridge, BridgeConfig
from checkpoint_manager.mcp_auto import AutoConnect, Recovery
from checkpoint_manager.web_ui import valid_action
from checkpoint_manager.blender_views import BlenderViewLauncher


class LoginTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.state = Path(temp.name)
        self.auto = AutoConnect(self.state, self.state / 'Test startup')
        self.b = Mock(config=BridgeConfig())
        self.b._port_open.return_value = False
        self.b._listener_open.return_value = False
        self.running = Mock(return_value=False)
        self.worker = Recovery(self.b, self.running)

    def test_web_accepts_boolean_only(self):
        for value in [True, False]:
            self.assertTrue(valid_action(dict(action='mcp-auto', enabled=value)))
        for value in ['true', 0, {}, 1]:
            self.assertFalse(valid_action(dict(action='mcp-auto', enabled=value)))
        self.assertFalse(valid_action(dict(action='mcp-auto', enabled=True, path='other')))

    @unittest.skipUnless(os.name == 'nt', 'Windows sign-in')
    def test_login_switch_roundtrip(self):
        self.assertFalse(self.auto.enabled)
        with patch.object(self.auto, 'launch') as launch:
            self.auto.configure(True)
            self.assertTrue(self.auto.enabled)
            launch.assert_called_once()
            self.auto.configure(False)
            self.assertFalse(self.auto.enabled)
            self.auto.configure(False)

    def test_healthy_does_not_duplicate_anything(self):
        self.b._port_open.return_value = self.b._listener_open.return_value = True
        self.b.probe.return_value.connected = True
        for i in range(12):
            self.worker.tick(i * 3)
        self.b.start_setup.assert_not_called()
        self.b.start.assert_not_called()
        self.b.probe.assert_called_once()

    def test_missing_bridge_starts_minimized_after_grace_and_backs_off(self):
        self.worker.tick(0)
        self.b.start_setup.assert_not_called()
        for tick in (3, 6, 9):
            self.worker.tick(tick)
        self.b.start_setup.assert_called_once_with(minimized=True)
        self.worker.tick(12)
        self.worker.tick(22)
        self.assertEqual(self.b.start_setup.call_count, 2)

    def test_preserve_foreign_or_busy_blender(self):
        self.running.return_value = True
        self.b._port_open.return_value = True
        for tick in (0, 3, 36):
            self.worker.tick(tick)
        self.b.start.assert_not_called()
        self.b.start_setup.assert_not_called()

    def test_server_loss_recovers_without_touching_blender(self):
        self.b._listener_open.return_value = True
        self.b._port_open.return_value = True
        self.b.probe.return_value.connected = True
        self.worker.tick(0)
        self.b._port_open.return_value = False
        self.worker.tick(3)
        self.worker.tick(6)
        self.b.start.assert_called_once_with(quiet=True)
        self.b.start_setup.assert_not_called()

    def test_busy_does_not_force_reconnect(self):
        self.b._listener_open.return_value = self.b._port_open.return_value = True
        self.b.probe.return_value.connected = False
        for t in (0, 3, 6):
            self.worker.tick(t)
        self.b.start.assert_not_called()
        self.b.start_setup.assert_not_called()

    def test_automatic_view_uses_existing_bootstrap(self):
        folder = self.state / 'Blender BackUp/Skin'
        folder.mkdir(parents=True)
        (folder / 'Skin.blend').touch()
        exe = self.state / 'blender.exe'
        exe.touch()
        launcher = BlenderViewLauncher(self.state, blender_exe=exe, project_root=self.state / 'project')
        launcher.auto_connect = True
        with patch('subprocess.Popen') as launch:
            launcher.open('skin')
            args = launch.call_args.args[0]
            self.assertEqual(args[-3:], [str(folder / 'Skin.blend'), '--python',
                                          str(self.state / 'project/scripts/start_blender_mcp.py')])
            self.assertEqual(launch.call_args.kwargs['env']['DEVDOCK_VIEW'], str(self.state))

    def test_target_name_and_dirty_indicator(self):
        bridge = BlenderBridge(self.state)
        bridge.describe_session = True
        record = dict(status='ok', result=dict(gaf_manager_probe=True, pid=38, file='folder/Skin.blend', dirty=True))
        with patch.object(bridge, '_http', return_value=dict(structuredContent=record)):
            self.assertTrue(bridge._end_to_end())
            self.assertEqual(bridge.target, 'Skin.blend * · PID 38')
