extends Node
## WorldMap-only look. Source textures, GLBs, shared environments and actors stay intact.
const PRESET=preload("res://assets/graphics/meadow_daylight_v5/preset.tres")
const DIRECT_ACTOR_SHADER=preload("res://materials/world_map_actor_direct.gdshader")
const ACTOR_SKY_SHADER=preload("res://materials/world_map_actor_sky.gdshader")
const PLAYER_MATERIAL=preload("res://scripts/world_map_player_material.gd")
const TERRAIN_MATERIAL=preload("res://scripts/world_map_terrain_material.gd")
const SURFACE_RECIPE = preload("res://materials/world_map_surface_v5.gdshaderinc")
var terrain_review:="combined"
var terrain_visibility_response:=true
var terrain_dielectric_response:=true
const GROUND_RADIANCE=preload("res://assets/graphics/world_map_ground_bounce_v001/normalized_ground.res")
const CANOPY=preload("res://scripts/world_map_canopy.gd")
const LOCAL_EXPOSURE = preload("res://scripts/world_map_bloom_source.gd")
const LEAF_SAMPLING_TEXTURE = preload("res://assets/graphics/meadow_daylight_v5/leaf_sampling.res")
const DAY_PALETTE := {
	"ambient_light_color": Color(0.43, 0.67, 0.90),
	"ambient_light_energy": 0.39,
	"adjustment_enabled": true,
	"adjustment_color_correction": preload("res://assets/graphics/meadow_daylight_v5/day_palette.res"),
}
const BALANCED_DAY_PALETTE := {
	"ambient_light_color": Color(0.55, 0.71, 0.83),
	"ambient_light_energy": 0.36,
	"adjustment_enabled": true,
	"adjustment_color_correction": preload("res://assets/graphics/meadow_daylight_v5/day_balanced.res"),
}
enum DayPalette { NONE, ORIGINAL, BALANCED }
const MOTION=preload("res://scripts/grassland_motion.gd")
const REVIEW_SHADOW_BLUR := 1.08
const BALANCED_SHADOW_BLUR := 1.24
const REVIEW_SHADOW_NORMAL_BIAS := 0.76
const ATMOSPHERE_FOG := {
	"fog_depth_begin": 25.8,
	"fog_depth_end": 43.0,
	"fog_depth_curve": 1.45,
	"fog_density": 0.26,
	"fog_light_color": Color(0.64, 0.72, 0.73),
	"fog_light_energy": 0.84,
}
const ATMOSPHERE_BACKDROP := Color(0.57, 0.68, 0.69)
const DAYLIGHT_POCKET_SUN_COLOR := Color(1., .963, .865)
const DAYLIGHT_POCKET_SUN_ENERGY := 1.72
const BASE_CLOUD_SHAPE:=Vector4(13.,.50,.73,.20)
const POCKET_CLOUD_SHAPE:=Vector4(1.35,.40,.65,.49)
const DEEPER_POCKET_CLOUD_SHAPE := Vector4(1.35,.39,.56,.72)
var level: Node3D
var _flat_lab := false
var motion=MOTION.new()
var wind_materials: Array[ShaderMaterial]=[]
var _ground_blended_grass: Array[ShaderMaterial] = []
var _grass_root_contact_ev := 0.
var _grass_blade_gain := Vector3.ONE
var _turf_pool := Vector4.ZERO
var _turf_pool_weight := 0.
var _turf_grid := PackedByteArray()
var _turf_columns := PackedInt32Array()
var _turf_header := Vector4.ZERO
var _turf_direct_lift := 0.
var _turf_materials: Array[ShaderMaterial] = []
var _trail_materials: Array[ShaderMaterial] = []
var _exposed_soil := false
var travelling_breeze := true
var oak_crown_wind := true
var segment_passage_height := true
var terrain_materials: Array[Array]=[]
var _roof_materials: Array[ShaderMaterial] = []
var _night_path_chroma := 0.0
var _source_path_chroma := 0.0
var _stone_twilight_color := 0.0
var _stone_detail_softness := 0.0
var _source_path_edge_filter := 0.0
var _source_grass_atlas_blend := 0.0
var _source_grass_top_atlas_blend := 0.0
var _source_ground_atlas_blend := Vector2.ZERO
var _terrain_outline := Vector2(0.0, 1.0)
var plant_meshes: Array[Array]=[]
var materials: Dictionary={}
var baseline_environment: Environment
var baseline_sun: Dictionary={}
var stage:=2
var previous_position:=Vector3.ZERO
var elapsed:=0.0
var active:=true
var saved_shadow_size:=1024
var saved_shadow_16bit:=true
var saved_shadow_quality:=1
var filtered_textures: Dictionary={}
var path_map: ImageTexture
var _terrace_relief: ImageTexture
var path_map_image: Image
var _planted_path_map_image: Image
var _path_map_vegetation_visible:=true
var path_map_origin:=Vector2.ZERO
var path_map_size:=Vector2.ZERO
var path_edge_cells:=0
var cloud_image: Image
var cloud_texture: ImageTexture
var actor_materials: Array[Array]=[]
var cloud_clock:=0.0
var _pockets_requested:=false
var _foliage_light_requested := false
var _crown_detail_requested := false
var _leaf_sampling_requested := false
var grove_reveal_coverage_requested := true
var _grove_coverage_applied := false
var _leaf_sampling_applied := false
var _leaf_source_textures: Dictionary[ShaderMaterial, Texture2D] = {}
var _leaf_player_lamp := Vector4.ZERO
var _leaf_opening := Vector4.ZERO
var _roof_focus := Vector4.ZERO
var _tree_opening := Vector4.ZERO
var _tree_leaves: Array[ShaderMaterial] = []
var _leaf_roofs: Array[ShaderMaterial] = []
var _tree_cue := 0.
var _tree_fill := 0.
var _gap_trees: Array[ShaderMaterial] = []
var _oak_root_beds_requested := false
var _oak_root_sites := PackedVector4Array()
var _atmosphere_requested := false
var _day_composition_previous: Dictionary = {}
var _day_finish_previous: Dictionary = {}
var _atmosphere_environment: Environment
var _atmosphere_previous: Dictionary = {}
var _exposure_requested := false
var _palette_requested := DayPalette.NONE
var _palette_applied := DayPalette.NONE
var _palette_environment: Environment
var _palette_previous: Dictionary = {}
var _exposure_effect: CompositorEffect
var _exposure_compositor: Compositor
var _previous_compositor: Compositor
var _exposure_camera: Camera3D
var _shadow_review_requested := false
var _canopy_requested := false
var _canopy_leaves: Array[Vector4] = []
var _canopy_profile: Dictionary = {}
var _canopy_shrubs: Dictionary = {}
var _canopy_grove: Dictionary = {}
var _canopy_has_oaks := false
var _direct_clouds_requested:=false
var _shader_variants: Dictionary[Shader,Dictionary]={}
var _review_shaders: Dictionary[ShaderMaterial,Shader]={}
var _direct_actor_materials: Array[ShaderMaterial]=[]
var _night_return := Vector3.ZERO
var _actor_sky_requested := false
var _actor_sky_shaders: Dictionary = {}
var player_material=PLAYER_MATERIAL.new()
var player_adapter_enabled:=true
var player_cloud_enabled:=true
var player_roughness_enabled:=true
var player_self_light_enabled:=true
var player_material_review:="combined"
var player_local_light_enabled:=true
var player_phase_material_enabled:=true
var player_reflection_enabled:=true
var player_skin_enabled:=true
var _player_effects_applied:=false
var _ground_bounce_requested := false
var _ground_bounce_applied := false
var _ground_bounce_layout_matches := false
var _terrain_sky_enabled := false
var _pockets_image: Image
var _pockets_texture: ImageTexture
var _cloud_shape:=BASE_CLOUD_SHAPE

func setup(map: Node3D) -> void:
	level=map
	process_physics_priority=3
	baseline_environment=level.get_node("WorldEnvironment").environment.duplicate()
	build_path_map()
	_ground_bounce_layout_matches = FileAccess.get_sha256(level.map_layout_path) == GROUND_RADIANCE.get_meta("source_runtime_sha256", "")
	build_cloud_field()
	_capture_shadow_settings()
	for property: String in PRESET.sun_settings:
		baseline_sun[property]=level.get_node("Sun").get(property)
	var caps: Array = level.geometry.roof_caps.values()
	for chunk: MeshInstance3D in level.geometry.terrain_chunks + caps:
		var kind := "roof_cap" if chunk in caps else "terrain"
		for index in chunk.mesh.get_surface_count():
			var native: Material=chunk.mesh.surface_get_material(index)
			terrain_materials.append([chunk.mesh,index,native,make_material(native,kind)])
	var copies: Dictionary={}
	for batch: MultiMeshInstance3D in level.geometry.vegetation_batches + level.geometry.accent_batches:
		var native: Mesh=batch.multimesh.mesh
		var kind: String=batch.get_meta("kind")
		if batch.has_meta("tree_canopy"):
			kind += "_tree"
		elif kind.begins_with("leaf") and not level.geometry.roof_regions.is_empty():
			# Keep unrelated vegetation in the opaque cutout path. Test the
			# original batch bounds once, just like undeformed roof membership.
			var bounds := (batch.global_transform * batch.get_aabb()).grow(.001)
			for region in level.geometry.roof_regions:
				if region != null and region.reveal_bounds().intersects(bounds):
					kind += "_roof"
					break
		var key: String=str(native.get_instance_id())+":"+kind
		if not copies.has(key):
			var review: Mesh=native.duplicate()
			for surface in review.get_surface_count():
				review.surface_set_material(surface,make_material(native.surface_get_material(surface),kind))
			copies[key]=review
		plant_meshes.append([batch.multimesh,native,copies[key]])
		# Bound all wind/player deformation so chunk culling cannot trim tips.
		batch.extra_cull_margin=.65 if kind=="tall_grass" else .3
	configure_path_materials()
	refresh_vegetation_ground_detail()
	_collect_actor_materials()
	previous_position=level.player.position
	set_stage(2)

func assign_plant_sky_materials(sampled_batches: Dictionary) -> Dictionary:
	var meshes: Dictionary[Mesh, Mesh] = {}
	var copies: Dictionary[ShaderMaterial, ShaderMaterial] = {}
	var receivers: Dictionary = {}
	for entry: Array in plant_meshes:
		var batch: MultiMesh = entry[0]
		if not sampled_batches.has(batch):
			continue
		var original: Mesh = entry[2]
		if not meshes.has(original):
			var mesh := original.duplicate() as Mesh
			for surface in mesh.get_surface_count():
				var material := original.surface_get_material(surface) as ShaderMaterial
				if not copies.has(material):
					var copy := material.duplicate() as ShaderMaterial
					copies[material] = copy
					_review_shaders[copy] = _review_shaders[material]
					materials["plant_sky:%d" % material.get_instance_id()] = copy
					wind_materials.append(copy)
					if _ground_blended_grass.has(material):
						_ground_blended_grass.append(copy)
					receivers[copy] = true
				mesh.surface_set_material(surface, copies[material])
			meshes[original] = mesh
		entry[2] = meshes[original]
		if stage != 0:
			batch.mesh = entry[2]
	return receivers

