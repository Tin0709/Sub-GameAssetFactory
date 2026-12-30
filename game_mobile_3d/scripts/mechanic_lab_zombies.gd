extends Node3D

const TARGET_OUTLINE_SHADER := preload("res://materials/mechanic_lab_target_outline.gdshader")
## Spawn and hit routing for private MD2 zombies in MechanicLab.

signal sabre_contact(point: Vector3, direction: Vector3, clip: String, index: int, serial: int, lethal: bool)
signal melee_contact_visual(zombie: Zombie, point: Vector3, serial: int, visual: Dictionary)
signal sabre_landing(point: Vector3, serial: int)
signal corpse_impact(point: Vector3, receiver: CollisionObject3D, impulse: float)
signal player_hit(amount: float)
signal mossy_alert(point: Vector3)
signal mossy_idle(point: Vector3)
signal zombie_attack_audio(point: Vector3, contact: bool)
signal zombie_telegraph_audio(point: Vector3, baby: bool, still_pending: Callable, mossy: bool)
signal baby_attack_audio(point: Vector3, contact: bool)
signal zombie_swing_audio(point: Vector3)
signal zombie_reaction_audio(point: Vector3, lethal: bool, baby: bool, mossy: bool)
signal zombie_step_audio(point: Vector3, actor: CharacterBody3D)
signal zombie_idle_audio(point: Vector3)
signal _baby_preparation_frame

const Zombie := preload("res://scripts/mechanic_lab_zombie.gd")
const Ragdoll := preload("res://scripts/mechanic_lab_ragdoll.gd")
const Feedback := preload("res://scripts/mechanic_lab_zombie_feedback.gd")
const HealthBars := preload("res://scripts/mechanic_lab_health_bars.gd")
const DamageNumbers := preload("res://scripts/mechanic_lab_damage_numbers.gd")
const CrossPollinator := preload("res://scripts/mechanic_lab_cross_pollinator.gd")
const Gauntlets := preload("res://scripts/mechanic_lab_gauntlets.gd")
const SourceFilePath := preload("res://scripts/source_file_path.gd")
const ADULT_SKIN_NAMES := [
	"canning-worker", "clinic-orderly", "coldroom-packer", "kiln-stoker", "night-courier",
	"orchard-hand", "quarry-drifter", "rainwalker", "reed-fisher", "transit-driver",
]
const ADULT_SKIN_SIZE := Vector2i(64, 64)
const ADULT_SKIN_EYE_EMISSION := 0.16
const SOURCE_DIR := "extracted/2026-10-25 19-26-25/Game/Spicewood"
const ZOMBIE_DIR := "Art/Characters/Enemies/Zombie"
const BABY_DIR := "Art/Characters/Enemies/BabyZombie"
const BABY_IDLE := &"BabyZombie_Idle"
const BABY_BAKE_BUDGET_USEC := 1800
const BABY_CLIPS := {
	Zombie.IDLE: [BABY_IDLE, "96a09cee86254292510cef892f61236e8f6cccefd2e82ecd7d60012fa54533ab"],
	Zombie.SPAWN: [&"BabyZombie_Spawn", "0a2a10ce0f32990e1e45d70010b22accdd3435bc4c9402cf153bf8a34df89fe0"],
	&"Zombie_Walk": [&"BabyZombie_Walk", "7e26ac62cecb26369533faf482c34777c52f3067afadadeb8a1e040306c22479"],
	Zombie.ATTACK: [&"BabyZombie_BasicAttack", "7102bdedb8f5050d2e35fcc5b07cba1f1a7c890263950d8664a1792d6cb10574"],
	Zombie.STAGGER: [&"BabyZombie_Staggered", "9eb4846636634d9b63ddc050c98cccadfcdfbafeb16ea34d983bb4ceda741f8f"],
}
# Box centres and extents fitted to the weighted bind mesh. Neck and shoulder
# cones allow the animated attack pose to hand off without an abrupt snap.
const BABY_PARTS := [
	["Chest", Vector3(0, 0.563, 0), Vector3(0.235, 0.354, 0.116), 3.0, 0.0, 0.0],
	["Head", Vector3(0, 0.9375, 0), Vector3(0.358, 0.358, 0.358), 5.0, 34.0, 22.0],
	["Arm.L", Vector3(0.1875, 0.563, 0), Vector3(0.116, 0.354, 0.116), 0.9, 75.0, 24.0],
	["Arm.R", Vector3(-0.1875, 0.563, 0), Vector3(0.116, 0.354, 0.116), 0.9, 75.0, 24.0],
	["Leg.L", Vector3(0.0625, 0.1875, 0), Vector3(0.116, 0.354, 0.116), 1.1, 33.0, 14.0],
	["Leg.R", Vector3(-0.0625, 0.1875, 0), Vector3(0.116, 0.354, 0.116), 1.1, 33.0, 14.0],
]
const PHYSICS_PROFILE_PATH := "reports/combat/observations/zombie_physics_asset_20261112.private.json"
const PHYSICS_PROFILE_HASH := "e0d671c88b3763828679b45ebc0cd084ba0a8ce13060beb757a33b4c329832b2"
const CLIP_HASHES := {
	&"Zombie_Idle": "e55529262e3f6f93e07e5a89f50c0e6dcf8375984285d48d5064475132659f0f",
	&"Zombie_Spawn": "c21a5172d02ec26d6b834902fe546f2f461fcb167d6d60d65d07b22c7e592c74",
	&"Zombie_Walk": "ccd26d9c5dedc86432f442ebf1cead14b2d3efac030b6ab0363a8dd1bcf6e7b6",
	&"Zombie_Walk_Variant1": "001ea35703d08b6eb41ca9fafbab91245453b31a927bfe9a8fb7497b9020d059",
	&"Zombie_Walk_Variant2": "7785f1bd55e988cbedad72203c41f8efe9235d6820724b795b6add229578824e",
	&"Zombie_BasicAttack": "722337a57294a4551a0ef0df5cd014784baf94298401a685dbc467a72875feb6",
	&"Zombie_Staggered": "e25142f7993371ecb37c1e5bf5705cf90429ef616dfad89dccb36270fd0e5582",
	&"Zombie_Novelty": "a0fe0925857a2a481105d5e933ffc45575011056612ad60f98dfa439d7d0cf3d",
}
const SKIN_HASH := "1569dd314999fa126dbea34a3ea44112e79c2737f519b87ab8f20be29ad949ce"
const DIGIT_HASH := "7fa2e2801d368ee8f1a61c81bf736c60a250f42bd343ed97b71ceb9000e9beef"
const FLOOR_LIMIT := 49.0
const SPACING := 1.25
const LEDGE_CELL_SIZE := 2.0
# Fastest walker in one footfall plus one rank of adult capsules.
const GAP_REACH := Zombie.BABY_SPEED * 0.5 * Zombie.ActionsStuff.STRIDE_SECONDS + 2.0 * Zombie.ADULT_RADIUS
const GAP_CELL_SIZE := GAP_REACH / 2.0
const LEDGE_OVERLAP_TOLERANCE := 0.025
const MIXED_CROWD_BABY_INTERVAL := 5
# Bound tree teardown independently of physics catch-up. A 25-kill burst
# drains in three process frames, while expired bodies stop immediately.
const CORPSE_RELEASES_PER_FRAME := 10
# DT_MeleePropertyDefinition: Sabre_1 through Sabre_3.
const SABRE_STRIKES := [
	{
		"damage": 12, "range_m": 2.5, "strength": 500.0, "angle": 15.0, "stagger": 23.0,
		"cone_degrees": 85.0, "cone_offset": -1.2, "cone_cutoff": 1.2,
	},
	{
		"damage": 14, "range_m": 2.5, "strength": 500.0, "angle": 15.0, "stagger": 23.0,
		"cone_degrees": 90.0, "cone_offset": -1.2, "cone_cutoff": 1.2,
	},
	{
		"damage": 22, "range_m": 3.5, "strength": 800.0, "angle": 25.0, "stagger": 45.0,
		"cone_degrees": 180.0, "cone_offset": 0.0, "cone_cutoff": 0.0,
	},
]
const AIR_STRIKE := {"damage": 20, "range_m": 2.5, "strength": 1150.0, "angle": 25.0, "stagger": 37.0}
# DT_MeleePropertyDefinition: Sword_1 through Sword_3.
const SWORD_STRIKES := [
	{
		"damage": 14, "range_m": 2.75, "strength": 500.0, "angle": 15.0, "stagger": 25.0,
		"cone_degrees": 70.0, "cone_offset": -1.2, "cone_cutoff": 1.2,
	},
	{
		"damage": 16, "range_m": 2.75, "strength": 500.0, "angle": 15.0, "stagger": 25.0,
		"cone_degrees": 70.0, "cone_offset": -1.2, "cone_cutoff": 1.2,
	},
	{
		"damage": 22, "range_m": 3.85, "strength": 800.0, "angle": 25.0, "stagger": 40.0,
		"cone_degrees": 14.0, "cone_offset": -4.0, "cone_cutoff": 4.0,
		"push_duration": 0.20, # Observed outward phase of a living target in the Sword capture.
	},
]
const SWORD_AIR_STRIKE := {"damage": 24, "range_m": 2.5, "strength": 1150.0, "angle": 25.0, "stagger": 37.5}
# DT_MeleePropertyDefinition: CurvedGreatsword_1 through CurvedGreatsword_3.
const CURVED_STRIKES := [
	{
		"damage": 20, "range_m": 2.0, "strength": 650.0, "angle": 25.0, "stagger": 25.0,
		"cone_degrees": 60.0, "cone_offset": -1.8, "cone_cutoff": 1.0,
	},
	{
		"damage": 20, "range_m": 2.5, "strength": 650.0, "angle": 25.0, "stagger": 25.0,
		"cone_degrees": 60.0, "cone_offset": -1.0, "cone_cutoff": 1.0,
	},
	{
		"damage": 30, "range_m": 5.0, "strength": 800.0, "angle": 25.0, "stagger": 45.0,
		"cone_degrees": 180.0, "cone_offset": 0.0, "cone_cutoff": 0.25,
	},
]
const GROUND_HEIGHT_LIMIT := 2.1
const MELEE_CONE_EPSILON := 0.00001
const AIR_CENTRE_OFFSET := 1.5
const AIR_PRIMARY_RANGE := 1.5
# AM_Player_Sabre_JumpAttack: AN_HeavyJumpAttack minus LandingStart.
const SABRE_LANDING_NOTIFY_DELAY := 0.054369554
# GA_HeavyJumpAttackInstanceData. Use apex-to-contact displacement in this lab.
const MEDIUM_FALL_HEIGHT := 4.0
const HIGH_FALL_HEIGHT := 6.5
const LEVEL_COLLISION_MASK := 1
const SPLASH_MULTIPLIER := 0.3
# Lab impulse scale anchors the 800-strength finisher to the existing ragdoll.
const IMPULSE_PER_STRENGTH := 0.43
const MELEE_CONTACT_HEIGHT := Vector3.UP * (Zombie.HEIGHT * 0.5)

# Check the most likely blocker first. Every adjacent cell is still
# considered before accepting a candidate, including across zero.
const SPAWN_NEIGHBORS := [
	Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN,
	Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1),
]

class SpawnSearch:
	var player_position: Vector3
	var facing: Basis
	var positions: PackedVector3Array
	# Each cell heads a chain of indices into the same ordered snapshot
	# used for cache validation. -1 ends a chain.
	var heads: Dictionary[Vector2i, int] = {}
	var previous: PackedInt32Array
	var ring := 0
	var slot := 0

