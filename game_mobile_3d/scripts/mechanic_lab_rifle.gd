extends Node3D
## Field Set shares one animation bank, audio pool and attachment across models.
const Rocket := preload("res://scripts/mechanic_lab_rocket.gd")
var rocket: Rocket
const Source := preload("res://scripts/mechanic_lab_weapon_source.gd")
const Motion := preload("res://scripts/mechanic_lab_rifle_motion.gd")
const Face := preload("res://scripts/mechanic_lab_rifle_face.gd")
const CombatAudio := preload("res://scripts/mechanic_lab_combat_audio.gd")
const Field := preload("res://scripts/mechanic_lab_field_set.gd")
const FieldFX := preload("res://scripts/mechanic_lab_field_fx.gd")
const ReloadVisual := preload("res://scripts/mechanic_lab_reload_visual.gd")
# Longest local mesh axis / MD2 rest height. The reference spans are
# Bow, Shovel, Sword and The Cross Pollinator, independent of animation or skin.
const MD2_HEIGHT := 2.003417
const SPAN_RATIOS := {
	"Slate": 0.618, "Flint": 0.662, "Moss": 0.706,
	"Copper": 0.772, # Midpoint between Sword and The Cross Pollinator.
	"Birch": 0.838,
}
const UPPER_HASH := "96e2fc2811c55a2c94a011e1ee0e3c806c8bd405dc854d24e8c21c621831bfb8"
# Shared local point baked into all five models by the Field Set exporter.
const HAND_PIVOT := Vector3(0, -0.218, -0.032)
const MANIFEST := "23c7a0294b956fd37caac3e68235c8826251adf44afefaac743975e316f9dc37"
const SHARED := {
	"pulse_frames": 12, "tail_frame": 84,
	"strike": {"strength": 240.0, "angle": 20.0, "stagger": 4.0},
}
const TRIGGER_BUFFER_SECONDS := 0.12
const REACH := 24.0
const CLIP := "LabRifleFire"
# Art-directed translation and tumble of the defeated character only.
# Keep the live hit reaction and the Lab's physics controls independent.
const DEATH_MOTION := {
	"Flint": Vector2(1.28, 1.12), "Copper": Vector2(1.10, 1.04),
	"Birch": Vector2(1.20, 0.94), "Moss": Vector2(1.03, 1.08),
	"Slate": Vector2(0.92, 0.90),
}
var motion := Motion.new()
var face := Face.new()
var field := Field.new()
var stats: Dictionary
var mode := ""
var _modes := {}
var _burst_left := 0
var _reload_duration := 0.0
var _feeds: Array = []
var _feed := 0
var _cycle_cue := 0
var _pulse_seconds := 0.0
var fx: FieldFX
var reload_visual: ReloadVisual
var profile: Dictionary
var _models: Dictionary[String, Mesh] = {}
var _remaining: Dictionary[String, int] = {}
var _selected := ""
var mount: MeshInstance3D
var mesh_index := -1
var capacity := 0
var ammo := 0
var interval := 0.0
var reload_time := -1.0
var _reload_click_sent := false
var shots := 0
var action := ""
var held := false
var _pressed := false
var _track_shot := false
var _lead_yaw := INF
var _cooldown := 0.0
var _shot_age := INF
var _pulse_frame := 0
var _events: Array = []
var _cue := 0
var _serial := 100000000
var _audio
var _arena_floor: Node
var _zombies
var _socket: BoneAttachment3D
var _target: Variant
var _target_tick := -1
var _elevation_sample := 0.0
var _elevation_goal := 0.0
var _last_lane_point := Vector3.INF
var _follow_pitch := INF
var _lowering_shot := false
var _status: Label

static func library() -> String:
	var configured := OS.get_environment("MECHANIC_LAB_GUNS")
	return configured if not configured.is_empty() else OS.get_environment("USERPROFILE").path_join(
		"Desktop/Dev/Blender BackUp/Guns Animation")

static func manifest() -> Dictionary:
	var path := Source.verified_path(library().path_join("MechanicLab"), "profile.json", MANIFEST)
	return {} if path.is_empty() else JSON.parse_string(FileAccess.get_file_as_string(path))

