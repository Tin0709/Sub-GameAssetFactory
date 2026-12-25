extends Node3D
## Field positions are in metres, independent of the block atlas and of WorldMap's baked layout.
const ORIGIN:=Vector2i(-130,-130)
var field_size:=Vector2i(260,260)
const HEIGHT:=12
const PHASE:=preload("res://scripts/world_map_phase_finish.gd")
const DayNight:=preload("res://scripts/biome_day_night.gd")
var field_ready:=false
var _volume:=ImageTexture3D.new()
var _roots:Texture2D
var _lamp:=OmniLight3D.new()
var _fixture:=Node3D.new()
var _shrub:=Node3D.new()
const TERRAIN_CONTROLS: Array[StringName]=[
	&"regional_sky",&"daylight_bounce",&"day_stone_bounce_focus",
	&"stone_diffuse_contrast",&"stone_day_face_fill",&"shadow_diffuse_return",
	&"projected_shadow_fill",&"turf_cast_shade_fill",&"ground_shadow_fill_reduction",
	&"stone_foot_fill",&"stone_top_shadow_fill",&"path_sun_response",
	&"path_sun_core",&"path_projector_lift",&"path_shade_sky",
	&"path_sky_chroma",&"stone_projector_lift",&"stone_twilight_sky",
	&"stone_dusk_sky_chroma",&"night_spatial_sky",&"stone_day_sky",
	&"stone_wall_sky",&"night_stone_fill_balance",&"night_stone_top_cool",
	&"grass_terrace_shadow_fill",&"canopy_ground_fill",&"near_wall_fill",
	&"stone_wall_shadow_fill",&"sunlit_mist",&"sunlit_mist_response",
	&"basin_sunlit_mist",&"east_sunlit_mist",&"mist_rear_ambient",
	&"mist_sky_scatter",&"mist_dusk_sky_scatter",&"mist_canopy_ambient",
	&"stone_sunset_beam",&"night_stone_blue_softness",&"dawn_stone_sky_color",
	&"stone_wall_sky_balance",&"stone_top_sky_color",&"distant_terrain",
	&"cliff_vista",&"cliff_vista_feather",&"forest_replay_surface_bounce"]
const FOREST_CONTROLS: Array[StringName]=[
	&"spruce_sky",&"tree_wind",&"bark_irradiance",&"spruce_leaf_filter",&"fixed_fixture_body",
	&"canopy_edge_fill",&"canopy_sky_color",&"canopy_edge_return",&"crown_ambient_depth",
	&"dawn_canopy_response",&"night_leaf_lamp_shoulder",&"twilight_leaf_lamp_shoulder",
	&"grove_mist_coherence",&"canopy_direct_softness",&"late_canopy_sun",
	&"forest_path_placement",&"forest_path_lamppost"]
var _old:Dictionary={}
var _last_stage:=-1
var dirty:=true
var _last_hour:=-1.
var _last_zoom:=-1.
var _materials:Dictionary={}

# A small irradiance footprint per mesh, in unscaled local metres. The lower
# faces of the leaf blocks project more sky cover than the upper tiers.
const RADIUS:=8
func _crown_field(forest:Node,id:int)->Image:
	var arrays:Array=forest.meshes[id].surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var idx:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var offset:Transform3D=forest.offsets[id]
	var faces:=PackedVector4Array()
	for i in range(0,idx.size(),3):
		if uv[idx[i]].x>=.5:continue
		var a:=offset*vertices[idx[i]]
		var b:=offset*vertices[idx[i+1]]
		var c:=offset*vertices[idx[i+2]]
		# Clockwise Godot triangles. Ignore edge-on and upward faces.
		var area:=.5*(b-a).cross(c-a).y
		if area<.01:continue
		var center:Vector3=(a+b+c)/3.
		faces.append(Vector4(center.x,center.z,center.y*center.y,area/PI))
	var field:=Image.create_empty(2*RADIUS+1,2*RADIUS+1,false,Image.FORMAT_RF)
	for z in range(-RADIUS,RADIUS+1):
		for x in range(-RADIUS,RADIUS+1):
			var obscured:=0.
			for face in faces:
				var d2:=(x-face.x)*(x-face.x)+(z-face.y)*(z-face.y)+face.z
				obscured+=face.w*face.z/(d2*d2)
			var r:=Vector2(x,z).length()
			var core:=.38*(1.-smoothstep(.15,1.9,r))
			field.set_pixel(x+RADIUS,z+RADIUS,Color(minf(1.,core+obscured)*(1.-smoothstep(4.,8.,r)),0,0))
	return field

