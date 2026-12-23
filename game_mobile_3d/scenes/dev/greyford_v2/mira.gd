extends Node3D
## Mira's grounded cycles share a footfall phase. One-shots choose a lead foot.
## Only the visual rig is driven here. The lab actor owns yaw, physics and collisions.

const RUN_SPEED := 5.25
# The baked clips still cover the original distance per cycle at the slower pace.
const AUTHORED_RUN_SPEED := 7.0
const Sword := preload("res://scenes/dev/greyford_v2/mira_sword.gd")
var sword: Sword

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
var bounce_walk: Clip
var bounce_run: Clip
var bouncy := false
var bounce_mix := 0.0
var enhanced := true
var spring_mix := 1.0
var grounded_boot := [true, true]
var braking := 0.0
var recoil := 0.0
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
var stepped_off := false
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
var lift_phase := 0.0
var strike_phase := 0.0
var landing_run := 0.0
var launch := 0.0
var turn_load := 0.0
var look := 0.0
var leg_chains: Array = []
var arm_bones: Array[int] = []
var hand_time := 0.0
var impact := 0.0
var planted := -1
var plant_point := Vector3.ZERO

func bind_actor(body: CharacterBody3D) -> void:
	actor = body
	sword = Sword.new()
	sword.name = "MiraSword"
	add_child(sword)
	sword.setup(rig,soles)
	sword.setup_impact(actor, self)
	sword.hide()
	jump_length = sqrt(8.0 * actor.jump_height / actor.gravity)
	actor.physics_pose_ready.connect(_sample_heading)
	actor.presentation_reset.connect(_reset_display)
	_reset_display()

func _sample_heading() -> void:
	previous_heading = current_heading
	current_heading = actor.visual.rotation.y
	if sword.visible and actor.combo.phase == &"air_attack" and not actor.combo.air_landing_started:
		sword.predict_floor(actor)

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
	# The presenter can still be one physics sample above the floor on impact.
	var finishing_drop: bool = airborne and not actor.jump_active and at.y > actor.global_position.y + 0.015
	advance(dt, speed, heading, actor.jump_active or finishing_drop)
	_report_steps()

func stride_name() -> String:
	if not bouncy: return "V4"
	return "Bounce+" if enhanced else "Bounce"

func cycle_stride() -> void:
	if not bouncy:
		bouncy = true
		enhanced = true
	elif enhanced:
		enhanced = false
	else:
		bouncy = false

func step_size() -> float:
	return 0.24 * spring_mix * smoothstep(2.5, RUN_SPEED, last_speed) if visible else 0.0

func step_surface(point: Vector3) -> Dictionary:
	if step_size() < 0.06 or not sword.surface_at.is_valid(): return {}
	var surface: String = sword.surface_at.call(point)
	if surface == "stone": return {}
	return {"position":point, "surface":surface}

func _report_steps() -> void:
	# Sample after IK and the floor clamp. A boot must actually lift before
	# another strike, even while crossfading gaits or changing direction.
	if airborne or last_speed <= 0.4 or actor.combo.active():
		grounded_boot.fill(true)
		return
	for j in 2:
		var id: int = leg_chains[j][2]
		var foot := rig.get_bone_global_pose(id)
		var low := Vector3.INF
		for v: Vector3 in soles[id]:
			var p := foot * v
			if p.y < low.y: low = p
		# The shorter first walking step only clears the ground by ~4 cm.
		var down := low.y < (0.031 if grounded_boot[j] else 0.014)
		if down and not grounded_boot[j]:
			actor.mira_step(rig.to_global(low))
		grounded_boot[j] = down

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
	if ap.has_animation(&"BounceWalk") and ap.has_animation(&"BounceRun"):
		bounce_walk = Clip.new(ap.get_animation(&"BounceWalk"), rig)
		bounce_run = Clip.new(ap.get_animation(&"BounceRun"), rig)
		bouncy = true
		bounce_mix = 1.0
	for key in ["BrakeL", "BrakeR", "LeapL", "LeapR"]:
		if ap.has_animation(key):
			actions[key] = Clip.new(ap.get_animation(key), rig)
	for key in ["Hips", "Bag", "Upper.L", "Upper.R"]:
		positions.append(rig.find_bone(key))
	for side in ["L", "R"]:
		for segment in ["Upper.", "Lower.", "Hand."]:
			arm_bones.append(rig.find_bone(segment + side))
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
	if sword: sword.reset()
	bounce_mix = float(bouncy)
	spring_mix = float(bouncy and enhanced)
	grounded_boot.fill(true)
	braking = 0.0
	recoil = 0.0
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
	stepped_off = false
	stop_clip = null
	planted = -1
	jump_clip = null
	stop_age = 0.0
	stop_weight = 0.0
	launch = 0.0
	turn_load = 0.0
	look = 0.0
	impact = 0.0
	hand_time = 0.0
	hang_time = 0.0
	jump_entry = 0.0
	landing_run = 0.0