var _visual: PackedScene
var health_bars: HealthBars
var damage_numbers: DamageNumbers
var sword_equipped := false
var curved_equipped := false
var crossbow_equipped := false
var gauntlets_equipped := false
var equipped_strikes: Array = []
var equipped_air_strike: Dictionary = {}
var equipped_air_offset := 0.0
var equipped_air_delay := 0.0
var ragdoll_launch_multiplier := 1.0
var corpse_impact_audio_enabled := false
var ragdoll_gravity_multiplier := 1.0
var ragdoll_mass_multiplier := 1.0
var ragdoll_damping_multiplier := 1.0
var ragdoll_joint_span_multiplier := 1.0
@export_range(1.1, 5.0, 0.1) var corpse_lifetime := Zombie.CORPSE_LIFETIME:
	set(seconds):
		corpse_lifetime = seconds
		# Keep the deadline of each corpse already in flight.
		for zombie: Zombie in get_children():
			if zombie.health > 0:
				zombie.corpse_lifetime = seconds
var _actions_stuff_animation := false
var actions_stuff_available := false
var full_actions_stuff_available := false
var _actions_stuff_pack: Dictionary = {}
var _adult_landing: Zombie.ActionsStuff.LandingPose
var _baby_landing: Zombie.ActionsStuff.LandingPose
var _ragdoll_layout: Dictionary
var _baby_visual: PackedScene
var _surface_flash_neon := false
var _surface_flash_materials: Dictionary[String, ShaderMaterial] = {}
var _adult_skin_mesh: ArrayMesh
var _adult_skins: Array[ShaderMaterial] = []
var _remaining_adult_skins: Array[ShaderMaterial] = []
var _skin_rng := RandomNumberGenerator.new()
var _trial_skin_rng: RandomNumberGenerator
# The population benchmark can time AI in a subclass without instrumenting live ticks.
var actor_script: GDScript = Zombie
var _mossy := preload("res://scripts/mechanic_lab_mossy.gd").new()
var baby_assets_preparing := false
var _baby_ragdoll_layout: Dictionary
var _baby_prepared_clips: Dictionary[String, Animation]
var _baby_build_model: Node3D
var _baby_build_layout: Dictionary
var _baby_bake_steps: Array[Callable]
var _baby_pipeline_sample_prepared := false
var _digits: Array[Texture2D]
var _last_spawn_search: SpawnSearch
var _spawn_obstacles: Array[AABB] = []
var _spawn_serial := 0
var _attack_serial := -1
var _landing_serial := -1
var _pending_landings: Array[Dictionary] = []
var _aim_serial := -1
var _aim_target: Zombie
var _bow_aim_target: Zombie
var _target_outline: MeshInstance3D
var _target_outline_material: ShaderMaterial
var _attacker: CharacterBody3D
var _attacker_visual: Node3D
var _living_count := 0
var has_living_crowd := false
var _last_crowd_loss_tick := -1
var _first_crowd_loss := Vector3.ZERO
var _loss_cells: Dictionary[Vector2i, int] = {}
var _gap_cells: Dictionary[Vector2i, int] = {}
var _crowd_gap_until := -1
var _next_gap_sweep := -1
var _expired_corpses: Array[Zombie] = []
var _blast_order: Array[Zombie] = []
var _blast_order_tick := -1
var _corpse_release_frame := -1
var _last_crowd_frame := -1
var _crowd_frame_steps := 0
var _double_step_score := 0
var use_batch_motion := false
var batched_crowd_step := false
var _corpse_releases := 0
var _sight_floor: CollisionShape3D
var _lab_sight_probe: RayCast3D
var _sight_walls: Array[Node] = []
var _ragdoll_terrain_tick := -1
var _ragdoll_terrain_bounds: Array[AABB] = []
var _lab_camera: Camera3D
var _lab_camera_pose: Transform3D
var _lab_projection: Projection
var _lab_frustum: Array[Plane] = []
var _lab_view_checked_tick := -1
var _lab_view_changed := false
var _unpresented_zombies: Dictionary[Zombie, bool] = {}
# A walker can move before the physics space sees its new transform.
# Keep only the new centers and radii for this group's current physics tick.
var _ledge_tick := -1
var _ledge_cells: Dictionary[Vector2i, PackedVector4Array] = {}
var _ledge_walkers: Dictionary[Vector3, Zombie] = {}

func _init() -> void:
	# Inherited lab scenes can replace this script while retaining its signals.
	if not child_entered_tree.is_connected(_track_living_zombie):
		child_entered_tree.connect(_track_living_zombie)
	if not child_exiting_tree.is_connected(_untrack_living_zombie):
		child_exiting_tree.connect(_untrack_living_zombie)

func _track_living_zombie(child: Node) -> void:
	if child is Zombie:
		child.living_changed.connect(_on_living_changed)
		if child.health > 0:
			_update_living_count(true)

func _untrack_living_zombie(child: Node) -> void:
	if child is Zombie:
		_unpresented_zombies.erase(child)
		child.living_changed.disconnect(_on_living_changed)
		if child.health > 0:
			_update_living_count(false)

func _on_living_changed(alive: bool, actor: CharacterBody3D) -> void:
	_update_living_count(alive)
	if alive or not has_living_crowd or _sight_floor == null:
		return
	var point := actor.global_position
	if absf(point.y) > 0.005:
		return
	var tick := Engine.get_physics_frames()
	if tick != _last_crowd_loss_tick:
		_last_crowd_loss_tick = tick
		_first_crowd_loss = point
		_loss_cells.clear()
		return
	# Only cells reached by two losses on this tick should change their stride.
	# Delay indexing the first until a second loss actually occurs.
	var expiry := tick + ceili(0.5 * Zombie.ActionsStuff.STRIDE_SECONDS * Engine.physics_ticks_per_second)
	if _loss_cells.is_empty():
		# Waves can overlap indefinitely while the crowd moves. Reclaim stale
		# regions once per stride window, only when about to index another pair.
		if tick >= _crowd_gap_until:
			_gap_cells.clear()
			_next_gap_sweep = expiry
		elif tick >= _next_gap_sweep:
			for key in _gap_cells.keys():
				if _gap_cells[key] <= tick:
					_gap_cells.erase(key)
			_next_gap_sweep = expiry
		_mark_crowd_loss(_first_crowd_loss, expiry)
	_mark_crowd_loss(point, expiry)

func _mark_crowd_loss(point: Vector3, expiry: int) -> void:
	var center := Vector2(point.x, point.z) / GAP_CELL_SIZE
	var cell := Vector2i(center.floor())
	for x in range(cell.x - 2, cell.x + 3):
		for y in range(cell.y - 2, cell.y + 3):
			if center.distance_squared_to(Vector2(x + 0.5, y + 0.5)) > 4.0:
				continue
			var key := Vector2i(x, y)
			var losses: int = _loss_cells.get(key, 0)
			if losses == 0:
				_loss_cells[key] = 1
			elif losses == 1:
				_loss_cells[key] = 2
				_gap_cells[key] = expiry
				_crowd_gap_until = maxi(_crowd_gap_until, expiry)

func closing_crowd_gap(floor: CollisionShape3D, point: Vector3) -> bool:
	var tick := Engine.get_physics_frames()
	if tick >= _crowd_gap_until or not has_verified_lab_floor(floor):
		return false
	var cell := Vector2i(floori(point.x / GAP_CELL_SIZE), floori(point.z / GAP_CELL_SIZE))
	return tick < _gap_cells.get(cell, -1)

func _update_living_count(alive: bool) -> void:
	_living_count += 1 if alive else -1
	has_living_crowd = _living_count >= Zombie.CROWD_RETRY_MIN_ZOMBIES
	if not has_living_crowd and _last_crowd_loss_tick >= 0:
		_last_crowd_loss_tick = -1
		_crowd_gap_until = -1
		_next_gap_sweep = -1
		_loss_cells.clear()
		_gap_cells.clear()

func has_retained_corpses() -> bool:
	return get_child_count() > _living_count

func record_ledge_step(point: Vector3, radius: float, walker: Zombie = null) -> void:
	var tick := Engine.get_physics_frames()
	if _ledge_tick != tick:
		_ledge_tick = tick
		_ledge_cells.clear()
		_ledge_walkers.clear()
	if walker != null:
		_space_ledge_models(walker, point, radius)
		_ledge_walkers[point] = walker
	var cell := Vector2i(floori(point.x / LEDGE_CELL_SIZE), floori(point.z / LEDGE_CELL_SIZE))
	if not _ledge_cells.has(cell):
		_ledge_cells[cell] = PackedVector4Array()
	_ledge_cells[cell].append(Vector4(point.x, point.y, point.z, radius))

func _space_ledge_models(walker: Zombie, point: Vector3, radius: float) -> void:
	# Compare final centers after engine slides, reusing the movement grid.
	var reach := radius + Zombie.ADULT_RADIUS
	for x in range(floori((point.x - reach) / LEDGE_CELL_SIZE), floori((point.x + reach) / LEDGE_CELL_SIZE) + 1):
		for z in range(floori((point.z - reach) / LEDGE_CELL_SIZE), floori((point.z + reach) / LEDGE_CELL_SIZE) + 1):
			var cell := Vector2i(x, z)
			if not _ledge_cells.has(cell):
				continue
			for peer: Vector4 in _ledge_cells[cell]:
				# Reject distant neighbors before building vectors or taking a square root.
				var dx := point.x - peer.x
				var limit := radius + peer.w - LEDGE_OVERLAP_TOLERANCE
				if absf(dx) >= limit:
					continue
				var dz := point.z - peer.z
				if absf(dz) >= limit or absf(point.y - peer.y) > 0.12:
					continue
				var d2 := dx * dx + dz * dz
				if d2 >= limit * limit or d2 <= 0.0:
					continue
				var other: Zombie = _ledge_walkers.get(Vector3(peer.x, peer.y, peer.z))
				if is_instance_valid(other) and other.health > 0:
					var distance := sqrt(d2)
					var push := (radius + peer.w - distance) * 0.5
					# Ease deep overlaps without spending the full visual budget
					# in a single frame. Residual overlap stays below 25 mm
					# for an isolated pair until the per-model cap is reached.
					push -= minf(0.01, maxf(0.0, push - 0.02) * 0.35)
					var shift := Vector2(dx, dz) * (push / distance)
					walker.add_ledge_shift(shift)
					other.add_ledge_shift(-shift)

func limit_ledge_step(start: Vector3, step: Vector3, radius: float) -> Vector3:
	if _ledge_tick != Engine.get_physics_frames():
		return step
	var end := start + step
	# At most four cells for the largest pair. Distinct elevations and
	# separating contacts are left to move_and_slide().
	var reach := radius + Zombie.ADULT_RADIUS
	var left := floori((end.x - reach) / LEDGE_CELL_SIZE)
	var right := floori((end.x + reach) / LEDGE_CELL_SIZE)
	var near_z := floori((end.z - reach) / LEDGE_CELL_SIZE)
	var far_z := floori((end.z + reach) / LEDGE_CELL_SIZE)
	for x in range(left, right + 1):
		for z in range(near_z, far_z + 1):
			var cell := Vector2i(x, z)
			if not _ledge_cells.has(cell):
				continue
			for peer: Vector4 in _ledge_cells[cell]:
				if absf(end.y - peer.y) > 0.12:
					continue
				var separation := Vector3(end.x - peer.x, 0.0, end.z - peer.z)
				var span := radius + peer.w
				var limit := span - LEDGE_OVERLAP_TOLERANCE
				var d2 := separation.length_squared()
				if d2 >= limit * limit or separation.dot(step) >= 0.0:
					continue
				# Trim only inward motion. Never push the walker backwards to
				# recover existing overlap, or change its speed along a tangent.
				var normal := separation.normalized()
				step += normal * minf(-step.dot(normal), span - Zombie.LAB_FLOOR_SLOP - sqrt(d2))
				end = start + step
	return step

