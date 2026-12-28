"""Keep the active survey readable during a rebuild in a second lab."""
from pathlib import Path
from tempfile import NamedTemporaryFile


def latest(path):
    alternate = path.with_suffix(".live.cells")
    # Godot compares whole seconds. Prefer the normal cache on a tie.
    if alternate.exists() and (not path.exists() or int(alternate.stat().st_mtime) > int(path.stat().st_mtime)):
        return alternate
    return path


def publish(path, data):
    # Never truncate an open stream: Valley keeps one handle for all
    # tile offsets for the lifetime of its world. Replace atomically.
    with NamedTemporaryFile(dir=path.parent, suffix=".tmp", delete=False) as f:
        tmp = Path(f.name)
        f.write(data)
    try:
        try:
            tmp.replace(path)
        except PermissionError:
            if not path.exists():
                raise
            alternate = path.with_suffix(".live.cells")
            if int(tmp.stat().st_mtime) <= int(path.stat().st_mtime):
                import os
                stamp = int(path.stat().st_mtime) + 1
                os.utime(tmp, (stamp, stamp))
            tmp.replace(alternate)
    finally:
        tmp.unlink(missing_ok=True)
