extends Node3D
## The Cross Pollinator (MD2 RapidCrossbow_Unique1).

signal ammo_changed(amount: int)
signal bolt_impact(hit: Dictionary, direction: Vector3, serial: int)
signal target_impact_presented(hit: Dictionary, direction: Vector3, serial: int)
signal impact_presented(hit: Dictionary)
signal shot_fired(origin: Vector3)
signal bolt_launched(bolt: Node3D, charged: bool)
signal bolt_ended(bolt: Node3D)

const Source := preload("res://scripts/mechanic_lab_weapon_source.gd")
const SOURCE_GAIT_PATH := "res://scenes/dev/actions_stuff_research/md2_sabre_prototype_v001/source_gait.gd"
const DIRECTORY := Source.EQUIPMENT + "RapidCrossbow/RapidCrossbow_Unique/"
const CLIPS := Source.ANIMATIONS + "Weapons_Ranged/Crossbow/"
const LIBRARY := &"private_cross_pollinator"
const LOCOMOTION_LIBRARY := &"private_cross_pollinator_locomotion"
const CLIP_BAKE_FPS := 30.0
const SHOT := "NativeCrossPollinatorShot"
const RECOVERY := "NativeCrossPollinatorRecovery"
const AMMO_MAX := 25
const AIM_RANGE := 7.5
# RapidCrossbow_Unique1 base period, with HairtriggerUnique's +40% attack speed.
const ATTACK_PERIOD := 0.2 / 1.4
# At 18/30 s the source recoil has returned to its raised aim pose.
const RECOIL_END := 18.0 / 30.0
const RECHARGE_DELAY := 1.0
const RECHARGE_PERIOD := 0.8
const BOLT_SPEED := 35.0
# The live Polaris movement component sweeps a SphereComponent of 10 cm.
const BOLT_RADIUS := 0.10
const BOLT_MESH_SCALE := 0.7
# NS_ArrowTrail's Trail emitter initializes a world-space ribbon.
const TRAIL_SHADER := preload("res://materials/mechanic_lab_polaris_trail.gdshader")
const EMBEDDED_SHADER := preload("res://materials/mechanic_lab_embedded_arrow.gdshader")
const ImpactSparks := preload("res://scripts/mechanic_lab_polaris_impact.gd")
const TRAIL_LIFETIME := 0.30
const TRAIL_WIDTH := 0.08
const NEON_TRAIL_SCALE := 2.6
const TRAIL_CONTACT_BLEND_DISTANCE := 2.0 * BOLT_RADIUS
const CHARGED_TRAIL_WIDTH := 0.16
const TRAIL_ALPHA_END := 0.60
const TRAIL_FADE_END_AGE := TRAIL_ALPHA_END * TRAIL_LIFETIME
# NS_ArrowTrail's 48-sample opacity LUT bridges the change of slope
# between samples 15 and 16. The samples on either side are collinear.
const TRAIL_ALPHA_BLEND_START := TRAIL_ALPHA_END * 15.0 / 47.0
const TRAIL_ALPHA_BLEND_END := TRAIL_ALPHA_END * 16.0 / 47.0
# BP_ArrowProp uses the same source mesh, scaled to 0.6 with a -6 cm offset.
const EMBEDDED_SCALE := 0.6
const EMBEDDED_OFFSET := 0.06
const EMBEDDED_MUZZLE_BODY_CLEARANCE := 0.28
const EMBEDDED_WOBBLE_SECONDS := 1.0
const EMBEDDED_WOBBLE_SCALE := 10.0
const EMBEDDED_CAPACITY := 24
const CONTACT_PROBE_DISTANCE := 0.0001
const EDGE_CONTACT_REFINEMENT_STEPS := 9
const BOLT_LIFETIME := 5.0
const WORLD_MASK := 1
const TARGET_MASK := 4
const BOLT_MASK := WORLD_MASK | TARGET_MASK
const STRIKE := {"damage": 8, "strength": 400.0, "angle": 25.0, "stagger": 8.1}
const ACTION_HASH := "09471c7fa549624245482513aefd2e2f8fa35a18152dfb9b23b04baabd4e65d0"
# BP_AlexCharacter: both Polaris meshes have +16 cm on UE Z at their
# respective left-weapon sockets. The GLB coordinate conversion maps it to +Y.
const MESH_OFFSET := Vector3(0.0, 0.16, 0.0)
const MUZZLE := Vector3(0.0, 0.075, 0.65)
# The source montage blends out over 0.25 s. Allow another 0.05 s in the Lab
# for the muzzle to follow the full-body handoff from raised aim to low carry.
const BLEND_OUT_SECONDS := 0.30
const LOCOMOTION := {
	"Idle": ["Player_Crossbow_Idle", 80, "5efd6e1c0d15066ab98c1bd31262b499435e125512a75a972ee87f1a74bd222a"],
	"Walk": ["Player_Crossbow_Walk", 26, "a291db024a4b3d10ec01ecc66b068c364fb8bc22d8a245150cbd69dce1af2e9c"],
	"Run": ["Player_Crossbow_Run", 13, "174a96fe4e65ea7e3d775beb5c51f5bd65e88d7761d46c7940e6b2ef509287f3"],
	"JumpTakeoff": ["Player_Crossbow_Jump", 11, "4a09c04eecc2baea728fc16d94532cf805fd830768189b6629a9b7975594bcee"],
	"JumpAirborne": ["Player_Crossbow_Jump_Loop", 25, "76266b95a62c0290ab3f38b25058e7fdc467d3c4c0b02db48329680d7a5fc2d2"],
	"JumpLanding": ["Player_Crossbow_Jump_Land", 9, "6df8515495b431b0c95e8a1daa84e9494c4cc06ae83a75e5fee894921b57b24d"],
}