func set_lab_camera(camera: Camera3D) -> void:
	_lab_camera = camera
	_lab_frustum.clear()
	_lab_view_checked_tick = -1
	_lab_view_changed = true

func _refresh_lab_frustum() -> void:
	if not is_instance_valid(_lab_camera) or not _lab_camera.is_current():
		_lab_view_changed = _lab_view_changed or not _lab_frustum.is_empty()
		_lab_frustum.clear()
		return
	var pose := _lab_camera.get_camera_transform()
	var projection := _lab_camera.get_camera_projection()
	if _lab_frustum.is_empty() or pose != _lab_camera_pose or projection != _lab_projection:
		_lab_camera_pose = pose
		_lab_projection = projection
		_lab_frustum = _lab_camera.get_frustum()
		_lab_view_changed = true

func _outside_lab_frustum(center: Vector3, radius: float) -> bool:
	if _lab_frustum.is_empty():
		return false
	for plane: Plane in _lab_frustum:
		if plane.distance_to(center) > radius:
			return true
	return false

func lab_zombie_outside_view(zombie: Zombie) -> bool:
	var tick := Engine.get_physics_frames()
	if tick != _lab_view_checked_tick:
		_lab_view_checked_tick = tick
		_refresh_lab_frustum()
	return _outside_lab_frustum(zombie.combat_center(), Zombie.LAB_POSE_FRUSTUM_MARGIN)

func defer_zombie_pose(zombie: Zombie) -> void:
	_unpresented_zombies[zombie] = true

func finish_zombie_pose(zombie: Zombie) -> void:
	_unpresented_zombies.erase(zombie)

func present_lab_zombie_poses() -> void:
	if _unpresented_zombies.is_empty():
		return
	_refresh_lab_frustum()
	if not _lab_view_changed:
		return
	_lab_view_changed = false
	# Camera follow and zoom can reveal an actor between physics ticks.
	for zombie: Zombie in _unpresented_zombies.keys():
		if not _outside_lab_frustum(zombie.combat_center(), Zombie.LAB_POSE_FRUSTUM_MARGIN):
			zombie.flush_lab_background_pose()

func damage_digits() -> Array[Texture2D]:
	return _digits

func set_neon_surface_flash(enabled: bool) -> void:
	if _surface_flash_neon == enabled:
		return
	_surface_flash_neon = enabled
	# Each zombie type shares its prepared skin with every live instance.
	for material in _surface_flash_materials.values():
		material.set_shader_parameter(&"neon_surface_flash", enabled)

# Shared by all instances of each skin. Flat-ground camera tracking
# leaves this view-space position constant, even while sprinting.
var _cover_skins: Dictionary[ShaderMaterial, bool] = {}
var player_cover_enabled := true
var _cover_center := Vector3.ZERO

func _track_cover_skin(skin: ShaderMaterial) -> void:
	if skin == null or _cover_skins.has(skin):
		return
	_cover_skins[skin] = true
	skin.set_shader_parameter(&"hero_view", _cover_center)
	for key in [Zombie.LAB_FLASH_SKIN_META, Zombie.LAB_FADE_SKIN_META]:
		if skin.has_meta(key):
			_track_cover_skin(skin.get_meta(key) as ShaderMaterial)

func present_player_cover(center: Vector3) -> void:
	if not player_cover_enabled:
		center = Vector3.ZERO
	if _cover_center.distance_squared_to(center) < 0.000001:
		return
	_cover_center = center
	for skin in _cover_skins:
		skin.set_shader_parameter(&"hero_view", center)

func _prepare_lab_skin(model: Node, mesh_name: String) -> void:
	var flash := Zombie.prepare_lab_skin(model, mesh_name)
	var mesh := model.find_child(mesh_name, true, false) as MeshInstance3D
	if mesh != null:
		_track_cover_skin(mesh.material_override as ShaderMaterial)
	if flash != null:
		flash.set_shader_parameter(&"neon_surface_flash", _surface_flash_neon)
		_surface_flash_materials[mesh_name] = flash

func _load_lab_adult_skins(model: Node3D) -> void:
	if not OS.has_feature("editor"):
		return
	var folder := OS.get_environment("GAF_ZOMBIE_SKINS_ROOT")
	if folder.is_empty():
		var home := OS.get_environment("USERPROFILE")
		if home.is_empty():
			home = OS.get_environment("HOME")
		folder = home.path_join("Desktop/Dev/Blender BackUp/Zombies/MechanicLab Skins")
	var textures: Array[ImageTexture] = []
	for slug: String in ADULT_SKIN_NAMES:
		var path := SourceFilePath.resolve_private_file(folder, slug + ".png")
		if path.is_empty() or not FileAccess.file_exists(path):
			return
		var image := Image.load_from_file(path)
		if image == null or image.get_size() != ADULT_SKIN_SIZE or image.get_format() != Image.FORMAT_RGBA8:
			return
		textures.append(ImageTexture.create_from_image(image))
	var mesh := model.find_child("SK_Zombie", true, false) as MeshInstance3D
	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	_adult_skin_mesh = _remap_lab_adult_skin_mesh(mesh, skeleton)
	if _adult_skin_mesh == null:
		return
	for i in textures.size():
		var material := Zombie.make_lab_skin(textures[i], ADULT_SKIN_EYE_EMISSION)
		material.resource_name = ADULT_SKIN_NAMES[i]
		_adult_skins.append(material)
		_track_cover_skin(material)
		if material.has_meta(Zombie.LAB_FLASH_SKIN_META):
			var flash := material.get_meta(Zombie.LAB_FLASH_SKIN_META) as ShaderMaterial
			flash.set_shader_parameter(&"neon_surface_flash", _surface_flash_neon)
			_surface_flash_materials[material.resource_name] = flash

static func _remap_lab_adult_skin_mesh(mesh: MeshInstance3D, skeleton: Skeleton3D) -> ArrayMesh:
	var source := mesh.mesh as ArrayMesh if mesh != null else null
	if (source == null or mesh.skin == null or skeleton == null or source.get_surface_count() != 1
			or source.get_blend_shape_count() != 0
			or source.surface_get_primitive_type(0) != Mesh.PRIMITIVE_TRIANGLES):
		return null
	var arrays := source.surface_get_arrays(0)
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var format := source.surface_get_format(0)
	var lanes := 8 if (format & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) != 0 else 4
	var has_face_plane := PackedByteArray()
	has_face_plane.resize(uv.size())
	for i in uv.size():
		var start := i * lanes
		var strongest := start
		for j in range(start + 1, start + lanes):
			if weights[j] > weights[strongest]:
				strongest = j
		var bind := joints[strongest]
		var bone := mesh.skin.get_bind_name(bind)
		if bone.is_empty():
			bone = skeleton.get_bone_name(mesh.skin.get_bind_bone(bind))
		# The native atlas mirrors the left limbs. Their custom pixels have
		# separate islands in the lower half of the 64 px atlas.
		match bone:
			&"J_L_Arm":
				uv[i] += Vector2(-8, 32) / 64.0
			&"J_L_Leg":
				uv[i] += Vector2(16, 32) / 64.0
			&"J_L_EyeIris", &"J_R_EyeIris", &"J_Mouth":
				has_face_plane[i] = 1
	# The custom expressions are painted on the head. Keep the native rig and
	# weights, omitting only the three facial overlays that cover that artwork.
	var visible_indices := PackedInt32Array()
	for i in range(0, indices.size(), 3):
		if has_face_plane[indices[i]] == 0 or has_face_plane[indices[i + 1]] == 0 or has_face_plane[indices[i + 2]] == 0:
			visible_indices.append_array(indices.slice(i, i + 3))
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = visible_indices
	var adapted := ArrayMesh.new()
	adapted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, format)
	return adapted

func set_trial_skin_order(active: bool) -> void:
	# Both A/B retries start with a fresh group. Isolate their shuffle from
	# ordinary spawns, retaining the partial bag to avoid immediate repeats.
	if active:
		_trial_skin_rng = RandomNumberGenerator.new()
		_trial_skin_rng.seed = 1709
		_mossy.bag.clear()
		_remaining_adult_skins.clear()
	else:
		_trial_skin_rng = null

func _next_adult_skin() -> ShaderMaterial:
	if _adult_skins.is_empty():
		return null
	if _remaining_adult_skins.is_empty():
		_remaining_adult_skins.assign(_adult_skins)
	var rng := _trial_skin_rng if _trial_skin_rng != null else _skin_rng
	var choice := rng.randi_range(0, _remaining_adult_skins.size() - 1)
	var material := _remaining_adult_skins[choice]
	_remaining_adult_skins[choice] = _remaining_adult_skins.back()
	_remaining_adult_skins.pop_back()
	return material

var _lab_sight_percent := 100
var _manual_lane: PhysicsShapeQueryParameters3D
var _manual_cover: PhysicsRayQueryParameters3D

func set_lab_sight_percent(percent: int) -> void:
	if percent == _lab_sight_percent:
		return
	_lab_sight_percent = percent
	for child in get_children():
		if child is Zombie and child.health > 0:
			child.set_lab_sight_percent(percent)

func set_actions_stuff_animation(enabled: bool) -> void:
	_actions_stuff_animation = enabled
	for child in get_children():
		if child is Zombie and child.health > 0:
			child.actions_stuff_animation = enabled

func _exit_tree() -> void:
	_disconnect_baby_preparation_frame()
	_clear_baby_build()

func setup_combat(attacker: CharacterBody3D, may_prewarm_baby: Callable, may_batch_baby_bake: Callable) -> void:
	_attacker = attacker
	_attacker_visual = attacker.get("visual") as Node3D
	_watch_lab_sight_geometry()
	if _visual == null:
		_load_assets()
	if _visual != null and RenderingServer.get_current_rendering_method() == &"mobile" \
			and DisplayServer.get_name() != "headless" and has_node("../Ground/Collision"):
		_prepare_mossy_pipelines()
	baby_assets_preparing = true
	get_tree().process_frame.connect(_emit_baby_preparation_frame)
	await _prewarm_baby_assets(may_prewarm_baby, may_batch_baby_bake)
	_disconnect_baby_preparation_frame()
	baby_assets_preparing = false

func _emit_baby_preparation_frame() -> void:
	_baby_preparation_frame.emit()

func _disconnect_baby_preparation_frame() -> void:
	var tree := get_tree()
	if tree != null and tree.process_frame.is_connected(_emit_baby_preparation_frame):
		tree.process_frame.disconnect(_emit_baby_preparation_frame)

func has_baby_spawn_assets() -> bool:
	return _baby_visual != null

func _watch_lab_sight_geometry() -> void:
	_ragdoll_terrain_tick = -1
	_sight_floor = get_node_or_null("../Ground/Collision") as CollisionShape3D
	if _sight_floor == null:
		return
	var scene_root := get_tree().root
	for type: String in ["PhysicsBody3D", "GridMap", "SoftBody3D", "CSGShape3D"]:
		for node in scene_root.find_children("*", type, true, false):
			_note_sight_geometry(node)
	for node in get_node("../Ground").get_children():
		_note_sight_geometry(node)
	if _sight_floor != null and not get_tree().node_added.is_connected(_note_sight_geometry):
		get_tree().node_added.connect(_note_sight_geometry)