func setup_flat_lab(map: Node3D, ground: ShaderMaterial) -> void:
	level = map
	_flat_lab = true
	var mobile := atmosphere_review_available()
	level.get_node("WorldEnvironment").environment = PRESET.environment.duplicate()
	var sun: DirectionalLight3D = level.get_node("Sun")
	for property: String in PRESET.sun_settings:
		sun.set(property, PRESET.sun_settings[property])
	_shadow_review_requested = mobile
	_atmosphere_requested = mobile
	_direct_clouds_requested = foliage_light_available()
	if mobile:
		_day_finish_previous = {"palette": DayPalette.NONE}
		_palette_requested = DayPalette.BALANCED
	refresh_atmosphere()
	_refresh_day_palette()
	build_cloud_field()
	ground.shader = _review_variant(PRESET.ground_shader, direct_clouds_active(), false)
	ground.set_shader_parameter("clouds_enabled", true)
	ground.set_shader_parameter("ground_grade", 1)
	materials[&"grass_block"] = ground
	_collect_actor_materials()
	_capture_shadow_settings()
	_apply_directional_shadow_review(sun)
	_apply_daylight_pockets()
	_apply_actor_materials(direct_clouds_active(), false)
	set_local_exposure(mobile and level.showcase.private_primary)

func _collect_actor_materials() -> void:
	for node: Node in level.player.visual.find_children("*","MeshInstance3D",true,false):
		for index in node.mesh.get_surface_count():
			var native: Material=node.get_active_material(index)
			if native is BaseMaterial3D:
				actor_materials.append([node,index,node.get_surface_override_material(index),native.duplicate(),native.albedo_color])

const SurvivorMaterial = preload("res://scripts/world_map_survivor_material.gd")

func register_alternate_materials(meshes: Array[MeshInstance3D], character: String, skin_index: int) -> void:
	var response: Texture2D
	# Fill the original rows first so the adapters keep the same surface indices.
	if _direct_actor_materials.is_empty():
		_apply_player_materials(false, false)
	for mesh in meshes:
		if not mesh.visible:
			continue
		for index in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(index) as BaseMaterial3D
			if source == null:
				continue
			actor_materials.append([mesh, index, mesh.get_surface_override_material(index), source, source.albedo_color])
			var adapted: ShaderMaterial = player_material.create(mesh, source, source.albedo_color, true)
			if adapted != null and not character.is_empty():
				adapted.set_meta("survivor_index", skin_index)
				if source.roughness_texture != null:
					if response == null:
						response = SurvivorMaterial.build(character, source.roughness_texture)
					if response != null:
						adapted.set_shader_parameter("rough_map", response)
						adapted.set_shader_parameter("survivor_response", true)
				# Jade's mouth is a separate flat-color surface with no MRES.
				if response != null and (source.roughness_texture != null or source.resource_name == "JadeMouth"):
					adapted.set_meta("survivor_lamp_wrap", SurvivorMaterial.LAMP_WRAP.get(character, 0.))
					adapted.set_meta("survivor_sky_wrap", SurvivorMaterial.SKY_WRAP.get(character, 0.))
			_direct_actor_materials.append(adapted)
	_apply_review_shaders()

func _capture_shadow_settings() -> void:
	saved_shadow_size=int(ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/directional_shadow/size"))
	saved_shadow_16bit=bool(ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/directional_shadow/16_bits"))
	saved_shadow_quality=int(ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality"))

func make_material(native: BaseMaterial3D,kind: String) -> ShaderMaterial:
	var key: String=str(native.get_instance_id())+":"+kind
	if materials.has(key):return materials[key]
	var material:=ShaderMaterial.new()
	if kind == "roof_cap":
		_roof_materials.append(material)
		level.geometry.register_cliff_foliage(material)
		kind = "terrain"
	if kind=="terrain":
		material.shader=PRESET.ground_shader
		var name_lower:=native.resource_name.to_lower()
		var grade:=3 if "stone" in name_lower else (1 if "grass" in name_lower else 2)
		material.set_shader_parameter("ground_grade",grade)
		if grade == 1:
			_turf_materials.append(material)
			_bind_meadow(material)
			_bind_turf_pool(material)
			material.set_shader_parameter("portable_turf_direct_lift", _turf_direct_lift)
		elif _exposed_soil and level._uses_portable_biome() and native.resource_name == "DI_V3_dirt" and material not in _roof_materials:
			_trail_materials.append(material)
			_bind_meadow(material)
		material.set_shader_parameter("texture_contrast",.38 if grade!=3 else .42)
		material.set_shader_parameter("use_vertex_color",native.vertex_color_use_as_albedo)
	elif kind.begins_with("leaf"):
		material.shader=PRESET.leaves_shader
		_leaf_source_textures[material] = native.albedo_texture
		if kind.ends_with("_tree"):
			_tree_leaves.append(material)
			# Only this source has a verified matching filtered atlas.
			if native.albedo_texture != null and native.albedo_texture.resource_path.begins_with("res://assets/environment/world_map_v1/leaf_a.glb::"):
				_gap_trees.append(material)
		elif kind.ends_with("_roof"):
			_leaf_roofs.append(material)
			# Let the floor behind a partially open leaf render before it
			# writes depth. The depth test still rejects leaves behind walls.
			material.render_priority = 1
		material.set_shader_parameter("wind_strength",1.5)
		wind_materials.append(material)
	else:
		material.shader=PRESET.plants_shader
		material.set_shader_parameter("plant_kind",0 if kind=="short_grass" else (2 if kind=="tall_grass" else 1))
		material.set_shader_parameter("wind_strength",1.5 if kind=="tall_grass" else 2.0)
		wind_materials.append(material)
	if kind != "terrain":
		material.set_shader_parameter("travelling_breeze", travelling_breeze)
		material.set_shader_parameter("segment_passage_height", segment_passage_height)
	material.set_shader_parameter("atlas",native.albedo_texture)
	if kind=="terrain" and native.albedo_texture!=null:
		var texture_key:=native.albedo_texture.get_instance_id()
		if not filtered_textures.has(texture_key):
			var image: Image=native.albedo_texture.get_image().duplicate()
			if image.is_compressed():image.decompress()
			image.generate_mipmaps()
			filtered_textures[texture_key]=ImageTexture.create_from_image(image)
		material.set_shader_parameter("atlas",filtered_textures[texture_key])
		material.set_shader_parameter("smooth_atlas",filtered_textures[texture_key])
		material.set_shader_parameter("smooth_sampling",true)
	material.set_shader_parameter("use_albedo_texture",native.albedo_texture!=null)
	material.set_shader_parameter("albedo_tint",native.albedo_color)
	material.set_shader_parameter("cloud_field",cloud_texture)
	material.set_shader_parameter("clouds_enabled",true)
	_review_shaders[material]=material.shader
	materials[key]=material
	return material

func build_path_map() -> void:
	_terrace_relief = null
	var bounds: Dictionary=level.runtime.source_bounds
	path_map_origin=Vector2(bounds.min[0]+level.runtime.offset[0],bounds.min[2]+level.runtime.offset[2])
	path_map_size=Vector2(bounds.max[0]-bounds.min[0]+1,bounds.max[2]-bounds.min[2]+1)
	_exposed_soil = false
	path_map_image=Image.create(int(path_map_size.x),int(path_map_size.y),false,Image.FORMAT_RGBAF)
	var tops: Dictionary={}
	var offset: Array = level.runtime.offset
	for cell: Array in level.runtime.cells:
		var entry: Dictionary=level.runtime.palette[cell[3]]
		if entry.category=="leaf":
			_canopy_leaves.append(Vector4(cell[0] + offset[0], cell[2] + offset[2],
				cell[1] + entry.base_y_offset + offset[1], entry.height))
		if entry.category!="terrain":continue
		var key:=Vector2i(cell[0],cell[2])
		var height: float=cell[1]+entry.base_y_offset+entry.height+level.runtime.offset[1]
		if tops.has(key) and tops[key].y>=height:continue
		var kind:=1 if str(entry.kind).begins_with("grass_") else (2 if str(entry.kind).begins_with("dirt_") else 0)
		tops[key]=Vector2(kind,height)
	var directions: Array[Vector2i]=[Vector2i(-1,-1),Vector2i(0,-1),Vector2i(1,-1),Vector2i(-1,0),Vector2i(1,0),Vector2i(-1,1),Vector2i(0,1),Vector2i(1,1)]
	var plant_contacts: Dictionary={}
	for cell: Array in level.runtime.cells:
		var entry: Dictionary=level.runtime.palette[cell[3]]
		if entry.category!="plant":continue
		var key:=Vector2i(cell[0],cell[2])
		if tops.has(key) and is_equal_approx(tops[key].y,float(cell[1])+float(level.runtime.offset[1])):
			plant_contacts[key]=2 if entry.kind=="short_grass" else (4 if entry.kind=="tall_grass" else 3)
	for key: Vector2i in tops:
		var value: Vector2=tops[key]
		if value.x == 2.: _exposed_soil = true
		var mask:=0
		if value.x>0:
			for index in directions.size():
				var other: Vector2=tops.get(key+directions[index],Vector2.ZERO)
				if other.x>0 and other.x!=value.x and is_equal_approx(other.y,value.y):mask|=1<<index
		if mask!=0:path_edge_cells+=1
		path_map_image.set_pixel(key.x-bounds.min[0],key.y-bounds.min[2],Color(mask,value.y,value.x,float(plant_contacts.get(key,1))))
	_stamp_oak_root_sites()
	_planted_path_map_image=path_map_image.duplicate()
	path_map=ImageTexture.create_from_image(path_map_image)


func refine_near_wall_coverage(coverage: Texture2D, amount: float) -> Texture2D:
	if path_map_image == null or not is_finite(amount) or amount <= 0.:
		return coverage
	var image := coverage.get_image()
	var size := path_map_image.get_size()
	if image == null or image.get_format() != Image.FORMAT_R8 or image.get_size() != size:
		return coverage
	var codes := image.get_data()
	var bounds := Rect2i(Vector2i.ZERO, size)
	const NEIGHBORS := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN,
		Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]
	for z in size.y:
		for x in size.x:
			var index := z * size.x + x
			if codes[index] <= 3:
				continue
			var cell := path_map_image.get_pixel(x, z)
			if cell.b != 1. or cell.a <= .5:
				continue
			var edge := 0.
			var rise := 0.
			for offset: Vector2i in NEIGHBORS:
				var tile := Vector2i(x, z) + offset
				if not bounds.has_point(tile):
					continue
				var neighbor := path_map_image.get_pixelv(tile)
				if neighbor.a <= .5:
					continue
				var step := neighbor.g - cell.g
				rise = maxf(rise, step)
				if neighbor.b == 0. and absf(step) < .02:
					edge = maxf(edge, 1. if offset.x == 0 or offset.y == 0 else .55)
			if edge <= 0. or rise >= 3.:
				continue
			# Favor a shared horizontal surface. Keep the strongest occlusion below tall walls.
			var relief := 1. - (.18 * clampf(rise, 0., 1.) + .52 * clampf(rise - 1., 0., 1.) + .30 * clampf(rise - 2., 0., 1.))
			var adjacency := roundf(edge * relief * 255.) / 255.
			var weight := smoothstep(.015, .29, float(codes[index]) / 255.) * (1. - clampf(amount, 0., 1.) * adjacency)
			# Encode the adjusted weight back into the original R8 coverage consumed by the shader.
			var inverse := .5 - sin(asin(clampf(1. - 2. * weight, -1., 1.)) / 3.)
			codes[index] = mini(codes[index], roundi((.015 + .275 * inverse) * 255.))
	if codes == image.get_data():
		return coverage
	return ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_R8, codes))


