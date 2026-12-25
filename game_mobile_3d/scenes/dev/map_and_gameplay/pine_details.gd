extends Node3D
## Field positions are in metres, independent of the block atlas and of WorldMap's baked layout.
const ORIGIN:=Vector2i(-130,-130)
const SIZE:=Vector2i(432,260)
var _volume:=ImageTexture3D.new()
var _roots:Texture2D
var _lamp:=OmniLight3D.new()
var _fixture:=Node3D.new()
var _shrub:=Node3D.new()
var _old:Dictionary={}
var _materials:Dictionary={}

func setup(lab:Node)->void:
	name="PineDetails"
	var basin=lab.land
	var shade:PackedByteArray=lab.forest.shade_map
	var occlusion:=Image.create_empty(SIZE.x,SIZE.y,false,Image.FORMAT_R8)
	var roots:=Image.create_empty(SIZE.x,SIZE.y,false,Image.FORMAT_RGBAH)
	# Measured open-ground sky RGB at WorldMap's ambient reference energy, 0.36.
	var open:=Color(.1026,.1913,.3022)
	for z in SIZE.y:
		var bz:=floori((z+ORIGIN.y+.5)/basin.B)
		for x in SIZE.x:
			var bx:=floori((x+ORIGIN.x+.5)/basin.B)
			var k:int=basin.offset(bx,bz)
			var occ:=float(shade[k>>2])/255.
			occlusion.set_pixel(x,z,Color(.72*occ,0,0))
			var gain:=clampf(.91+.16*basin.field[k+3]/255.,.84,1.07)
			roots.set_pixel(x,z,Color(open.r*gain,open.g*gain,open.b*gain))
	_roots=ImageTexture.create_from_image(roots)
	lab.forest.shade_map.clear()
	var strips:Array[Image]=[]
	for z in SIZE.y:
		var strip:=Image.create_empty(SIZE.x,12,false,Image.FORMAT_R8)
		for h in 12:
			for x in SIZE.x:
				strip.set_pixel(x,h,Color(occlusion.get_pixel(x,z).r*(1.-smoothstep(2.,11.,h)),0,0))
		strips.append(strip)
	_volume.create(Image.FORMAT_R8,SIZE.x,12,SIZE.y,false,strips)
	RenderingServer.global_shader_parameter_set("gaf_spruce_sky_volume",_volume)
	RenderingServer.global_shader_parameter_set("gaf_spruce_sky_extent",Vector3(SIZE.x,12,SIZE.y))
	add_child(_fixture)
	add_child(_lamp)
	_lamp.omni_range=5.8
	_lamp.light_color=Color("ffbe74")
	_lamp.light_energy=0.
	_lamp.position=Vector3(111,1.43,-5.7)
	_fixture.position=Vector3(111,0,-5.7)
	_box(_fixture,Vector3(0,.19,0),Vector3(.62,.38,.62),"615447")
	_box(_fixture,Vector3(0,.8,0),Vector3(.24,.9,.24),"584132")
	_box(_fixture,Vector3(0,1.38,0),Vector3(.32,.34,.32),"ffcb70")
	_box(_fixture,Vector3(0,1.59,0),Vector3(.46,.08,.46),"473931")
	_shrub.name="ForestUnderstoryToggle"
	add_child(_shrub)
	# Low, nonblocking forest floor detail beside real trunks.
	for i in range(0,lab.forest.planted.size(),4):
		var p:Vector2=lab.forest.planted[i]+Vector2(.87,.5)
		var h:float=lab.surface_height(p.x,p.y)
		if h!=0. or p.x>75.:continue
		var base:=Vector3(p.x,h,p.y)
		_box(_shrub,base+Vector3.UP*.12,Vector3(.109,.25,.109),"dbc69e")
		_box(_shrub,base+Vector3.UP*.29,Vector3(.33,.12,.32),"b46337")
		_box(_shrub,base+Vector3.UP*.38,Vector3(.2,.06,.2),"d07b4e")
	# Decorative stone outcrops stay beyond the walkable rim.
	for key in ["Terrace","RoadStone","BasinStone"]:
		var group:=Node3D.new()
		group.name=key
		add_child(group)
		for x in ([8.,10.,12.] if key=="Terrace" else ([39.] if key=="RoadStone" else [-13.,-20.])):
			var z:float=0.
			while z>-110. and lab.surface_height(x,z)<4.:z-=.5
			var h:float=lab.surface_height(x,z)
			if h<4.:continue
			var center:=Vector3(x,h,z)
			_box(group,center,Vector3(2.,1.,1.9),"666962")
			_box(group,center+Vector3(0,.67,0),Vector3(1.8,.38,1.65),"828880")
			if key!="Terrace":_box(group,center+Vector3(.4,1.,0),Vector3(.95,.83,.92),"797f77")

