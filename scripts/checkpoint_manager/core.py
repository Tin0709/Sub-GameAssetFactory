"""Git operations for the desktop manager. No operation runs on import."""
from dataclasses import dataclass, replace
from datetime import datetime
import json
import os
from pathlib import Path, PurePosixPath
import re
import subprocess
import sys
import time
import urllib.error
import urllib.request
from .commit_message import staged_message


GAF_REMOTE = 'https://github.com/Tin0709/Sub-GameAssetFactory.git'
PUSH_EVERY = 50


class RepoError(RuntimeError):
    """An operation failed; work/index are intentionally left intact."""


class RepoBlocked(RepoError):
    """The operation needs user attention before trying again."""


class GitBusy(RepoBlocked):
    """Transient lock seen before staging. Never remove lock files."""


class FilesChanging(RepoBlocked):
    """Transient: try the next scheduled scan without staging anything."""


def redact(text):
    text = re.sub(r'(https?://)[^/\s@]+@', r'\1[redacted]@', str(text))
    text = re.sub(r'\b(?:gh[pousr]_[A-Za-z0-9_]+|github_pat_[A-Za-z0-9_]+)\b', '[redacted]', text)
    for key in ('GH_TOKEN', 'GITHUB_TOKEN'):
        if os.environ.get(key):
            text = text.replace(os.environ[key], '[redacted]')
    return text


def github_repository(url):
    match = re.fullmatch(r'(?:https://github\.com/|git@github\.com:)([\w.-]+/[\w.-]+?)(?:\.git)?/?', url)
    if not match:
        raise RepoBlocked('Không thể xác minh repo GitHub từ URL đã cấu hình.')
    return match.group(1)


def git_environment():
    env = dict(os.environ, GIT_TERMINAL_PROMPT='0', GCM_INTERACTIVE='Never', GIT_OPTIONAL_LOCKS='0')
    for name in ('GIT_DIR', 'GIT_WORK_TREE', 'GIT_INDEX_FILE', 'GIT_COMMON_DIR', 'GIT_OBJECT_DIRECTORY', 'GIT_ALTERNATE_OBJECT_DIRECTORIES', 'GIT_LFS_SKIP_PUSH'):
        env.pop(name, None)
    return env


@dataclass(frozen=True)
class RepoConfig:
    name: str
    path: Path
    expected_remote: str
    require_private: bool = False
    skip_lfs_in_auto: bool = False
    linked: bool = False

    @property
    def push_branch(self):
        if self.require_private or not self.skip_lfs_in_auto or self.expected_remote != GAF_REMOTE:
            return None
        if self.name == 'GameAssetFactory' and not self.linked:
            return 'main'
        if self.name == 'GameAssetFactory-CP13' and self.linked:
            return 'creek/cp13-community'
        return None

    @property
    def push_setting(self):
        return {'main': 'gaf_push_50', 'creek/cp13-community': 'cp13_push_50'}.get(self.push_branch)

    @property
    def supports_auto_push(self):
        return self.push_branch is not None


@dataclass(frozen=True)
class Change:
    code: str
    path: str
    original: str = ''
    reason: str = ''


@dataclass(frozen=True)
class Snapshot:
    branch: str
    head: str
    changes: tuple
    signatures: tuple
    upstream: str = ''
    ahead_behind: str = ''
    index_changes: bool = False
    deferred: int = 0

    @property
    def identity(self):
        return self.branch, self.head

    @property
    def staged(self):
        return self.index_changes or any(change.code[0] not in ' ?' for change in self.changes)

    @property
    def eligible(self):
        return tuple(change for change in self.changes if not change.reason)


class AutoSchedule:
    def __init__(self, interval=10, now=None):
        self.interval = max(10, int(interval))
        self.last = time.monotonic() if now is None else now

    def due(self, now=None):
        return (time.monotonic() if now is None else now) >= self.last + self.interval

    def consume(self, now=None):
        self.last = time.monotonic() if now is None else now


def exclusion(path, untracked):
    parts = PurePosixPath(path.replace('\\', '/')).parts
    name = parts[-1].lower() if parts else ''
    if re.search(r'\.blend(?:\d.*|@.*|~|\.(?:bak|backup|old).*)?\Z', name):
        return 'Blender / bản sao phục hồi chỉ lưu cục bộ'
    if (name.startswith('.env') and name not in {'.env.example', '.env.sample'}) or name in {
        'id_rsa', 'id_ed25519', 'credentials.json', 'secrets.json', 'token.json', '.git-credentials',
    } or name.endswith(('.pem', '.key', '.p12', '.pfx')):
        return 'Thông tin đăng nhập / khóa riêng — cần kiểm tra thủ công'
    if untracked and (any(part.lower() in {
        '__pycache__', '.godot', '.validation', '.venv', 'venv', '.pytest_cache', '.git',
    } for part in parts) or re.search(r'\.blend\d+$', name) or name.endswith(('.pyc', '.pyo', '.tmp', '.bak', '.log'))):
        return 'Cache / bản sao tạm chưa được Git theo dõi'
    return ''