func _note_sight_geometry(node: Node) -> void:
	# The tree signal also fires for every visual, audio and feedback node.
	# Only a physics body or an extra shape on the floor can change sight.
	if not (node is PhysicsBody3D or node is GridMap or node is SoftBody3D or node is CSGShape3D
			or node is CollisionShape3D or node is CollisionPolygon3D):
		return
	if not is_instance_valid(_sight_floor):
		return
	var floor_body := _sight_floor.get_parent()
	if node is CollisionShape3D or node is CollisionPolygon3D:
		if node == _sight_floor or node.get_parent() != floor_body:
			return
	elif node == floor_body or node == _attacker or _sight_walls.has(node):
		return
	elif (node is Zombie and node.get_parent() == self) or (node is PhysicalBone3D and is_ancestor_of(node)):
		# Lab zombies and their ragdolls use layers outside the level mask.
		return
	# Any extra body may become an obstacle, even if it is disabled now.
	_sight_floor = null
	_restore_lab_simulators()

func _restore_lab_simulators() -> void:
	# Obstacles can appear after the crowd has spawned on an open floor.
	for actor in get_children():
		if actor is Zombie and actor.health > 0:
			actor.restore_lab_simulator()

func has_verified_lab_floor(floor: CollisionShape3D) -> bool:
	return floor != null and _sight_floor == floor \
		and (_attacker.collision_layer & Zombie.LEVEL_COLLISION_MASK) == 0

func has_only_lab_floor(floor: CollisionShape3D) -> bool:
	return _sight_walls.is_empty() and has_verified_lab_floor(floor)

func set_lab_spawn_obstacles(bounds: Array[AABB], walls: Array[Node]) -> void:
	_spawn_obstacles.clear()
	for box in bounds:
		_spawn_obstacles.append(box.grow(SPACING * 0.5))
	_last_spawn_search = null
	_sight_walls = walls
	if not walls.is_empty():
		_restore_lab_simulators()
	_watch_lab_sight_geometry()

func clear_sight_above_open_floor(ray_bottom: float) -> bool:
	return _sight_walls.is_empty() and _ray_clears_sight_floor(ray_bottom)

func _ray_clears_sight_floor(ray_bottom: float) -> bool:
	return ray_bottom > _sight_floor_top()

# Conservative bound for a batch of simultaneous blast rays. Never retain
# this across physics steps, as the lab can replace its terrain at runtime.
func open_blast_floor_top() -> float:
	return _sight_floor_top() if _sight_walls.is_empty() else INF

# Return only grounded axis-aligned solids. A floating obstacle can leave
# several disjoint openings, so it requires the native ray fallback.
func blast_cover_boxes(origin: Vector3) -> Array[AABB]:
	var boxes: Array[AABB] = []
	if _sight_walls.is_empty() or origin.y <= _sight_floor_top():
		return boxes
	for wall in _sight_walls:
		if not is_instance_valid(wall) or (wall.collision_layer & 1) == 0:
			return []
		var shape := wall.get_node_or_null("Collision") as CollisionShape3D
		if shape == null or shape.disabled:
			return []
		var bounds := _sight_box(wall as StaticBody3D)
		if not bounds.has_volume():
			return []
		# Remove the sight broad-phase padding for exact edge projection.
		var box := bounds.grow(-0.01)
		if box.position.y > 0.0001 or box.has_point(origin):
			return []
		boxes.append(box)
	return boxes

func _sight_floor_top() -> float:
	if not is_instance_valid(_sight_floor) or not _sight_floor.is_inside_tree() \
			or _sight_floor.disabled or (_attacker.collision_layer & Zombie.LEVEL_COLLISION_MASK) != 0:
		return INF
	var floor := _sight_box(_sight_floor.get_parent() as StaticBody3D)
	return floor.end.y if floor.has_volume() else INF

func can_skip_lab_sight_ray(origin: Vector3, end: Vector3) -> bool:
	# With two walls plus the step, reading four live physics boxes per
	# zombie costs more than the shared RayCast3D. Never cache moving cover.
	if _sight_walls.size() >= 3:
		return false
	if not _ray_clears_sight_floor(minf(origin.y, end.y)):
		return false
	for node in _sight_walls:
		if not is_instance_valid(node):
			return false
		var wall := _sight_box(node as StaticBody3D)
		if not wall.has_volume() or wall.intersects_segment(origin, end) != null:
			return false
	return true

func lab_ragdoll_terrain_bounds(floor: CollisionShape3D) -> Array[AABB]:
	# Use the same geometry whitelist as the Lab sight queries. An added
	# obstacle invalidates it, so ragdolls will use native physics queries.
	if not is_instance_valid(_sight_floor) or _sight_floor != floor \
			or (_attacker.collision_layer & Zombie.LEVEL_COLLISION_MASK) != 0:
		return []
	var tick := Engine.get_physics_frames()
	if tick == _ragdoll_terrain_tick:
		return _ragdoll_terrain_bounds
	_ragdoll_terrain_tick = tick
	_ragdoll_terrain_bounds.clear()
	_collect_lab_terrain_bounds(floor, _ragdoll_terrain_bounds)
	return _ragdoll_terrain_bounds

func _collect_lab_terrain_bounds(floor: CollisionShape3D, bounds: Array[AABB]) -> void:
	var floor_box := _sight_box(floor.get_parent() as StaticBody3D)
	if not floor_box.has_volume():
		return
	bounds.append(floor_box)
	for node in _sight_walls:
		if not is_instance_valid(node):
			bounds.clear()
			return
		var wall_box := _sight_box(node as StaticBody3D)
		if not wall_box.has_volume():
			bounds.clear()
			return
		bounds.append(wall_box)

static func _sight_box(body: StaticBody3D) -> AABB:
	# Use collision server state so a wall move or resize in this tick cannot
	# leave stale sight bounds. Ambiguous geometry falls back to a normal ray.
	if body == null or not body.is_inside_tree():
		return AABB()
	var rid := body.get_rid()
	if PhysicsServer3D.body_get_shape_count(rid) != 1:
		return AABB()
	var shape := PhysicsServer3D.body_get_shape(rid, 0)
	if PhysicsServer3D.shape_get_type(shape) != PhysicsServer3D.SHAPE_BOX:
		return AABB()
	var body_pose: Transform3D = PhysicsServer3D.body_get_state(rid, PhysicsServer3D.BODY_STATE_TRANSFORM)
	var pose := body_pose * PhysicsServer3D.body_get_shape_transform(rid, 0)
	if pose.basis != Basis.IDENTITY:
		return AABB()
	var half_size: Vector3 = PhysicsServer3D.shape_get_data(shape)
	return AABB(pose.origin - half_size, half_size * 2.0).grow(0.01)

func spawn(player: CharacterBody3D, facing: Basis, effects: Node3D, base_zombie := false, baby := false, mossy := false) -> bool:
	if mossy and (baby or not has_node("../Ground/Collision")):
		return false
	if baby:
		if _baby_visual == null:
			_load_baby_assets()
		if _baby_visual == null:
			return false
	else:
		if _visual == null:
			_load_assets()
		if _visual == null:
			return false
	var floor_position := Vector3(player.global_position.x, 0.0, player.global_position.z)
	var search := _spawn_search_for(floor_position, facing)
	var point := _find_spawn_point(floor_position, facing, search)
	if not point.is_finite():
		return false
	if mossy and not prepare_mossy_wave():
		return false
	_spawn_at(point, floor_position, player, effects, base_zombie, baby, mossy)
	_mark_spawn_position(search, point)
	return true

func prepare_mossy_wave() -> bool:
	if not has_node("../Ground/Collision"):
		return false
	if _visual == null:
		_load_assets()
	if _visual == null or not _mossy.prepare(_visual):
		return false
	for skin in _mossy.skins:
		_track_cover_skin(skin)
		if skin.has_meta(Zombie.LAB_FLASH_SKIN_META):
			var flash := skin.get_meta(Zombie.LAB_FLASH_SKIN_META) as ShaderMaterial
			flash.set_shader_parameter(&"neon_surface_flash", _surface_flash_neon)
			_surface_flash_materials[skin.resource_name] = flash
	return true

func spawn_batch(player: CharacterBody3D, facing: Basis, effects: Node3D,
		base_zombie: bool, limit: int, deadline: int, mixed_offset := -1, mossy := false) -> Dictionary:
	if mossy and (_mossy.skins.is_empty() or not has_node("../Ground/Collision")):
		return {"count": 0, "blocked": true}
	if _visual == null:
		_load_assets()
	if _visual == null or (mixed_offset >= 0 and not has_baby_spawn_assets()):
		return {"count": 0, "blocked": true}
	var floor_position := Vector3(player.global_position.x, 0.0, player.global_position.z)
	var search := _spawn_search_for(floor_position, facing)
	var count := 0
	var batch_start := Time.get_ticks_usec()
	for i in limit:
		var point := _find_spawn_point(floor_position, facing, search)
		if not point.is_finite():
			return {"count": count, "blocked": true}
		# Use the wave index, independent of the frame budget or refill size.
		var slot := (mixed_offset + i + 1) % MIXED_CROWD_BABY_INTERVAL
		var baby := mixed_offset >= 0 and slot == 0
		var use_mossy := mossy and (mixed_offset < 0 or slot == 3)
		_spawn_at(point, floor_position, player, effects, base_zombie, baby, use_mossy)
		_mark_spawn_position(search, point)
		count += 1
		# Always make progress, then reserve the measured mean cost of one
		# more actor. Decide before advancing the spawn search to its next cell.
		var now := Time.get_ticks_usec()
		if now + (now - batch_start) / count >= deadline:
			break
	return {"count": count, "blocked": false}

func _spawn_at(point: Vector3, floor_position: Vector3, player: CharacterBody3D,
		effects: Node3D, base_zombie: bool, baby := false, mossy := false) -> void:
	var zombie: Zombie = actor_script.new()
	zombie.is_mossy = mossy
	# Avoid scanning numbered siblings for a free name on each crowd spawn.
	# Keep the plain path for the first live instance of each type.
	var stem := "MossyZombie" if mossy else ("BabyZombie" if baby else "Zombie")
	zombie.name = stem + str(_spawn_serial + 1) if has_node(NodePath(stem)) else stem
	zombie.position = point
	zombie.max_health = Zombie.BASE_HEALTH if baby or base_zombie else Zombie.TRAINING_HEALTH
	var corpse_floor := get_node_or_null("../Ground/Collision") as CollisionShape3D
	if corpse_floor != null:
		# One manual query per group, outside the indexed list of living actors.
		if not is_instance_valid(_lab_sight_probe):
			_lab_sight_probe = RayCast3D.new()
			_lab_sight_probe.enabled = false
			_lab_sight_probe.exclude_parent = false
			_lab_sight_probe.top_level = true
			_lab_sight_probe.hit_from_inside = true
			_lab_sight_probe.collision_mask = Zombie.LEVEL_COLLISION_MASK
			add_child(_lab_sight_probe, false, Node.INTERNAL_MODE_BACK)
		zombie.lab_sight_probe = _lab_sight_probe
	var scene := _baby_visual if baby else _visual
	var layout := _baby_ragdoll_layout if baby else _ragdoll_layout
	var model := scene.instantiate()
	var skin := _next_adult_skin() if not baby and not mossy else null
	if mossy:
		_mossy.apply(model.find_child("SK_Zombie", true, false), _trial_skin_rng)
		zombie.mossy_alert.connect(mossy_alert.emit)
	elif skin != null:
		var mesh := model.find_child("SK_Zombie", true, false) as MeshInstance3D
		mesh.mesh = _adult_skin_mesh
		mesh.material_override = skin
	zombie.configure(model, player, effects, _digits, _spawn_serial, layout,
		corpse_floor, health_bars, damage_numbers, baby, _lab_sight_percent)
	zombie.actions_stuff_animation = _actions_stuff_animation
	zombie.actions_stuff_landing = _baby_landing if baby else _adult_landing
	zombie.corpse_lifetime = corpse_lifetime
	zombie.melee_hit.connect(player_hit.emit)
	if corpse_floor != null:
		zombie.corpse_impact.connect(corpse_impact.emit)
	zombie.melee_audio.connect(_relay_melee_audio.bind(zombie))
	if baby and zombie_swing_audio.has_connections():
		zombie.swing_audio.connect(zombie_swing_audio.emit)
	if zombie_step_audio.has_connections():
		zombie.step_audio.connect(zombie_step_audio.emit.bind(zombie))
	if mossy:
		zombie.idle_audio.connect(mossy_idle.emit)
	elif zombie_idle_audio.has_connections():
		zombie.idle_audio.connect(zombie_idle_audio.emit)
	_spawn_serial += 1
	add_child(zombie)
	zombie.look_at(floor_position, Vector3.UP, true)

