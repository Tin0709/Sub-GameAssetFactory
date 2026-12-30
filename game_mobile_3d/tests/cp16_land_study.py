"""Build local CP16 terrain proofs with CP14's own mesh and physics encoder.

Run with python -B tests/cp16_land_study.py DEST. No project files are replaced.
The proof archives only overlay heights for one test process at startup.
"""
from pathlib import Path
import argparse
import sys
import struct
import zipfile
import zlib

import numpy as np
from scipy import ndimage as ndi

sys.path.insert(0, str(Path(__file__).resolve().parents[1]/'scenes/dev/world/cp14'))
import bake_land as land


def read(raw, offset):
    size, length = struct.unpack_from('<II', raw, offset)
    data = zlib.decompress(raw[offset+8:offset+8+length])
    assert size == len(data)
    return data, offset+8+length


def fracture(y, trial):
    """Turn parallel contours into short, connected benches with eroded notches."""
    k = land.material
    terrain = np.isin(k, [0, 1, 2, 5, 15])
    terrain &= np.isnan(land.deck) & np.isnan(land.supports) & ~land.plot
    terrain &= land.shore > 3.6
    terrain[:2, :] = terrain[-2:, :] = False
    terrain[:, :2] = terrain[:, -2:] = False
    dist = ndi.distance_transform_edt(terrain)
    # No changes to playable foundations, paths, fields, ford or berm.
    edge = np.clip((dist-2.)/5., 0., 1.)
    smooth = ndi.gaussian_filter(y, 1.32)
    gradient = np.hypot(*np.gradient(smooth))
    influence = edge * np.clip((gradient-.055)/.15, 0., 1.)
    rng = np.random.default_rng(161023)
    def layer(z, x):
        f = rng.normal(0., 1., y.shape).astype('f')
        f = ndi.gaussian_filter(f, [z, x])
        return f/f.std()

    # A sedimentary formation has broad ribs, close joints within a rib
    # and a steeper face on one side. The features cross tile boundaries.
    broad, joint = layer(4.3, 6.7), layer(1.54, 2.31)
    stripe = np.tanh(.65*broad+.45*joint)
    rib = np.tanh(.78*layer(2.56, 1.22) + .38*joint)
    grade = np.clip(gradient, .0, .5)
    if trial == 'fold':
        h = land.height + influence * (.93*stripe + .22*rib)
    else:
        # Offset the contour laterally instead of raising it everywhere.
        # Leave a few ledges intact to carry a long silhouette.
        stone = np.isin(k,[5,15])
        strength = np.where(stone, 1.26, 1.)
        tooth = np.minimum(0., layer(1.95, 3.25)+.27)
        shift = (.78+grade)*stripe + .72*grade*rib + tooth*.24
        h = land.height + influence*strength*shift
        crest = ndi.maximum_filter(h, 3)
        notch = ndi.minimum_filter(h, 3)
        h += .22*influence*np.where(joint>.49, crest-h, np.where(joint<-.56, notch-h, 0.))
    rock_cut = trial in ('seam', 'ledge', 'benches')
    if rock_cut:
        # Stay near natural rock, far from the flood line, sills and paths.
        # A tight seam follows bedding; a ledge has wider shelves interrupted
        # by occasional 1 m faces. Neither changes a material identifier.
        domain = ndi.maximum_filter((k == 15) | ((k == 5) & (land.pit_dist < 53)), 13)
        weight = influence*domain
        polarity = np.tanh(1.34*layer(4.9,1.9) + .8*layer(1.64,3.2))
        axis = .11*land.x-.063*land.z+stripe*.59
        if trial == 'benches':
            # Preserve the forest floor next to water, the wet quarry
            # outcrops and the open pass at the edge of the woods.
            setback = ndi.distance_transform_edt(land.shore>9.)
            weight *= np.clip(setback/8., 0., 1.)
            weight *= np.clip((dist-2.0)/4., 0., 1.)
        if trial in ('ledge', 'benches'):
            stone = .43*polarity + .78*stripe + .28*rib
            cut = smooth + weight*stone
            # Group semiblocks into intermittent broad, stepped platforms.
            bench = np.rint(cut - axis*.12)+axis*.12
            if trial=='benches':
                # Drift fractures out of phase across the ridge so the
                # silhouettes break in groups instead of round notches.
                notch = np.tanh(1.7*np.sin(2.1*axis + .36*joint))
                seam = smooth+.37*polarity+.63*notch+.17*joint
                bench += (seam-bench)*np.clip(.28+.24*rib+.33*joint,.0,.77)
            h = y + weight*(.73*(bench-smooth) + .33*stone + smooth-y)
        else:
            faults = np.tanh(2.45*np.sin(2.1*axis + .36*joint))
            h = y + weight*(smooth-y+.37*polarity+.63*faults+.17*joint)
        influence = weight
    reach = .5 if trial == 'fold' else 1.
    target = np.clip(np.rint(h*2)*.5, y-reach, y+reach)
    target[influence == 0] = y[influence == 0]
    cross = ndi.generate_binary_structure(2,1)
    # Preserve all original cardinal crossings. Never add a >1 m step or
    # steepen an existing cliff. Avoid introducing new one-pixel pits.
    step = 1. if rock_cut else .5
    if trial=='benches':
        # Set aside 1 m faces for the blasted upper walls. Keep every
        # other walkable slope within half a metre of its neighbours.
        step = np.where((land.pit_dist<58.) & (land.z<232.) & (land.shore>16.),1.,.5)
    if rock_cut:
        # The small cross removes isolated spurs in both signs. Protect
        # every unchanged grid point when relaxing the surrounding heights.
        target = np.where(influence > 0, ndi.median_filter(target,footprint=cross), y)
        target = np.clip(target,y-reach,y+reach)
    for _ in range(64):
        before = target.copy()
        target = np.where((target>y) & (ndi.minimum_filter(target, footprint=cross)<target-step),target-.5,target)
        target = np.where((target<y) & (ndi.maximum_filter(target, footprint=cross)>target+step),target+.5,target)
        if np.array_equal(before,target): break
    for axis in [0,1]:
        allowed = step if np.ndim(step)==0 else np.maximum(np.take(step,np.arange(step.shape[axis]-1),axis=axis),np.take(step,np.arange(1,step.shape[axis]),axis=axis))
        assert (np.abs(np.diff(target, axis=axis))<=np.maximum(allowed,np.abs(np.diff(y, axis=axis)))).all()
    assert (target[dist<=2.]==y[dist<=2.]).all()
    assert (target*2==np.rint(target*2)).all()
    return target.astype('f')


