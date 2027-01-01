extends RefCounted
## The survey owns all roots, row axes and tractor access. Work on a fresh
## array so callers can replay either date from the same streamed tile.
## No random draws from the grove or dependence on tile load order.

static func _seed(p:Vector3)->int:
	return hash(Vector2i(floori(p.x),floori(p.z))) & 0xffffffff

# Irregular swaths of drier soil, continuous over the 50 m streaming seams.
static func _stress(p:Vector3)->float:
	return smoothstep(-.71,1.58,sin(.207*p.x+.089*p.z)+cos(.329*p.z-.121*p.x))

# Stubby late starts among a largely mature stand. The same individuals
# stay shorter in both dates, including in the simplified distant mesh.
static func _stage(bits:int)->float:
	var pick:=float((bits>>8)&255)/255.
	return minf(1.,.30+pick*4.1) if pick<.12 else .76+.24*pick

static func pigment(p:Vector3,abandoned:bool,distant:=false)->Color:
	var bits:=_seed(p)
	var local:=float((bits>>16)&255)/255.
	var patch:=_stress(p)
	var dry:=.035+.075*local+.11*patch
	if abandoned:dry=clampf(dry*3.7+.26*local,.0,1.)
	return Color(float(bits&255)/255.,dry,patch if distant else _stage(bits),1. if distant else 0.)

static func arrange(rows:Array,abandoned:bool)->Array:
	var result:Array=[]
	for tr:Transform3D in rows:
		var p:=tr.origin
		var bits:=_seed(p)
		var loss:=(bits>>24)&255
		if loss<4:continue
		var stress:=_stress(p) if abandoned else 0.
		if abandoned and loss<19.+74.*stress*stress:continue
		var stage:=_stage(bits)
		var girth:=.80+.21*stage
		var size:=Vector3(girth,.61+.43*stage,girth)
		# Keep the base at the survey height. Vary the compass direction
		# of the ears without turning the planted rows into a random scatter.
		var yaw:=PI*.25*(bits&7)+.017*float(((bits>>20)&15)-8)
		var basis:=tr.basis.scaled_local(size).rotated(Vector3.UP,yaw)
		if abandoned:
			# Lodged plants bend with their neighbours in a failing patch.
			var gust:=float((bits>>16)&255)/255.
			var lean:=stress*(.045+.335*gust*gust)
			basis=basis.rotated(Vector3.FORWARD,lean)
		result.append(Transform3D(basis,p))
	return result
