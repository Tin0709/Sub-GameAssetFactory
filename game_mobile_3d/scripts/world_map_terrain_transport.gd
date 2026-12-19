extends Node
## Original static GAF diffuse transport, not Lumen. Never owns global light/player.
const AmbientRecipe := preload("res://scripts/world_map_ambient_recipe.gd")
const PlantSky := preload("res://scripts/world_map_portable_plant_sky.gd")
const BRDF=preload("res://assets/graphics/world_map_air_light_v001/brdf.res")
const SKY_HOURS := preload("res://scripts/world_map_sky_response.gd").HOURS
const RegionalSkyRegion = preload("res://scripts/regional_sky_region.gd")
const RenderSettings = preload("res://scripts/biome_render_settings.gd")
var level:Node3D
var cache:Resource
var installed:=false
var error:=""
var _applied:=false
var _portable_encoding := false
var portable_plant_sky := PlantSky.new()
var _portable_last := Vector4(-1., -1., -1., -1.)
var _portable_wall_sky_axis := Vector2.ZERO
var _last_key:=Vector3.INF
var _last_scale:=-1.
var _last_tint:=Vector3.INF
var _last_turf_color := Vector3.INF
var _last_stone_softness := -1.0
var _last_dawn_stone_color := -1.0
var _last_stone_day_sky := -1.0
var _last_stone_wall_sky := Vector2(-1., -1.)
var _last_stone_top_sky := Vector2(-1., -1.)
var _last_response:Variant=null
var _last_dielectric:Variant=null
var _world_transforms:Dictionary={}
var _transforms_dirty:=false
var _transforms_valid:=true
var _regional_sky: RegionalSkyRegion
var regional_sky_texture: ImageTexture3D
var regional_sky_state := Vector2.ZERO
var regional_sky_phase := Vector4.ZERO
var night_sky_texture: ImageTexture
var night_sky_state := Vector2.ZERO
var night_stone_top_cool := 0.0
var day_bounce_texture: ImageTexture3D
var day_bounce_key := Vector4.ZERO
var matched_day_bounce_active := false
var _day_bounce_layout_sha256 := ""
var _day_bounce_casters_current: Callable
var _matched_day_bounce_failed := false
var stone_bounce_focus := 0.
var stone_bounce_limit := 0.
var stone_diffuse_texture: ImageTexture
var stone_diffuse_strength := 0.0
var stone_twilight_texture: ImageTexture
var stone_twilight_strength := 0.0
var stone_dusk_sky_chroma := 0.0
var _stone_twilight_ready := false
var _day_sky_ready := false
var _night_sky_ready := false
var _day_bounce_ready := false
var _stone_diffuse_ready := false
class TransformWatch extends Node3D:
	var guard:Node
	func _notification(what:int)->void:
		if what==NOTIFICATION_TRANSFORM_CHANGED and is_instance_valid(guard):guard._transforms_dirty=true

static func signature(mesh:ArrayMesh,surface:int)->String:
	var a:=mesh.surface_get_arrays(surface)
	for slot in [Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM1,Mesh.ARRAY_CUSTOM2]:a[slot]=null
	var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(var_to_bytes(a));return h.finish().hex_encode()
static func material_digest(source:BaseMaterial3D,m:ShaderMaterial)->String:
	var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(var_to_bytes([source.albedo_color,source.vertex_color_use_as_albedo]))
	h.update(var_to_bytes([m.get_shader_parameter("ground_grade"),m.get_shader_parameter("texture_contrast")]))
	if source.albedo_texture!=null:
		var im:=source.albedo_texture.get_image();if im.is_compressed():im.decompress()
		im.convert(Image.FORMAT_RGBA8);h.update(im.get_data())
	return h.finish().hex_encode()
func setup(world:Node3D)->void:
	level=world;process_priority=20
	var path: String = world.terrain_irradiance_path
	if not path.is_empty() and RenderingServer.get_current_rendering_method() == &"mobile" \
			and RenderingServer.get_rendering_device() != null and ResourceLoader.exists(path):
		cache = ResourceLoader.load(path)
		installed = cache != null and _install()
		if uses_portable_encoding() and cache.has_meta(&"plant_sky_receivers"):
			portable_plant_sky.install(world, cache.get_meta(&"plant_sky_receivers"))
	refresh()
