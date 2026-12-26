"""Read the same per-tile buffers as Godot. No visual claims from these checks."""
import struct, json, zlib
from pathlib import Path
import numpy as np
D=Path(__file__).parent

def audit(stem):
    info=json.loads((D/(stem[:-1]+'.json')).read_text())
    x0,z0,w,h=info['bounds']
    f=(D/(stem+'.cells')).open('rb')
    def read():
        n,c=struct.unpack('<II',f.read(8))
        a=zlib.decompress(f.read(c))
        assert n==len(a)
        return a
    surface=np.frombuffer(read(),np.uint8).reshape(h,w,3)[:,:,0]
    heights=np.frombuffer(read(),'<f4').reshape(h,w)
    seams=0
    counts=[]
    grid=np.full((h+1,w+1),np.nan,'f')
    for j in range(0,h,50):
        for i in range(0,w,50):
            far=np.frombuffer(read(),'<f4').reshape(-1,4,3)
            near=np.frombuffer(read(),'<f4').reshape(-1,4,3)
            assert len(far)==100 and np.isfinite(near).all()
            counts.append(len(near)*2)
            hit=np.frombuffer(read(),'<f4').reshape(51,51)
            g=grid[j:j+51,i:i+51]
            assert np.all(np.isnan(g)|(g==hit))
            seams+=int(i>0)+int(j>0)
            g[:]=hit
    assert f.read()==b'' and np.isfinite(grid).all()
    if stem=='forkB':
        assert len(set(r[0] for r in info['lots']))==28
        for tag,x,z,yaw,t in info['lots']:
            a=heights[z-z0-8:z-z0+8,x-x0-10:x-x0+10]
            assert np.max(np.abs(a))<.12,(tag,a.min(),a.max())
        assert np.all(np.abs(heights[surface==12])<.12)
        assert np.allclose(heights[(surface!=12)&(surface!=13)&(surface!=14)]*2,np.round(heights[(surface!=12)&(surface!=13)&(surface!=14)]*2))
    print(stem,len(counts),'cells',seams,'matched collider edges, near triangles median / p95 / peak',np.percentile(counts,[50,95,100]))

for version in ['trialA','trialB','trialC','forkB']:audit(version)
