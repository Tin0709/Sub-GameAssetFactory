extends RefCounted
## Unrepaired seams catch soil along the weighbridge, bucket and conveyor.
## No scattering across the swept lanes and no changes to the forest RNG.
const WEST=[
	[677,-190,4],[678,-188,1],[678,-187,1],
	[684,-190,3],[684,-188,2],[684,-187,2],[688,-184,2],
	[677,-172,3],[686,-172,3],[689,-196,2]]
const EAST=[
	[703,-181,1],[702,-180,2],[704,-182,1],[704,-178,2],
	[709,-183,3],[713,-182,2],[714,-182,3],[715,-181,2],
	[715,-179,1],[716,-178,4],[713,-177,1],
	[706,-196,4],[704,-195,2],[704,-193,1],[706,-191,1],
	[712,-192,2],[713,-191,1],[714,-195,2],[718,-190,2],
	[721,-196,2],[721,-195,1],[721,-192,1],[720,-191,2]]
# Patches of trapped grit at broken edges, sitting on the surveyed
# 2 m pad. Stay outside the weigh deck and do not change traffic masks.
static func build(p):
	var old=p.frame
	p.frame=Transform3D(Basis.IDENTITY,Vector3(0,2.,0))
	for run in WEST+EAST:
		var width=1.63 if run[2]>1 else .84
		var x=run[0]+(.5 if run[2]==1 else 0. if run[0]>=720 else 1.)
		var z=run[1]+(.89 if run[2]>=3 else .5)
		var tilt=sin(x*.7+z)*.24
		p.box(x,-.022,z,width,.064,1.07 if run[2]>=3 else .64,"7b704f",tilt)
		p.box(x-.13,-.019,z+.29,width*.61,.078,.53,"7c7549",tilt)
	# Paired scuffs where the service van turned off the west lane.
	for side in [-1,1]:
		var r=5.+side*.82
		for j in 9:
			var t=(j+.5)*PI/18.
			p.box(706.5+r*sin(t),-.022,-169.-r*cos(t),r*.169,.066,.231,"897963", -t)
		for j in 4:p.box(705.67-j*1.62,-.023,-169.-r,1.56,.066,.234,"8e816f",0.)
	p.frame=old

static func seed_yard(key,state,viewer,map):
	var groups=state[0]
	if viewer and state.size()==3:state.append({})
	for clump in (WEST if key.x==650 else EAST):
		for i in clump[2]:
			var x=clump[0]+(i&1)*(-1 if clump[0]>=720 else 1)
			var z=clump[1]+(i>>1)
			var foot=Vector3(x+.5,2.,z+.5)
			if map.kind(foot.x,foot.z)!=11 or map.ground(foot.x,foot.z)!=2.:continue
			var bits=hash(Vector2i(x,z))
			var yaw=(bits&3)*PI*.5
			if viewer:
				viewer.tuft(state[3],4,foot,.91,yaw,false,0,.77,0,0,11)
			else:
				if not groups.has(4):groups[4]=[]
				groups[4].append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3(.8,.7,.8)),foot))
