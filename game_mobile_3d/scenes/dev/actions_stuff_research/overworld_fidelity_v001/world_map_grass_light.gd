extends RefCounted
## Captured parameter stays external; lighting response is independently authored.
const FarShadowReceivers := preload("res://scripts/world_map_far_shadow_receivers.gd")
const GROUND_SKY_PATH = "res://assets/graphics/world_map_terrain_transport_v001/grass_sky.res"
var world:Node3D
var configured:=false
var active:=false
var edge_sampling_active:=false
var error:=""
var weight:=0.
var _records:Array[Dictionary]=[]
var _variants:Dictionary={}
var _edge_mipmaps: Dictionary[Texture2D, Texture2D] = {}
var _ground_sky:Texture2D
var _runtime_sky:Texture2D
var _ground_sky_checked:=false
var _ground_sky_state:=Vector4.INF
var _grass_shade_color := Vector3.INF
var _turf_ambient_color := Vector3.INF
var _grass_root_tone := -1.
var _grass_ground_tone := Vector2.INF
var _grass_root_palette := Vector2.INF
var _blade_gain := Vector3.INF
var _grass_root_tiles: Texture2DArray
var _sky_height := -1.
var _night_albedo := -1.
var _twilight_ambient := -1.
var _shadow_height_scale := -1.
var _shadow_tip_taper := -1.
var _shadow_footprint_scale := -1.
var _shadow_wind_scale := -1.
var _sunlight_stability := -1.
var _direct_light := Vector4.INF
var _step_coverage := -1.
var _clouds_bound := false
var _clouds_enabled := false
var _cloud_field: Texture2D
var _cloud_shape: Variant
var _cloud_time := 0.0
var _flower_materials: Array[ShaderMaterial] = []
var _petal_sun := Vector4.INF
var _petal_shadow_return := -1.
var _petal_open_return := -1.
var _petal_blue_return := -1.
var _petal_sky_tint := Vector4.INF
var _petal_overcast_return := -1.

func setup(level:Node3D,reader:RefCounted)->void:
	world=level
	var research:=OS.get_environment("MD2_RESEARCH_ROOT")
	if research.is_empty():research="C:/Users/ADMIN/Desktop/MD2 Research"
	var path:=research.path_join("godot_lab/grass_normal_response_v001/profile.private.json")
	if not OS.has_feature("editor") or not reader.permitted(path) or not FileAccess.file_exists(path):
		error="Private captured grass-normal parameter unavailable";return
	var p:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not p is Dictionary or p.get("schema","")!="private_grass_normal_parameter_v1":error="Invalid grass normal profile";return
	var file:Variant=p.get("parameter_path")
	var offset:Variant=p.get("byte_offset")
	if not file is String or typeof(offset) not in [TYPE_INT,TYPE_FLOAT]:error="Invalid parameter reference";return
	if not is_finite(float(offset)) or float(offset)<0. or float(offset)!=floor(float(offset)):error="Invalid parameter offset";return
	if not reader.permitted(file) or not FileAccess.file_exists(file) or FileAccess.get_sha256(file)!=p.get("parameter_sha256",""):
		error="Captured grass parameter missing or changed";return
	var bytes:=FileAccess.get_file_as_bytes(file)
	if float(offset)>float(bytes.size()-4):error="Grass parameter outside payload";return
	weight=bytes.decode_float(int(offset))
	if not is_finite(weight) or weight<0. or weight>1.:error="Invalid captured normal weight";return
	configured=true

func supported()->bool:
	return configured and RenderingServer.get_current_rendering_method()=="mobile" and RenderingServer.get_rendering_device()!=null and not ProjectSettings.get_setting_with_override("rendering/shading/overrides/force_vertex_shading")

func restore()->void:
	for row:Dictionary in _records:
		if FarShadowReceivers.authored_shader(row.material.shader) == row.variant:
			row.material.shader = row.original
	_records.clear();active=false;edge_sampling_active=false
	_ground_sky_state=Vector4.INF
	_grass_shade_color = Vector3.INF
	_turf_ambient_color = Vector3.INF
	_grass_root_tone = -1.
	_grass_ground_tone = Vector2.INF
	_grass_root_palette = Vector2.INF
	_blade_gain = Vector3.INF
	_grass_root_tiles = null
	_sky_height = -1.
	_night_albedo = -1.
	_twilight_ambient = -1.
	_shadow_height_scale = -1.
	_shadow_tip_taper = -1.
	_shadow_footprint_scale = -1.
	_shadow_wind_scale = -1.
	_sunlight_stability = -1.
	_direct_light = Vector4.INF
	_step_coverage = -1.
	_clouds_bound = false
	_cloud_field = null
	_flower_materials.clear()
	_petal_sun = Vector4.INF
	_petal_shadow_return = -1.
	_petal_open_return = -1.
	_petal_blue_return = -1.
	_petal_sky_tint = Vector4.INF
	_petal_overcast_return = -1.

