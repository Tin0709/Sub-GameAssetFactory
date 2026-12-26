"""Probe horizontal supports in a second builder's coordinates using real triangles.

Defaults target the Alder cart and implements lane in the CP10.6 post-outbreak survey.
For another assembly, specify --site, --id and --support.
"""
import argparse
import csv
import json
from pathlib import Path

import numpy as np

from creek_geometry import vertices


def transform(points, frame):
    return points @ np.array(frame[3:]).reshape(3, 3) + frame[:3]


def support_at(triangles, x, y, z, reach):
    """Highest vertical intersection below a point, allowing a small embed."""
    tri = triangles
    candidates = ((tri[:, :, 0].min(axis=1) <= x) & (tri[:, :, 0].max(axis=1) >= x)
                  & (tri[:, :, 2].min(axis=1) <= z) & (tri[:, :, 2].max(axis=1) >= z))
    tri = tri[candidates]
    if not len(tri):
        return None
    a, b, c = tri[:, 0], tri[:, 1], tri[:, 2]
    u, v = b - a, c - a
    cross = u[:, 0]*v[:, 2] - u[:, 2]*v[:, 0]
    usable = abs(cross) > 1e-10
    cross[~usable] = 1
    s = ((x-a[:, 0])*v[:, 2] - (z-a[:, 2])*v[:, 0]) / cross
    t = ((z-a[:, 2])*u[:, 0] - (x-a[:, 0])*u[:, 2]) / cross
    height = a[:, 1] + u[:, 1]*s + v[:, 1]*t
    valid = usable & (s >= -1e-6) & (t >= -1e-6) & (s+t <= 1.000001)
    h = height[valid & (height <= y+reach)]
    return h.max() if len(h) else None


def sample(world, site, indices, support, reach):
    d = world['sites'][site]
    targets = [d['parts'][i] for i in indices]
    pieces = [(i, transform(v, d['world'])) for i, (v, _) in zip(indices, vertices(world, targets))]
    if not pieces:
        raise ValueError('No matching parts. Check the site and environmental state.')
    bottom = min(v[:, 1].min() for _, v in pieces)
    base = world['sites'][support]
    faces = []
    for i, p in enumerate(base['parts']):
        if site == support and i in indices:
            continue
        mid = transform(np.array(p[6:9]), base['world'])
        radius = np.abs(np.array(p[9:18]).reshape(3, 3) @ np.array(base['world'][3:]).reshape(3, 3)).sum(axis=0)*.5
        if mid[1] - radius[1] > bottom + reach:
            continue
        if not any(np.all(mid-radius <= v.max(axis=0)) and
                   np.all(mid+radius >= v.min(axis=0)-[0., .25, 0.]) for _, v in pieces):
            continue
        verts, tri = vertices(world, [p])[0]
        faces.extend(transform(verts, base['world'])[tri])
    fn = np.array(faces)
    for i, verts in pieces:
        low = verts[abs(verts[:, 1]-bottom) < .0001]
        if not len(low):
            continue
        center = low.mean(axis=0)
        for x, y, z in np.unique(np.vstack((center, center+.91*(low-center))).round(6), axis=0):
            h = support_at(fn, x, y, z, reach) if faces else None
            yield [site, i, support, x, y, z, round((y-h)*1000, 3) if h is not None else 'missing']


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('file', type=Path)
    cli.add_argument('--site')
    cli.add_argument('--id')
    cli.add_argument('--support')
    cli.add_argument('--tolerance-mm', type=float, default=1.25)
    cli.add_argument('--embed-mm', type=float, default=5.)
    args = cli.parse_args()
    world = json.loads(args.file.read_text('utf-8-sig'))
    sites = world['sites']
    if args.id:
        work = [(args.site, args.id, args.support or args.site)]
    else:
        work = [('alder', 'alder/creek.cart/story', 'alder'), ('house11', None, 'street')]
    failures = 0
    with args.file.with_name('contact.csv').open('w', newline='', encoding='utf-8-sig') as out:
        wr = csv.writer(out)
        wr.writerow(['site', 'part', 'support', 'world_x', 'world_y', 'world_z', 'gap_mm'])
        for site, uid, support in work:
            indices = [i for i, p in enumerate(sites[site]['parts'])
                       if (p[2] == uid if uid else (p[0] == 'story' and 8.2 < p[8] < 8.8 and int(p[4]) == 11))]
            if not args.id and uid is None and len(indices) != 4:
                raise ValueError('Expected four loose fabric pieces in the implements lane')
            rows = list(sample(world, site, indices, support, args.embed_mm/1000.))
            wr.writerows(rows)
            values = [r[-1] for r in rows]
            bad = sum(g == 'missing' or abs(g) > args.tolerance_mm for g in values)
            print(site, 'contact samples', len(rows), 'outside tolerance', bad, 'mm', set(values))
            failures += bad
    raise SystemExit(int(failures > 0))


if __name__ == '__main__':
    main()