func _bake_canopy(forest:Node)->PackedByteArray:
	var footprints:Array[Image]=[]
	for i in forest.meshes.size():footprints.append(_crown_field(forest,i))
	var data:=PackedByteArray()
	data.resize(field_size.x*field_size.y*HEIGHT)
	for key:Vector3i in forest.sites:
		var field:=footprints[key.z]
		var bounds:AABB=forest.offsets[key.z]*forest.meshes[key.z].get_aabb()
		for tf:Transform3D in forest.sites[key]:
			var scale_m:=tf.basis.x.length()
			var top:=bounds.end.y*scale_m
			var radius:=ceili(scale_m*RADIUS)
			var base:=Vector2(tf.origin.x,tf.origin.z)-Vector2(ORIGIN)
			var inv:=tf.basis.inverse()
			var low:=maxi(0,floori(tf.origin.y-2.))
			var high:=mini(HEIGHT,ceili(tf.origin.y+top))
			if low>=high:continue
			for z in range(maxi(0,int(base.y)-radius),mini(field_size.y,int(base.y)+radius+1)):
				for x in range(maxi(0,int(base.x)-radius),mini(field_size.x,int(base.x)+radius+1)):
					var local:=inv*Vector3(x-base.x,0.,z-base.y)
					var fx:=floori(local.x)+RADIUS
					var fz:=floori(local.z)+RADIUS
					if fx<0 or fz<0 or fx>=2*RADIUS or fz>=2*RADIUS:continue
					var dx:=local.x-floorf(local.x)
					var dz:=local.z-floorf(local.z)
					var a:=lerpf(field.get_pixel(fx,fz).r,field.get_pixel(fx+1,fz).r,dx)
					var b:=lerpf(field.get_pixel(fx,fz+1).r,field.get_pixel(fx+1,fz+1).r,dx)
					var density:=lerpf(a,b,dz)
					if density<.003:continue
					var index:=(z*HEIGHT+low)*field_size.x+x
					for y in range(low,high):
						var h:=(y-tf.origin.y)/top
						var coverage:=density*(1.-smoothstep(.35,1.,h))
						# Multiply remaining sky visibility where multiple trees overlap.
						data[index]+=roundi((255-data[index])*coverage)
						index+=field_size.x
	return data