func _relay_melee_audio(point: Vector3, contact: bool, zombie: Zombie) -> void:
	if not contact and zombie_telegraph_audio.has_connections():
		zombie_telegraph_audio.emit(point, zombie.is_baby, zombie.can_play_telegraph.bind(zombie.telegraph_serial), zombie.is_mossy)
	elif zombie.is_baby:
		baby_attack_audio.emit(point, contact)
	else:
		zombie_attack_audio.emit(point, contact)

func _spawn_search_for(floor_position: Vector3, facing: Basis) -> SpawnSearch:
	var positions: PackedVector3Array = []
	for zombie: Zombie in get_children():
		if zombie.health > 0:
			positions.append(zombie.position)
	# A move, death, or turn can make an earlier candidate available again,
	# including when those changes happen between calls in the same frame.
	if _last_spawn_search != null and _last_spawn_search.player_position == floor_position \
			and _last_spawn_search.facing == facing and _last_spawn_search.positions == positions:
		return _last_spawn_search
	_last_spawn_search = SpawnSearch.new()
	_last_spawn_search.player_position = floor_position
	_last_spawn_search.facing = facing
	_last_spawn_search.positions = positions
	var heads := _last_spawn_search.heads
	var previous := PackedInt32Array()
	previous.resize(positions.size())
	for i in positions.size():
		var cell := _spawn_cell(positions[i])
		previous[i] = heads.get(cell, -1)
		heads[cell] = i
	_last_spawn_search.previous = previous
	return _last_spawn_search

static func _mark_spawn_position(search: SpawnSearch, point: Vector3) -> void:
	var cell := _spawn_cell(point)
	search.previous.append(search.heads.get(cell, -1))
	search.heads[cell] = search.positions.size()
	search.positions.append(point)

func _find_spawn_point(player_position: Vector3, facing: Basis, search: SpawnSearch) -> Vector3:
	var preferred := player_position + facing * Vector3(0.42, 0.0, 1.78)
	preferred.x = clampf(preferred.x, -FLOOR_LIMIT, FLOOR_LIMIT)
	preferred.z = clampf(preferred.z, -FLOOR_LIMIT, FLOOR_LIMIT)
	# Earlier candidates stay occupied while the search only adds zombies.
	# A changed occupancy or facing gets a new search from the first slot.
	if search.ring == 0:
		search.ring = 1
		if _spawn_point_clear(preferred, player_position, search):
			return preferred
	for ring in range(search.ring, 80):
		for slot in range(search.slot, 8 * ring):
			var angle := TAU * slot / (8 * ring)
			var offset := Vector3(cos(angle), 0.0, sin(angle)) * SPACING * ring
			var point := preferred + facing * offset
			if absf(point.x) <= FLOOR_LIMIT and absf(point.z) <= FLOOR_LIMIT \
					and _spawn_point_clear(point, player_position, search):
				search.ring = ring
				search.slot = slot + 1
				return point
		search.slot = 0
	return Vector3.INF

static func _spawn_cell(point: Vector3) -> Vector2i:
	return Vector2i(floori(point.x / SPACING), floori(point.z / SPACING))

func _spawn_point_clear(point: Vector3, player_position: Vector3, search: SpawnSearch) -> bool:
	if point.distance_squared_to(player_position) < SPACING * SPACING:
		return false
	for obstacle in _spawn_obstacles:
		if obstacle.has_point(point):
			return false
	var cell := _spawn_cell(point)
	for offset: Vector2i in SPAWN_NEIGHBORS:
		var index: int = search.heads.get(cell + offset, -1)
		while index >= 0:
			if point.distance_squared_to(search.positions[index]) < SPACING * SPACING:
				return false
			index = search.previous[index]
	return true

func aim_sabre(index: int, serial: int, movement: Vector3) -> Vector3:
	if serial != _aim_serial:
		_aim_serial = serial
		_aim_target = null
	var has_live_target := is_instance_valid(_aim_target) and _aim_target.health > 0 \
		and not _aim_target.is_queued_for_deletion()
	var preferred := _aim_target if has_live_target else null
	if crossbow_equipped:
		_aim_target = _find_attack_target(CrossPollinator.AIM_RANGE, movement, true, preferred)
	else:
		var strike: Dictionary = _strikes()[index]
		# Even when facing it directly, a target inside the cone's front cut
		# cannot be hit. The Pickaxe finisher starts its cone ahead of the player.
		var minimum_reach := maxf(0.0, float(strike.cone_offset) + float(strike.cone_cutoff) - MELEE_CONE_EPSILON)
		_aim_target = _find_attack_target(float(strike.range_m), movement, false, preferred, Callable(), minimum_reach)
	if _aim_target == null:
		return Vector3.ZERO
	var direction := _aim_target.global_position - _attacker.global_position
	direction.y = 0.0
	return direction

func present_target_outline(ground_serial: int, bow_aiming: bool, awaiting_ground_contact := false) -> void:
	var target: Zombie
	if bow_aiming:
		target = _bow_aim_target
	elif ground_serial >= 0 and ground_serial == _aim_serial:
		target = _aim_target
	var mesh: MeshInstance3D
	if is_instance_valid(target) and not target.is_queued_for_deletion():
		var finishing_outlined_target := awaiting_ground_contact and is_instance_valid(_target_outline) 			and _target_outline.visible and _target_outline.get_parent() == target._mesh
		if target.health > 0 or finishing_outlined_target:
			mesh = target._mesh
	if mesh == null or mesh.mesh == null:
		_clear_target_outline()
		return
	if is_instance_valid(_target_outline) and _target_outline.get_parent() == mesh:
		return
	var skeleton := mesh.get_node_or_null(mesh.skeleton) as Skeleton3D
	if skeleton == null:
		_clear_target_outline()
		return
	if not is_instance_valid(_target_outline):
		_target_outline = MeshInstance3D.new()
		_target_outline.name = "AimTargetOutline"
		_target_outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_target_outline.extra_cull_margin = 0.15
		_target_outline.material_override = _get_target_outline_material()
		mesh.add_child(_target_outline)
	else:
		_target_outline.reparent(mesh, false)
	# Share the live mesh and skeleton, including the pose inherited by this child.
	_target_outline.transform = Transform3D.IDENTITY
	_target_outline.layers = mesh.layers
	_target_outline.skin = mesh.skin
	_target_outline.skeleton = _target_outline.get_path_to(skeleton)
	_target_outline.mesh = mesh.mesh
	var offset = mesh.get_instance_shader_parameter(&"ledge_shift")
	_target_outline.set_instance_shader_parameter(&"ledge_shift", offset if offset is Vector2 else Vector2.ZERO)
	_target_outline.show()

func _clear_target_outline() -> void:
	if not is_instance_valid(_target_outline) or not _target_outline.visible:
		return
	_target_outline.hide()
	_target_outline.mesh = null
	_target_outline.skeleton = NodePath()
	_target_outline.reparent(get_node("../CombatEffects"), false)

func _get_target_outline_material() -> ShaderMaterial:
	if _target_outline_material == null:
		_target_outline_material = ShaderMaterial.new()
		_target_outline_material.shader = TARGET_OUTLINE_SHADER
	return _target_outline_material

func _find_attack_target(reach: float, movement: Vector3, ranged := false, preferred: Zombie = null,
		clear_launch := Callable(), minimum_reach := 0.0) -> Zombie:
	var origin := _attacker.global_position
	var space := get_world_3d().direct_space_state
	var ray := _melee_ray(origin)
	var reach_squared := reach * reach
	var minimum_reach_squared := minimum_reach * minimum_reach
	var check_launch := clear_launch.is_valid()
	# Keep the current target while it remains reachable, even if another zombie moves closer.
	if preferred != null:
		var offset := preferred.global_position - origin
		var distance_squared := offset.length_squared() if ranged else Vector2(offset.x, offset.z).length_squared()
		if (ranged or absf(offset.y) <= GROUND_HEIGHT_LIMIT) \
				and distance_squared >= minimum_reach_squared and distance_squared <= reach_squared:
			ray.to = preferred.combat_center()
			var visible: bool = clear_launch.call(ray.to) if check_launch else space.intersect_ray(ray).is_empty()
			if visible:
				return preferred
	var nearest: Zombie
	var nearest_squared := INF
	for zombie: Zombie in get_children():
		if zombie == preferred or zombie.health <= 0 or zombie.is_queued_for_deletion():
			continue
		var offset := zombie.global_position - origin
		if not ranged and absf(offset.y) > GROUND_HEIGHT_LIMIT:
			continue
		var distance_squared := offset.length_squared() if ranged else Vector2(offset.x, offset.z).length_squared()
		offset.y = 0.0
		if distance_squared < minimum_reach_squared or distance_squared > reach_squared \
				or distance_squared >= nearest_squared or offset.dot(movement) < 0.0:
			continue
		ray.to = zombie.combat_center()
		# Once the weapon is posed, cover can screen the torso without blocking the shot.
		var visible: bool = clear_launch.call(ray.to) if check_launch else space.intersect_ray(ray).is_empty()
		if visible:
			nearest = zombie
			nearest_squared = distance_squared
	return nearest

func _melee_ray(origin: Vector3) -> PhysicsRayQueryParameters3D:
	var ray := PhysicsRayQueryParameters3D.create(origin + MELEE_CONTACT_HEIGHT, origin, LEVEL_COLLISION_MASK)
	ray.hit_from_inside = true
	return ray

func _strikes() -> Array:
	if not equipped_strikes.is_empty():
		return equipped_strikes
	if gauntlets_equipped:
		return Gauntlets.STRIKES
	if curved_equipped:
		return CURVED_STRIKES
	return SWORD_STRIKES if sword_equipped else SABRE_STRIKES

func bolt_direction(muzzle: Vector3, forward: Vector3, serial: int, clear_launch: Callable) -> Vector3:
	var locked: Zombie
	if serial == _aim_serial and is_instance_valid(_aim_target) and _aim_target.health > 0 \
			and not _aim_target.is_queued_for_deletion():
		locked = _aim_target
	var target := _find_attack_target(CrossPollinator.AIM_RANGE, forward, true, locked, clear_launch)
	if target == null:
		return forward
	return (target.combat_center() - muzzle).normalized()

