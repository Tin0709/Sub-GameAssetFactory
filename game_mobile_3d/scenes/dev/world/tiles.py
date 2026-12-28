"""Emit one independently inflatable record per 50 m tile. No per-block nodes."""
from survey import *
import struct, zlib
def encode(style):
    y=np.round(h*(1 if style=='A' else 2))/(1 if style=='A' else 2)
    y=np.where((mat==4)&(y>=water),y-1,y)
    y[pad<=0]=-.113
    y[mat==14]=-.06
    y[(road<=0)&(pad>0)&(mat==12)]=-.015
    if not trial:
        mill=(x>=116)&(x<218)&(abs(z-24)<6)
        y[mill&(mat==12)]=-.015
        y[mill&(mat==11)]=0.
    y=np.round(y,3).astype('f')
    def corners(v):
        b=np.pad(v,1,mode='edge')
        return (b[:-1,:-1]+b[1:,:-1]+b[:-1,1:]+b[1:,1:])*.25
    col=corners(y)
    smooth=np.zeros_like(y,dtype=bool)
    if style=='C':
        smooth=~np.isin(mat,[3,4,5,13,15])
        y=np.where(smooth,h,y)
        col=corners(y)
    # Paired edge endpoints for true risers, or shared heights for smooth slopes.
    A,B,C,D=[np.where(smooth,a,y) for a in [col[:-1,:-1],col[:-1,1:],col[1:,1:],col[1:,:-1]]]
    wet_world=mat==4
    visible=np.maximum(col,np.pad(np.where(wet_world,water,-100.),((0,1),(0,1)),mode='edge'))
    def previous(field,side):
        # Clamp only at the county boundary. A tile edge is not a wrap.
        start=J if side==1 else I
        if start==0:
            return np.take(field[sl],np.maximum(np.arange(50)-1,0),axis=side-1)
        k,l=J-(side==1),I-(side==2)
        return field[k:k+50,l:l+50]
    shade=nd.maximum_filter(y,3)-y
    # Albedo index, lee contact, wet edge, and physical planting height.
    atlas=np.stack((mat,np.clip(shade*156,0,255),np.clip(128+(water-y)*68,0,255)),axis=-1).astype('uint8')
    # Flow byte, zero for still ponds. Low six bits hold the tangent,
    # high two bits identify the lip, tail pool and trailing aeration.
    # Keep blue untouched for physical bed and planting heights.
    rows,cols=np.where(wet_world & (flow!=0))
    up=np.zeros(len(rows),bool)
    down=up.copy()
    tail=up.copy()
    for dz,dx in ((-1,0),(1,0),(0,-1),(0,1),(-1,-1),(-1,1),(1,-1),(1,1)):
        for scale in (1,2):
            v=(rows+dz*scale).clip(0,len(y)-1)
            u=(cols+dx*scale).clip(0,y.shape[1]-1)
            adjacent=wet_world[v,u] & (flow[v,u]!=0)
            change=water[v,u]-water[rows,cols]
            if scale==1:
                up |= adjacent & (change<0)
                down |= adjacent & (change>0)
            else:
                tail |= adjacent & (change>0)
    slope=np.select([up,down,tail],[1,2,3],default=0)
    atlas[:,:,1][wet_world]=0
    atlas[rows,cols,1]=1+np.rint((flow[rows,cols]-1)*(62./254.))+64*slope
    planted=(mat==6)|(mat==7)|(mat==8)
    atlas[:,:,2][planted]=axis_map[planted]*255
    # Leave broad gates and machinery turns open. A patchy woody strip
    # occupies just the outer two metres of selected field margins.
    border=(mat==19)
    clearance=cv2.distanceTransform((~np.isin(mat,[9,10,11,12,13,14])).astype('uint8'),cv2.DIST_L2,5)
    edge=cv2.distanceTransform((parcel>0).astype('uint8'),cv2.DIST_L2,5)
    belt=(edge<=2.56)&(clearance>4.5)&(sin(x*.064+z*.025)+cos(z*.073-x*.024)>.03)
    atlas[:,:,2][border]=np.where(belt[border],255,0)
    # Store the local centre-line normal and signed offset in the two
    # non-material channels of dirt track cells. A 1 m ramp then evaluates
    # both tyre ruts at the same pixel pitch as the surrounding soil.
    from scipy.spatial import cKDTree
    paths=[spline(path) for j,path in enumerate(routes) if j not in trail_ids]
    if not trial:
        # Follow the actual clearance replay (7 m rear axle turns). Include
        # dense tangent samples so the two tread marks continue round each
        # shoulder without painting a road over the centre of the yard.
        a=np.linspace(np.pi,1.5*np.pi,36)
        bend=np.stack((-682+7*np.cos(a),-19.5+7*np.sin(a)),axis=1)
        turn=bend[::-1].copy()
        turn[:,0]=-1332-turn[:,0]
        lead=np.stack((np.full(105,-689.),np.linspace(20.,-19.5,105,endpoint=False)),axis=1)
        rear=np.stack((np.linspace(-682.,-650.,86)[1:-1],np.full(84,-26.5)),axis=1)
        paths.append(np.vstack((lead,bend,rear,turn,lead[::-1]+[46.,0.])))
    normals=[]
    for path in paths:
        along=np.gradient(path,axis=0)
        normals.append(np.stack([-along[:,1],along[:,0]],axis=1)/np.maximum(np.linalg.norm(along,axis=1,keepdims=True),1e-6))
    indices=np.where((mat==9)|(mat==10))
    points=np.column_stack([x[indices],z[indices]])
    samples=np.vstack(paths)
    dist,near=cKDTree(samples).query(points)
    normal=np.vstack(normals)[near]
    delta=points-samples[near]
    lateral=(normal*delta).sum(axis=1)
    # A zero direction marks footpaths and bridge decks. Never let a
    # centreline extend indefinitely along the tangent beyond a field gate.
    use=(dist<3.4)&(dist**2-lateral**2<.36)&(wood[indices]>2.)
    if not trial:
        # Industrial shoulders are worn earth, not the tall twin grass
        # ridges of the farm lanes. Keep both wheel impressions intact.
        use&=(near<len(samples)-len(paths[-1]))|(dist<1.76)
    valid=tuple(axis[use] for axis in indices)
    atlas[indices[0],indices[1],1:]=0
    angle=np.arctan2(normal[use,1],normal[use,0])
    atlas[valid[0],valid[1],1]=1+np.rint((angle+np.pi)*254/(2*np.pi)).astype('uint8')
    atlas[valid[0],valid[1],2]=np.rint(128+lateral[use]*32).clip(0,255).astype('uint8')
    # Top of the blue band is reserved for runtime tree contacts in grass.
    grass=mat<=2
    atlas[:,:,2][grass]=np.minimum(atlas[:,:,2][grass],188)
    # Fans of scree below steep beds. 189..231 in grass blue is talus,
    # leaving 255 for a tree root. Keep the collision survey untouched.
    dist=cv2.distanceTransform((mat!=15).astype("uint8"),cv2.DIST_L2,5)
    foot=grass&(dist<7)&(clearance>3.5)
    rise=cv2.dilate(np.where(mat==15,y,-100.),np.ones((13,13),'uint8'))[foot]-y[foot]
    tongues=sin(x[foot]*.78+z[foot]*.41)+cos(z[foot]*.73-x[foot]*.15)
    scatter=ease((6.3-dist[foot]+tongues*1.47)/5.)*ease((rise-.4)/3.)
    atlas[:,:,2][foot]=np.where(scatter>.12,189+np.round(scatter*42),atlas[:,:,2][foot])
    # Mown verge. Fade turf into the outer 4–7 m of residential lawns.
    # Only this land class uses blue as a verge amount. No new class or seed.
    atlas[:,:,2][mat==13]=0
    if not trial:
        margin=cv2.distanceTransform((mat==13).astype("uint8"),cv2.DIST_L2,5)
        for tag,bx,bz,yaw,_ in lots:
            curb=143 if tag.startswith("Elm") else 84 if tag.startswith("Laurel") else 24
            length=32 if yaw==90 else abs(curb-bz)
            side=1 if yaw==0 else -1
            sl=np.s_[bz-z0-17:bz-z0+18,bx-x0-16:bx-x0+length+1] if yaw==90 else np.s_[bz-z0-length-16:bz-z0+length+17,bx-x0-15:bx-x0+16]
            xx,zz=x[sl],z[sl]
            u,v=(bz-zz,xx-bx) if yaw==90 else (side*(xx-bx),side*(zz-bz))
            side_yard=((u< -10.9)|(u>11.96))&(v> -16)&(v<length-6.2)
            rear=(v< -12.2)&(v> -16)&(abs(u)<14.)
            # Keep the entry walk, car pads, letterbox and public footway clear.
            front=(v>10.85)&(v<length-6.2)&(u< -3.15)&(abs(u)<12.1)
            mask=(mat[sl]==13)&(road[sl]>2.67)&(side_yard|rear|front)
            wav=sin(xx*.393+zz*.217)+cos(zz*.584+xx*.11)
            weight=1.-ease((margin[sl]-.96+wav*.86)/5.7)
            target=atlas[sl][:,:,2]
            target[mask]=np.maximum(target[mask],np.rint(245.*weight[mask]).astype('uint8'))
    # Meadow and field G is independent of the road, water and yard codes.
    # Four ternary digits (flat, uphill, downhill), plus the height phase
    # in half-metres. Reserve 243..250 for scarps taller than three steps.
    # Sample before partitioning to preserve contacts at the HLOD borders.
    if style!='C':
        edge_cells=(mat<=2)|planted|((mat>=16)&(mat<=19))
        flags=np.zeros_like(mat,dtype=np.uint8)
        for dim,bit in [(1,1),(0,9)]:
            left,right=(slice(None),slice(None,-1)),(slice(None),slice(1,None))
            if dim==0:left,right=left[::-1],right[::-1]
            diff=y[right]-y[left]
            up,down=diff>.31,diff<-.31
            flags[left]+=np.where(up,bit*3,np.where(down,bit*6,0)).astype(np.uint8)
            flags[right]+=np.where(down,bit,np.where(up,bit*2,0)).astype(np.uint8)
        phase=np.rint(y*2).astype(np.int16)
        flags+=np.where(flags!=0,(phase%3)*81,0).astype(np.uint8)
        scarp=y-nd.minimum_filter(y,footprint=nd.generate_binary_structure(2,1))>1.5
        flags[scarp]=243+(phase[scarp]%8)
        atlas[:,:,1][edge_cells]=flags[edge_cells]
    # Walk grid follows the visible top. Only town / farm paving has a physical level above it.
    walk=corners(np.where(pad<=0,0,y))
    stream=bytearray()
    def write(b):
        c=zlib.compress(b,4)
        stream.extend(struct.pack('<II',len(b),len(c)))
        stream.extend(c)
    write(atlas.tobytes())
    write(y.astype('<f4').tobytes())
    def panel(u,v,r,t,a,b,c,e,side=0):
        # u,v and r,t are opposite corners on the map. side 1 faces along z, side 2 faces along x.
        if side==1:verts=[u,a,v,r,b,v,r,c,v,u,e,v]
        elif side==2:verts=[u,a,v,u,b,t,u,c,t,u,e,v]
        else:verts=[u,a,v,r,b,v,r,c,t,u,e,t]
        return np.array(np.broadcast_arrays(*verts),dtype='<f4').T.reshape(-1,12)
    for J in range(0,d,50):
        for I in range(0,w,50):
            X,Z=I+x0,J+z0
            sl=np.s_[J:J+50,I:I+50]
            a,b,c,e=A[sl],B[sl],C[sl],D[sl]
            # merge maximal planar row runs, material sampling stays world anchored
            cut=(a!=b)|(b!=c)|(c!=e)
            j,i=np.where(cut|np.roll(cut,1,1)|(a!=np.roll(a,1,1))|(np.arange(50)==0))
            n=np.r_[i[1:],0]
            n[n==0]=50
            panels=[panel(X+i,Z+j,X+n,Z+j+1,a[j,i],b[j,i],c[j,i],e[j,i])]
            for side,left,right,other,opposite in [(1,a,b,D,C),(2,a,e,B,C)]:
                m,o=previous(other,side),previous(opposite,side)
                j,i=np.where((abs(left-m)>.0001)|(abs(right-o)>.0001))
                panels.append(panel(X+i,Z+j,X+i+1,Z+j+1,left[j,i],right[j,i],o[j,i],m[j,i],side))
            # Water terraces are long, with vertical joins only at pool changes.
            wet=mat[sl]==4
            j,i=np.where(wet)
            if len(j):
                y0=water[sl][j,i]
                panels.append(panel(X+i,Z+j,X+i+1,Z+j+1,y0,y0,y0,y0))
                for side in (1,2):
                    adj=previous(water,side)
                    k,l=np.where(wet & previous(wet_world,side) & (water[sl]!=adj))
                    a0,a1=water[sl][k,l],adj[k,l]
                    panels.append(panel(X+l,Z+k,X+l+1,Z+k+1,a0,a0,a1,a1,side))
            # Overview tier, continuous boundary samples + skirts for mixed resolutions.
            grid=visible[J:J+51:5,I:I+51:5]
            j,i=np.mgrid[0:10,0:10].reshape(2,-1)
            far=[panel(X+i*5,Z+j*5,X+i*5+5,Z+j*5+5,grid[j,i],grid[j,i+1],grid[j+1,i+1],grid[j+1,i])]
            for side in (1,2):
                for t in (0,50):
                    k=np.arange(50)
                    u,v=(k,t) if side==1 else (t,k)
                    a0=col[J+v,I+u]
                    a1=col[J+v+(side==2),I+u+(side==1)]
                    b0=np.interp(np.arange(51),np.arange(0,51,5),grid[t//5,:] if side==1 else grid[:,t//5])
                    a2,a3=[f[sl][np.minimum(v,49),np.minimum(u,49)] for f in ((A,B) if side==1 and t==0 else (D,C) if side==1 else (A,D) if t==0 else (B,C))]
                    hi=np.maximum(a2,b0[:-1])
                    hj=np.maximum(a3,b0[1:])
                    panels.append(panel(X+u,Z+v,X+u+1,Z+v+1,hi,hj,np.minimum(a3,b0[1:])-.018,np.minimum(a2,b0[:-1])-.018,side))
            write(np.concatenate(far).tobytes())
            write(np.concatenate(panels).tobytes())
            write(walk[J:J+51,I:I+51].astype('<f4').tobytes())
    print(style,len(stream))
    from cell_cache import publish
    publish(out/(name+style+'.cells'),stream)
for version in ('ABC' if trial else 'B'):encode(version)
