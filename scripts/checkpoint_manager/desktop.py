"""A visible desktop UI. Opening the app never enables Git writes."""
from collections import deque
from datetime import datetime
import json
import logging
from logging.handlers import RotatingFileHandler
import os
from pathlib import Path
import queue
import re
from subprocess import DEVNULL, STDOUT, Popen
import threading
import time
import tkinter as tk

from dev import ROOT, SCENES, find_tool, godot_command
from .ui_widgets import InAppDialog, Notifications
from .layout import build_layout

from .core import AutoSchedule, FilesChanging, GitRepository, RepoBlocked, RepoConfig, redact
from .blender_bridge import BlenderBridge, BridgeMonitor, BridgeStatus
from .mcp_auto import AutoConnect
from .blender_views import BlenderViewLauncher, VIEW_LABELS


GODOT_SCENE_LABELS = {'godot': 'gameplay chính', 'mechanic-lab': 'MechanicLab', 'the-creek': 'The Creek', 'building-lab': 'Building',
                      'map-and-gameplay': 'Map and Gameplay',
                      'evergreen-lab': 'Evergreen Lab', 'art-direction-lab': 'Art Direction Lab',
                      'art-direction-v3': 'Art Direction Lab V3', 'art-direction-v2': 'Art Direction Lab V2', 'wilderness': 'Wilderness Lab', 'first-morning': 'First Morning', 'architecture': 'Architecture Lab', 'eastgate': 'Eastgate Mall', 'greyford-v2': 'Greyford V2', 'greyford-lab': 'Greyford Lab'}


def godot_scene_path(key):
    project = ROOT / 'game_mobile_3d'
    if key == 'godot':
        settings = (project / 'project.godot').read_text(encoding='utf-8-sig')
        main = re.search(r'^\s*run/main_scene\s*=\s*"([^"\r\n]+)"', settings, re.MULTILINE)
        if main is None:
            raise ValueError('Không tìm thấy scene mặc định trong project.godot.')
        resource = main.group(1)
    elif key in GODOT_SCENE_LABELS:
        resource = SCENES[key]
    else:
        raise ValueError('Lối tắt Godot không hợp lệ.')
    if not resource.startswith('res://'):
        raise ValueError('Scene Godot cần có đường dẫn res://.')
    path = (project / resource.removeprefix('res://')).resolve()
    if not path.is_relative_to(project.resolve()) or not path.is_file():
        raise FileNotFoundError(resource)
    return path