var ammo := AMMO_MAX
var bolt_mesh: Mesh
var _recharge_remaining := 0.0
var _bolts: Array[Dictionary] = []
var _trails: Array[Dictionary] = []
var _pending_launches: Array[Dictionary] = []
var _pending_impacts: Array[Dictionary] = []
var _trail_mesh := ImmediateMesh.new()
var _trail_renderer: MeshInstance3D
var _trail_alpha_scale := 1.0
var impact_sparks: ImpactSparks
var neon_combat := false
var _embedded_shaft_length := 1.0
var spark_cover: Callable
var _sweep_query := PhysicsShapeQueryParameters3D.new()
var _edge_contact_shape := CapsuleShape3D.new()
var _edge_contact_query := PhysicsShapeQueryParameters3D.new()
var _flight_cover_query := PhysicsRayQueryParameters3D.new()
var _flight_cover_material: ShaderMaterial
var _flight_nose_reach := 0.0
var _embedded: MultiMesh
var _embedded_arrows: Array[Dictionary] = []
var _combat_audio: Node

static func icon() -> Texture2D:
	return Source.icon(DIRECTORY, "T_UI_RapidCrossbow_Unique_Icon",
		"0e457446c6ee40d65f7da6cc302602d7b96ac49f5f54bcbb38a7a20fbe77ae18")

static func load_mesh(actor: CharacterBody3D, root: String, recoil: bool) -> Mesh:
	var name := "SM_RapidCrossbow_Unique_F0" if recoil else "SM_RapidCrossbow_Unique_F1"
	var hash_value := "2a6f17f938b81f9c91a072b37dcbf6dabbed15999f7521437706fbe06037a6bc" if recoil \
		else "189bc26ff1e69cbe3175003c4e655d0dd3b659df85c99a14ecbf0124fb10b3af"
	return Source.load_mesh(actor, root, DIRECTORY, name, hash_value, "T_RapidCrossbow_Unique",
		"fcd97771bd152d8f3f1c772984de98eca0c68d0d48b9de0e8ac1a3bc4d64e501")

static func load_bolt(actor: CharacterBody3D, root: String) -> Mesh:
	return Source.load_mesh(actor, root, Source.SOURCE + "Actors/Equipment/RangedWeapons/Projectiles/",
		"SM_Arrow", "b68f888b24264d7db5b1fc1fe48852f33761cccc44e71ba7a65820f148cb33c3",
		"T_Arrow", "f0bf1ee4c8f45d2361fc73d0635bd8ac5ff9a10d0f63e5759959bef5e77bbd5d")

static func shot_clip_entry(root: String) -> Dictionary:
	return Source.clip(root, CLIPS, "Player_CrossBow_Action", SHOT, 31, ACTION_HASH, "attack")

static func combat_profile(root: String) -> Dictionary:
	var result := Source.profile()
	var attack := shot_clip_entry(root)
	var recovery := attack.duplicate()
	recovery.semantic = RECOVERY
	recovery.category = "recovery"
	result.additional_clips.append_array([attack, recovery])
	var shot := Source.window(attack, recovery, 1.0, 1.0 / 120.0, 1.0 / 60.0, ATTACK_PERIOD)
	shot.attack_duration = ATTACK_PERIOD
	shot.recovery_duration = RECOIL_END - ATTACK_PERIOD
	# The source has one shot animation. Combo reuses that slot for every round.
	result.windows = [shot, shot, shot]
	return result

static func interpolate_shot_poses(actor: CharacterBody3D) -> void:
	for key in [SHOT, RECOVERY]:
		var clip: Dictionary = actor.clips[key]
		var animation: Animation = actor.animation_player.get_animation(clip.action)
		for track in animation.get_track_count():
			var type := animation.track_get_type(track)
			if type != Animation.TYPE_POSITION_3D and type != Animation.TYPE_ROTATION_3D:
				continue
			# The verified shot is baked at its authored 30 Hz. Keep the
			# continuous pose interpolation used by the runtime.
			animation.track_set_interpolation_type(track, Animation.INTERPOLATION_LINEAR)

static func locomotion_entries(root: String) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for slot: String in LOCOMOTION:
		var source: Array = LOCOMOTION[slot]
		var is_jump := slot.begins_with("Jump")
		var category := "jump" if is_jump else ("idle" if slot == "Idle" else "locomotion")
		entries.append(Source.clip(root, CLIPS, source[0], "NativeCrossPollinator" + slot, source[1],
			source[2], category, not is_jump or slot == "JumpAirborne"))
	return entries

static func load_locomotion(actor: CharacterBody3D, root: String) -> Dictionary:
	if not OS.has_feature("editor") or not ResourceLoader.exists(SOURCE_GAIT_PATH):
		return {}
	var gait_source := load(SOURCE_GAIT_PATH) as Script
	if not actor._load_private_clip_library(locomotion_entries(root), LOCOMOTION_LIBRARY):
		return {}
	var slots := {}
	for slot: String in LOCOMOTION:
		slots[slot] = actor.clips["NativeCrossPollinator" + slot]
	slots.CombatReady = slots.Idle
	slots.InspectWeapon = slots.Idle
	var samples: Array[Dictionary] = []
	var keys := ["Idle", "Walk", "Run"]
	var inputs := [0.0, 0.3, 1.2]
	for i in keys.size():
		var clip: Dictionary = slots[keys[i]]
		samples.append({"semantic": keys[i], "source_name": clip.source_name,
			"input": inputs[i], "duration": clip.duration, "rate": 1.0})
	var gait: RefCounted = gait_source.new()
	if not gait.setup(actor.skeleton, actor.animation_player, slots, {
		"schema": "md2-private-source-gait/1", "base_speed_cm_s": 700.0, "input_floor": 0.2, "samples": samples,
	}):
		return {}
	return {"clips": slots, "gait": gait}

