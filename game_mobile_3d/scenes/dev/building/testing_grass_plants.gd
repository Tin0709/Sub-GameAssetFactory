extends Node3D

const Bundle = preload("res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/private_bundle.gd")
const ForestCover = preload("res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/forest_cover_grass.gd")
const PlainsPlanting = preload("res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/plains_ground_planting.gd")
const ForestLighting = preload("res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/world_map_grass_light.gd")
const ForestWind = preload("res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/world_map_grass_wind.gd")
const ContactField = preload("res://scenes/dev/actions_stuff_research/grass_md2_v001/interaction_field.gd")
const FOREST_PROFILE = preload("res://assets/graphics/biomes/forest_reference.tres")
const ORIGINAL_MESHES := ["Short grass", "Bush", "Short dry grass", "Firefly bush", "Firefly glow"]
const GROUND_MATERIAL := "OW MD2 | MI_MasterTerrain_Opaque_Overworld"
const COVER := ["ForestA1 | SM_FA1_MedGrass_Cover", "ForestA1 | SM_FA1_MedGrass2_Cover"]
const SHRUB := "SM_PlainsBush_03"
const DRY_GRASS := "SM_Plains_Strawgrass_S"
const FLOWER := "SM_Dandelion_A"
const SITE_SIZE := 21
# Each row follows increasing Minecraft Z. G = grass, B = bush, D = dry, F = former firefly bush.
const PLANTING := [
	"F..GG.GGGGGBBGGGD.FBF",
	".B...GGGGGG.BGD...B..",
	".B..BB.BBGBGG..BDBGGG",
	"BBG.GB..BB.BBBF..BDBG",
	".G.GG.B....BBBB..FFGD",
	"GBGGGG......GGGB.F.GG",
	"GGBGG.G...BBBGG..FBBB",
	"GGGGGGG....BGGGB...BF",
	"G.GGGGG.B..GGGGG...B.",
	"B..B.G.GG.B.BGGGB...B",
	".GB..BFBG.GGGGBG....B",
	"GB....G.BGBGGBGG.B...",
	"G.BBBG..B.GGGGGGGG..B",
	"GFGGGGGBGGBGGFGGGBB..",
	".FGGBBGBB.GGG.G...BGG",
	"..GBGBGBG....B.BFBBB.",
	"FBGBG.B....B.....GG..",
	"..GGGGGB.....B...GGBG",
	".BGB.G..........FGGGG",
	"..BGGGG.......B.GGFBB",
	"GGBGGBB.......BBGBGG.",
]

var _reviewer: CharacterBody3D
var _site: AABB
var _contact: ContactField
var _materials: Array[ShaderMaterial] = []
var _clock := 0.0