func reject(message:String)->bool:error=message;return false
func _install()->bool:
	var energy:Variant=cache.get_meta("ambient_energy",null)
	if not (energy is float or energy is int) or not is_finite(float(energy)) or float(energy)<=0.:return reject("Invalid normalization profile")
	for key:String in ["ambient_srgb","sun_direction"]:
		var v:Variant=cache.get_meta(key,null)
		if not v is Array or v.size()!=3:return reject("Invalid normalization profile")
		for x in v:
			if not (x is float or x is int) or not is_finite(float(x)):return reject("Invalid normalization profile")
			if key=="ambient_srgb" and (float(x)<=0. or float(x)>1.):return reject("Invalid normalization profile")
	var d:Array=cache.get_meta("sun_direction")
	if absf(Vector3(d[0],d[1],d[2]).length()-1.)>.0001:return reject("Invalid normalization profile")
	if cache.get_meta("source_runtime_sha256","")!=FileAccess.get_sha256(level.map_layout_path):return reject("Map changed")
	if cache.get_meta("surface_recipe_sha256","")!=FileAccess.get_sha256("res://materials/world_map_surface_v5.gdshaderinc"):return reject("Albedo recipe changed")
	if not AmbientRecipe.matches(cache.get_meta("ambient_recipe_identity", "")):
		return reject("Ambient recipe changed")
	if cache.has_meta(&"cutout_canopy_signature"):
		var signature: Variant = cache.get_meta(&"cutout_canopy_signature")
		if not signature is String or signature.is_empty() or signature != level.geometry.baked_canopy_source_identity():
			return reject("Canopy source changed")
	var fingerprints:Dictionary=cache.get_meta("material_fingerprints",{})
	for row in level.look.terrain_materials:
		if not preload("res://scripts/world_map_terrain_material.gd").supported(row[2]):return reject("Unsupported diffuse material")
		if fingerprints.get(row[2].resource_name,"")!=material_digest(row[2],row[3]) or row[2].metallic!=0. or row[2].emission_enabled:return reject("Original diffuse material changed")
	var encoding: String = cache.get_meta(&"receiver_encoding", "")
	if (encoding not in ["", "portable-sky-transfer/1"]
			or (encoding == "portable-sky-transfer/1") != level._uses_portable_biome()):
		return reject("Irradiance encoding does not match the biome pipeline")
	_portable_encoding = not encoding.is_empty()
	var sky:PackedFloat32Array=cache.get_meta("sky",PackedFloat32Array());var sun:PackedFloat32Array=cache.get_meta("sun",PackedFloat32Array())
	if sky.size() != int(cache.get_meta("count", 0)) * 3 or sun.size() != (0 if _portable_encoding else sky.size()):
		return reject("Cache length mismatch")
	var maximum := 1. if _portable_encoding else 4.
	for values in [sky,sun]:
		for v in values:
			if not is_finite(v) or v<0. or v>maximum:return reject("Invalid irradiance")
	var chunks={};var expected:=0
	for chunk:MeshInstance3D in level.geometry.terrain_chunks:chunks[str(chunk.name)]=chunk;expected+=chunk.mesh.get_surface_count()
	var rows:Array=cache.get_meta("rows",[])
	if rows.size()!=expected:return reject("Incomplete coverage")
	var indexed={};var next:=0
	for row in rows:
		var chunk:MeshInstance3D=chunks.get(row.chunk);var s:=int(row.surface);var key:=str(row.chunk)+":"+str(s)
		if chunk==null or s<0 or s>=chunk.mesh.get_surface_count() or indexed.has(key):return reject("Invalid surface")
		var a:=chunk.mesh.surface_get_arrays(s)
		var t:Array=row.get("world_transform",[])
		if t.size()!=12:return reject("World transform missing")
		for v in t:
			if not (v is float or v is int) or not is_finite(float(v)):return reject("World transform changed")
		var baked:=Transform3D(Basis(Vector3(t[0],t[1],t[2]),Vector3(t[3],t[4],t[5]),Vector3(t[6],t[7],t[8])),Vector3(t[9],t[10],t[11]))
		if not baked.is_finite() or not baked.is_equal_approx(chunk.global_transform):return reject("World transform changed")
		_world_transforms[chunk]=baked
		if int(row.start)!=next or int(row.count)!=a[Mesh.ARRAY_VERTEX].size() or signature(chunk.mesh,s)!=str(row.signature):return reject("Source geometry changed")
		if a[Mesh.ARRAY_CUSTOM1]!=null or a[Mesh.ARRAY_CUSTOM2]!=null:return reject("Custom stream already owned")
		indexed[key]=row;next+=int(row.count)
	if next*3!=sky.size():return reject("Coverage count mismatch")
	var ids := PackedFloat32Array()
	if level.regional_sky_region != null and level.showcase.private_primary:
		ids = level.regional_sky_region.read_ids(level.terrain_irradiance_path, next)
	var has_ids := not ids.is_empty()
	var replacements={};var candidates={}
	for name:String in chunks:
		var old:ArrayMesh=chunks[name].mesh;var mesh:=ArrayMesh.new()
		for s in old.get_surface_count():
			var a:=old.surface_get_arrays(s);var row:Dictionary=indexed[name+":"+str(s)]
			var begin:=int(row.start)*3;var end:=begin+int(row.count)*3
			a[Mesh.ARRAY_CUSTOM1] = sky.slice(begin, end)
			var flags := old.surface_get_format(s) | Mesh.ARRAY_FORMAT_CUSTOM1 \
				| (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
			if not _portable_encoding:
				a[Mesh.ARRAY_CUSTOM2] = sun.slice(begin, end)
				flags |= Mesh.ARRAY_FORMAT_CUSTOM2 | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
			if has_ids:
				var count := int(row.count)
				var start := int(row.start)
				var sky_ids := PackedFloat32Array()
				sky_ids.resize(count * 4)
				for vertex in count:
					for channel in 3:
						sky_ids[vertex * 4 + channel] = sky[begin + vertex * 3 + channel]
					sky_ids[vertex * 4 + 3] = ids[start + vertex]
				a[Mesh.ARRAY_CUSTOM1] = sky_ids
				var shift := Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
				flags = (flags & ~(7 << shift)) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << shift)
			mesh.add_surface_from_arrays(old.surface_get_primitive_type(s),a,[],{},flags)
			if mesh.get_surface_count()!=s+1 or signature(mesh,s)!=str(row.signature):return reject("Runtime stream altered authored geometry")
			mesh.surface_set_material(s,old.surface_get_material(s))
		candidates[name]=mesh;replacements[old]=mesh
	# No scene mutation until every row and every candidate has validated.
	level.geometry.reset_cutaway_materials()
	for name:String in candidates:
		chunks[name].mesh=candidates[name];chunks[name].get_node("NativeShadowCaster").mesh=candidates[name]
	# Roof caps are separate display meshes with no baked vertex stream.
	for row in level.look.terrain_materials:
		if replacements.has(row[0]):
			row[0] = replacements[row[0]]
	for chunk:Node3D in _world_transforms:
		var watch:=TransformWatch.new();watch.name="TransportTransformGuard";watch.guard=self;chunk.add_child(watch);watch.set_notify_transform(true)
	_transforms_dirty=false
	if has_ids:
		_regional_sky = level.regional_sky_region
		_day_sky_ready = _regional_sky.has_day_field()
		_night_sky_ready = _regional_sky.has_night_field()
		_day_bounce_ready = _regional_sky.has_sun_bounce_field()
		_stone_diffuse_ready = _regional_sky.has_stone_diffuse_field()
		_stone_twilight_ready = _regional_sky.has_stone_twilight_sky()
		if _day_bounce_ready and level.showcase._lighting_scale(&"daylight_bounce") > 0.0:
			# The validated caster layout is installed later in this same map setup.
			_load_day_bounce.call_deferred()
	return true

