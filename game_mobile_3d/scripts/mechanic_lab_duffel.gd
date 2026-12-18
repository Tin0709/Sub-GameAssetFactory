extends MeshInstance3D
## MD2 Survivor • Berry Indigo. One surface for the bag, strap, loop and fittings.
const Source := preload("res://scripts/mechanic_lab_weapon_source.gd")
const Fabric := preload("res://scripts/mechanic_lab_duffel.gdshader")
const DuffelAudio := preload("res://scripts/mechanic_lab_duffel_audio.gd")
const CombatAudio := preload("res://scripts/mechanic_lab_combat_audio.gd")
const HASH := "9ebde0a126ebbf22a16d48bb9e4d24ba7b6858eceae40bc89444067dce582475"
var _actor: CharacterBody3D
var _spine: int
var _bind: Transform3D
var _fabric := ShaderMaterial.new()
var _gait := 0.0
var _air := 0.0
var _jump := 54.0
var _phase := 0.0
var _clock := 0.0
var _in_flight := false
var _foley := DuffelAudio.new()
var _audio: CombatAudio

static func asset_folder() -> String:
	var folder := OS.get_environment("MECHANIC_LAB_PLAYER_ASSET")
	if folder.is_empty():
		folder = OS.get_environment("USERPROFILE").path_join("Desktop/Dev/Blender BackUp/Player Asset")
	return folder

static func verified_mesh_path() -> String:
	return Source.verified_path(asset_folder(), "MechanicLab/survivor_berry.bin", HASH)

func setup(actor: CharacterBody3D, audio: CombatAudio = null) -> bool:
	var path := verified_mesh_path()
	if path.is_empty():
		return false
	var raw := FileAccess.get_file_as_bytes(path)
	var data := raw.slice(4).decompress(raw.decode_u32(0), FileAccess.COMPRESSION_DEFLATE)
	if data.is_empty():
		return false
	_actor = actor
	_spine = actor.skeleton.find_bone("J_Spine")
	_bind = actor.skeleton.get_bone_global_rest(_spine).affine_inverse()
	_build(data)
	name = "BerryDuffel"
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = actor.process_priority + 2
	actor.add_child(self)
	_audio = audio
	if audio != null and audio.lab_mix != null:
		_foley.setup(self, asset_folder(), audio.lab_mix)
	actor.presentation_reset.connect(_reset)
	set_worn(true)
	return true

func _build(data: PackedByteArray) -> void:
	var count := data.decode_u32(0)
	var index_count := data.decode_u32(4)
	var points := data.decode_u32(8)
	var frames := data.decode_u32(12)
	# Each corner stores point index, UV and brass mask. The pose texture
	# shares a single position across UV seams and uses one row per frame.
	var end := 16 + count * 16
	var corners := data.slice(16, end).to_float32_array()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var vertices := PackedVector3Array()
	var uv := PackedVector2Array()
	var lookup := PackedVector2Array()
	var atlas_start := end + index_count * 4
	var pixels := atlas_start + 64 * 64 * 4
	for i in range(0, corners.size(), 4):
		var offset := pixels + int(corners[i]) * 8
		vertices.append(Vector3(data.decode_half(offset), data.decode_half(offset + 2), data.decode_half(offset + 4)))
		uv.append(Vector2(corners[i+1], corners[i+2]))
		lookup.append(Vector2(corners[i], corners[i+3]))
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = lookup
	arrays[Mesh.ARRAY_INDEX] = data.slice(end, atlas_start).to_int32_array()
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = surface
	custom_aabb = AABB(Vector3(-0.55, 0.5, -0.8), Vector3(1.15, 1.25, 1.15))
	_fabric.shader = Fabric
	var positions := Image.create_from_data(points, frames, false, Image.FORMAT_RGBAH, data.slice(pixels))
	var fabric := Image.create_from_data(64, 64, false, Image.FORMAT_RGBA8, data.slice(atlas_start, pixels))
	_fabric.set_shader_parameter("poses", ImageTexture.create_from_image(positions))
	_fabric.set_shader_parameter("atlas", ImageTexture.create_from_image(fabric))
	material_override = _fabric

func _reset() -> void:
	_foley.reset()
	_in_flight = false
	_jump = 54.0
	_air = 0.0
	_gait = 0.0
	_clock = _actor.simulation_clock

func set_worn(enabled: bool) -> void:
	visible = enabled
	set_process(enabled)
	if enabled:
		_reset()
		_process(0.0)
	else:
		_foley.reset()

func _pair(frame: float, start: int, count: int) -> Vector3:
	var first := floori(frame) % count
	return Vector3(start + first, start + (first + 1) % count, frame - floorf(frame))

func _process(_delta: float) -> void:
	var presenter = _actor.render_presenter
	if presenter.display_world.is_empty():
		return
	global_transform = presenter.display_world[_spine] * _bind
	var clock: float = presenter.display_clock
	var dt := clampf(clock - _clock, 0.0, 0.1)
	_clock = clock
	var moving: bool = _actor._move_requested and _actor.current_speed > 0.025
	var previous_phase := _phase
	if moving and _actor._grounded:
		if _actor.rifle != null:
			_phase = _actor.rifle.motion._stride
		elif _actor.hybrid_motion != null and _actor.hybrid_motion.phase_hz > 0.0:
			_phase = _actor.hybrid_motion.phase
		else:
			_phase = fposmod(_phase + dt * _actor.current_speed / (0.625 * _actor.run_stride_speed), 1.0)
	# The bag still follows the pose during lateral wall slides. Only sound
	# a stride when the same forward progress would allow a footstep.
	var audible_stride: bool = moving and _actor._grounded and _actor.accepts_step_during_wall_contact()
	_foley.update(_audio != null and _audio.enabled and not _actor.is_dead, dt, _phase,
		previous_phase, audible_stride, _actor._run_requested, _actor._grounded, _actor.velocity.y > 0.0)
	var target := (1.0 if _actor._run_requested else 0.45) if moving else 0.0
	_gait = move_toward(_gait, target, dt * 6.0)
	# Blender contact is frame 33. Hold the falling pose on long drops and play the
	# compression and rebound from actual floor contact, regardless of flight time.
	if not _actor._grounded:
		var launch := sqrt(2.0 * _actor.gravity * _actor.jump_height)
		_jump = clampf(16.5 * (1.0 - _actor.velocity.y / launch), 0.0, 32.0)
		_in_flight = true
	elif _in_flight:
		_jump = 33.0
		_in_flight = false
	else:
		_jump = minf(54.0, _jump + dt * 30.0)
	_air = move_toward(_air, 1.0 if _jump < 45.0 else 0.0, dt * (12.0 if _jump < 45.0 else 3.5))
	_fabric.set_shader_parameter("idle", _pair(clock * 30.0, 0, 80))
	_fabric.set_shader_parameter("stride", _pair(_phase * 30.0, 80, 30))
	_fabric.set_shader_parameter("airborne", _pair(_jump, 110, 54))
	_fabric.set_shader_parameter("gait_mix", _gait)
	_fabric.set_shader_parameter("jump_mix", _air)