func feather_near_wall_coverage(coverage: Texture2D) -> Texture2D:
	if path_map_image == null:
		return coverage
	var image := coverage.get_image()
	var size := path_map_image.get_size()
	if image == null or image.get_format() != Image.FORMAT_R8 or image.get_size() != size:
		return coverage
	var coverage_codes := image.get_data()
	var encoded := PackedByteArray()
	encoded.resize(coverage_codes.size() * 2)
	for index in coverage_codes.size():
		encoded[index * 2] = coverage_codes[index]
	# Reciprocal bits identify horizontal edges across which the receiver remains turf at the same height.
	for z in size.y:
		for x in size.x:
			var cell := path_map_image.get_pixel(x, z)
			if cell.b != 1. or cell.a <= .5:
				continue
			var index := z * size.x + x
			if x + 1 < size.x:
				var east := path_map_image.get_pixel(x + 1, z)
				if east.b == 1. and east.a > .5 and absf(east.g - cell.g) < .02 and coverage_codes[index] != coverage_codes[index + 1]:
					encoded[index * 2 + 1] |= 2
					encoded[(index + 1) * 2 + 1] |= 1
			if z + 1 < size.y:
				var south := path_map_image.get_pixel(x, z + 1)
				if south.b == 1. and south.a > .5 and absf(south.g - cell.g) < .02 and coverage_codes[index] != coverage_codes[index + size.x]:
					encoded[index * 2 + 1] |= 8
					encoded[(index + size.x) * 2 + 1] |= 4
	return ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RG8, encoded))


func get_terrace_relief() -> ImageTexture:
	if _terrace_relief != null or path_map_image == null:
		return _terrace_relief
	var size := path_map_image.get_size()
	var height := PackedVector2Array()
	height.resize(size.x * size.y)
	for z in size.y:
		for x in size.x:
			var cell := path_map_image.get_pixel(x, z)
			if cell.a > 0.:
				height[z * size.x + x] = Vector2(cell.g, 1.)
	var local_mean := _blur_terrace_heights(_blur_terrace_heights(height, size, Vector2i.RIGHT), size, Vector2i.DOWN)
	var codes := PackedByteArray()
	codes.resize(height.size())
	codes.fill(128)
	for i in height.size():
		var covered := local_mean[i].y
		if height[i].y > 0. and covered >= .70:
			var relief := clampf(height[i].x - local_mean[i].x / covered, -.75, .75)
			codes[i] = 128 + roundi(relief * (127. / .75))
	_terrace_relief = ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_R8, codes))
	return _terrace_relief

func _blur_terrace_heights(source: PackedVector2Array, size: Vector2i, axis: Vector2i) -> PackedVector2Array:
	# One channel accumulates height and the other accounts for absent map cells.
	const WEIGHTS := [.025218872585, .099418154599, .226417356486, .297891232661,
		.226417356486, .099418154599, .025218872585]
	var filtered := PackedVector2Array()
	filtered.resize(source.size())
	var bounds := Rect2i(Vector2i.ZERO, size)
	for z in size.y:
		for x in size.x:
			var weighted := Vector2.ZERO
			for sample in WEIGHTS.size():
				var tile := Vector2i(x, z) + axis * (sample - 3)
				if bounds.has_point(tile):
					weighted += source[tile.y * size.x + tile.x] * WEIGHTS[sample]
			filtered[z * size.x + x] = weighted
	return filtered

func refresh_vegetation_ground_detail() -> void:
	var enabled:bool=level.get("vegetation_visible")!=false
	if enabled==_path_map_vegetation_visible:return
	_path_map_vegetation_visible=enabled
	path_map_image=_planted_path_map_image.duplicate()
	if not enabled:
		for y in path_map_image.get_height():
			for x in path_map_image.get_width():
				var data:=path_map_image.get_pixel(x,y)
				data.a=minf(data.a,1.) # Preserve terrain coverage, remove plant roots.
				data.r=float(int(round(data.r))&255) # Keep path edges, remove oak IDs.
				path_map_image.set_pixel(x,y,data)
	path_map.update(path_map_image)

func _stamp_oak_root_sites() -> void:
	_oak_root_sites.resize(16)
	_oak_root_sites.fill(Vector4.ZERO)
	if level.grove == null or level.grove.source_oaks: return
	var map_min := Vector2i(path_map_origin)
	var bounds := Rect2i(Vector2i.ZERO, path_map_image.get_size())
	for index in mini(level.grove.get_child_count(), _oak_root_sites.size()):
		var tree: Node3D = level.grove.get_child(index)
		var transform := tree.global_transform
		var centre := Vector2(transform.origin.x, transform.origin.z)
		var scale_squared := transform.basis.x.length_squared()
		if scale_squared <= 0.000001: continue
		_oak_root_sites[index] = Vector4(centre.x, centre.y,
			transform.basis.x.x / scale_squared, transform.basis.z.x / scale_squared)
		var reach := 1.45 * sqrt(scale_squared)
		var first := Vector2i((centre - Vector2.ONE * reach).floor()) - map_min
		var last := Vector2i((centre + Vector2.ONE * reach).floor()) - map_min
		for y in range(maxi(0, first.y), mini(bounds.end.y - 1, last.y) + 1):
			for x in range(maxi(0, first.x), mini(bounds.end.x - 1, last.x) + 1):
				var data := path_map_image.get_pixel(x, y)
				if data.b != 1.0 or absf(data.g - transform.origin.y) > 0.02: continue
				var corner := Vector2(map_min + Vector2i(x, y))
				if centre.distance_squared_to(centre.clamp(corner, corner + Vector2.ONE)) > reach * reach: continue
				var previous_id := int(round(data.r)) >> 8
				if previous_id > 0:
					var previous_site := _oak_root_sites[previous_id - 1]
					var sample_point := corner + Vector2.ONE * 0.5
					if sample_point.distance_squared_to(centre) >= sample_point.distance_squared_to(Vector2(previous_site.x, previous_site.y)): continue
				# Retain all eight path-edge bits. Upper bits identify this root.
				data.r = float((int(round(data.r)) & 255) | ((index + 1) << 8))
				path_map_image.set_pixel(x, y, data)

func oak_root_beds_active() -> bool:
	return stage == 2 and _oak_root_beds_requested and level.grove != null and level.grove.visible and not level.grove.source_oaks

func toggle_oak_root_beds() -> void:
	_oak_root_beds_requested = not _oak_root_beds_requested
	refresh_oak_root_beds()

func refresh_oak_root_beds() -> void:
	for material: ShaderMaterial in _review_shaders:
		if _review_shaders[material] not in [PRESET.ground_shader, PRESET.plants_shader]: continue
		material.set_shader_parameter("oak_root_sites", _oak_root_sites)
		material.set_shader_parameter("oak_root_beds", 0.85 if oak_root_beds_active() else 0.0)
	level.geometry.reset_cutaway_materials()
	level.refresh_terrain_cutaway(level.player.global_position)

func configure_path_materials() -> void:
	var grass: Texture2D
	var dirt: Texture2D
	for item: Array in terrain_materials:
		var native: Material=item[2]
		if native.resource_name=="DI_V3_grass_top_0":grass=item[3].get_shader_parameter("atlas")
		if native.resource_name=="DI_V3_dirt":dirt=item[3].get_shader_parameter("atlas")
	for item: Array in terrain_materials:
		var material: ShaderMaterial=item[3]
		material.set_shader_parameter("path_blending",grass!=null and dirt!=null)
		material.set_shader_parameter("path_surface_map",path_map)
		material.set_shader_parameter("path_map_origin",path_map_origin)
		material.set_shader_parameter("path_map_size",path_map_size)
		material.set_shader_parameter("path_grass_atlas",grass)
		material.set_shader_parameter("path_dirt_atlas",dirt)
	# Short/tall grass adopt the ground palette; flower colors stay unchanged.
	_ground_blended_grass.clear()
	var has_ground_palette := grass != null and dirt != null
	for material: ShaderMaterial in wind_materials:
		if _review_shaders.get(material) != PRESET.plants_shader or material.get_shader_parameter("plant_kind") not in [0, 2]:
			continue
		material.set_shader_parameter("ground_blending", has_ground_palette)
		material.set_shader_parameter("grass_root_contact_ev", _grass_root_contact_ev if has_ground_palette else 0.)
		material.set_shader_parameter("grass_blade_gain", _grass_blade_gain if has_ground_palette else Vector3.ONE)
		if has_ground_palette:
			_ground_blended_grass.append(material)
			_bind_meadow(material)
			_bind_turf_pool(material)
		material.set_shader_parameter("ground_grade",1)
		material.set_shader_parameter("texture_contrast",.38)
		material.set_shader_parameter("path_blending",grass!=null and dirt!=null)
		material.set_shader_parameter("path_surface_map",path_map)
		material.set_shader_parameter("path_map_origin",path_map_origin)
		material.set_shader_parameter("path_map_size",path_map_size)
		material.set_shader_parameter("path_grass_atlas",grass)
		material.set_shader_parameter("path_dirt_atlas",dirt)

func _bind_turf_pool(material: ShaderMaterial, grid_changed := true) -> void:
	if grid_changed:
		material.set_shader_parameter("turf_grid", _turf_header)
		if not _turf_columns.is_empty():
			material.set_shader_parameter("turf_columns", _turf_columns)
	material.set_shader_parameter("turf_pool", _turf_pool)
	material.set_shader_parameter("turf_pool_weight", _turf_pool_weight)

func set_turf_pool(pool: Vector4, weight: float, grid := PackedByteArray()) -> void:
	var grid_changed := grid != _turf_grid
	if pool == _turf_pool and weight == _turf_pool_weight and not grid_changed:
		return
	if grid_changed:
		_turf_grid = grid
		_turf_header = Vector4.ZERO
		if grid.size() == 16 + 144 * 4:
			_turf_header = Vector4(grid.decode_float(0), grid.decode_float(4), grid.decode_float(8), grid.decode_float(12))
			_turf_columns = grid.slice(16).to_int32_array()
	_turf_pool = pool
	_turf_pool_weight = weight
	for ground in _turf_materials:
		_bind_turf_pool(ground, grid_changed)
	for grass in _ground_blended_grass:
		_bind_turf_pool(grass, grid_changed)

var _meadow_page: Texture2D
var _meadow_print := 0.

