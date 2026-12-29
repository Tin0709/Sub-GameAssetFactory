extends RefCounted
## World-only piling lengths follow the West Pond bed. All heights relative
## to the cabin sill at 1.5; water at -3.5. Keep the two tackle lanes open.
const CENTER=Vector2(-474.,306.)
const PILES=[[.89,10.02],[.89,12.71],[2.57,14.797],[2.57,17.083]]
const PILE_WIDTH=.191
const SILL=1.5
const STEP=.19
const RUN=.392
const LENGTH=15
const HEAD=3.904+LENGTH*RUN
const LEVEL=-LENGTH*STEP

static func deck_height(x,z,ground):
	var offset=Vector2(x,z)-CENTER
	if offset.y<3.33 or offset.y>17.14:return ground
	if absf(offset.x)>(2.24 if offset.y>14.8 else .91):return ground
	if offset.y>=HEAD:return SILL+LEVEL
	return SILL-STEP*clampi(1+floori((offset.y-3.904)/RUN),0,LENGTH)

static func build(p):
	var wood=["977456","8a6448","a68260","906d53"]
	var joist="604935"
	# Smooth slope under the stair nosings, like the Hawkins stair.
	var origin=p.frame
	# Mirror the two rows across the centre line. The physics spans and
	# the water response share the same dimensions and local pier axes.
	if "dry_dock" not in OS.get_cmdline_user_args():
		for ground in [p.terrain.mat,p.terrain.park]:
			if ground.shader.code.contains("#define HOMESTEAD"):
				ground.set_shader_parameter("mirror_dock","flat_dock" not in OS.get_cmdline_user_args())
			ground.set_shader_parameter("jetty_axis",Vector4(origin.origin.x,origin.origin.z,-origin.basis.z.x,-origin.basis.z.z))
			ground.set_shader_parameter("jetty_rows",Vector4(PILES[0][1],PILES[1][1],PILES[2][1],PILES[3][1]))
			ground.set_shader_parameter("jetty_width",Vector2(PILES[0][0],PILES[2][0]))
	p.terrain.spans.append(origin*AABB(Vector3(-.9,LEVEL-.25,-14.8),Vector3(1.8,.25,14.8-HEAD)))
	p.terrain.spans.append(origin*AABB(Vector3(-2.24,LEVEL-.25,-17.14),Vector3(4.48,.25,2.34)))
	var length=RUN*LENGTH
	var slope=Basis(Vector3.RIGHT,atan2(LEVEL,length))
	p.frame=origin*Transform3D(slope,Vector3(0,LEVEL*.5,-HEAD+length*.5))
	var incline=Vector2(LEVEL,length).length()
	p.wall(0,-.14,0,2.08,.28,incline)
	for s in [-1,1]:
		p.box(s*.89,-.251,.12,.153,.298,incline+.08,joist)
		p.box(s*1.007,.733,-.36,.14,.119,incline+.18,"ad8561")
		p.box(s*1.007,.358,-.18,.087,.086,incline+.11,joist)
		p.wall(s*1.007,.342,-.176,.14,.908,incline+.11)
	p.frame=origin
	p.wall(0,-.156,-3.461,2.08,.312,.938)
	for i in LENGTH:
		var y=-(i+1)*STEP
		var z=-4.1-i*RUN
		for j in [-1,1]:
			p.box(0,y-.043,z+.098*j,2.16,.086,.188,wood[(i+(1+j)/2)%4])

	for s in [-1,1]:
		p.wall(s*1.007,.414,-3.51,.138,.828,1.)
		for i in range(0,16,3):
			var z=-4.1-i*.392
			var y=-.19*(i+1)
			p.box(s*1.007,y+.296,z,.139,1.23,.154,joist)
		for j in range(3,15,3):
			var z=-4.1-j*.392
			var y=-.19*(j+1)
			p.box(s*.89,y-.95,z,.185,1.758,.179,joist)
	# T-head with a clear standing area and a pair of side seats.
	for i in 35:
		var z=-9.9-.216*i
		var span=5.58 if i>=22 else 2.16
		p.box(0,-2.899,z,span,.098,.208,wood[(i*5+i/3)%4])
		for s in [-1,1]:
			p.box((span*.5-.185)*s,-2.846,z,.037,.009,.037,"524939")
	p.wall(0,-2.994,-12.168,2.16,.288,4.752)
	p.wall(0,-2.994,-15.948,5.58,.288,2.808)
	for s in [-1,1]:
		p.box(.89*s,-3.041,-12.136,.158,.191,4.823,joist)
		p.box(0,-3.041,-15.948+1.13*s,5.51,.191,.166,joist)
		for v in PILES:
			var at=origin*Vector3(v[0]*s,0.,-v[1])
			var valley=p.terrain
			var bed=valley.ground(at.x,at.z)-origin.origin.y
			var bottom=minf(-5.459,bed-.16)
			p.box(v[0]*s,(bottom-2.503)*.5,-v[1],PILE_WIDTH,-2.503-bottom,PILE_WIDTH,joist)
			if valley.kind(at.x,at.z)==4 and "dry_dock" not in OS.get_cmdline_user_args():
				var index=valley.index(at.x,at.z)
				var line=bed+.5*roundf((valley.land[3*index+2]-128.)/34.)
				if "dock_survey" in OS.get_cmdline_user_args():print("PILE ",at," bed ",bed," surface ",line)
				p.box(v[0]*s,line+.026,-v[1],.198,.148,.198,"392f27")
			p.box(v[0]*s,-2.525,-v[1],.202,.059,.202,"b3926e")
			p.wall(v[0]*s,-2.699,-v[1],.188,.389,.188)
		for j in [-1,1]:
			p.box(2.493*s,-2.643,-15.92+j*.55,.322,.41,.113,joist)
			p.box(2.493*s+j*.116,-2.397,-15.92,.222,.087,1.69,"ab7a54")
		p.wall(2.493*s,-2.623,-15.92,.464,.454,1.69)
