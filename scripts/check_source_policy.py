"""Reject assets, binaries, and LFS pointers in new commits."""

from pathlib import PurePosixPath
import re
import subprocess
import sys


SOURCE_SUFFIXES = {
    ".c", ".cfg", ".cmake", ".cmd", ".cpp", ".cs", ".csproj", ".css", ".gd",
    ".gdextension", ".gdignore", ".gdshader", ".gdshaderinc", ".glsl", ".godot",
    ".h", ".hlsl", ".hpp", ".html", ".ini", ".js", ".json", ".md", ".ps1",
    ".py", ".rs", ".sh", ".sln", ".toml", ".tres", ".ts", ".tscn", ".txt",
    ".uid", ".wgsl", ".xml", ".yaml", ".yml",
}
SOURCE_NAMES = {".gitattributes", ".gdignore", ".gitignore", "LICENSE", "Makefile"}
HOOK_PATHS = {".githooks/pre-commit", ".githooks/pre-push"}
BLENDER = re.compile(r"\.blend(?:[0-9].*|@.*|~|\.(?:bak|backup|old).*|)$", re.IGNORECASE)
POINTER_HEADERS = (
    "version https://git-lfs.github.com/spec/v1",
    "version https://hawser.github.com/spec/v1",
)


def git(*args):
    return subprocess.run(["git", *args], check=True, stdout=subprocess.PIPE).stdout


def changed_entries(data):
    fields = iter(data.split(b"\0"))
    for row in fields:
        if row:
            _, mode, _, oid, _ = row.strip().split()
            yield next(fields).decode("utf-8"), mode, oid


def read_blob(process, oid):
    # One request at a time bounds memory to the current file, even on a large push.
    process.stdin.write(oid + b"\n")
    process.stdin.flush()
    actual, kind, size = process.stdout.readline().split()
    if actual != oid or kind != b"blob" or not size.isdigit():
        raise ValueError("Unexpected Git object")
    content = process.stdout.read(int(size))
    if len(content) != int(size) or process.stdout.read(1) != b"\n":
        raise ValueError("Incomplete Git object")
    return content


def source_issues(changes):
    with subprocess.Popen(["git", "cat-file", "--batch"], stdin=subprocess.PIPE,
                          stdout=subprocess.PIPE) as process:
        try:
            yield from inspect_entries(changes, process)
        finally:
            process.stdin.close()
        if process.wait():
            raise ValueError("Cannot inspect all Git objects")


def inspect_entries(changes, process):
    inspected = {}
    for path, mode, oid in dict.fromkeys(changes):
        name = PurePosixPath(path)
        if mode not in {b"100644", b"100755"} or BLENDER.search(name.name):
            yield f"{path}: only regular source files are allowed."
            continue
        if name.suffix.lower() not in SOURCE_SUFFIXES and name.name not in SOURCE_NAMES and path not in HOOK_PATHS:
            yield f"{path}: keep asset files in the local project."
            continue
        if oid not in inspected:
            content = read_blob(process, oid)
            try:
                text = content.decode("utf-8-sig")
            except UnicodeDecodeError:
                text = None
            inspected[oid] = (
                "binary content is not permitted" if text is None or b"\0" in content else
                "Git LFS pointer is not permitted" if text.startswith(POINTER_HEADERS) else None
            )
        if inspected[oid]:
            yield f"{path}: {inspected[oid]}."


def pending_push():
    for line in sys.stdin:
        _, new, _, old = line.split()
        if new == old or not new.strip("0"):
            continue
        revisions = [new]
        if old.strip("0"):
            revisions.append("^" + old)
        yield from changed_entries(git("log", "--raw", "--format=", "--root", "-m",
                                        "--no-abbrev", "--no-renames", "--diff-filter=AMT",
                                        "-z", *revisions))


def main():
    if sys.argv[1:] == ["commit"]:
        changes = changed_entries(git("diff", "--cached", "--raw", "--no-abbrev",
                                      "--no-renames", "--diff-filter=AMT", "-z"))
    elif sys.argv[1:] == ["push"]:
        changes = pending_push()
    else:
        raise SystemExit("Expected commit or push.")
    issues = list(source_issues(changes))
    for issue in issues:
        print(f"Source policy: {issue}", file=sys.stderr)
    return int(bool(issues))


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        sys.exit(f"Source policy verification failed: {error}")
