"""Start the installed Blender Lab MCP1.0.3 bridge on loopback; no file saves."""
import importlib.util
import errno
import os
from pathlib import Path
import sys
import types
import bpy
import socket
import time

addon = Path(os.environ.get('BLENDER_MCP_ADDON',
    str(Path(bpy.utils.user_resource('CONFIG')).parent / 'extensions/user_default/mcp'))).expanduser()
source = addon / 'mcp_to_blender_server.py'
if not source.is_file():
    raise RuntimeError('Install Blender Lab MCP1.0.3 or set BLENDER_MCP_ADDON to its add-on folder.')
host = os.environ.get('BLENDER_MCP_HOST', 'localhost')
if host not in ['localhost', '127.0.0.1']:
    raise ValueError('Blender Lab MCP1.0.3 uses IPv4; select localhost or127.0.0.1.')
port = int(os.environ.get('BLENDER_MCP_PORT', '9876'))
if not 1 <= port <= 65535:
    raise ValueError('BLENDER_MCP_PORT must be from 1 to 65535.')
# Keep the installed add-on's relative imports available without enabling its
# preference-driven auto-start hook or colliding with another Blender session.
package_name = 'gaf_installed_blender_mcp'
package = types.ModuleType(package_name); package.__path__ = [str(addon)]
sys.modules[package_name] = package
spec = importlib.util.spec_from_file_location(package_name + '.mcp_to_blender_server', source)
bridge = importlib.util.module_from_spec(spec)
sys.modules[spec.name] = bridge
spec.loader.exec_module(bridge)
blank = os.environ.pop('DEVDOCK_BLANK', '')
view = os.environ.pop('DEVDOCK_VIEW', '')
handoff = Path(blank or view) / 'mcp-view-request'


def claim():
    # SO_REUSEADDR on Windows can allow a second bind. Never take an active port.
    try:
        with socket.socket() as test:
            if sys.platform == 'win32':
                test.setsockopt(socket.SOL_SOCKET, socket.SO_EXCLUSIVEADDRUSE, 1)
            else:
                test.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
            test.bind((host, port))
        bridge.start(host, port)
    except OSError as error:
        if error.errno not in (errno.EADDRINUSE, errno.EACCES):
            raise
        return False
    print(f'GAF_MCP_BRIDGE_READY {host}:{port}', flush=True)
    return True


def requested():
    try:
        return abs(time.time() - handoff.stat().st_mtime) < 5.
    except OSError:
        return False


def serve():
    # A new DevDock library may borrow the socket from the untouched login
    # window. Never detach a loaded file, unsaved work or an executing tool.
    check_at = 0.
    if view:
        handoff.touch()
    if not claim() and not (view or blank):
        print(f'GAF_MCP_BRIDGE_SKIPPED {host}:{port} already in use', flush=True)
        return
    if bpy.app.background:
        while bridge.is_running():
            bridge.poll_blocking()
        return

    def poll():
        nonlocal check_at
        now = time.monotonic()
        if not bridge.is_running():
            if blank and requested():
                return 1.
            return .05 if claim() else 2.
        busy = bridge.poll()
        if blank and not busy and now >= check_at:
            check_at = now + .5
            if not bpy.data.filepath and not bpy.data.is_dirty and requested():
                bridge.stop()
                return 1.
        return .05

    bpy.app.timers.register(poll, first_interval=.05, persistent=True)


def minimize_login_window():
    import ctypes
    from ctypes import wintypes
    user = ctypes.WinDLL('user32')
    callback = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    user.GetWindowThreadProcessId.argtypes = (wintypes.HWND, ctypes.POINTER(wintypes.DWORD))
    user.GetClassNameW.argtypes = (wintypes.HWND, wintypes.LPWSTR, ctypes.c_int)
    user.ShowWindowAsync.argtypes = (wintypes.HWND, ctypes.c_int)

    @callback
    def visit(hwnd, _):
        pid = wintypes.DWORD()
        user.GetWindowThreadProcessId(hwnd, ctypes.byref(pid))
        if pid.value == os.getpid():
            name = ctypes.create_unicode_buffer(96)
            user.GetClassNameW(hwnd, name, len(name))
            if name.value == 'GHOST_WindowClass':
                user.ShowWindowAsync(hwnd, 7)
                return False
        return True

    user.EnumWindows(visit, 0)


if blank and sys.platform == 'win32' and not bpy.app.background:
    bpy.app.timers.register(minimize_login_window, first_interval=.2)
serve()