# A thin vertical query follows the manual heading, including targets above
# and below the shooter. Share it across weapons and pellets in this Lab.
func manual_elevation_point(feet: Vector3, start: Vector3, forward: Vector3, reach: float) -> Vector3:
	if get_child_count() == 0 or forward.is_zero_approx():
		return Vector3.INF
	if _manual_lane == null:
		_manual_lane = PhysicsShapeQueryParameters3D.new()
		_manual_lane.collision_mask = Zombie.LIVING_ZOMBIE_LAYER
		_manual_lane.shape = BoxShape3D.new()
		_manual_cover = PhysicsRayQueryParameters3D.new()
		_manual_cover.collision_mask = Zombie.LEVEL_COLLISION_MASK
		_manual_cover.hit_from_inside = true
	var box := _manual_lane.shape as BoxShape3D
	if box.size.z != reach:
		box.size = Vector3(0.04, GROUND_HEIGHT_LIMIT * 2.0, reach)
	var mid := feet + forward * (reach * 0.5) + Vector3.UP * (Zombie.BABY_HEIGHT * 0.5)
	_manual_lane.transform = Transform3D(Basis.looking_at(forward), mid)
	var space := get_world_3d().direct_space_state
	var nearest := INF
	var target: Zombie
	for hit in space.intersect_shape(_manual_lane, 64):
		var candidate := hit.collider as Zombie
		if candidate == null or candidate.health <= 0 or candidate.is_queued_for_deletion():
			continue
		var delta := candidate.global_position - feet
		if absf(delta.y) > GROUND_HEIGHT_LIMIT:
			continue
		var along := delta.dot(forward)
		if along <= 0.0 or along >= nearest:
			continue
		var radius := candidate.contact_capsule_dimensions().x
		if absf(delta.x * forward.z - delta.z * forward.x) > radius:
			continue
		if start.distance_squared_to(candidate.combat_center()) > reach * reach:
			continue
		nearest = along
		target = candidate
	if target == null:
		return Vector3.INF
	var center := target.combat_center()
	# Keep the original path if the horizontal shot already crosses the torso.
	if absf(start.y - center.y) <= target.contact_capsule_dimensions().y:
		return Vector3.INF
	var point := feet + forward * nearest + Vector3.UP * (center.y - feet.y)
	_manual_cover.from = start
	_manual_cover.to = point
	return point if space.intersect_ray(_manual_cover).is_empty() else Vector3.INF

func begin_bow_aim() -> void:
	_bow_aim_target = null

func tracked_ranged_target() -> Zombie:
	if is_instance_valid(_bow_aim_target) and _bow_aim_target.health > 0 and not _bow_aim_target.is_queued_for_deletion():
		return _bow_aim_target
	return null

func track_bow_aim(reach: float, movement: Vector3) -> Variant:
	var preferred := tracked_ranged_target()
	# Track the live pose through this draw. Prefer a new target when the
	# current one leaves range or moves behind cover.
	_bow_aim_target = _find_attack_target(reach, movement, true, preferred)
	return _bow_aim_target.combat_center() if _bow_aim_target != null else null

func bow_aim_point(reach: float, movement: Vector3, clear_launch := Callable()) -> Variant:
	var target := _find_attack_target(reach, movement, true, null, clear_launch)
	return target.combat_center() if target != null else null

func strike_bolt(hit: Dictionary, direction: Vector3, serial: int,
		strike := CrossPollinator.STRIKE, clip := CrossPollinator.SHOT) -> bool:
	var zombie := hit.get("collider") as Zombie
	if zombie == null or zombie.health <= 0 or zombie.is_queued_for_deletion():
		return false
	var horizontal := Vector3(direction.x, 0.0, direction.z).normalized()
	_apply_contact(zombie, hit.position, clip, 0, serial, strike, horizontal, false, hit.position, true,
		hit.get("defer_feedback", false))
	if strike.damage > 0 and hit.has("shot_origin"):
		# Hitscan and immediate muzzle contacts have no flight time.
		zombie.investigate_shot(hit.shot_origin, hit.get("shot_tick", Engine.get_physics_frames()))
	return true

func strike_sabre(index: int, clip: String, serial: int, manual_aim := false) -> void:
	if serial == _attack_serial:
		return
	_attack_serial = serial
	var strike: Dictionary = _strikes()[index]
	var forward := _attacker_visual.global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var origin := _attacker.global_position
	var range_squared := float(strike.range_m) * float(strike.range_m)
	# Treat the source angle as the full opening. Set back the apex and clip
	# along its axis. Measure total reach from the player.
	var cone_offset := forward * float(strike.cone_offset)
	var cone_cutoff := float(strike.cone_cutoff)
	var half_angle_cos := cos(deg_to_rad(float(strike.cone_degrees) * 0.5))
	var space := get_world_3d().direct_space_state
	var ray := _melee_ray(origin)
	var level_bounds: Array[AABB] = []
	if has_living_crowd and is_instance_valid(_sight_floor) and not _sight_floor.disabled \
			and has_verified_lab_floor(_sight_floor):
		# Read current server bounds once for the strike. A clear segment
		# needs no native ray. Intersections and unknown shapes still do.
		_collect_lab_terrain_bounds(_sight_floor, level_bounds)
	var candidates: Array[Zombie] = []
	var primary: Zombie
	var primary_distance_squared := INF
	var best_alignment := -2.0
	for zombie: Zombie in get_children():
		if zombie.health <= 0 or zombie.is_queued_for_deletion():
			continue
		var offset := zombie.global_position - origin
		if absf(offset.y) > GROUND_HEIGHT_LIMIT:
			continue
		offset.y = 0.0
		var distance_squared := offset.length_squared()
		if distance_squared > range_squared:
			continue
		var from_apex := offset - cone_offset
		var along_axis := from_apex.dot(forward)
		if along_axis + MELEE_CONE_EPSILON < maxf(cone_cutoff, from_apex.length() * half_angle_cos):
			continue
		ray.to = zombie.combat_center()
		var check_cover := level_bounds.is_empty()
		for bounds in level_bounds:
			if bounds.intersects_segment(ray.from, ray.to) != null:
				check_cover = true
				break
		if check_cover and not space.intersect_ray(ray).is_empty():
			continue
		candidates.append(zombie)
		# A manual turn puts the direct hit on the target closest to the
		# strike heading at contact. Automatic strikes retain the distance fallback.
		var alignment := offset.normalized().dot(forward) if manual_aim else 0.0
		if alignment > best_alignment or (alignment == best_alignment and distance_squared < primary_distance_squared):
			best_alignment = alignment
			primary_distance_squared = distance_squared
			primary = zombie
	if primary == null:
		return
	if not manual_aim and _aim_serial == serial and is_instance_valid(_aim_target) and candidates.has(_aim_target):
		primary = _aim_target
	_apply_contact(primary, primary.combat_center(), clip, index, serial, strike, forward, false, origin, false, true)
	# Use the real contact count, even when a VFX preset submits fewer bursts.
	var sparse_splash := candidates.size() <= 4
	for zombie in candidates:
		if zombie != primary:
			_apply_contact(zombie, zombie.combat_center(), clip, index, serial, strike, forward, true, origin,
				false, true, -1.0, sparse_splash)

func cancel_pending_landings() -> void:
	_pending_landings.clear()

func retire_corpse(zombie: Zombie) -> void:
	_reset_corpse_release_budget()
	if _corpse_releases < CORPSE_RELEASES_PER_FRAME and _expired_corpses.is_empty():
		_corpse_releases += 1
		zombie.queue_free()
		return
	# End visibility and collision at the deadline even when node destruction
	# has to wait for the next frame's budget.
	zombie.hide()
	zombie.set_process(false)
	if zombie.ragdoll.running:
		zombie.ragdoll.stop_for_retirement()
	_expired_corpses.append(zombie)

func _reset_corpse_release_budget() -> void:
	var frame := Engine.get_process_frames()
	if frame != _corpse_release_frame:
		_corpse_release_frame = frame
		_corpse_releases = 0

func _drain_expired_corpses() -> void:
	_reset_corpse_release_budget()
	var count := mini(CORPSE_RELEASES_PER_FRAME - _corpse_releases, _expired_corpses.size())
	for i in count:
		var zombie: Zombie = _expired_corpses.pop_front()
		if is_instance_valid(zombie):
			zombie.queue_free()
			_corpse_releases += 1

func order_blast_pushes(survivors: Array[Zombie]) -> void:
	_blast_order = survivors
	_blast_order_tick = Engine.get_physics_frames()

func _step_blast_pushes(delta: float, frame: int) -> void:
	# The group runs before its children. Resolve the inner body first
	# so a graze can't chase into a neighbour just about to push it.
	var active := false
	for actor in _blast_order:
		if not is_instance_valid(actor) or actor.is_queued_for_deletion() or actor.get_parent() != self \
				or not actor.is_physics_processing() or not actor.can_process():
			continue
		if actor.step_blast_push(delta, frame, _blast_order_tick):
			active = true
	if not active:
		_blast_order.clear()

func _track_crowd_frame(render_frame: int) -> void:
	# At 40 FPS, one and two physics ticks alternate. Switching filters
	# each draw would remove and restore the mesh offset every other frame.
	# Only use net two-tick motion for a sustained cadence (30 FPS at 60 Hz).
	if render_frame != _last_crowd_frame:
		if _crowd_frame_steps == 2 and render_frame == _last_crowd_frame + 1:
			_double_step_score = mini(6, _double_step_score + 1)
		else:
			_double_step_score = maxi(0, _double_step_score - 3)
		if _double_step_score == 6:
			use_batch_motion = true
		elif _double_step_score == 0:
			use_batch_motion = false
		_crowd_frame_steps = 0
		_last_crowd_frame = render_frame
	_crowd_frame_steps += 1
	batched_crowd_step = use_batch_motion and _crowd_frame_steps == 2

func _physics_process(delta: float) -> void:
	_track_crowd_frame(Engine.get_process_frames())
	if not _expired_corpses.is_empty():
		_drain_expired_corpses()
	var frame := Engine.get_physics_frames()
	while not _pending_landings.is_empty() and _pending_landings[0].frame <= frame:
		var landing: Dictionary = _pending_landings.pop_front()
		if landing.get("emit_contact", false):
			sabre_landing.emit(landing.origin + landing.forward * landing.offset, landing.serial)
		_resolve_landing(landing.origin, landing.forward, landing.serial, landing.strike, landing.offset)
	if not _blast_order.is_empty():
		_step_blast_pushes(delta, frame)

func land_sabre(position: Vector3, facing: Vector3, serial: int, fall_height: float) -> void:
	if serial == _landing_serial:
		return
	_landing_serial = serial
	var forward := Vector3(facing.x, 0.0, facing.z).normalized()
	var offset := air_centre_offset()
	if equipped_air_delay <= 0.0:
		sabre_landing.emit(position + forward * offset, serial)
	var strike := AIR_STRIKE.duplicate()
	if sword_equipped:
		strike = SWORD_AIR_STRIKE.duplicate()
	elif gauntlets_equipped:
		strike = Gauntlets.AIR_STRIKE.duplicate()
	if not equipped_air_strike.is_empty():
		strike = equipped_air_strike.duplicate()
	if fall_height >= HIGH_FALL_HEIGHT:
		strike.damage *= 3
		strike.strength *= 1.4
	elif fall_height >= MEDIUM_FALL_HEIGHT:
		strike.damage *= 2
		strike.strength *= 1.2
	if equipped_air_delay > 0.0:
		var delay := ceili(equipped_air_delay * Engine.physics_ticks_per_second)
		_pending_landings.append({"frame": Engine.get_physics_frames() + delay, "origin": position,
			"forward": forward, "serial": serial, "strike": strike, "offset": offset, "emit_contact": true})
		return
	if sword_equipped or curved_equipped or gauntlets_equipped or not equipped_air_strike.is_empty():
		_resolve_landing(position, forward, serial, strike, offset)
		return
	var delay_ticks := ceili(SABRE_LANDING_NOTIFY_DELAY * Engine.physics_ticks_per_second)
	_pending_landings.append({"frame": Engine.get_physics_frames() + delay_ticks,
		"origin": position, "forward": forward, "serial": serial, "strike": strike, "offset": offset})

