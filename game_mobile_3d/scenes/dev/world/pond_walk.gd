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
	# Long single quads bow past the actual deck in dual-paraboloid
	# shadows. Keep each board in the same batch with shorter faces.
	for i in 35:
		var z=-9.9-.216*i
		var span=5.58 if i>=22 else 2.16
		var pieces:=5 if i>=22 else 2
		var pitch:float=span/pieces
		for part in pieces:
			p.box((part+.5)*pitch-span*.5,-2.899,z,pitch,.098,.208,wood[(i*5+i/3)%4])
		for s in [-1,1]:
			p.box((span*.5-.185)*s,-2.846,z,.037,.009,.037,"524939")
	p.wall(0,-2.994,-12.168,2.16,.288,4.752)
	p.wall(0,-2.994,-15.948,5.58,.288,2.808)
	for s in [-1,1]:
		for part in range(-2,3):
			p.box(.89*s,-3.041,-12.136+part*(4.823/5.),.158,.191,4.823/5.,joist)
			p.box(part*(5.51/5.),-3.041,-15.948+1.13*s,5.51/5.,.191,.166,joist)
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
	if "bare_tackle" not in OS.get_cmdline_user_args():
		tackle(p,origin)

# A cork-handled spinning rod on the outer post. All fittings share
# the pier batch and remain outside the existing walking lanes.
static func tackle(p,origin):
	var steel="475956"
	var enamel="a53625"
	var ivory="ebd9ae"
	p.frame=origin.translated_local(Vector3(2.493,-2.3535,-15.62))
	p.box(0,.016,0,.303,.032,.546,"55352a")
	p.box(0,.103,0,.342,.151,.578,enamel)
	p.box(-.173,.099,0,.009,.057,.176,"91351d")
	p.box(-.18,.103,0,.008,.036,.151,"dec18a")
	p.box(0,.182,0,.35,.026,.588,"462f29")
	p.box(0,.224,0,.36,.063,.601,ivory)
	p.box(0,.264,0,.308,.024,.551,"d7bd8d")
	for side in [-1,1]:
		p.box(-.185,.178,.178*side,.026,.077,.064,steel)
		p.box(-.2,.195,.178*side,.016,.022,.045,"d8ae63")
		p.box(0,.306,.119*side,.047,.076,.035,steel)
	p.box(0,.347,0,.053,.041,.275,"243739")
	p.frame=origin.translated_local(Vector3(2.478,-2.3535,-16.192))
	p.box(0,.047,0,.169,.094,.185,"547266")
	p.box(0,.094,0,.181,.018,.197,"b0b498")
	p.box(0,.105,0,.148,.007,.164,"352927")
	p.box(.013,.126,.026,.082,.048,.082,ivory)
	p.box(.013,.164,.026,.08,.036,.08,enamel)
	p.box(.013,.192,.026,.022,.024,.022,ivory)
	p.frame=origin.translated_local(Vector3(2.57,-2.4735,-17.083))
	# Mount the clamp above the seat so even the butt clears it.
	p.box(0,.032,0,.16,.064,.172,steel)
	p.box(0,.189,0,.079,.271,.086,steel)
	p.box(0,.26,0,.089,.046,.096,"cca458")
	p.box(0,.353,0,.117,.091,.277,"293735")
	p.frame=p.frame*Transform3D(Basis(Vector3.RIGHT,.33),Vector3(0,.387,0))
	p.box(0,0,.187,.073,.073,.581,"bd8445")
	p.box(0,0,.472,.081,.081,.051,steel)
	p.box(0,0,-.571,.041,.041,.992,"214741")
	p.box(0,0,-1.485,.026,.026,.86,"45575a")
	for offset in [.057,-.116,-.978,-1.884]:
		p.box(0,0,offset,.05,.05,.045,"daba69")
	p.box(0,-.057,-.215,.041,.106,.058,steel)
	p.box(0,-.121,-.211,.132,.117,.11,"a49779")
	p.box(0,-.121,-.289,.105,.104,.054,"213839")
	p.box(-.092,-.121,-.206,.064,.037,.037,"cf9b57")
	var tip=p.frame*Vector3(0,0,-1.91)
	p.frame=Transform3D(Basis.IDENTITY,Vector3(tip.x,-2.,tip.z))
	p.box(0,.004,0,.094,.094,.094,ivory)
	p.box(0,.076,0,.091,.054,.091,"d44320")
	p.box(0,.126,0,.025,.054,.025,ivory)
	var line=tip.y+2.-.15
	p.box(0,.15+line*.5,0,.009,line,.009,"8d967f")
	p.frame=origin