func _bind_meadow(material: ShaderMaterial) -> void:
	if _meadow_page != null:
		material.set_shader_parameter("meadow_page", _meadow_page)
		material.set_shader_parameter("meadow_print", _meadow_print)

func meadow_print_ready() -> bool:
	return not _flat_lab and not _turf_materials.is_empty() and level._uses_portable_biome()

func set_meadow_print(amount: float) -> void:
	if _meadow_print == amount: return
	_meadow_print = amount
	if _meadow_page == null:
		_meadow_page = preload("res://scripts/meadow_motifs.gd").new().bake()
		level.geometry.update_terrain_color(&"meadow_page", _meadow_page)
	for ground in _turf_materials:
		_bind_meadow(ground)
	for soil in _trail_materials:
		_bind_meadow(soil)
	for grass in _ground_blended_grass:
		_bind_meadow(grass)
	level.geometry.update_terrain_color(&"meadow_print", amount)

func grass_root_contact_ready() -> bool:
	return not _ground_blended_grass.is_empty()

func set_grass_palette(contact: float, blades: Vector3, lift: float) -> void:
	if lift != _turf_direct_lift:
		_turf_direct_lift = lift
		for ground in _turf_materials:
			ground.set_shader_parameter("portable_turf_direct_lift", lift)
	if contact == _grass_root_contact_ev and blades == _grass_blade_gain:
		return
	_grass_root_contact_ev = contact
	_grass_blade_gain = blades
	for material: ShaderMaterial in _ground_blended_grass:
		material.set_shader_parameter("grass_blade_gain", blades)
		material.set_shader_parameter("grass_root_contact_ev", contact)

func canopy_contact_active() -> bool:
	return stage == 2 and _canopy_requested and level.get("vegetation_visible")!=false

func set_canopy_contact(enabled: bool) -> void:
	if enabled == _canopy_requested: return
	_canopy_requested = enabled
	if stage != 2: return
	level.geometry.reset_cutaway_materials()
	_apply_review_shaders()
	level.refresh_terrain_cutaway(level.player.global_position)

func refresh_canopy_contact() -> void:
	level.geometry.reset_cutaway_materials()
	_apply_review_shaders()
	level.refresh_terrain_cutaway(level.player.global_position)

func _apply_canopy_contact() -> void:
	if not canopy_contact_active(): return
	var with_oaks: bool = level.grove != null and level.grove.visible and not level.grove.source_oaks
	if _canopy_profile.is_empty() or with_oaks != _canopy_has_oaks:
		var base_y: float = level.runtime.source_bounds.min[1] + level.runtime.offset[1]
		if _canopy_shrubs.is_empty():
			_canopy_shrubs = CANOPY.bake(_canopy_leaves, path_map_image, Vector2i(path_map_origin), base_y)
		if with_oaks and _canopy_grove.is_empty():
			var oaks: Array[Transform3D] = []
			for tree: Node3D in level.grove.get_children(): oaks.append(tree.global_transform)
			_canopy_grove = CANOPY.stamp_oaks(_canopy_shrubs, path_map_image, Vector2i(path_map_origin), base_y, oaks)
		var field := _canopy_grove if with_oaks else _canopy_shrubs
		var texture: ImageTexture = _canopy_profile.get("canopy_field")
		if texture == null:
			texture = ImageTexture.create_from_image(field.image)
		elif Vector2i(texture.get_size()) == field.image.get_size():
			texture.update(field.image)
		else:
			texture.set_image(field.image)
		_canopy_profile = {"canopy_field": texture, "canopy_origin": field.origin,
			"canopy_extent": field.extent, "canopy_base_y": base_y}
		_canopy_has_oaks = with_oaks
	for material: ShaderMaterial in _review_shaders:
		if _review_shaders[material] == PRESET.leaves_shader: continue
		for parameter: String in _canopy_profile:
			material.set_shader_parameter(parameter, _canopy_profile[parameter])

func build_cloud_field() -> void:
	cloud_image=Image.create(64,64,false,Image.FORMAT_RF)
	var rng:=RandomNumberGenerator.new();rng.seed=78126
	for y in 64:
		for x in 64:cloud_image.set_pixel(x,y,Color(rng.randf(),0,0,1))
	cloud_texture=ImageTexture.create_from_image(cloud_image)

func daylight_pockets_active() -> bool:
	return stage==2 and _pockets_requested

func set_daylight_pockets(value: bool) -> void:
	if value==_pockets_requested and not _direct_clouds_requested:return
	_pockets_requested=value
	if _direct_clouds_requested:
		_direct_clouds_requested=false
		_refresh_cloud_look()
	else:
		_apply_daylight_pockets()
		publish_clouds(cloud_clock)

func direct_clouds_active() -> bool:
	return stage==2 and _direct_clouds_requested

func set_direct_clouds(value: bool) -> void:
	if value==_direct_clouds_requested:return
	# Godot does not call light() with forced vertex shading.
	if value and ProjectSettings.get_setting_with_override("rendering/shading/overrides/force_vertex_shading"):
		return
	_direct_clouds_requested=value
	_pockets_requested=false
	_refresh_cloud_look()

func day_composition_active() -> bool:
	return stage == 2 and not _day_composition_previous.is_empty()

func day_finish_active() -> bool:
	return stage == 2 and not _day_finish_previous.is_empty()

func toggle_day_finish() -> void:
	if stage != 2: return
	if _day_finish_previous.is_empty():
		if not day_palette_available(): return
		_day_finish_previous = {
			"palette": _palette_requested,
			"contact": _canopy_requested,
			"crown": _crown_detail_requested,
			"roots": _oak_root_beds_requested,
			"leaf_sampling": _leaf_sampling_requested,
		}
		_palette_requested = DayPalette.BALANCED
		_canopy_requested = true
		_crown_detail_requested = true
		_oak_root_beds_requested = true
		_leaf_sampling_requested = true
	else:
		_palette_requested = _day_finish_previous.palette
		_canopy_requested = _day_finish_previous.contact
		_crown_detail_requested = _day_finish_previous.crown
		_oak_root_beds_requested = _day_finish_previous.roots
		_leaf_sampling_requested = _day_finish_previous.leaf_sampling
		_day_finish_previous.clear()
	_refresh_day_palette()
	_apply_review_shaders()
	refresh_grove_lighting()
	refresh_oak_root_beds()

func toggle_day_composition() -> void:
	if stage != 2 or not atmosphere_review_available(): return
	var entering := not day_composition_active()
	if entering:
		_day_composition_previous = {
			"soft_shadows": _shadow_review_requested,
			"direct_clouds": _direct_clouds_requested,
			"albedo_clouds": _pockets_requested,
			"foliage": _foliage_light_requested,
			"atmosphere": _atmosphere_requested,
		}
		_shadow_review_requested = true
		_atmosphere_requested = true
		if foliage_light_available():
			_direct_clouds_requested = true
			_pockets_requested = false
			_foliage_light_requested = true
	else:
		_shadow_review_requested = _day_composition_previous.soft_shadows
		_direct_clouds_requested = _day_composition_previous.direct_clouds
		_pockets_requested = _day_composition_previous.albedo_clouds
		_foliage_light_requested = _day_composition_previous.foliage
		_atmosphere_requested = _day_composition_previous.atmosphere
		_day_composition_previous.clear()
	_apply_path_verge(1.0 if entering else 0.0)
	_refresh_cloud_look()
	_apply_directional_shadow_review(level.get_node("Sun"))
	refresh_atmosphere()

func _apply_path_verge(strength: float) -> void:
	for item: Array in terrain_materials:
		item[3].set_shader_parameter("path_verge", strength)
	for material: ShaderMaterial in wind_materials:
		if _review_shaders.get(material) == PRESET.plants_shader and material.get_shader_parameter("plant_kind") in [0, 2]:
			material.set_shader_parameter("path_verge", strength)

func set_night_path_chroma(strength: float) -> void:
	if _night_path_chroma == strength:
		return
	_night_path_chroma = strength
	_set_terrain_color(&"night_path_chroma", strength)

func set_source_path_chroma(strength: float) -> void:
	if _source_path_chroma == strength:
		return
	_source_path_chroma = strength
	_set_terrain_color(&"source_path_chroma", strength)

func set_stone_twilight_color(strength: float) -> void:
	if _stone_twilight_color == strength:
		return
	_stone_twilight_color = strength
	_set_terrain_color(&"stone_twilight_color", strength)

func _set_terrain_color(parameter: StringName, strength: float) -> void:
	for item: Array in terrain_materials:
		item[3].set_shader_parameter(parameter, strength)
	level.geometry.update_terrain_color(parameter, strength)

func set_terrain_outline(strength: float, width: float) -> void:
	if _terrain_outline.x != strength:
		_set_terrain_color(&"terrain_outline_strength", strength)
	if _terrain_outline.y != width:
		_set_terrain_color(&"terrain_outline_width", width)
	_terrain_outline = Vector2(strength, width)

func set_stone_detail_softness(strength: float) -> void:
	if strength == _stone_detail_softness:
		return
	_stone_detail_softness = strength
	_publish_stone_detail_softness()

func _publish_stone_detail_softness() -> void:
	_set_terrain_color(&"stone_detail_mip", _stone_detail_softness * .9 if stage == 2 else 0.)

func set_source_grass_atlas_blend(strength: float, top_strength := -1.) -> void:
	if top_strength < 0.:
		top_strength = strength
	if strength == _source_grass_atlas_blend and top_strength == _source_grass_top_atlas_blend:
		return
	_source_grass_atlas_blend = strength
	_source_grass_top_atlas_blend = top_strength
	_publish_source_grass_atlas_blend()

func _publish_source_grass_atlas_blend() -> void:
	_publish_source_atlas(&"source_grass_atlas_blend", _source_grass_atlas_blend if stage == 2 else 0.)
	_publish_source_atlas(&"source_grass_top_atlas_blend", _source_grass_top_atlas_blend if stage == 2 else 0.)

func set_source_ground_atlas_blend(amount: Vector2) -> void:
	if amount == _source_ground_atlas_blend:
		return
	_source_ground_atlas_blend = amount
	_publish_source_ground_atlas_blend()

func _publish_source_ground_atlas_blend() -> void:
	_publish_source_atlas(&"source_ground_atlas_blend", _source_ground_atlas_blend if stage == 2 else Vector2.ZERO)

func _publish_source_atlas(parameter: StringName, amount: Variant) -> void:
	for material: ShaderMaterial in _review_shaders:
		if _review_shaders[material] == PRESET.ground_shader:
			material.set_shader_parameter(parameter, amount)
	level.geometry.update_terrain_color(parameter, amount)

func set_source_path_edge_filter(strength: float) -> void:
	if strength == _source_path_edge_filter:
		return
	_source_path_edge_filter = strength
	_publish_source_path_edge_filter()

func _publish_source_path_edge_filter() -> void:
	_set_terrain_color(&"source_path_edge_filter", _source_path_edge_filter if stage == 2 else 0.)

var _portable_turf_enabled := false

func set_portable_turf_enabled(value: bool) -> void:
	if value == _portable_turf_enabled:
		return
	_portable_turf_enabled = value
	level.geometry.reset_cutaway_materials()
	_apply_review_shaders()
	level.refresh_terrain_cutaway(level.player.global_position)