func _coverage_texture(atlas: Texture2D) -> Texture2D:
	if atlas == null:
		return null
	if _edge_mipmaps.has(atlas):
		return _edge_mipmaps[atlas]
	var source := atlas.get_image()
	if source == null or source.is_empty():
		return null
	if source.is_compressed() and source.decompress() != OK:
		return null
	source.clear_mipmaps()
	source.convert(Image.FORMAT_RGBA8)
	var pixels := source.get_data()
	var alpha := PackedByteArray()
	alpha.resize(source.get_width() * source.get_height())
	for i in alpha.size():
		alpha[i] = pixels[4 * i + 3]
	var coverage := Image.create_from_data(source.get_width(), source.get_height(), false, Image.FORMAT_R8, alpha)
	if coverage.generate_mipmaps() != OK:
		return null
	var texture := ImageTexture.create_from_image(coverage)
	_edge_mipmaps[atlas] = texture
	return texture

func apply(materials:Array[ShaderMaterial],enabled:bool,edge_sampling:bool, standalone_profile: Resource = null)->void:
	restore()
	if not enabled or not supported():return
	var profile: Resource = standalone_profile if standalone_profile != null else world.showcase._biome_profile
	var shrub_edge := float(profile.shrub_lantern_edge) if profile != null else 0.
	shrub_edge = clampf(shrub_edge, 0., 1.) if is_finite(shrub_edge) else 0.
	for material:ShaderMaterial in materials:
		var turf: bool = material.get_shader_parameter("tinted_grass") == true
		if not turf and not material.has_meta("plains_foliage_transmission"):
			continue
		var source := FarShadowReceivers.authored_shader(material.shader)
		var edge_atlas: Texture2D
		var coverage: Texture2D
		if edge_sampling:
			edge_atlas = material.get_shader_parameter("atlas")
			coverage = _coverage_texture(edge_atlas)
		var color_mips: Texture2D
		if edge_sampling and material.has_meta("plains_foliage_color_mips"):
			color_mips = material.get_meta("plains_foliage_color_mips")
		var flower: bool = material.has_meta("plains_flower")
		var shrub := not turf and coverage != null and shrub_edge > 0. and material.has_meta("plains_shrub")
		var edge_variant := 2 if shrub else int(edge_sampling)
		var features := Vector4i(edge_variant, int(color_mips != null), int(flower), int(coverage != null))
		var variants:Dictionary=_variants.get_or_add(source,{})
		if not variants.has(features):
			var variant:=Shader.new();variant.resource_name="Grass lighting · captured world normal"
			var header:="shader_type spatial;\n#define GAF_REFERENCE_GRASS_LIGHTING"
			if edge_sampling:header+="\n#define GAF_GRASS_EDGE_SAMPLING"
			if shrub:
				header += "\n#define GAF_SHRUB_LANTERN_EDGE"
			if coverage != null:
				header += "\n#define GAF_GRASS_COVERAGE_MIPS"
			if color_mips != null:
				header += "\n#define GAF_FOLIAGE_COLOR_MIPS"
			if flower:
				header += "\n#define GAF_FLOWER_LANTERN_LAMBERT\n#define GAF_FLOWER_DAYLIGHT_RESPONSE"
			if ProjectSettings.get_setting_with_override("rendering/shading/overrides/force_lambert_over_burley"):header+="\n#define GAF_GRASS_FORCE_LAMBERT"
			variant.code=source.code.replace("shader_type spatial;",header)
			variants[features]=variant
		var shader:Shader=variants[features]
		_records.append({"material":material,"original":source,"variant":shader,
			"turf":turf,"night_turf_weight":material.get_meta("night_turf_weight",1.)})
		material.shader=shader
		if edge_sampling:
			material.set_shader_parameter("edge_atlas", coverage if coverage != null else edge_atlas)
		if color_mips != null:
			material.set_shader_parameter("foliage_color_mips",color_mips)
		if shrub:
			material.set_shader_parameter("shrub_lantern_edge", shrub_edge)
		material.set_shader_parameter("study_grass_up_weight",weight if turf else 0.)
		material.set_shader_parameter("study_transmission",material.get_meta("plains_foliage_transmission",.1248))
		if flower:
			_flower_materials.append(material)
	active=not _records.is_empty()
	edge_sampling_active=active and edge_sampling
	var terrain: Node = world.get("terrain_light") if standalone_profile == null else null
	if terrain != null:
		bind_regional_sky(terrain)
		sync()