func regional_sky_available() -> bool:
	return _day_sky_ready and level.showcase.sky_response.available()

func _refresh_regional_sky() -> void:
	if _regional_sky == null:
		return
	var review = level.showcase
	var strength: float = review._lighting_scale(&"regional_sky") if not review._balanced_preview \
		and review.atmosphere_review == "combined" and level.view_mode == "gameplay" else 0.0
	var hour: float = review.hour
	var active := strength * smoothstep(4.5, 5.5, hour) * (1.0 - smoothstep(17.5, 20.0, hour))
	if active <= 0.0 or level.showcase.is_day_anchor() or not regional_sky_available() or not is_active():
		_set_regional_sky_state(Vector2.ZERO)
		return
	var phase := minf(hour, 24.0 - hour)
	var ratio: Vector3 = level.showcase.sky_response.sample(hour)
	if minf(ratio.x, minf(ratio.y, ratio.z)) <= 0.0:
		_set_regional_sky_state(Vector2.ZERO)
		return
	if regional_sky_texture == null:
		regional_sky_texture = _regional_sky.load_texture()
		if regional_sky_texture == null:
			_day_sky_ready = false
			_set_regional_sky_state(Vector2.ZERO)
			return
	var i := 0
	while i < SKY_HOURS.size() - 2 and phase > SKY_HOURS[i + 1]:
		i += 1
	var weight := smoothstep(SKY_HOURS[i], SKY_HOURS[i + 1], phase)
	var sample := Vector4((i + weight + 0.5) / float(_regional_sky.extent.z), 1.0 / ratio.x, 1.0 / ratio.y, 1.0 / ratio.z)
	_set_regional_sky_state(Vector2(active, _regional_sky.terrain_receivers), sample)