func _refresh_cloud_look() -> void:
	level.geometry.reset_cutaway_materials()
	_apply_review_shaders()
	_apply_daylight_pockets()
	level.refresh_terrain_cutaway(level.player.global_position)
	publish_clouds(cloud_clock)
	if level.get("showcase") != null:
		level.showcase.refresh_daylight_shading()

func foliage_light_available() -> bool:
	return RenderingServer.get_current_rendering_method() == "mobile" and RenderingServer.get_rendering_device() != null and not ProjectSettings.get_setting_with_override("rendering/shading/overrides/force_vertex_shading")

func foliage_light_active() -> bool:
	return stage == 2 and _foliage_light_requested

func set_foliage_light(enabled: bool) -> void:
	if enabled == _foliage_light_requested or (enabled and not foliage_light_available()): return
	_foliage_light_requested = enabled
	if stage == 2:
		_apply_review_shaders()
		refresh_grove_lighting()

func leaf_sampling_available() -> bool:
	return RenderingServer.get_current_rendering_method() == "mobile" and RenderingServer.get_rendering_device() != null and level.get_viewport().msaa_3d != Viewport.MSAA_DISABLED

func leaf_sampling_active() -> bool:
	return stage != 0 and _leaf_sampling_requested and leaf_sampling_available()

func toggle_leaf_sampling() -> void:
	if not _leaf_sampling_requested and not leaf_sampling_available(): return
	_leaf_sampling_requested = not _leaf_sampling_requested
	_apply_review_shaders()

func penumbra_receiver_shaders() -> Array[Shader]:
	var canopy := canopy_contact_active()
	var ground := PRESET.ground_shader
	var variants: Array[Shader] = [_review_variant(ground, false, canopy, false, false, false, false, false)]
	if level.terrain_light.uses_portable_encoding():
		variants.append(_review_variant(ground, false, canopy, false, false, false, false, true))
	return variants


func _review_variant(original: Shader, direct: bool, canopy: bool, foliage: bool = false, grove_coverage: bool = false, grove_cue: bool = false, plant_sky: bool = false, portable_irradiance_override: Variant = null, roof_cap: bool = false, roof_leaves: bool = false, turf_receiver: bool = false, trail_receiver: bool = false) -> Shader:
	var terrain_receiver := original in [PRESET.ground_shader, PRESET.cutaway_shader]
	var portable_irradiance := false
	if terrain_receiver:
		portable_irradiance = bool(portable_irradiance_override) if portable_irradiance_override != null \
			else terrain_spatial_active() and level.terrain_light.uses_portable_encoding()
	var spatial := direct and terrain_receiver and terrain_spatial_active() and not portable_irradiance
	var filtered_leaves := original == PRESET.leaves_shader and leaf_sampling_active()
	var bounce := ground_bounce_active() and original in [PRESET.ground_shader, PRESET.cutaway_shader]
	var terrain_sky := stage == 2 and _terrain_sky_enabled and not spatial and original in [PRESET.ground_shader, PRESET.cutaway_shader]
	var tree_sky: bool = not _flat_lab and stage == 2 and level.showcase.private_primary and level.grove != null and original == level.grove.REVEAL_SHADER
	var portable_shelf: bool = not _flat_lab and not spatial and stage == 2 \
		and level._uses_portable_biome() and level.stone_shelf_corners != null \
		and RenderingServer.get_current_rendering_method() == "mobile" \
		and original in [PRESET.ground_shader, PRESET.cutaway_shader]
	var portable_leaf_lamp: bool = original == PRESET.leaves_shader and stage == 2 and not _flat_lab \
		and RenderingServer.get_current_rendering_method() == &"mobile" and level._uses_portable_biome()
	if roof_cap:
		# Internal faces do not have baked terrain vertex streams.
		spatial = false
		portable_irradiance = false
		terrain_sky = false
		portable_shelf = false
	var sole_receiver: bool = terrain_receiver and not spatial and not _flat_lab and stage == 2 \
		and level._uses_portable_biome() and RenderingServer.get_current_rendering_method() == &"mobile"
	var turf_shader := _portable_turf_enabled and not direct and not foliage and stage == 2 and (turf_receiver or original == PRESET.cutaway_shader)
	var meadow: bool = (turf_receiver or trail_receiver or original == PRESET.cutaway_shader) and stage == 2 and not _flat_lab \
		and level._uses_portable_biome() and RenderingServer.get_current_rendering_method() == &"mobile"
	if not (meadow or turf_shader or sole_receiver or roof_cap or direct or canopy or foliage or filtered_leaves or bounce or terrain_sky or grove_coverage or tree_sky or grove_cue or portable_shelf or portable_irradiance or plant_sky or portable_leaf_lamp): return original
	var flat_turf := _flat_lab and direct and original == PRESET.ground_shader
	var key := Vector4i(int(direct), int(canopy), int(foliage), int(filtered_leaves) | (int(bounce) << 1) | (int(terrain_sky) << 2) | (int(spatial)<<3) | (int(grove_coverage) << 4) | (int(tree_sky) << 5) | (int(grove_cue) << 6) | (int(flat_turf) << 7) | (int(portable_shelf) << 8) | (int(portable_irradiance) << 9) | (int(plant_sky) << 10))
	if meadow:
		key.w |= 1 << 16
		if _exposed_soil and terrain_receiver:
			key.w |= 1 << 17
	if turf_shader:
		key.w |= 1 << 15
	if sole_receiver:
		key.w |= 1 << 14
	if portable_leaf_lamp:
		key.w |= 1 << 11
	if roof_cap:
		key.w |= 1 << 12
	var leaf_roof: bool = portable_leaf_lamp and roof_leaves and not grove_cue
	if leaf_roof:
		key.w |= 1 << 13
	var variants: Dictionary = _shader_variants.get_or_add(original, {})
	if not variants.has(key):
		var shader := Shader.new()
		var defines := "shader_type spatial;"
		if meadow:
			defines += "\n#define GAF_WORLD_MEADOW"
			if _exposed_soil and terrain_receiver:
				defines += "\n#define GAF_WORLD_TRAIL"
		if roof_cap:
			defines += "\n#define GAF_ROOF_CAP"
		if canopy:
			defines += "\n#define GAF_WORLD_CANOPY"
		if foliage:
			defines += "\n#define GAF_WORLD_FOLIAGE_LIGHT"
		if direct:
			defines += "\n#define GAF_WORLD_DIRECT_CLOUD"
		if filtered_leaves:
			defines += "\n#define GAF_WORLD_LEAF_SAMPLING"
		if portable_leaf_lamp:
			defines += "\n#define GAF_PORTABLE_LEAF_LAMP"
		if leaf_roof:
			defines += "\n#define GAF_LEAF_ROOF"
		if grove_coverage:
			defines += "\n#define GAF_GROVE_REVEAL_COVERAGE"
		if grove_cue and portable_leaf_lamp:
			# The basic opening must work even without stencil support.
			defines += "\n#define GAF_PORTABLE_CROWN"
		if grove_cue and (not portable_leaf_lamp or preload("res://scripts/world_map_canopy_player_cue.gd").supported()):
			defines += "\n#define GAF_GROVE_PLAYER_CUE"
		if tree_sky:
			defines += "\n#define GAF_WORLD_TREE_SKY"
			if RenderingServer.get_current_rendering_method() == &"mobile":
				defines += "\n#define GAF_WORLD_TREE_IRRADIANCE"
		if bounce:
			defines += "\n#define GAF_WORLD_GROUND_BOUNCE"
		if terrain_sky:
			defines += "\n#define GAF_WORLD_TERRAIN_SKY"
		if spatial:defines+="\n#define GAF_WORLD_SPATIAL_TERRAIN"
		if sole_receiver:
			defines += "\n#define GAF_PORTABLE_SOLES"
		if portable_irradiance:
			defines += "\n#define GAF_WORLD_PORTABLE_IRRADIANCE"
		if plant_sky:
			defines += "\n#define GAF_WORLD_PORTABLE_PLANT_SKY"
		if flat_turf:defines+="\n#define GAF_WORLD_FLAT_TURF"
		if portable_shelf:
			defines += "\n#define GAF_PORTABLE_STONE_SHELF"
		if (direct or foliage) and ProjectSettings.get_setting_with_override("rendering/shading/overrides/force_lambert_over_burley"):
			defines += "\n#define GAF_WORLD_FORCE_LAMBERT"
		if turf_shader and terrain_receiver:
			defines += "\n#define GAF_TURF_SURFACE"
			if ProjectSettings.get_setting_with_override("rendering/shading/overrides/force_lambert_over_burley"):
				defines += "\n#define GAF_PENUMBRA_LAMBERT"
		var code := original.code.replace("shader_type spatial;", defines)
		if flat_turf and not spatial:
			# Keep the recipe that the Overworld's irradiance bake validates intact.
			var flat_surface := SURFACE_RECIPE.code.replace("uniform int ground_grade = 0;", "const int ground_grade = 1;")
			flat_surface = flat_surface.replace("uniform bool path_blending = false;", "const bool path_blending = false;")
			code = code.replace('#include "%s"' % SURFACE_RECIPE.resource_path, flat_surface)
		if spatial:
			code = code.replace("render_mode ", "render_mode ambient_light_disabled, ")
		if turf_shader:
			code += '\n#include "res://materials/world_map_portable_turf.gdshaderinc"\n'
		shader.code = code
		variants[key] = shader
	return variants[key]

func has_tree_canopy() -> bool:
	return not _tree_leaves.is_empty()


func has_tree_gap_filter() -> bool:
	return not _gap_trees.is_empty()


func set_tree_cue(value: float, fill := 0.) -> void:
	if fill != _tree_fill:
		_tree_fill = fill
		for material in _gap_trees:
			material.set_shader_parameter("cue_leaf_fill", fill)
	if value == _tree_cue:
		return
	_tree_cue = value
	for material in _tree_leaves:
		material.set_shader_parameter("tree_cue", value)


func has_leaf_roof() -> bool:
	return not _leaf_roofs.is_empty()


func set_leaf_opening(state: Vector4, roof_focus := Vector4.ZERO, crown := Vector4.ZERO) -> void:
	if state != _leaf_opening:
		_leaf_opening = state
		for material in _leaf_source_textures:
			if material not in _tree_leaves:
				material.set_shader_parameter("leaf_opening", state)
	var tree_state := crown if crown.w > 0. else state
	if tree_state != _tree_opening:
		_tree_opening = tree_state
		for material in _tree_leaves:
			material.set_shader_parameter("leaf_opening", tree_state)
	if roof_focus != _roof_focus:
		_roof_focus = roof_focus
		for material in _leaf_roofs:
			material.set_shader_parameter("roof_focus", roof_focus)

func set_leaf_player_lamp(state: Vector4) -> void:
	if state == _leaf_player_lamp:
		return
	_leaf_player_lamp = state
	for material in _leaf_source_textures:
		material.set_shader_parameter("leaf_player_lamp", state)