func air_centre_offset() -> float:
	if not equipped_air_strike.is_empty():
		return equipped_air_offset
	return Gauntlets.AIR_OFFSET if gauntlets_equipped else AIR_CENTRE_OFFSET

func _resolve_landing(position: Vector3, forward: Vector3, serial: int, strike: Dictionary, offset_m: float) -> void:
	var centre := position + forward * offset_m
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(position + Vector3.UP * 0.65, position, LEVEL_COLLISION_MASK)
	ray.hit_from_inside = true
	for zombie: Zombie in get_children():
		if zombie.health <= 0 or zombie.is_queued_for_deletion():
			continue
		var offset := zombie.global_position - centre
		var distance := Vector2(offset.x, offset.z).length()
		if distance > float(strike.range_m) or absf(offset.y) > GROUND_HEIGHT_LIMIT:
			continue
		var contact := zombie.combat_center() if zombie.is_baby else zombie.global_position + Vector3.UP * 0.65
		ray.to = contact
		if not space.intersect_ray(ray).is_empty():
			continue
		_apply_contact(zombie, contact, "AirAttack", 0, serial, strike, forward,
			distance > float(strike.get("primary_range", AIR_PRIMARY_RANGE)), position, false, true, distance * distance)

func _apply_contact(zombie: Zombie, point: Vector3, clip: String, index: int, serial: int, strike: Dictionary,
		forward: Vector3, splash: bool, origin: Vector3, projectile := false, wait_for_pose := false,
		spark_priority_distance_squared := -1.0, sparse_splash := false) -> void:
	var air_attack := clip == "AirAttack"
	var sabre_ground := not projectile and not sword_equipped \
		and not curved_equipped and not gauntlets_equipped and not air_attack \
		and equipped_strikes.is_empty()
	var sabre_finisher := index == 2 and sabre_ground
	var radial := bool(strike.get("radial", air_attack or sabre_finisher))
	var direction := zombie.global_position - origin if radial else forward
	direction.y = 0.0
	# A target on the strike origin has no radial heading. Preserve the
	# attack's facing so the ragdoll does not default to world forward.
	direction = forward if direction.is_zero_approx() else direction.normalized()
	var damage := roundi(float(strike.damage) * SPLASH_MULTIPLIER) if splash else int(strike.damage)
	var angle := deg_to_rad(float(strike.angle))
	var impulse := Vector2(cos(angle), sin(angle)) * float(strike.strength) * IMPULSE_PER_STRENGTH
	var death_strike := Zombie.DeathStrike.AIR if air_attack else Zombie.DeathStrike.GROUND
	if sabre_finisher:
		death_strike = Zombie.DeathStrike.SABRE_FINISHER
	elif sabre_ground:
		death_strike = Zombie.DeathStrike.SABRE_GROUND
	if damage >= zombie.health:
		zombie.blast_velocity = strike.get("blast_velocity", Vector2.ZERO)
		zombie.death_motion = strike.get("death_motion", Vector2.ONE)
		if strike.has("blast_spin"):
			zombie.death_motion.y = strike.blast_spin
		# Field Set contacts can interrupt pursuit or an attack without a stagger pose.
		zombie.ragdoll.release_field_wall_brace = strike.has("death_motion") and not zombie.is_baby
		if zombie.is_baby and strike.has("death_motion"):
			# The shorter rig travels farther after contact on the Lab floor.
			zombie.death_motion.x *= 0.90
		zombie.ragdoll_launch_multiplier = ragdoll_launch_multiplier
		zombie.ragdoll_gravity_multiplier = ragdoll_gravity_multiplier
	var stagger := float(strike.stagger) * float(strike.get("splash_stagger", 0.0)) if splash else float(strike.stagger)
	# Keep the bright contact on the direct target. Nearby splash hits show
	# the same pulse at their damage fraction so the crowd remains legible.
	var flash_peak := SPLASH_MULTIPLIER if splash else 1.0
	var visual := zombie.take_hit(damage, direction, impulse, stagger,
		float(strike.strength), death_strike, float(strike.get("push_duration", 0.0)), flash_peak, wait_for_pose,
		strike.has("blast_velocity"))
	var lethal := zombie.health <= 0
	sabre_contact.emit(point, direction, clip, index, serial, lethal)
	if not visual.is_empty():
		visual.splash = splash
		if splash:
			visual.splash_anchor = point
		if sparse_splash:
			visual.sparse_splash = true
		if spark_priority_distance_squared >= 0.0:
			visual.spark_priority_distance_squared = spark_priority_distance_squared
		melee_contact_visual.emit(zombie, point, serial, visual)
	# Deferred melee feedback carries the reaction with its display sample.
	if projectile or visual.is_empty():
		zombie_reaction_audio.emit(point, lethal, zombie.is_baby, zombie.is_mossy)

func _private_research_root() -> String:
	if not OS.has_feature("editor"):
		return ""
	var root := OS.get_environment("MD2_RESEARCH_ROOT")
	if root.is_empty():
		root = OS.get_environment("USERPROFILE").path_join("Desktop/MD2 Research")
	root = root.simplify_path().replace("\\", "/").trim_suffix("/")
	var project := ProjectSettings.globalize_path("res://").replace("\\", "/").trim_suffix("/").to_lower()
	if not root.is_absolute_path() or root.begins_with("res://") or root.begins_with("user://") \
		or root.to_lower() == project or root.to_lower().begins_with(project + "/"):
		return ""
	return root

func _load_assets() -> void:
	var root := _private_research_root()
	if root.is_empty():
		return
	var source := root.path_join(SOURCE_DIR)
	var directory := source.path_join(ZOMBIE_DIR)
	var digit_path := source.path_join("Cues/UI/T_DamageNumbers.png")
	if not _verified(directory.path_join("T_Zombie.png"), SKIN_HASH) or not _verified(digit_path, DIGIT_HASH):
		return
	for clip: StringName in CLIP_HASHES:
		if not _verified(_clip_path(directory, clip), CLIP_HASHES[clip]):
			return

	var model := _import_gltf(_clip_path(directory, Zombie.IDLE))
	if model == null:
		return
	var player := model.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if player != null and player.has_animation(Zombie.IDLE) and _add_clips(directory, player):
		_digits = Feedback.load_digits(digit_path)
		var in_lab := get_node_or_null("../Ground/Collision") is CollisionShape3D
		if in_lab:
			_prepare_lab_skin(model, "SK_Zombie")
			_load_lab_adult_skins(model)
			var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
			Zombie.Gait.build(player.get_animation_library(&""), skeleton, player.get_animation(Zombie.WALK_CLIPS[0]),
				Zombie.LAB_ROAM_SPEED, Zombie.CHASE_SPEED)
			_actions_stuff_pack = Zombie.ActionsStuff.Pack.load_verified()
			_add_actions_stuff(player, skeleton, false)
			actions_stuff_available = player.has_animation(Zombie.ActionsStuff.IDLE)
			full_actions_stuff_available = player.has_animation(Zombie.ActionsStuff.PURSUIT)
			# Keep the first authored pose in the in-memory scene template.
			player.play(Zombie.SPAWN)
			player.advance(0.0)
			player.stop(true)
			model.set_meta(Zombie.PREPARED_SPAWN_POSE, true)
		var packed := PackedScene.new()
		if _digits.size() == 10 and packed.pack(model) == OK:
			_visual = packed
			var path := root.path_join(PHYSICS_PROFILE_PATH)
			if _verified(path, PHYSICS_PROFILE_HASH):
				var decoded: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
				if decoded is Dictionary and decoded.get("idle_glb_sha256") == CLIP_HASHES[Zombie.IDLE]:
					# Every instance uses this packed rig, so verify its source bind pose once.
					var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
					_ragdoll_layout = Zombie.source_ragdoll_layout(skeleton, decoded)
					if not _ragdoll_layout.is_empty() and in_lab:
						_pack_simulator_template(skeleton, _ragdoll_layout)
						# The scene is already packed. Capture the authored Idle pose once
						# on the disposable source rig for lethal wall handoffs.
						_ragdoll_layout.wall_handoff_idle_pose = Ragdoll.capture_wall_handoff_idle(skeleton, player, Zombie.IDLE)
	if _visual == null or not _prepare_corpse_fade_pipeline(model, "SK_Zombie"):
		model.free()

func _prepare_mossy_pipelines() -> void:
	# All five variants share the skinned vertex layout and shader set.
	# Use the first mesh directly without consuming the player's shuffle.
	if not _mossy.prepare(_visual):
		return
	var sample := _visual.instantiate() as Node3D
	var mesh := sample.find_child("SK_Zombie", true, false) as MeshInstance3D
	if mesh != null:
		mesh.mesh = _mossy.meshes[0]
		mesh.material_override = _mossy.skins[0]
		if _prepare_corpse_fade_pipeline(sample, "SK_Zombie"):
			return
	sample.free()

func _prepare_corpse_fade_pipeline(model: Node3D, mesh_name: String) -> bool:
	if RenderingServer.get_current_rendering_method() != &"mobile" or DisplayServer.get_name() == "headless" \
			or get_node_or_null("../Ground/Collision") == null:
		return false
	var effects := get_node_or_null("../CombatEffects") as Node3D
	if effects == null or not is_instance_valid(_attacker) or not is_instance_valid(_attacker_visual):
		return false
	var mesh := model.find_child(mesh_name, true, false) as MeshInstance3D
	var skin := mesh.material_override as ShaderMaterial if mesh != null else null
	if skin == null or not skin.has_meta(Zombie.LAB_FADE_SKIN_META):
		return false
	mesh.material_override = skin.get_meta(Zombie.LAB_FADE_SKIN_META) as ShaderMaterial
	# Submit the already-loaded source rig for one frame, discarding every
	# pixel. A hidden rig prepares surfaces but leaves the draw variants cold.
	mesh.set_instance_shader_parameter(&"corpse_fade", 1.0)
	model.position = effects.to_local(_attacker.global_position + _attacker_visual.global_basis.z * 1.1)
	effects.add_child(model)
	_prepare_living_skin_pipelines(mesh, skin)
	RenderingServer.frame_post_draw.connect(model.queue_free, CONNECT_ONE_SHOT)
	return true