class GitRepository:
    def __init__(self, config, stability_seconds=0.25):
        self.config = config
        self.path = Path(config.path).resolve()
        self.stability_seconds = stability_seconds

    def _run(self, *args, data=None, check=True, timeout=120):
        env = git_environment()
        try:
            result = subprocess.run(
                ['git', '-c', 'credential.interactive=never', *args], cwd=self.path,
                env=env, input=data, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0), timeout=timeout,
            )
        except subprocess.TimeoutExpired:
            raise RepoError('Git quá thời gian chờ; đã tạm dừng tự commit. Kiểm tra tiến trình Git và index trước khi tiếp tục.') from None
        except OSError as error:
            raise RepoError(redact(str(error))) from None
        if check and result.returncode:
            details = (result.stderr or result.stdout).decode('utf-8', errors='replace').strip()
            raise RepoError(redact(details)[:4000] or 'Lệnh Git thất bại.')
        return result

    def _text(self, *args, check=True):
        return self._run(*args, check=check).stdout.decode('utf-8', errors='replace').strip()

    def _git_dir(self):
        return Path(self._text('rev-parse', '--absolute-git-dir'))

    def _guard(self, snap, expected_identity=None):
        root = Path(self._text('rev-parse', '--show-toplevel')).resolve()
        if root != self.path:
            raise RepoBlocked('Đường dẫn không phải gốc repository đã chọn.')
        git_dir = self._git_dir()
        # A merge or staged index always takes precedence over a short-lived lock.
        operations = ('MERGE_HEAD', 'REBASE_HEAD', 'CHERRY_PICK_HEAD', 'REVERT_HEAD',
                      'rebase-apply', 'rebase-merge', 'sequencer', 'BISECT_LOG')
        operation = next((name for name in operations if (git_dir / name).exists()), None)
        if operation:
            raise RepoBlocked(f'Git đang xử lý {operation}. Hãy kiểm tra thủ công.')
        if not snap.branch:
            raise RepoBlocked('Detached HEAD — hãy chọn nhánh bằng công cụ Git của bạn trước.')
        if expected_identity is not None and snap.identity != expected_identity:
            raise RepoBlocked('Nhánh hoặc HEAD đã đổi ngoài app; tự commit đã dừng để bạn kiểm tra.')
        if snap.staged:
            raise RepoBlocked('Đã có file staged; app giữ nguyên index và chờ bạn xử lý thủ công.')

        common = git_dir
        if (git_dir / 'commondir').is_file():
            common = (git_dir / (git_dir / 'commondir').read_text(encoding='utf-8').strip()).resolve()
        locks = [git_dir / 'index.lock', git_dir / 'HEAD.lock', common / 'packed-refs.lock',
                 common / 'config.lock', common / 'shallow.lock',
                 common / 'refs' / 'heads' / (snap.branch + '.lock')]
        for path in locks:
            if path.exists():
                raise GitBusy(f'Git đang giữ {path.name}.')

    def scan(self, *, automatic=False):
        # Headers and paths belong to one status read, including the local upstream counts.
        rows = iter(self._run('status', '--branch', '--ahead-behind', '--porcelain=v2', '-z',
                              '--untracked-files=all').stdout.split(b'\0'))
        headers, changes, signatures = {}, [], []
        for row in rows:
            if not row:
                continue
            if row.startswith(b'# '):
                key, _, value = row[2:].partition(b' ')
                headers[key] = os.fsdecode(value)
                continue
            original = ''
            if row.startswith(b'? '):
                code, path = '??', os.fsdecode(row[2:])
            else:
                width = {b'1': 8, b'2': 9, b'u': 10}.get(row[:1])
                if not width:
                    raise RepoBlocked('Không đọc được trạng thái Git.')
                fields = row.split(b' ', width)
                code = fields[1].decode('ascii').replace('.', ' ')
                path = os.fsdecode(fields[width])
                if row.startswith(b'2 '):
                    original = os.fsdecode(next(rows))
            reason = exclusion(path, code == '??') or (exclusion(original, False) if original else '')
            candidate = self.path / path
            if candidate.is_dir():
                reason = reason or 'Thư mục Git lồng / submodule — cần xử lý thủ công'
            changes.append(Change(code, path, original, reason))
            for name in (path, original):
                if not name:
                    continue
                try:
                    info = (self.path / name).lstat()
                    signature = info.st_size, info.st_mtime_ns, info.st_mode
                except FileNotFoundError:
                    signature = None
                signatures.append((name, signature))
        if automatic and self.config.skip_lfs_in_auto:
            changes = self._exclude_lfs_from_auto(changes)
        head = headers.get(b'branch.oid', '')
        if not head or head == '(initial)':
            raise RepoBlocked('Repository chưa có commit đầu tiên; hãy khởi tạo thủ công trước.')
        branch = headers.get(b'branch.head', '')
        if branch == '(detached)':
            branch = ''
        upstream = headers.get(b'branch.upstream', '')
        ab = re.fullmatch(r'\+(\d+) -(\d+)', headers.get(b'branch.ab', ''))
        counts = ' '.join(ab.groups()) if ab else ''
        # Intent-to-add is a worktree A in porcelain v2, but still protects the index.
        index_changes = any(c.code == ' A' for c in changes)
        return Snapshot(branch, head, tuple(changes), tuple(signatures), upstream, counts, index_changes)

    def _filters(self, names, *, cached=False):
        if not names:
            return {}
        payload = b'\0'.join(os.fsencode(name) for name in names) + b'\0'
        options = ('--cached',) if cached else ()
        fields = self._run('check-attr', *options, '-z', '--stdin', 'filter', data=payload).stdout.split(b'\0')
        return {os.fsdecode(fields[i]): fields[i + 2] for i in range(0, len(fields) - 1, 3)}

    def _exclude_lfs_from_auto(self, changes):
        names = {name for change in changes if not change.reason
                 for name in (change.path, change.original) if name}
        candidates = names | {name[:-len('.import')] for name in names if name.endswith('.import')}
        # An edited tracking rule must not hide the filter recorded in the index.
        lfs_paths = {name for cached in (False, True)
                     for name, value in self._filters(candidates, cached=cached).items() if value == b'lfs'}
        excluded = {}
        for name in names:
            if name == '.lfsconfig' or PurePosixPath(name).name == '.gitattributes':
                excluded[name] = 'Tự commit bỏ qua cấu hình thuộc tính Git / Git LFS'
            elif name in lfs_paths:
                excluded[name] = 'Tự commit bỏ qua file do Git LFS theo dõi'
            elif name.endswith('.import') and name[:-len('.import')] in lfs_paths:
                excluded[name] = 'Tự commit bỏ qua file import của asset Git LFS'
        return [
            replace(change, reason=change.reason or excluded.get(change.path) or excluded.get(change.original, ''))
            for change in changes
        ]

    def _large_file_preflight(self, names):
        filters = self._filters(names)
        needs_lfs = False
        for name in names:
            path = self.path / name
            if not path.is_file() or path.is_symlink():
                continue
            is_lfs = filters.get(name) == b'lfs'
            needs_lfs |= is_lfs
            if path.stat().st_size > 100 * 1024 * 1024 and not is_lfs:
                raise RepoBlocked(f'File vượt 100 MiB chưa có Git LFS: {name}. App không tự đổi tracking.')
        if needs_lfs and self._run('lfs', 'version', check=False).returncode:
            raise RepoBlocked('Cần Git LFS cho các asset đã cấu hình; app không bỏ qua bộ lọc.')

    def checkpoint(self, expected_identity=None, *, automatic=False, initial=None):
        before = initial if initial is not None else self.scan(automatic=automatic)
        self._guard(before, expected_identity)
        if not before.eligible:
            return before
        time.sleep(self.stability_seconds)
        current = self.scan(automatic=automatic)
        self._guard(current, before.identity)
        selected = before.eligible
        deferred = 0
        if current.changes != before.changes or current.signatures != before.signatures:
            # Never split an explicit manual selection. For automatic checkpoints,
            # a path must qualify at BOTH reads, with the same status and signature.
            old, new = dict(before.signatures), dict(current.signatures)
            same = set(before.eligible).intersection(current.eligible)
            selected = [c for c in current.eligible if c in same and all(
                old.get(name) == new.get(name) for name in (c.path, c.original) if name)]
            if not automatic or not selected:
                raise FilesChanging('File đang thay đổi. Sẽ kiểm tra lại.')
            deferred = len(current.eligible) - len(selected)
        names = sorted({name for change in selected for name in (change.path, change.original) if name})
        self._large_file_preflight(names)
        payload = b'\0'.join(os.fsencode(name) for name in names) + b'\0'
        try:
            self._run('--literal-pathspecs', 'add', '-A', '--pathspec-from-file=-', '--pathspec-file-nul', data=payload, timeout=600)
        except RepoError as error:
            if 'index.lock' in str(error) and 'File exists' in str(error):
                raise GitBusy('Git đang giữ index.lock.') from error
            raise
        # A failed validation/commit deliberately leaves staged data available for review.
        if (self._text('symbolic-ref', '--quiet', '--short', 'HEAD', check=False), self._text('rev-parse', 'HEAD')) != before.identity:
            raise RepoBlocked('HEAD đổi trong khi stage; giữ nguyên index và dừng để kiểm tra.')
        actual = set(filter(None, self._run('diff', '--cached', '--name-only', '-z', '--no-renames').stdout.split(b'\0')))
        if not actual.issubset({os.fsencode(name) for name in names}):
            raise RepoBlocked('Index chứa thay đổi ngoài danh sách đã chọn; giữ nguyên để kiểm tra.')
        if not actual:
            return self.scan(automatic=automatic)
        guard = Path(__file__).resolve().parents[1] / 'git_large_file_guard.py'
        validation = subprocess.run([sys.executable, str(guard), '--repo', str(self.path)],
                                    cwd=self.path, env=git_environment(), capture_output=True,
                                    creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0), timeout=120)
        if validation.returncode:
            raise RepoBlocked(redact(validation.stderr.decode(errors='replace')) or 'Kiểm tra staged/LFS thất bại.')
        stamp = datetime.now().astimezone().isoformat(timespec='seconds')
        message = staged_message(self._run, self.config.name, before.branch, stamp)
        self._run('-c', 'i18n.commitEncoding=UTF-8', 'commit', '--file=-',
                  data=message.encode('utf-8', errors='backslashreplace'), timeout=600)
        return replace(self.scan(automatic=automatic), deferred=deferred)

    def _push_target(self, snapshot):
        remote = self._text('config', '--get', f'branch.{snapshot.branch}.remote', check=False)
        merge = self._text('config', '--get', f'branch.{snapshot.branch}.merge', check=False)
        if not remote or remote == '.' or not merge.startswith('refs/heads/'):
            raise RepoBlocked('Nhánh chưa có upstream từ xa hợp lệ; app không tự tạo hoặc đổi upstream.')
        urls = self._text('remote', 'get-url', '--push', '--all', remote).splitlines()
        if len(urls) != 1 or urls[0] != self.config.expected_remote:
            raise RepoBlocked('Remote Push không trùng đích đã cấu hình; hãy kiểm tra trước.')
        if self._text('config', '--bool', '--get', f'remote.{remote}.mirror', check=False) == 'true':
            raise RepoBlocked('Không hỗ trợ remote mirror; chỉ push nhánh upstream hiện tại.')
        return remote, merge, urls[0]

    def verify_private(self, url):
        repository = github_repository(url)
        credential = os.environ.get('GH_TOKEN') or os.environ.get('GITHUB_TOKEN')
        if not credential:
            response = self._run('credential', 'fill', data=(f'protocol=https\nhost=github.com\npath={repository}.git\n\n').encode(), check=False)
            fields = dict(row.split('=', 1) for row in response.stdout.decode().splitlines() if '=' in row)
            credential = fields.get('password') if response.returncode == 0 else None
        if not credential:
            raise RepoBlocked('Không xác minh được repo riêng tư. Hãy đăng nhập GitHub bằng Git Credential Manager trước.')
        class NoRedirect(urllib.request.HTTPRedirectHandler):
            def redirect_request(self, *args, **kwargs):
                return None
        request = urllib.request.Request(
            'https://api.github.com/repos/' + repository,
            headers={'Authorization': 'Bearer ' + credential, 'Accept': 'application/vnd.github+json',
                     'User-Agent': 'GAF-Checkpoint-Manager'},
        )
        try:
            with urllib.request.build_opener(NoRedirect).open(request, timeout=30) as response:
                metadata = json.load(response)
        except (urllib.error.URLError, ValueError, TimeoutError):
            raise RepoBlocked('GitHub chưa xác nhận được quyền riêng tư của repository nên Push đã dừng.') from None
        if metadata.get('private') is not True or metadata.get('full_name', '').casefold() != repository.casefold():
            raise RepoBlocked('Push yêu cầu xác nhận repository ở chế độ PRIVATE.')

    def due_for_push(self, snapshot):
        counts = snapshot.ahead_behind.split()
        branch = self.config.push_branch
        return (branch is not None and snapshot.branch == branch
                and snapshot.upstream == f'origin/{branch}' and not snapshot.staged
                and len(counts) == 2 and counts[0].isdecimal()
                and int(counts[0]) >= PUSH_EVERY and counts[1] == '0')

    def _auto_push_guard(self, snapshot, target):
        ref = f'refs/heads/{self.config.push_branch}'
        if not self.due_for_push(snapshot) or target != ('origin', ref, GAF_REMOTE):
            raise RepoBlocked('Chỉ tự push đúng nhánh của Sub-GameAssetFactory khi đủ 50 commit.')
        if self._text('remote', 'get-url', 'origin') != GAF_REMOTE:
            raise RepoBlocked('Remote đọc và ghi không trùng nhau.')
        hooks = self._text('config', '--path', '--get', 'core.hooksPath', check=False)
        if not hooks or (self.path / hooks).resolve() != self.path / '.githooks':
            raise RepoBlocked('Cần kiểm tra đường dẫn hook bảo vệ trước khi tự push.')
        for name in ('.githooks/pre-commit', '.githooks/pre-push', 'scripts/check_source_policy.py'):
            local = self.path / name
            if (not local.is_file() or local.is_symlink() or not local.stat().st_size
                    or (name.startswith('.githooks/') and not os.access(local, os.X_OK))
                    or self._run('diff', '--quiet', 'HEAD', '--', name, check=False).returncode
                    or not self._text('ls-files', '--', name)):
                raise RepoBlocked(f'Cần kiểm tra file bảo vệ {name}.')
        old = self._text('rev-parse', '--verify', f'refs/remotes/{snapshot.upstream}')
        reply = self._run('ls-remote', '--exit-code', '--', GAF_REMOTE, target[1], timeout=20).stdout.split()
        if not reply or reply[0].decode() != old:
            raise RepoBlocked('GitHub đã thay đổi. Cần đồng bộ trước khi tự push.')
        # Include intermediate commits, even if a later commit removed the file.
        revision = old + '..' + snapshot.head
        paths = self._run('log', '--format=', '-m', '--no-renames', '--name-only',
                          '--diff-filter=AMT', '-z', revision).stdout.split(b'\0')
        names = {os.fsdecode(p) for p in paths if p}
        if any(value == b'lfs' for cached in (False, True)
               for value in self._filters(names, cached=cached).values()):
            raise RepoBlocked('Có đường dẫn LFS trong lịch sử chờ push.')
        # Preflight the exact range. Git still runs the installed pre-push hook independently.
        request = f'{ref} {snapshot.head} {ref} {old}\n'.encode()
        result = subprocess.run([sys.executable, str(self.path / 'scripts/check_source_policy.py'), 'push'],
                                cwd=self.path, env=git_environment(), input=request, capture_output=True,
                                creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0), timeout=120)
        if result.returncode:
            raise RepoBlocked(redact(result.stderr.decode(errors='replace'))[:1000] or 'Kiểm tra source thất bại.')

    def push(self, expected_identity=None, *, automatic_permit=None):
        snapshot = self.scan()
        self._guard(snapshot, expected_identity)
        target = self._push_target(snapshot)
        if automatic_permit is not None:
            self._auto_push_guard(snapshot, target)
        if self.config.require_private:
            self.verify_private(target[2])
        latest = self.scan()
        self._guard(latest, snapshot.identity)
        if self._push_target(latest) != target:
            raise RepoBlocked('Remote vừa thay đổi; đã dừng Push.')
        if automatic_permit is not None and (not automatic_permit() or not self.due_for_push(latest)):
            raise RepoBlocked('Đã hủy tự push trước khi gửi.')
        remote, merge, _ = target
        # A captured object ID avoids pushing a different HEAD if an external UI
        # changes branches after our final check. No force and no wildcard refs.
        result = self._run('push', '--porcelain', '--no-follow-tags', '--recurse-submodules=no', '--', remote, f'{snapshot.head}:{merge}', timeout=900)
        row = self._text('ls-remote', '--exit-code', '--', target[2], merge)
        if not row or row.split()[0] != snapshot.head:
            raise RepoError('Push hoàn tất nhưng ref từ xa không còn trùng commit vừa gửi; cần kiểm tra.')
        return f'Đã xác minh ref từ xa: {snapshot.head[:8]}. Push dùng hook hiện có; chưa kiểm tra độc lập toàn bộ LFS từ xa.\n' + redact(result.stdout.decode(errors='replace'))

    def details(self):
        snapshot = self.scan(automatic=True)
        lines = [f'{change.code} {change.path}' + (f'  [BỎ QUA: {change.reason}]' if change.reason else '') for change in snapshot.changes]
        diff = self._text('diff', '--stat')
        return '\n'.join(lines) + '\n\nTracked diff summary:\n' + diff
