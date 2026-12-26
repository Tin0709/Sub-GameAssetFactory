extends RefCounted
## Metres in a movable parcel. No world positions in the height or crop functions.
const CELL=2
const X0=-118
const Z0=-146
const W=324
const D=280
const NX=1+W/CELL
const NZ=1+D/CELL
const LO=Vector2(X0,Z0)
const MERCER=Vector2(146,-98)
const MEADOW=0
const WHEAT=1
const CORN=2
const STUBBLE=3
const GRAVEL=4
const DIRT=5
const RUT=6
const TRACK=7
const SHORE=8
const WATER=9
const HAY=10
const PLOTS=[
	[37.,-17.,34.,29.,1,.175],
	[114.,-20.,34.,32.,2,-.082],
	[-43.,-96.,47.,24.,3,-.06],
	[61.,-96.,41.,26.,10,.19],
	[165.,47.,25.,21.,1,.08]]
var kind=2
var ground=PackedFloat32Array()
var raw=PackedFloat32Array()
var relief=FastNoiseLite.new()
var land=Image.create_empty(W*2,D*2,false,Image.FORMAT_R8)
var roads=[]
var seed_value=1926
func _init(seed_id=1926,plots=PLOTS,lanes=[]):
	seed_value=seed_id
	relief.seed=seed_id
	relief.frequency=.012
	relief.fractal_octaves=3
	for j in NZ:
		for i in NX:raw.append(form(X0+i*2.,Z0+j*2.))
	for j in D*2:
		for i in W*2:
			var x=X0+(i+.5)*.5
			var z=Z0+(j+.5)*.5
			var d=absf(z-stream(x))
			var id=MEADOW
			if d<7.3:id=WATER if d<4.98 else SHORE
			elif z<72:
				for a in plots:
					var dz=z-a[1]
					if absf(dz)>maxf(41.,a[3]+absf(a[5])*a[2]+7.):continue
					var dx=x-a[0]
					var u=absf(dx+a[5]*dz+3.53*sin(z*.164)+1.1*sin(z*.46))/a[2]
					var v=absf(dz-a[5]*dx+3.284*sin(x*.132)+2.31*cos(x*.245))/a[3]
					if u*u*u*u+v*v*v*v<1.:
						id=a[4]
						break
			if x>0 and z>0 and z<50 and absf(z-main_z(x))<2.82:id=GRAVEL
			land.set_pixel(i,j,Color(id/255.,0.,0.))
	if lanes.is_empty():farm_lanes()
	else:
		for lane in lanes:line(lane[0],lane[1])
	for j in D*2:
		for i in W*2:
			var x=X0+(i+.5)*.5
			var z=Z0+(j+.5)*.5
			if absf(z-stream(x))<4.98:land.set_pixel(i,j,Color(WATER/255.,0,0))
	configure(2)

func farm_lanes():
	# Vehicles travel from the gravel turnoff north to the barn and around the fields.
	line([[-42,-34],[-31,-34],[-31,-48],[-12,-54],[19,-58],[53,-51],[85,-55],[132,-62],[149,-72],[146,-97]],3.9)
	line([[149,-72],[157,-40],[155,-16],[149,6],[147,main_z(147)]],4.1)
	line([[69,main_z(69)],[63,3],[70,-17],[67,-31],[74,-53]],3.54)
	line([[-31,-48],[-34,-70],[-26,-94],[-19,-111]],3.44)
	line([[-34,-70],[-42,-77],[-47,-84]],3.48)
	line([[53,-51],[51,-75],[69,-98],[72,-111]],3.18)
	line([[0,24],[19,3],[35,-5],[43,-23],[62,-33],[70,-30]],1.54)
	line([[68,-17],[92,-16],[116,-16],[141,-16],[155,-16]],1.72)
	line([[114,-55],[116,-16],[118,7],[104,main_z(104)]],1.66)
	line([[55,main_z(55)],[53,40],[56,53],[56,82],[62,91],[95,98],[124,89],[150,100],[166,113]],2.37)
	line([[56,53],[41,56],[31,58],[31,65]],1.59)
	line([[147,-91],[158,-95],[169,-109],[174,-122]],1.77)

func line(stops:Array,width:float):
	for k in range(1,stops.size()):
		var a=Vector2(stops[k-1][0],stops[k-1][1])
		var b=Vector2(stops[k][0],stops[k][1])
		roads.append([a,b,width])
		for i in range(int((minf(a.x,b.x)-X0-width)*2),int((maxf(a.x,b.x)-X0+width)*2)):
			for j in range(int((minf(a.y,b.y)-Z0-width)*2),int((maxf(a.y,b.y)-Z0+width)*2)):
				if i<0 or i>=W*2 or j<0 or j>=D*2:continue
				var p=LO+Vector2(i+.5,j+.5)*.5
				var d=p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))
				if d>width*.5+.119*sin(i*.862+j):continue
				if code(p.x,p.y)==GRAVEL:continue
				var id=DIRT if width<3. else RUT if absf(d-.97)<.326 else TRACK
				land.set_pixel(i,j,Color(id/255.,0.,0.))

