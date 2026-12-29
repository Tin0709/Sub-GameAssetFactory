"""Council fire trail. All coordinates are survey metres, north = -Z."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.spatial import cKDTree


def grade(x,z,h,mat,x0,z0):
    # Follow the existing half-step contours outside the gathering areas.
    sl=np.s_[427-z0:526-z0,797-x0:870-x0]
    X,Z,Y,K=x[sl],z[sl],h[sl],mat[sl]
    turf=K<=2
    def apron(cx,cz,rx,rz):
        return np.hypot(np.maximum(abs(X-cx)-rx,0.),np.maximum(abs(Z-cz)-rz,0.))
    radius=np.hypot(X-841.5,Z-510.5)
    gate=apron(845.5,443.,4.5,4.)
    picnic=apron(851.5,502.5,3.5,3.5)
    clearing=np.minimum(picnic,np.maximum(radius-8.5,0.))
    for edge,level in [(gate,4.),(clearing,9.5)]:
        assert turf[edge==0].all()
        nearby=turf & (edge<5.)
        w=1.-edge[nearby]/5.
        Y[nearby]+=(level-Y[nearby])*w*w*(3.-2.*w)
        Y[edge==0]=level

    # Keep both porches level with their halls. Ease the uphill cut
    # and downhill fill by allowing one half-step per two metres of run.
    lodge=np.minimum(apron(857.5,469.5,4.,6.),apron(851.5,469.5,2.,4.))
    dining=apron(814.,510.5,7.5,8.)  # x806..821 includes the east veranda
    pavilion=apron(850.5,489.5,6.,4.)
    for edge,level in [(lodge,6.),(dining,9.5),(pavilion,8.5),
                       (apron(857.5,452.5,4.,5.),4.5),(apron(826.5,469.5,4.,5.),5.5)]:
        assert turf[edge==0].all()
        bank=turf & (edge<7.)
        rise=.25*edge[bank]
        Y[bank]=np.clip(Y[bank],level-rise,level+rise)

    # Monotone southward progression. The repeated easting leaves a
    # straight approach between the gate posts, with no spline overshoot.
    knots=np.array([[841.5,430.5],[844.,434.],[845.5,439.],[845.5,447.],
                    [842.,457.],[842.8,463.],[840.,470.],[832.,477.],
                    [828.,485.],[830.2,493.],[837.5,503.5],[841.5,510.5]])
    curve=PchipInterpolator(knots[:,1],knots[:,0])
    northing=np.linspace(430.5,510.5,801)
    line=np.column_stack((curve(northing),northing))
    gap=cKDTree(line).query(np.column_stack((X.ravel(),Z.ravel())))[0].reshape(X.shape)
    tread=gap<1.28+.11*np.cos(.39*Z)+.08*np.sin(.48*X-.27*Z)
    worn=radius<5.+.31*np.sin(.96*X+.39*Z)+.26*np.cos(1.07*Z-.45*X)
    # Supper traffic follows the contour to the drinking urn. Leave
    # islands of sod outside the bench ends and in the re-entrant corner.
    spur=np.array([[844.,507.],[845.5,505.],[848.,504.],[850.,503.]])
    # The aid entrance needs a wider, level stretcher approach from the gate.
    gravel=(X>=843.5)&(X<=854.5)&(abs(Z-452.5)<=1.)
    gravel |= (X>=829.5)&(X<=840.5)&(abs(Z-470.)<1.)
    for a,b in zip(spur,spur[1:]):
        dx,dz=b-a
        t=np.clip(((X-a[0])*dx+(Z-a[1])*dz)/(dx*dx+dz*dz),0.,1.)
        gravel |= np.hypot(X-a[0]-t*dx,Z-a[1]-t*dz)<.95
    gravel |= np.hypot((X-851.5)*.81,Z-502.5)<2.05
    # Cross the lawn between the main walk and the west opening, then
    # turn south from the centre bay to the serving end of the table.
    west=489.5+.88*np.sin(np.pi*(X-829.5)/15.)
    gravel |= (X>=829.5)&(X<=844.5)&(abs(Z-west)<1.13)
    turn=np.clip((Z-493.5)/9.,0.,1.)
    south=850.5-1.15*turn*turn*(3.-2.*turn)
    gravel |= (Z>=493.5)&(Z<=502.5)&(abs(X-south)<1.09)
    # Ease into the porch facing west with two cells of tread per column.
    turn=np.clip((X-841.5)/8.,0.,1.)
    centre=467.5+2.*turn*turn*(3.-2.*turn)
    gravel |= (X>=841.5)&(X<=852.5)&(Z>=centre-1.)&(Z<centre+1.)
    # From the dining porch, skirt the southern side of the hemlocks,
    # then pass north of the pennant into the gap between the benches.
    supper=PchipInterpolator([820.5,826.5,830.5,834.5,838.5],
                             [510.5,511.5,511.5,509.5,509.5])
    centre=supper(np.clip(X,820.5,838.5))
    gravel |= (X>=820.5)&(X<=838.5)&(Z>=centre-1.)&(Z<centre+1.)
    gravel |= (Z>=493.5)&(Z<=495.5)&(abs(X-850.5)<1.1+.46*(495.5-Z))
    K[turf & (tread|worn|gravel)]=9

    # Keep the final step close to one metre, including the ring centre.
    arc=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(line,axis=0),axis=1))]
    stations=np.linspace(0.,arc[-1],round(arc[-1])+1)
    path=np.column_stack([np.interp(stations,arc,v) for v in line.T]).round(3)
    i,j=np.floor(path-[x0,z0]).astype(int).T
    assert np.all(mat[j,i]==9)
    assert np.max(abs(np.diff(np.rint(h[j,i]*2))))<=1.
    return path.tolist()


def landing(x,z,h,mat,x0,z0):
    """Footpath from Hickory's east veranda to the creek landing."""
    sl=np.s_[441-z0:516-z0,701-x0:829-x0]
    X,Z,Y,K=x[sl],z[sl],h[sl],mat[sl]
    # Wrap the north gable, then follow the wooded shoulder above the stream.
    knots=np.array([[822.5,510.5],[824.,505.],[823.,499.],[814.,498.],
                    [805.,499.],[795.,495.],[786.,485.],[776.,483.],
                    [765.,475.],[750.,476.],[738.,470.],[725.,468.],
                    [716.,460.],[708.,455.5],[704.5,455.5]])
    def chain(line):
        return np.r_[0.,np.cumsum(np.linalg.norm(np.diff(line,axis=0),axis=1))]
    span=chain(knots)
    line=PchipInterpolator(span,knots)(np.linspace(0.,span[-1],1601))
    arc=chain(line)
    stations=np.linspace(0.,arc[-1],round(arc[-1])+1)
    route=np.column_stack([np.interp(stations,arc,v) for v in line.T]).round(3)
    gap=cKDTree(line).query(np.column_stack((X.ravel(),Z.ravel())))[0].reshape(X.shape)
    dry=(K<=3)|(K==5)
    # Level the final two columns and bench the steepest reach. A constant
    # height across each column avoids diagonal double steps near the bank.
    bench=np.interp(X,[705.5,716.5,725.5,737.5,746.5,751.5],[-3.,.5,3.5,7.5,9.5,9.5])
    cuts=dry & (X>=704.) & (X<751.) & (gap<11.)
    blend=np.clip((11.-gap[cuts])/9.3,0.,1.)*np.clip((751.-X[cuts])/5.,0.,1.)
    # Blend downhill to the wet edge independently. Do not lift the bank
    # into a retaining wall where the creek hooks east under the pier.
    blend*=np.clip((X[cuts]-703.5)/1.,0.,1.)
    Y[cuts]+=(bench[cuts]-Y[cuts])*blend
    dock=(X>=704.)&(X<706.)&(Z>=454.)&(Z<457.)
    assert dry[dock].all()
    Y[dock]=-3.
    Y[(X==704.5)&(Z==457.5)]=-3.5
    main=(gap<1.22+.11*np.sin(X*.54+Z*.33))&(X>=704.)
    # Short kitchen service spur stops outside the rear cylinder cage.
    service=(Z>=498.5)&(Z<=510.5)&(abs(X-(805.5-.95*np.sin((Z-498.5)*.29)))<1.05)
    porch=(X>=820.5)&(X<=824.5)&(abs(Z-510.5)<=1.)
    K[dry & (main|dock|service|porch)]=9
    return route.tolist()