func _ready() -> void:
	ammo = _ammo_capacity()
	var sphere := SphereShape3D.new()
	sphere.radius = BOLT_RADIUS
	_sweep_query.shape = sphere
	_edge_contact_shape.radius = BOLT_RADIUS
	_edge_contact_query.shape = _edge_contact_shape
	_flight_cover_query.collision_mask = WORLD_MASK
	_trail_renderer = _make_trail_renderer(_trail_mesh)
	_trail_renderer.name = "ArrowTrail"
	_trail_renderer.hide()
	add_child(_trail_renderer)
	var sparks := ImpactSparks.new()
	sparks.name = "ArrowImpactSparks"
	if sparks.setup(Source.research_root()):
		impact_sparks = sparks
		add_child(sparks)
	else:
		sparks.free()
	if bolt_mesh != null:
		_embedded_shaft_length = EMBEDDED_OFFSET - bolt_mesh.get_aabb().position.x * EMBEDDED_SCALE
		_embedded = MultiMesh.new()
		_embedded.transform_format = MultiMesh.TRANSFORM_3D
		_embedded.use_custom_data = true
		_embedded.mesh = bolt_mesh
		_embedded.instance_count = EMBEDDED_CAPACITY
		_embedded.visible_instance_count = 0
		var renderer := MultiMeshInstance3D.new()
		renderer.name = "EmbeddedArrows"
		renderer.multimesh = _embedded
		renderer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var source := bolt_mesh.surface_get_material(0) as BaseMaterial3D if bolt_mesh.get_surface_count() == 1 else null
		if source != null and source.albedo_texture != null:
			var embedded_material := ShaderMaterial.new()
			embedded_material.shader = EMBEDDED_SHADER
			embedded_material.set_shader_parameter(&"arrow_texture", source.albedo_texture)
			embedded_material.set_shader_parameter(&"pivot_x", EMBEDDED_OFFSET / EMBEDDED_SCALE)
			renderer.material_override = embedded_material
			_flight_cover_material = embedded_material.duplicate()
			_flight_cover_material.set_shader_parameter(&"flying", true)
			_flight_nose_reach = bolt_mesh.get_aabb().end.x * BOLT_MESH_SCALE
		add_child(renderer)
	set_physics_process(false)

static func _make_trail_renderer(surface: ImmediateMesh) -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = TRAIL_SHADER
	var renderer := MeshInstance3D.new()
	renderer.mesh = surface
	renderer.material_override = material
	renderer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return renderer

static func make_trail_pipeline_sample() -> MeshInstance3D:
	# The first visible trail uses an ImmediateMesh with UV and color channels.
	var surface := ImmediateMesh.new()
	surface.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for point in [Vector3(-0.1, 0.0, 0.0), Vector3(0.1, 0.0, 0.0), Vector3(0.0, 0.2, 0.0)]:
		surface.surface_set_uv(Vector2(0.5, 0.0))
		surface.surface_set_color(Color(1.0, 1.0, 1.0, 0.0))
		surface.surface_add_vertex(point)
	surface.surface_end()
	var sample := _make_trail_renderer(surface)
	sample.name = "ArrowTrailPipelineSample"
	return sample

func fire(origin: Vector3, direction: Vector3, serial: int, clearance_start: Vector3, launch_sample := -1.0) -> bool:
	return _fire_projectile(origin, direction, serial, clearance_start, BOLT_SPEED, STRIKE, false, launch_sample)

func setup_launch_audio(audio: Node) -> void:
	_combat_audio = audio
	bolt_ended.connect(audio.stop_projectile_flight)

func _launch_audio_generation() -> int:
	if is_instance_valid(_combat_audio) and _combat_audio.enabled:
		return _combat_audio.playback_generation
	return -1

func _play_release_audio(point: Vector3) -> void:
	_combat_audio.crossbow_fired(point)

func _flight_audio_group(_charged: bool) -> StringName:
	return &"crossbow_flight"