func code(x,z):
	return roundi(land.get_pixel(clampi(floori((x-X0)*2),0,W*2-1),clampi(floori((z-Z0)*2),0,D*2-1)).r*255.)

func main_z(x):
	return 24.+smoothstep(7.,68.,x)*(6.*sin(x*.071)+.074*x)
func stream(x):
	return 64.+smoothstep(-90.,-18.,x)*(6.9*sin(x*.053)+2.29*sin(x*.128))
func old(x,z):
	return x<0. and z> -62. and z<58.
func form(x,z):
	var fault=maxf(x,maxf(z-58.,-62.-z))
	if fault<=0.:return 0.
	var d=absf(z-stream(x))
	var noise=relief.get_noise_2d(x,z)
	var h=4.97+2.51*sin(.057*x+.009*z)+2.21*sin(.063*z+.531)+noise*3.71
	h+=smoothstep(115.,143.,absf(z))*7.+smoothstep(173.,203.,x)*10.
	var verge=absf(z-main_z(x))
	h=lerpf(h,2.64+sin(x*.054)*1.56,smoothstep(0.,1.,1.-(verge-2.)/12.))
	h-=.684*(1.-smoothstep(.07,1.96,absf(verge-4.1)))
	h=lerpf(h,6.,1.-smoothstep(11.,27.,Vector2(x,z).distance_to(MERCER)))
	h*=smoothstep(0.,32.,fault)*smoothstep(0.,18.,x-X0)
	h=lerpf(h,3.5,1.-smoothstep(5.,15.,Vector2(x+47.,z+86.).length()))
	h=minf(h,maxf(0.,d-5.)*.319)
	h*=lerpf(1.,smoothstep(13.,28.,d),1.-smoothstep(6.,22.,absf(x-56.)))
	h*=lerpf(1.,smoothstep(8.,21.,d),1.-smoothstep(4.,16.,absf(x-31.)))
	if x< -91. and z>0.:h=0.
	if Vector2(x,z).distance_to(MERCER)<13.:h=6.
	return maxf(0.,h)

func configure(variant:int):
	kind=variant
	ground.resize(raw.size())
	for i in raw.size():
		var h=raw[i]
		ground[i]=h if kind==1 else snappedf(h,.5)
	# Grade limiting runs both ways so diagonal steps stay below the actor's slope limit.
	for sign_dir in [1,-1]:
		for k in ground.size():
			var i=k if sign_dir==1 else ground.size()-1-k
			if (i%NX if sign_dir==1 else NX-1-i%NX)>0:ground[i]=minf(ground[i],ground[i-sign_dir]+1.)
			if i-sign_dir*NX>=0 and i-sign_dir*NX<ground.size():ground[i]=minf(ground[i],ground[i-sign_dir*NX]+1.)
func elevation(x,z):
	var u=clampf((x-X0)*.5,0,NX-1.001)
	var v=clampf((z-Z0)*.5,0,NZ-1.001)
	var i=int(u)+int(v)*NX
	if kind==0:return ground[i]
	u-=int(u)
	v-=int(v)
	var a=ground[i]
	var d=ground[i+NX+1]
	if u>=v:return (1.-u)*a+(u-v)*ground[i+1]+v*d
	return (1.-v)*a+(v-u)*ground[i+NX]+u*d

func ground_mesh(area:Rect2i):
	var pts=PackedVector3Array()
	var idx=PackedInt32Array()
	for j in range(area.position.y,area.end.y):
		for i in range(area.position.x,area.end.x):
			var x=X0+i*2
			var z=Z0+j*2
			if old(x+1,z+1):continue
			var k=i+j*NX
			var a=ground[k]
			var b=ground[k+1]
			var c=ground[k+NX]
			var d=ground[k+1+NX]
			var n=pts.size()
			pts.append(Vector3(x,a,z))
			pts.append(Vector3(x+2,a if not kind else b,z))
			pts.append(Vector3(x+2,a if not kind else d,z+2))
			pts.append(Vector3(x,a if not kind else c,z+2))
			idx.append_array([n,n+1,n+2,n,n+2,n+3])
			if not kind:
				if b!=a:
					var m=pts.size()
					pts.append(Vector3(x+2,b,z))
					pts.append(Vector3(x+2,b,z+2))
					idx.append_array([n+1,m,m+1,n+1,m+1,n+2])
				if c!=a:
					var m=pts.size()
					pts.append(Vector3(x,c,z+2))
					pts.append(Vector3(x+2,c,z+2))
					idx.append_array([n+3,n+2,m+1,n+3,m+1,m])
	if pts.is_empty():return
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pts
	arrays[Mesh.ARRAY_INDEX]=idx
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