func _apply_review_shaders() -> void:
	for row in terrain_materials:TERRAIN_MATERIAL.bind(row[3],row[2],stage==2 and terrain_review in ["materials","combined"])
	_ground_bounce_applied = ground_bounce_active()
	_leaf_sampling_applied = leaf_sampling_active()
	var direct := direct_clouds_active()
	var actor_sky := stage == 2 and _actor_sky_requested and local_exposure_available()
	var canopy := canopy_contact_active()
	var foliage := foliage_light_active()
	level.geometry.cutaway_shader = _review_variant(PRESET.cutaway_shader, direct, canopy)
	var plants: Dictionary = {}
	if level.get("terrain_light") != null and level.terrain_light.uses_portable_encoding() and terrain_spatial_active():
		plants = level.terrain_light.portable_plant_sky.materials
	for material: ShaderMaterial in _review_shaders:
		var native: Shader = _review_shaders[material]
		var plant_kind: int = int(material.get_shader_parameter("plant_kind")) if native == PRESET.plants_shader else -1
		var leaves := native == PRESET.leaves_shader
		var transmit := foliage and (leaves or plant_kind in [0, 2])
		var tree := leaves and material in _tree_leaves
		var roof_leaves := leaves and material in _leaf_roofs
		var target := _review_variant(native, direct, canopy and not leaves, transmit,
			false, tree, plants.has(material), null, material in _roof_materials, roof_leaves,
			material in _turf_materials or plant_kind in [0, 2], material in _trail_materials)
		if target == material.shader: continue
		var params: Dictionary = {}
		for row: Dictionary in native.get_shader_uniform_list():
			params[row.name] = material.get_shader_parameter(row.name)
		material.shader = target
		for parameter: String in params:
			if params[parameter] != null: material.set_shader_parameter(parameter, params[parameter])
		if material in _turf_materials or material in _trail_materials or material in _ground_blended_grass:
			_bind_meadow(material)
		if leaves:
			material.set_shader_parameter("leaf_player_lamp", _leaf_player_lamp)
			if level._uses_portable_biome():
				material.set_shader_parameter("leaf_opening", _tree_opening if tree else _leaf_opening)
				if tree:
					material.set_shader_parameter("tree_cue", _tree_cue)
					if material in _gap_trees:
						material.set_shader_parameter("cue_leaf_mips", LEAF_SAMPLING_TEXTURE)
						material.set_shader_parameter("cue_leaf_fill", _tree_fill)
				elif stage == 2 and roof_leaves:
					material.set_shader_parameter("roof_focus", _roof_focus)
					level.geometry.register_roof_leaves(material)
			material.set_shader_parameter("atlas", LEAF_SAMPLING_TEXTURE if _leaf_sampling_applied else _leaf_source_textures[material])
		if transmit:
			var strength := 0.2652 if leaves else (0.1248 if plant_kind == 0 else 0.1794)
			material.set_shader_parameter("foliage_transmission", strength)
	_apply_canopy_contact()
	_apply_actor_materials(direct, actor_sky)
	_bind_ground_radiance()
	if level.get("terrain_light")!=null:level.terrain_light.bind(true)

func _apply_actor_materials(direct: bool, actor_sky: bool) -> void:
	if _private_player_material_scope():
		_apply_player_materials(direct,actor_sky)
		return
	var night := stage == 2 and _night_return != Vector3.ZERO
	var adapted := direct or actor_sky or night
	if adapted and _direct_actor_materials.is_empty():
		for item: Array in actor_materials:_direct_actor_materials.append(_make_direct_actor(item[0],item[3],item[4]))
	for index in actor_materials.size():
		var item: Array = actor_materials[index]
		var adapter: ShaderMaterial = _direct_actor_materials[index] if adapted else null
		if adapter != null:
			adapter.shader = _actor_sky_variant(direct, night) if actor_sky or night else _review_variant(DIRECT_ACTOR_SHADER, true, false)
			adapter.set_shader_parameter("albedo_tint", item[4] if direct else item[3].albedo_color)
			if night:
				adapter.set_shader_parameter("portable_night_return", _night_return)
		if stage == 0 or (adapted and adapter == null):
			item[0].set_surface_override_material(item[1], item[2])
		else:
			item[0].set_surface_override_material(item[1], adapter if adapted else item[3])

func terrain_spatial_active()->bool:
	return level.get("terrain_light")!=null and level.terrain_light.is_active()

func set_terrain_review(mode:String)->void:
	if not mode in ["previous","materials","lighting","combined"]:return
	terrain_review=mode
	_refresh_ground_bounce()

func set_terrain_visibility_response(value:bool)->void:
	terrain_visibility_response=value
	if level.get("terrain_light")!=null:level.terrain_light.bind(true)

func set_terrain_dielectric_response(value:bool)->void:
	terrain_dielectric_response=value
	_refresh_ground_bounce()

func _private_player_material_scope()->bool:
	return level.player.get("using_original_source")==true

func player_effects_available()->bool:
	return _private_player_material_scope() and player_material.available() and not player_material.profile.is_empty() \
		and (level.get("showcase")==null or level.showcase.is_day_anchor()or (player_phase_material_enabled and player_material.phase_verified))

func set_player_phase_material(value:bool)->void:
	player_phase_material_enabled=value
	_apply_review_shaders()

func set_night_return(value: Vector3) -> void:
	if value == _night_return:
		return
	var switch_variant := (_night_return == Vector3.ZERO) != (value == Vector3.ZERO)
	_night_return = value
	if switch_variant and not _private_player_material_scope():
		_apply_actor_materials(direct_clouds_active(), stage == 2 and _actor_sky_requested and local_exposure_available())
		return
	for m in _direct_actor_materials:
		if m != null:
			m.set_shader_parameter("portable_night_return", value)


func _apply_player_materials(direct:bool,sky:bool)->void:
	_player_effects_applied=player_effects_available()
	if _direct_actor_materials.is_empty():
		for row:Array in actor_materials:_direct_actor_materials.append(player_material.create(row[0],row[3],row[4]))
	for i in actor_materials.size():
		var row:Array=actor_materials[i];var m:ShaderMaterial=_direct_actor_materials[i]
		var enabled:=player_adapter_enabled and stage==2 and player_material.available() and m!=null
		if not enabled:
			row[0].set_surface_override_material(row[1],row[2]);continue
		var visible_sky:bool=sky and not _flat_lab and is_instance_valid(level.grove) and level.grove.is_visible_in_tree()
		var source: BaseMaterial3D = row[3]
		m.shader=_player_lighting_variant(source, direct and player_cloud_enabled, visible_sky)
		m.set_shader_parameter("albedo_tint",row[4])
		var verified:bool=m.get_meta("verified_valorie",false) and player_effects_available()
		if not _flat_lab and level._uses_portable_biome():
			m.set_shader_parameter("portable_night_return", _night_return)
			m.set_shader_parameter("skin_wrap_enabled",player_skin_enabled and (m.has_meta("survivor_index") or m.get_meta("has_profile_mask",false)))
		m.set_shader_parameter("recovered_roughness",verified and player_roughness_enabled)
		m.set_shader_parameter("recovered_self_light",verified and player_self_light_enabled)
		m.set_shader_parameter("cloud_field",_pockets_texture if daylight_pockets_active() or direct else cloud_texture)
		m.set_shader_parameter("cloud_shape",_cloud_shape);m.set_shader_parameter("cloud_time",cloud_clock)
		m.set_shader_parameter("clouds_enabled",true)
		row[0].set_surface_override_material(row[1],m)
	if level.get("player_light")!=null:level.player_light.refresh(true)

func _player_lighting_variant(source: BaseMaterial3D, direct: bool, sky: bool) -> Shader:
	return player_material.variant(source.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR,
		direct,sky,source.cull_mode==BaseMaterial3D.CULL_BACK,source.texture_repeat,not _flat_lab and level._uses_portable_biome())

func far_shadow_actor_shaders() -> Array[Shader]:
	var sources: Array[Shader] = []
	if not _private_player_material_scope() or not player_material.available() or not player_adapter_enabled:
		return sources
	for row: Array in actor_materials:
		sources.append(_player_lighting_variant(row[3], player_cloud_enabled, false))
	return sources

func set_player_material_review(mode:String)->void:
	if not mode in ["original","neutral","cloud","roughness","self_light","combined"]:return
	player_material_review=mode
	player_adapter_enabled=mode!="original"
	player_cloud_enabled=mode in ["cloud","combined"]
	player_roughness_enabled=mode in ["roughness","combined"]
	player_self_light_enabled=mode in ["self_light","combined"]
	_apply_review_shaders()

func ground_bounce_available() -> bool:
	if level.get("showcase")!=null and level.showcase.private_primary and not level.showcase.is_day_anchor():return false
	if not _ground_bounce_layout_matches or not local_exposure_available(): return false
	if ProjectSettings.get_setting_with_override("rendering/shading/overrides/force_vertex_shading"): return false
	if ProjectSettings.get_setting("rendering/lights_and_shadows/use_physical_light_units", false): return false
	if GROUND_RADIANCE.get_meta("origin", Vector2.INF) != path_map_origin or GROUND_RADIANCE.get_meta("extent", Vector2.ZERO) != path_map_size: return false
	if GROUND_RADIANCE.get_size() != path_map_size * 2.0: return false
	var sun: DirectionalLight3D = level.get_node("Sun")
	var source: Vector3 = GROUND_RADIANCE.get_meta("sun_direction", Vector3.ZERO)
	return sun.is_visible_in_tree() and sun.light_energy > 0.0 and sun.shadow_enabled \
		and source.dot(sun.global_basis.z.normalized()) > cos(deg_to_rad(0.1))

func ground_bounce_active() -> bool:
	if terrain_spatial_active():return false
	return stage == 2 and _ground_bounce_requested and ground_bounce_available() \
		and direct_clouds_active() and day_composition_active() and day_finish_active()

func set_ground_bounce(enabled: bool) -> void:
	_ground_bounce_requested = enabled
	_refresh_ground_bounce()

func set_terrain_sky(enabled: bool) -> void:
	if enabled == _terrain_sky_enabled: return
	_terrain_sky_enabled = enabled
	_refresh_ground_bounce()

func _refresh_ground_bounce() -> void:
	level.geometry.reset_cutaway_materials()
	_apply_review_shaders()
	var focus: Vector3 = level.presentation.player_position()
	level.refresh_terrain_cutaway(focus)

func _bind_ground_radiance() -> void:
	if not _ground_bounce_applied: return
	for material: ShaderMaterial in _review_shaders:
		if _review_shaders[material] != PRESET.ground_shader: continue
		material.set_shader_parameter("ground_bounce_map", GROUND_RADIANCE)
		material.set_shader_parameter("ground_bounce_direction", GROUND_RADIANCE.get_meta("sun_direction"))
		material.set_shader_parameter("ground_bounce_radius", 3.0)

func set_actor_sky_fill(enabled: bool) -> void:
	_actor_sky_requested = enabled
	_apply_review_shaders()

