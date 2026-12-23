"""Opt-in Windows sign-in shortcut and recovery for the local DevDock bridge."""
import ctypes
import os
from pathlib import Path
import subprocess
import sys
import time

from dev import ROOT
from .blender_bridge import BridgeError


def startup_folder():
    folder = ctypes.create_unicode_buffer(260)
    if ctypes.windll.shell32.SHGetFolderPathW(None, 7, None, 0, folder) != 0 or not folder.value:
        raise OSError('Không tìm thấy thư mục Startup của tài khoản Windows.')
    return Path(folder.value)


class AutoConnect:
    def __init__(self, state_dir, startup=None):
        self.state = Path(state_dir)
        self.helper = ROOT / 'scripts/devdock_mcp.py'
        self.python = Path(sys.executable).with_name('pythonw.exe')
        self.shortcut = None
        if os.name == 'nt':
            self.shortcut = (startup or startup_folder()) / 'DevDock - Blender MCP.lnk'

    @property
    def enabled(self):
        return self.shortcut is not None and self.shortcut.is_file()

    def launch(self):
        if self.enabled:
            subprocess.Popen([str(self.python), str(self.helper)], cwd=ROOT,
                             creationflags=subprocess.CREATE_NO_WINDOW, stdin=subprocess.DEVNULL,
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    def configure(self, enable):
        if self.shortcut is None:
            raise OSError('Tự kết nối khi đăng nhập chỉ hỗ trợ Windows.')
        if not enable:
            self.shortcut.unlink(missing_ok=True)
            return
        if not self.python.is_file() or not self.helper.is_file():
            raise OSError('Thiếu pythonw hoặc chương trình tự kết nối DevDock.')
        self.state.mkdir(exist_ok=True, parents=True)
        self.shortcut.parent.mkdir(exist_ok=True, parents=True)
        # Keep the command in the link short. Windows may truncate embedded scripts.
        temp = self.state / 'mcp-new.lnk'
        env = dict(os.environ, DD_LINK=str(temp), DD_PY=str(self.python), DD_SCRIPT=str(self.helper),
                   DD_ROOT=str(ROOT))
        script = """
$ErrorActionPreference = 'Stop'
$link = (New-Object -ComObject WScript.Shell).CreateShortcut($env:DD_LINK)
$link.TargetPath = $env:DD_PY
$link.Arguments = '"' + $env:DD_SCRIPT + '"'
$link.WorkingDirectory = $env:DD_ROOT
$link.Description = 'DevDock - Blender MCP'
$link.Save()
$check = (New-Object -ComObject WScript.Shell).CreateShortcut($env:DD_LINK)
if ($check.TargetPath -ne $env:DD_PY -or $check.Arguments -ne $link.Arguments) {exit 1}
"""
        ps = Path(os.environ['SystemRoot']) / 'System32/WindowsPowerShell/v1.0/powershell.exe'
        try:
            subprocess.run([str(ps), '-NoProfile', '-NonInteractive', '-Command', script],
                           env=env, creationflags=subprocess.CREATE_NO_WINDOW, timeout=10, check=True,
                           stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            temp.replace(self.shortcut)
        except subprocess.SubprocessError as exc:
            raise OSError('Không tạo được lối tắt đăng nhập Windows.') from exc
        finally:
            temp.unlink(missing_ok=True)
        self.launch()


def blender_open():
    # Check even if the bridge is not yet listening (large .blend, render, startup).
    result = subprocess.run([str(Path(os.environ['SystemRoot']) / 'System32/tasklist.exe'),
                             '/FI', 'IMAGENAME eq blender.exe', '/NH', '/FO', 'CSV'],
                            capture_output=True, timeout=6, creationflags=subprocess.CREATE_NO_WINDOW)
    if result.returncode:
        raise BridgeError('Chưa đọc được danh sách tiến trình Blender.')
    return b'"blender.exe"' in result.stdout.lower()


class Recovery:
    """Single worker. Don't replace a busy endpoint or restart a user's Blender."""
    def __init__(self, bridge, running=blender_open):
        self.bridge = bridge
        self.running = running
        self.retry_at = 0.
        self.delay = 9.
        self.misses = 0
        self.verified = False

    def tick(self, now):
        b = self.bridge
        http = b._port_open()
        addon = b._listener_open(b.config.addon_host, b.config.addon_port, b.config.timeout)
        if http and addon:
            self.misses = 0
            if not self.verified:
                status = b.probe()
                self.verified = status.connected
                if not self.verified:
                    return status.label
            self.delay = 9.
            self.retry_at = 0.
            return 'Đã kết nối Blender'
        self.verified = False
        self.misses += 1
        # Let a starting app or a handoff between two documents finish first.
        if self.misses < 2 or now < self.retry_at:
            return 'Chờ kết nối'
        self.retry_at = now + self.delay
        self.delay = min(90., self.delay * 2.)
        if addon or self.running():
            if not http:
                return b.start(quiet=True)
            return 'Chờ Blender hiện tại bật cầu nối'
        return b.start_setup(minimized=True)


def watch(auto, bridge, logger):
    recovery = Recovery(bridge)
    last = ''
    while auto.enabled:
        try:
            message = recovery.tick(time.monotonic())
        except (OSError, BridgeError, subprocess.SubprocessError) as exc:
            message = str(exc)
        if message != last:
            logger.info(message)
            last = message
        time.sleep(3)