func add_turn(id: int, pitch: float, roll: float, twist: float) -> void:
	var q := Quaternion.from_euler(Vector3(pitch, roll, twist))
	rig.set_bone_pose_rotation(id, rig.get_bone_pose_rotation(id) * q)

# A brief dip in the pelvis under load. Re-solve both knees to the original
# ankle transforms, so the weight shift doesn't push a planted boot underground.
func absorb(depth: float, shift := Vector3.ZERO, stance := 0.) -> void:
	var hold := 0.0
	if planted >= 0 and stop_clip and last_speed < 0.15 and not airborne:
		hold = 1.0 - smoothstep(0.21, 0.365, stop_age)
	if absf(depth) < 0.0001 and hold == 0.0 and stance <= 0.: return
	var hips := rig.get_bone_pose_position(joints.Hips)
	hips += Vector3(shift.x,-shift.z,-depth)
	rig.set_bone_pose_position(joints.Hips, hips)
	for chain in leg_chains:
		if stance <= 0. and absf(depth) < 0.0001 and (chain[2] != planted or hold == 0.0): continue
		var thigh := rig.get_bone_global_pose(chain[0])
		var knee := rig.get_bone_global_pose(chain[1])
		var boot := rig.get_bone_global_pose(chain[2])
		var upper := knee.origin - thigh.origin
		var lower := boot.origin - knee.origin
		var reach := boot.origin + Vector3.UP * depth - Vector3(shift.x,0.,shift.z) - thigh.origin
		if stance > 0.:
			var foot := sword.foot_target(chain[2],chain[2] == leg_chains[0][2])
			reach = reach.lerp(foot.origin-thigh.origin,stance)
			boot.basis = boot.basis.slerp(foot.basis,stance)
		if chain[2] == planted and hold > 0.0:
			var target := plant_point
			target.y = 0.0
			for v: Vector3 in soles[planted]:
				target.y = maxf(target.y, -(boot.basis * v).y)
			reach = reach.lerp(target - thigh.origin, hold)
		var distance := clampf(reach.length(), 0.08, upper.length() + lower.length() - 0.00005)
		var line := reach.normalized()
		var pole := upper - line * line.dot(upper)
		if pole.length_squared() < 0.00001 or pole.z < 0.0:
			pole = Vector3.BACK.slide(line)
		var axis := pole.normalized()
		var along := (distance * distance + upper.length_squared() - lower.length_squared()) / (2.0 * distance)
		var bent := line * along + axis * sqrt(maxf(0.0, upper.length_squared() - along * along))
		var a := Basis(Quaternion(upper.normalized(), bent.normalized())) * thigh.basis
		var b := Basis(Quaternion(lower.normalized(), (line * distance - bent).normalized())) * knee.basis
		var pelvis := rig.get_bone_global_pose(joints.Hips).basis
		rig.set_bone_pose_rotation(chain[0], (pelvis.inverse() * a).get_rotation_quaternion())
		rig.set_bone_pose_rotation(chain[1], (a.inverse() * b).get_rotation_quaternion())
		rig.set_bone_pose_rotation(chain[2], (b.inverse() * boot.basis).get_rotation_quaternion())

# Travel through one extended running step. Keep the pushing leg behind the
# hips at the apex, then sweep the leading boot back into its ground cycle.
func flight_phase(t: float) -> float:
	var u := minf(t / 0.68, 1.0)
	var drive := u * (1.08 + u * (0.84 - 0.92 * u))
	var reach := lerpf(lift_phase, 0.89, drive)
	var catch := pow(maxf(0.0, (t - 0.68) / 0.32), 2.5)
	# Drive the knee early, keep moving through the apex, then bring the
	# heel back under the hips before the next support phase.
	var push := 1.0 - pow(1.0 - t, 3.4)
	var swing := lerpf(lift_phase, 0.855, push) + 0.145 * pow(t, 2.4)
	return fposmod(strike_phase + lerpf(reach + 0.11 * catch, swing, spring_mix * jump_entry), 1.0)