func _prepare_living_skin_pipelines(mesh: MeshInstance3D, skin: ShaderMaterial) -> void:
	var floor := get_node_or_null("../Ground/Mesh") as MeshInstance3D
	if floor == null or not floor.is_visible_in_tree():
		return
	var box := floor.mesh as BoxMesh
	if box == null:
		return
	var floor_point := floor.to_local(_attacker.global_position)
	var half_size := box.size * 0.5
	floor_point = Vector3(clampf(floor_point.x, -half_size.x + 1.0, half_size.x - 1.0), 0.0,
		clampf(floor_point.z, -half_size.z + 1.0, half_size.z - 1.0))
	var occluded_position := floor.to_global(floor_point)
	# Use the original skin and shadow mode to prepare the first living draw.
	_add_skin_pipeline_sample(mesh, skin, occluded_position, mesh.cast_shadow)
	_add_skin_pipeline_sample(mesh, _get_target_outline_material(), occluded_position,
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	if skin.has_meta(Zombie.LAB_FLASH_SKIN_META):
		_add_skin_pipeline_sample(mesh, skin.get_meta(Zombie.LAB_FLASH_SKIN_META), occluded_position,
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

func _add_skin_pipeline_sample(mesh: MeshInstance3D, material: Material, occluded_position: Vector3,
		shadow_mode: GeometryInstance3D.ShadowCastingSetting) -> void:
	# Submit the same skinned surface inside the opaque floor for one frame.
	var sample := MeshInstance3D.new()
	sample.mesh = mesh.mesh
	sample.skin = mesh.skin
	sample.material_override = material
	sample.cast_shadow = shadow_mode
	sample.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mesh.add_sibling(sample)
	sample.skeleton = mesh.skeleton
	sample.global_transform = mesh.global_transform.scaled_local(Vector3.ONE * 0.12)
	sample.global_position = occluded_position

func _prewarm_baby_assets(may_prewarm_baby: Callable, may_batch_baby_bake: Callable) -> void:
	var root := _private_research_root()
	if root.is_empty() or _baby_visual != null:
		return
	var directory := root.path_join(SOURCE_DIR).path_join(BABY_DIR)
	# Let the scene draw before beginning to import one clip per frame.
	await _baby_preparation_frame
	for name: StringName in BABY_CLIPS:
		if name == Zombie.IDLE:
			continue
		if not await _wait_for_baby_preparation(may_prewarm_baby):
			return
		var path := _clip_path(directory, BABY_CLIPS[name][0])
		var clip := _load_baby_clip(path, name)
		if clip == null:
			_baby_prepared_clips.clear()
			return
		_baby_prepared_clips[path] = clip
	if not await _wait_for_baby_preparation(may_prewarm_baby):
		return
	if not _begin_baby_build():
		_clear_baby_build()
		return
	var building := _baby_build_model
	# Give Mobile a draw while the imported rig is still being baked so
	# pipeline compilation doesn't share the first frame with live zombies.
	if not _baby_bake_steps.is_empty() and RenderingServer.get_current_rendering_method() == &"mobile" \
			and DisplayServer.get_name() != "headless":
		var preview := building.duplicate(0) as Node3D
		_baby_pipeline_sample_prepared = _prepare_corpse_fade_pipeline(preview, "SK_BabyZombie")
		if not _baby_pipeline_sample_prepared:
			preview.free()
	# Keep imports on separate frames. Faster baking is only needed while
	# the requested mixed wave is waiting for its Baby Zombie rig.
	while not _baby_bake_steps.is_empty():
		if not await _wait_for_baby_preparation(may_prewarm_baby):
			return
		if not is_instance_valid(building) or _baby_build_model != building:
			return
		var deadline := Time.get_ticks_usec()
		if may_batch_baby_bake.call():
			deadline += BABY_BAKE_BUDGET_USEC
		while not _baby_bake_steps.is_empty():
			var step: Callable = _baby_bake_steps.pop_front()
			step.call()
			if Time.get_ticks_usec() >= deadline:
				break
	_finish_baby_build()

func _wait_for_baby_preparation(may_prewarm_baby: Callable) -> bool:
	while is_inside_tree() and _baby_visual == null:
		# The group's signal stops with this scene, including during preset retry.
		await _baby_preparation_frame
		if not is_inside_tree() or _baby_visual != null:
			return false
		if may_prewarm_baby.call():
			return true
	return false

func _load_baby_assets() -> void:
	if not _begin_baby_build():
		_clear_baby_build()
		return
	# A live spawn press reuses the detached rig and finishes its remaining work.
	while not _baby_bake_steps.is_empty():
		var step: Callable = _baby_bake_steps.pop_front()
		step.call()
	_finish_baby_build()

func _begin_baby_build() -> bool:
	if _baby_build_model != null:
		return true
	var root := _private_research_root()
	if root.is_empty():
		return false
	var source := root.path_join(SOURCE_DIR)
	var directory := source.path_join(BABY_DIR)
	var digit_path := source.path_join("Cues/UI/T_DamageNumbers.png")
	if not _verified(source.path_join(ZOMBIE_DIR).path_join("T_Zombie.png"), SKIN_HASH) \
			or not _verified(digit_path, DIGIT_HASH):
		return false
	var idle_path := _clip_path(directory, BABY_IDLE)
	if not _verified(idle_path, BABY_CLIPS[Zombie.IDLE][1]):
		return false
	var model := _import_gltf(idle_path, 0, false)
	if model == null:
		return false
	var player := model.get_node_or_null("AnimationPlayer") as AnimationPlayer
	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if player == null or skeleton == null or not _add_baby_clips(directory, player):
		model.free()
		return false
	var layout := _fit_baby_ragdoll(skeleton)
	if _digits.is_empty():
		_digits = Feedback.load_digits(digit_path)
	if layout.is_empty() or _digits.size() != 10:
		model.free()
		return false
	_prepare_lab_skin(model, "SK_BabyZombie")
	_baby_build_model = model
	_baby_build_layout = layout
	if actions_stuff_available:
		_baby_bake_steps = _actions_stuff_steps(player, skeleton, true)
	return true

func _finish_baby_build() -> void:
	var model := _baby_build_model
	var player := model.get_node("AnimationPlayer") as AnimationPlayer
	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	player.play(Zombie.SPAWN)
	player.advance(0.0)
	player.stop(true)
	model.set_meta(Zombie.PREPARED_SPAWN_POSE, true)
	var packed := PackedScene.new()
	if packed.pack(model) == OK:
		if get_node_or_null("../Ground/Collision") is CollisionShape3D:
			_pack_simulator_template(skeleton, _baby_build_layout)
		_baby_build_layout.wall_handoff_idle_pose = Ragdoll.capture_wall_handoff_idle(skeleton, player, Zombie.IDLE)
		_baby_ragdoll_layout = _baby_build_layout
		_baby_visual = packed
		if not _baby_pipeline_sample_prepared and _prepare_corpse_fade_pipeline(model, "SK_BabyZombie"):
			_baby_build_model = null
	_clear_baby_build()

func _pack_simulator_template(skeleton: Skeleton3D, layout: Dictionary) -> void:
	var builder := Ragdoll.new()
	layout.simulator_template = builder.pack_dormant_simulator(skeleton, layout.parts, layout.bones, layout.offsets, 0)
	layout.skin_binding = Ragdoll.SkinBinding.new()
	builder.free()

func _clear_baby_build() -> void:
	_baby_bake_steps.clear()
	_baby_prepared_clips.clear()
	_baby_build_layout = {}
	_baby_pipeline_sample_prepared = false
	if _baby_build_model != null:
		_baby_build_model.free()
		_baby_build_model = null

func _add_actions_stuff(player: AnimationPlayer, skeleton: Skeleton3D, baby: bool) -> void:
	for step: Callable in _actions_stuff_steps(player, skeleton, baby):
		step.call()

func _actions_stuff_steps(player: AnimationPlayer, skeleton: Skeleton3D, baby: bool) -> Array[Callable]:
	var release := Zombie.BABY_ATTACK_FOCUS_END if baby else Zombie.LAB_ATTACK_HIT_SECTION
	var contact := Zombie.BABY_ATTACK_CONTACT if baby else Zombie.MELEE_CONTACT_TIME
	var steps := Zombie.ActionsStuff.bake_steps(player, skeleton,
		Vector3(release, contact, player.get_animation(Zombie.ATTACK).length),
		player.get_animation(Zombie.SPAWN).length, Zombie.STAGGER_DURATION, baby, _actions_stuff_pack)
	if not steps.is_empty() and _actions_stuff_pack.has("land"):
		steps.append(func():
			var landing := Zombie.ActionsStuff.LandingPose.new(skeleton, _actions_stuff_pack.land)
			if baby:
				_baby_landing = landing
			else:
				_adult_landing = landing)
	return steps

func _add_baby_clips(directory: String, player: AnimationPlayer) -> bool:
	if not player.has_animation(BABY_IDLE):
		return false
	var library := player.get_animation_library(&"")
	library.rename_animation(BABY_IDLE, Zombie.IDLE)
	player.get_animation(Zombie.IDLE).loop_mode = Animation.LOOP_LINEAR
	for name: StringName in BABY_CLIPS:
		if name == Zombie.IDLE:
			continue
		var path := _clip_path(directory, BABY_CLIPS[name][0])
		var clip: Animation = _baby_prepared_clips.get(path)
		if clip == null:
			clip = _load_baby_clip(path, name)
		if clip == null:
			return false
		if name in Zombie.WALK_CLIPS:
			clip.loop_mode = Animation.LOOP_LINEAR
		library.add_animation(name, clip)
	return true

func _load_baby_clip(path: String, name: StringName) -> Animation:
	var source: Array = BABY_CLIPS[name]
	if not _verified(path, source[1]):
		return null
	# Keep constant hip keys so clips can restore the full-size pose after spawn.
	var imported := _import_gltf(path, GLTFDocument.IMPORT_FLAG_DISCARD_MESHES_AND_MATERIALS, false)
	if imported == null:
		return null
	var source_player := imported.get_node_or_null("AnimationPlayer") as AnimationPlayer
	var clip := source_player.get_animation(source[0]) if source_player != null and source_player.has_animation(source[0]) else null
	imported.free()
	return clip

func _fit_baby_ragdoll(skeleton: Skeleton3D) -> Dictionary:
	var offsets := {}
	var joints := {}
	var chest := Transform3D(Basis.IDENTITY, BABY_PARTS[0][1])
	for part: Array in BABY_PARTS:
		var name: String = part[0]
		var bone := skeleton.find_bone(Zombie.RAGDOLL_BONES[name])
		if bone < 0:
			return {}
		var rest := skeleton.get_bone_global_rest(bone)
		var centre := Transform3D(Basis.IDENTITY, part[1])
		offsets[name] = rest.affine_inverse() * centre
		if name == "Chest":
			continue
		var along := (centre.origin - rest.origin).normalized()
		var cross := Vector3.RIGHT.slide(along).normalized()
		var anchor := Transform3D(Basis(along, cross, along.cross(cross)), rest.origin)
		joints[name] = {"parent": "Chest", "child_frame": centre.affine_inverse() * anchor,
			"parent_frame": chest.affine_inverse() * anchor, "swing": part[4], "twist": part[5]}
	return {"parts": BABY_PARTS, "bones": Zombie.RAGDOLL_BONES, "offsets": offsets, "joints": joints}

func _add_clips(directory: String, player: AnimationPlayer) -> bool:
	var library := player.get_animation_library(&"")
	player.get_animation(Zombie.IDLE).loop_mode = Animation.LOOP_LINEAR
	for name: StringName in CLIP_HASHES:
		if name == Zombie.IDLE:
			continue
		var imported := _import_gltf(_clip_path(directory, name), GLTFDocument.IMPORT_FLAG_DISCARD_MESHES_AND_MATERIALS)
		if imported == null:
			return false
		var clip_player := imported.get_node_or_null("AnimationPlayer") as AnimationPlayer
		var clip := clip_player.get_animation(name) if clip_player != null and clip_player.has_animation(name) else null
		imported.free()
		if clip == null:
			return false
		if name in Zombie.WALK_CLIPS:
			clip.loop_mode = Animation.LOOP_LINEAR
		library.add_animation(name, clip)
	return true

func _clip_path(directory: String, clip: StringName) -> String:
	return directory.path_join("Animations/%s.glb" % clip)

func _verified(path: String, expected_hash: String) -> bool:
	return FileAccess.file_exists(path) and FileAccess.get_sha256(path) == expected_hash

func _import_gltf(path: String, flags := 0, remove_immutable_tracks := true) -> Node3D:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(path, state, flags) != OK:
		return null
	return document.generate_scene(state, 30.0, false, remove_immutable_tracks) as Node3D
