"""Check Creek finish atlas, projection and material data in a native survey.
Usage: py -3 tests/creek_surface.py survey/world.json measure/registry.json
"""
import csv
import json
from collections import Counter
from pathlib import Path
import sys
import numpy as np

def bounds(code, label_width):
    # Mirror the stitch atlas dispatch in creek_finish.gdshader. Small art
    # occupies up to one 32 x 32 safe rectangle within each padded 40px cell.
    if 128 <= code < 288:
        i=code-128
        offset=320 if i>=142 else 240 if i>=108 else 88 if i>=96 else 0
        return [(i%6*84,200+i//6*20+offset,label_width,7)]
    if code>=372:
        route,i=divmod(code-372,112)
        tile=i+168
        extra=2 if route in (4,8) else int(route==3)
    else:
        tile=code-204 if code>=288 else code-44 if code>=64 else code%32-10
        extra=0
    bins=[]
    for i in range(tile,tile+extra+1):
        y=568 if i>=156 else 576 if i>=144 else 488 if i>=132 else 360 if i>=84 else 320 if i>=60 else 0
        bins.append((i%12*40,i//12*40+y,32,24 if i>=84 else 32))
    return bins


def audit(data,reg,folder):
    sizes=set()
    for item in reg['items']:
        if 'stitch' in item['bindings']:
            sizes.add(tuple(map(int,item['bindings']['stitch'].split('×'))))
    assert len(sizes)==1
    width,height=next(iter(sizes))
    counts=Counter()
    for data_points,indices in data['meshes'].values():
        v=np.asarray(data_points)
        assert np.isfinite(v).all() and len(indices)%3==0
        counts['vertices']+=len(v)
        counts['profile_triangles']+=len(indices)//3
    with (folder/'surfaces.csv').open('w',encoding='utf-8-sig',newline='') as f:
        w=csv.writer(f)
        w.writerow('site part id layer profile material print grain projected_px_per_m flag'.split())
        for k,d in data['sites'].items():
            if k in ('valley','street'):continue
            for i,p in enumerate(d['parts']):
                code,material=divmod(round(p[4]),32)
                grain=int(p[5])%2
                m=np.array(p[9:18]).reshape(3,3)
                lengths=np.linalg.norm(m,axis=1)
                flag=''
                if not np.isfinite(p[3:18]).all() or min(lengths)<=0:flag='nonfinite/zero'
                if code>=10:
                    counts['art']+=1
                    if 128<=code<288:counts['words']+=1
                    for x,y,a,b in bounds(code,p[3]):
                        if x<0 or y<0 or x+4+a>width or y+4+b>height:flag='atlas'
                if p[4]>=0 and material>16:flag='unknown channel'
                if p[1]==1 and p[3]>.5*min(lengths):flag='bevel'
                if p[4]<0:counts['glass']+=1
                if material==3:counts['grain']+=1
                if flag:counts[flag]+=1
                counts['parts']+=1
                w.writerow([k,i,p[2],p[0],p[1],material if p[4]>=0 else -1,code,grain,
                            0 if p[4]<0 else round(16/1.22,3) if material==3 else 16,flag])
    print(dict(counts),'stitch',width,height)

if __name__=='__main__':
    scene,measure=map(Path,sys.argv[1:3])
    audit(json.loads(scene.read_text('utf8')),json.loads(measure.read_text('utf8')),scene.parent)
