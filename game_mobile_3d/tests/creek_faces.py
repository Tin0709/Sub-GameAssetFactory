"""Check local, axis-aligned CP02.5 prisms. Pass the review's parts.csv."""
import collections, csv, sys

groups=collections.defaultdict(list)
seen={}
conflicts=[]
with open(sys.argv[1], encoding='utf-8') as file:
    for line,row in enumerate(csv.reader(file),1):
        layer=row[0]
        x,y,z,w,h,d,e,kind=map(float,row[1:])
        key=tuple(round(v,4) for v in (x,y,z,w,h,d))
        if key in seen: print('duplicate',line,seen[key],key)
        seen[key]=line
        center=(x,y,z)
        size=(w,h,d)
        assert min(size)>0 and min(size)>e*2
        for a in range(3):
            b,c=(a+1)%3,(a+2)%3
            for sign in [-1,1]:
                face=round((center[a]+sign*size[a]*.5)*10000)
                u,v=center[b],center[c]
                r,t=size[b]*.5-e,size[c]*.5-e
                groups[a,sign,face].append((u-r,u+r,v-t,v+t,line,layer,key))

for plane,items in groups.items():
    items.sort()
    for i,p in enumerate(items):
        for j in range(i+1,len(items)):
            q=items[j]
            if q[0]>=p[1]-.00005:break
            w=min(p[1],q[1])-q[0]
            h=min(p[3],q[3])-max(p[2],q[2])
            if h<.00005: continue
            conflicts.append((w*h,plane,p,q))
print('parts',line,'conflicts',len(conflicts),'total area',round(sum(c[0] for c in conflicts),5))
counts=collections.Counter()
for area,plane,p,q in sorted(conflicts,reverse=True):
    key=p[5],q[5],p[6][3:],q[6][3:]
    counts[key]+=1
    if counts[key]==1:print(round(area,5),plane[:2],p[5],p[6],q[5],q[6])
sys.exit(int(bool(conflicts)))