func configure(site: Node3D, reviewer: CharacterBody3D) -> String:
	var ground := site.find_child("Native collision - Testing Grass", true, false) as MeshInstance3D
	if ground == null:
		return "Thiáº¿u máº·t Ä‘áº¥t nguá»“n cá»§a Testing Grass."
	_site = ground.global_transform * ground.get_aabb()
	if not is_equal_approx(_site.size.x, SITE_SIZE) or not is_equal_approx(_site.size.z, SITE_SIZE):
		return "KÃ­ch thÆ°á»›c máº·t Ä‘áº¥t Testing Grass khÃ¡c sÆ¡ Ä‘á»“ cÃ¢y."
	_reviewer = reviewer

	var bundle := _read_bundle()
	if bundle == null:
		return "Thiáº¿u dá»¯ liá»‡u cÃ¢y MD2 Ä‘Ã£ xÃ¡c minh. Kiá»ƒm tra thÆ° má»¥c MD2 Research."

	ForestCover.load_into(bundle)
	var fern := ForestCover.load_forest_fern(bundle, false)
	var plains := PlainsPlanting.load_species(bundle, PackedStringArray([SHRUB, DRY_GRASS, FLOWER]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 120821
	var groups := {}
	var missing := 0
	for z in SITE_SIZE:
		var row := String(PLANTING[z])
		for x in SITE_SIZE:
			var tag := row[x]
			if tag == ".":
				continue
			var cell := Vector2i(x, z)
			var name := _species(tag, cell, fern, plains)
			var mesh: Mesh = bundle.meshes.get(name)
			if mesh == null:
				missing += 1
				continue
			var local_root := to_local(Vector3(_site.position.x + x + .5, _site.end.y, _site.position.z + z + .5))
			var pose := _plant_transform(mesh, local_root, rng.randf_range(0., TAU), rng.randf_range(.92, 1.))
			if not groups.has(name):
				groups[name] = {"poses": [], "phases": []}
			groups[name].poses.append(pose)
			groups[name].phases.append(rng.randf_range(0., TAU))

	if groups.is_empty():
		return "ChÆ°a tÃ¬m tháº¥y cÃ¢y MD2 Ä‘Ã£ xÃ¡c minh cho Testing Grass."
	_configure_batches(bundle, groups, 34.)
	return "" if missing == 0 else "Thiáº¿u asset MD2 Ä‘Ã£ xÃ¡c minh cho %d vá»‹ trÃ­ cÃ¢y." % missing


func _read_bundle() -> Bundle:
	var bundle := Bundle.new()
	var research := OS.get_environment("MD2_RESEARCH_ROOT")
	var path := Bundle.default_path()
	if not research.is_empty():
		path = research.path_join("godot_lab/overworld_fidelity_v001/bundle.private.json")
	if bundle.read(path).is_empty():
		push_warning(bundle.error)
		return null
	return bundle


func _configure_batches(bundle: Bundle, groups: Dictionary, contact_extent: float) -> void:
	for name: String in groups:
		var mesh: Mesh = bundle.meshes[name]
		var material := mesh.surface_get_material(0) as ShaderMaterial
		if material != null and not _materials.has(material):
			_materials.append(material)

	_contact = ContactField.new(contact_extent, true)
	_contact.reuse_previous_upload = true
	_contact.surface_height_provider = _surface_height
	var root_texture: Texture2D = bundle.textures[bundle.data.materials[GROUND_MATERIAL].texture]
	var root_uv := bundle.grass_top_uv()
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter("interaction_field", _contact.texture)
		material.set_shader_parameter("interaction_previous", _contact.previous_texture)
		material.set_shader_parameter("field_extent", _contact.extent)
		material.set_shader_parameter("ground_atlas", root_texture)
		material.set_shader_parameter("ground_uv", root_uv)

	var lighting := ForestLighting.new()
	lighting.setup(self, bundle)
	lighting.apply(_materials, true, get_viewport().msaa_3d != Viewport.MSAA_DISABLED, FOREST_PROFILE)
	var wind := ForestWind.new()
	wind.setup(bundle)
	wind.apply(_materials, true)
	for name: String in groups:
		_make_batch(name, bundle.meshes[name], groups[name], wind, lighting.active)


func _species(tag: String, cell: Vector2i, fern: String, plains: Dictionary) -> String:
	match tag:
		"G":
			return COVER[posmod(cell.x * 17 + cell.y * 23 + cell.x * cell.y, COVER.size())]
		"B":
			return str(plains.get(SHRUB, "")) if posmod(cell.x * 7 + cell.y * 11, 4) == 0 else fern
		"D":
			return str(plains.get(DRY_GRASS, ""))
		"F":
			return str(plains.get(FLOWER, ""))
	return ""


func _plant_transform(mesh: Mesh, root: Vector3, yaw: float, variation: float) -> Transform3D:
	var bounds := mesh.get_aabb()
	var rotation := Basis(Vector3.UP, yaw)
	var rotated := Transform3D(rotation, Vector3.ZERO) * bounds
	# Preserve native proportions while allowing each dense planting cell a little clearance.
	var scale := minf(1., .94 / maxf(rotated.size.x, rotated.size.z)) * variation
	var pivot := bounds.get_center()
	pivot.y = bounds.position.y
	var basis := rotation.scaled(Vector3.ONE * scale)
	return Transform3D(basis, root - basis * pivot)


func _make_batch(asset_name: String, mesh: Mesh, group: Dictionary, wind: ForestWind, lit_shadows: bool) -> void:
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_custom_data = true
	instances.mesh = mesh
	var poses: Array = group.poses
	instances.instance_count = poses.size()
	for index in poses.size():
		instances.set_instance_transform(index, poses[index])
		instances.set_instance_custom_data(index, Color(group.phases[index], 0., 0., 1.))
	var batch := MultiMeshInstance3D.new()
	batch.name = asset_name.replace(" | ", " · ")
	batch.multimesh = instances
	batch.extra_cull_margin = wind.margin(instances, Basis.IDENTITY)
	var material := mesh.surface_get_material(0) as ShaderMaterial
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lit_shadows \
		and (material.get_shader_parameter("tinted_grass") or material.has_meta("plains_shrub")) \
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)
	# Review rays can name the plant. The player only collides with layer one.
	var source_faces := mesh.get_faces()
	var review_faces := PackedVector3Array()
	review_faces.resize(source_faces.size() * poses.size())
	var cursor := 0
	for pose: Transform3D in poses:
		for vertex: Vector3 in source_faces:
			review_faces[cursor] = pose * vertex
			cursor += 1
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(review_faces)
	shape.backface_collision = true
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var body := StaticBody3D.new()
	body.name = "ReviewSurface"
	body.collision_layer = 2
	body.collision_mask = 0
	body.add_child(collider)
	batch.add_child(body)


func _surface_height(x: float, z: float) -> float:
	return _site.end.y if x >= _site.position.x and x <= _site.end.x \
		and z >= _site.position.z and z <= _site.end.z else -INF


func _physics_process(delta: float) -> void:
	if _contact != null:
		_clock += delta
		_contact.advance(delta, _reviewer.global_position, _reviewer.velocity)


func _process(_delta: float) -> void:
	if _contact == null:
		return
	var rebind := _contact.upload()
	var fraction := Engine.get_physics_interpolation_fraction()
	for material: ShaderMaterial in _materials:
		if rebind:
			material.set_shader_parameter("interaction_field", _contact.texture)
			material.set_shader_parameter("interaction_previous", _contact.previous_texture)
		material.set_shader_parameter("interaction_alpha", fraction)
		material.set_shader_parameter("wind_time", _clock)