func _box(parent:Node,p:Vector3,extent:Vector3,tint:String)->void:
	var part:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=extent
	if not _materials.has(tint):
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color(tint)
		mat.roughness=1.
		_materials[tint]=mat
	mesh.material=_materials[tint]
	part.mesh=mesh
	part.position=p
	parent.add_child(part)

func _global(key:StringName,value:Variant)->void:
	if _old.get(key)==value:return
	RenderingServer.global_shader_parameter_set(key,value)
	_old[key]=value

func sync(sc:Node)->void:
	var lab=sc.level
	var active:bool=lab.look.stage==2
	var gain:float=sc._lighting_scale(&"spruce_sky") if lab.forest.visible and active else 0.
	_global(&"gaf_spruce_sky_camera",lab.camera.global_position)
	_global(&"gaf_spruce_sky_region",Vector4(ORIGIN.x,0.,ORIGIN.y,gain))
	for k in [&"canopy_edge_fill",&"canopy_sky_color",&"canopy_edge_return"]:
		_global("gaf_"+k,sc._lighting_scale(k) if active else 0.)
	_shrub.visible=lab.cover.visible and sc._switches["ForestUnderstoryToggle"].button_pressed
	var night:float=sc.moonlight_weight(sc.hour) if active else 0.
	_lamp.light_energy=night*sc._lighting_scale(&"forest_accents")*3.2
	_fixture.visible=night>.01 or sc._lighting_scale(&"fixed_fixture_body")>.5
	var ground:ShaderMaterial=lab.land.surface
	var tree:ShaderMaterial=lab.forest.canopy
	var direct:bool=lab.look.direct_clouds_active()
	ground.set_shader_parameter("clouds_enabled",direct)
	tree.set_shader_parameter("clouds_enabled",direct)
	ground.set_shader_parameter("atlas_enabled",active and sc.source_terrain_active and lab.look.terrain_review in ["combined","materials"])
	ground.set_shader_parameter("corner_response",active and lab.look.terrain_visibility_response)
	ground.set_shader_parameter("surface_response",active and lab.look.terrain_dielectric_response)
	ground.set_shader_parameter("legacy_sky",float(lab.terrain_sky.enabled))
	ground.set_shader_parameter("direct_gain",sc._lighting_scale(&"surface_sun"))
	tree.set_shader_parameter("wind_gain",sc._lighting_scale(&"tree_wind"))
	tree.set_shader_parameter("bark_gain",.72+.28*sc._lighting_scale(&"bark_irradiance"))
	tree.set_shader_parameter("leaf_gain",.84+.16*sc._lighting_scale(&"tree_shade"))
	var mix:float=sc.grass_sky_fill_mix_scale()
	var light=lab.cover.grass_light
	if not light.active or mix<=0.:return
	var env:Environment=lab.env
	var c:=env.ambient_light_color.srgb_to_linear()
	var ref:=Color(.55,.71,.83).srgb_to_linear()
	var scale_rgb:Vector3=Vector3(c.r/ref.r,c.g/ref.g,c.b/ref.b)*env.ambient_light_energy/.36*sc.surface_sky_scale()
	for entry in light._records:
		var mat:ShaderMaterial=entry.material
		mat.set_shader_parameter("study_ground_sky",_roots)
		mat.set_shader_parameter("study_ground_sky_origin",Vector2(ORIGIN))
		mat.set_shader_parameter("study_ground_sky_scale",scale_rgb)
		mat.set_shader_parameter("study_ground_sky_mix",mix)
		mat.set_shader_parameter("study_grass_sky_height",sc.grass_sky_height_mix())
		mat.set_shader_parameter("study_grass_shade_color",sc.grass_shade_color_mix())
		mat.set_shader_parameter("turf_ambient_color",sc.turf_ambient_color())

func _exit_tree()->void:
	RenderingServer.global_shader_parameter_set("gaf_spruce_sky_region",Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_spruce_sky_volume",null)
	for key in [&"gaf_canopy_edge_fill",&"gaf_canopy_sky_color",&"gaf_canopy_edge_return"]:
		RenderingServer.global_shader_parameter_set(key,0.)