func bind_regional_sky(transport: Node) -> void:
	for row in _records:
		transport.bind_regional_sky(row.material)

func _flower_sky_tint(open_return: float, overcast: float) -> Vector4:
	if open_return <= 0. or world.ambient == null:
		return Vector4.ZERO
	var profile: Resource = world.showcase._biome_profile
	if profile == null:
		return Vector4.ZERO
	var tint: Vector2 = profile.flower_petal_sky_tint
	if not tint.is_finite() or tint == Vector2.ZERO:
		return Vector4.ZERO
	var strength := clampf(lerpf(tint.x, tint.y, overcast), 0., 1.)
	strength *= clampf(world.showcase._lighting_scale(&"flower_open_return"), 0., 1.)
	if strength <= 0.:
		return Vector4.ZERO
	var environment: Environment = world.get_node("WorldEnvironment").environment
	var ambient: Node = world.ambient
	if environment == null or environment != ambient._environment or environment.sky != ambient._sky \
			or environment.ambient_light_source != Environment.AMBIENT_SOURCE_SKY \
			or not is_equal_approx(environment.ambient_light_sky_contribution, 1.):
		return Vector4.ZERO
	var linear := environment.ambient_light_color.srgb_to_linear()
	var center := Vector3(linear.r, linear.g, linear.b) * environment.ambient_light_energy
	return Vector4(center.x, center.y, center.z, strength) if center.is_finite() and center != Vector3.ZERO else Vector4.ZERO

func _sync_clouds() -> void:
	var look: Node = world.look
	var ground: ShaderMaterial = look.materials.get(&"grass_block") if look.terrain_materials.is_empty() \
		else look.terrain_materials[0][3]
	if ground == null:
		return
	var enabled: bool = look.direct_clouds_active()
	var field: Texture2D = ground.get_shader_parameter("cloud_field")
	var shape: Variant = ground.get_shader_parameter("cloud_shape")
	var clock: float = look.cloud_clock
	var enabled_changed := not _clouds_bound or enabled != _clouds_enabled
	var field_changed := not _clouds_bound or field != _cloud_field
	var shape_changed: bool = not _clouds_bound or shape != _cloud_shape
	var time_changed := not _clouds_bound or clock != _cloud_time
	if not (enabled_changed or field_changed or shape_changed or time_changed):
		return

	for row: Dictionary in _records:
		var material: ShaderMaterial = row.material
		if enabled_changed:
			material.set_shader_parameter("clouds_enabled", enabled)
		if field_changed:
			material.set_shader_parameter("cloud_field", field)
		if shape_changed:
			material.set_shader_parameter("cloud_shape", shape)
		if time_changed:
			material.set_shader_parameter("cloud_time", clock)
	_clouds_bound = true
	_clouds_enabled = enabled
	_cloud_field = field
	_cloud_shape = shape
	_cloud_time = clock

func sync_flowers(showcase: Node, standalone: Resource = null, standalone_sky := Vector4.ZERO) -> void:
	if not _flower_materials.is_empty():
		var sunlight: Vector4 = showcase.flower_sun_response(standalone)
		if sunlight != _petal_sun:
			_petal_sun = sunlight
			for material: ShaderMaterial in _flower_materials:
				material.set_shader_parameter("petal_sun", sunlight)
		var shadow_return: float = showcase.flower_shadow_return_strength(standalone) if sunlight != Vector4.ZERO else 0.
		if shadow_return != _petal_shadow_return:
			_petal_shadow_return = shadow_return
			for material: ShaderMaterial in _flower_materials:
				material.set_shader_parameter("petal_shadow_return", shadow_return)
		var open_return: float = showcase.flower_open_return_strength(standalone) if sunlight.w > 0. else 0.
		if open_return != _petal_open_return:
			_petal_open_return = open_return
			for material: ShaderMaterial in _flower_materials:
				material.set_shader_parameter("petal_open_return", open_return)
		var overcast_weight: float = showcase.flower_overcast_weight()
		var overcast_return := open_return * overcast_weight
		if overcast_return != _petal_overcast_return:
			_petal_overcast_return = overcast_return
			for material: ShaderMaterial in _flower_materials:
				material.set_shader_parameter("petal_overcast_return", overcast_return)
		var blue_return := 0.0
		if open_return > 0.0:
			var profile: Resource = standalone if standalone != null else showcase._biome_profile
			if profile != null and is_finite(profile.flower_blue_return):
				blue_return = clampf(profile.flower_blue_return, 0., 1.) * (1.0 - pow(2.0, -2.0 * open_return))
				blue_return *= 1.0 - .72 * overcast_weight
		if blue_return != _petal_blue_return:
			_petal_blue_return = blue_return
			for material: ShaderMaterial in _flower_materials:
				material.set_shader_parameter("petal_blue_return", blue_return)
		var sky_tint := _flower_sky_tint(open_return, overcast_weight) if standalone == null else (standalone_sky if open_return > 0. else Vector4.ZERO)
		if sky_tint != _petal_sky_tint:
			_petal_sky_tint = sky_tint
			for material: ShaderMaterial in _flower_materials:
				material.set_shader_parameter("petal_sky_tint", sky_tint)

