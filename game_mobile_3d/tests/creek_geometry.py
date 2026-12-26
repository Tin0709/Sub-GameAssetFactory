"""CP10.6 offline survey. Python 3 + numpy, scipy and OpenCV. No game dependencies.
Run after creek_106.gd survey: python tests/creek_geometry.py PATH/TO/world.json
Distances in metres. Signed SAT depth is a diagnostic, not penetration volume.
Candidate evidence only. Do not automatically snap parts or suppress all overlaps.
"""
import argparse
import csv
import gzip
import json
from collections import Counter, defaultdict
from pathlib import Path
import cv2
import numpy as np
from scipy.spatial import cKDTree

def normals(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def vertices(world, pieces):
    """Reconstruct the projected mesh, including the near-LOD shader chamfer."""
    shapes = {}
    for key, (mesh, indices) in world['meshes'].items():
        v = np.array(mesh)
        assert np.isfinite(v).all() and np.min(indices) >= 0 and max(indices) < len(v)
        shapes[int(key)] = (v[:, :3], np.sign(v[:, :3]) * (v[:, 3:4] != np.arange(3)),
                            np.asarray(indices).reshape(-1, 3))
    result = []
    for p in pieces:
        v, shrink, tri = shapes[p[1]]
        basis = np.array(p[9:18]).reshape(3, 3)
        if p[3] and not 4096 <= p[4] < 9216:
            v = v - shrink * p[3] / np.linalg.norm(basis, axis=1)
        result.append((v @ basis + p[6:9], tri))
    return result


def nearby(centres, half, reach):
    """Broad phase only. Group long beams separately from handles and paper."""
    radius = np.max(half, axis=1)
    groups = []
    bucket = np.ceil(np.log2(np.maximum(.032, radius)))
    for value in np.unique(bucket):
        i, = np.where(bucket == value)
        groups.append((i, cKDTree(centres[i]), radius[i].max()))
    for pos, (i, tree, r1) in enumerate(groups):
        for j, peer, r2 in groups[pos:]:
            x = tree.sparse_distance_matrix(peer, r1+r2+reach, p=np.inf, output_type='coo_matrix')
            a, b = i[x.row], j[x.col]
            keep = np.all(abs(centres[a]-centres[b]) <= half[a]+half[b]+reach, axis=1)
            if i is j:
                keep &= a < b
            yield a[keep], b[keep]


def box_depth(c, axes, h, a, b):
    # Exact separating axes for two arbitrarily transformed orthogonal boxes.
    u, v = axes[a], axes[b]
    cross = np.cross(u[:, :, None], v[:, None]).reshape(-1, 9, 3)
    sep = np.concatenate((u, v, normals(cross)), axis=1)
    d = abs(np.einsum('ijk,ik->ij', sep, c[a]-c[b]))
    for k in (a, b):
        d -= np.einsum('ijk,ik->ij', abs(sep @ axes[k].transpose(0, 2, 1)), h[k])
    d[:, 6:][np.linalg.norm(cross, axis=2) < 1e-6] = -np.inf
    return -d.max(1)


def feature(data):
    v, idx = data
    t = v[idx]
    edge = np.diff(t[:, [0, 1, 2, 0]], axis=1)
    normal = normals(np.cross(edge[:, 0], edge[:, 1]))
    def compress(a):
        a = normals(a.reshape(-1, 3))
        a = a[np.linalg.norm(a, axis=1) > .9]
        mask = a[np.arange(len(a)), np.argmax(abs(a), axis=1)] < 0
        a[mask] *= -1
        return a[np.unique(np.round(a, 5), axis=0, return_index=True)[1]]
    return (np.unique(v.round(8), axis=0), compress(normal), compress(edge))


def detail_depth(f, g):
    # Exact for convex shapes. For non-convex assemblies this is a conservative
    # upper bound, so retain the profile and require visual confirmation.
    a, na, ea = f
    b, nb, eb = g
    cross = np.cross(ea[:, None], eb).reshape(-1, 3)
    axes = np.concatenate((na, nb, normals(cross[np.linalg.norm(cross, axis=1) > 1e-6])))
    p, r = a @ axes.T, b @ axes.T
    return min((p.max(0)-r.min(0)).min(), (r.max(0)-p.min(0)).min())


def common_face(f, g, tol):
    # Match the actual face planes, then intersect the projected polygons.
    # Coplanarity of opposed end caps is a valid butt joint, not z-fighting.
    a, na, _ = f
    b, nb, _ = g
    out = 0.
    for n in na[(abs(na @ nb.T) > .9999999).any(1)]:
        p, r = a@n, b@n
        for x, y in ((p.min(), r.min()), (p.max(), r.max())):
            if abs(x-y) > tol:
                continue
            uv = np.delete(np.eye(3), abs(n).argmax(), axis=0).T
            s, t = [cv2.convexHull(((pts[abs(proj-level) < 2.e-5]-a[0]) @ uv).astype('f'))
                    for pts, proj, level in ((a,p,x), (b,r,y))]
            if len(s) >= 3 and len(t) >= 3:
                out = max(out, cv2.intersectConvexConvex(s, t)[0] / max(abs(n)))
    return out


def survey(w, site, options, streams):
    parts = w['sites'][site]['parts']
    n = len(parts)
    if not n:
        return {}
    data = vertices(w, parts)
    lo = np.array([v.min(0) for v, _ in data])
    hi = np.array([v.max(0) for v, _ in data])
    mid, half = (lo+hi)/2, (hi-lo)/2
    basis = np.array([p[9:18] for p in parts]).reshape(-1, 3, 3)
    axes = normals(basis)
    h = np.linalg.norm(basis, axis=2)*.5
    centre = np.array([p[6:9] for p in parts])
    assert np.isfinite(hi).all() , site
    degenerate = np.flatnonzero(h.min(1)<1.e-8)
    flat = np.abs(axes).max(2).min(1) > .99999999
    profiles = np.array([p[1] for p in parts])
    threshold = options.gap
    data_cache = {}
    def feat(j):
        if j not in data_cache:
            data_cache[j] = feature(data[j])
        return data_cache[j]
    contacts = [[] for _ in parts]
    closest = [(1.e6, -1) for _ in parts]
    stats = Counter(pieces=n, triangles=sum(len(t) for _,t in data))
    def row(which, a, b, val, note=''):
        streams[which].writerow([site, a, b, round(val, 7), note, parts[a][0], parts[a][2],
                                parts[b][0] if b >= 0 else '', parts[b][2] if b >= 0 else '',
                                *centre[a].round(5)])
    for j in degenerate:
        stats['singular'] += 1
        row('pairs',j,-1,0.,'singular')
    ids = {}
    for j,p in enumerate(parts):
        sig = (p[1], *np.round(p[6:18],5))
        if sig in ids:
            row('pairs', j, ids[sig], 0., 'duplicate')
            stats['duplicate'] += 1
        ids[sig] = j
    scenery = site in ('valley', 'street')
    for a,b in nearby(mid, half, threshold):
        if not len(a):
            continue
        signed = (half[a]+half[b]-abs(mid[a]-mid[b])).min(1)
        angled = ~(flat[a] & flat[b])
        signed[angled] = box_depth(centre, axes, h, a[angled], b[angled])
        narrow = ((profiles[a]!=0) | (profiles[b]!=0)) & (signed >= -threshold)
        for j in np.flatnonzero(narrow):
            signed[j] = detail_depth(feat(a[j]),feat(b[j]))
        stats['profile_pairs'] += int(narrow.sum())
        valid = signed >= -threshold
        for i,j,x in zip(a[valid],b[valid],signed[valid]):
            if x < -options.touch:
                if -x < closest[i][0]: closest[i] = (-x, j)
                if -x < closest[j][0]: closest[j] = (-x, i)
                continue
            contacts[i].append(j)
            contacts[j].append(i)
            if x <= options.touch:
                continue
            u,v = parts[i],parts[j]
            if u[2]!=v[2] and (u[2] or v[2]):
                row('pairs', i, j, x, 'cross')
                stats['cross'] += 1
            if flat[i] and flat[j] and not profiles[i] and not profiles[j]:
                overlap = np.minimum(hi[i],hi[j])-np.maximum(lo[i],lo[j])
                co = np.minimum(abs(lo[i]-lo[j]),abs(hi[i]-hi[j])) <= options.plane
                area = (np.prod(overlap) / overlap[co]).max() if co.any() else 0.
            elif not scenery or max(h[i].max(),h[j].max()) > 2.:
                area = common_face(feat(i),feat(j),options.plane)
            else:
                area = 0.
            if area > .000003:
                row('pairs', i, j, area, 'plane')
                stats['plane'] += 1
    # Endpoint engagement at the actual mesh end. Record free ends as candidates
    # even if an intermediate post, a plate or the wall holds the member.
    for j,p in enumerate(parts):
        k = h[j].argmax()
        if h[j,k] < .10 or h[j,k] < 2.45 * np.partition(h[j],1)[1]:
            continue
        axis = axes[j,k]
        ends = data[j][0] @ axis
        for d in (-1,1):
            cap = (d*ends).max()
            dist, other = min(((cap-(data[t][0] @ (axis*d)).max(),t)
                               for t in contacts[j]), default=(1.e6,-1))
            stats['ends'] += 1
            status = 'engaged' if dist <= options.touch else 'free'
            stats[status] += 1
            row('ends',j,other,max(0.,dist) if other >= 0 else -1., ('-' if d<0 else '+')+status)
    seen = set()
    for j in range(n):
        if j in seen: continue
        stack = [j]
        seen.add(j)
        group = []
        while stack:
            cur = stack.pop()
            group.append(cur)
            for t in contacts[cur]:
                if t not in seen:
                    seen.add(t)
                    stack.append(t)
        bottom = lo[group,1].min()
        if bottom <= options.touch or len(group)>n*.5:
            continue
        stats['islands'] += 1
        gap, a, b = min((closest[t][0],t,closest[t][1]) for t in group)
        row('islands',a,b,gap if b>=0 else -1.,' '.join(str(i) for i in sorted(group)))
    return stats


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('world', type=Path)
    cli.add_argument('--touch', type=float, default=.001)
    cli.add_argument('--gap', type=float, default=.025)
    cli.add_argument('--plane', type=float, default=.00025)
    cli.add_argument('--sites', nargs='+')
    args = cli.parse_args()
    root = args.world.parent
    w = json.loads(args.world.read_text('utf-8-sig'))
    files = {k:gzip.open(root/(k+'.csv.gz'),'wt',encoding='utf-8',newline='') for k in ('ends','pairs','islands')}
    output = {k:csv.writer(h) for k,h in files.items()}
    for f in output.values():
        f.writerow('site a b value type layer id layer2 id2 x y z'.split())
    counts = {}
    for k in args.sites or w['sites']:
        counts[k] = survey(w,k,args,output)
        print(k, dict(counts[k]), flush=True)
    for f in files.values(): f.close()
    (root/'counts.json').write_text(json.dumps(counts,indent=2))
if __name__=='__main__':
    main()
