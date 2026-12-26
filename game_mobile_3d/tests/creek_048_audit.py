"""Screen every registered assembly. Box envelopes are candidates, never automatic deletions."""
from pathlib import Path
import csv, json, sys
import numpy as np
from collections import defaultdict

def inspect(row):
    a=row['pieces']
    lo,hi=(np.array([p[k] for p in a]) for k in (3,4))
    area=np.sort(hi-lo)
    tris=np.array([p[2][0] for p in a])
    tiny=(area[:,1]<=.081)|((area[:,0]<.026)&(area[:,2]<.52))
    bevel=sum(32 for p in a if p[0]==1)
    # Signed separation. Graph islands can be legitimate accessories.
    gap=np.maximum(lo[:,None]-hi,lo-hi[:,None])
    adjacent=gap.max(2)<.001
    left=set(range(len(a)))
    islands=0
    while left:
        todo=[left.pop()]
        islands+=1
        while todo:
            near=left.intersection(np.where(adjacent[todo.pop()])[0])
            left-=near
            todo.extend(near)
    close=((gap.max(2)>=.001)&(gap.max(2)<.022)).sum()//2
    overlap=(np.minimum(hi[:,None],hi)-np.maximum(lo[:,None],lo))>.002
    covers=(lo[:,None]>=lo-.0001)&(hi[:,None]<=hi+.0001)
    hidden=same=0
    for i in range(3):
        plane=[k for k in range(3) if k!=i]
        flat=overlap[:,:,plane].all(2)
        inside=covers[:,:,plane].all(2)
        for face,other in [(hi,lo),(lo,hi)]:
            same+=np.triu(flat&(abs(face[:,None,i]-face[:,i])<.0001),1).sum()
            hidden+=(inside&(abs(face[:,None,i]-other[:,i])<.0001)).any(1).sum()
    return [row['triangles'],row['vertices'],row['materials'],len(a),bevel,int(tris[tiny].sum()),hidden,same,close,islands-1]

fields=['tris','vertices','materials','parts','bevel_extra_tris','small_tris_proxy','covered_faces','coplanar_pairs','near_pairs','extra_islands']
def save(name,header,rows):
    with (path/(name+'.csv')).open('w',encoding='utf-8-sig',newline='') as f:
        w=csv.writer(f)
        w.writerow(header)
        w.writerows(rows)
path=Path(sys.argv[1])
reg=json.loads((path/'registry.json').read_text(encoding='utf8'))
group=defaultdict(list)
detail=[]
for r in reg['items']:
    result=inspect(r)
    detail.append([r['instance'],r['variant'],r['source'],*result])
    group[r['id']].append(result)
save('placements',['uid','variant','source']+fields,detail)
rank=[]
for key,lines in group.items():
    t=np.array(lines)
    rank.append([key,len(lines),min(t[:,0]),max(t[:,0]),*t.sum(0)])
rank.sort(key=lambda r:-r[4])
save('priority',['id','copies','min_tris','max_tris']+fields,rank)
print('defs, placements, totals',len(rank),len(detail),np.array([r[3:] for r in detail]).sum(0))
print('all touched batches',len(reg['batches']),sum(n*c[0] for n,c in reg['batches'].values()),reg['tex'],reg['mats'])
for row in rank[:8]:print(*row)