static func icon(catalog: Dictionary, label: String) -> Texture2D:
	if label == Rocket.LABEL:
		return Rocket.icon()
	if catalog.is_empty() or not catalog.models.has(label):
		return null
	var path := Source.verified_path(library().path_join("Field Set/Survivor"), label + " Icon.png", catalog.models[label].icon)
	if path.is_empty():
		return null
	var image := Image.load_from_file(path)
	if image == null:
		return null
	image.resize(24, 24, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(image)

func prepare_model(label: String) -> bool:
	if _models.has(label):
		return true
	var bank := {}
	if not _prepare_model_bank(label, bank):
		return false
	_audio._groups.merge(bank, true)
	return true

func _prepare_model_bank(label: String, bank: Dictionary) -> bool:
	if label == Rocket.LABEL:
		var folder := library().path_join("MechanicLab")
		var decode := WorkerThreadPool.add_task(Rocket.prepare_sounds.bind(folder, bank), true, "Lab rocket sounds")
		_models[label] = Rocket.model()
		WorkerThreadPool.wait_for_task_completion(decode)
		if bank.is_empty():
			field.prepare_sounds("Flint", bank)
		return true
	if not SPAN_RATIOS.has(label) or not profile.models.has(label) or not field.profiles.has(label):
		return false
	var path := Source.verified_path(library().path_join("MechanicLab"), label + ".glb", profile.models[label].sha256)
	if path.is_empty():
		return false
	# Overlap private audio decoding with main-thread GLTF import. Join even
	# on import failure, before accessing the Field Set cache or live mixer.
	var task := WorkerThreadPool.add_task(field.prepare_sounds.bind(label, bank), true, "Lab field sounds")
	var model := Source._load_nearest_model(path)
	WorkerThreadPool.wait_for_task_completion(task)
	if model == null:
		return false
	var node := model.find_child(label, true, false) as MeshInstance3D
	var mesh := node.mesh if node != null else null
	model.free()
	if mesh == null or mesh.get_surface_count() != 1 or mesh.get_aabb().size.is_zero_approx():
		return false
	if bank.is_empty():
		return false
	_models[label] = mesh
	return true

func _display_offset(label: String) -> Transform3D:
	if label == Rocket.LABEL:
		return Transform3D.IDENTITY
	var size: Vector3 = _models[label].get_aabb().size
	var factor := MD2_HEIGHT * float(SPAN_RATIOS[label]) / size[size.max_axis_index()]
	return Transform3D(Basis.from_scale(Vector3.ONE * factor), HAND_PIVOT * (1.0 - factor))

# Hold the standard material variant until the GLB owns it. Texture contents
# do not change the shader, so use an existing icon instead of loading five GLBs.
static func prepare_surface(icon_texture: Texture2D) -> StandardMaterial3D:
	if icon_texture == null:
		return null
	var material := StandardMaterial3D.new()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.albedo_texture = icon_texture
	material.metallic_texture = icon_texture
	material.roughness_texture = icon_texture
	material.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	material.metallic = 1.0
	material.get_rid()
	return material

static func prepare_motion(rig: Skeleton3D, catalog: Dictionary) -> Motion:
	var bank := Motion.new()
	if catalog.is_empty() or not bank.bind_rig(rig, catalog):
		return null
	var result := {}
	_read_motion(bank, catalog, library().path_join("MechanicLab"), result)
	return result.get("motion")

static func _read_motion(bank: Motion, catalog: Dictionary, folder: String, result: Dictionary) -> void:
	var poses := Source.verified_path(folder, "poses.bin", catalog.sha256["poses.bin"])
	var upper := Source.verified_path(folder, "Idle/upper.bin", UPPER_HASH)
	if not poses.is_empty() and bank.read_poses(catalog, poses, upper):
		result.motion = bank

func setup(lab, label: String, prepared: Motion = null) -> bool:
	var folder := library().path_join("MechanicLab")
	profile = manifest()
	_audio = lab.get_node("CombatAudio")
	_arena_floor = lab.get_node("Ground")
	if profile.is_empty() or not field.load_catalog(folder):
		return false
	if prepared != null and prepared.rig == lab.player.skeleton:
		motion = prepared
		if not prepare_model(label):
			return false
	else:
		if not motion.bind_rig(lab.player.skeleton, profile):
			return false
		var result := {}
		var task := WorkerThreadPool.add_task(_read_motion.bind(motion, profile, folder, result), true, "Lab field poses")
		var sounds := {}
		var loaded := _prepare_model_bank(label, sounds)
		WorkerThreadPool.wait_for_task_completion(task)
		if not loaded or result.is_empty():
			return false
		_audio._groups.merge(sounds, true)
	profile.merge(SHARED)
	var actor = lab.player
	face.setup(actor)
	_zombies = lab.get_node("Zombies")
	_status = lab.get_node("CombatHUD/CrossbowAmmo")
	_socket = BoneAttachment3D.new()
	_socket.name = "RifleSocket"
	_socket.bone_name = "J_R_Weapon"
	actor.skeleton.add_child(_socket)
	mount = lab._mount_weapon(_models[label], _socket, "LabRifle", _display_offset(label), HAND_PIVOT)
	mesh_index = actor.render_presenter.meshes.find(mount)
	reload_visual = ReloadVisual.new()
	add_child(reload_visual)
	reload_visual.setup(actor, mount, mesh_index)
	return true

# A launcher uses its own muzzle, projectile and explosion. Allocate the
# shared tracer and casing pools only on the first conventional gun.
func setup_field_fx(lab, mist: StandardMaterial3D) -> void:
	var max_trails := 1
	for entry: Dictionary in field.profiles.values():
		max_trails = maxi(max_trails, int(entry.rays))
	fx = FieldFX.new()
	add_child(fx)
	fx.setup(lab.camera, max_trails, lab.player, mesh_index, mist)
	_audio.prepare_casings(library().path_join("MechanicLab"))
	fx.casing_landed.connect(lab._on_casing_landed)
	fx.stone_struck.connect(_audio.play_field_stone)

func _cue_group(key: String) -> StringName:
	var label := _selected
	if label == Rocket.LABEL and not _audio._groups.has(Field.sound_group(label, "shoot")):
		label = "Flint"
	return Field.sound_group(label, key)

func _sound(key: String, point: Vector3, gain := -15.0) -> void:
	if _audio.enabled:
		# The muzzle onset and confirmed hit can share a tick with a reload
		# or selector click. Protect both while the mixer starts playback.
		var cue := CombatAudio.WeaponCue.TRANSIENT
		if key == "shoot":
			cue = CombatAudio.WeaponCue.LAUNCH
		elif key == "flesh_hit":
			cue = CombatAudio.WeaponCue.CONTACT
		if _selected == Rocket.LABEL and rocket != null and key.begins_with("reload_empty_"):
			gain += rocket.reload_trim_db()
		_audio._play_weapon_cue(_cue_group(key), point, gain, cue)

func preview_sound() -> StringName:
	return _cue_group("shoot")

func _set_mode(value: String) -> void:
	mode = value
	_modes[_selected] = mode
	interval = 60.0 / float(stats.burst.bpm if mode == "burst" else stats.rpm)
	if stats.has("incremental"):
		interval = maxf(interval, stats.incremental.bolt_time)

func restore_fire_mode(value: String) -> bool:
	if _selected.is_empty() or not value in stats.modes:
		return false
	_set_mode(value)
	_update_label()
	return true

func cycle_mode() -> void:
	if held or _burst_left > 0 or reload_time >= 0.0 or stats.modes.size() < 2:
		return
	_set_mode(stats.modes[(stats.modes.find(mode) + 1) % stats.modes.size()])
	_sound("fire_select", mount.global_position)
	_update_label()

func equip(label: String, point: Vector3) -> void:
	if not _selected.is_empty():
		_remaining[_selected] = ammo
		_sound("put_away", point)
	reset(false)
	_selected = label
	motion.launcher = label == Rocket.LABEL
	_audio.field_stone_active = not label.is_empty()
	_audio.prime_field_stone()
	mount.visible = not label.is_empty()
	if label.is_empty():
		return
	mount.mesh = _models[label]
	mount.transform = _display_offset(label)
	reload_visual.select(label)
	if motion.launcher:
		stats = Rocket.STATS
		profile.tip = Rocket.TIP
		if rocket == null:
			rocket = Rocket.new()
			add_child(rocket)
			rocket.setup(_zombies, _audio, get_viewport().get_camera_3d())
	else:
		stats = field.profiles[label]
		profile.strike = SHARED.strike.merged({"death_motion": DEATH_MOTION[label]})
		var edge: Array = profile.models[label].edge
		profile.tip = Vector3(edge[0], edge[1], edge[2])
	capacity = int(stats.capacity)
	_set_mode(_modes.get(label, stats.modes[0]))
	motion.aim_seconds = stats.aim
	ammo = _remaining.get(label, capacity)
	_sound("draw", point)
	_update_label()

func reset(refill: bool) -> void:
	release()
	face.reset()
	_cooldown = 0.0
	motion.reset()
	_follow_pitch = INF
	_lowering_shot = false
	if refill:
		if rocket != null:
			rocket.clear()
		_remaining.clear()
		ammo = capacity
		shots = 0
		if mount.visible:
			_update_label()

func release_inputs() -> void:
	# Losing focus releases the trigger. An accepted reload is autonomous.
	motion.cancel_inspection()
	held = false
	_pressed = false
	_burst_left = 0
	_target = null
	_target_tick = -1
	_elevation_goal = 0.0
	_elevation_sample = 0.0
	_last_lane_point = Vector3.INF
	# Stop steering immediately, but finish recoil and the mechanical cycle.
	_track_shot = false
	_lead_yaw = INF
	if action == "aim":
		action = ""

func release() -> void:
	release_inputs()
	_shot_age = INF
	reload_visual.clear()
	action = ""
	reload_time = -1.0
	if fx != null:
		fx.clear()
	if mount.visible:
		_update_label()

func attack(pressed: bool) -> void:
	# Keep one empty-trigger response per reload without masking repeated feed cues.
	if pressed and not held and ammo == 0 and (reload_time < 0.0 or not _reload_click_sent):
		_reload_click_sent = reload_time >= 0.0 and _audio.enabled
		_sound("dry_fire", mount.global_position)
	if pressed and not held and reload_time >= 0.0 and stats.has("incremental") and ammo > 0:
		_audio.cancel_rifle_reload(_cue_group("reload_"))
		reload_time = -1.0
		_update_label()
	# After the launcher feed, retain one fresh tap through the closing
	# pose. advance() still completes reload and its cues before firing.
	var closing := motion.launcher and ammo > 0 and reload_time >= 0.0 \
		and _reload_duration - reload_time <= TRIGGER_BUFFER_SECONDS
	if pressed and not held and (reload_time < 0.0 or closing) and _burst_left == 0 and _cooldown <= TRIGGER_BUFFER_SECONDS:
		_pressed = true
		_zombies.begin_bow_aim()
	held = pressed

func begin_reload() -> void:
	if reload_time >= 0.0 or ammo == capacity or _burst_left > 0:
		return
	reload_time = 0.0
	_reload_click_sent = false
	_pressed = false
	_shot_age = INF
	var plan := Field.reload_plan(stats, ammo)
	if motion.launcher and _cue_group("shoot") == Field.sound_group("Flint", "shoot"):
		# The legacy bank has two reload events.
		plan.events = [[0.1 * plan.duration, "reload_empty_0"], [0.72 * plan.duration, "reload_empty_1"]]
	_reload_duration = plan.duration
	_events = plan.events
	_feeds = plan.feeds
	_feed = 0
	_cue = 0
	_update_label()

func _update_label() -> void:
	var style := "Tự động" if mode == "auto" else "Đơn"
	if mode == "burst":
		style = "Loạt %d" % int(stats.burst.count)
	var title := "Đang nạp" if reload_time >= 0.0 else _selected + " · " + style
	if motion.launcher and reload_time < 0.0:
		title = _selected
	_status.text = "%s  %d/%d" % [title, ammo, capacity]

func advance(actor, delta: float) -> void:
	var assisted: Rocket.Zombie
	_shot_age += delta
	_cooldown -= delta
	if stats.has("incremental") and _shot_age < INF and ammo > 0:
		var cycle: Array = stats.sequences.bolt
		while _cycle_cue < cycle.size() and _shot_age >= cycle[_cycle_cue][0] * interval:
			_sound(cycle[_cycle_cue][1], actor.global_position + Vector3.UP)
			_cycle_cue += 1
	if ammo == 0 and _cooldown <= 0.000001 and reload_time < 0.0:
		begin_reload()
	var frame := 0.0
	var firing := false
	if reload_time >= 0.0:
		reload_time += delta
		var fraction := reload_time / _reload_duration
		while _feed < _feeds.size() and _feeds[_feed][0] <= reload_time + 0.000001:
			ammo = int(_feeds[_feed][1])
			_feed += 1
			_update_label()
		while _cue < _events.size() and _events[_cue][0] <= reload_time + 0.000001:
			_sound(_events[_cue][1], actor.global_position + Vector3.UP)
			_cue += 1
		action = "reload"
		frame = fraction * profile.clips.reload.count
		if fraction >= 0.999999:
			reload_time = -1.0
			_update_label()
	else:
		var wants_fire := _pressed or _burst_left > 0 or (held and mode == "auto")
		if wants_fire and _cooldown <= 0.000001 and ammo > 0:
			var continuing := _shot_age <= interval + delta + 0.000001
			_cooldown = interval + (minf(_cooldown, 0.0) if continuing else 0.0)
			if mode == "burst":
				if _burst_left == 0:
					_burst_left = mini(ammo, int(stats.burst.count))
				_burst_left -= 1
				if _burst_left == 0:
					_cooldown = maxf(_cooldown, stats.burst.min_interval)
			_pulse_frame = (_pulse_frame + profile.pulse_frames) % profile.tail_frame if continuing else 0
			_shot_age = 0.0
			# Don't stretch a short pose over an entire slow cooldown or
			# rescale a running pulse when the user switches modes.
			_pulse_seconds = minf(interval, float(profile.pulse_frames) / profile.clips.fire.fps)
			_cycle_cue = 0
			_track_shot = true
			_lead_yaw = INF
			firing = true
			_pressed = false
			ammo -= 1
			shots += 1
			_serial += 1
			_update_label()
		# Cycle the authored variations at the profile cadence. Play only
		# the recovery segment once the player stops firing.
		if _shot_age < _pulse_seconds:
			action = "fire"
			frame = _pulse_frame + profile.pulse_frames * _shot_age / _pulse_seconds
		elif _shot_age < _pulse_seconds + (profile.clips.fire.count - profile.tail_frame) / profile.clips.fire.fps:
			action = "fire"
			frame = profile.tail_frame + (_shot_age - _pulse_seconds) * profile.clips.fire.fps
		else:
			action = "aim" if actor.combat_requested else ""
		if actor.combat_requested:
			_lead_yaw = INF
		if action == "fire" and _track_shot and not actor.combat_requested:
			if _target_tick != Engine.get_physics_frames():
				_target = _zombies.track_bow_aim(REACH, actor.velocity)
				_target_tick = Engine.get_physics_frames()
			if _target is Vector3:
				var diff: Vector3 = _target - actor.global_position
				if firing and motion.launcher:
					var locked = _zombies.tracked_ranged_target()
					var origin: Vector3 = actor.global_position + Vector3.UP * 1.25
					var predicted := rocket.crossing_point(locked, origin + diff.normalized() * 0.65)
					if predicted.is_finite():
						diff = predicted - actor.global_position
						assisted = locked
				var yaw := atan2(diff.x, diff.z)
				# Keep the launch pose through the recoil crest. A second animation
				# sample in this same tick must not undo the lead before drawing.
				if assisted != null:
					_lead_yaw = yaw
				elif is_finite(_lead_yaw) and _shot_age < 0.16:
					yaw = lerp_angle(_lead_yaw, yaw, smoothstep(0.045, 0.16, _shot_age))
				actor.visual.rotation.y = yaw if firing else rotate_toward(actor.visual.rotation.y, yaw, actor.ground_turn_rate * delta)
				if actor.hybrid_motion != null:
					actor.hybrid_motion.facing.reset(actor.visual.rotation.y)
	if motion.launcher:
		_update_shoulder_aim(actor, delta)
	face.capture()
	motion.apply(actor, delta, action, frame, _shot_age)
	face.apply(delta, action != "reload" and (actor.combat_requested or held), _shot_age)
	sync_mount()
	if action == "reload":
		reload_visual.advance(reload_time / _reload_duration if reload_time >= 0.0 else 0.0)
	if firing:
		_fire(actor, assisted)

func _update_shoulder_aim(actor, delta: float) -> void:
	# Hold through recoil. Sample the manual lane at 20 Hz for presentation
	# only. The shot still performs its own current-tick obstruction check.
	# Start lifting after the recoil crest. Waiting for the full 600 ms
	# cooldown would force the whole change into the short reload blend.
	var recovering := action == "fire"
	var lowering := recovering and _shot_age > 0.0 and _lowering_shot
	if recovering and _shot_age < (0.23 if lowering else 0.15):
		_last_lane_point = Vector3.INF
		# A new target may change the aim height during the swing. Keep
		# following through recoil without moving the projectile or delaying it.
		if _shot_age > 0.0 and is_finite(_follow_pitch):
			# Ease through the 55 ms pose blend before using the full lift rate.
			var rate := lerpf(2.4, 6.5, smoothstep(0.030, 0.062, _shot_age))
			if lowering:
				# Ease out as recoil finishes so a downward swing cannot
				# reverse into a reload lift in a single physics tick.
				rate *= 1.0 - smoothstep(0.165, 0.22, _shot_age)
			motion.launcher_pitch = move_toward(motion.launcher_pitch, _follow_pitch, rate * delta)
		return
	_elevation_sample -= delta
	var loading := action == "reload" and reload_time >= 0.0 and reload_time < 0.6 * _reload_duration
	if recovering or loading or not actor.combat_requested or _zombies.get_child_count() == 0:
		_last_lane_point = Vector3.INF
		_elevation_goal = 0.0
		_elevation_sample = 0.0
	elif _elevation_sample <= 0.00001:
		var elapsed := 0.05 - _elevation_sample
		_elevation_sample = 0.05
		_elevation_goal = 0.0
		var start: Vector3 = actor.global_position + Vector3.UP * 1.25
		var forward: Vector3 = actor.visual.global_basis.z.normalized()
		if actor.has_aim_point:
			var flat: Vector3 = (actor.aim_point - actor.global_position).slide(Vector3.UP)
			if not flat.is_zero_approx():
				forward = flat.normalized()
		var point: Vector3 = _zombies.manual_elevation_point(actor.manual_aim_base(), start, forward, REACH)
		if point.is_finite():
			var reach := maxf((point - start).dot(forward) - 0.65, 0.1)
			var height := point.y - start.y - 0.34
			# Approximate the same downhill lead without another crowd query.
			# Discard discontinuities when the aim lane changes targets.
			if height < 0.0 and _last_lane_point.is_finite():
				var velocity := (_last_lane_point - point) / elapsed
				if velocity.length_squared() <= 100.0:
					var closing := maxf(velocity.dot(forward), 0.0)
					height *= 1.0 + closing / Rocket.FLIGHT_SPEED
					# Compensate for the sample interval and shoulder follow-through
					# only when approaching quickly enough to outrun the pose.
					reach -= minf(reach * 0.6, closing * 0.065) * smoothstep(0.55, 0.95, -atan2(height, reach))
			_elevation_goal = clampf(atan2(height, reach), -1.38, 0.45)
		_last_lane_point = point
	var response := lerpf(22.0, 36.0, smoothstep(0.62, 1.10, -_elevation_goal))
	var change := (_elevation_goal - motion.launcher_pitch) * (1.0 - exp(-response * delta))
	# Returning to carry also adds the raised barrel angle of the gait.
	var lift_rate := 3.4 if action.is_empty() or loading else 4.5
	if lowering:
		lift_rate *= smoothstep(0.22, 0.28, _shot_age)
	if _last_lane_point.is_finite() and _elevation_goal - motion.launcher_pitch > 0.20:
		lift_rate = 6.4
	motion.launcher_pitch += clampf(change, -6.4 * delta, lift_rate * delta)

func sync_mount() -> void:
	_socket.transform = motion.rig.get_bone_global_pose(_socket.bone_idx)

func _fire(actor, assisted: Rocket.Zombie = null) -> void:
	var start: Vector3 = actor.global_position + Vector3.UP * 1.25
	var direction: Vector3 = actor.visual.global_basis.z.normalized()
	if not actor.combat_requested and _target is Vector3:
		direction = start.direction_to(_target)
	elif actor.has_aim_point:
		var flat: Vector3 = actor.aim_point - actor.global_position
		flat.y = 0.0
		if not flat.is_zero_approx():
			direction = flat.normalized()
	var spread: float = stats.spread.move if actor.current_speed > 0.025 else stats.spread.stand
	if actor.combat_requested:
		spread = stats.spread.aim
	var count := int(stats.rays)
	var space := get_world_3d().direct_space_state
	if actor.combat_requested:
		var aim_point_3d: Vector3 = _zombies.manual_elevation_point(actor.manual_aim_base(), start, direction, REACH)
		if aim_point_3d.is_finite():
			direction = start.direction_to(aim_point_3d)
	# The barrel can clip a corner even when the centre ray clears it.
	# Probe its reach once per trigger, independently of pellet damage.
	var tip := mount.to_global(profile.tip)
	if motion.launcher:
		_sound("shoot", tip, -12.0)
		var bore := mount.global_basis.y.normalized()
		rocket.launch(start, tip, direction, _serial, bore,
				actor.combat_requested and motion.launcher_pitch < 0.0, assisted)
		_follow_pitch = INF
		_lowering_shot = false
		if actor.combat_requested and not rocket.detonated:
			var flight_pitch := asin(clampf(rocket.heading.y, -1.0, 1.0))
			# Compare world angles. The local shoulder pitch includes cant and
			# can differ considerably from the actual bore on steep shots.
			var correction := flight_pitch - asin(clampf(bore.y, -1.0, 1.0))
			if absf(correction) > 0.20:
				_lowering_shot = correction < 0.0
				_follow_pitch = clampf(flight_pitch, -1.38, 0.45)
		return
	var query := PhysicsRayQueryParameters3D.create(start, tip, 1, [actor.get_rid()])
	var cover := space.intersect_ray(query)
	var plane := Plane()
	if not cover.is_empty():
		plane = Plane(cover.normal, cover.position)
	query.collision_mask = 1 | 4
	query.hit_from_inside = true
	_sound("shoot", start, -11.0)
	# The arena base stays at Y=0 even when firing from a ledge.
	fx.burst(mount.global_transform, profile.tip, 0.0,
		shots, DEATH_MOTION[_selected].x * 0.84,
		_audio.playback_generation if _audio.enabled else -1, count > 1,
		_audio.field_stone_active, plane)
	# Sample the full fan before hit reactions change the collision scene.
	# One contact, popup and impulse per zombie, with one audio accent per shot.
	var contacts := {}
	for i in count:
		var path := Field.direction(direction, spread, shots, i, count)
		query.to = start + path * REACH
		var hit := space.intersect_ray(query)
		var end := query.to
		if not hit.is_empty():
			end = hit.position
			var id: int = hit.collider_id
			if not contacts.has(id):
				contacts[id] = {"hit": hit, "path": path, "total": 0.0}
			contacts[id].total += Field.damage_at(stats, start.distance_to(end)) / count
		# A close target can be inside the barrel's reach. Keep its contact
		# and let the first displayed muzzle determine whether a dash fits.
		var stone_normal := Vector3.ZERO
		if hit.get("collider") is StaticBody3D and (hit.collider != _arena_floor or _arena_floor.get_parent()._floor_surface == "stone"):
			stone_normal = hit.normal
		fx.trail(end, not hit.is_empty(), stone_normal, path)
	var sounded := false
	for id in contacts:
		var contact: Dictionary = contacts[id]
		var strike: Dictionary = profile.strike.duplicate()
		strike.damage = maxi(1, roundi(contact.total))
		contact.hit.shot_origin = start
		if _zombies.strike_bolt(contact.hit, contact.path, _serial, strike, CLIP) and not sounded:
			fx.confirm_actor_hit()
			_sound("flesh_hit", contact.hit.position, -15.0)
			sounded = true
