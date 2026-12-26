"""Check CP04 per-level approach paths. Stair traversal is tested in Godot."""
import json
import sys
from collections import deque
from pathlib import Path


def connected(boxes, start, height):
    blocked = set()
    for x, y, z, w, h, d in boxes:
        if y+h <= height+.015 or y-h > height+1.7:
            continue
        for ix in range(round((x-w)*10)-4, round((x+w)*10)+5):
            for iz in range(round((z-d)*10)-4, round((z+d)*10)+5):
                if max(abs(ix*.1-x)-w, 0)**2+max(abs(iz*.1-z)-d, 0)**2 < .301**2:
                    blocked.add((ix, iz))
    if height:
        blocked.update((i, j) for i in range(-10, 11) for j in range(-26, 27))
    assert start not in blocked
    seen = {start}
    queue = deque(seen)
    while queue:
        x, y = queue.popleft()
        for t in [(x-1,y), (x+1,y), (x,y-1), (x,y+1)]:
            if max(map(abs,t))>110 or t in blocked or t in seen:
                continue
            seen.add(t)
            queue.append(t)
    return seen


def verify(folder):
    errors = []
    for name in ("Miller", "Laurel", "Hawkins"):
        boxes, stops, _ = json.loads((folder/(name+".json")).read_text("utf8"))
        if name == "Hawkins":
            stops.extend([["Library", 3.14,-3.84,3.2], ["Dining", 2.14,3.84]])
        for y in ([0,3.2] if name=="Hawkins" else [0]):
            reached = connected(boxes,(0,-37) if y else (0,103), y)
            for label, x, z, *floor in stops:
                if (floor or [0])[0]==y and (round(x*10), round(z*10)) not in reached:
                    errors.append((name,label,x,z))
            print(name, y, len(reached))
    if errors:
        raise SystemExit(str(errors))


if __name__ == "__main__":
    verify(Path(sys.argv[1]))
