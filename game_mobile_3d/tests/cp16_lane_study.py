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
              'wash': [0.,0.,1.,1.,1.]}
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

def make(out, trials):
    old = (land.ROOT/'land.bin').read_bytes()
    atlas, head = read(old,0)
    surface, _ = read(old,head)
    assert land.y.tobytes() == surface
    origin = land.carriageway
    for trial in trials:
        try:
            land.carriageway = lambda col:_panels(col,origin,trial)
            data = land.encode()
        finally:
            land.carriageway = origin
        paint, first = read(data,0)
        assert paint == atlas and read(data,first)[0] == surface
        file = out/('strata_'+trial+'.zip')
        with zipfile.ZipFile(file,'x',compression=zipfile.ZIP_STORED) as z:
            z.writestr('scenes/dev/world/cp14/land.bin',data)
        print(file.name,len(data))

if __name__=='__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('out',type=Path)
    p.add_argument('--trials',choices=['track','camber','wash'],nargs='+',default=['track','camber'])
    args = p.parse_args()
    make(args.out.resolve(),args.trials)