func setup(lab:Node)->void:
	name="PineDetails"
	# Publish after MechanicLab moves the gameplay camera. The shared shaders
	# reject a field whose camera differs from the draw by more than 1 cm.
	process_priority=90
	field_size.x=lab.runtime.source_bounds.max[0]-ORIGIN.x
	var basin=lab.land
	var pixels:=_bake_canopy(lab.forest)
	var roots:=Image.create_empty(field_size.x,field_size.y,false,Image.FORMAT_RGBAH)
	var paths:=Image.create_empty(field_size.x,field_size.y,false,Image.FORMAT_RGBAF)
	# Measured open-ground sky RGB at WorldMap's ambient reference energy, 0.36.
	var open:=Color(.1026,.1913,.3022)
	for z in field_size.y:
		var bz:=floori((z+ORIGIN.y+.5)/basin.B)
		for x in field_size.x:
			var bx:=floori((x+ORIGIN.x+.5)/basin.B)
			var k:int=basin.offset(bx,bz)
			var height:float=(basin.field[k]-80)*.25*basin.B
			var path:=float(basin.field[k+1])/255.
			paths.set_pixel(x,z,Color(path,height,0. if height>3. else (2. if path>.5 else 1.),1.))
			var gain:=clampf(.91+.16*basin.field[k+3]/255.,.84,1.07)
			roots.set_pixel(x,z,Color(open.r*gain,open.g*gain,open.b*gain))
	_roots=ImageTexture.create_from_image(roots)
	lab.look.path_map_image=paths
	lab.look._planted_path_map_image=paths
	lab.look.path_map_origin=Vector2(ORIGIN)
	lab.look.path_map_size=Vector2(field_size)
	lab.look.path_map=ImageTexture.create_from_image(paths)
	lab.cover.grass_light.set_runtime_sky(_roots,Vector2(ORIGIN))
	lab.forest.shade_map.clear()
	var strips:Array[Image]=[]
	var stride:=field_size.x*HEIGHT
	for z in field_size.y:
		strips.append(Image.create_from_data(field_size.x,HEIGHT,false,Image.FORMAT_R8,pixels.slice(z*stride,(z+1)*stride)))
	field_ready=_volume.create(Image.FORMAT_R8,field_size.x,HEIGHT,field_size.y,false,strips)==OK
	RenderingServer.global_shader_parameter_set("gaf_spruce_sky_volume",_volume)
	RenderingServer.global_shader_parameter_set("gaf_spruce_sky_extent",Vector3(field_size.x,HEIGHT,field_size.y))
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

func _process(_delta:float)->void:
	var lab:=get_parent()
	if lab.loaded:sync(lab.showcase)