func _stride_pose(pace: float, ground: float, motion: float, flight: float, t: float, lag: float) -> Vector3:
	# Each step has a short catch and a softer arc over the supporting leg.
	# Re-time only the pelvis, leaving the authored foot travel in metres.
	var cycle := TAU * phase
	var beat := 2.0 * cycle
	var walk_load := pow(0.5 + 0.5 * cos(beat - 0.52), 1.22)
	var run_load := pow(0.5 + 0.5 * cos(beat - 1.41), 1.22)
	var support := pow(0.5 + 0.5 * cos(beat - 0.62), 1.42)
	var catch := pow(0.5 + 0.5 * cos(beat - 1.19), 1.64)
	var dip := lerpf(0.121 * (support - walk_load) + 0.007 * support,
			0.182 * (catch - run_load) + 0.013 * catch, pace)
	var side := cos(cycle - 0.94)
	var wave := beat - lerpf(0.62, 1.19, pace)
	var flex := (cos(wave - 0.43) + 0.18 * cos(2.0 * wave - 0.72)) * ground
	var pitch := flex * lerpf(0.016, 0.043, pace) + motion * (0.26 * thrust - 0.115 * recoil)
	var lean := 0.012 * bank * motion - 0.026 * side * ground
	add_turn(joints.Spine, pitch, lean, 0.023 * ground * sin(cycle - 0.47))
	add_turn(joints.Chest, 0.014 * flex, -0.32 * lean, 0.009 * motion * look)
	add_turn(joints.Head, -0.78 * pitch - 0.017 * flex, -0.70 * lean, 0.014 * (look-bank) * motion)
	# The pack lags the shoulders. Hair swings later and settles on landing.
	var pull := ground * lerpf(0.46, 1.0, pace)
	add_turn(joints.Bag, 0.062 * sin(wave - 0.62) * pull + motion * (0.11 * recoil + 0.06 * lag),
			-0.015 * side * ground, -0.012 * bank * motion)
	add_turn(joints.Tips, 0.105 * sin(wave - 1.03) * pull + motion * (0.19 * recoil + 0.10 * lag),
			0.043 * ground * sin(cycle - 1.1), -0.012 * look * motion)
	var drive := sin(PI * pow(t, 0.78)) * flight
	var fold := smoothstep(0.06, 0.31, t) * (1.0 - smoothstep(0.31, 0.57, t)) * flight
	var reach := smoothstep(0.38, 0.64, t) * (1.0 - smoothstep(0.64, 0.94, t)) * flight
	var recover := smoothstep(0.62, 0.83, t) * (1.0 - smoothstep(0.83, 1.0, t)) * flight
	for j in 2:
		var chain: Array = leg_chains[j]
		var local := fposmod(phase - 0.5 * j, 1.0)
		var swing := sin(cycle - 0.52) * (1.0 if j == 0 else -1.0)
		add_turn(arm_bones[j*3+1], -0.067 * swing * pull - 0.08 * drive, 0., 0.)
		add_turn(arm_bones[j*3+2], 0.078 * side * pull * (1.0 if j == 0 else -1.0), 0., 0.)
		# Lift the heel on release, then clear the toe as the boot swings past.
		var roll := smoothstep(0.53, 0.63, local) * (1.0 - smoothstep(0.63, 0.81, local))
		add_turn(chain[2], 0.13 * roll * ground * (1.0 - pace), 0., 0.)
		if flight <= 0.0: continue
		# Counter-swing the opposite arm, then open the elbow on descent.
		# The loaded hand is solved separately by Kestrel's grip IK.
		var ahead := (j == 0) == (strike_phase == 0.0)
		add_turn(arm_bones[j*3], (0.21 if ahead else -0.54) * drive, 0., 0.)
		add_turn(arm_bones[j*3+1], (0.27 if ahead else 0.13) * drive + 0.13 * recover, 0., 0.)
		if ahead:
			add_turn(chain[0], -0.13 * drive + 0.075 * reach, 0., 0.)
			add_turn(chain[1], 0.46 * drive + 0.27 * fold - 0.39 * reach, 0., 0.)
			add_turn(chain[2], -0.21 * drive - 0.13 * fold + 0.17 * reach, 0., 0.)
		else:
			add_turn(chain[0], -0.15 * drive + 0.09 * reach - 0.19 * recover, 0., 0.)
			add_turn(chain[1], 0.35 * drive + 0.15 * fold + 0.20 * recover, 0., 0.)
			add_turn(chain[2], -0.08 * drive - 0.08 * reach, 0., 0.)
	return Vector3(lerpf(0.023, 0.013, pace) * side * ground, -dip * ground - 0.035 * recoil * motion, 0.)