func has_clear_aim_path(point: Vector3, muzzle: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	_flight_cover_query.from = muzzle
	_flight_cover_query.to = point
	var wall := space.intersect_ray(_flight_cover_query)
	if not wall.is_empty():
		# The sphere touches terrain no later than its centre ray. A target
		# outside the swept volume up to that ray hit cannot intercept first.
		var to_wall: Vector3 = wall.position - muzzle
		var distance := to_wall.length()
		if distance > CONTACT_PROBE_DISTANCE:
			_edge_contact_query.collision_mask = TARGET_MASK
			_edge_contact_query.transform.basis = Basis(Quaternion(Vector3.UP, to_wall / distance))
			if _edge_contact_at(space, muzzle, to_wall, distance, 1.0).is_empty():
				return false
	var hit := _sweep_bolt(space, muzzle, point, BOLT_MASK)
	# A living target can intercept the bolt before a wall behind it.
	var collider := hit.get("collider") as CollisionObject3D
	return hit.is_empty() or (collider != null and (collider.collision_layer & WORLD_MASK) == 0)

func _fire_projectile(origin: Vector3, direction: Vector3, serial: int, clearance_start: Vector3,
		speed: float, strike: Dictionary = STRIKE, charged := false, launch_sample := -1.0,
		close_point := Vector3.INF) -> bool:
	if ammo == 0:
		return false
	ammo -= 1
	_recharge_remaining = RECHARGE_DELAY + _ammo_recharge_period()
	ammo_changed.emit(ammo)
	shot_fired.emit(origin)
	var timed := launch_sample >= 0.0
	var generation := _launch_audio_generation()
	var launch := {"origin": origin, "sample_time": launch_sample, "audio_generation": generation}
	if timed:
		_pending_launches.append(launch)
	elif generation >= 0:
		_play_release_audio(origin)
	var space := get_world_3d().direct_space_state
	var obstruction := _sweep_bolt(space, clearance_start, origin, BOLT_MASK)
	var impact_direction := direction
	if obstruction.is_empty() and close_point.is_finite():
		obstruction = _sweep_bolt(space, clearance_start, close_point, BOLT_MASK)
		impact_direction = clearance_start.direction_to(close_point)
	if not obstruction.is_empty():
		var terrain := _is_terrain_hit(obstruction)
		var muzzle_path := origin - clearance_start
		if not terrain and direction.dot(muzzle_path) < 0.0:
			# Assisted aim can point back from the muzzle to a close target.
			# Contact is on the outward path before the shot gains that heading.
			impact_direction = muzzle_path.normalized()
		var prop_direction := impact_direction
		if terrain and prop_direction.dot(obstruction.normal) >= 0.0:
			# The clearance sweep can reach a side wall while the shot aims away.
			prop_direction = muzzle_path.normalized()
		var shaft_room := INF
		if terrain:
			var to_surface: Vector3 = obstruction.position - clearance_start
			shaft_room = maxf(0.0, to_surface.dot(prop_direction) - EMBEDDED_MUZZLE_BODY_CLEARANCE)
		if timed:
			var impact := _queue_impact(obstruction, impact_direction, charged, terrain, 0.0, 0.0)
			impact.serial = serial
			impact.release_time = launch_sample
			if terrain:
				impact.prop_direction = prop_direction
				impact.shaft_room = shaft_room
			obstruction.defer_feedback = not terrain
		else:
			_spawn_impact_sparks(obstruction, impact_direction, 0.0, charged)
			if terrain:
				_embed_on_terrain(obstruction, prop_direction, Engine.get_process_frames(), -1.0, shaft_room)
		if not terrain:
			obstruction.shot_origin = clearance_start
		_report_impact(obstruction, impact_direction, serial, strike)
		set_physics_process(true)
		return true
	var bolt := MeshInstance3D.new()
	bolt.mesh = bolt_mesh
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if timed:
		# The Lab root opts out of scene interpolation. The flying mesh
		# remains in the interpolation pass while the camera cannot see it.
		bolt.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
		bolt.layers = 0
	add_child(bolt)
	bolt.global_position = origin
	bolt.look_at(origin + direction, Vector3.UP if absf(direction.y) < 0.999 else Vector3.FORWARD, true)
	bolt.rotate_object_local(Vector3.UP, -PI * 0.5)
	bolt.scale = Vector3.ONE * BOLT_MESH_SCALE
	bolt.reset_physics_interpolation()
	_clip_flying_nose(bolt, direction, space)
	var trail := {"origin": origin, "direction": direction, "distance": 0.0, "speed": speed,
		"stopped": false, "tail_age": 0.0, "charged": charged, "launch_pending": timed,
		"timed": timed, "flight_mesh": bolt if timed else null}
	_trails.append(trail)
	_bolts.append({"node": bolt, "direction": direction, "speed": speed, "life": BOLT_LIFETIME,
		"serial": serial, "trail": trail, "strike": strike, "shot_origin": clearance_start,
		"shot_tick": Engine.get_physics_frames()})
	if timed:
		launch.merge({"node": bolt, "trail": trail, "charged": charged})
	set_physics_process(true)
	bolt_launched.emit(bolt, charged)
	if not timed and generation >= 0 and generation == _launch_audio_generation():
		_combat_audio.start_projectile_flight(bolt, _flight_audio_group(charged))
	return true

func present_projectiles(display_time: float) -> void:
	var new_flights: Array[Dictionary] = []
	var index := 0
	while index < _pending_launches.size():
		var launch := _pending_launches[index]
		if display_time + 0.000001 < launch.sample_time:
			index += 1
			continue
		var audio_ready: bool = launch.audio_generation >= 0 and launch.audio_generation == _launch_audio_generation()
		if audio_ready:
			_play_release_audio(launch.origin)
		if launch.has("node"):
			if is_instance_valid(launch.node) and not launch.node.is_queued_for_deletion():
				launch.node.layers = 1
				if audio_ready:
					new_flights.append(launch)
			launch.trail.launch_pending = false
		_pending_launches.remove_at(index)
	var shown_tick := float(Engine.get_physics_frames()) - 1.0 + Engine.get_physics_interpolation_fraction()
	_present_impacts(display_time, shown_tick)
	# A shot can reach its target before any flight frame has been drawn.
	# Keep its release and impact cues without starting a one-frame flyby.
	for launch in new_flights:
		if is_instance_valid(launch.node) and not launch.node.is_queued_for_deletion() \
				and launch.audio_generation == _launch_audio_generation():
			_combat_audio.start_projectile_flight(launch.node, _flight_audio_group(launch.charged))
	if impact_sparks != null:
		impact_sparks.present(shown_tick)
	if not _embedded_arrows.is_empty() and _embedded_arrows.any(func(arrow: Dictionary): return arrow.start_tick >= 0.0):
		_update_embedded_arrows(0.0, -1, shown_tick)
	if not _trails.is_empty():
		_update_trails(shown_tick)

func reset() -> void:
	for bolt: Dictionary in _bolts:
		_remove_bolt(bolt.node)
	for impact in _pending_impacts:
		if is_instance_valid(impact.get("node")):
			_remove_bolt(impact.node)
	_bolts.clear()
	_trails.clear()
	_pending_launches.clear()
	_pending_impacts.clear()
	_trail_mesh.clear_surfaces()
	_trail_renderer.hide()
	if impact_sparks != null:
		impact_sparks.clear()
	_embedded_arrows.clear()
	if _embedded != null:
		_embedded.custom_aabb = AABB()
		_embedded.visible_instance_count = 0
	_recharge_remaining = 0.0
	ammo = _ammo_capacity()
	ammo_changed.emit(ammo)
	set_physics_process(false)

func _physics_process(delta: float) -> void:
	var capacity := _ammo_capacity()
	if ammo < capacity:
		_recharge_remaining -= delta
		if _recharge_remaining <= 0.000001:
			_recharge_remaining += _ammo_recharge_period()
			ammo += 1
			ammo_changed.emit(ammo)
	var space := get_world_3d().direct_space_state
	var render_frame := Engine.get_process_frames()
	for trail in _trails:
		if trail.stopped and not trail.has("stop_tick") and trail.stop_frame != render_frame:
			trail.tail_age += delta
	var finished: Array[Dictionary] = []
	for index in range(_bolts.size() - 1, -1, -1):
		var bolt := _bolts[index]
		var node: MeshInstance3D = bolt.node
		var start := node.global_position
		var speed: float = bolt.speed
		var travel_time := minf(delta, bolt.life)
		var end := start + Vector3(bolt.direction) * speed * travel_time
		var hit := _sweep_bolt(space, start, end, BOLT_MASK)
		var trail: Dictionary = bolt.trail
		var direction: Vector3 = bolt.direction
		bolt.life -= delta
		if hit.is_empty() and bolt.life > 0.000001:
			node.global_position = end
			trail.distance += start.distance_to(end)
			_clip_flying_nose(node, direction, space)
			continue
		_bolts.remove_at(index)
		var endpoint: Vector3 = hit.get("position", end)
		var travel := (endpoint - start).dot(direction)
		bolt.distance = trail.distance + clampf(travel, 0.0, start.distance_to(end) + BOLT_RADIUS)
		# A sweep can hit early or end partway through a tick when its lifetime expires.
		bolt.remainder = delta - travel_time * float(hit.get("motion_fraction", 1.0))
		bolt.hit = hit
		bolt.start = start
		finished.append(bolt)
	# Removing from the array in reverse is independent of the order in which
	# the sweeps make contact. Use the swept time for damage and presentation.
	if finished.size() > 1:
		finished.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return a.serial < b.serial if a.remainder == b.remainder else a.remainder > b.remainder)
	for bolt in finished:
		_finish_projectile_flight(bolt, delta, render_frame)
	if not _embedded_arrows.is_empty() and _embedded_arrows.any(func(arrow: Dictionary): return arrow.start_tick < 0.0):
		_update_embedded_arrows(delta, render_frame)
	# Untimed callers can inspect a trail directly after a physics step.
	# Player shots only upload the mesh when the next frame is presented.
	if _trails.any(func(trail: Dictionary): return not trail.timed):
		_update_trails()
	var sparks_active := impact_sparks != null and impact_sparks.advance(delta, true)
	if ammo == capacity and _bolts.is_empty() and _pending_impacts.is_empty() \
			and _embedded_arrows.is_empty() and _trails.is_empty() and not sparks_active:
		set_physics_process(false)

