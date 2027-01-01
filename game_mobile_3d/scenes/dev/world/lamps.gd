extends MultiMeshInstance3D
## Preserve lit asphalt beyond the dynamic light budget and add a local mist core.
var receivers=[]
var halo=ShaderMaterial.new()

# One R8 sheet for shops and residential paving, 2 texels per metre.
# Shop coordinates retain the half-metre grid of the original sheet.
const OFFSET=Vector2(104.,112.)
const DIM=Vector2i(416,448)
static func stores(plan):
	var street=plan.clay
	var mat=Shader.new()
	var marker="ROUGHNESS=1.;"
	assert(street.shader.code.contains(marker))
	mat.code=street.shader.code.replace("uniform float lamp_power","uniform float counter_watts=0.;\nuniform sampler2D storefront : filter_linear, repeat_disable;\nuniform float lamp_power").replace(marker,"""
	if(world.y<.12 && n.y>.5){
		if(counter_watts>0.){
			float watts=texture(storefront,(world.xz+vec2(104.,112.))/vec2(208.,224.)).r;
			EMISSION+=counter_watts*watts*vec3(1.,.515,.19)*(.07+.64*ALBEDO);
		}
	}
	ROUGHNESS=1.;""")
	street.shader=mat
	var light=plan.porch_strip if plan.porch_strip else Image.create_empty(DIM.x,DIM.y,false,Image.FORMAT_R8)
	plan.porch_strip=null
	for b in plan.pool:
		if not b.counter_front:continue
		var field:Image=b.field
		for j in field.get_height():
			for i in field.get_width():
				var watts=field.get_pixel(i,j).b
				if watts<.004:continue
				var p=Vector3((i+.5)*.5-24.,0.,(j+.5)*.5-20.)
				if absf(p.x)<b.width and absf(p.z)<b.depth:continue
				var pos=b.transform*p
				var x=floori((pos.x+OFFSET.x)*2.)
				var y=floori((pos.z+OFFSET.y)*2.)
				if x<1 or y<1 or x>=DIM.x-1 or y>=DIM.y-1:continue
				light.set_pixel(x,y,Color(watts,0.,0.))
	street.set_shader_parameter("storefront",ImageTexture.create_from_image(light))


# The cast-iron lamps are local to the three lawns. Their smaller pools
# share the road atlas and power circuit, leaving the main fog light alone.
const POSTS=[[-85.75,63.76],[-59.22,60.26],[-33.09,63.83],[5.77,60.21],[52.85,63.83],[85.81,60.26]]
static func promenade(plan):
	var points=POSTS.duplicate()
	if plan.oak_walk:
		points.append([54.79,-25.68])
	for point in points:
		var x=point[0]
		var z=point[1]
		plan.place(x,z,0)
		plan.shade(0.,0.,.49,.49,.48,.91)
		plan.wall(0,1.5,0,.31,3.,.31)
		# Plinth, stepped collars and a square ventilated cap.
		for step in [[.018,.264,.491,"918371"],[.194,.094,.378,"27443d"],
				[.412,.355,.239,"30544a"],[.621,.072,.278,"32584f"],
				[1.51,1.72,.141,"2b4946"],[2.31,.082,.19,"957044"],
				[2.424,.15,.237,"355751"],[2.518,.054,.383,"2f4641"],
				[2.763,.438,.334,Color(1.,.89,.626,.79)],
				[3.005,.059,.524,"25453c"],[3.067,.07,.411,"345b51"],
				[3.132,.063,.283,"3a6153"],[3.212,.113,.119,"937047"]]:
			plan.box(0,step[0],0,step[2],step[1],step[2],step[3])
		for i in [-1,1]:
			for j in [-1,1]:
				plan.box(i*.166,2.761,j*.166,.047,.442,.047,"294b43")
		var l=SpotLight3D.new()
		plan.add_child(l)
		l.position=Vector3(x,2.553,z)
		l.rotation.x=-PI/2.
		l.spot_range=7.6
		l.spot_angle=71.
		l.spot_attenuation=.69
		l.spot_angle_attenuation=.37
		l.light_color=Color("ffc581")
		l.distance_fade_enabled=true
		l.distance_fade_begin=34.
		l.distance_fade_length=14.
		plan.path_lamps.append(l)
	plan.frame=Transform3D.IDENTITY

