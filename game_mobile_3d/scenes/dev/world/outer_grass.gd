extends Node3D
## Near cover follows the two innermost strips of the perspective mesh.
## Only the small planting triangles persist. Patches share the local
## grass viewer and the adjacent 50 m page's lifetime, never its collision.
var faces={}
var buffer={}
var active={}
var density=1.
var bounds:=Vector4(-900.,-750.,1100.,750.)
var cohorts="full_fringe" not in OS.get_cmdline_user_args()
var separate=cohorts and "grove_hybrid" not in OS.get_cmdline_user_args()
var limited="grove_pairs" in OS.get_cmdline_user_args() or "grove_hybrid" in OS.get_cmdline_user_args()

func record(key:Vector2i,side:int,vertices:PackedVector3Array,secondary:PackedVector2Array,
		indices:PackedInt32Array,first:int,profile:=Vector4.ZERO):
	var strip:PackedVector4Array=faces.get(key,PackedVector4Array())
	var shoulder:=6.58 if side<2 else 5.58
	var stream:=6.5 if side==0 else 6.
	var center:=24. if side<2 else -46. if side==2 else 37.
	if profile.y>0.:
		center=profile.x
		shoulder=profile.y+1.58
		stream=profile.w
	for j in range(first,indices.size(),3):
		var i:=indices[j]
		var a:=vertices[i]
		var b:=vertices[indices[j+1]]
		var c:=vertices[indices[j+2]]
		var normal:=(b-a).cross(c-a)
		if normal.y*normal.y<.56*normal.length_squared():continue
		for k in 3:
			var id:=indices[j+k]
			var p:=vertices[id]
			var u:=(p.z if side<2 else p.x)-center
			var margin:=minf(absf(u)-shoulder,absf(secondary[id].x)-stream-.71)
			strip.append(Vector4(p.x,p.y,p.z,margin))
	faces[key]=strip

func seed(key:Vector2i,viewer,start:int,end:int):
	var strip:PackedVector4Array=faces[key]
	var buf:Dictionary=buffer.get(key,{})
	var cohort:=(1+(hash(key)&15))*(1 if limited else -1) if cohorts else 0
	var count:=strip.size()/3
	for index in range(count*start/50,count*end/50):
		var a:=strip[3*index]
		var b:=strip[3*index+1]-a
		var c:=strip[3*index+2]-a
		var area:=absf(b.x*c.z-b.z*c.x)*.5
		var code:=hash(Vector3i(key.x,index,key.y))
		# Fractional coverage on narrow stair treads. Rounding up
		# each triangle would double-plant the smallest steps.
		var target:float=area*1.14*density
		var amount:=ceili(target)
		if area<6. and float((code>>12)&4095)/4096.>=target-floorf(target):amount=floori(target)
		for i in amount:
			var bits:=hash(Vector2i(code,i))
			var u:=(.5+float(bits&1023))*.0009765625
			var v:=(.5+float((bits>>10)&1023))*.0009765625
			if u+v>1.:
				u=1.-u
				v=1.-v
			var p:=a+b*u+c*v
			if p.w<0.:continue
			var depth:=maxf(maxf(bounds.x-p.x,p.x-bounds.z),maxf(bounds.y-p.z,p.z-bounds.w))
			var roll:=float((bits>>20)&255)/255.
			var cluster:float=viewer.belt.get_noise_2d(p.x,p.z)
			var fade:=smoothstep(2.,17.,depth-cluster*8.)
			if roll<.84*fade:continue
			var size:=.88+.18*cluster+.07*roll
			var root:=Vector3(p.x,p.y-.025,p.z)
			var kind:=0 if cluster>.01 else 1
			viewer.tuft(buf,kind,root,size,.01227*float(bits&255),false,0,1.-.57*fade,0,cohort)
	buffer[key]=buf

# Append fringe instances after the normal grass instances. Orthographic
# cameras clip the tail, keeping all of the original cards and their IDs.
func attach(key,viewer,cell,base):
	var extra=buffer[key]
	buffer.erase(key)
	if extra.is_empty():
		viewer.attach_cover(cell,base)
		return
	var cuts=[]
	if separate:
		viewer.attach_cover(cell,base)
		viewer.attach_cover(cell,{},extra,cuts)
	else:viewer.attach_cover(cell,base,extra,cuts)
	active[key]=cuts
	apply_range(cuts)

func apply_range(cuts):
	var on=is_visible_in_tree()
	for pair in cuts:
		pair[0].visible_instance_count=-1 if on else pair[1]

func _notification(what):
	if what==NOTIFICATION_VISIBILITY_CHANGED:
		for cuts in active.values():apply_range(cuts)

func unload(key):
	buffer.erase(key)
	active.erase(key)