func _set_regional_sky_state(state: Vector2, sample := Vector4.ZERO) -> void:
	if state == regional_sky_state and sample == regional_sky_phase:
		return
	regional_sky_state = state
	regional_sky_phase = sample
	_bind_sky_receivers()

func night_sky_available() -> bool:
	return _night_sky_ready and level.showcase.sky_response.available()

func day_bounce_available() -> bool:
	return _day_bounce_ready

func set_day_bounce_layout(layout_sha256: String, casters_current: Callable) -> void:
	_day_bounce_layout_sha256 = layout_sha256
	_day_bounce_casters_current = casters_current
	_matched_day_bounce_failed = false

func _load_day_bounce() -> void:
	var use_matched := not _matched_day_bounce_failed and _day_bounce_casters_current.is_valid() \
		and _regional_sky.supports_matched_sun_bounce(_day_bounce_layout_sha256) \
		and bool(_day_bounce_casters_current.call())
	if day_bounce_texture != null and matched_day_bounce_active == use_matched:
		return
	if use_matched:
		var corrected := _regional_sky.load_matched_sun_bounce_texture(_day_bounce_layout_sha256)
		if corrected != null:
			day_bounce_texture = corrected
			matched_day_bounce_active = true
			return
		_matched_day_bounce_failed = true
		if day_bounce_texture != null and not matched_day_bounce_active:
			return
	day_bounce_texture = _regional_sky.load_sun_bounce_texture()
	matched_day_bounce_active = false
	_day_bounce_ready = day_bounce_texture != null

func stone_diffuse_available() -> bool:
	return _stone_diffuse_ready

func stone_twilight_available() -> bool:
	return _stone_twilight_ready

func _refresh_stone_diffuse() -> void:
	var review = level.showcase
	var strength := 0.0
	if stone_diffuse_available() and is_active() and review.forest_active() \
			and not review._balanced_preview and review.atmosphere_review == "combined" \
			and level.view_mode == "gameplay" and level.look.terrain_review == "combined":
		# Both controls address the same irradiance term. Keep the stronger setting.
		strength = maxf(review._lighting_scale(&"stone_diffuse_contrast"), review.stone_day_face_fill_weight())
		if strength > 0.0 and stone_diffuse_texture == null:
			stone_diffuse_texture = _regional_sky.load_stone_diffuse_texture()
			if stone_diffuse_texture == null:
				_stone_diffuse_ready = false
				strength = 0.0
	var twilight := 0.0
	var chroma := 0.0
	if is_active() and level.look.terrain_review == "combined" \
			and review.forest_spatial_sky_context() and review.atmosphere_review == "combined" \
			and not review._balanced_preview and level.view_mode == "gameplay" \
			and not review.phase_air.evening_anchors.is_empty():
		var hour: float = review.hour
		var phase := smoothstep(17.0, 18.25, hour) * (1.0 - smoothstep(18.5, 19.5, hour))
		chroma = phase * review._lighting_scale(&"stone_dusk_sky_chroma")
		twilight = phase * review._lighting_scale(&"stone_twilight_sky") if stone_twilight_available() else 0.
		if twilight > 0.0 and stone_twilight_texture == null:
			stone_twilight_texture = _regional_sky.load_stone_twilight_sky()
			if stone_twilight_texture == null:
				_stone_twilight_ready = false
				twilight = 0.0
	if strength != stone_diffuse_strength or twilight != stone_twilight_strength or chroma != stone_dusk_sky_chroma:
		stone_diffuse_strength = strength
		stone_twilight_strength = twilight
		stone_dusk_sky_chroma = chroma
		_bind_stone_diffuse_receivers()