func _ammo_capacity() -> int:
	return AMMO_MAX

func _ammo_recharge_period() -> float:
	return RECHARGE_PERIOD

func _report_impact(hit: Dictionary, direction: Vector3, serial: int, _strike: Dictionary) -> void:
	bolt_impact.emit(hit, direction, serial)

func _finish_projectile_flight(bolt: Dictionary, delta: float, render_frame: int) -> void:
	var hit: Dictionary = bolt.hit
	var trail: Dictionary = bolt.trail
	var node: MeshInstance3D = bolt.node
	var direction: Vector3 = bolt.direction
	var remainder: float = bolt.remainder
	var distance: float = bolt.distance
	var terrain := not hit.is_empty() and _is_terrain_hit(hit)
	if trail.timed:
		var tick_start := float(Engine.get_physics_frames()) - 1.0
		var impact_tick := tick_start + 1.0 - remainder / delta
		var impact := _queue_impact(hit, direction, trail.charged, terrain, impact_tick, remainder)
		impact.merge({"node": node, "trail": trail, "start": bolt.start, "tick_start": tick_start,
			"distance_at_start": trail.distance, "distance": distance, "step_seconds": delta, "serial": bolt.serial})
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		if terrain:
			_mask_flying_nose(node, hit.position, hit.normal)
		elif not hit.is_empty():
			hit.defer_feedback = true
	else:
		_stop_trail(trail, distance, hit, terrain, remainder, render_frame)
		_remove_bolt(node)
		if terrain:
			_embed_on_terrain(hit, direction, render_frame)
		if not hit.is_empty():
			_spawn_impact_sparks(hit, direction, remainder, trail.charged)
	if not hit.is_empty():
		if not terrain:
			hit.shot_origin = bolt.shot_origin
			hit.shot_tick = bolt.shot_tick
		_report_impact(hit, direction, bolt.serial, bolt.strike)

func set_impact_spark_quality(opacity: float, duration: float, scale: float) -> void:
	if impact_sparks == null:
		return
	impact_sparks.set_opacity(opacity)
	impact_sparks.duration_scale = duration
	if scale <= 0.0 and impact_sparks.spawn_count_scale > 0.0:
		# Keep the impact itself queued for audio and hit feedback.
		for impact in _pending_impacts:
			impact.erase("cover")
			impact.erase("cover_query")
			impact.erase("living_capsule")
	impact_sparks.spawn_count_scale = scale

func _spawn_impact_sparks(hit: Dictionary, direction: Vector3, age: float, charged: bool) -> void:
	if impact_sparks != null and impact_sparks.spawn_count_scale > 0.0:
		var cover_query := _spark_cover_query(hit)
		var cover: Dictionary = spark_cover.call(cover_query) if not cover_query.is_empty() else {}
		var terrain := _is_terrain_hit(hit)
		var capsule := null if terrain else _living_scatter_capsule(hit)
		impact_sparks.burst(hit.position, direction, hit.normal, age, terrain, charged, cover,
			false, -1.0, cover_query, capsule)

func _living_scatter_capsule(hit: Dictionary) -> ImpactSparks.ContactCapsule:
	var collider = hit.get("collider")
	if not is_instance_valid(collider) or not collider.has_method("contact_capsule_dimensions"):
		return null
	return ImpactSparks.ContactCapsule.new(collider.combat_center(), collider.contact_capsule_dimensions())

func _spark_cover_query(hit: Dictionary) -> Dictionary:
	if not spark_cover.is_valid():
		return {}
	# Keep just the information needed to query cover after the receiver disappears.
	return {"position": hit.position, "rid": hit.get("rid", RID()), "shape": hit.get("shape", -1)}

func refresh_flight_cover() -> void:
	if _bolts.is_empty():
		return
	var space := get_world_3d().direct_space_state
	for bolt in _bolts:
		_clip_flying_nose(bolt.node, bolt.direction, space)

func refresh_impact_cover() -> void:
	if impact_sparks == null or not spark_cover.is_valid():
		return
	for impact in _pending_impacts:
		if impact.has("cover_query"):
			impact.cover = spark_cover.call(impact.cover_query)
	impact_sparks.refresh_cover(spark_cover)

func _queue_impact(hit: Dictionary, direction: Vector3, charged: bool, terrain: bool, tick: float,
		remainder: float) -> Dictionary:
	var impact := {"hit": hit, "direction": direction, "charged": charged, "terrain": terrain, "tick": tick,
		"remainder": remainder}
	if not hit.is_empty():
		if impact_sparks != null and impact_sparks.spawn_count_scale > 0.0:
			var cover_query := _spark_cover_query(hit)
			impact.cover = spark_cover.call(cover_query) if not cover_query.is_empty() else {}
			if not cover_query.is_empty():
				impact.cover_query = cover_query
			if not terrain:
				# Capture the live collider before damage can switch the target to ragdoll.
				impact.living_capsule = _living_scatter_capsule(hit)
		hit.presentation_pending = true
	_pending_impacts.append(impact)
	return impact

