extends Node3D
## Mira's grounded cycles share a footfall phase. One-shots choose a lead foot.
## Only the visual rig is driven here. The lab actor owns yaw, physics and collisions.

class Clip:
	var anim: Animation
	var rotations: Dictionary = {}
	var locations: Dictionary = {}
	var blink := -1

	func _init(source: Animation, rig: Skeleton3D) -> void:
		anim = source
		for i in anim.get_track_count():
			var id := rig.find_bone(anim.track_get_path(i).get_concatenated_subnames())
			if id < 0: continue
			match anim.track_get_type(i):
				Animation.TYPE_ROTATION_3D: rotations[id] = i
				Animation.TYPE_POSITION_3D: locations[id] = i
				Animation.TYPE_SCALE_3D:
					if rig.get_bone_name(id) == &"Blink": blink = i

	func turn(id: int, time: float) -> Quaternion:
		if not rotations.has(id): return Quaternion.IDENTITY
		return anim.rotation_track_interpolate(rotations[id], time)

	func offset(id: int, time: float, rest: Vector3) -> Vector3:
		if not locations.has(id): return rest
		return anim.position_track_interpolate(locations[id], time)

var rig: Skeleton3D
# Sole samples in the local ankle frames. The boots have different toe shapes.
var soles: Dictionary = {}
var idle: Clip
var walk: Clip
var run: Clip
var joints: Dictionary = {}
var phase := 0.0
var clock := 0.0
var moving := 0.0
var running := 0.0
var air := 0.0
var last_yaw := 0.0
var bank := 0.0
var thrust := 0.0
var last_speed := 0.0
var landing := 0.0
var airborne := false
var actor: CharacterBody3D
var previous_heading := 0.0
var current_heading := 0.0
var last_display := Vector3.INF
var actions: Dictionary = {}
var positions: Array[int] = []
var stop_clip: Clip
var stop_age := 0.0
var stop_weight := 0.0
var jump_clip: Clip
var hang_time := 0.0
var jump_length := 0.48
var jump_entry := 0.0
var launch := 0.0
var turn_load := 0.0
var look := 0.0
var leg_chains: Array = []
var hand_time := 0.0
var impact := 0.0

func bind_actor(body: CharacterBody3D) -> void:
	actor = body
	jump_length = sqrt(8.0 * actor.jump_height / actor.gravity)
	actor.physics_pose_ready.connect(_sample_heading)
	actor.presentation_reset.connect(_reset_display)
	_reset_display()

func _sample_heading() -> void:
	previous_heading = current_heading
	current_heading = actor.visual.rotation.y

func _reset_display() -> void:
	reset_motion(actor.visual.rotation.y)

func planar_travel(at: Vector3) -> Vector3:
	if not last_display.is_finite(): return Vector3.ZERO
	var step := at - last_display
	step.y = 0.0
	return step if step.length_squared() < 1.0 else Vector3.ZERO

func present(dt: float, at: Vector3) -> void:
	# The camera already uses the presenter's interpolated snapshot. The
	# alternate rig is outside its mesh list, so match that same render time.
	var alpha: float = actor.render_presenter.render_alpha
	var heading := lerp_angle(previous_heading, current_heading, alpha)
	global_position = at
	rotation.y = angle_difference(actor.visual.rotation.y, heading)
	var speed := planar_travel(at).length() / maxf(dt, 0.0001)
	last_display = at
	advance(dt, speed, heading, actor.jump_active)

func setup() -> bool:
	var path := OS.get_environment("GREYFORD_MIRA_GLB")
	if path.is_empty():
		path = OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP).path_join("Dev/Blender BackUp/Mira B/Mira.glb")
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if not FileAccess.file_exists(path) or doc.append_from_file(path, state) != OK: return false
	# Preserve every authored contact key; the default 30 Hz bake skips
	# alternating toe-off and heel-strike samples in the 60 Hz clips.
	var model := doc.generate_scene(state, 60.0)
	if not model: return false
	add_child(model)
	var rigs := model.find_children("*", "Skeleton3D", true, false)
	var players := model.find_children("*", "AnimationPlayer", true, false)
	if rigs.size() != 1 or players.size() != 1: return false
	rig = rigs[0]
	var ap: AnimationPlayer = players[0]
	ap.stop()
	for key in [&"Idle", &"Walk", &"Run"]:
		if not ap.has_animation(key): return false
	for key in [&"Hips", &"Chest", &"Spine", &"Bag", &"Head", &"Blink", &"Tips"]:
		joints[key] = rig.find_bone(key)
		if joints[key] < 0: return false
	idle = Clip.new(ap.get_animation(&"Idle"), rig)
	walk = Clip.new(ap.get_animation(&"Walk"), rig)
	run = Clip.new(ap.get_animation(&"Run"), rig)
	for key in ["BrakeL", "BrakeR", "LeapL", "LeapR"]:
		if ap.has_animation(key):
			actions[key] = Clip.new(ap.get_animation(key), rig)
	for key in ["Hips", "Bag", "Upper.L", "Upper.R"]:
		positions.append(rig.find_bone(key))
	for side in ["L", "R"]:
		leg_chains.append([rig.find_bone("Thigh." + side), rig.find_bone("Shin." + side), rig.find_bone("Foot." + side)])
	for part in model.find_children("*", "MeshInstance3D", true, false):
		part.set_layer_mask_value(2, true)
		if "Boots" in part.name:
			for i in part.mesh.get_surface_count():
				var vertices: PackedVector3Array = part.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
				for v in vertices:
					if v.y > 0.0005: continue
					var id := rig.find_bone("Foot.L" if v.x > 0 else "Foot.R")
					if id < 0: return false
					if not soles.has(id): soles[id] = []
					var local := rig.get_bone_global_rest(id).affine_inverse() * v
					if not soles[id].has(local): soles[id].append(local)
	return true

