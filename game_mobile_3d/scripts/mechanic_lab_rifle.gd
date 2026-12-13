extends Node3D
## Field Set shares one animation bank, audio pool and attachment across models.
const Source := preload("res://scripts/mechanic_lab_weapon_source.gd")
const Motion := preload("res://scripts/mechanic_lab_rifle_motion.gd")
const MANIFEST := "23c7a0294b956fd37caac3e68235c8826251adf44afefaac743975e316f9dc37"
const SHARED := {
	"pulse_frames": 12, "tail_frame": 84,
	"strike": {"damage": 6, "strength": 240.0, "angle": 20.0, "stagger": 4.0},
}
const REACH := 24.0
const CLIP := "LabRifleFire"
var motion := Motion.new()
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
var shots := 0
var action := ""
var held := false
var _pressed := false
var _cooldown := 0.0
var _shot_age := INF
var _pulse_frame := 0
var _events: Array = []
var _cue := 0
var _serial := 100000000
var _audio
var _zombies
var _socket: BoneAttachment3D
var _target: Variant
var _target_tick := -1
var _streak: MeshInstance3D
var _streak_left := 0.0
var _status: Label

static func library() -> String:
	var configured := OS.get_environment("MECHANIC_LAB_GUNS")
	return configured if not configured.is_empty() else OS.get_environment("USERPROFILE").path_join(
		"Desktop/Dev/Blender BackUp/Guns Animation")

static func manifest() -> Dictionary:
	var path := Source.verified_path(library().path_join("MechanicLab"), "profile.json", MANIFEST)
	return {} if path.is_empty() else JSON.parse_string(FileAccess.get_file_as_string(path))

static func icon(catalog: Dictionary, label: String) -> Texture2D:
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
	if not profile.models.has(label):
		return false
	var path := Source.verified_path(library().path_join("MechanicLab"), label + ".glb", profile.models[label].sha256)
	if path.is_empty():
		return false
	var model := Source._load_nearest_model(path)
	if model == null:
		return false
	var node := model.find_child(label, true, false) as MeshInstance3D
	var mesh := node.mesh if node != null else null
	model.free()
	if mesh == null or mesh.get_surface_count() != 1:
		return false
	_models[label] = mesh
	return true

func setup(lab, label: String) -> bool:
	var folder := library().path_join("MechanicLab")
	profile = manifest()
	if profile.is_empty() or not prepare_model(label):
		return false
	for file: String in profile.sha256:
		if Source.verified_path(folder, file, profile.sha256[file]).is_empty():
			return false
	profile.merge(SHARED)
	var actor = lab.player
	if not motion.setup(actor.skeleton, profile, folder.path_join("poses.bin")):
		return false
	var sounds := {}
	for key: String in profile.sounds:
		var stream := AudioStreamOggVorbis.load_from_file(folder.path_join(key + ".ogg"))
		if stream == null:
			return false
		stream.loop = false
		sounds[StringName("rifle_" + key)] = [stream]
	_audio = lab.get_node("CombatAudio")
	_audio._groups.merge(sounds, true)
	_zombies = lab.get_node("Zombies")
	_status = lab.get_node("CombatHUD/CrossbowAmmo")
	_socket = BoneAttachment3D.new()
	_socket.name = "RifleSocket"
	_socket.bone_name = "J_R_Weapon"
	actor.skeleton.add_child(_socket)
	mount = lab._mount_weapon(_models[label], _socket, "LabRifle", Transform3D.IDENTITY)
	mesh_index = actor.render_presenter.meshes.find(mount)
	capacity = int(profile.capacity)
	ammo = capacity
	interval = 60.0 / float(profile.rpm)
	var line := BoxMesh.new()
	line.size = Vector3(0.019, 0.019, 1.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.75, 0.29)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.43, 0.09)
	mat.emission_energy_multiplier = 2.5
	line.material = mat
	_streak = MeshInstance3D.new()
	_streak.mesh = line
	_streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_streak.hide()
	add_child(_streak)
	return true

func _sound(key: String, point: Vector3, gain := -15.0) -> void:
	if _audio.enabled:
		_audio._play_weapon_cue(StringName("rifle_" + key), point, gain)

func equip(label: String, point: Vector3) -> void:
	if not _selected.is_empty():
		_remaining[_selected] = ammo
		_sound("put_away", point)
	reset(false)
	_selected = label
	mount.visible = not label.is_empty()
	if label.is_empty():
		return
	mount.mesh = _models[label]
	var edge: Array = profile.models[label].edge
	profile.tip = Vector3(edge[0], edge[1], edge[2])
	ammo = _remaining.get(label, capacity)
	_sound("draw", point)
	_update_label()

func reset(refill: bool) -> void:
	release()
	_cooldown = 0.0
	motion.reset()
	if refill:
		_remaining.clear()
		ammo = capacity
		shots = 0
		if mount.visible:
			_update_label()

