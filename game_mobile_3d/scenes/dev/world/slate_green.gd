extends RefCounted
## The former cut traps fines against a few protected steps. Coordinates
## are surveyed block centres and elevations, independent of cell load order.
## Keep the equipment ramp, the broad eastern face and the open strand bare.
## [x, z, elevation, half length, half depth, rise in z per metre in x]
const POCKETS={
	Vector2i(650,-350):[[693,-317,2.,5,2,-.22],[694,-307,.5,2,4,.46]],
	Vector2i(700,-350):[[708,-314,-1.,5,2,-.48],[739,-332,-1.,6,2,.11]],
	Vector2i(750,-350):[[758,-335,2.,7,2,.1],[769,-325,-1.,6,2,.16]],
	Vector2i(650,-300):[[694,-284,2.,3,6,.31],[692,-264,2.,5,2,.29]],
	Vector2i(700,-300):[[701,-292,-1.,1,4,.53],[703,-267,-1.,2,4,-.49]]}

# The garden shrub normally requires lawn. Here check its complete footprint
# on a level, dry silt or stone bench instead, before the shared occupancy pass.
static func flat(map,x:int,z:int,y:float)->bool:
	for j in range(z-1,z+2):
		for i in range(x-1,x+2):
			if map.kind(i,j) not in [5,15] or map.ground(i,j)!=y:return false
	return true

# Only the uploaded RGBA survey changes. Shingle and bedrock retain their
# three height/material fields. Encode density and the two local slopes in alpha 0..224.
static func soil(map,raster:Image):
	for key in POCKETS:
		for patch in POCKETS[key]:
			for dx in range(-patch[3]-1,patch[3]+2):
				for dz in range(-patch[4]-1,patch[4]+2):
					var x:int=patch[0]+dx
					var z:int=patch[1]+dz+roundi(dx*patch[5])
					if map.kind(x,z) not in [5,15] or map.ground(x,z)!=patch[2]:continue
					var u:float=dx/(patch[3]+1.25)
					var v:float=(z-patch[1]-dx*patch[5])/(patch[4]+1.25)
					var radius:float=sqrt(u*u+v*v)
					if radius>1.19:continue
					var slope_z:float=v/(patch[4]+1.25)
					var slope_x:float=u/(patch[3]+1.25)-patch[5]*slope_z
					var sx=clampi(roundi(6.*slope_x/maxf(.1,radius)),-2,2)
					var sz=clampi(roundi(6.*slope_z/maxf(.1,radius)),-2,2)
					var at=Vector2i(x,z)-map.offset
					var paint=raster.get_pixelv(at)
					if paint.a8!=255:continue
					paint.a8=25*roundi(radius*6.67)+5*(sz+2)+sx+2
					raster.set_pixelv(at,paint)

static func seed(key:Vector2i,state:Array,viewer,map):
	if not viewer or not POCKETS.has(key):return
	if state.size()==3:state.append({})
	var cards:Dictionary=state[3]
	var trunks:Array=map.flora.stands.get(key,[])
	var blocks:Array=map.flora.outcrops.get(key,[])
	for patch in POCKETS[key]:
		var crown=false
		for dx in range(-patch[3],patch[3]+1):
			var x:int=patch[0]+dx
			for dz in range(-patch[4],patch[4]+1):
				var z:int=patch[1]+dz+roundi(dx*patch[5])
				var soil:int=map.kind(x,z)
				if soil not in [5,15] or map.ground(x,z)!=patch[2]:continue
				var bits:=hash(Vector2i(x,z))
				var u:float=float(dx)/(patch[3]+.5)
				var v:float=float(dz)/(patch[4]+.5)
				var r:float=u*u+v*v
				if r>1. or (bits&255)>235.-r*161.:continue
				var p:=Vector3(x+.5,patch[2],z+.5)
				var crowded=false
				for rock:Transform3D in blocks:
					if p.distance_squared_to(rock.origin)<4.41:
						crowded=true
						break
				if crowded:continue
				for tree:Transform3D in trunks:
					if p.distance_squared_to(tree.origin)<2.56:
						crowded=true
						break
				if crowded:continue
				var yaw:=(bits>>8&3)*PI*.5
				if not crown and viewer.bushes and r<.34 and (bits&1)==0 and flat(map,x,z,p.y):
					viewer.shrub(cards,p,1.,yaw,false)
					crown=true
				elif viewer.short_fern>=0 and (bits>>11&3)==0:
					viewer.plant_fern(cards,viewer.short_fern,p,yaw,.94)
				else:
					# Two fan variants per page. Seat roots on one cell even on rims.
					viewer.tuft(cards,4,p,.94,yaw,true,0,.96-r*.26,0,3,soil)