func _present_impacts(display_time: float, shown_tick: float) -> void:
	if _pending_impacts.is_empty():
		return
	# Like the player pose, the projectile image interpolates the last
	# completed physics interval. The clock also survives a weapon switch.
	var finished := 0
	var index := 0
	while index < _pending_impacts.size():
		var impact := _pending_impacts[index]
		var ready: bool = display_time + 0.000001 >= impact.release_time if impact.has("release_time") \
			else shown_tick + 0.000001 >= impact.tick
		if not ready:
			if impact.has("node"):
				var elapsed: float = maxf(0.0, shown_tick - float(impact.tick_start)) * impact.step_seconds
				var travel: float = impact.trail.speed * elapsed
				impact.node.global_position = Vector3(impact.start) + Vector3(impact.direction) * travel
				impact.trail.distance = float(impact.distance_at_start) + travel
			index += 1
			continue
		var hit: Dictionary = impact.hit
		var age := maxf(0.0, (shown_tick - float(impact.tick)) / Engine.physics_ticks_per_second)
		# Keep the first visible sample of real contacts after a slow frame.
		# A shot that expires in open air can let its trail fade naturally.
		if not hit.is_empty():
			age = minf(age, impact.remainder)
		if impact.has("node"):
			_remove_bolt(impact.node)
			_stop_trail(impact.trail, impact.distance, hit, impact.terrain, age, -1)
			impact.trail.stop_tick = shown_tick
			impact.trail.age_at_stop = age
		if impact.terrain:
			_embed_on_terrain(hit, impact.get("prop_direction", impact.direction), -1, shown_tick,
				impact.get("shaft_room", INF))
		if not hit.is_empty():
			if impact_sparks != null and impact.has("cover"):
				impact_sparks.burst(hit.position, impact.direction, hit.normal, age, impact.terrain, impact.charged,
					impact.cover, true, shown_tick, impact.get("cover_query", {}), impact.get("living_capsule"))
			if not impact.terrain:
				target_impact_presented.emit(hit, impact.direction, impact.serial)
			impact_presented.emit(hit)
			finished += 1
		_pending_impacts.remove_at(index)
	if finished > 0 and impact_sparks != null:
		impact_sparks.advance(0.0, true)

func _stop_trail(trail: Dictionary, distance: float, hit: Dictionary, terrain: bool, age: float, render_frame: int) -> void:
	trail.distance = distance
	trail.flight_mesh = null
	trail.stopped = true
	trail.stop_frame = render_frame
	trail.tail_age = age
	if not hit.is_empty():
		trail.contact = hit.position
		trail.contact_normal = hit.normal
		trail.terrain_contact = terrain

func set_neon_style(enabled: bool, palette := 0) -> void:
	neon_combat = enabled
	var material := _trail_renderer.material_override as ShaderMaterial
	material.set_shader_parameter(&"neon", enabled)
	material.set_shader_parameter(&"neon_palette", palette)
	if impact_sparks != null:
		impact_sparks.set_neon_style(enabled, palette)

func set_trail_opacity(opacity: float) -> void:
	var was_hidden := _trail_alpha_scale == 0.0
	_trail_alpha_scale = opacity
	var material := _trail_renderer.material_override as ShaderMaterial
	material.set_shader_parameter(&"opacity_scale", opacity)
	if opacity == 0.0:
		_trail_renderer.hide()
	elif was_hidden and not _trails.is_empty():
		_update_trails()

