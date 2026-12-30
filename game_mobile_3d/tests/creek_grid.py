"""Generate render inputs for survey_creek.gd, in an external review directory.

python tests/creek_grid.py <directory>
Godot --audio-driver Dummy --rendering-method mobile --fixed-fps 60 --resolution 960x540 \
    --script res://tests/survey_creek.gd -- <directory>/A <directory>/A.json
T is the terrain-only cross-check (append 720 0 plan after T.json).
Repeat for B after reviewing A. Rows follow camera down, columns camera right.
"""
import json
import math
import sys
from pathlib import Path

SIZE = (1200, 900)
SQRT2 = math.sqrt(2)


def world(u, v):
    return ((v + u) / SQRT2, (v - u) / SQRT2)


def cut(poly, dim, limit, sign):
    out = []
    for a, b in zip(poly[-1:] + poly[:-1], poly):
        before, after = (a[dim] - limit) * sign, (b[dim] - limit) * sign
        if (before > 0) != (after > 0):
            t = before / (before - after)
            out.append(tuple(x + t * (y - x) for x, y in zip(a, b)))
        if after <= 0:
            out.append(b)
    return out


def polygon(col, row, scale):
    poly = [world((col + x) * 24 * scale, (row + y) * 20 * scale)
            for x, y in [(0, 0), (1, 0), (1, 1), (0, 1)]]
    for d, side in enumerate(SIZE):
        for sign in [-1, 1]:
            poly = cut(poly, d, sign * side / 2, sign)
    return poly


def area(poly):
    return abs(sum(x * w - y * z for (x, y), (z, w) in zip(poly[-1:] + poly[:-1], poly))) / 2


def grid(scale):
    result, areas = [], {}
    label = {1: 'A', 2: 'B'}[scale]
    for row in range(-40 // scale, 40 // scale):
        for col in (range(-32 // scale, 32 // scale) if row % 2 == 0
                    else reversed(range(-32 // scale, 32 // scale))):
            size = area(polygon(col, row, scale))
            if size <= 1e-8:
                continue
            areas[col, row] = size
            code = f'{label}{row+40//scale:02d}_{col+32//scale:02d}'
            result.append([code, *world((col+.5)*24*scale, (row+.5)*20*scale), scale])
    assert math.isclose(sum(areas.values()), math.prod(SIZE), abs_tol=.00001)
    return result, areas


def terrain_id(key):
    """One orthographic image spans four columns by three rows, plus margins."""
    row = (int(key[1:3]) - 40) // 3
    col = (int(key[4:]) - 32) // 4
    return f'T{row+14:02d}_{col+8:02d}'


def terrain(small):
    tags = dict.fromkeys(terrain_id(row[0]) for row in small)
    return [[key, *world((int(key[4:])-7.5)*96, (int(key[1:3])-13.5)*60), 2.85]
            for key in tags]


def main(folder):
    folder.mkdir(parents=True, exist_ok=True)
    small, a = grid(1)
    wide, b = grid(2)
    for (col, row), m in b.items():
        assert math.isclose(m, sum(a.get((2*col+i, 2*row+j), 0) for i in (0, 1)
                                   for j in (0, 1)), abs_tol=.00001)
    for name, data in [('A', small), ('B', wide), ('T', terrain(small))]:
        (folder / (name+'.json')).write_text(json.dumps(data), encoding='utf8')
        print(name, len(data), 'views covering', math.prod(SIZE), 'square metres')


if __name__ == '__main__':
    main(Path(sys.argv[1]))
