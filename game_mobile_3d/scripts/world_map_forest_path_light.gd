extends RefCounted
## A private source fixture with an independently calibrated stationary light.

const FIXTURE_SHADER := preload("res://materials/world_map_forest_path_fixture.gdshader")
const RenderSettings := preload("res://scripts/biome_render_settings.gd")
const FOLDER := "extracted/2026-10-25 19-26-25/Game/Spicewood/Art/Environment/DeepDark/Lighting/Firepit"
const MESH_NAME := "SM_DDD_FirePit.glb"
const MESH_SHA := "666ba722a0c0a12e1c782f80ce6bfd218ed3bbb536587a87758d97ddc8d32cb6"
const ATLAS_NAME := "T_DDD_Props.png"
const ATLAS_SHA := "5a6695a156d73eda0bc6920173c2a32f743a5344b821364fe1c0b59ce55eded0"
const ANCHOR := Vector2(-21.4, 20.2)
const RANGE_M := 10.0
const ENERGY := 3.0
const AIR_ENERGY_SCALE := .24

var fixture: Node3D
var _body: MeshInstance3D
var light: OmniLight3D
var material: ShaderMaterial
var _attempted := false
var _submitted := Vector2.INF
var _submitted_offset := Vector2.ZERO

static func dusk_phase(hour: float, moon_phase: float, strength: float) -> float:
	var dusk := .42 * strength * smoothstep(18.55, 20.5, hour) if hour >= 12. else 0.
	return maxf(moon_phase, dusk)

func update(world: Node3D, phase: float, strength: float, offset := Vector2.ZERO, anchor := ANCHOR,
		keep_unlit := false, probe_y := INF) -> bool:
	# Coverage and light energy have separate lifetimes. Preserve the legacy
	# reveal for recipes that explicitly opt out of a permanent fixture.
	var coverage := 1. if keep_unlit else smoothstep(0., .25, phase)
	var state := Vector2(coverage, ENERGY * strength * phase) if strength > 0.0 else Vector2.ZERO
	if state.x > 0. and not _attempted:
		_attempted = true
		_load(world, anchor, probe_y)
	if not is_instance_valid(fixture):
		return false
	RenderSettings.set_fixture_shadow(_body, keep_unlit)
	var moved := false
	if offset.is_finite() and offset != _submitted_offset:
		_submitted_offset = offset
		var at := anchor + offset
		var ground: float = world.fixture_floor(at, probe_y)
		if not is_finite(ground):
			at = anchor
			ground = world.fixture_floor(at, probe_y)
		if is_finite(ground):
			var position := Vector3(at.x + 1.0, ground, at.y + 1.0)
			moved = fixture.position != position
			fixture.position = position
			_register_foot(world)
	if state == _submitted:
		return moved
	_submitted = state
	fixture.visible = state.x > 0.
	light.visible = state.y > 0.
	light.light_energy = state.y
	material.set_shader_parameter("phase_coverage", state.x)
	return true

func is_compatible_secondary(candidate: Light3D) -> bool:
	return candidate == light and candidate.light_color.b == 0.0

func air_parameters(gain: float, beam: Vector4 = Vector4.ZERO) -> PackedFloat32Array:
	if gain <= 0.0 or not is_instance_valid(light) or not light.is_visible_in_tree() or light.light_energy <= 0.0:
		return PackedFloat32Array()
	var position := light.global_position
	var rgb := light.light_color.srgb_to_linear()
	return PackedFloat32Array([position.x, position.y, position.z, light.omni_range,
		rgb.r, rgb.g, rgb.b, light.light_energy * AIR_ENERGY_SCALE * gain, beam.x, beam.y, beam.z, beam.w])

static func research_root() -> String:
	if not OS.has_feature("editor") or RenderingServer.get_current_rendering_method() != "mobile":
		return ""
	var root := OS.get_environment("MD2_RESEARCH_ROOT")
	if root.is_empty():
		root = OS.get_environment("USERPROFILE").path_join("Desktop/MD2 Research")
	root = root.simplify_path().replace("\\", "/").trim_suffix("/")
	var project := ProjectSettings.globalize_path("res://").simplify_path().replace("\\", "/").trim_suffix("/").to_lower()
	if not root.is_absolute_path() or root.begins_with("res://") or root.begins_with("user://") \
		or root.to_lower() == project or root.to_lower().begins_with(project + "/"):
		return ""
	return root

static func space_clear(world: Node3D, root: Node3D, body: MeshInstance3D, emitter: Vector3) -> bool:
	# The imported hierarchy is not in the scene tree yet. Include its pivot and scale.
	var pose := body.transform
	var node := body.get_parent()
	while node != root:
		if node is Node3D:
			pose = node.transform * pose
		node = node.get_parent()
	var bounds := (pose * body.get_aabb()).expand(emitter + Vector3.UP * .05)
	return world.fixture_space_clear(root.transform * bounds)

func _load(world: Node3D, anchor: Vector2, probe_y: float) -> void:
	var root := research_root()
	if root.is_empty():
		return
	var directory := root.path_join(FOLDER)
	var mesh_path := directory.path_join(MESH_NAME)
	var atlas_path := directory.path_join(ATLAS_NAME)
	if not FileAccess.file_exists(mesh_path) or not FileAccess.file_exists(atlas_path):
		return
	if FileAccess.get_sha256(mesh_path) != MESH_SHA or FileAccess.get_sha256(atlas_path) != ATLAS_SHA:
		return
	var image := Image.load_from_file(atlas_path)
	var ground: float = world.fixture_floor(anchor, probe_y)
	if image == null or image.is_empty() or not is_finite(ground):
		return
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(mesh_path, state) != OK:
		return
	var imported := document.generate_scene(state) as Node3D
	if imported == null:
		return
	var meshes := imported.find_children("*", "MeshInstance3D", true, false)
	if meshes.size() != 1 or meshes[0].mesh == null or meshes[0].mesh.get_surface_count() != 1:
		imported.free()
		return
	imported.position = Vector3(anchor.x + 1.0, ground, anchor.y + 1.0)
	var emitter := Vector3(-1.0, 1.6, -1.0)
	if is_finite(probe_y) and not space_clear(world, imported, meshes[0], emitter):
		imported.free()
		return
	material = ShaderMaterial.new()
	material.shader = FIXTURE_SHADER
	material.set_shader_parameter("fixture_atlas", ImageTexture.create_from_image(image))
	_body = meshes[0]
	_body.material_override = material
	_body.mesh.surface_set_material(0, null)
	fixture = imported
	fixture.name = "PrivateForestPathFixture"
	fixture.hide()
	light = OmniLight3D.new()
	light.name = "ForestPathLight"
	light.position = emitter
	light.light_color = Color(1.0, 0.467783828, 0.0).linear_to_srgb()
	light.light_energy = 0.0
	light.omni_range = RANGE_M
	light.omni_attenuation = 2.0
	light.shadow_enabled = false
	light.light_cull_mask = 1
	fixture.add_child(light)
	world.add_child(fixture)
	_register_foot(world)


func _register_foot(world: Node3D) -> void:
	if world.get("geometry") != null:
		# The imported pivot is one cell away from the emitter on both axes.
		world.geometry.register_shell_fixture(material, Vector3(light.global_position.x, fixture.global_position.y, light.global_position.z))