func sync()->void:
	if not active:return
	_sync_clouds()
	_sync_ground_sky()
	sync_root_palette()
	sync_flowers(world.showcase)
	var step_coverage: float = world.showcase._lighting_scale(&"grass_step_coverage")
	if step_coverage != _step_coverage:
		_step_coverage = step_coverage
		for row: Dictionary in _records:
			row.material.set_shader_parameter("grass_step_coverage", step_coverage)
	var twilight_ambient: float = world.showcase.twilight_ground_ambient_scale()
	if twilight_ambient != _twilight_ambient:
		_twilight_ambient = twilight_ambient
		for row: Dictionary in _records:
			row.material.set_shader_parameter("study_twilight_ground_ambient", twilight_ambient)
	var night_albedo: float = world.showcase.grass_night_albedo_mix()
	if night_albedo != _night_albedo:
		_night_albedo = night_albedo
		for row: Dictionary in _records:
			row.material.set_shader_parameter("study_grass_night_albedo", night_albedo * float(row.night_turf_weight))
	var shadow_scale: float = world.showcase.grass_shadow_height_scale()
	if shadow_scale != _shadow_height_scale:
		_shadow_height_scale = shadow_scale
		for row: Dictionary in _records:
			row.material.set_shader_parameter("study_grass_shadow_height",shadow_scale)

	var tip_taper: float = world.showcase.grass_shadow_tip_taper()
	if tip_taper != _shadow_tip_taper:
		_shadow_tip_taper = tip_taper
		for row: Dictionary in _records:
			row.material.set_shader_parameter("study_grass_shadow_tip_taper", tip_taper)

	var footprint_scale: float = world.showcase.grass_shadow_footprint_scale()
	if footprint_scale != _shadow_footprint_scale:
		_shadow_footprint_scale = footprint_scale
		for row: Dictionary in _records:
			row.material.set_shader_parameter("study_grass_shadow_footprint",footprint_scale)
	var wind_scale: float = world.showcase.grass_shadow_wind_scale()
	if wind_scale != _shadow_wind_scale:
		_shadow_wind_scale = wind_scale
		for row: Dictionary in _records:
			row.material.set_shader_parameter("study_grass_shadow_wind", wind_scale)
	var sunlight_stability: float = world.showcase.grass_sunlight_stability()
	if sunlight_stability != _sunlight_stability:
		_sunlight_stability = sunlight_stability
		for row: Dictionary in _records:
			row.material.set_shader_parameter("study_grass_sunlight_stability", sunlight_stability)
	var direct_light: Vector4 = world.showcase.grass_direct_light_state()
	if direct_light != _direct_light:
		_direct_light = direct_light
		for row: Dictionary in _records:
			row.material.set_shader_parameter("study_grass_direct_light", direct_light)

func sync_root_palette() -> void:
	if not active:
		return
	var palette: Vector2 = world.showcase.source_grass_root_palette()
	var tiles: Texture2DArray = world.showcase._source_terrain_tiles if palette.x > 0. else null
	var tiles_changed := tiles != _grass_root_tiles
	var blades: Vector3 = world.showcase.grass_blade_gain()
	if palette == _grass_root_palette and blades == _blade_gain and not tiles_changed:
		return
	_grass_root_palette = palette
	_blade_gain = blades
	_grass_root_tiles = tiles
	for row: Dictionary in _records:
		if not row.turf:
			continue
		if tiles_changed:
			row.material.set_shader_parameter("study_grass_root_tiles", tiles)
		row.material.set_shader_parameter("study_grass_root_palette", palette)
		row.material.set_shader_parameter("grass_blade_gain", blades)