func _bind_stone_diffuse_receivers() -> void:
	# This gain can change every frame during the day/night transition.
	# Leave the rest of terrain transport and the grass bindings alone.
	var materials := {}
	for row in level.look.terrain_materials:
		materials[row[3]] = true
	for chunk in level.geometry._cutaway_chunks:
		for material: ShaderMaterial in chunk.materials:
			materials[material] = true
	for material: ShaderMaterial in materials:
		if material.get_shader_parameter("ground_grade") != 3:
			continue
		material.set_shader_parameter("stone_diffuse_strength", stone_diffuse_strength)
		material.set_shader_parameter("stone_twilight_strength", stone_twilight_strength)
		material.set_shader_parameter("stone_dusk_sky_chroma", stone_dusk_sky_chroma)
		if stone_twilight_strength > 0.0 and material.get_shader_parameter("stone_twilight_field") != stone_twilight_texture:
			material.set_shader_parameter("stone_twilight_field", stone_twilight_texture)
		if stone_diffuse_strength > 0.0 and material.get_shader_parameter("stone_diffuse_field") != stone_diffuse_texture:
			material.set_shader_parameter("stone_diffuse_field", stone_diffuse_texture)

func _refresh_day_bounce() -> void:
	var review = level.showcase
	var previous_texture := day_bounce_texture
	var key := Vector4.ZERO
	var hour: float = review.hour
	var strength: float = review._lighting_scale(&"daylight_bounce")
	if strength > 0.0 and day_bounce_available() and _last_key.is_zero_approx() \
			and (hour < 11.5 or hour > 12.5) and review.forest_active() \
			and not review._balanced_preview and review.atmosphere_review == "combined" \
			and level.view_mode == "gameplay" and level.look._ground_bounce_requested \
			and review._source_terrain_toggle != null and review._source_terrain_toggle.button_pressed \
			and is_active():
		var sun: DirectionalLight3D = level.get_node("Sun")
		var direction := sun.global_basis.z.normalized()
		var afternoon = review.afternoon_lighting
		var sample: Vector2 = afternoon.terrain_sample(hour, direction) if afternoon.active \
			else _regional_sky.sun_bounce_sample(hour, direction)
		if sample.y > 0.0 and sun.is_visible_in_tree() and sun.shadow_enabled and sun.light_energy > 0.0:
			if afternoon.active:
				day_bounce_texture = afternoon.terrain_texture
				matched_day_bounce_active = true
			else:
				if day_bounce_texture == afternoon.terrain_texture:
					day_bounce_texture = null
				_load_day_bounce()
			if day_bounce_texture != null:
				var c := sun.light_color.srgb_to_linear()
				var rgb := Vector3(c.r, c.g, c.b) * (sun.light_energy * sample.y * strength)
				key = Vector4(rgb.x, rgb.y, rgb.z, sample.x)
	if key == Vector4.ZERO and day_bounce_texture != null \
			and day_bounce_texture == review.afternoon_lighting.terrain_texture:
		day_bounce_texture = null
		matched_day_bounce_active = false
	var focus: float = review.stone_bounce_focus_weight() if key != Vector4.ZERO else 0.
	var limit: float = review.stone_bounce_limit_weight() if focus > 0. else 0.
	if key != day_bounce_key or focus != stone_bounce_focus or limit != stone_bounce_limit or previous_texture != day_bounce_texture:
		day_bounce_key = key
		stone_bounce_focus = focus
		stone_bounce_limit = limit
		_bind_sky_receivers()

