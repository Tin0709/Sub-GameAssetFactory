"""Read remote refs only. This worker never fetches objects or writes Git refs."""
from datetime import datetime
import queue
import threading
import time

from .core import RepoError, github_repository


class RemoteProbe:
    def __init__(self):
        self.results = queue.SimpleQueue()
        self.active = set()
        self.last = {}
        self.status = {}

    def observe(self, repository, snapshot, refresh=False):
        key = (repository.path, snapshot.branch, snapshot.upstream)
        if not snapshot.upstream:
            return
        try:
            github_repository(repository.config.expected_remote)
        except RepoError:
            return
        if key in self.active or (not refresh and time.monotonic() - self.last.get(key, -300) < 180):
            return
        self.active.add(key)
        self.last[key] = time.monotonic()
        threading.Thread(target=self._read, args=(key, repository, snapshot),
                         name='devdock-upstream', daemon=True).start()

    def _read(self, key, repo, snap):
        result = 'offline'
        try:
            remote, merge, url = repo._push_target(snap)
            if (repo._text('remote', 'get-url', remote) == url and url.startswith('https://github.com/')
                    and snap.upstream == remote + '/' + merge.removeprefix('refs/heads/')):
                reply = repo._run('ls-remote', '--refs', '--', url, merge, timeout=12).stdout.split()
                local = repo._text('rev-parse', '--verify', 'refs/remotes/' + snap.upstream)
                result = 'verified' if reply and reply[0].decode() == local else 'changed'
        except (RepoError, OSError, ValueError):
            pass
        finally:
            self.results.put((key, result, datetime.now().strftime('%H:%M:%S')))

    def label(self, repo, snap):
        while not self.results.empty():
            key, result, stamp = self.results.get()
            self.active.discard(key)
            self.status[key] = (result, stamp)
        if not snap or not snap.upstream:
            return '', False
        key = (repo.path, snap.branch, snap.upstream)
        result, stamp = self.status.get(key, ('local', ''))
        label = {'verified': 'GitHub khớp', 'changed': 'GitHub đã đổi · cần đồng bộ',
                 'offline': 'Chỉ có dữ liệu cục bộ', 'local': 'Upstream cục bộ'}[result]
        return (label + ' ' + stamp).strip(), result == 'changed'