def main(out, trials):
    original = land.y
    baseline = (land.ROOT/'land.bin').read_bytes()
    mat, offset = read(baseline,0)
    levels,_ = read(baseline,offset)
    assert original.tobytes() == levels and mat[::3] == land.material.tobytes()
    assert land.ROOT.parents[3] not in [out,*out.parents]
    out.mkdir(parents=True,exist_ok=True)
    for trial in trials:
        land.y = candidate = fracture(original,trial)
        data = land.encode()
        atlas, offset = read(data,0)
        pixels,_ = read(data,offset)
        assert atlas[::3] == mat[::3] and pixels == candidate.tobytes()
        if trial=='benches':
            # Keep both immutable captures and Lab repros portable. Each
            # proof identifies the baked source and verifies its own bytes.
            import hashlib
            assert not np.any((candidate!=original) & (land.shore<=9.))
            file = out/'bench16.bin'
            sig=hashlib.sha256(baseline).digest()+hashlib.sha256(data).digest()
            tmp = file.with_suffix('.tmp')
            tmp.write_bytes(sig+data)
            tmp.replace(file)
            print(file.name,len(data),'modified',np.count_nonzero(candidate-original),'peak',float(np.abs(candidate-original).max()))
            continue
        file = out/('strata_'+trial+'.zip')
        with zipfile.ZipFile(file,'w',compression=zipfile.ZIP_STORED) as z:
            z.writestr('scenes/dev/world/cp14/land.bin',data)
        print(file.name,len(data),'modified',np.count_nonzero(candidate-original),'peak',float(np.abs(candidate-original).max()))
    land.y=original


if __name__ == '__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('out',type=Path)
    p.add_argument('--trials',choices=['fold','shelf','seam','ledge','benches'],nargs='+',default=['fold','shelf'])
    args=p.parse_args()
    main(args.out.resolve(),args.trials)