func _refresh_night_sky() -> void:
	var review = level.showcase
	var state := Vector2.ZERO
	var moon: float = review.moonlight_weight(review.hour)
	if moon > 0.0 and not review._balanced_preview and review.atmosphere_review == "combined" \
			and review.forest_active() and is_active() and night_sky_available() \
			and review._source_terrain_toggle != null and review._source_terrain_toggle.button_pressed:
		state = Vector2(review._lighting_scale(&"night_spatial_sky"), review._lighting_scale(&"night_stone_fill_balance")) * moon
		if state.x > 0.0 and night_sky_texture == null:
			night_sky_texture = _regional_sky.load_night_texture()
			if night_sky_texture == null:
				_night_sky_ready = false
				state = Vector2.ZERO
	var top_cool: float = review._lighting_scale(&"night_stone_top_cool") if state.y > 0.0 else 0.0
	if state != night_sky_state or top_cool != night_stone_top_cool:
		night_sky_state = state
		night_stone_top_cool = top_cool
		_bind_sky_receivers()

func _bind_sky_receivers() -> void:
	var materials := {}
	for row in level.look.terrain_materials:
		materials[row[3]] = true
	for chunk in level.geometry._cutaway_chunks:
		for material in chunk.materials:
			materials[material] = true
	for material: ShaderMaterial in materials:
		material.set_shader_parameter("night_stone_top_cool", night_stone_top_cool)
		bind_regional_sky(material)
	var plants = level.showcase.plants
	if plants != null and plants.grass_light != null:
		plants.grass_light.bind_regional_sky(self)

func bind_regional_sky(material: ShaderMaterial) -> void:
	material.set_shader_parameter("day_bounce_key", day_bounce_key)
	if material.get_shader_parameter("ground_grade") == 3:
		material.set_shader_parameter("stone_bounce_focus", stone_bounce_focus)
		material.set_shader_parameter("stone_bounce_limit", stone_bounce_limit)
	if day_bounce_key != Vector4.ZERO and material.get_shader_parameter("day_bounce_field") != day_bounce_texture:
		material.set_shader_parameter("day_bounce_field", day_bounce_texture)
		material.set_shader_parameter("day_bounce_roots", Vector4(
			_regional_sky.grass_origin.x, _regional_sky.grass_origin.y, _regional_sky.grass_extent.x, _regional_sky.grass_extent.y))
		material.set_shader_parameter("day_bounce_grass_start", _regional_sky.terrain_receivers)
	material.set_shader_parameter("night_sky_state", night_sky_state)
	if night_sky_state.x > 0.0 and material.get_shader_parameter("night_sky_field") != night_sky_texture:
		material.set_shader_parameter("night_sky_field", night_sky_texture)
		material.set_shader_parameter("night_sky_roots", Vector4(
			_regional_sky.grass_origin.x, _regional_sky.grass_origin.y, _regional_sky.grass_extent.x, _regional_sky.grass_extent.y))
		material.set_shader_parameter("night_sky_grass_start", _regional_sky.terrain_receivers)
	material.set_shader_parameter("regional_sky_state", regional_sky_state)
	if regional_sky_state.x <= 0.0:
		return
	material.set_shader_parameter("regional_sky_phase", regional_sky_phase)
	if material.get_shader_parameter("regional_sky_field") != regional_sky_texture:
		material.set_shader_parameter("regional_sky_field", regional_sky_texture)
		material.set_shader_parameter("regional_sky_bounds", _regional_sky.bounds())
		material.set_shader_parameter("regional_sky_roots", Vector4(
			_regional_sky.grass_origin.x, _regional_sky.grass_origin.y, _regional_sky.grass_extent.x, _regional_sky.grass_extent.y))