func _actor_sky_variant(direct: bool, night: bool) -> Shader:
	var key := int(direct) + 2 * int(night)
	if not _actor_sky_shaders.has(key):
		var shader := Shader.new()
		var header := "shader_type spatial;"
		if night: header += "\n#define GAF_NIGHT_RETURN"
		if direct: header += "\n#define GAF_WORLD_DIRECT_CLOUD"
		if ProjectSettings.get_setting_with_override("rendering/shading/overrides/force_lambert_over_burley"):
			header += "\n#define GAF_WORLD_FORCE_LAMBERT"
		shader.code = ACTOR_SKY_SHADER.code.replace("shader_type spatial;", header)
		if ProjectSettings.get_setting_with_override("rendering/shading/overrides/force_lambert_over_burley"):
			shader.code = shader.code.replace("diffuse_burley", "diffuse_lambert")
		_actor_sky_shaders[key] = shader
	return _actor_sky_shaders[key]

func _make_direct_actor(node: MeshInstance3D, source: BaseMaterial3D, tint: Color) -> ShaderMaterial:
	# Restrict the adapter to the current opaque, textured actor and equipment contract.
	if node.material_override!=null or source.next_pass!=null or source.albedo_texture==null:
		return null
	if (source.cull_mode!=BaseMaterial3D.CULL_DISABLED or source.texture_filter!=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		or source.texture_repeat or source.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED
		or source.shading_mode!=BaseMaterial3D.SHADING_MODE_PER_PIXEL
		or source.diffuse_mode!=BaseMaterial3D.DIFFUSE_BURLEY or source.specular_mode!=BaseMaterial3D.SPECULAR_SCHLICK_GGX
		or source.depth_draw_mode!=BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
		or source.uv1_scale!=Vector3.ONE or source.uv1_offset!=Vector3.ZERO
		or source.vertex_color_use_as_albedo or source.roughness_texture!=null or source.metallic_texture!=null
		or source.disable_ambient_light or source.disable_receive_shadows or source.disable_fog):
		return null
	for feature in BaseMaterial3D.FEATURE_MAX:
		if source.get_feature(feature):return null
	var material:=ShaderMaterial.new()
	material.shader=_review_variant(DIRECT_ACTOR_SHADER, true, false)
	material.render_priority=source.render_priority
	material.set_shader_parameter("atlas",source.albedo_texture)
	material.set_shader_parameter("albedo_tint",tint)
	material.set_shader_parameter("native_roughness",source.roughness)
	material.set_shader_parameter("native_metallic",source.metallic)
	material.set_shader_parameter("native_specular",source.metallic_specular)
	material.set_shader_parameter("clouds_enabled",true)
	return material

func _apply_daylight_pockets() -> void:
	var pockets:=daylight_pockets_active() or direct_clouds_active()
	if pockets and _pockets_texture==null:
		var noise:=FastNoiseLite.new()
		noise.seed=97345
		noise.frequency=.085
		noise.fractal_octaves=2
		_pockets_image=noise.get_seamless_image(64,64)
		_pockets_texture=ImageTexture.create_from_image(_pockets_image)
	var texture:=_pockets_texture if pockets else cloud_texture
	_publish_cloud_style(texture, _daylight_cloud_shape() if pockets else BASE_CLOUD_SHAPE)
	if not _flat_lab:
		refresh_grove_lighting()
	if stage==2:
		var sun: DirectionalLight3D=level.get_node("Sun")
		sun.light_color=DAYLIGHT_POCKET_SUN_COLOR if pockets else PRESET.sun_settings.light_color
		sun.light_energy=DAYLIGHT_POCKET_SUN_ENERGY if pockets else PRESET.sun_settings.light_energy

func _daylight_cloud_shape() -> Vector4:
	var showcase = level.get("showcase")
	if showcase == null or not direct_clouds_active():
		return POCKET_CLOUD_SHAPE
	return POCKET_CLOUD_SHAPE.lerp(DEEPER_POCKET_CLOUD_SHAPE, showcase.sunlight_pockets_weight())

func refresh_daylight_cloud_shape() -> void:
	if not direct_clouds_active():
		return
	var shape := _daylight_cloud_shape()
	if _cloud_shape == shape:
		return
	_publish_cloud_style(null, shape)
	if not _flat_lab and level.grove != null and level.grove.visible:
		level.grove.publish_cloud_shape(shape)

func _publish_cloud_style(texture: Texture2D, shape: Vector4) -> void:
	_cloud_shape = shape
	for material: ShaderMaterial in materials.values():
		if texture != null:
			material.set_shader_parameter("cloud_field",texture)
		material.set_shader_parameter("cloud_shape",_cloud_shape)
	if direct_clouds_active():
		for material: ShaderMaterial in _direct_actor_materials:
			if material!=null:
				if texture != null:
					material.set_shader_parameter("cloud_field",texture)
				material.set_shader_parameter("cloud_shape",_cloud_shape)
	if not _flat_lab:
		level.geometry.update_cloud_style(texture,_cloud_shape)

func set_grove_reveal_coverage(enabled: bool) -> void:
	if enabled == grove_reveal_coverage_requested:
		return
	grove_reveal_coverage_requested = enabled
	refresh_grove_lighting()

func grove_reveal_coverage_active() -> bool:
	return grove_reveal_coverage_requested and stage == 2 and level.showcase.private_primary \
		and RenderingServer.get_current_rendering_method() == "mobile" \
		and RenderingServer.get_current_rendering_driver_name() == "d3d12" \
		and level.get_viewport().msaa_3d == Viewport.MSAA_2X

func refresh_grove_lighting() -> void:
	if level.grove == null or not (level.grove.visible or level.grove.spruce_visible()): return
	var direct := foliage_light_available() and direct_clouds_active()
	var native: Shader = level.grove.REVEAL_SHADER
	_grove_coverage_applied = grove_reveal_coverage_active()
	var cue: bool = level.canopy_player_cue != null and level.canopy_player_cue.tree_stencil_enabled
	var bark := _review_variant(native, direct, false, false, _grove_coverage_applied, cue)
	var leaves := _review_variant(native, direct, false, foliage_light_active(), _grove_coverage_applied, cue)
	level.grove.set_lighting(bark, leaves, _pockets_texture if direct else null, _cloud_shape, cloud_clock)
	level.showcase.sync_spruce_leaf_filter()
	level.grove.set_crown_detail(stage == 2 and _crown_detail_requested)
	_publish_crown_wind()

func toggle_crown_detail() -> void:
	_crown_detail_requested = not _crown_detail_requested
	refresh_grove_lighting()

func cloud_sample(point: Vector2) -> float:
	var image:=_pockets_image if daylight_pockets_active() else cloud_image
	var cell:=Vector2i(floori(point.x),floori(point.y))
	var f:=Vector2(fposmod(point.x,1.0),fposmod(point.y,1.0))
	var x0:=posmod(cell.x,64)
	var x1:=posmod(cell.x+1,64)
	var y0:=posmod(cell.y,64)
	var y1:=posmod(cell.y+1,64)
	var top:=lerpf(image.get_pixel(x0,y0).r,image.get_pixel(x1,y0).r,f.x)
	var bottom:=lerpf(image.get_pixel(x0,y1).r,image.get_pixel(x1,y1).r,f.x)
	return lerpf(top,bottom,f.y)

func cloud_shade(position: Vector3,time: float) -> float:
	var p: Vector2=(Vector2(position.x,position.z)+Vector2(time*.48,time*.19))/_cloud_shape.x
	var density: float=(cloud_sample(p)+cloud_sample(p*2.07+Vector2(17,9))*.32)/1.32
	return 1.0-smoothstep(_cloud_shape.y,_cloud_shape.z,density)*_cloud_shape.w

func publish_clouds(time: float) -> void:
	cloud_clock=time
	for material: ShaderMaterial in materials.values():material.set_shader_parameter("cloud_time",time)
	level.geometry.update_cloud_time(time)
	if direct_clouds_active():
		if level.grove != null and level.grove.visible:
			level.grove.publish_cloud_time(time)
		for material: ShaderMaterial in _direct_actor_materials:
			if material!=null:material.set_shader_parameter("cloud_time",time)
		return
	var shade:=cloud_shade(level.player.position,time) if stage>0 else 1.0
	for index in actor_materials.size():
		var item: Array = actor_materials[index]
		if _private_player_material_scope():continue
		var linear: Color=item[4].srgb_to_linear()
		item[3].albedo_color=Color(linear.r*shade,linear.g*shade,linear.b*shade,linear.a).linear_to_srgb()
		if stage == 2 and (_night_return != Vector3.ZERO or (_actor_sky_requested and local_exposure_available())):
			var adapter: ShaderMaterial = _direct_actor_materials[index]
			if adapter != null: adapter.set_shader_parameter("albedo_tint", item[3].albedo_color)

func atmosphere_review_available() -> bool:
	return RenderingServer.get_current_rendering_method() == "mobile" and RenderingServer.get_rendering_device() != null

func atmosphere_review_active() -> bool:
	return stage == 2 and _atmosphere_requested and level.view_mode == "gameplay"

func set_atmosphere_review(enabled: bool) -> void:
	if enabled == _atmosphere_requested or (enabled and not atmosphere_review_available()): return
	_atmosphere_requested = enabled
	refresh_atmosphere()

func refresh_atmosphere() -> void:
	var environment: Environment = level.get_node("WorldEnvironment").environment
	var active_review := atmosphere_review_active()
	if not active_review or environment != _atmosphere_environment:
		_restore_atmosphere()
	if not active_review: return
	if _atmosphere_environment == null:
		_atmosphere_environment = environment
		_atmosphere_previous["background_color"] = environment.background_color
		for property: String in ATMOSPHERE_FOG:
			_atmosphere_previous[property] = environment.get(property)
	for property: String in ATMOSPHERE_FOG:
		environment.set(property, ATMOSPHERE_FOG[property])
	# Mobile's fog-only sky draw and no-fog clear use different color encodings.
	# Keep the reviewed backdrop visually stable when H isolates the haze.
	environment.background_color = ATMOSPHERE_BACKDROP if environment.fog_enabled else ATMOSPHERE_BACKDROP.srgb_to_linear()

func _restore_atmosphere() -> void:
	if _atmosphere_environment == null: return
	for property: String in _atmosphere_previous:
		_atmosphere_environment.set(property, _atmosphere_previous[property])
	_atmosphere_previous.clear()
	_atmosphere_environment = null

func day_palette_available() -> bool:
	var owner=level.get("showcase")
	var owned_hdr:bool=owner!=null and owner.get("_hdr_owned")==true
	return atmosphere_review_available() and (not level.get_viewport().use_hdr_2d or owned_hdr)

func day_palette_active(balanced: bool = false) -> bool:
	return _palette_applied == (DayPalette.BALANCED if balanced else DayPalette.ORIGINAL)

func set_day_palette(enabled: bool, balanced: bool = false) -> void:
	if enabled and not day_palette_available(): return
	_palette_requested = DayPalette.NONE
	if enabled:
		_palette_requested = DayPalette.BALANCED if balanced else DayPalette.ORIGINAL
	_refresh_day_palette()

