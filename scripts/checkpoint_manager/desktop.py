"""A visible desktop UI. Only opted-in working copies can create checkpoints."""
from collections import deque
from concurrent.futures import ThreadPoolExecutor
from dataclasses import replace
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
from .remote_probe import RemoteProbe

from .core import AutoSchedule, FilesChanging, GAF_REMOTE, GitBusy, GitRepository, RepoBlocked, RepoConfig, RepoError, redact
from .blender_bridge import BlenderBridge, BridgeMonitor, BridgeStatus
from .mcp_auto import AutoConnect
from .blender_views import BlenderViewLauncher, VIEW_LABELS


CP13_ROOT = ROOT.parent / 'GameAssetFactory-CP13'
CP13_SCENE = 'res://scenes/dev/world/World.tscn'
GODOT_SCENE_LABELS = {'creek-cp14': 'The Creek CP14', 'creek-cp13': 'The Creek CP13+',
                      'godot': 'gameplay chính', 'mechanic-lab': 'MechanicLab', 'the-creek': 'The Creek', 'building-lab': 'Building',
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
    elif key in ('creek-cp13', 'creek-cp14'):
        project = CP13_ROOT / 'game_mobile_3d'
        resource = CP13_SCENE if key == 'creek-cp13' else SCENES['architecture']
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
            interval, settings = 10, {}
        if not isinstance(settings.get('repositories', {}), dict):
            settings = {}
        self.settings = settings
        self.restore_saved = not start_auto and 'repositories' in settings
        self.remote_probe = RemoteProbe()
        self.scanned = ['—'] * len(configs)
        self.duration = [0] * len(configs)
        self.retry_at = [0.] * len(configs)
        self.attempts = [0] * len(configs)
        self.retry_reason = [''] * len(configs)
        self.blocked = [''] * len(configs)
        self.schedule = AutoSchedule(interval, now=clock())
        self.repositories = [GitRepository(config) for config in self.configs]
        self.snapshots = [None] * len(configs)
        self.last_checkpoint = ['—'] * len(configs)
        self.auto_vars = [tk.BooleanVar(root, False) for _ in configs]
        # Independent, machine-local opt-ins. A new worktree never inherits main's permission.
        self.push_enabled = [tk.BooleanVar(root, bool(c.push_setting and settings.get(c.push_setting) is True))
                             for c in configs]
        self.push_permits = [threading.Event() for _ in configs]
        for enabled, permit in zip(self.push_enabled, self.push_permits):
            if enabled.get():
                permit.set()
        self.push_retry = [0.] * len(configs)
        self.push_note = [''] * len(configs)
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
        self.auto_start_pending = start_auto or (('__restore__',) if self.restore_saved else False)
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
        self.creek_cp13_process = None
        self.creek_cp14_process = None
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
        self.log('Đang đọc từng thư mục để khôi phục tự commit.')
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
        # Read concurrently, but allow only one writer at a time. No Tk calls on workers.
        def read(index):
            started = time.monotonic()
            try:
                snapshot = self.repositories[index].scan(automatic=automatic)
                return snapshot, None, time.monotonic() - started
            except Exception as error:
                return None, error, time.monotonic() - started

        rows = []
        with ThreadPoolExecutor(max_workers=4, thread_name_prefix='devdock-read') as pool:
            scans = {i: pool.submit(read, i) for i in indices}
            for index, future in scans.items():
                repository = self.repositories[index]
                before, error, read_seconds = future.result()
                started = time.monotonic()
                snap, message, disable, committed, retry = before, '', False, False, False
                allowed = auto_flags[index] and (permits is None or permits[index].is_set())
                try:
                    if error:
                        raise error
                    if allowed:
                        snap = repository.checkpoint(expected_identity=anchors[index],
                                                     automatic=automatic, initial=before)
                        committed = snap.head != before.head
                        if committed:
                            message = f'Checkpoint {snap.head[:8]}'
                        if snap.deferred:
                            message += f' · Còn {snap.deferred} file đang ghi.'
                            retry = True
                except (GitBusy, FilesChanging) as exc:
                    message = str(exc)
                    retry = automatic and allowed
                    # A manual request is never converted to an automatic retry.
                except Exception as exc:
                    message, disable = redact(str(exc)), True
                    if before is not None:
                        # A failed hook can leave staged work. Display its real state.
                        try:
                            snap = repository.scan(automatic=True)
                        except Exception:
                            snap = None
                push_note = None
                if (automatic and allowed and not disable and (committed or not retry) and snap and permits
                        and self.push_permits[index].is_set() and permits[index].is_set()
                        and repository.due_for_push(snap) and time.monotonic() >= self.push_retry[index]):
                    # A remote failure must never disable local checkpoints or spin each tick.
                    def permitted():
                        return self.push_permits[index].is_set() and permits[index].is_set()
                    try:
                        report = repository.push(expected_identity=snap.identity, automatic_permit=permitted)
                        push_note = 'Đã tự push ' + snap.head[:8]
                        self.push_retry[index] = 0.
                        message = (message + ' · ' if message else '') + push_note + ' · ' + report
                        try:
                            updated = repository.scan(automatic=True)
                            if updated.identity != snap.identity or updated.staged:
                                disable = True
                                message += ' · HEAD hoặc index thay đổi trong lúc push. Kiểm tra trước khi bật lại.'
                            snap = updated
                        except Exception as read_error:
                            message += ' · Chưa đọc lại được trạng thái: ' + redact(str(read_error))
                            snap, disable = None, True
                    except Exception as exc:
                        self.push_retry[index] = time.monotonic() + 180
                        push_note = 'Tự push tạm dừng · ' + redact(str(exc))[:280]
                        message = (message + ' · ' if message else '') + push_note
                elapsed = round((read_seconds + time.monotonic() - started) * 1000)
                rows.append((index, snap, message, disable, committed, retry, elapsed, push_note))
        return rows

    def _anchors(self):
        return [s.identity if s else None for s in self.snapshots]

    def refresh(self, indices=None):
        indices = tuple(range(len(self.configs))) if indices is None else tuple(indices)
        anchors = self._anchors()
        self._submit(lambda: self._cycle(indices, [False] * len(self.configs), anchors), indices=indices)

    def refresh_startup(self):
        self.refresh()

    def refresh_repository(self, index):
        self.refresh([index])

    def remaining(self):
        now = self.clock()
        due = [self.schedule.last + self.schedule.interval]
        due.extend(at for i, at in enumerate(self.retry_at) if at and self.auto_permits[i].is_set())
        return max(0, min(due) - now)

    def tick(self):
        if self.closed or self.closing:
            return
        now = self.clock()
        for i, deadline in enumerate(self.retry_at):
            snap = self.snapshots[i]
            remote, stale = self.remote_probe.label(self.repositories[i], snap)
            if remote:
                counts = snap.ahead_behind.split()
                if stale:
                    self.pending_push_vars[i].set('Chưa push: —')
                self.remote_extra_vars[i].set(remote if stale or len(counts) != 2 else f'+{counts[1]} · {remote}')
            if deadline:
                self.repo_text[i].set(f'{self.retry_reason[i]} · Thử lại sau {max(0, int(deadline - now + .99))}s')
        status = 'Đang thực hiện thao tác Git…' if self.busy else f'Lượt quét tiếp theo: {self.remaining():.0f}s'
        self.countdown_var.set(status)
        if self.busy or self.dialog.active:
            return
        full = self.schedule.due(now)
        indices = [i for i in range(len(self.configs)) if full or (self.retry_at[i] and now >= self.retry_at[i])]
        if not indices:
            return
        flags = [v.get() and now >= self.retry_at[i] for i, v in enumerate(self.auto_vars)]
        anchors = self._anchors()
        if self._submit(lambda: self._cycle(indices, flags, anchors, self.auto_permits),
                        kind='auto_cycle', indices=indices) and full:
            self.schedule.consume(now)

    def _heartbeat(self):
        if not self.closed:
            self.tick()
            self.after_ids['heartbeat'] = self.root.after(500, self._heartbeat)

    def _record(self, index, snapshot, message, disable, committed, retry=False, elapsed=None, push_note=None, *, kind):
        if self.configs[index].supports_auto_push:
            if push_note is not None:
                self.push_note[index] = push_note
            elif kind == 'push_result' or (snapshot and not self.repositories[index].due_for_push(snapshot)):
                self.push_note[index] = ''
        enabled = self.auto_vars[index].get()
        previous = self.snapshots[index]
        # A read-only refresh must not silently authorize an external HEAD change.
        if enabled and snapshot and previous and not committed and not disable:
            if snapshot.identity != previous.identity or snapshot.staged:
                disable, retry = True, False
                message = ('Đã có file staged. Kiểm tra index trước khi bật lại.' if snapshot.staged else
                           'Nhánh hoặc HEAD đã đổi ngoài app. Kiểm tra trước khi bật lại.')
        if disable:
            self.auto_vars[index].set(False)
            self.auto_permits[index].clear()
            self._reset_retry(index)
            self.blocked[index] = message
            if enabled or self.closing:
                self._save_settings(disable=index)
        elif retry and enabled:
            self.attempts[index] += 1
            delay = min(30, 2 ** min(self.attempts[index], 5))
            self.retry_at[index] = self.clock() + delay
            self.retry_reason[index] = message
        elif committed or (kind == 'auto_cycle' and self.clock() >= self.retry_at[index]):
            self._reset_retry(index)
        if elapsed is not None:
            self.duration[index] = elapsed
        if snapshot is None:
            self.snapshots[index] = None
            for var in (self.uncommitted_vars, self.pending_push_vars, self.remote_extra_vars,
                        self.branch_vars, self.head_detail_vars, self.upstream_detail_vars, self.counts_detail_vars):
                var[index].set('—')
        else:
            self.scanned[index] = datetime.now().strftime('%H:%M:%S')
            self.snapshots[index] = snapshot
            self.remote_probe.observe(self.repositories[index], snapshot, refresh=bool(push_note) or kind in {'result', 'push_result'})
            if committed:
                self.last_checkpoint[index] = self.scanned[index]
            excluded = len(snapshot.changes) - len(snapshot.eligible)
            counts = snapshot.ahead_behind.split()
            known = len(counts) == 2 and all(value.isdecimal() for value in counts)
            self.uncommitted_vars[index].set(f'Chưa commit: {len(snapshot.changes)} file')
            self.pending_push_vars[index].set(f'Chưa push: {counts[0]} commit' if known else 'Chưa push: —')
            self.remote_extra_vars[index].set(f'Upstream thêm: {counts[1]} commit' if known else 'Chưa có đối chiếu')
            self.pending_push_labels[index].set_kind('warn' if known and int(counts[0]) else 'success' if known else 'neutral')
            self.uncommitted_labels[index].set_kind('warn' if snapshot.changes else 'success')
            self.branch_vars[index].set(snapshot.branch or 'DETACHED')
            self.head_detail_vars[index].set(snapshot.head[:8])
            self.upstream_detail_vars[index].set(snapshot.upstream or 'chưa có')
            self.checkpoint_detail_vars[index].set(self.last_checkpoint[index])
            self.counts_detail_vars[index].set(f'Hợp lệ: {len(snapshot.eligible)} file   |   Bỏ qua: {excluded}   |   Đã stage: {"có" if snapshot.staged else "không"}')
        issue = self.blocked[index] or ('Đã có file staged. Kiểm tra index.' if snapshot and snapshot.staged else '')
        self.repo_issues[index] = bool(issue)
        detail = issue or self.retry_reason[index]
        self.repo_text[index].set(f'Quét {self.scanned[index]} · {self.duration[index]} ms   {detail}')
        if message and (committed or message != self.last_issue_messages[index]):
            self.log(f'{self.configs[index].name}: {message}')
            if disable or kind in {'manual_commit', 'push_result'}:
                self.notifications.show(self.configs[index].name, message, kind='error' if disable else 'info')
        self.last_issue_messages[index] = detail
        if committed and snapshot and not disable and (enabled or self.closing):
            self._save_settings(completed=index)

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
            if kind == 'error':
                for index in self.busy_indices:
                    self._record(index, None, value, True, False, kind=kind)
            elif kind == 'details':
                title, text = value
                self.dialog.show_details(title, text)
            else:
                for row in value:
                    self._record(*row, kind=kind)
            self._update_mode()
            if kind == 'result' and self.auto_start_pending and not self.closing:
                requested = self.auto_start_pending
                self.auto_start_pending = False
                self._restore(requested)
            if self.closing:
                self._destroy()
                return
        self.after_ids['poll'] = self.root.after(100, self._poll)

    def toggle_push(self, index, enabled):
        config = self.configs[index]
        if not config.supports_auto_push:
            return
        permit = self.push_permits[index]
        previous = permit.is_set()
        self.push_enabled[index].set(enabled)
        if not self._save_settings():
            self.push_enabled[index].set(previous)
            return
        if enabled:
            permit.set()
        else:
            permit.clear()
        self.push_note[index] = ''
        self.push_retry[index] = 0.
        self.log(config.name + ': ' + (f'Tự push {config.push_branch} mỗi 50 commit khi bật tự commit.'
                                       if enabled else 'Chỉ push thủ công.'))

    def _reset_retry(self, i):
        self.retry_at[i] = self.attempts[i] = 0
        self.retry_reason[i] = ''

    def _save_settings(self, seconds=None, disable=None, completed=None):
        if self.closing and disable is None and completed is None:
            return False
        path = self.state_dir / 'settings.json'
        temporary = path.with_suffix('.tmp')
        prefs = dict(self.settings.get('repositories', {}))
        for i, repo in enumerate(self.repositories):
            key = str(repo.path)
            if self.closing and i != disable:
                if i == completed and prefs.get(key, {}).get('enabled'):
                    prefs[key] = dict(enabled=True, branch=self.snapshots[i].branch, head=self.snapshots[i].head)
                continue
            snap = self.snapshots[i]
            if self.auto_vars[i].get() and snap and i != disable:
                prefs[key] = dict(enabled=True, branch=snap.branch, head=snap.head)
            else:
                prefs[key] = dict(enabled=False)
        values = dict(self.settings, interval_seconds=seconds or self.schedule.interval, repositories=prefs)
        for config, enabled in zip(self.configs, self.push_enabled):
            if config.push_setting:
                values[config.push_setting] = enabled.get()
        try:
            temporary.write_text(json.dumps(values, ensure_ascii=False), encoding='utf-8')
            temporary.replace(path)
        except OSError as error:
            self.notifications.show('Không lưu được thiết lập', redact(str(error)), kind='error')
            return False
        self.settings = values
        return True

    def _restore(self, requested):
        if requested is True:
            self.resume_all()
            return
        names = set(requested)
        if self.restore_saved:
            for i, repo in enumerate(self.repositories):
                saved = self.settings.get('repositories', {}).get(str(repo.path))
                if not isinstance(saved, dict):
                    continue
                names.discard(repo.config.name)
                if saved.get('enabled') is True:
                    snap = self.snapshots[i]
                    if snap and snap.identity == (saved.get('branch'), saved.get('head')) and not snap.staged:
                        names.add(repo.config.name)
                    elif snap:
                        reason = 'HEAD, nhánh hoặc index đã đổi khi đóng app. Kiểm tra rồi bật lại.'
                        self.blocked[i] = reason
                        self.repo_issues[i] = True
                        self.repo_text[i].set(reason)
                        self.log(f'{repo.config.name}: {reason}')
        self.resume_repositories(names)

    def apply_interval(self):
        try:
            seconds = int(self.interval_var.get())
            if not 10 <= seconds <= 3600:
                raise ValueError
        except ValueError:
            self.notifications.show('Khoảng quét không hợp lệ', 'Chọn số giây từ 10 đến 3600.', kind='error')
            return
        if not self._save_settings(seconds):
            return
        self.schedule.interval = seconds
        self.schedule.consume(self.clock())
        self.log(f'Đã đặt khoảng quét: {seconds} giây. Không có thời gian chờ 60 giây.')
        self.notifications.show('Đã cập nhật', f'Quét mỗi {seconds} giây khi app đang mở.')

    def _update_mode(self):
        count = sum(variable.get() for variable in self.auto_vars)
        self.mode_var.set(f'TỰ COMMIT ĐANG BẬT: {count}/{len(self.configs)} REPO' if count else 'ĐÃ TẠM DỪNG • Có thể làm mới thủ công')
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
        self._reset_retry(index)
        snapshot = self.snapshots[index]
        if self.auto_vars[index].get() and (not snapshot or not snapshot.branch or snapshot.staged):
            self.auto_vars[index].set(False)
            self.log(f'{self.configs[index].name}: cần có nhánh hợp lệ và index trống trước khi bật.')
        if self.auto_vars[index].get():
            self.blocked[index] = ''
            self.repo_issues[index] = False
            self.repo_text[index].set('')
            self.auto_permits[index].set()
        else:
            self.auto_permits[index].clear()
        self._save_settings()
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
            snapshot = self.snapshots[index]
            variable.set(bool(self.configs[index].name in names and snapshot and snapshot.branch and not snapshot.staged))
            self._reset_retry(index)
            if variable.get():
                self.blocked[index] = ''
                self.repo_issues[index] = False
                self.repo_text[index].set('')
                self.auto_permits[index].set()
            else:
                self.auto_permits[index].clear()
        self.schedule.consume(self.clock())
        self._save_settings()
        self._update_mode()
        enabled = [config.name for config, variable in zip(self.configs, self.auto_vars) if variable.get()]
        self.log(f'Đã bật tự commit cho {len(enabled)}/{len(self.configs)} repo ({", ".join(enabled) or "chưa có"}). Quét mỗi {self.schedule.interval} giây.')

    def pause_all(self):
        self.auto_start_pending = False
        for index, variable in enumerate(self.auto_vars):
            variable.set(False)
            self._reset_retry(index)
            self.auto_permits[index].clear()
        self._save_settings()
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
        _, stale = self.remote_probe.label(self.repositories[index], snapshot)
        if not snapshot.upstream or stale:
            self.notifications.show('Chưa thể Push', 'Hãy kiểm tra upstream và đồng bộ trước.', kind='error')
            return False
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

    def open_creek_cp13(self):
        self.creek_cp13_process = self._launch_godot(
            CP13_SCENE, GODOT_SCENE_LABELS['creek-cp13'], 'godot-creek-cp13.log',
            self.creek_cp13_process, project_root=CP13_ROOT
        )

    def open_creek_cp14(self):
        self.creek_cp14_process = self._launch_godot(
            'architecture', GODOT_SCENE_LABELS['creek-cp14'], 'godot-creek-cp14.log',
            self.creek_cp14_process, project_root=CP13_ROOT, scene_args=('--creek', '--cp14')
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

    def _launch_godot(self, scene, label, log_file, process, *, project_root=ROOT, scene_args=()):
        if self.closed or self.closing or self.dialog.active:
            return process
        if process is not None and process.poll() is None:
            self.notifications.show(f'{label} đang chạy', 'Dùng cửa sổ Godot đã mở.')
            return process
        try:
            command = godot_command(find_tool('godot'), scene=scene, editor=False, headless=False,
                                    project_root=project_root)
            if scene_args:
                command.extend(('--', *scene_args))
            with (self.state_dir / log_file).open('wb') as output:
                process = Popen(command, cwd=project_root, stdin=DEVNULL, stdout=output, stderr=STDOUT)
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
        self.closing = True
        self.pause_all()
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
    configs = [
        RepoConfig('GameAssetFactory', repository,
                   GAF_REMOTE, skip_lfs_in_auto=True),
        RepoConfig('TaCZ Research', repository.parent / 'TaCZ-Research', 'https://github.com/Tin0709/TaCZ-Research.git', require_private=True),
    ]
    # Discover only siblings actually registered in this GAF repository.
    if (repository / '.git').exists():
        try:
            rows = GitRepository(configs[0])._run('worktree', 'list', '--porcelain', '-z').stdout.split(b'\0')
        except RepoError:
            rows = ()
        for row in rows:
            if not row.startswith(b'worktree '):
                continue
            path = Path(os.fsdecode(row[9:])).resolve()
            if (path.parent == repository.resolve().parent and path != repository.resolve()
                    and path != configs[1].path and (path / '.git').is_file()):
                configs.append(replace(configs[0], name=path.name, path=path, linked=True))
    return configs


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
        # The original desktop shortcut specifies TaCZ as the first-run default.
        # Once choices have been saved it must not silently override them.
        if tuple(auto_repos) == ('TaCZ Research',):
            try:
                if 'repositories' in json.loads((state_dir / 'settings.json').read_text(encoding='utf-8')):
                    auto_repos = ()
            except (OSError, ValueError, TypeError):
                pass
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