func set_runtime_sky(field:Texture2D,origin:Vector2)->void:
	# A procedural world owns its irradiance field. Never reuse another map's bake.
	_runtime_sky=field
	_ground_sky=field
	_ground_sky_checked=false
	_ground_sky_state=Vector4.INF
	if field:field.set_meta("origin",origin)

func _sync_ground_sky()->void:
	var terrain: Node = world.get("terrain_light")
	var blend:float=world.showcase.grass_sky_fill_mix_scale()
	var state:=Vector4.ZERO
	if blend>0. and _runtime_sky!=null:
		var env:Environment=world.get_node("WorldEnvironment").environment
		var c:=env.ambient_light_color.srgb_to_linear()
		var ref:=Color(.55,.71,.83).srgb_to_linear()
		var tint:Vector3=Vector3(c.r/ref.r,c.g/ref.g,c.b/ref.b)*env.ambient_light_energy/.36*world.showcase.surface_sky_scale()
		state=Vector4(tint.x,tint.y,tint.z,blend)
	elif blend>0. and terrain!=null and terrain.is_active():
		if not _ground_sky_checked:
			_ground_sky_checked=true
			if ResourceLoader.exists(GROUND_SKY_PATH):
				var field:=load(GROUND_SKY_PATH) as Texture2D
				if field!=null and field.get_meta("origin",null) is Vector2 and field.get_meta("terrain_sha256","")==FileAccess.get_sha256(terrain.cache.resource_path):
					_ground_sky=field
		if _ground_sky!=null:
			var env:Environment=world.get_node("WorldEnvironment").environment
			var rgb:Vector3=terrain.ambient_tint(env)*terrain.ambient_scale(env)
			rgb *= world.showcase.surface_sky_scale()
			state=Vector4(rgb.x,rgb.y,rgb.z,blend)
	var shade_color: Vector3 = world.showcase.grass_shade_color_mix() if state.w > 0. else Vector3.ZERO
	var turf_color: Vector3 = world.showcase.turf_ambient_color() if state.w > 0. else Vector3.ONE
	var turf_changed := turf_color != _turf_ambient_color
	var sky_changed := state != _ground_sky_state
	var color_changed := shade_color != _grass_shade_color
	var root_tone: float = world.showcase.grass_root_tone_mix()
	var root_changed := root_tone != _grass_root_tone
	var ground_tone: Vector2 = world.showcase.day_grass_ground_tone()
	var ground_tone_changed := ground_tone != _grass_ground_tone
	var sky_height: float = world.showcase.grass_sky_height_mix() if state.w > 0. else 0.
	var sky_height_changed := sky_height != _sky_height
	if not sky_changed and not color_changed and not root_changed and not turf_changed \
			and not sky_height_changed and not ground_tone_changed:
		return
	_ground_sky_state=state
	_grass_shade_color = shade_color
	_turf_ambient_color = turf_color
	_grass_root_tone = root_tone
	_grass_ground_tone = ground_tone
	_sky_height = sky_height
	for row:Dictionary in _records:
		var material:ShaderMaterial=row.material
		if sky_changed:
			if state.w>0.:
				material.set_shader_parameter("study_ground_sky",_ground_sky)
				material.set_shader_parameter("study_ground_sky_origin",_ground_sky.get_meta("origin"))
				material.set_shader_parameter("study_ground_sky_scale",Vector3(state.x,state.y,state.z))
			material.set_shader_parameter("study_ground_sky_mix",state.w)
		if color_changed:
			material.set_shader_parameter("study_grass_shade_color", shade_color)
		if turf_changed:
			material.set_shader_parameter("turf_ambient_color", turf_color)
		if root_changed:
			material.set_shader_parameter("study_grass_root_tone", root_tone)
		if ground_tone_changed:
			material.set_shader_parameter("study_grass_ground_tone", ground_tone)
		if sky_height_changed:
			material.set_shader_parameter("study_grass_sky_height", sky_height)

func snapshot()->Dictionary:
	return {"configured":configured,"active":active,"normal_weight":weight,"materials":_records.size(),"error":error,"normal_scope":"Captured Day grass world-normal consumer; other biome weights unverified","lighting_scope":"Original mobile transmission and alpha shadows, not native Lumen"}