func _refresh_day_palette() -> void:
	var environment: Environment
	if _palette_requested != DayPalette.NONE and stage == 2 and day_palette_available():
		environment = level.get_node("WorldEnvironment").environment
	if environment == _palette_environment and _palette_applied == _palette_requested: return
	_restore_day_palette()
	if environment == null: return
	_palette_environment = environment
	_palette_applied = _palette_requested
	var palette := BALANCED_DAY_PALETTE if _palette_applied == DayPalette.BALANCED else DAY_PALETTE
	for property: String in palette:
		_palette_previous[property] = environment.get(property)
		environment.set(property, palette[property])

func _restore_day_palette() -> void:
	if _palette_environment == null: return
	for property: String in _palette_previous:
		_palette_environment.set(property, _palette_previous[property])
	_palette_previous.clear()
	_palette_environment = null
	_palette_applied = DayPalette.NONE

func local_exposure_available() -> bool:
	return RenderingServer.get_current_rendering_method() == "mobile" and RenderingServer.get_rendering_device() != null

func local_exposure_active() -> bool:
	return _exposure_effect != null

func set_local_exposure(enabled: bool) -> void:
	if enabled and not local_exposure_available(): return
	_exposure_requested = enabled
	_apply_local_exposure()

func _apply_local_exposure() -> void:
	if stage != 2 or not _exposure_requested:
		_release_local_exposure()
		return
	if _exposure_effect != null: return
	_exposure_camera = level.get_node("Camera3D")
	_previous_compositor = _exposure_camera.compositor
	_exposure_effect = LOCAL_EXPOSURE.new()
	if level.get("showcase")!=null and level.showcase.private_primary:
		_exposure_effect.set_review_strength(level.showcase.bounded_exposure_strength())
	_exposure_compositor = Compositor.new()
	var source := _previous_compositor
	if source == null:
		var environment: WorldEnvironment = level.get_node("WorldEnvironment")
		source = environment.compositor
	var effects: Array[CompositorEffect] = []
	if source != null:
		effects.assign(source.compositor_effects)
	effects.append(_exposure_effect)
	_exposure_compositor.compositor_effects = effects
	_exposure_camera.compositor = _exposure_compositor

func _release_local_exposure() -> void:
	if _exposure_effect == null: return
	var effect := _exposure_effect
	_exposure_effect = null
	effect.enabled = false
	if is_instance_valid(_exposure_camera) and _exposure_camera.compositor == _exposure_compositor:
		_exposure_camera.compositor = _previous_compositor
	_exposure_compositor = null
	_previous_compositor = null
	_exposure_camera = null
	RenderingServer.call_on_render_thread(func(): effect.release_on_render_thread())

func _process(_delta: float) -> void:
	if _flat_lab:
		if _private_player_material_scope() and player_effects_available() != _player_effects_applied:
			_apply_actor_materials(direct_clouds_active(), false)
		_check_exposure()
		return
	var receivers_changed := false
	if _private_player_material_scope() and player_effects_available()!=_player_effects_applied:
		_apply_review_shaders()
		receivers_changed = true
	if ground_bounce_active() != _ground_bounce_applied:
		_refresh_ground_bounce()
		receivers_changed = true
	if leaf_sampling_active() != _leaf_sampling_applied:
		_apply_review_shaders()
		receivers_changed = true
	if level.grove != null and (level.grove.visible or level.grove.spruce_visible()) \
		and grove_reveal_coverage_active() != _grove_coverage_applied:
		refresh_grove_lighting()
		receivers_changed = true
	if _palette_requested != DayPalette.NONE and stage == 2:
		_refresh_day_palette()
	if level.get("showcase") != null:
		level.showcase.apply_time(not receivers_changed)
	_check_exposure()

func _check_exposure() -> void:
	if _exposure_effect == null: return
	if not is_instance_valid(_exposure_camera) or _exposure_camera.compositor != _exposure_compositor:
		set_local_exposure(false)
		return
	var error: String = _exposure_effect.failure()
	if not error.is_empty():
		push_warning("WorldMap local exposure disabled: " + error)
		set_local_exposure(false)

func directional_shadow_review_active() -> bool:
	return stage == 2 and _shadow_review_requested

func set_directional_shadow_review(enabled: bool) -> void:
	if enabled == _shadow_review_requested: return
	if enabled and RenderingServer.get_rendering_device() == null: return
	_shadow_review_requested = enabled
	if stage == 2:
		_apply_directional_shadow_review(level.get_node("Sun"))

func _apply_directional_shadow_review(sun: DirectionalLight3D) -> void:
	var review := directional_shadow_review_active()
	refresh_directional_shadow_blur(sun)
	sun.shadow_normal_bias = REVIEW_SHADOW_NORMAL_BIAS if review else PRESET.sun_settings.shadow_normal_bias
	var use_16bit: bool = PRESET.shadow_16bit
	if review:
		var device := RenderingServer.get_rendering_device()
		var usage := RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_DEPTH_STENCIL_ATTACHMENT_BIT
		if device != null and device.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_D16_UNORM, usage):
			use_16bit = true
	RenderingServer.directional_shadow_atlas_set_size(PRESET.shadow_atlas_size, use_16bit)
	var quality := RenderingServer.SHADOW_QUALITY_SOFT_HIGH if review else PRESET.shadow_quality
	RenderingServer.directional_soft_shadow_filter_set_quality(quality as RenderingServer.ShadowQuality)

func refresh_directional_shadow_blur(sun: DirectionalLight3D) -> void:
	if stage != 2 or level.get("biome_controller") != null:
		return
	var blur: float = PRESET.sun_settings.shadow_blur
	if directional_shadow_review_active():
		var showcase = level.get("showcase")
		var weight: float = showcase.balanced_shadow_weight() if showcase != null else 0.
		blur = lerpf(REVIEW_SHADOW_BLUR, BALANCED_SHADOW_BLUR, weight)
		if showcase != null:
			blur *= showcase.shadow_softness_mix_scale()
	if not is_equal_approx(sun.shadow_blur, blur):
		sun.shadow_blur = blur

func set_stage(value: int) -> void:
	stage=clampi(value,0,2)
	if level.get("showcase") != null:
		level.showcase.sync_world_outline()
		level.showcase.sync_spruce_leaf_filter()
	if level.geometry.has_method("reset_cutaway_materials"):level.geometry.reset_cutaway_materials()
	for item: Array in terrain_materials:item[0].surface_set_material(item[1],item[2] if stage==0 else item[3])
	for item: Array in plant_meshes:item[0].mesh=item[1] if stage==0 else item[2]
	var environment: Environment=(PRESET.environment if stage==2 else baseline_environment).duplicate()
	level.get_node("WorldEnvironment").environment=environment
	refresh_atmosphere()
	_refresh_day_palette()
	var sun: DirectionalLight3D=level.get_node("Sun")
	for property: String in baseline_sun:sun.set(property,baseline_sun[property])
	RenderingServer.directional_shadow_atlas_set_size(saved_shadow_size,saved_shadow_16bit)
	RenderingServer.directional_soft_shadow_filter_set_quality(saved_shadow_quality as RenderingServer.ShadowQuality)
	if stage==2:
		for property: String in PRESET.sun_settings:sun.set(property,PRESET.sun_settings[property])
		_apply_directional_shadow_review(sun)
	_apply_review_shaders()
	_apply_daylight_pockets()
	_apply_local_exposure()
	if _stone_detail_softness > 0.0:
		_publish_stone_detail_softness()
	if _source_path_edge_filter > 0.0:
		_publish_source_path_edge_filter()
	if _source_grass_atlas_blend > 0. or _source_grass_top_atlas_blend > 0.:
		_publish_source_grass_atlas_blend()
	if _source_ground_atlas_blend != Vector2.ZERO:
		_publish_source_ground_atlas_blend()
	refresh_oak_root_beds()
	level.refresh_terrain_cutaway(level.player.global_position)
	publish_clouds(cloud_clock)
	var biome: Node = level.get("biome_controller")
	if biome != null:
		biome.refresh()

func _physics_process(delta: float) -> void:
	if _flat_lab:
		elapsed += delta
		var time := level.presentation.wind_time(elapsed) as float
		for material: ShaderMaterial in materials.values():
			material.set_shader_parameter("cloud_time", time)
		for material: ShaderMaterial in _direct_actor_materials:
			if material != null:
				material.set_shader_parameter("cloud_time", time)
		cloud_clock = time
		return
	if not active or not is_instance_valid(level):return
	var position: Vector3=level.player.global_position
	if position.distance_to(previous_position)>2.0:motion=MOTION.new();motion.clock=elapsed
	motion.advance(delta,position,level.player.get_real_velocity(),level.player.walk_speed,level.player.run_speed)
	elapsed=motion.clock
	previous_position=position
	publish_clouds(elapsed)
	_publish_wind(position)

func set_travelling_breeze(enabled: bool) -> void:
	travelling_breeze = enabled
	for material: ShaderMaterial in wind_materials:
		material.set_shader_parameter("travelling_breeze", enabled)
	_publish_crown_wind()

func set_oak_crown_wind(enabled: bool) -> void:
	oak_crown_wind = enabled
	_publish_crown_wind()

func _publish_crown_wind(clock: float = NAN) -> void:
	if level.grove == null: return
	var time: float = motion.clock if is_nan(clock) else clock
	level.grove.publish_crown_wind(stage != 0 and oak_crown_wind,
		fposmod(time, 4.0) * TAU / 4.0,
		fposmod(time, 28.0) * TAU / 28.0, travelling_breeze, time,
		level.showcase._lighting_scale(&"tree_wind"))

func publish_render_wind(time: float) -> void:
	# Only background time is interpolated; physical passage history is intact.
	_publish_crown_wind(time)
	for material: ShaderMaterial in wind_materials:
		material.set_shader_parameter("wind_phase", fposmod(time, 4.0) * TAU / 4.0)
		material.set_shader_parameter("breeze_phase", fposmod(time, 28.0) * TAU / 28.0)

func set_segment_passage_height(enabled: bool) -> void:
	segment_passage_height = enabled
	for material: ShaderMaterial in wind_materials:
		material.set_shader_parameter("segment_passage_height", enabled)

func _publish_wind(position: Vector3) -> void:
	_publish_crown_wind()
	var phase := fposmod(motion.clock, 28.0) * TAU / 28.0
	for material: ShaderMaterial in wind_materials:
		motion.publish(material)
		material.set_shader_parameter("motion_heights", motion.heights)
		material.set_shader_parameter("breeze_phase", phase)
		material.set_shader_parameter("player_position",position)

func freeze_motion(time: float=0.0) -> void:
	active=false
	motion=MOTION.new();motion.clock=time
	motion.advance(0.0,level.player.position,Vector3.ZERO,3.0,5.0)
	_publish_wind(level.player.position)

func _exit_tree() -> void:
	_restore_atmosphere()
	_restore_day_palette()
	_release_local_exposure()
	RenderingServer.directional_shadow_atlas_set_size(saved_shadow_size,saved_shadow_16bit)
	RenderingServer.directional_soft_shadow_filter_set_quality(saved_shadow_quality as RenderingServer.ShadowQuality)