func advance(delta: float, speed: float, yaw: float, jumping: bool) -> void:
	var dt := clampf(delta, 0.0001, 0.08)
	spring_mix = move_toward(spring_mix, float(bouncy and enhanced), dt * 5.0)
	var yaw_rate := clampf(angle_difference(last_yaw, yaw) / dt, -12.0, 12.0)
	last_yaw = yaw
	var turning := yaw_rate * smoothstep(0.25, 5.2, speed)
	bank = lerpf(bank, clampf(turning, -6.0, 6.0), 1.0 - exp(-12.0 * dt))
	look = lerpf(look, turning, 1.0 - exp(-25.0 * dt))
	turn_load = lerpf(turn_load, smoothstep(2.0, 10.0, absf(turning)), 1.0 - exp(-16.0 * dt))
	var starting := speed > 0.15 and last_speed <= 0.15
	if starting and not jumping:
		# Start on push-off, with the knee already travelling toward its first plant.
		if moving < 0.1: phase = 0.255 if phase < 0.5 else 0.755
	if speed > last_speed + 0.1 and not jumping:
		launch = minf(1.0, launch + (speed - last_speed) / RUN_SPEED)
	launch *= exp(-6.0 * dt)
	thrust = lerpf(thrust, launch * 0.212, 1.0 - exp(-22.0 * dt))
	if not jumping and not airborne:
		braking = minf(1.0, braking + maxf(last_speed - speed, 0.0) / RUN_SPEED)
	braking *= exp(-7.0 * dt)
	recoil = lerpf(recoil, braking, 1.0 - exp(-23.0 * dt))
	if jumping and not airborne:
		hang_time = 0.0
		stepped_off = actor != null and actor.velocity.y <= 0.0
		jump_entry = smoothstep(0.45, 4.8, speed)
		# Select the knee already coming forward. A mirrored half-cycle keeps
		# takeoff continuous even when the input arrives between footfalls.
		strike_phase = 0.0 if phase >= 0.33 and phase < 0.83 else 0.5
		lift_phase = fposmod(phase - strike_phase, 1.0)
		jump_clip = actions.get("LeapL" if strike_phase == 0.0 else "LeapR")
		landing = 0.0
	if airborne and not jumping:
		landing = 1.0
		impact = 1.0 if hang_time > 0.18 else clampf(hang_time * 5.0, 0.08, 1.0)
		landing_run = smoothstep(0.5, 4.8, speed)
		if not stepped_off and hang_time >= jump_length * 0.90: phase = strike_phase
	airborne = jumping
	if jumping: hang_time += dt
	landing = move_toward(landing, 0.0, dt / lerpf(0.54, 0.245, landing_run))
	air = move_toward(air, float(jumping and not stepped_off), dt * (10.0 if jumping else 14.0))
	var leap_t := clampf(hang_time / jump_length, 0.0, 1.0)
	var armed := sword != null and sword.visible
	var attacking: bool = armed and actor.combo.active()
	if attacking:
		stop_clip = null
		stop_weight = 0.
		planted = -1
	if not attacking and running > 0.52 and last_speed >= 0.15 and speed < 0.15 and not jumping and air < 0.1:
		var left := phase > 0.72 or phase < 0.22
		stop_clip = actions.get("BrakeL" if left else "BrakeR")
		stop_age = 0.0
		# Pin the supporting ankle through compression, releasing as the foot
		# steps back. In flight, let the authored leading foot make contact.
		planted = leg_chains[0 if left else 1][2]
		var foot := rig.get_bone_global_pose(planted)
		plant_point = foot.origin
		var clearance := INF
		for v: Vector3 in soles[planted]:
			clearance = minf(clearance, (foot * v).y)
		if clearance > 0.018 or plant_point.z < -0.18:
			planted = -1
	last_speed = speed
	if stop_clip:
		stop_age += dt
		var stopping := speed < 0.15 and not jumping and stop_age < stop_clip.anim.length
		stop_weight = move_toward(stop_weight, float(stopping), dt * (9.0 if stopping else 12.0))
		if not stopping and stop_weight == 0.0: stop_clip = null
	var brake := smoothstep(0.0, 1.0, stop_weight)
	var stop_t := minf(stop_age, stop_clip.anim.length) if stop_clip else 0.0
	clock = fmod(clock + dt, idle.anim.length)
	hand_time = fmod(hand_time + dt, TAU * 10.0)
	moving = move_toward(moving, smoothstep(0.06, 1.48, speed), dt * (8.0 + 3.0 * spring_mix if speed > 0.1 else 4.8))
	if speed > 0.12:
		running = move_toward(running, smoothstep(2.2, RUN_SPEED, speed), dt * 7.8)
	elif moving == 0.0: running = 0.0
	var pace := smoothstep(0.0, 1.0, running)
	var weight := smoothstep(0.0, 1.0, moving)
	# Match footfall phase while comparing the two rhythms, including during a turn.
	bounce_mix = move_toward(bounce_mix, float(bouncy), dt * 5.0)
	var blend := smoothstep(0.0, 1.0, bounce_mix)
	var walk_source := bounce_walk if blend >= 1.0 else walk
	var run_source := bounce_run if blend >= 1.0 else run
	var crossing := blend > 0.0 and blend < 1.0
	var stride := lerpf(walk_source.anim.length * 2.0, run_source.anim.length * AUTHORED_RUN_SPEED, pace)
	if crossing:
		stride = lerpf(stride, lerpf(bounce_walk.anim.length * 2.0, bounce_run.anim.length * AUTHORED_RUN_SPEED, pace), blend)
	# Keep time by metres travelled. Slow a released stride as the brake takes over.
	var hz := clampf(speed / stride, 0.0, lerpf(2.28, 2.48, blend))
	if speed < 0.12: hz = moving * 0.64
	if jumping and not stepped_off:
		phase = flight_phase(leap_t)
	elif jumping:
		# On a drop keep the loaded foot down, or finish the swing if it
		# has already left the ground. Don't start a new stride on a curb.
		var foot_time := fmod(phase, 0.5)
		if foot_time > 0.12:
			phase = fmod(phase + minf(dt * maxf(hz, 2.2 * pace), 0.5 - foot_time), 1.0)
	else:
		phase = fmod(phase + dt * hz, 1.0)
	var tw := phase * walk_source.anim.length
	var tr := phase * run_source.anim.length
	var leap := smoothstep(0.0, 1.0, air)
	# Unfold before contact. Keep a little flex for drops that last longer
	# than a level-ground jump, then hand the weight to the support leg.
	var tuck := sin(PI * leap_t) * leap
	var sprint := jump_entry * pace * weight
	var extend := smoothstep(0.68, 1.0, leap_t)
	var body_leap := leap * (1.0 - 0.76 * extend)
	var leg_leap := body_leap * (1.0 - (0.88 - 0.18 * spring_mix) * sprint)
	var jump_t := leap_t * jump_clip.anim.length if jump_clip else 0.0
	var opposite: Clip = actions.get("LeapR") if jump_clip == actions.get("LeapL") else actions.get("LeapL")
	var still_jump := (1.0 - jump_entry) * 0.46
	for i in walk.rotations:
		var q := walk_source.turn(i, tw).slerp(run_source.turn(i, tr), pace)
		if crossing:
			var spring := bounce_walk.turn(i, phase * bounce_walk.anim.length).slerp(bounce_run.turn(i, phase * bounce_run.anim.length), pace)
			q = q.slerp(spring, blend)
		q = idle.turn(i, clock).slerp(q, weight)
		if stop_clip: q = q.slerp(stop_clip.turn(i, stop_t), brake)
		if jump_clip and leap > 0.0:
			var flying := jump_clip.turn(i, jump_t)
			if opposite and still_jump > 0.0: flying = flying.slerp(opposite.turn(i, jump_t), still_jump)
			var leg: bool = i in leg_chains[0] or i in leg_chains[1]
			var influence := leg_leap if leg else body_leap * (1.0 - sprint * (0.72 if i in arm_bones else 0.32))
			q = q.slerp(flying, influence)
		rig.set_bone_pose_rotation(i, q)
	for i in positions:
		var rest := rig.get_bone_rest(i).origin
		var gait := walk_source.offset(i, tw, rest).lerp(run_source.offset(i, tr, rest), pace)
		if crossing:
			var spring := bounce_walk.offset(i, phase * bounce_walk.anim.length, rest).lerp(bounce_run.offset(i, phase * bounce_run.anim.length, rest), pace)
			gait = gait.lerp(spring, blend)
		var pos := idle.offset(i, clock, rest).lerp(gait, weight)
		if stop_clip: pos = pos.lerp(stop_clip.offset(i, stop_t, rest), brake)
		if jump_clip and leap > 0.0:
			var jump_pos := jump_clip.offset(i, jump_t, rest)
			if opposite and still_jump > 0.0: jump_pos = jump_pos.lerp(opposite.offset(i, jump_t, rest), still_jump)
			pos = pos.lerp(jump_pos, leg_leap if i == joints.Hips else body_leap)
		rig.set_bone_pose_position(i, pos)
	if idle.blink >= 0:
		rig.set_bone_pose_scale(joints.Blink, idle.anim.scale_track_interpolate(idle.blink, clock))
	# Compress, recoil, settle. The running gait already supplies a second
	# rise, so keep the extra impulse brief when moving through the catch.
	var age := 1.0 - landing
	var load_time := lerpf(0.27, 0.225, landing_run)
	var compression := smoothstep(0.0, load_time, age) * (1.0 - smoothstep(load_time, 0.70, age))
	var rebound := smoothstep(0.46, 0.76, age) * (1.0 - smoothstep(0.76, 1.0, age))
	var settle := (compression - 0.28 * rebound) * impact
	var lag := sin(TAU * age) * sin(PI * age) * impact
	var drive := thrust + 0.208 * settle + 0.066 * turn_load - 0.065 * tuck
	var exertion := pace * weight * (1.0 - leap) * (1.0 - brake)
	# A fast glance into the bend, followed by shoulders, then the pack.
	add_turn(joints.Spine, drive, bank * 0.031, bank * 0.009)
	add_turn(joints.Chest, 0.016 * sin(hand_time * 4.4) * exertion, bank * 0.012, look * 0.013)
	add_turn(joints.Head, -drive * 0.79, -bank * 0.025, 0.027 * look - 0.023 * bank)
	add_turn(joints.Bag, -thrust * 0.64 + 0.17 * lag - 0.09 * tuck, -bank * 0.018, -bank * 0.033)
	add_turn(joints.Tips, -thrust * 0.73 + 0.18 * lag - 0.13 * tuck, -bank * 0.023, -look * 0.012)
	for j in 2:
		var side := 1.0 if j == 0 else -1.0
		var follow := sin(hand_time * 3.3 + side * 0.74) * exertion
		add_turn(positions[2 + j], 0.046 * follow - 0.19 * settle, -side * 0.16 * (turn_load + settle + tuck), bank * 0.017)
		if tuck > 0.0:
			var ahead := (j == 0) == (strike_phase == 0.0)
			add_turn(leg_chains[j][0], tuck * lerpf(-0.14, -0.29 if ahead else 0.09, sprint), 0.0, 0.0)
	var depth := lerpf(0.155, 0.068, landing_run) * compression * impact
	depth -= 0.012 * rebound * (1.0 - landing_run) * impact
	var shift := Vector3.ZERO
	if spring_mix > 0.0 and not attacking and (moving > 0. or landing > 0. or recoil > 0.001 or airborne):
		var ground := spring_mix * weight * (1.0 - leap) * (1.0 - brake) * (1.0 - landing)
		shift = _stride_pose(pace, ground, spring_mix, sprint * leap * spring_mix, leap_t, lag)
		depth += spring_mix * landing_run * (0.014 * compression - 0.012 * rebound) * impact
	if armed: shift += sword.animate(self,dt)
	var dip := depth - shift.y + (0.048 * turn_load + 0.032 * launch) * (1.0 - leap)
	if armed and sword.press > 0.:
		var hip_y := rig.get_bone_global_pose(joints.Hips).origin.y
		dip = lerpf(dip,hip_y-.403,sword.press)
	absorb(dip,shift,sword.plant_weight if armed else 0.)
	# Preserve authored flight, only lift penetrations.
	var floor_error := 0.0
	for id in soles:
		var foot := rig.get_bone_global_pose(id)
		for v: Vector3 in soles[id]:
			floor_error = minf(floor_error, (foot * v).y)
	if floor_error < 0.0:
		var hips := rig.get_bone_pose_position(joints.Hips)
		hips.z -= floor_error
		rig.set_bone_pose_position(joints.Hips, hips)
	if armed: sword.place(dt)