func available()->bool:
	if _transforms_dirty:
		_transforms_dirty=false;_transforms_valid=true
		for chunk:Node3D in _world_transforms:
			if not is_instance_valid(chunk) or not chunk.global_transform.is_equal_approx(_world_transforms[chunk]):_transforms_valid=false;break
	if not _transforms_valid:return false
	if not installed or not level.ambient.is_active() or level.look.stage!=2:return false
	if ProjectSettings.get_setting_with_override("rendering/shading/overrides/force_vertex_shading") or ProjectSettings.get_setting("rendering/lights_and_shadows/use_physical_light_units",false):return false
	if _portable_encoding:
		return not level.terrain_sky.is_active() and level.view_mode == "gameplay" \
			and level.biome_controller != null and level.biome_controller.terrain_irradiance_gain() > 0.
	if level.terrain_sky.enabled or not level.look.direct_clouds_active() or not level.look.day_finish_active() or not level.look.day_composition_active():return false
	var forest_sky:bool=level.showcase.forest_spatial_sky_context()
	if level.showcase.private_primary and not level.showcase.is_day_anchor() and not forest_sky:return false
	var sun:DirectionalLight3D=level.get_node("Sun");var d:Array=cache.get_meta("sun_direction",[])
	if not is_finite(sun.light_energy) or sun.light_energy<0.:return false
	for v in [sun.light_color.r,sun.light_color.g,sun.light_color.b]:
		if not is_finite(v) or v<0.:return false
	if d.size()!=3 or not sun.is_visible_in_tree() or not sun.shadow_enabled:return false
	if sun.global_basis.z.normalized().dot(Vector3(d[0],d[1],d[2]))<cos(deg_to_rad(.1)) and not forest_sky:return false
	var env:Environment=level.get_node("WorldEnvironment").environment;var color:Array=cache.get_meta("ambient_srgb",[])
	if color.size()!=3:return false
	var source:=Color(color[0],color[1],color[2])
	var matches:bool=env.ambient_light_color.is_equal_approx(source) or level.showcase.terrain_ambient_matches(env.ambient_light_color,source)
	return matches and is_finite(env.ambient_light_energy) and env.ambient_light_energy>=0.
func is_active()->bool:return available() and level.look.terrain_review in ["lighting","combined"]

func uses_portable_encoding() -> bool:
	return installed and _portable_encoding

func refresh()->void:
	var active:=is_active()
	if active!=_applied:
		_applied=active;level.look._refresh_ground_bounce()
	bind(active and _portable_encoding and _portable_last.w < 0.)
	if not active and _portable_encoding:
		_portable_last.w = -1.

func ambient_scale(env:Environment)->float:
	return env.ambient_light_energy/float(cache.get_meta("ambient_energy"))

func ambient_tint(env:Environment)->Vector3:
	var original:Array=cache.get_meta("ambient_srgb")
	var source:=Color(original[0],original[1],original[2]).srgb_to_linear()
	var now:=env.ambient_light_color.srgb_to_linear()
	return Vector3(now.r/source.r,now.g/source.g,now.b/source.b)

