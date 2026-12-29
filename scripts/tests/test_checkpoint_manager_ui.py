"""Run the desktop controller against two disposable repositories."""
from dataclasses import replace
from pathlib import Path
import gc
import os
import subprocess
import sys
import tempfile
import threading
import time
import tkinter as tk
import unittest
import uuid
import weakref
from unittest.mock import Mock, patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from checkpoint_manager.core import GAF_REMOTE, GitRepository, RepoConfig
from checkpoint_manager.blender_bridge import BlenderBridge, BridgeConfig
from checkpoint_manager.web_ui import WebWindow
try:
    from checkpoint_manager.desktop import CheckpointApp, SingleInstance, default_configs
except ImportError:
    CheckpointApp = None


class DesktopTests(unittest.TestCase):
    def setUp(self):
        self.assertIsNotNone(CheckpointApp, 'Desktop app is not implemented')
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.base = Path(self.temp.name)
        self.configs = []
        for name in ['One', 'Two']:
            path = self.base / name
            path.mkdir()
            for args in [('init', '-q', '-b', 'test'), ('config', 'user.name', 'UI Test'), ('config', 'user.email', 'ui@example.invalid'), ('config', 'commit.gpgsign', 'false'), ('config', 'core.hooksPath', str(self.base / 'no-hooks'))]:
                subprocess.run(['git', '-C', str(path), *args], check=True, capture_output=True)
            (path / 'work.txt').write_text('initial')
            for args in [('add', 'work.txt'), ('commit', '-qm', 'initial')]:
                subprocess.run(['git', '-C', str(path), *args], check=True, capture_output=True)
            self.configs.append(RepoConfig(name, path, ''))
        self.now = 0.0
        self.open_app()
        self.addCleanup(self.cleanup_root)
        self.wait_idle()

    def open_app(self, start_auto=False):
        try:
            self.root = tk.Tk()
        except tk.TclError as error:
            self.skipTest(str(error))
        self.root.withdraw()
        bridge = BlenderBridge(self.base / 'state', BridgeConfig(http_port=0, addon_port=0, timeout=.03))
        self.app = CheckpointApp(self.root, self.configs, self.base / 'state', clock=lambda: self.now, bridge=bridge, start_auto=start_auto)

    def cleanup_root(self):
        if not self.app.closed:
            self.app.pause_all()
            self.wait_idle()
            self.app.close()
        # The injected clock closes over this unittest case. Break that cycle
        # and collect destroyed Tk objects here on the main thread, rather than
        # letting a later Git worker trigger their Tcl destructors.
        self.app.clock = time.monotonic
        self.app = None
        self.root = None
        gc.collect()

    def wait_idle(self):
        deadline = time.monotonic() + 20
        while self.app.busy and time.monotonic() < deadline:
            self.root.update()
            time.sleep(0.01)
        self.root.update()
        self.assertFalse(self.app.busy, 'Desktop worker did not finish')

    def count(self, index):
        return int(subprocess.check_output(['git', '-C', str(self.configs[index].path), 'rev-list', '--count', 'HEAD']))

    def test_push_toggle_drives_auto_cycle_and_network_failure_preserves_checkpoint(self):
        app = self.app
        app.resume_all()
        repo = app.repositories[0]
        app.configs = [RepoConfig('GameAssetFactory', self.configs[0].path, GAF_REMOTE, skip_lfs_in_auto=True),
                       RepoConfig('GameAssetFactory-CP13', self.configs[1].path, GAF_REMOTE,
                                  skip_lfs_in_auto=True, linked=True)]
        ui = WebWindow.__new__(WebWindow)
        ui.app = app
        flags, anchors = [True, False], [s.identity for s in app.snapshots]
        with patch.object(repo, 'due_for_push', return_value=True), patch.object(
                repo, 'push', side_effect=RuntimeError('offline')) as send:
            app._cycle([0], flags, anchors, app.auto_permits)
            send.assert_not_called()
            ui._dispatch({'action': 'push-50', 'repo': 'GameAssetFactory', 'enabled': True})
            self.assertTrue(app.push_permits[0].is_set())
            row = app._cycle([0], flags, anchors, app.auto_permits)[0]
            self.assertFalse(row[3])
            self.assertIn('offline', row[-1])
            app._cycle([0], flags, anchors, app.auto_permits)
            send.assert_called_once()
            self.assertFalse(app.push_permits[1].is_set())
            ui._dispatch({'action': 'push-50', 'repo': 'GameAssetFactory-CP13', 'enabled': True})
            self.assertTrue(app.push_permits[1].is_set())
            self.assertGreater(app.push_retry[0], 0)
            self.assertEqual(app.push_retry[1], 0)
            ui._dispatch({'action': 'push-50', 'repo': 'GameAssetFactory', 'enabled': False})
            self.assertFalse(app.push_permits[0].is_set())
            self.assertTrue(app.push_permits[1].is_set())
            self.assertIs(app.settings['cp13_push_50'], True)
            self.assertIs(app.settings['gaf_push_50'], False)
            self.assertTrue(app.auto_permits[0].is_set())

    def test_paused_repository_can_be_refreshed_without_committing(self):
        (self.configs[0].path / 'work.txt').write_text('pending')
        self.now = 10
        self.app.tick()
        self.wait_idle()
        self.assertEqual(self.count(0), 1)
        self.assertTrue(all(not var.get() for var in self.app.auto_vars))
        self.assertEqual(self.app.uncommitted_vars[0].get(), 'Chưa commit: 1 file')
        self.app.refresh_repository(0)
        self.wait_idle()
        self.assertEqual(self.count(0), 1)
        self.assertEqual(self.app.uncommitted_vars[0].get(), 'Chưa commit: 1 file')

    def test_timer_reads_paused_repository_without_writing_and_uses_start_time(self):
        self.app.resume_repositories(('One',))
        paused = self.app.repositories[1]
        with patch.object(paused, 'scan', wraps=paused.scan) as scan, patch.object(paused, 'checkpoint') as write:
            self.now = 10
            self.app.tick()
            self.assertTrue(self.app.busy)
            self.now = 12
            self.wait_idle()
            scan.assert_called_once()
            write.assert_not_called()
            self.assertEqual(self.app.remaining(), 8)

    def test_lock_retries_only_affected_repo_and_merge_blocks_it(self):
        repo = self.configs[0].path
        self.app.resume_all()
        lock = repo / '.git/index.lock'
        lock.touch()
        (repo / 'work.txt').write_text('waiting')
        (self.configs[1].path / 'work.txt').write_text('ready')
        self.now = 10
        self.app.tick()
        self.wait_idle()
        self.assertTrue(self.app.auto_vars[0].get())
        self.assertTrue(lock.exists())
        self.assertEqual(self.app.remaining(), 2)
        self.assertEqual([self.count(0), self.count(1)], [1, 2])
        lock.unlink()
        self.now = 12
        self.app.tick()
        self.wait_idle()
        self.assertEqual(self.count(0), 2)
        (repo / '.git/MERGE_HEAD').write_text(self.app.snapshots[0].head + '\n')
        self.now = 20
        self.app.tick()
        self.wait_idle()
        self.assertEqual([v.get() for v in self.app.auto_vars], [False, True])
        self.assertIn('MERGE_HEAD', self.app.blocked[0])

    def test_restart_restores_opt_in_but_external_head_needs_review(self):
        self.app.resume_repositories(('One',))
        self.app.interval_var.set('16')
        self.app.apply_interval()
        self.app.close()
        self.cleanup_root()
        self.open_app()
        self.wait_idle()
        self.assertEqual([v.get() for v in self.app.auto_vars], [True, False])
        self.assertEqual(self.app.schedule.interval, 16)
        self.app.close()
        self.cleanup_root()
        subprocess.run(['git', '-C', str(self.configs[0].path), 'commit', '--allow-empty', '-qm', 'external'], check=True)
        self.open_app()
        self.wait_idle()
        self.assertFalse(self.app.auto_vars[0].get())
        self.assertIn('HEAD', self.app.blocked[0])

    def test_failure_clears_old_counts_and_never_rearms(self):
        self.app.resume_all()
        with patch.object(self.app.repositories[0], 'scan', side_effect=OSError('read failed')):
            self.now = 10
            self.app.tick()
            self.wait_idle()
        self.assertIsNone(self.app.snapshots[0])
        self.assertEqual(self.app.uncommitted_vars[0].get(), '—')
        self.now = 20
        self.app.tick()
        self.wait_idle()
        self.assertIsNotNone(self.app.snapshots[0])
        self.assertFalse(self.app.auto_vars[0].get())
        self.assertTrue(self.app.auto_vars[1].get())

    def test_timer_leaves_confirmation_open_without_starting_scan(self):
        self.app.resume_all()
        self.app.dialog.show_confirm('Push', 'Confirm Push?', lambda: None)
        self.now = 10
        self.app.tick()
        self.assertTrue(self.app.dialog.active)
        self.assertFalse(self.app.busy)

    def test_enabled_timer_commits_on_next_ten_second_tick(self):
        self.app.resume_all()
        (self.configs[0].path / 'work.txt').write_text('checkpoint')
        self.now = 9.99
        self.app.tick()
        self.wait_idle()
        self.assertEqual(self.count(0), 1)
        self.now = 10
        self.app.tick()
        self.wait_idle()
        self.assertEqual(self.count(0), 2)
        self.assertEqual(self.count(1), 1)
        self.app.pause_all()
        (self.configs[0].path / 'work.txt').write_text('after pause')
        self.now = 20
        self.app.tick()
        self.wait_idle()
        self.assertEqual(self.count(0), 2)

    def test_explicit_auto_launch_waits_for_scan_then_uses_ten_second_timer(self):
        self.cleanup_root()
        self.open_app(start_auto=True)
        self.assertTrue(all(not value.get() for value in self.app.auto_vars))
        self.wait_idle()
        self.assertTrue(all(value.get() for value in self.app.auto_vars))
        (self.configs[0].path / 'work.txt').write_text('new automatic checkpoint')
        self.assertEqual(self.count(0), 1)
        self.now = 10
        self.app.tick()
        self.wait_idle()
        self.assertEqual(self.count(0), 2)

    def test_gameassetfactory_timer_leaves_lfs_assets_and_imports_for_manual_commit(self):
        self.cleanup_root()
        repo = self.configs[0].path
        self.configs[0] = replace(default_configs(repo)[0], path=repo)
        for args in [
            ('config', 'filter.lfs.process', ''),
            ('config', 'filter.lfs.clean', 'cat'),
            ('config', 'filter.lfs.required', 'false'),
        ]:
            subprocess.run(['git', '-C', str(repo), *args], check=True, capture_output=True)
        assets = repo / 'assets'
        assets.mkdir()
        attributes = assets / '.gitattributes'
        attributes.write_text('*.custom filter=lfs diff=lfs merge=lfs -text\n')
        subprocess.run(['git', '-C', str(repo), 'add', 'assets/.gitattributes'], check=True, capture_output=True)
        subprocess.run(['git', '-C', str(repo), 'commit', '-qm', 'track custom assets'], check=True, capture_output=True)
        self.open_app(start_auto=('GameAssetFactory',))
        self.wait_idle()
        pointer = 'version https://git-lfs.github.com/spec/v1\noid sha256:' + 'a' * 64 + '\nsize 2000000\n'
        asset = assets / 'sound one.custom'
        companion = assets / 'sound one.custom.import'
        asset.write_text(pointer, newline='\n')
        companion.write_text('[remap]\n')
        (repo / 'work.txt').write_text('source change\n')

        self.now = 10
        self.app.tick()
        self.wait_idle()
        self.assertEqual(self.count(0), 3)
        committed = subprocess.check_output(
            ['git', '-C', str(repo), 'diff-tree', '--no-commit-id', '--name-only', '-r', 'HEAD'],
            text=True,
        ).splitlines()
        self.assertEqual(committed, ['work.txt'])
        self.assertTrue(asset.exists())
        self.assertTrue(companion.exists())
        self.assertEqual(len(self.app.snapshots[0].eligible), 0)
        self.assertIn('Git LFS', self.app.repositories[0].details())

        self.now = 20
        self.app.tick()
        self.wait_idle()
        self.assertEqual(self.count(0), 3)

        self.app.commit_now(0)
        self.app.dialog.confirm_button.invoke()
        self.wait_idle()
        self.assertEqual(self.count(0), 4)

        attributes.write_text('# pending tracking change\n')
        asset.unlink()
        companion.unlink()
        (repo / 'work.txt').write_text('another source change\n')
        self.now = 30
        self.app.tick()
        self.wait_idle()
        self.assertEqual(self.count(0), 5)
        self.assertEqual(
            {change.path for change in self.app.snapshots[0].changes if change.reason},
            {'assets/.gitattributes', 'assets/sound one.custom', 'assets/sound one.custom.import'},
        )

    def test_named_auto_launch_only_enables_requested_repository(self):
        self.cleanup_root()
        for config in self.configs:
            (config.path / 'work.txt').write_text('selected startup checkpoint')
        self.open_app(start_auto=('Two',))
        self.wait_idle()
        self.assertEqual([v.get() for v in self.app.auto_vars], [False, True])
        self.assertEqual([snapshot.branch if snapshot else None for snapshot in self.app.snapshots],
                         ['test', 'test'])
        self.assertEqual([v.get() for v in self.app.uncommitted_vars], ['Chưa commit: 1 file'] * 2)
        self.assertEqual([self.count(0), self.count(1)], [1, 1])
        self.now = 10
        self.app.tick()
        self.wait_idle()
        self.assertEqual([self.count(0), self.count(1)], [1, 2])

    def test_pause_before_scan_cancels_explicit_auto_launch(self):
        self.cleanup_root()
        self.open_app(start_auto=True)
        self.app.pause_all()
        self.wait_idle()
        self.assertTrue(all(not value.get() for value in self.app.auto_vars))
        self.assertEqual(self.count(1), 1)
        self.app.pause_all()
        (self.configs[0].path / 'work.txt').write_text('after pause')
        self.now = 20
        self.app.tick()
        self.wait_idle()
        self.assertEqual(self.count(0), 1)

    def test_closing_stops_future_work(self):
        self.app.resume_all()
        self.app.close()
        self.assertTrue(all(not var.get() for var in self.app.auto_vars))
        self.assertFalse(self.app.busy)
        self.assertTrue(self.app.closed)

    def test_second_instance_is_blocked_until_first_releases(self):
        path = self.base / 'singleton.lock'
        first = SingleInstance(path)
        self.addCleanup(first.close)
        with self.assertRaises(RuntimeError):
            SingleInstance(path)
        first.close()
        second = SingleInstance(path)
        second.close()

    @unittest.skipUnless(os.name == 'nt', 'Windows named application mutex')
    def test_same_app_identity_blocks_different_state_directories(self):
        identity = 'Local\\CheckpointManagerTest_' + uuid.uuid4().hex
        first = SingleInstance(self.base / 'state-a' / 'lock', identity=identity)
        self.addCleanup(first.close)
        with self.assertRaises(RuntimeError):
            SingleInstance(self.base / 'state-b' / 'lock', identity=identity)
        first.close()
        second = SingleInstance(self.base / 'state-b' / 'lock', identity=identity)
        second.close()

    def test_pending_push_counts_two_local_commits_then_zero_after_push(self):
        config = self.configs[0]
        remote = self.base / 'counter-remote.git'
        subprocess.run(['git', 'init', '-q', '--bare', str(remote)], check=True, capture_output=True)
        for args in [('remote', 'add', 'origin', str(remote)), ('push', '-qu', 'origin', 'test')]:
            subprocess.run(['git', '-C', str(config.path), *args], check=True, capture_output=True)
        for value in ['first local commit', 'second local commit']:
            (config.path / 'work.txt').write_text(value)
            for args in [('add', 'work.txt'), ('commit', '-qm', value)]:
                subprocess.run(['git', '-C', str(config.path), *args], check=True, capture_output=True)
        self.app.refresh()
        self.wait_idle()
        self.assertEqual(self.app.pending_push_vars[0].get(), 'Chưa push: 2 commit')
        self.assertEqual(self.app.uncommitted_vars[0].get(), 'Chưa commit: 0 file')
        subprocess.run(['git', '-C', str(config.path), 'push', '-q'], check=True, capture_output=True)
        self.app.refresh()
        self.wait_idle()
        self.assertEqual(self.app.pending_push_vars[0].get(), 'Chưa push: 0 commit')

    def test_push_click_pushes_immediately_without_confirmation(self):
        config = self.configs[0]
        remote = self.base / 'one-click-remote.git'
        subprocess.run(['git', 'init', '-q', '--bare', str(remote)], check=True, capture_output=True)
        for args in [('remote', 'add', 'origin', str(remote)), ('push', '-qu', 'origin', 'test')]:
            subprocess.run(['git', '-C', str(config.path), *args], check=True, capture_output=True)
        (config.path / 'work.txt').write_text('ready to push')
        for args in [('add', 'work.txt'), ('commit', '-qm', 'local checkpoint')]:
            subprocess.run(['git', '-C', str(config.path), *args], check=True, capture_output=True)
        self.app.repositories[0] = GitRepository(RepoConfig(config.name, config.path, str(remote)))
        self.app.refresh()
        self.wait_idle()
        with patch('tkinter.messagebox.askyesno', side_effect=AssertionError('Push must not open a confirmation dialog')):
            self.app.push_now(0)
            self.wait_idle()
        actual = subprocess.check_output(['git', '--git-dir', str(remote), 'rev-parse', 'refs/heads/test'], text=True).strip()
        expected = subprocess.check_output(['git', '-C', str(config.path), 'rev-parse', 'HEAD'], text=True).strip()
        self.assertEqual(actual, expected)
        self.assertEqual(self.app.pending_push_vars[0].get(), 'Chưa push: 0 commit')

    def test_repository_details_can_expand_and_collapse(self):
        section = self.app.repo_sections[0]
        self.assertFalse(section.expanded)
        section.toggle()
        self.root.update_idletasks()
        self.assertTrue(section.expanded)
        self.assertEqual(section.content.winfo_manager(), 'pack')
        section.toggle()
        self.root.update_idletasks()
        self.assertFalse(section.expanded)
        self.assertEqual(section.content.winfo_manager(), '')

    def test_rounded_cards_allocate_height_before_their_body_is_mapped(self):
        self.root.deiconify()
        self.root.update_idletasks()
        section = self.app.repo_sections[0]
        card = section.frame.master.master
        self.assertGreater(card.winfo_height(), 70)
        self.assertTrue(section.frame.winfo_ismapped())
        self.root.withdraw()

    def test_interval_error_is_displayed_inside_app(self):
        self.app.interval_var.set('not-a-number')
        with patch('tkinter.messagebox.showerror', side_effect=AssertionError('No OS dialog')):
            self.app.apply_interval()
        self.assertEqual(self.app.schedule.interval, 10)
        self.assertEqual(self.app.notifications.kind, 'error')
        self.assertIn('10', self.app.notifications.message)

    def test_rounded_interval_controls_and_switch_preserve_behavior(self):
        field = self.app.interval_input
        field.minus.invoke()
        self.assertEqual(self.app.interval_var.get(), '10')
        self.app.interval_var.set('3599')
        field.plus.invoke()
        field.plus.invoke()
        self.assertEqual(self.app.interval_var.get(), '3600')
        self.app.interval_var.set('invalid')
        field.plus.invoke()
        self.assertEqual(self.app.interval_var.get(), '10')
        self.assertEqual(self.app.schedule.interval, 10)
        self.app.auto_toggles[0].invoke()
        self.assertTrue(self.app.auto_vars[0].get())
        self.assertTrue(self.app.auto_permits[0].is_set())
        self.app.auto_toggles[0].invoke()
        self.assertFalse(self.app.auto_vars[0].get())
        self.assertFalse(self.app.auto_permits[0].is_set())

    @unittest.skipUnless(sys.platform == 'win32', 'Window-only blur uses Windows capture')
    def test_modal_blurs_only_its_own_client_and_releases_snapshot(self):
        from checkpoint_manager import ui_widgets
        if ui_widgets.Image is None:
            self.skipTest('Pillow unavailable')
        self.root.deiconify()
        self.root.update()
        size = (self.root.winfo_width(), self.root.winfo_height())
        source = ui_widgets.Image.new('RGB', size, '#222222')
        with patch.object(ui_widgets.ImageGrab, 'grab', return_value=source) as capture:
            self.app.dialog.show_details('Changes', 'Details')
            self.root.update_idletasks()
        capture.assert_called_once_with(window=self.root.winfo_id())
        self.assertIsNotNone(self.app.dialog.backdrop_photo)
        self.assertIsNotNone(self.app.dialog.card.backdrop)
        snapshot_ref = weakref.ref(self.app.dialog._blurred_source)
        self.app.dialog.close()
        gc.collect()
        self.assertIsNone(self.app.dialog.backdrop_photo)
        self.assertIsNone(self.app.dialog._blurred_source)
        self.assertIsNone(snapshot_ref(), 'Destroyed modal must release its full snapshot')
        self.root.withdraw()

    def test_notification_inside_modal_stays_in_its_grab_and_cleans_up(self):
        self.app.dialog.show_details('Changes', 'Details')
        self.app.notifications.show('Đang xử lý', 'Đợi thao tác Git hiện tại.')
        self.root.update_idletasks()
        self.assertIs(self.app.notifications.card.master, self.app.dialog.frame)
        self.assertIsNotNone(self.app.notifications.timer)
        self.app.dialog.close()
        self.assertIsNone(self.app.notifications.card)
        self.assertIsNone(self.app.notifications.timer)

    def test_changes_view_opens_inside_app_without_another_window(self):
        (self.configs[0].path / 'work.txt').write_text('new content')
        with patch('tkinter.Toplevel', side_effect=AssertionError('No secondary window')):
            self.app.show_changes(0)
            self.wait_idle()
        self.assertTrue(self.app.dialog.active)
        self.assertEqual(self.app.dialog.kind, 'details')
        self.assertIn('work.txt', self.app.dialog.text_widget.get('1.0', 'end'))
        self.app.dialog.close()
        self.assertFalse(self.app.dialog.active)

    def test_commit_now_confirmation_and_cancel_stay_inside_app(self):
        (self.configs[0].path / 'work.txt').write_text('new commit content')
        self.app.refresh()
        self.wait_idle()
        with patch('tkinter.messagebox.askyesno', side_effect=AssertionError('No OS dialog')):
            self.app.commit_now(0)
            self.assertTrue(self.app.dialog.active)
            self.assertEqual(self.app.dialog.kind, 'confirm')
            self.assertEqual(self.count(0), 1)
            self.app.dialog.cancel_button.invoke()
            self.assertFalse(self.app.dialog.active)
            self.assertEqual(self.count(0), 1)
            self.app.commit_now(0)
            self.app.dialog.confirm_button.invoke()
            self.wait_idle()
        self.assertEqual(self.count(0), 2)
        self.assertFalse(self.app.dialog.active)

    def test_pause_while_busy_skips_the_next_repository(self):
        self.app.resume_all()
        for config in self.configs:
            (config.path / 'work.txt').write_text('new pending work')
        entered, release = threading.Event(), threading.Event()
        original = self.app.repositories[0].checkpoint
        def slow_checkpoint(*args, **kwargs):
            entered.set()
            release.wait(10)
            return original(*args, **kwargs)
        with patch.object(self.app.repositories[0], 'checkpoint', side_effect=slow_checkpoint):
            self.now = 10
            self.app.tick()
            self.assertTrue(entered.wait(5))
            # Refresh must not queue a second concurrent writer.
            self.app.refresh()
            self.app.pause_all()
            release.set()
            self.wait_idle()
        self.assertEqual(self.count(0), 2)
        self.assertEqual(self.count(1), 1, 'Pause must stop future repository transactions')

    def test_buttons_stay_visually_steady_during_scan(self):
        entered, release = threading.Event(), threading.Event()
        def slow_job():
            entered.set()
            release.wait(5)
            return []
        self.assertTrue(self.app._submit(slow_job))
        self.assertTrue(entered.wait(2))
        try:
            self.assertTrue(all(not button.instate(['disabled']) for button in self.app.action_buttons))
            self.assertFalse(self.app._submit(lambda: []), 'Clicks must still be serialized')
        finally:
            release.set()
            self.wait_idle()

    def test_main_gameplay_button_uses_the_project_default_and_allows_relaunch(self):
        godot = self.base / 'Godot with spaces.exe'
        godot.touch()
        running = Mock(pid=1234)
        running.poll.return_value = None
        self.assertTrue(hasattr(self.app, 'gameplay_button'), 'Missing main gameplay shortcut')
        with patch.dict(os.environ, {'GODOT_BIN': str(godot)}), patch('checkpoint_manager.desktop.Popen', return_value=running) as launch:
            self.app.gameplay_button.invoke()
            self.app.gameplay_button.invoke()
            launch.assert_called_once()
            command = launch.call_args.args[0]
            self.assertEqual(Path(command[0]), godot)
            self.assertTrue((Path(command[command.index('--path') + 1]) / 'project.godot').is_file())
            self.assertFalse(any(arg.startswith('res://') for arg in command))
            self.assertNotIn('--editor', command)
            self.assertNotIn('--headless', command)
            self.assertNotIn('--audio-driver', command)
            running.poll.return_value = 0
            self.app.gameplay_button.invoke()
            self.assertEqual(launch.call_count, 2)

    def test_mechanic_lab_launches_its_scene_even_with_gameplay_running(self):
        godot = self.base / 'Godot with spaces.exe'
        godot.touch()
        gameplay = Mock(pid=1234)
        lab = Mock(pid=2345)
        gameplay.poll.return_value = lab.poll.return_value = None
        with patch.dict(os.environ, {'GODOT_BIN': str(godot)}), patch(
            'checkpoint_manager.desktop.Popen', side_effect=[gameplay, lab]
        ) as launch:
            self.app.gameplay_button.invoke()
            self.assertTrue(hasattr(self.app, 'mechanic_lab_button'), 'Missing MechanicLab shortcut')
            self.app.mechanic_lab_button.invoke()
            self.app.mechanic_lab_button.invoke()
            self.assertEqual(launch.call_count, 2)
            command = launch.call_args.args[0]
            self.assertEqual(command[-1], 'res://scenes/dev/MechanicLab.tscn')
            self.assertNotIn('--headless', command)
            self.assertNotIn('--audio-driver', command)

    def test_evergreen_lab_shortcut_reuses_the_running_scene(self):
        godot = self.base / 'Godot.exe'
        godot.touch()
        lab = Mock(pid=2345)
        lab.poll.return_value = None
        with patch('checkpoint_manager.desktop.find_tool', return_value=godot), patch(
            'checkpoint_manager.desktop.Popen', return_value=lab
        ) as launch:
            WebWindow._dispatch(Mock(app=self.app), {'action': 'evergreen-lab'})
            launch.assert_called_once()
            with patch.object(self.app.notifications, 'show') as notice:
                self.app.evergreen_lab_button.invoke()
                notice.assert_called_once()
            launch.assert_called_once()
            self.assertEqual(launch.call_args.args[0][-1], 'res://scenes/dev/evergreen/EvergreenLab.tscn')
            self.assertIs(self.app.evergreen_lab_process, lab)

    def test_art_direction_lab_shortcut_reuses_the_running_scene(self):
        godot = self.base / 'Godot.exe'
        godot.touch()
        lab = Mock(pid=2345)
        lab.poll.return_value = None
        with patch('checkpoint_manager.desktop.find_tool', return_value=godot), patch(
            'checkpoint_manager.desktop.Popen', return_value=lab
        ) as launch:
            WebWindow._dispatch(Mock(app=self.app), {'action': 'art-direction-lab'})
            launch.assert_called_once()
            with patch.object(self.app.notifications, 'show') as notice:
                self.app.art_direction_lab_button.invoke()
                notice.assert_called_once()
            launch.assert_called_once()
            self.assertEqual(launch.call_args.args[0][-1], 'res://scenes/dev/art_direction/ArtDirectionLab.tscn')
            self.assertIs(self.app.art_direction_lab_process, lab)

    def test_art_direction_v3_shortcut_reuses_the_running_scene(self):
        godot = self.base / 'Godot.exe'
        godot.touch()
        lab = Mock(pid=2345)
        lab.poll.return_value = None
        with patch('checkpoint_manager.desktop.find_tool', return_value=godot), patch(
            'checkpoint_manager.desktop.Popen', return_value=lab
        ) as launch:
            WebWindow._dispatch(Mock(app=self.app), {'action': 'art-direction-v3'})
            launch.assert_called_once()
            with patch.object(self.app.notifications, 'show') as notice:
                self.app.art_direction_v3_button.invoke()
                notice.assert_called_once()
            launch.assert_called_once()
            self.assertEqual(launch.call_args.args[0][-1], 'res://scenes/dev/art_direction_v3/ArtDirectionLabV3.tscn')
            self.assertIs(self.app.art_direction_v3_process, lab)

    def test_art_direction_v2_shortcut_reuses_the_running_scene(self):
        godot = self.base / 'Godot.exe'
        godot.touch()
        lab = Mock(pid=2345)
        lab.poll.return_value = None
        with patch('checkpoint_manager.desktop.find_tool', return_value=godot), patch(
            'checkpoint_manager.desktop.Popen', return_value=lab
        ) as launch:
            WebWindow._dispatch(Mock(app=self.app), {'action': 'art-direction-v2'})
            launch.assert_called_once()
            with patch.object(self.app.notifications, 'show') as notice:
                self.app.art_direction_v2_button.invoke()
                notice.assert_called_once()
            launch.assert_called_once()
            self.assertEqual(launch.call_args.args[0][-1], 'res://scenes/dev/art_direction_v2/ArtDirectionLabV2.tscn')
            self.assertIs(self.app.art_direction_v2_process, lab)

    def test_wilderness_shortcut_reuses_the_running_scene(self):
        godot = self.base / 'Godot.exe'
        godot.touch()
        lab = Mock(pid=2345)
        lab.poll.return_value = None
        with patch('checkpoint_manager.desktop.find_tool', return_value=godot), patch(
            'checkpoint_manager.desktop.Popen', return_value=lab
        ) as launch:
            WebWindow._dispatch(Mock(app=self.app), {'action': 'wilderness'})
            launch.assert_called_once()
            with patch.object(self.app.notifications, 'show') as notice:
                self.app.wilderness_button.invoke()
                notice.assert_called_once()
            launch.assert_called_once()
            self.assertEqual(launch.call_args.args[0][-1], 'res://scenes/dev/wilderness/WildernessLab.tscn')
            self.assertIs(self.app.wilderness_process, lab)

    def test_architecture_stays_visible_when_other_labs_are_collapsed(self):
        section = self.app.other_labs
        self.assertFalse(section.expanded)
        for expanded in (False, True, False):
            if section.expanded != expanded:
                section.button.invoke()
            self.assertEqual(bool(section.content.winfo_manager()), expanded)
            self.assertTrue(self.app.architecture_button.winfo_manager())
            self.assertTrue(self.app.godot_copy_buttons['architecture'].winfo_manager())
            self.assertEqual(section.title, '11 lab khác')
            self.assertEqual(len(section.content.winfo_children()), 11)
            for key in ('map-and-gameplay', 'evergreen-lab', 'building-lab', 'the-creek'):
                launch = getattr(self.app, key.replace('-', '_') + '_button')
                self.assertIs(launch.master.master, section.content)
                self.assertIs(self.app.godot_copy_buttons[key].master, launch.master)

    def test_map_and_gameplay_uses_separate_lab(self):
        godot = self.base / 'Godot.exe'
        godot.touch()
        with patch('checkpoint_manager.desktop.find_tool', return_value=godot), patch(
            'checkpoint_manager.desktop.Popen'
        ) as launch:
            launch.return_value.poll.return_value = None
            WebWindow._dispatch(Mock(app=self.app), {'action': 'map-and-gameplay'})
            self.app.map_and_gameplay_button.invoke()
            launch.assert_called_once()
            self.assertEqual(launch.call_args.args[0][-1], 'res://scenes/dev/map_and_gameplay/MapAndGameplay.tscn')

    def test_first_morning_shortcut_reuses_the_running_scene(self):
        godot = self.base / 'Godot.exe'
        godot.touch()
        lab = Mock(pid=2345)
        lab.poll.return_value = None
        with patch('checkpoint_manager.desktop.find_tool', return_value=godot), patch(
            'checkpoint_manager.desktop.Popen', return_value=lab
        ) as launch:
            WebWindow._dispatch(Mock(app=self.app), {'action': 'first-morning'})
            launch.assert_called_once()
            with patch.object(self.app.notifications, 'show') as notice:
                self.app.first_morning_button.invoke()
                notice.assert_called_once()
            launch.assert_called_once()
            self.assertEqual(launch.call_args.args[0][-1], 'res://scenes/dev/first_morning/FirstMorning.tscn')
            self.assertIs(self.app.first_morning_process, lab)

    def test_architecture_shortcut_reuses_the_running_scene(self):
        godot = self.base / 'Godot.exe'
        godot.touch()
        lab = Mock(pid=2345)
        lab.poll.return_value = None
        with patch('checkpoint_manager.desktop.find_tool', return_value=godot), patch(
            'checkpoint_manager.desktop.Popen', return_value=lab
        ) as launch:
            WebWindow._dispatch(Mock(app=self.app), {'action': 'architecture'})
            launch.assert_called_once()
            with patch.object(self.app.notifications, 'show') as notice:
                self.app.architecture_button.invoke()
                notice.assert_called_once()
            launch.assert_called_once()
            self.assertEqual(launch.call_args.args[0][-1], 'res://scenes/dev/architecture/ArchitectureLab.tscn')
            self.assertIs(self.app.architecture_process, lab)

    def test_cp13_uses_its_own_world_and_reuses_the_running_scene(self):
        root = self.base / 'GameAssetFactory-CP13'
        project = root / 'game_mobile_3d'
        scene = project / 'scenes/dev/world/World.tscn'
        scene.parent.mkdir(parents=True)
        (project / 'project.godot').touch()
        scene.touch()
        lab = Mock(pid=1357)
        lab.poll.return_value = None
        with patch('checkpoint_manager.desktop.CP13_ROOT', root), patch(
            'checkpoint_manager.desktop.find_tool', return_value=self.base / 'Godot.exe'
        ), patch('checkpoint_manager.desktop.Popen', return_value=lab) as launch:
            from checkpoint_manager.desktop import godot_scene_path
            self.assertEqual(godot_scene_path('creek-cp13'), scene.resolve())
            WebWindow._dispatch(Mock(app=self.app), {'action': 'creek-cp13'})
            self.app.creek_cp13_button.invoke()
            launch.assert_called_once()
            cmd = launch.call_args.args[0]
            self.assertEqual(cmd[cmd.index('--path') + 1], str(project))
            self.assertEqual(cmd[-1], 'res://scenes/dev/world/World.tscn')
            self.assertEqual(launch.call_args.kwargs['cwd'], root)
            self.assertIsNone(self.app.architecture_process)
            lab.poll.return_value = 0
            scene.unlink()
            self.app.creek_cp13_button.invoke()
            launch.assert_called_once()

    def test_cp14_opens_architecture_in_world_worktree_and_keeps_cp13_separate(self):
        root = self.base / 'GameAssetFactory-CP13'
        project = root / 'game_mobile_3d'
        scene = project / 'scenes/dev/architecture/ArchitectureLab.tscn'
        scene.parent.mkdir(parents=True)
        (project / 'project.godot').touch()
        scene.touch()
        lab = Mock(pid=1358)
        lab.poll.return_value = None
        legacy = self.app.creek_cp13_process = Mock(pid=1357)
        legacy.poll.return_value = None
        with patch('checkpoint_manager.desktop.CP13_ROOT', root), patch(
            'checkpoint_manager.desktop.find_tool', return_value=self.base / 'Godot.exe'
        ), patch('checkpoint_manager.desktop.Popen', return_value=lab) as launch:
            from checkpoint_manager.desktop import godot_scene_path
            self.assertEqual(godot_scene_path('creek-cp14'), scene.resolve())
            WebWindow._dispatch(Mock(app=self.app), {'action': 'creek-cp14'})
            self.app.creek_cp14_button.invoke()
            launch.assert_called_once()
            cmd = launch.call_args.args[0]
            self.assertEqual(cmd[cmd.index('--path') + 1], str(project))
            self.assertEqual(cmd[-4:], [
                'res://scenes/dev/architecture/ArchitectureLab.tscn', '--', '--creek', '--cp14'
            ])
            self.assertEqual(launch.call_args.kwargs['cwd'], root)
            self.assertIs(self.app.creek_cp14_process, lab)
            self.assertIs(self.app.creek_cp13_process, legacy)
            self.assertIsNone(self.app.architecture_process)
            lab.poll.return_value = 0
            scene.unlink()
            self.app.creek_cp14_button.invoke()
            launch.assert_called_once()

    def test_eastgate_shortcut_reuses_the_running_scene(self):
        godot = self.base / 'Godot.exe'
        godot.touch()
        lab = Mock(pid=2345)
        lab.poll.return_value = None
        with patch('checkpoint_manager.desktop.find_tool', return_value=godot), patch(
            'checkpoint_manager.desktop.Popen', return_value=lab
        ) as launch:
            WebWindow._dispatch(Mock(app=self.app), {'action': 'eastgate'})
            launch.assert_called_once()
            with patch.object(self.app.notifications, 'show') as notice:
                self.app.eastgate_button.invoke()
                notice.assert_called_once()
            launch.assert_called_once()
            self.assertEqual(launch.call_args.args[0][-1], 'res://scenes/dev/eastgate/EastgateMall.tscn')
            self.assertIs(self.app.eastgate_process, lab)

    def test_greyford_v2_shortcut_reuses_the_running_scene(self):
        godot = self.base / 'Godot.exe'
        godot.touch()
        lab = Mock(pid=2345)
        lab.poll.return_value = None
        with patch('checkpoint_manager.desktop.find_tool', return_value=godot), patch(
            'checkpoint_manager.desktop.Popen', return_value=lab
        ) as launch:
            WebWindow._dispatch(Mock(app=self.app), {'action': 'greyford-v2'})
            launch.assert_called_once()
            with patch.object(self.app.notifications, 'show') as notice:
                self.app.greyford_v2_button.invoke()
                notice.assert_called_once()
            launch.assert_called_once()
            self.assertEqual(launch.call_args.args[0][-1], 'res://scenes/dev/greyford_v2/GreyfordV2.tscn')
            self.assertIs(self.app.greyford_v2_process, lab)

    def test_greyford_lab_shortcut_reuses_the_running_scene(self):
        godot = self.base / 'Godot.exe'
        godot.touch()
        lab = Mock(pid=2345)
        lab.poll.return_value = None
        with patch('checkpoint_manager.desktop.find_tool', return_value=godot), patch(
            'checkpoint_manager.desktop.Popen', return_value=lab
        ) as launch:
            WebWindow._dispatch(Mock(app=self.app), {'action': 'greyford-lab'})
            launch.assert_called_once()
            with patch.object(self.app.notifications, 'show') as notice:
                self.app.greyford_lab_button.invoke()
                notice.assert_called_once()
            launch.assert_called_once()
            self.assertEqual(launch.call_args.args[0][-1], 'res://scenes/dev/greyford/GreyfordLab.tscn')
            self.assertIs(self.app.greyford_lab_process, lab)

    def test_the_creek_launches_its_scene_and_can_copy_its_path(self):
        project = self.base / 'game_mobile_3d'
        scene = project / 'scenes/maps/the_creek/TheCreek.tscn'
        scene.parent.mkdir(parents=True)
        scene.touch()
        (project / 'project.godot').touch()
        godot = self.base / 'Godot with spaces.exe'
        godot.touch()
        self.app.gameplay_process = Mock(pid=1234, **{'poll.return_value': None})
        self.app.mechanic_lab_process = Mock(pid=2345, **{'poll.return_value': None})
        creek = Mock(pid=3456, **{'poll.return_value': None})
        with patch.dict(os.environ, {'GODOT_BIN': str(godot)}), patch('dev.ROOT', self.base), patch(
            'checkpoint_manager.desktop.ROOT', self.base
        ), patch('checkpoint_manager.desktop.Popen', return_value=creek) as launch, patch.object(
            self.root, 'clipboard_clear'
        ), patch.object(self.root, 'clipboard_append') as clipboard:
            self.app.godot_copy_buttons['the-creek'].invoke()
            clipboard.assert_called_once_with(str(scene))
            launch.assert_not_called()
            self.app.the_creek_button.invoke()
            self.app.the_creek_button.invoke()
            launch.assert_called_once()
            command = launch.call_args.args[0]
            self.assertEqual(command[-1], 'res://scenes/maps/the_creek/TheCreek.tscn')
            self.assertEqual(Path(command[command.index('--path') + 1]), project)
            self.assertNotIn('--editor', command)
            self.assertNotIn('--headless', command)
            self.assertNotIn('--audio-driver', command)

    def test_mcp_auto_switch_does_not_change_git_or_close_blender(self):
        auto = Mock(enabled=False)
        self.app.mcp_auto = auto
        auto.configure.side_effect = lambda value: setattr(auto, 'enabled', value)
        window = Mock(app=self.app)
        for enabled in (True, False):
            with patch.object(self.app.notifications, 'show') as notice:
                WebWindow._dispatch(window, dict(action='mcp-auto', enabled=enabled))
                deadline = time.monotonic() + 3
                while self.app.mcp_pending and time.monotonic() < deadline:
                    self.root.update()
                    time.sleep(.01)
                self.assertFalse(self.app.mcp_pending)
                auto.configure.assert_called_with(enabled)
                notice.assert_called_once()
            self.assertEqual(self.app.mcp_enabled.get(), enabled)
            self.assertFalse(any(var.get() for var in self.app.auto_vars))
            self.assertFalse(self.app.closed)

    def test_blender_view_buttons_open_the_requested_views(self):
        def open_view(key):
            return {'animation': 1111, 'sabre': 2222, 'showcase': 3333, 'actions_stuff': 4444, 'grass': 5555}[key]
        with patch.object(self.app.view_launcher, 'open', side_effect=open_view):
            self.app.view_buttons['animation'].invoke()
            self.app.view_buttons['sabre'].invoke()
            self.app.view_buttons['showcase'].invoke()
            self.app.view_buttons['actions_stuff'].invoke()
            self.app.view_buttons['grass'].invoke()
        log = self.app.log_widget.get('1.0', 'end')
        self.assertIn('Animation MD2 (PID 1111)', log)
        self.assertIn('Valorie + Sabre (PID 2222)', log)
        self.assertIn('Animation Showcase (PID 3333)', log)
        self.assertIn('Actions & Stuff (PID 4444)', log)
        self.assertIn('Cỏ MD2 (PID 5555)', log)

    def test_copy_godot_buttons_use_configured_scenes_without_launching(self):
        project = Path(__file__).resolve().parents[2] / 'game_mobile_3d'
        expected = {
            'godot': project / 'scenes/WorldMap.tscn',
            'mechanic-lab': project / 'scenes/dev/MechanicLab.tscn',
            'evergreen-lab': project / 'scenes/dev/evergreen/EvergreenLab.tscn',
            'art-direction-lab': project / 'scenes/dev/art_direction/ArtDirectionLab.tscn',
            'art-direction-v3': project / 'scenes/dev/art_direction_v3/ArtDirectionLabV3.tscn',
            'art-direction-v2': project / 'scenes/dev/art_direction_v2/ArtDirectionLabV2.tscn',
            'wilderness': project / 'scenes/dev/wilderness/WildernessLab.tscn',
            'first-morning': project / 'scenes/dev/first_morning/FirstMorning.tscn',
            'map-and-gameplay': project / 'scenes/dev/map_and_gameplay/MapAndGameplay.tscn',
            'architecture': project / 'scenes/dev/architecture/ArchitectureLab.tscn',
            'eastgate': project / 'scenes/dev/eastgate/EastgateMall.tscn',
            'greyford-v2': project / 'scenes/dev/greyford_v2/GreyfordV2.tscn',
            'greyford-lab': project / 'scenes/dev/greyford/GreyfordLab.tscn',
        }
        with patch.object(self.root, 'clipboard_clear'), patch.object(
            self.root, 'clipboard_append'
        ) as clipboard, patch('checkpoint_manager.desktop.Popen') as launch:
            for key, path in expected.items():
                self.app.godot_copy_buttons[key].invoke()
                clipboard.assert_called_with(str(path))
            launch.assert_not_called()
        with patch.object(self.root, 'clipboard_append') as clipboard, patch.object(
            self.app.notifications, 'show'
        ) as notice:
            self.app.copy_godot_scene_path('mechanic-lab', browser=True)
            clipboard.assert_not_called()
            notice.assert_called_once_with('Đường dẫn Godot', str(expected['mechanic-lab']), kind='copy')

    def test_copy_path_buttons_copy_each_blend_path_without_opening_blender(self):
        clipboard = {'text': ''}
        expected = {
            'animation': Path.home() / 'Desktop/MD2 Research/blender/MD2_Animation_Library_BrowserFixed.blend',
            'sabre': Path.home() / 'Desktop/MD2 Research/blender/prototype_sabre/MD2_Valorie_Sabre_Source_Showcase.blend',
            'grass': Path.home() / 'Desktop/MD2 Research/graphics_vfx/depth/environment/MD2_Environment_Depth_Reference.blend',
            'showcase': Path(__file__).resolve().parents[2] / 'blender/animation/showcase/Animation_Showcase.blend',
            'actions_stuff': Path(__file__).resolve().parents[2].parent / 'ACT-Research/blender/Actions_Stuff_Animation_Library.blend',
        }
        def append(text):
            clipboard['text'] += text
        # Do not overwrite the user's actual Windows clipboard during tests.
        with patch.object(self.root, 'clipboard_clear', side_effect=lambda: clipboard.update(text='')):
            with patch.object(self.root, 'clipboard_append', side_effect=append):
                with patch.object(self.app.view_launcher, 'open', side_effect=AssertionError('Copy must not launch Blender')):
                    for key, path in expected.items():
                        self.app.view_copy_buttons[key].invoke()
                        self.assertEqual(clipboard['text'], str(path))

    def test_close_while_busy_cannot_be_resumed(self):
        self.app.resume_all()
        for config in self.configs:
            (config.path / 'work.txt').write_text('new work')
        entered, release = threading.Event(), threading.Event()
        original = self.app.repositories[0].checkpoint
        def slow_checkpoint(*args, **kwargs):
            entered.set()
            release.wait(10)
            return original(*args, **kwargs)
        with patch.object(self.app.repositories[0], 'checkpoint', side_effect=slow_checkpoint):
            self.now = 10
            self.app.tick()
            self.assertTrue(entered.wait(5))
            self.app.close()
            self.app.resume_all()
            self.app.auto_vars[1].set(True)
            self.app.toggle_auto(1)
            release.set()
            self.wait_idle()
        self.assertTrue(self.app.closed)
        self.assertEqual(self.count(0), 2)
        self.assertEqual(self.count(1), 1)


if __name__ == '__main__':
    unittest.main()