func _update_trails(shown_tick := -1.0) -> void:
	_trail_mesh.clear_surfaces()
	var camera := get_viewport().get_camera_3d()
	var to_local_space := global_transform.affine_inverse()
	var has_surface := false
	for index in range(_trails.size() - 1, -1, -1):
		var trail := _trails[index]
		if shown_tick >= 0.0 and trail.has("stop_tick"):
			# Preserve the first impact sample, then fade on the same
			# fractional clock that presented the projectile in flight.
			trail.tail_age = float(trail.age_at_stop) + (shown_tick - float(trail.stop_tick)) / Engine.physics_ticks_per_second
		var age: float = trail.tail_age
		if age >= TRAIL_LIFETIME:
			_trails.remove_at(index)
			continue
		if trail.launch_pending or _trail_alpha_scale == 0.0 or camera == null:
			continue
		var speed: float = trail.speed
		var direction: Vector3 = trail.direction
		var origin: Vector3 = trail.origin
		var distance: float = trail.distance
		var head := origin + direction * distance
		var flight_mesh := trail.flight_mesh as MeshInstance3D
		if flight_mesh != null:
			# The terminal segment is already sampled by the presenter.
			head = flight_mesh.global_position if flight_mesh.physics_interpolation_mode == Node.PHYSICS_INTERPOLATION_MODE_OFF \
				else flight_mesh.get_global_transform_interpolated().origin
			distance = (head - origin).dot(direction)
		var duration := minf(distance / speed, TRAIL_FADE_END_AGE - age)
		if duration <= 0.00001:
			continue
		var sideways := direction.cross(camera.global_basis.z).normalized()
		if sideways.is_zero_approx():
			sideways = camera.global_basis.x
		if not has_surface:
			_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			has_surface = true
		var lateral := to_local_space.basis * sideways
		var has_contact := trail.has("contact")
		var clip_to_contact_plane: bool = trail.get("terrain_contact", false)
		var contact_plane := Plane()
		var contact_offset := Vector3.ZERO
		var contact_side := sideways
		if has_contact:
			var contact: Vector3 = trail.contact
			var normal: Vector3 = trail.contact_normal
			if clip_to_contact_plane:
				contact_plane = to_local_space * Plane(normal, normal.dot(contact))
			contact_offset = to_local_space.basis * (contact - head)
			contact_side = sideways.slide(normal).normalized()
			if contact_side.is_zero_approx():
				contact_side = normal.cross(direction).normalized()
		var previous_point := to_local_space * head + contact_offset
		var previous_lateral := to_local_space.basis * contact_side
		var charged: bool = trail.get("charged", false)
		var half_width := (CHARGED_TRAIL_WIDTH if charged else TRAIL_WIDTH) * 0.5
		if neon_combat:
			half_width *= NEON_TRAIL_SCALE
		var previous_width := half_width * (1.0 - 0.5 * age / TRAIL_LIFETIME)
		var previous_alpha := _trail_opacity(age / TRAIL_LIFETIME)
		var blend_start := clampf(TRAIL_ALPHA_BLEND_START * TRAIL_LIFETIME - age, 0.0, duration)
		var blend_end := clampf(TRAIL_ALPHA_BLEND_END * TRAIL_LIFETIME - age, 0.0, duration)
		var previous_seconds_back := 0.0
		var sections: Array[float] = [blend_start, blend_end, duration]
		var contact_blend := TRAIL_CONTACT_BLEND_DISTANCE / speed
		if has_contact and contact_blend < duration and (not contact_offset.is_zero_approx() or not contact_side.is_equal_approx(sideways)):
			sections.append(contact_blend)
			sections.sort()
		for seconds_back: float in sections:
			if seconds_back <= previous_seconds_back:
				continue
			var normalized_age := (age + seconds_back) / TRAIL_LIFETIME
			var width := half_width * (1.0 - 0.5 * normalized_age)
			var opacity := _trail_opacity(normalized_age)
			var point := to_local_space * (head - direction * speed * seconds_back)
			var current_lateral := lateral
			if has_contact and seconds_back < contact_blend:
				# The detached ribbon stays on its original flight line
				# beyond this last short join to the swept surface point.
				var weight := 1.0 - seconds_back / contact_blend
				point += contact_offset * weight
				current_lateral = to_local_space.basis * sideways.lerp(contact_side, weight).normalized()
			var near_left := previous_point - previous_lateral * previous_width
			var near_right := previous_point + previous_lateral * previous_width
			var far_left := point - current_lateral * width
			var far_right := point + current_lateral * width
			if clip_to_contact_plane:
				near_left = _trail_surface_edge(near_left, contact_plane)
				near_right = _trail_surface_edge(near_right, contact_plane)
				far_left = _trail_surface_edge(far_left, contact_plane)
				far_right = _trail_surface_edge(far_right, contact_plane)
			_add_trail_vertex(near_left, 0.0, previous_alpha, charged)
			_add_trail_vertex(near_right, 1.0, previous_alpha, charged)
			_add_trail_vertex(far_left, 0.0, opacity, charged)
			_add_trail_vertex(near_right, 1.0, previous_alpha, charged)
			_add_trail_vertex(far_right, 1.0, opacity, charged)
			_add_trail_vertex(far_left, 0.0, opacity, charged)
			previous_point = point
			previous_lateral = current_lateral
			previous_width = width
			previous_alpha = opacity
			previous_seconds_back = seconds_back
	if has_surface:
		_trail_mesh.surface_end()
	_trail_renderer.visible = has_surface

static func _trail_surface_edge(point: Vector3, surface: Plane) -> Vector3:
	return point - surface.normal * minf(surface.distance_to(point), 0.0)

func _add_trail_vertex(point: Vector3, across: float, opacity: float, charged: bool) -> void:
	_trail_mesh.surface_set_uv(Vector2(across, 0.0))
	_trail_mesh.surface_set_color(Color(1.0, 0.0 if charged else 1.0, 1.0, opacity))
	_trail_mesh.surface_add_vertex(point)

static func _trail_opacity(normalized_age: float) -> float:
	if normalized_age <= TRAIL_ALPHA_BLEND_START:
		return 1.0 - 4.0 * normalized_age
	if normalized_age < TRAIL_ALPHA_BLEND_END:
		var blend := inverse_lerp(TRAIL_ALPHA_BLEND_START, TRAIL_ALPHA_BLEND_END, normalized_age)
		return lerpf(1.0 - 4.0 * TRAIL_ALPHA_BLEND_START, 0.3 - 0.5 * TRAIL_ALPHA_BLEND_END, blend)
	return maxf(0.0, 0.3 - 0.5 * normalized_age)

func _is_terrain_hit(hit: Dictionary) -> bool:
	var collider := hit.collider as StaticBody3D
	return collider != null and (collider.collision_layer & WORLD_MASK) != 0

func _clip_flying_nose(bolt: MeshInstance3D, direction: Vector3, space: PhysicsDirectSpaceState3D) -> void:
	if _flight_cover_material == null or _flight_nose_reach <= BOLT_RADIUS:
		return
	# Keep the render mesh on this side of the receiver before the swept
	# gameplay sphere reaches it. This ray does not dispatch an impact.
	_flight_cover_query.from = bolt.global_position
	_flight_cover_query.to = _flight_cover_query.from + direction * _flight_nose_reach
	var hit := space.intersect_ray(_flight_cover_query)
	if hit.is_empty():
		if bolt.material_override == _flight_cover_material:
			bolt.material_override = null
		return
	_mask_flying_nose(bolt, hit.position, hit.normal)

func _mask_flying_nose(bolt: MeshInstance3D, point: Vector3, normal: Vector3) -> void:
	if _flight_cover_material == null:
		return
	bolt.set_instance_shader_parameter(&"flight_receiver_plane",
		Vector4(normal.x, normal.y, normal.z, normal.dot(point)))
	if bolt.material_override != _flight_cover_material:
		bolt.material_override = _flight_cover_material

func _embed_on_terrain(hit: Dictionary, direction: Vector3, render_frame: int, start_tick := -1.0,
		shaft_room := INF) -> void:
	var support = hit.get("collider")
	# The arena can remove a wall before the queued impact is presented.
	if _embedded == null or shaft_room <= 0.0 or not is_instance_valid(support) or not support.is_inside_tree() \
			or support.is_queued_for_deletion():
		return
	if _embedded_arrows.size() == EMBEDDED_CAPACITY:
		_embedded_arrows.pop_front()
	# A muzzle that already overlaps the wall may have no inward sweep direction.
	if direction.dot(hit.normal) >= 0.0:
		direction = -Vector3(hit.normal)
	var up := Vector3.UP if absf(direction.y) < 0.999 else Vector3.FORWARD
	var basis := Basis.looking_at(direction, up, true) * Basis(Vector3.UP, -PI * 0.5)
	var pose := Transform3D(basis, hit.position)
	_embedded_arrows.append({
		"pose": global_transform.affine_inverse() * pose,
		"support_id": support.get_instance_id(),
		"shaft_scale": minf(1.0, shaft_room / _embedded_shaft_length),
		"wobble_limit": asin(clampf(-direction.dot(hit.normal), 0.0, 1.0)),
		"surface_normal": hit.normal,
		"age": 0.0,
		"contact_frame": render_frame,
		"start_tick": start_tick,
	})

