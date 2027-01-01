"""Surveyed industrial terrace, west of Briar. All coordinates in county metres."""
import numpy as np
from scipy import ndimage as nd

def terrace(x,z,h,mat,x0,z0,ease):
    s=np.s_[-244-z0:21-z0,-900-x0:-540-x0]
    X,Z,M,H=x[s],z[s],mat[s],h[s]
    def yard(x1,x2,z1,z2,r):
        dx=np.maximum(0,np.maximum(x1+r-X,X-x2+r))
        dz=np.maximum(0,np.maximum(z1+r-Z,Z-z2+r))
        return np.hypot(dx,dz)-r
    main=np.minimum.reduce([
        yard(-882,-645,-199,-53,12),  # handling, generation and repair
        yard(-878,-749,-77,-28,14),    # marshaling
        yard(-776,-660,-223,-162,12),  # upstream wash house
        yard(-679,-574,-180,-104,15)]) # eastern switch field
    # Preserve all wet banks, farm lots and the sawmill, including their rims.
    free=(M<=2)|(M==15)
    rim=nd.distance_transform_edt(free)
    ramp=yard(-776,-760,-65,29,3)
    dist=np.minimum(main,ramp)
    blend=ease(1-dist/np.where(Z< -115,13.,26.))*ease((rim-1)/9)
    core=(dist<=0)&free
    blend[core]=1.
    # The last 42 m descend 1.5 m. A separate, sloping road deck spans
    # the half-block formation. Adjacent banks retain voxel steps.
    grade=np.clip((13-Z)/42.,0,1)*1.5
    bed=np.where((ramp<=0)&(Z> -29),np.floor(grade*2)/2,grade)
    H+=(bed-H)*blend
    M[core]=13