var pike_light:SpotLight3D
var reed_light:SpotLight3D
var dispatch_light:SpotLight3D
var waiting_light:SpotLight3D
var scale_light:SpotLight3D
var gate_light:SpotLight3D
var walkway=[]
var camp_lamps=[]
var court
func build(plan):
	if "dark_counter" not in OS.get_cmdline_user_args():stores(plan)
	pike_light=plan.get_node_or_null("Pike gauge hood")
	reed_light=plan.get_node_or_null("Reed lettering")
	gate_light=plan.get_node_or_null("Valley gate mast")
	scale_light=plan.get_node_or_null("Valley ticket hood")
	waiting_light=plan.get_node_or_null("Park route 06")
	dispatch_light=plan.get_node_or_null("Briar dispatch sign")
	camp_lamps=plan.camp_lamps
	walkway=plan.path_lamps
	var grid=Image.create(128,64,false,Image.FORMAT_RGBA8 if walkway else Image.FORMAT_RG8)
	grid.fill(Color.BLACK)
	var points=[]
	for lamp in plan.streetlamps:
		var at=lamp.position
		points.append(at+Vector3.UP*.19)
		var center=Vector2(at.x+352.,at.z+64.)*.25
		var base=Vector2i(center)
		for z in range(base.y-3,base.y+4):
			for x in range(base.x-3,base.x+4):
				var offset=(Vector2(x+.5,z+.5)-center)*32.
				grid.set_pixel(x,z,Color((128.+roundf(offset.x))/255.,(128.+roundf(offset.y))/255.,0.))
	for lamp in walkway:
		var at=lamp.position
		points.append(at+Vector3.UP*.21)
		var center=Vector2(at.x+352.,at.z+64.)*.25
		var base=Vector2i(center)
		for z in range(base.y-2,base.y+3):
			for x in range(base.x-2,base.x+3):
				var offset=(Vector2(x+.5,z+.5)-center)*32.
				if offset.length()>73. or grid.get_pixel(x,z).r>0.:continue
				grid.set_pixel(x,z,Color((128.+roundf(offset.x))/255.,(128.+roundf(offset.y))/255.,1.))
	var texture=ImageTexture.create_from_image(grid)
	receivers=[plan.clay,plan.terrain.mat,plan.terrain.park]
	for material in receivers:material.set_shader_parameter("fixture_grid",texture)
	# Downtown arms already bake their pools in street_kit. Add only a mist core.
	for pole:Vector2 in plan.pole_positions:
		if plan.terrain.compact_world:break
		if pole.x< -40. or pole.x>63. or pole.y< -22.:continue
		var along:=Vector2(0,-1) if pole.y>25. else Vector2(.52,.854)
		var point=pole+along*2.51
		points.append(Vector3(point.x,5.875,point.y))
	if not plan.terrain.compact_world and plan.community and preload("clinic_pools.gd").enabled():
		court=preload("clinic_pools.gd").new()
		court.street(plan.clay)
		court.canopy(self)
		for head in court.COMMUNITY:points.append(Vector3(head[0],4.31,head[1]))
	elif plan.clinic_range and plan.clinic_range.court:
		court=plan.clinic_range.court
		court.canopy(self)
		for head in court.HEADS:points.append(Vector3(head[0],4.31,head[1]))
	halo.shader=preload("halo.gdshader")
	var mesh=QuadMesh.new()
	mesh.size=Vector2(5.1,4.72)
	mesh.material=halo
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=points.size()
	for i in points.size():
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,points[i]))
	multimesh=mm
	extra_cull_margin=3.
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Match the two radiance sources in linear space. Do not recolour
# the park lanterns or the lights carried by the player.
const STOCK=Color("ffb862")
const AMBER=Color("ffab60")
const PALE=Color("ffae83")
const RUST=Color("ffa061")
var installed=Color.TRANSPARENT
func spectrum(fixtures,wet:bool,args)->float:
	var grade=wet and "old_sodium" not in args
	var pale="pale_sodium" in args
	var rust="rust_sodium" in args
	var color=(PALE if pale else RUST if rust else AMBER) if grade else STOCK
	var lumens=(.89 if pale else .958 if rust else .91) if grade else 1.
	if installed!=color:
		installed=color
		var linear=color.srgb_to_linear()/STOCK.srgb_to_linear()
		var radiance=Vector3(.485,.246,.058)*Vector3(linear.r,linear.g,linear.b)*lumens
		for lamp in fixtures:lamp.light_color=color
		for material in receivers:material.set_shader_parameter("street_spectrum",radiance)
	return lumens

func dim(power:float,evening:=0.):
	if court:court.dim(power,evening)
	if pike_light:
		pike_light.visible=power>.001
		pike_light.light_energy=power*.72
	if reed_light:
		reed_light.visible=power>.001
		reed_light.light_energy=power*.82
	for lamp in camp_lamps:
		lamp.visible=power>.001 and not lamp.get_parent().outbreak.visible
		lamp.light_energy=power*1.19
	if gate_light:
		gate_light.visible=power>.001 and not gate_light.get_parent().outbreak.visible
		gate_light.light_energy=power*2.05
	if scale_light:
		scale_light.visible=power>.001 and not scale_light.get_parent().outbreak.visible
		scale_light.light_energy=power*1.3
	if waiting_light:
		waiting_light.visible=power>.001
		waiting_light.light_energy=power*1.18
	if dispatch_light:
		dispatch_light.visible=power>.001
		dispatch_light.light_energy=power*.57
	visible=power>.001
	for lamp in walkway:
		lamp.visible=visible
		lamp.light_energy=power*1.19*(1.+evening*1.55)
	halo.set_shader_parameter("energy",power)
	halo.set_shader_parameter("evening",evening)
	for material in receivers:
		material.set_shader_parameter("grid_energy",power*(1.+evening*(1.79 if installed==AMBER else 2.1)))
		material.set_shader_parameter("path_energy",power*(1.+evening*1.55))
