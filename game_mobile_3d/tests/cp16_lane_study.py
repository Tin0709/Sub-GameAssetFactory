"""Compare CP16 dirt-lane profiles using the existing CP14 physical surface."""
from pathlib import Path
import argparse
import zipfile
import numpy as np

from cp16_land_study import land, read

def _panels(col, source, trial):
    # Road treads are a finish over the voxel terrain. Every surveyed
    # half block, shoulder root, deck, stream and collision sample stays put.
    faces = source(col)
    mat = land.material
    travel = np.isin(mat, [9, 10]) & land.track
    cross = land.corners(travel.astype('f'))
    protected = ~np.isin(mat, [0, 1, 2, 5, 9, 10, 19]) | land.plot | land.garden
    protected |= land.drive | land.wet | np.isfinite(land.deck) | np.isfinite(land.supports)
    protected |= land.shore < 3.
    for panel in faces:
        protected |= panel != land.y
    # Keep the old mesh at every protected corner, even across page edges.
    off = land.corners(protected.astype('f')) > 0
    base = land.corners(land.y)
    off |= base != col
    off[[0,-1], :] = off[:,[0,-1]] = True
    # At an internal vertex, use the exact walk height. Blend a narrow
    # tread into the lower shoulder only where the two lanes meet.
    levels = {'track': [0.,0.,0.,0.,1.],
              'camber': [0.,.18,.66,.88,1.],
              'wash': [0.,0.,1.,1.,1.],
              'bank': [0.,.68,1.,1.,1.],
              'ledgeway': [0.,1.,1.,1.,1.]}
    weight = np.take(np.array(levels[trial], dtype='f'), np.rint(cross*4).astype(int))
    weight[off] = 0.
    # At every vertex use the same positive interpolation coefficient
    # on both sides of every join. Equal endpoints cannot split; the
    # order of the higher and lower faces cannot be inverted.
    changed = np.zeros_like(travel)
    old = col.copy()
    for surface,(j,i) in zip(faces, ((0,0),(0,1),(1,1),(1,0)),strict=True):
        s = np.s_[j:j+land.D, i:i+land.W]
        h = surface.copy()
        surface += (col[s]-surface)*weight[s]
        assert (surface[protected]==h[protected]).all()
        assert (abs(surface-col[s])<=abs(h-col[s])+1e-6).all()
        changed |= surface != h
    assert np.array_equal(col,old)
    print(trial,'treads',np.count_nonzero(changed & travel),
          'shoulders',np.count_nonzero(changed & ~travel))
    return faces

def save_panels(out, name, old, data):
    """A page overlay replaces only the second (near mesh) record per cell."""
    import hashlib
    import struct

    source = target = 0
    records = []
    for _ in range(2):
        a, source = read(old,source)
        b, target = read(data,target)
        assert a == b
    for z in range(land.Z0,land.Z0+land.D,50):
        for x in range(land.X0,land.X0+land.W,50):
            for part in range(3):
                offset = target
                a, source = read(old,source)
                b, target = read(data,target)
                if a == b:
                    continue
                # Water, distant mesh and the physics height map must be
                # identical. Never bundle a changed collision record.
                assert part == 1 and len(b) % 48 == 0
                # Adding a zero offset can silently turn -0.0 into +0.0.
                # A byte difference need not represent a changed mesh.
                if np.array_equal(np.frombuffer(a, '<f4'), np.frombuffer(b, '<f4')):
                    continue
                records.append(struct.pack('<ii',x,z)+data[offset:target])
    assert old[source:] == data[target:]
    payload = struct.pack('<I',len(records))+b''.join(records)
    signatures = hashlib.sha256(old).digest()+hashlib.sha256(payload).digest()
    with (out/name).open('xb') as f:
        f.write(signatures+payload)
    print(name,len(records),'pages',len(payload)+64,'bytes')

def with_benches(out):
    """Match the route mesh to the selected half-step terrain, using
    the verified terrain payload as the parent, not the CP14 drawing.
    """
    import hashlib
    raw = (out/'cutbank16.bin').read_bytes()
    assert raw[:32] == hashlib.sha256((land.ROOT/'land.bin').read_bytes()).digest()
    assert raw[32:64] == hashlib.sha256(raw[64:]).digest()
    _, start = read(raw, 64)
    levels, _ = read(raw, start)
    original, origin = land.y, land.carriageway
    try:
        land.y = np.frombuffer(levels, '<f4').reshape(original.shape)
        land.carriageway = lambda col:_panels(col,origin,'bank')
        result = land.encode()
    finally:
        land.y, land.carriageway = original, origin
    save_panels(out,'quarryLane16.bin',raw[64:],result)

def make(out, trials):
    old = (land.ROOT/'land.bin').read_bytes()
    atlas, head = read(old,0)
    surface, _ = read(old,head)
    assert land.y.tobytes() == surface
    origin = land.carriageway
    for trial in trials:
        if trial == 'continuous':
            with_benches(out)
            continue
        try:
            land.carriageway = lambda col:_panels(col,origin,trial)
            data = land.encode()
        finally:
            land.carriageway = origin
        paint, first = read(data,0)
        assert paint == atlas and read(data,first)[0] == surface
        if trial=='bank':
            save_panels(out,'shoulder16.bin',old,data)
            continue
        if trial=='camber':
            save_panels(out,'treads16.bin',old,data)
            if (out/'strata_camber.zip').exists():
                with zipfile.ZipFile(out/'strata_camber.zip') as z:
                    assert z.read('scenes/dev/world/cp14/land.bin') == data
                continue
        file = out/('strata_'+trial+'.zip')
        with zipfile.ZipFile(file,'x',compression=zipfile.ZIP_STORED) as z:
            z.writestr('scenes/dev/world/cp14/land.bin',data)
        print(file.name,len(data))

if __name__=='__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('out',type=Path)
    p.add_argument('--trials',choices=['track','camber','wash','bank','ledgeway','continuous'],nargs='+',default=['bank'])
    args = p.parse_args()
    make(args.out.resolve(),args.trials)