func release() -> void:
	held = false
	_pressed = false
	action = ""
	reload_time = -1.0
	_target = null
	_target_tick = -1
	_shot_age = INF
	_streak.hide()
	_streak_left = 0.0
	if mount.visible:
		_update_label()

func attack(pressed: bool) -> void:
	if pressed and not held and ammo == 0:
		_sound("dry_fire", mount.global_position)
	if pressed and not held and reload_time < 0.0:
		_pressed = true
		_zombies.begin_bow_aim()
	held = pressed

func begin_reload() -> void:
	if reload_time >= 0.0 or ammo == capacity:
		return
	reload_time = 0.0
	_pressed = false
	_shot_age = INF
	_events = profile.reload["reload_empty" if ammo == 0 else "reload_tactical"]
	_cue = 0
	_update_label()

func _update_label() -> void:
	var title := "Đang nạp" if reload_time >= 0.0 else _selected
	_status.text = "%s  %d / %d" % [title, ammo, capacity]

func advance(actor, delta: float) -> void:
	_streak_left -= delta
	if _streak_left <= 0.0 and _streak.visible:
		_streak.hide()
	_shot_age += delta
	_cooldown -= delta
	if ammo == 0 and _cooldown <= 0.000001 and reload_time < 0.0:
		begin_reload()
	var frame := 0.0
	var firing := false
	if reload_time >= 0.0:
		reload_time += delta
		var fraction := reload_time / motion.duration("reload")
		while _cue < _events.size() and _events[_cue][0] <= fraction:
			_sound(_events[_cue][1], actor.global_position + Vector3.UP)
			_cue += 1
		action = "reload"
		frame = fraction * profile.clips.reload.count
		if fraction >= 0.999999:
			ammo = capacity
			reload_time = -1.0
			_update_label()
	else:
		if (held or _pressed) and _cooldown <= 0.000001 and ammo > 0:
			var continuing := _shot_age <= interval + delta + 0.000001
			_cooldown = interval + (minf(_cooldown, 0.0) if continuing else 0.0)
			_pulse_frame = (_pulse_frame + profile.pulse_frames) % profile.tail_frame if continuing else 0
			_shot_age = 0.0
			firing = true
			_pressed = false
			ammo -= 1
			shots += 1
			_serial += 1
			_update_label()
		# Cycle the authored variations at the profile cadence. Play only
		# the recovery segment once the player stops firing.
		if _shot_age < interval:
			action = "fire"
			frame = _pulse_frame + profile.pulse_frames * _shot_age / interval
		elif _shot_age < interval + (profile.clips.fire.count - profile.tail_frame) / profile.clips.fire.fps:
			action = "fire"
			frame = profile.tail_frame + (_shot_age - interval) * profile.clips.fire.fps
		else:
			action = "aim" if actor.combat_requested else ""
		if action == "fire" and not actor.combat_requested:
			if _target_tick != Engine.get_physics_frames():
				_target = _zombies.track_bow_aim(REACH, actor.velocity)
				_target_tick = Engine.get_physics_frames()
			if _target is Vector3:
				var diff: Vector3 = _target - actor.global_position
				var yaw := atan2(diff.x, diff.z)
				actor.visual.rotation.y = yaw if firing else rotate_toward(actor.visual.rotation.y, yaw, actor.ground_turn_rate * delta)
				if actor.hybrid_motion != null:
					actor.hybrid_motion.facing.reset(actor.visual.rotation.y)
	motion.apply(actor, delta, action, frame)
	sync_mount()
	if firing:
		_fire(actor)

func sync_mount() -> void:
	_socket.transform = motion.rig.get_bone_global_pose(_socket.bone_idx)

func _fire(actor) -> void:
	var start: Vector3 = actor.global_position + Vector3.UP * 1.25
	var direction: Vector3 = actor.visual.global_basis.z.normalized()
	if not actor.combat_requested and _target is Vector3:
		direction = start.direction_to(_target)
	elif actor.has_aim_point:
		var flat: Vector3 = actor.aim_point - actor.global_position
		flat.y = 0.0
		if not flat.is_zero_approx():
			direction = flat.normalized()
	var end := start + direction * REACH
	# Cast from the character, so cover or a nearby enemy inside the prop
	# silhouette cannot be skipped by the visual tip.
	var query := PhysicsRayQueryParameters3D.create(start, end, 1 | 4, [actor.get_rid()])
	query.hit_from_inside = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	_sound("shoot", start, -11.0)
	if not hit.is_empty():
		end = hit.position
		if _zombies.strike_bolt(hit, direction, _serial, profile.strike, CLIP):
			_sound("flesh_hit", end, -15.0)
	var tip := mount.to_global(profile.tip)
	if (end - tip).dot(direction) <= 0.0:
		return
	_streak.global_position = (tip + end) * 0.5
	_streak.global_basis = Basis.looking_at(end - tip, Vector3.UP).scaled_local(Vector3(1, 1, tip.distance_to(end)))
	_streak.show()
	_streak_left = 0.04