func reset_motion(yaw: float) -> void:
	last_display = Vector3.INF
	previous_heading = yaw
	current_heading = yaw
	position = Vector3.ZERO
	rotation.y = 0.0
	last_yaw = yaw
	bank = 0.0
	thrust = 0.0
	moving = 0.0
	running = 0.0
	last_speed = 0.0
	phase = 0.0
	landing = 0.0
	air = 0.0
	airborne = false
	stop_clip = null
	jump_clip = null
	stop_age = 0.0
	stop_weight = 0.0
	launch = 0.0
	turn_load = 0.0
	look = 0.0
	impact = 0.0
	hand_time = 0.0
	hang_time = 0.0

func add_turn(id: int, pitch: float, roll: float, twist: float) -> void:
	var q := Quaternion.from_euler(Vector3(pitch, roll, twist))
	rig.set_bone_pose_rotation(id, rig.get_bone_pose_rotation(id) * q)

func advance(delta: float, speed: float, yaw: float, jumping: bool) -> void:
	var dt := clampf(delta, 0.0001, 0.08)
	var yaw_rate := clampf(angle_difference(last_yaw, yaw) / dt, -7.0, 7.0)
	last_yaw = yaw
	bank = lerpf(bank, yaw_rate * minf(speed / 5.0, 1.0), 1.0 - exp(-14.0 * dt))
	thrust = clampf(thrust * exp(-9.0 * dt) + (speed - last_speed) * 0.020, -0.10, 0.105)
	last_speed = speed
	if airborne and not jumping: landing = 1.0
	airborne = jumping
	landing = move_toward(landing, 0.0, dt * 5.0)
	air = move_toward(air, float(jumping), dt * 7.5)
	clock = fmod(clock + dt, idle.anim.length)
	moving = move_toward(moving, maxf(air, smoothstep(0.06, 1.48, speed)), dt * (8.5 if speed > 0.1 else 6.5))
	# Ease out of the last stride without inserting a walk pose during a stop.
	if speed > 0.12:
		running = move_toward(running, smoothstep(2.2, 5.7, speed), dt * 6.8)
	elif moving == 0.0:
		running = 0.0
	var pace := smoothstep(0.0, 1.0, running)
	var weight := smoothstep(0.0, 1.0, moving)
	var hz := clampf(speed / lerpf(WALK_DISTANCE, RUN_DISTANCE, pace), 0.85, 2.35)
	phase = fmod(phase + dt * hz * (1.0 - air * 0.84) * (1.0 if speed > 0.1 else moving), 1.0)
	var tw := phase * walk.anim.length
	var tr := phase * run.anim.length
	for i in walk.rotations:
		var q := walk.turn(i, tw).slerp(run.turn(i, tr), pace)
		rig.set_bone_pose_rotation(i, idle.turn(i, clock).slerp(q, weight))
	for i in [joints.Hips, joints.Bag]:
		var rest := rig.get_bone_rest(i).origin
		var gait := walk.offset(i, tw, rest).lerp(run.offset(i, tr, rest), pace)
		rig.set_bone_pose_position(i, idle.offset(i, clock, rest).lerp(gait, weight))
	if idle.blink >= 0:
		rig.set_bone_pose_scale(joints.Blink, idle.anim.scale_track_interpolate(idle.blink, clock))
	var settle := sin(PI * landing) * landing
	add_turn(joints.Spine, thrust + 0.12 * settle + air * 0.085, bank * 0.021, bank * 0.012)
	add_turn(joints.Head, -thrust * 0.65 - 0.068 * settle, -bank * 0.01, bank * 0.019)
	add_turn(joints.Bag, -thrust * 0.57 + 0.10 * settle, -bank * 0.009, -bank * 0.017)
	add_turn(joints.Tips, -thrust * 0.63, -bank * 0.015, 0.0)
	# Correct only penetration on the actor plane. Preserve the flight phase.
	var floor_error := 0.0
	for id in soles:
		var foot := rig.get_bone_global_pose(id)
		for v: Vector3 in soles[id]:
			floor_error = minf(floor_error, (foot * v).y)
	if floor_error < 0.0:
		var hips := rig.get_bone_pose_position(joints.Hips)
		hips.z -= floor_error * (1.0 - air)
		rig.set_bone_pose_position(joints.Hips, hips)
	if air > 0.0:
		for side in ["L", "R"]:
			add_turn(rig.find_bone("Thigh." + side), -0.31 * air, 0.0, 0.0)
			add_turn(rig.find_bone("Shin." + side), 0.58 * air, 0.0, 0.0)
			add_turn(rig.find_bone("Upper." + side), 0.34 * air, (0.44 if side == "R" else -0.44) * air, 0.0)
