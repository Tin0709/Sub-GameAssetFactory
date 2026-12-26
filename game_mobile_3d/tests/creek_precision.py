"""Run after creek_045.gd data --full-bevel. Coordinates in metres.
Hard failures for explicit contracts. Broad phase candidates in audit.csv
need visual review (layer state, trim sockets and hidden faces matter).
"""
from collections import defaultdict, Counter
from pathlib import Path
from itertools import product
from math import isfinite, floor
import csv
import sys

EPS = .0002
reports = []
errors = []


class Box:
    def __init__(self, i, row):
        self.i, self.layer = i, row[0]
        vals = list(map(float, row[1:]))
        self.p, self.d = vals[:3], vals[3:6]
        self.lo = [p-d/2 for p,d in zip(self.p,self.d)]
        self.hi = [p+d/2 for p,d in zip(self.p,self.d)]
        self.e, self.kind = vals[6:8]
        self.axial = abs(vals[11]-2) < .0001
        self.valid = all(map(isfinite, vals)) and min(self.d)>2*self.e and abs(vals[9]-1)<.001

    def cells(self):
        return product(*(range(floor(a-.026), floor(b+.026)+1) for a,b in zip(self.lo,self.hi)))

    def depth(self, other, axis):
        return min(self.hi[axis],other.hi[axis])-max(self.lo[axis],other.lo[axis])


def flag(rule, a, b=None, value=0, hard=False):
    row = [name,rule,a.i,b.i if b else '-',round(value,6),a.layer,*map(lambda x: round(x,4),a.p)]
    reports.append(row)
    if hard:
        errors.append(row)


def scan(boxes):
    grid = defaultdict(list)
    planes = defaultdict(list)
    for a in boxes:
        # Shared compact material code. Letter quads are not structural boxes.
        page, material = divmod(a.kind, 32)
        known = 0 <= page <= 8 or 10 <= page <= 29 or 42 <= page <= 61 or 64 <= page <= 103
        if not a.valid or not a.kind.is_integer() or material > 16 or not known:
            flag('transform/UV',a,hard=True)
        if not a.axial:
            continue
        for cell in a.cells():
            grid[cell].append(a)
        for axis in range(3):
            for side,coord in enumerate([a.lo[axis],a.hi[axis]]):
                planes[axis,side,round(coord,4)].append(a)
    for (axis,_,_),items in planes.items():
        u,v=(axis+1)%3,(axis+2)%3
        items.sort(key=lambda a:a.lo[u]+a.e)
        for i,a in enumerate(items):
            for b in items[i+1:]:
                if b.lo[u]+b.e>=a.hi[u]-a.e-EPS:
                    break
                w=min(a.hi[u]-a.e,b.hi[u]-b.e)-b.lo[u]-b.e
                h=min(a.hi[v]-a.e,b.hi[v]-b.e)-max(a.lo[v]+a.e,b.lo[v]+b.e)
                if w>EPS and h>EPS:
                    flag('plane',a,b,w*h,all(abs(i-j)<EPS for i,j in zip(a.p+a.d,b.p+b.d)))
    for a in boxes:
        if not a.axial:
            continue
        nearby=set(b for cell in a.cells() for b in grid[cell] if b!=a)
        if a.layer in ('decor','decor_up','fit','staff') and a.lo[1]>.03 and min(a.d)>.04:
            if not any(all(a.depth(b,k)>=-.023 for k in range(3)) for b in nearby):
                flag('support?',a)
        if a.layer not in ('walls','up') or min(a.d[::2])<.1619 or min(a.d[::2])>.1621 or a.d[1]<2.5:
            continue
        # Only full interior runs. Doors end at their jamb and lintel, not another panel.
        axis=0 if a.d[0]>a.d[2] else 2
        for side in [a.lo[axis],a.hi[axis]]:
            if not any(b.lo[axis]-EPS<=side<=b.hi[axis]+EPS and a.depth(b,1)>1.8 and
                       a.depth(b,2-axis)>-EPS and b.layer==a.layer for b in nearby):
                flag('endpoint',a,value=side,hard=True)
        for face in (a.lo[1],a.hi[1]):
            if not any(b.lo[1]-EPS<=face<=b.hi[1]+EPS and a.depth(b,axis)>min(.05,a.d[axis]*.5)
                       and a.depth(b,2-axis)>.08 and min(b.d[::2])>1. for b in nearby):
                flag('deck',a,value=face,hard=True)
        for b in nearby:
            if b.i>a.i and abs(min(b.d[::2])-.162)<EPS and b.d[1]>2.5 and min(a.depth(b,k) for k in range(3))>.001:
                flag('crossing',a,b,hard=True)
    if name=='RedFinch':
        for y in (4.568,4.76,4.963,5.18,5.78):
            band=[a for a in boxes if a.layer=='canopy' and abs(a.p[1]-y)<EPS and max(a.d)>8]
            if len(band)!=4:
                flag('missing band',boxes[0],value=y,hard=True)
            for a in band:
                if sum(abs(min(a.depth(b,k) for k in range(3)))<EPS and max(a.depth(b,k) for k in (0,2))>.015 for b in band if a!=b)!=2:
                    flag('corner',a,value=y,hard=True)
    if name in ['Miller','Laurel','Hawkins']:
        # Both outer returns must meet on the actual trim, not just the wall.
        if name in ('Laurel','Miller'):
            x,z,s=(-1.158,-1.617,-1) if name=='Laurel' else (1.341,-1.923,1)
            for dx,dz in ((.014,.08),(.014,-.06),(.014,.094),(-.07,.096)):
                if not any(b.kind==3 and b.lo[0]<x+dx*s<b.hi[0] and b.lo[1]<.095<b.hi[1]
                           and b.lo[2]<z+dz<b.hi[2] for b in boxes):
                    flag('skirting',boxes[0],value=dz,hard=True)
        # Main gable, both slopes. Ignore porch, laundry and shed.
        sill=6.2625 if name=='Hawkins' else 3.0625
        steps={'Miller':10,'Laurel':13,'Hawkins':14}[name]
        panels=[a for a in boxes if a.layer=='roof' and abs(a.d[0]-.184)<EPS and a.kind==3 and abs(a.p[0])>4.]
        if len(panels)!=4*steps:
            flag('gable count',boxes[0],value=len(panels),hard=True)
        for a in panels:
            touching=[b for b in boxes if b.layer=='roof' and b.d[0]>9 and abs(b.p[2]-a.p[2])<EPS and abs(b.lo[1]-a.hi[1])<EPS]
            if abs(a.lo[1]-sill)>EPS or not touching:
                flag('gable',a,value=a.lo[1]-sill,hard=True)
        for a in boxes:
            if a.kind==171 and (a.d[1]<.38 or a.e>.07):
                flag('hem',a,hard=True)


folder=Path(sys.argv[1])
for name in ('AlderFoods','RedFinch','Miller','Laurel','Hawkins'):
    with (folder/(name+'.csv')).open(encoding='utf-8') as f:
        boxes=[Box(i,row) for i,row in enumerate(csv.reader(f),1)]
    scan(boxes)
    print(name,len(boxes),Counter(r[1] for r in reports if r[0]==name))
with (folder/'audit.csv').open('w',newline='') as f:
    csv.writer(f).writerows([['site','rule','id','other','measure','layer','x','y','z']]+reports)
for row in errors[:12]:
    print(row)
print('Contract failures:',len(errors))
sys.exit(int(bool(errors)))