class SingleInstance:
    """An OS-released file lock, never a stale PID-file-only guard."""
    def __init__(self, path, identity=None):
        self._mutex = None
        self._kernel = None
        self.file = None
        if os.name == 'nt' and identity:
            import ctypes
            from ctypes import wintypes
            self._kernel = ctypes.WinDLL('kernel32', use_last_error=True)
            self._kernel.CreateMutexW.argtypes = [ctypes.c_void_p, wintypes.BOOL, wintypes.LPCWSTR]
            self._kernel.CreateMutexW.restype = wintypes.HANDLE
            self._kernel.CloseHandle.argtypes = [wintypes.HANDLE]
            self._kernel.ReleaseMutex.argtypes = [wintypes.HANDLE]
            ctypes.set_last_error(0)
            handle = self._kernel.CreateMutexW(None, True, identity)
            error = ctypes.get_last_error()
            if not handle:
                raise RuntimeError('Không thể tạo khóa ứng dụng Windows.')
            if error == 183:
                self._kernel.CloseHandle(handle)
                raise RuntimeError('DevDock đang mở. Hãy dùng cửa sổ hiện tại.')
            self._mutex = handle
        try:
            self._lock_file(path)
        except Exception:
            self.close()
            raise

    def _lock_file(self, path):
        path.parent.mkdir(parents=True, exist_ok=True)
        self.file = path.open('a+b')
        if path.stat().st_size == 0:
            self.file.write(b'0')
            self.file.flush()
        self.file.seek(0)
        try:
            if os.name == 'nt':
                import msvcrt
                msvcrt.locking(self.file.fileno(), msvcrt.LK_NBLCK, 1)
            else:
                import fcntl
                fcntl.flock(self.file, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except OSError:
            self.file.close()
            raise RuntimeError('DevDock đang mở. Hãy dùng cửa sổ hiện tại.') from None

    def close(self):
        if self.file is not None and not self.file.closed:
            self.file.close()
        if self._mutex is not None:
            self._kernel.ReleaseMutex(self._mutex)
            self._kernel.CloseHandle(self._mutex)
            self._mutex = None


class CheckpointApp:
    def __init__(self, root, configs, state_dir, clock=time.monotonic, bridge=None, start_auto=False):
        self.root, self.configs, self.clock = root, tuple(configs), clock
        self.state_dir = Path(state_dir)
        self.state_dir.mkdir(parents=True, exist_ok=True)
        self.logger = logging.Logger('checkpoint-desktop')
        self.recent_log = deque(maxlen=160)
        handler = RotatingFileHandler(self.state_dir / 'manager.log', maxBytes=1_000_000, backupCount=2, encoding='utf-8')
        self.logger.addHandler(handler)
        try:
            settings = json.loads((self.state_dir / 'settings.json').read_text(encoding='utf-8'))
            interval = min(3600, max(10, int(settings.get('interval_seconds', 10))))
        except (OSError, ValueError, TypeError, AttributeError):
            interval = 10
        self.schedule = AutoSchedule(interval, now=clock())
        self.repositories = [GitRepository(config) for config in self.configs]
        self.snapshots = [None] * len(configs)
        self.last_checkpoint = ['—'] * len(configs)
        self.auto_vars = [tk.BooleanVar(root, False) for _ in configs]
        self.auto_toggles = []
        self.auto_permits = [threading.Event() for _ in configs]
        self.repo_text = [tk.StringVar(root, 'Đang đọc trạng thái…') for _ in configs]
        self.pending_push_vars = [tk.StringVar(root, 'Chưa push: —') for _ in configs]
        self.uncommitted_vars = [tk.StringVar(root, 'Chưa commit: —') for _ in configs]
        self.remote_extra_vars = [tk.StringVar(root, 'GitHub có thêm: —') for _ in configs]
        self.pending_push_labels = []
        self.uncommitted_labels = []
        self.repo_sections = []
        self.branch_vars = [tk.StringVar(root, '—') for _ in configs]
        self.head_detail_vars = [tk.StringVar(root, '—') for _ in configs]
        self.upstream_detail_vars = [tk.StringVar(root, '—') for _ in configs]
        self.checkpoint_detail_vars = [tk.StringVar(root, '—') for _ in configs]
        self.counts_detail_vars = [tk.StringVar(root, 'Đang đọc…') for _ in configs]
        self.dialog = InAppDialog(root)
        self.notifications = Notifications(root, host=lambda: self.dialog.frame if self.dialog.active else root)
        self.dialog.on_open = self.notifications.close
        self.dialog.on_close = self.notifications.close
        self.last_issue_messages = [''] * len(configs)
        self.interval_var = tk.StringVar(root, str(interval))
        self.mode_var = tk.StringVar(root, 'ĐÃ TẠM DỪNG • Kiểm tra thay đổi trước khi bật tự commit')
        self.countdown_var = tk.StringVar(root, f'Chu kỳ quét: {interval}s • Chỉ commit khi bạn bật Tự commit')
        self.busy, self.closed, self.closing = False, False, False
        self.auto_start_pending = start_auto
        self.events = queue.Queue()
        self.after_ids = {}
        self.action_buttons = []
        self.repo_lights = []
        self.repo_issues = [False] * len(configs)
        self.busy_indices = ()
        self.bridge_detail = tk.StringVar(root, 'Đang kiểm tra server và Blender…')
        self.bridge_status = BridgeStatus(False, False, False, 'Đang kiểm tra…', 'Đang kiểm tra server và Blender.')
        self.bridge_start_until = None
        self.mcp_auto = AutoConnect(self.state_dir)
        self.mcp_enabled = tk.BooleanVar(root, self.mcp_auto.enabled if bridge is None else False)
        self.mcp_pending = False
        self.view_launcher = BlenderViewLauncher(self.state_dir)
        self.view_buttons = {}
        self.view_copy_buttons = {}
        self.gameplay_process = None
        self.mechanic_lab_process = None
        self.map_and_gameplay_process = None
        self.the_creek_process = None
        self.building_lab_process = None
        self.evergreen_lab_process = None
        self.art_direction_lab_process = None
        self.art_direction_v3_process = None
        self.art_direction_v2_process = None
        self.wilderness_process = None
        self.first_morning_process = None
        self.architecture_process = None
        self.eastgate_process = None
        self.greyford_v2_process = None
        self.greyford_lab_process = None
        self._build()
        if bridge is None:
            bridge = BlenderBridge(self.state_dir)
            bridge.describe_session = True
            if self.mcp_enabled.get():
                try:
                    self.mcp_auto.launch()
                except OSError as error:
                    self.log(f'Blender MCP: {error}')
        self.bridge_monitor = BridgeMonitor(bridge)
        root.protocol('WM_DELETE_WINDOW', self.close)
        self.log('App đã mở ở trạng thái tạm dừng. Bật tự commit khi bạn đã sẵn sàng; Push luôn thủ công.')
        self.log('Tạm dừng tất cả trước khi session khác hoặc bạn tự chạy lệnh Git. App không khóa các công cụ Git khác.')
        self.refresh_startup()
        self.after_ids['poll'] = root.after(100, self._poll)
        self.after_ids['heartbeat'] = root.after(1000, self._heartbeat)

    def _build(self):
        build_layout(self)

    def log(self, message):
        message = redact(message)
        stamp = datetime.now().strftime('%H:%M:%S')
        if message.startswith(('Blender MCP:', 'Đã chạy gameplay', 'Đã chạy MechanicLab', 'Đã chạy The Creek', 'Đã chạy Building',
                               'Không mở được gameplay', 'Không mở được MechanicLab', 'Không mở được The Creek', 'Không mở được Building',
                               'Đã mở ', 'Đã copy path')):
            kind = 'tool'
        elif any(message.startswith(config.name + ':') for config in self.configs) or 'tự commit' in message.lower():
            kind = 'git'
        else:
            kind = 'system'
        self.recent_log.append(dict(time=stamp, message=message, kind=kind))
        line = stamp + '  ' + message
        self.logger.info(line)
        self.log_widget.configure(state='normal')
        self.log_widget.insert('end', line + '\n')
        # Bound memory as well as the rotated disk log.
        if int(self.log_widget.index('end-1c').split('.')[0]) > 600:
            self.log_widget.delete('1.0', '101.0')
        self.log_widget.see('end')
        self.log_widget.configure(state='disabled')

    def _submit(self, job, kind='result', indices=None, label='Đang quét'):
        if self.busy or self.closed or self.closing:
            return False
        self.busy = True
        self.busy_indices = tuple(range(len(self.configs))) if indices is None else tuple(indices)
        self.activity_light.set('working', 'Đang xử lý')
        for index in self.busy_indices:
            self.repo_lights[index].set('working', label)
        def run():
            try:
                self.events.put((kind, job()))
            except Exception as error:
                self.events.put(('error', redact(str(error))))
        threading.Thread(target=run, name='checkpoint-git-worker', daemon=True).start()
        return True

    def _cycle(self, indices, auto_flags, anchors, permits=None, *, automatic=True):
        rows = []
        for index in indices:
            repository = self.repositories[index]
            try:
                if permits is not None and not permits[index].is_set():
                    continue
                before = repository.scan(automatic=automatic)
                allowed = auto_flags[index] and (permits is None or permits[index].is_set())
                after = repository.checkpoint(expected_identity=anchors[index], automatic=automatic) if allowed else before
                changed = after.head != before.head
                rows.append((index, after, f'Checkpoint {after.head[:8]}' if changed else '', False, changed))
            except FilesChanging as error:
                rows.append((index, None, str(error), False, False))
            except Exception as error:
                rows.append((index, None, redact(str(error)), True, False))
        return rows

    def _anchors(self):
        return [snapshot.identity if snapshot else None for snapshot in self.snapshots]

    def refresh(self, indices=None):
        indices = tuple(range(len(self.configs))) if indices is None else tuple(indices)
        self._submit(lambda: self._cycle(indices, [False] * len(self.configs), self._anchors()), indices=indices)

    def refresh_startup(self):
        # Populate every configured card before applying the requested auto-commit selection.
        self.refresh()

    def refresh_repository(self, index):
        self.refresh([index])

    def tick(self):
        if self.closed or self.closing:
            return
        now = self.clock()
        flags = [variable.get() for variable in self.auto_vars]
        indices = [index for index, enabled in enumerate(flags) if enabled]
        remaining = max(0, self.schedule.last + self.schedule.interval - now)
        status = ('Đang thực hiện thao tác Git…' if self.busy else
                  f'Lượt quét tiếp theo: {remaining:.0f}s' if indices else 'Đã tạm dừng quét tự động')
        self.countdown_var.set(status + ' • Số commit dựa trên lần đồng bộ GitHub gần nhất')
        if indices and self.schedule.due(now) and not self.busy and not self.dialog.active:
            anchors = self._anchors()
            self._submit(lambda: self._cycle(indices, flags, anchors, self.auto_permits),
                         kind='auto_cycle', indices=indices)

    def _heartbeat(self):
        if not self.closed:
            self.tick()
            self.after_ids['heartbeat'] = self.root.after(1000, self._heartbeat)

    def _poll(self):
        if self.closed:
            return
        self._poll_blender()
        try:
            kind, value = self.events.get_nowait()
        except queue.Empty:
            pass
        else:
            self.busy = False
            self.schedule.consume(self.clock())
            if kind == 'error':
                for index in self.busy_indices:
                    self.repo_issues[index] = True
                self.pause_all()
                self.log('LỖI: ' + value)
                self.notifications.show('Cần kiểm tra', value, kind='error')
            elif kind == 'details':
                title, text = value
                self.dialog.show_details(title, text)
            else:
                for index, snapshot, message, disable, committed in value:
                    if disable:
                        self.repo_issues[index] = True
                        self.auto_vars[index].set(False)
                        self.auto_permits[index].clear()
                        self.repo_text[index].set('Cần kiểm tra: ' + message[:400])
                        if message != self.last_issue_messages[index]:
                            self.repo_sections[index].set_expanded(True)
                            self.notifications.show(self.configs[index].name, message, kind='error')
                            self.last_issue_messages[index] = message
                    if snapshot:
                        self.repo_issues[index] = snapshot.staged
                        self.snapshots[index] = snapshot
                        if committed:
                            self.last_checkpoint[index] = datetime.now().strftime('%H:%M:%S')
                        excluded = len(snapshot.changes) - len(snapshot.eligible)
                        counts = snapshot.ahead_behind.split()
                        known = len(counts) == 2 and all(value.isdecimal() for value in counts)
                        self.uncommitted_vars[index].set(f'Chưa commit: {len(snapshot.changes)} file')
                        self.pending_push_vars[index].set(f'Chưa push: {counts[0]} commit' if known else 'Chưa push: chưa xác định')
                        self.remote_extra_vars[index].set(f'GitHub có thêm: {counts[1]} commit' if known else 'GitHub: chưa có dữ liệu so sánh')
                        self.pending_push_labels[index].set_kind('warn' if known and int(counts[0]) else 'success' if known else 'neutral')
                        self.uncommitted_labels[index].set_kind('warn' if snapshot.changes else 'success')
                        self.branch_vars[index].set(snapshot.branch or 'DETACHED')
                        self.head_detail_vars[index].set(snapshot.head[:8])
                        self.upstream_detail_vars[index].set(snapshot.upstream or 'chưa có')
                        self.checkpoint_detail_vars[index].set(self.last_checkpoint[index])
                        self.counts_detail_vars[index].set(f'Hợp lệ: {len(snapshot.eligible)} file   |   Bỏ qua: {excluded}   |   Đã stage: {"có" if snapshot.staged else "không"}')
                        self.repo_text[index].set('File đã stage được giữ nguyên; tạm dừng tự commit để bạn kiểm tra.' if snapshot.staged else '')
                        self.last_issue_messages[index] = ''
                    if message:
                        self.log(f'{self.configs[index].name}: {message}')
                        if not disable and kind in {'manual_commit', 'push_result'}:
                            self.notifications.show(self.configs[index].name, message)
            self._update_mode()
            if kind == 'result' and self.auto_start_pending and not self.closing:
                requested = self.auto_start_pending
                self.auto_start_pending = False
                if requested is True:
                    self.resume_all()
                else:
                    self.resume_repositories(requested)
            if self.closing:
                self._destroy()
                return
        self.after_ids['poll'] = self.root.after(100, self._poll)

    def apply_interval(self):
        try:
            seconds = int(self.interval_var.get())
            if not 10 <= seconds <= 3600:
                raise ValueError
        except ValueError:
            self.notifications.show('Khoảng quét không hợp lệ', 'Chọn số giây từ 10 đến 3600.', kind='error')
            return
        path = self.state_dir / 'settings.json'
        temporary = path.with_suffix('.tmp')
        try:
            temporary.write_text(json.dumps({'interval_seconds': seconds}), encoding='utf-8')
            temporary.replace(path)
        except OSError as error:
            self.notifications.show('Không lưu được khoảng quét', redact(str(error)), kind='error')
            return
        self.schedule.interval = seconds
        self.schedule.consume(self.clock())
        self.log(f'Đã đặt khoảng quét: {seconds} giây. Không có thời gian chờ 60 giây.')
        self.notifications.show('Đã cập nhật', f'Quét mỗi {seconds} giây khi app đang mở.')

    def _update_mode(self):
        count = sum(variable.get() for variable in self.auto_vars)
        self.mode_var.set(f'TỰ COMMIT ĐANG BẬT: {count}/{len(self.configs)} REPO • Push vẫn thủ công' if count else 'ĐÃ TẠM DỪNG • Có thể làm mới thủ công')
        self.mode_badge.set_kind('success' if count else 'neutral')
        if not self.busy:
            self.activity_light.set('error' if any(self.repo_issues) else 'ok' if count else 'idle',
                                    'Cần kiểm tra' if any(self.repo_issues) else 'Đang bật' if count else 'Tạm dừng')
            for index, variable in enumerate(self.auto_vars):
                if self.repo_issues[index]:
                    self.repo_lights[index].set('error', 'Cần kiểm tra')
                elif variable.get():
                    self.repo_lights[index].set('ok', 'Tự commit bật')
                else:
                    self.repo_lights[index].set('idle', 'Tạm dừng')

    def toggle_auto(self, index):
        if self.closed or self.closing:
            self.auto_vars[index].set(False)
            self.auto_permits[index].clear()
            return
        if self.auto_vars[index].get() and self.snapshots[index] is None:
            self.auto_vars[index].set(False)
            self.log(f'{self.configs[index].name}: đợi đọc trạng thái thành công trước khi bật.')
        if self.auto_vars[index].get():
            self.auto_permits[index].set()
        else:
            self.auto_permits[index].clear()
        self.schedule.consume(self.clock())
        self._update_mode()

    def resume_all(self):
        unread = [i for i, snapshot in enumerate(self.snapshots) if snapshot is None and not self.repo_issues[i]]
        if unread and not self.busy and not self.closed and not self.closing:
            self.auto_start_pending = True
            self.refresh(unread)
            return
        self.resume_repositories(config.name for config in self.configs)

    def resume_repositories(self, names):
        if self.closed or self.closing:
            return
        names = set(names)
        for index, variable in enumerate(self.auto_vars):
            variable.set(self.configs[index].name in names and self.snapshots[index] is not None)
            if variable.get():
                self.auto_permits[index].set()
            else:
                self.auto_permits[index].clear()
        self.schedule.consume(self.clock())
        self._update_mode()
        enabled = [config.name for config, variable in zip(self.configs, self.auto_vars) if variable.get()]
        self.log(f'Đã bật tự commit cho {len(enabled)}/{len(self.configs)} repo ({", ".join(enabled) or "chưa có"}). Quét mỗi {self.schedule.interval} giây.')

    def pause_all(self):
        self.auto_start_pending = False
        for index, variable in enumerate(self.auto_vars):
            variable.set(False)
            self.auto_permits[index].clear()
        self._update_mode()
        self.log('Đã tạm dừng tự commit. Thao tác đang stage/commit/push sẽ hoàn tất trước khi dừng.')

    def show_changes(self, index):
        def job():
            return self.configs[index].name, self.repositories[index].details()
        self._submit(job, kind='details', indices=[index], label='Đang đọc thay đổi')

    def commit_now(self, index):
        snapshot = self.snapshots[index]
        if not snapshot or self.busy or self.closed or self.closing or self.dialog.active:
            return
        identity = snapshot.identity
        def confirm():
            if self.busy:
                self.notifications.show('Đang xử lý Git', 'Đợi thao tác hiện tại hoàn tất rồi bấm Commit ngay.')
                return False
            flags = [False] * len(self.configs)
            flags[index] = True
            anchors = self._anchors()
            anchors[index] = identity
            return self._submit(lambda: self._cycle([index], flags, anchors, automatic=False),
                                kind='manual_commit', indices=[index], label='Đang commit')
        self.dialog.show_confirm('Commit ngay · ' + self.configs[index].name,
            f'Commit các thay đổi hợp lệ trên nhánh {snapshot.branch}?\n\nFile staged sẵn được giữ nguyên. Thao tác này chỉ tạo commit cục bộ.', confirm)

    def push_now(self, index, *, expected_identity=None, confirmed=False):
        snapshot = self.snapshots[index]
        if self.busy:
            return False
        if not snapshot or self.closed or self.closing or (self.dialog.active and not confirmed):
            return
        if expected_identity is not None and snapshot.identity != expected_identity:
            self.notifications.show('Trạng thái Git đã thay đổi', 'Kiểm tra nhánh và HEAD rồi bấm Push lại.', kind='error')
            return
        identity = snapshot.identity
        def job():
            message = self.repositories[index].push(expected_identity=identity)
            return [(index, self.repositories[index].scan(automatic=True), message, False, False)]
        self.log(f'{self.configs[index].name}: đang Push theo yêu cầu của bạn…')
        return self._submit(job, kind='push_result', indices=[index], label='Đang Push')

    def open_main_gameplay(self):
        self.gameplay_process = self._launch_godot(
            None, 'gameplay chính', 'godot-gameplay.log', self.gameplay_process
        )

    def open_mechanic_lab(self):
        self.mechanic_lab_process = self._launch_godot(
            'mechanic-lab', 'MechanicLab', 'godot-mechanic-lab.log', self.mechanic_lab_process
        )

    def open_the_creek(self):
        self.the_creek_process = self._launch_godot(
            'the-creek', GODOT_SCENE_LABELS['the-creek'], 'godot-the-creek.log', self.the_creek_process
        )

    def open_building_lab(self):
        self.building_lab_process = self._launch_godot(
            'building-lab', GODOT_SCENE_LABELS['building-lab'], 'godot-building-lab.log', self.building_lab_process
        )

    def open_evergreen_lab(self):
        self.evergreen_lab_process = self._launch_godot(
            'evergreen-lab', GODOT_SCENE_LABELS['evergreen-lab'], 'godot-evergreen-lab.log', self.evergreen_lab_process
        )

    def open_art_direction_lab(self):
        self.art_direction_lab_process = self._launch_godot(
            'art-direction-lab', GODOT_SCENE_LABELS['art-direction-lab'], 'godot-art-direction-lab.log', self.art_direction_lab_process
        )

    def open_art_direction_v3(self):
        self.art_direction_v3_process = self._launch_godot(
            'art-direction-v3', GODOT_SCENE_LABELS['art-direction-v3'], 'godot-art-direction-v3.log', self.art_direction_v3_process
        )

    def open_art_direction_v2(self):
        self.art_direction_v2_process = self._launch_godot(
            'art-direction-v2', GODOT_SCENE_LABELS['art-direction-v2'], 'godot-art-direction-v2.log', self.art_direction_v2_process
        )

    def open_wilderness(self):
        self.wilderness_process = self._launch_godot(
            'wilderness', GODOT_SCENE_LABELS['wilderness'], 'godot-wilderness.log', self.wilderness_process
        )

    def open_map_and_gameplay(self):
        self.map_and_gameplay_process = self._launch_godot(
            'map-and-gameplay', GODOT_SCENE_LABELS['map-and-gameplay'], 'godot-map-and-gameplay.log',
            self.map_and_gameplay_process
        )

    def open_first_morning(self):
        self.first_morning_process = self._launch_godot(
            'first-morning', GODOT_SCENE_LABELS['first-morning'], 'godot-first-morning.log', self.first_morning_process
        )

    def open_architecture(self):
        self.architecture_process = self._launch_godot(
            'architecture', GODOT_SCENE_LABELS['architecture'], 'godot-architecture.log', self.architecture_process
        )

    def open_eastgate(self):
        self.eastgate_process = self._launch_godot(
            'eastgate', GODOT_SCENE_LABELS['eastgate'], 'godot-eastgate.log', self.eastgate_process
        )

    def open_greyford_v2(self):
        self.greyford_v2_process = self._launch_godot(
            'greyford-v2', GODOT_SCENE_LABELS['greyford-v2'], 'godot-greyford-v2.log', self.greyford_v2_process
        )

    def open_greyford_lab(self):
        self.greyford_lab_process = self._launch_godot(
            'greyford-lab', GODOT_SCENE_LABELS['greyford-lab'], 'godot-greyford-lab.log', self.greyford_lab_process
        )

    def _launch_godot(self, scene, label, log_file, process):
        if self.closed or self.closing or self.dialog.active:
            return process
        if process is not None and process.poll() is None:
            self.notifications.show(f'{label} đang chạy', 'Dùng cửa sổ Godot đã mở.')
            return process
        try:
            command = godot_command(find_tool('godot'), scene=scene, editor=False, headless=False)
            with (self.state_dir / log_file).open('wb') as output:
                process = Popen(command, cwd=ROOT, stdin=DEVNULL, stdout=output, stderr=STDOUT)
        except (OSError, ValueError) as error:
            self.log(f'Không mở được {label}: {error}')
            self.notifications.show(f'Không mở được {label}', redact(str(error)), kind='error')
            return None
        self.log(f'Đã chạy {label} trong Godot (PID {process.pid}).')
        return process

    def set_mcp_auto(self, enabled):
        if self.closed or self.closing or self.mcp_pending:
            self.mcp_enabled.set(self.mcp_auto.enabled)
            return
        self.mcp_pending = True
        self.mcp_enabled.set(enabled)
        auto, events = self.mcp_auto, self.bridge_monitor.events

        def update():
            error = ''
            try:
                auto.configure(enabled)
            except OSError as exc:
                error = str(exc)
            events.put(('mcp_auto', (auto.enabled, error)))
        threading.Thread(target=update, name='mcp-login-setting').start()

    def start_blender(self):
        if not self.closed and not self.closing and self.bridge_start_until is None:
            self.bridge_start_until = self.clock() + 60
            self.blender_light.set('working', 'Đang xử lý yêu cầu…')
            self.bridge_monitor.request_start()

    @property
    def bridge_starting(self):
        return self.bridge_start_until is not None

    def open_blender_view(self, key):
        if self.closed or self.closing:
            return
        label = VIEW_LABELS.get(key, 'Blender')
        try:
            self.view_launcher.auto_connect = self.mcp_enabled.get() and not self.mcp_pending
            pid = self.view_launcher.open(key)
            self.log(f'Đã mở {label} (PID {pid}).')
            if self.view_launcher.auto_connect and self.bridge_status.connected:
                self.notifications.show('Kiểm tra cửa sổ Blender', f'Đã mở {label} · PID {pid}. Xem PID đang kết nối ở thẻ Blender MCP.')
        except (OSError, ValueError) as error:
            self.log(f'Không mở được {label}: {error}')
            self.notifications.show('Không mở được ' + label, redact(str(error)), kind='error')

    def copy_blender_view_path(self, key, *, browser=False):
        self._copy_path(VIEW_LABELS.get(key, 'Blender'), 'Blender',
                        lambda: self.view_launcher.blend_path(key), browser=browser)

    def copy_godot_scene_path(self, key, *, browser=False):
        label = GODOT_SCENE_LABELS.get(key, 'Godot')
        self._copy_path(label, 'Godot', lambda: godot_scene_path(key), browser=browser)

    def _copy_path(self, label, tool, get_path, *, browser):
        if self.closed or self.closing:
            return
        try:
            path = get_path()
            if not browser:
                self.root.clipboard_clear()
                self.root.clipboard_append(str(path))
                self.root.update_idletasks()
            self.log(f'Đã copy path {label}.')
            self.notifications.show(f'Đường dẫn {tool}' if browser else 'Đã copy đường dẫn', str(path),
                                    kind='copy' if browser else 'info')
        except (OSError, ValueError, tk.TclError) as error:
            self.log(f'Không copy được path {label}: {error}')
            self.notifications.show('Không copy được đường dẫn', redact(str(error)), kind='error')

    def refresh_blender(self):
        if not self.closed and not self.closing:
            self.bridge_monitor.refresh()

    def _poll_blender(self):
        if self.bridge_start_until is not None and self.clock() >= self.bridge_start_until:
            self.bridge_start_until = None
            self.notifications.show('Blender MCP chưa kết nối', 'Xem nhật ký MCP hoặc bấm Kiểm tra kết nối.', kind='error')
        while True:
            try:
                kind, value = self.bridge_monitor.events.get_nowait()
            except queue.Empty:
                return
            if kind == 'mcp_auto':
                self.mcp_pending = False
                enabled, error = value
                self.mcp_enabled.set(enabled)
                text = error or ('Đã bật tự kết nối khi đăng nhập Windows.' if enabled else
                                 'Đã tắt tự kết nối. Phiên Blender và server đang chạy vẫn được giữ.')
                self.log('Blender MCP: ' + text)
                self.notifications.show('Blender MCP', text, kind='error' if error else 'success')
            elif kind == 'message':
                self.log('Blender MCP: ' + value)
            elif kind == 'start_error':
                self.bridge_start_until = None
                self.log('Blender MCP: ' + value)
                self.notifications.show('Không chạy được Blender MCP', value, kind='error')
            else:
                self.bridge_status = value
                if value.connected:
                    self.bridge_start_until = None
                color = 'ok' if value.connected else 'working' if value.server_ready or value.blender_ready else 'idle'
                self.blender_light.set(color, value.label)
                stamp = datetime.now().strftime('%H:%M:%S')
                self.bridge_detail.set(f'{value.detail}  •  Cập nhật {stamp}')

    def close(self):
        if self.closed:
            return
        self.pause_all()
        self.closing = True
        self.bridge_monitor.close()
        if self.busy:
            self.mode_var.set('ĐANG ĐÓNG • Đợi thao tác Git hiện tại hoàn tất; không chạy lượt mới')
        else:
            self._destroy()

    def _destroy(self):
        self.closed = True
        self.dialog.close()
        self.notifications.close()
        for timer in self.after_ids.values():
            try:
                self.root.after_cancel(timer)
            except tk.TclError:
                pass
        for handler in self.logger.handlers:
            handler.close()
        self.root.destroy()


def default_configs(repository):
    return [
        RepoConfig('GameAssetFactory', repository,
                   'https://github.com/Tin0709/Sub-GameAssetFactory.git', skip_lfs_in_auto=True),
        RepoConfig('TaCZ Research', repository.parent / 'TaCZ-Research', 'https://github.com/Tin0709/TaCZ-Research.git', require_private=True),
    ]


def main(auto_commit=False, auto_repos=(), native_ui=False):
    if os.name == 'nt':
        import ctypes
        ctypes.windll.shell32.SetCurrentProcessExplicitAppUserModelID('Tin0709.GAFGitCheckpointManager')
    root = tk.Tk()
    root.withdraw()
    state_dir = Path(os.environ.get('LOCALAPPDATA', str(Path.home() / '.local' / 'state'))) / 'GAFGitCheckpointManager'
    try:
        instance = SingleInstance(state_dir / 'manager.lock', identity='Local\\Tin0709.GAFGitCheckpointManager')
    except RuntimeError:
        # Reuse the existing application instead of opening a native dialog.
        if os.name == 'nt':
            import ctypes
            user32 = ctypes.windll.user32
            user32.FindWindowW.restype = ctypes.c_void_p
            user32.FindWindowW.argtypes = [ctypes.c_wchar_p, ctypes.c_wchar_p]
            user32.ShowWindow.argtypes = [ctypes.c_void_p, ctypes.c_int]
            user32.SetForegroundWindow.argtypes = [ctypes.c_void_p]
            window = (user32.FindWindowW(None, 'DevDock')
                      or user32.FindWindowW(None, 'Git Checkpoint Manager — GameAssetFactory & MD2'))
            if window:
                user32.ShowWindow(window, 9)
                user32.SetForegroundWindow(window)
        root.destroy()
        return
    repository = Path(__file__).resolve().parents[2]
    configs = default_configs(repository)
    unknown = set(auto_repos) - {config.name for config in configs}
    if unknown:
        instance.close()
        root.destroy()
        raise ValueError('Unknown auto-commit repositories: ' + ', '.join(sorted(unknown)))
    window = None
    try:
        from .web_ui import WebWindow, find_browser
        app = CheckpointApp(root, configs, state_dir, start_auto=True if auto_commit else tuple(auto_repos))
        browser = None if native_ui else find_browser()
        if browser is not None:
            try:
                window = WebWindow(app, browser)
            except OSError as error:
                app.log('Không mở được giao diện Liquid Glass: ' + str(error))
        if window is None:
            root.deiconify()
        root.mainloop()
    finally:
        if window is not None:
            window.close()
        instance.close()


if __name__ == '__main__':
    main()