func sync(sc:Node)->void:
	var lab=sc.level
	var active:bool=lab.look.stage==2
	var sky_on:bool=field_ready and active and lab.forest.visible and not lab.overview and sc.forest_spatial_sky_context()
	var weight:=PHASE.phase_weight(sc.hour)
	var gain:float=sc._lighting_scale(&"spruce_sky")*weight if sky_on else 0.
	_global(&"gaf_spruce_sky_camera",lab.camera.global_position)
	_global(&"gaf_spruce_sky_region",Vector4(ORIGIN.x,0.,ORIGIN.y,gain))
	var daylight:float=sc._balanced_daylight_weight() if gain>0. else 0.
	var edge:float=daylight*sc._lighting_scale(&"canopy_edge_fill") if not sc._balanced_preview else 0.
	var tint:float=daylight*weight*sc._lighting_scale(&"canopy_sky_color") if not sc._balanced_preview and sc.atmosphere_review=="combined" else 0.
	var shoulder:=maxf(1.-smoothstep(7.,11.5,sc.hour),smoothstep(12.5,16.5,sc.hour)*(1.-smoothstep(16.5,18.5,sc.hour)))
	_global(&"gaf_canopy_edge_fill",edge)
	_global(&"gaf_canopy_sky_color",tint)
	_global(&"gaf_canopy_edge_return",shoulder*sc._lighting_scale(&"canopy_edge_return") if tint>0. else 0.)
	_global(&"gaf_grove_sky_strength",daylight*sc._lighting_scale(&"tree_shade"))
	_global(&"gaf_canopy_ground_fill",sc.canopy_ground_fill_strength() if gain>0. else Vector2.ZERO)
	_shrub.visible=lab.cover.visible and sc._switches["ForestUnderstoryToggle"].button_pressed
	var night:float=sc.moonlight_weight(sc.hour) if active else 0.
	if dirty or lab.look.stage!=_last_stage:
		for key in TERRAIN_CONTROLS:
			lab.land.surface.set_shader_parameter(key,sc._lighting_scale(key) if active else 0.)
	if dirty or lab.look.stage!=_last_stage or sc.hour!=_last_hour or lab.camera.size!=_last_zoom:
		var dusk:float=sc.twilight_finish_weight() if active else 0.
		var day:float=smoothstep(5.,7.,sc.hour)*(1.-smoothstep(17.,19.5,sc.hour)) if active else 0.
		var dawn:float=day*(1.-smoothstep(7.,10.,sc.hour))
		var spruce:ShaderMaterial=lab.forest.canopy
		var late:=smoothstep(16.,19.,float(sc.hour))*(1.-smoothstep(19.,20.,float(sc.hour)))
		spruce.set_shader_parameter("pine_atmosphere",Vector3(sc._lighting_scale(&"grove_mist_coherence"),
			sc._lighting_scale(&"canopy_direct_softness"),late*sc._lighting_scale(&"late_canopy_sun")))
		lab.land.surface.set_shader_parameter("low_sun",Vector2(dawn,late))
		for parameter in [&"source_grass_atlas_blend",&"source_grass_top_atlas_blend",&"source_ground_atlas_blend",
				&"source_path_edge_filter",&"source_path_chroma",&"stone_twilight_color"]:
			lab.land.surface.set_shader_parameter(parameter,lab.look.get("_"+parameter))
		lab.land.surface.set_shader_parameter("stone_detail_mip",lab.look._stone_detail_softness*.9)
		spruce.set_shader_parameter("crown_depth",.64+.36*sc._lighting_scale(&"crown_ambient_depth")+.24*dawn*sc._lighting_scale(&"dawn_canopy_response"))
		var biome=sc._biome_profile
		var filtering:float=biome.spruce_leaf_filter*sc._lighting_scale(&"spruce_leaf_filter") if active and not sc._balanced_preview else 0.
		var minify:=DayNight.sample_curve(biome.spruce_leaf_minification_by_hour,sc.hour/24.,0.)
		var gaps:=DayNight.sample_curve(biome.spruce_gap_coverage_by_hour,sc.hour/24.,1.)
		spruce.set_shader_parameter("leaf_filter",Vector3(filtering,clampf(minify*filtering,0.,1.),gaps))
		spruce.set_shader_parameter("lamp_softness",minf(.65,.4*night*sc._lighting_scale(&"night_leaf_lamp_shoulder")+.32*dusk*sc._lighting_scale(&"twilight_leaf_lamp_shoulder")))
		lab.land.surface.set_shader_parameter("phase",Vector3(day,dusk,night))
		_last_stage=lab.look.stage
		_last_hour=sc.hour
		_last_zoom=lab.camera.size
		dirty=false
	var pole:bool=sc._lighting_scale(&"forest_path_lamppost")>.5
	var base:=Vector3(111.,0.,-5.7) if sc._lighting_scale(&"forest_path_placement")<.5 else Vector3(96.,0.,4.1)
	if not lab.land.include_town:
		base=Vector3(60.,0.,-2.5) if sc._lighting_scale(&"forest_path_placement")<.5 else Vector3(52.,0.,2.4)
	_fixture.position=base
	_fixture.scale.y=1. if pole else .5
	_lamp.position=base+Vector3.UP*1.43*_fixture.scale.y
	var dusk_lamp:float=sc.forest_path_light.dusk_phase(sc.hour,night,sc._lighting_scale(&"forest_path_dusk"))
	_lamp.light_energy=dusk_lamp*sc._lighting_scale(&"forest_path_light")*3.2 if active else 0.
	_fixture.visible=_lamp.light_energy>.01 or sc._lighting_scale(&"fixed_fixture_body")>.5
	lab.land.surface.set_shader_parameter("replay",sc.forest_replay.actor_source())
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
	tree.set_shader_parameter("receive_mist",sc.grove_mist_enabled)
	if lab.town and lab.town.ready:lab.town.mat.set_shader_parameter("clouds_enabled",direct)

func _exit_tree()->void:
	RenderingServer.global_shader_parameter_set("gaf_spruce_sky_region",Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_spruce_sky_volume",null)
	RenderingServer.global_shader_parameter_set("gaf_canopy_ground_fill",Vector2.ZERO)
	for key in [&"gaf_canopy_edge_fill",&"gaf_canopy_sky_color",&"gaf_canopy_edge_return",&"gaf_grove_sky_strength"]:
		RenderingServer.global_shader_parameter_set(key,0.)