func bind(force:bool=false)->void:
	if not is_active():return
	if _portable_encoding:
		_bind_portable(force)
		return
	var sun: DirectionalLight3D = level.get_node("Sun")
	var key := Vector3.ZERO
	if level.look._ground_bounce_requested:
		var direction: Array = cache.get_meta("sun_direction")
		var baked_direction := Vector3(direction[0], direction[1], direction[2])
		var current_direction := sun.global_basis.z.normalized()
		var weight := 0.
		if level.showcase.forest_spatial_sky_context():
			weight = RenderSettings.noon_bounce_weight(current_direction, baked_direction)
		elif current_direction.dot(baked_direction) >= cos(deg_to_rad(.1)):
			weight = 1.
		var color := sun.light_color.srgb_to_linear()
		key = Vector3(color.r, color.g, color.b) * (sun.light_energy * weight)
	var env:Environment=level.get_node("WorldEnvironment").environment
	var scale := ambient_scale(env) * float(level.showcase.twilight_ground_ambient_scale())
	scale *= level.showcase.surface_sky_scale()
	var tint:=ambient_tint(env)
	var turf_color: Vector3 = level.showcase.turf_ambient_color()
	var stone_softness: float = level.showcase.night_stone_blue_softness()
	var dawn_stone_color: float = level.showcase.dawn_stone_sky_color()
	var stone_day_sky: float = level.showcase.stone_day_sky_weight()
	var stone_wall_sky := Vector2(level.showcase.stone_wall_sky_weight(), level.showcase.stone_wall_sky_balance_weight())
	var stone_top_sky: Vector2 = level.showcase.stone_top_sky_gain()
	var response:bool=level.look.terrain_visibility_response
	var dielectric:bool=level.look.terrain_dielectric_response and level.look.terrain_review=="combined"
	var transport_unchanged: bool = (key == _last_key and scale == _last_scale and tint == _last_tint
			and turf_color == _last_turf_color and stone_softness == _last_stone_softness
			and dawn_stone_color == _last_dawn_stone_color and stone_day_sky == _last_stone_day_sky
			and response == _last_response and dielectric == _last_dielectric)
	var wall_sky_changed := force or stone_wall_sky != _last_stone_wall_sky
	var top_sky_changed := force or stone_top_sky != _last_stone_top_sky
	if not force and transport_unchanged and not wall_sky_changed and not top_sky_changed:
		return
	_last_key=key;_last_scale=scale;_last_tint=tint;_last_response=response
	_last_dielectric=dielectric
	_last_turf_color = turf_color
	_last_stone_softness = stone_softness
	_last_dawn_stone_color = dawn_stone_color
	_last_stone_day_sky = stone_day_sky
	_last_stone_wall_sky = stone_wall_sky
	_last_stone_top_sky = stone_top_sky
	for m:ShaderMaterial in _receiver_materials():
		if (wall_sky_changed or top_sky_changed) and m.get_shader_parameter("ground_grade") == 3:
			if wall_sky_changed:
				m.set_shader_parameter("stone_wall_sky", stone_wall_sky.x)
				m.set_shader_parameter("stone_wall_sky_balance", stone_wall_sky.y)
			if top_sky_changed:
				m.set_shader_parameter("stone_top_sky_gain", stone_top_sky)
		if not force and transport_unchanged:
			continue
		m.set_shader_parameter("terrain_key_radiance",key);m.set_shader_parameter("terrain_ambient_scale",scale);m.set_shader_parameter("terrain_ambient_tint",tint)
		m.set_shader_parameter("terrain_colored_visibility",response)
		m.set_shader_parameter("turf_ambient_color", turf_color)
		m.set_shader_parameter("night_stone_blue_softness", stone_softness)
		m.set_shader_parameter("dawn_stone_sky_color", dawn_stone_color)
		m.set_shader_parameter("stone_day_sky", stone_day_sky)
		var compatible:bool=dielectric and is_zero_approx(float(m.get_shader_parameter("native_metallic")))
		m.set_shader_parameter("terrain_dielectric_response",compatible);m.set_shader_parameter("terrain_rough_reflection",compatible);m.set_shader_parameter("terrain_env_brdf",BRDF)

func _receiver_materials() -> Dictionary:
	var materials := {}
	for row in level.look.terrain_materials:
		materials[row[3]] = true
	for chunk in level.geometry._cutaway_chunks:
		for material in chunk.materials:
			materials[material] = true
	return materials

func _bind_portable(force: bool) -> void:
	var env: Environment = level.get_node("WorldEnvironment").environment
	var color := env.ambient_light_color.srgb_to_linear()
	var ambient := Vector3(color.r, color.g, color.b) * env.ambient_light_energy
	var gain: float = level.biome_controller.terrain_irradiance_gain()
	var state := Vector4(ambient.x, ambient.y, ambient.z, gain)
	var axis: Vector2 = level.biome_controller.terrain_wall_sky_axis()
	if not force and state == _portable_last and axis == _portable_wall_sky_axis:
		return
	var axis_changed := force or axis != _portable_wall_sky_axis
	_portable_last = state
	_portable_wall_sky_axis = axis
	for material: ShaderMaterial in _receiver_materials():
		material.set_shader_parameter(&"portable_terrain_sky_state", state)
		if axis_changed and material.get_shader_parameter(&"ground_grade") == 3:
			material.set_shader_parameter(&"portable_wall_sky_axis", axis)
	for material: ShaderMaterial in portable_plant_sky.materials:
		material.set_shader_parameter(&"portable_plant_sky_gain", gain)
func _process(_delta:float)->void:
	refresh()
	_refresh_regional_sky()
	_refresh_night_sky()
	_refresh_day_bounce()
	_refresh_stone_diffuse()