func _update_embedded_arrows(delta: float, render_frame: int, shown_tick := -1.0) -> void:
	var index := 0
	var bounds := AABB()
	var mesh_bounds := _embedded.mesh.get_aabb()
	while index < _embedded_arrows.size():
		var arrow := _embedded_arrows[index]
		if arrow.start_tick >= 0.0:
			# Start at rest on the first displayed impact and use the same
			# fractional physics tick as the flying arrow on subsequent draws.
			if shown_tick >= 0.0:
				arrow.age = (shown_tick - float(arrow.start_tick)) / Engine.physics_ticks_per_second
		elif arrow.contact_frame != render_frame:
			arrow.age += delta
		var support := instance_from_id(arrow.support_id) as StaticBody3D
		if arrow.age >= EMBEDDED_WOBBLE_SECONDS or support == null \
				or not support.is_inside_tree() or support.is_queued_for_deletion():
			_embedded_arrows.remove_at(index)
			continue
		var pose: Transform3D = arrow.pose
		var phase := float(arrow.age) / EMBEDDED_WOBBLE_SECONDS
		# The native component supplies the duration and scale. This damped
		# motion and one-second prop display are MechanicLab approximations.
		var amplitude := minf(deg_to_rad(EMBEDDED_WOBBLE_SCALE), arrow.wobble_limit)
		var angle := amplitude * sin(TAU * 6.0 * phase) * pow(1.0 - phase, 2.0)
		pose.basis *= Basis(Vector3.UP, angle)
		var shaft_scale: float = arrow.shaft_scale
		# Keep the contact pivot fixed while shortening the shaft beside the actor.
		pose.origin -= pose.basis.x * (EMBEDDED_OFFSET * shaft_scale)
		pose.basis *= Basis.from_scale(Vector3(shaft_scale, 1.0, 1.0) * EMBEDDED_SCALE)
		var arrow_bounds := pose * mesh_bounds
		bounds = arrow_bounds if index == 0 else bounds.merge(arrow_bounds)
		_embedded.set_instance_transform(index, pose)
		var normal: Vector3 = arrow.surface_normal
		_embedded.set_instance_custom_data(index, Color(normal.x, normal.y, normal.z, 0.0))
		index += 1
	# Use the shortened shaft and wobble pose submitted for this frame.
	_embedded.custom_aabb = bounds.grow(0.001) if index > 0 else AABB()
	_embedded.visible_instance_count = index

func _sweep_bolt(space: PhysicsDirectSpaceState3D, start: Vector3, end: Vector3, mask: int) -> Dictionary:
	_sweep_query.collision_mask = mask
	_sweep_query.transform = Transform3D(Basis.IDENTITY, start)
	_sweep_query.motion = Vector3.ZERO
	# Motion casts ignore shapes already overlapping the sphere.
	var hit := space.get_rest_info(_sweep_query)
	var motion_fraction := 0.0
	if hit.is_empty():
		var travel := end - start
		_sweep_query.motion = travel
		var motion := space.cast_motion(_sweep_query)
		motion_fraction = motion[1]
		_sweep_query.motion = Vector3.ZERO
		if motion_fraction < 1.0:
			# Probe just inside contact to obtain its collider and surface point.
			var distance := travel.length()
			var contact_distance := minf(distance, distance * motion_fraction + CONTACT_PROBE_DISTANCE)
			_sweep_query.transform.origin = start + travel.normalized() * contact_distance
			hit = space.get_rest_info(_sweep_query)
		# A valid point from the cast can still belong to an obstacle behind
		# a short grazing contact. Check the interval the cast called clear.
		var edge_limit := 1.0 if hit.is_empty() else motion[0]
		var edge_hit := _swept_edge_contact(space, start, travel, mask, edge_limit)
		if not edge_hit.is_empty():
			hit = edge_hit
			motion_fraction = edge_hit.motion_fraction
	if not hit.is_empty():
		hit.collider = instance_from_id(hit.collider_id)
		hit.position = hit.point
		hit.motion_fraction = motion_fraction
	return hit

func _swept_edge_contact(space: PhysicsDirectSpaceState3D, start: Vector3, travel: Vector3, mask: int,
		end_fraction: float) -> Dictionary:
	var distance := travel.length()
	if distance * end_fraction <= 0.000001:
		return {}
	# The capsule is the volume covered by the same sphere over the step.
	# A sphere overlap at just one position can miss a short grazing contact.
	_edge_contact_query.collision_mask = mask
	_edge_contact_query.transform.basis = Basis(Quaternion(Vector3.UP, travel / distance))
	var hit := _edge_contact_at(space, start, travel, distance, end_fraction)
	if hit.is_empty():
		return hit
	var low := 0.0
	var high := end_fraction
	for i in EDGE_CONTACT_REFINEMENT_STEPS:
		var fraction := (low + high) * 0.5
		var contact := _edge_contact_at(space, start, travel, distance, fraction)
		if contact.is_empty():
			low = fraction
		else:
			high = fraction
			hit = contact
	hit.motion_fraction = high
	return hit

func _edge_contact_at(space: PhysicsDirectSpaceState3D, start: Vector3, travel: Vector3,
		distance: float, fraction: float) -> Dictionary:
	var height := BOLT_RADIUS * 2.0 + distance * fraction
	if not is_equal_approx(_edge_contact_shape.height, height):
		_edge_contact_shape.height = height
	_edge_contact_query.transform.origin = start + travel * (fraction * 0.5)
	return space.get_rest_info(_edge_contact_query)

func _remove_bolt(bolt: MeshInstance3D) -> void:
	bolt.hide()
	bolt.queue_free()
	bolt_ended.emit(bolt)
