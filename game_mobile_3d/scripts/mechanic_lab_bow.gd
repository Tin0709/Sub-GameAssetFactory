extends "res://scripts/mechanic_lab_cross_pollinator.gd"
## Standard Bow (MD2 SW.Item.Bow and SW.Projectile.Type.PlayerBow).

signal arrow_impact(hit: Dictionary, direction: Vector3, serial: int, strike: Dictionary)

const BOW_DIRECTORY := Source.EQUIPMENT + "Bow/"
const BOW_CLIPS := Source.ANIMATIONS + "Weapons_Ranged/Bow/"
const BOW_LIBRARY := &"private_standard_bow"
const ACTION := "NativeBowAction"
const RELEASE := "NativeBowRelease"
const AMMO_LIMIT := 15
const ATTACK_PERIOD_SECONDS := 0.4
const CHARGE_TIME := 0.35
const CHARGE_CUE_SHADER := preload("res://materials/mechanic_lab_bow_charge_cue.gdshader")
const CHARGE_CUE_SIZE := 0.34
const CHARGE_CUE_COVER_RADIUS := 0.241 # Half-diagonal of the largest billboard.
const CHARGE_CUE_COVER_BOXES := 2
const DRAW_START := 19.0 / 30.0
const DRAW_HOLD := 35.0 / 30.0
const RELEASE_START := 40.0 / 30.0
const RELEASE_END := 49.0 / 30.0
const ARROW_OFFSET := Vector3(0.0, 0.0, 0.25)
# The visible source helper has this same grip in all four mesh states.
# Hidden helpers translate away and collapse. Keep their visibility swap
# separate from transform blending when entering or leaving the action.
const ACTION_GRIP := Transform3D(Basis(Vector3(0.988020, 0.0, -0.154326), Vector3.UP,
	Vector3(0.154326, 0.0, 0.988020)), Vector3(-0.063292, 0.0, 0.0))
const BOW_TEXTURE_HASH := "de26aae28cad9cadbbe66690e9dd64e0f214cbc855ef6181136c200785e3774f"
const BOW_ACTION_HASH := "0a1c257e8f65b37137d3a9883bb6bc92dfd127d97944f3961e6fdc0f375d9775"
const MESH_HASHES := [
	"94c3a91ed8c1612801bd67eed7b3004b171b6aec37218bd563a38dde544e3032",
	"ccadf0abfd8dfe5e909c04d61a46ad5b7cc75af6031923943ca60e70f64d601c",
	"a2f0ad9e71e9e51e890322fd138164e38399e67c8ba6573fb4536782d2849f98",
	"7f1ebbd85281a36e6baa1a6725f40cd38bc0466369ea5e9aca4b4bc12581a5fc",
]
const BOW_AUDIO := "Items/Weapons/Weapon_Ranged/Bow/sfx_item_bow_"
# Original Lab takes for the four impact receivers. The MD2 event's
# exact Wwise sample routing is unavailable in the local research data.
const IMPACT_TAKES := {
	&"bow_hit_grass": [
		preload("res://assets/audio/bow_impacts/grass_1.wav"),
		preload("res://assets/audio/bow_impacts/grass_2.wav"),
	],
	&"bow_hit_dirt": [
		preload("res://assets/audio/bow_impacts/dirt_1.wav"),
		preload("res://assets/audio/bow_impacts/dirt_2.wav"),
	],
	&"bow_hit_stone": [
		preload("res://assets/audio/bow_impacts/stone_1.wav"),
		preload("res://assets/audio/bow_impacts/stone_2.wav"),
	],
	&"bow_hit_target": [
		preload("res://assets/audio/bow_impacts/target_1.wav"),
		preload("res://assets/audio/bow_impacts/target_2.wav"),
	],
}
const FIRE_HASHES := [
	"87d65b42844e98537291112f60ffe8794ca4518a0f391a88b9af4d318886ae83",
	"ec0add126304f2ac31e72f6cc2734d0a8914b792c98f209c2fb0d23d58f67017",
	"08194b49d8f9787292fdd1d5b1d3f54131d24baea81d3386bc09cbd1464dad47",
]
const DRAW_HASHES := [
	"466d1ce590f2a99a67032504ad57c951b6c453237ff3839590d05d2a586fe176",
	"027c8abc258adce6ac341a6012902610effd7ab33b1039c3d654e3558bf141cb",
	"695f40788b872b48666c37bbb2c657bcc2b003174abb4ed1cf99f27e9971301a",
	"769745bc1c4087777b2e44b34544dd0120dcc5305d5798ea108d59619897fdfe",
]
const UNEQUIP_HASH := "239661f95e473b6fabf68a4eda7a0e2848560d22eb915c7f32d970a98ed6dcfc"
const CHARGED_FLIGHT_AUDIO := "Items/Effects/sfx_item_arrowChargedWhoosh-%03d_soundWave.ogg"
const NORMAL_FLIGHT_TAKES := [
	preload("res://assets/audio/bow_flight/whoosh_1.wav"),
	preload("res://assets/audio/bow_flight/whoosh_2.wav"),
]
const CHARGED_FLIGHT_HASHES := [
	"cfcbda59f75f1bdf1764045ff59dc3c30f018238266edb2907c8947807c132f2",
	"a40576121f7ccf450585063064e0ff93f727918b289288f72efd2a2fb0373990",
	"f7c499b2f38fc4b193ab6aa4d69bfc0c26e9af2bd5bf81064fc868e14e090955",
	"df75c753563fe5c13e70fb79b90bdca31de58de5b117b1922a13d5625d8a6ed8",
]
const NORMAL_STRIKE := {"damage": 18, "strength": 500.0, "angle": 25.0, "stagger": 22.5}
const CHARGED_STRIKE := {"damage": 54, "strength": 500.0, "angle": 25.0, "stagger": 22.5}

var charge_wall_cover: Callable
var _charge_cue: MeshInstance3D
var _charge_cue_material: ShaderMaterial
var _charge_cover_count := 0
var _charge_cover_cylinder_mask := 0
var _charge_cue_cover := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, WORLD_MASK)

func _ready() -> void:
	super._ready()
	_charge_cue_cover.hit_from_inside = true
	_charge_cue = _make_charge_cue()
	_charge_cue.name = "BowChargeCue"
	_charge_cue_material = (_charge_cue.mesh as QuadMesh).material as ShaderMaterial
	_charge_cue.hide()
	add_child(_charge_cue)

static func _make_charge_cue() -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = CHARGE_CUE_SHADER
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * CHARGE_CUE_SIZE
	quad.material = material
	var cue := MeshInstance3D.new()
	cue.mesh = quad
	cue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cue.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return cue

static func make_charge_pipeline_sample() -> MeshInstance3D:
	var sample := _make_charge_cue()
	sample.name = "BowChargePipelineSample"
	sample.set_instance_shader_parameter(&"opacity_scale", 0.0)
	return sample

static func is_fully_drawn(held_time: float) -> bool:
	return held_time >= CHARGE_TIME - 0.00001

func present_charge_cue(age: float, display_pose: Transform3D, actor_position: Vector3) -> void:
	if age < 0.0:
		_charge_cue.hide()
		return
	var muzzle := display_pose * ARROW_OFFSET
	# A billboard can pass the camera depth test after its anchor crosses a thin wall.
	# Check the interpolated actor-to-muzzle path before drawing the glint.
	_charge_cue_cover.from = Vector3(actor_position.x, muzzle.y, actor_position.z)
	_charge_cue_cover.to = muzzle
	_charge_cue.visible = get_world_3d().direct_space_state.intersect_ray(_charge_cue_cover).is_empty()
	if not _charge_cue.visible:
		return
	_charge_cue.global_position = muzzle
	_charge_cue.set_instance_shader_parameter(&"charge_age", minf(age, 0.18))
	if charge_wall_cover.is_valid():
		var cover: Dictionary = charge_wall_cover.call(
			muzzle, CHARGE_CUE_COVER_RADIUS, CHARGE_CUE_COVER_BOXES, RID(), -1, muzzle)
		var axes: PackedVector4Array = cover.get("axes", PackedVector4Array())
		var count := floori(axes.size() / 3.0)
		if count != _charge_cover_count:
			_charge_cover_count = count
			_charge_cue_material.set_shader_parameter(&"cover_count", count)
		var cylinder_mask: int = cover.get("cylinder_mask", 0)
		if cylinder_mask != _charge_cover_cylinder_mask:
			_charge_cover_cylinder_mask = cylinder_mask
			_charge_cue_material.set_shader_parameter(&"cover_cylinder_mask", cylinder_mask)
		if count > 0:
			axes.resize(CHARGE_CUE_COVER_BOXES * 3)
			_charge_cue_material.set_shader_parameter(&"cover_axes", axes)

func reset() -> void:
	super.reset()
	_charge_cue.hide()

static func icon() -> Texture2D:
	return Source.icon(BOW_DIRECTORY, "T_UI_Bow_Icon",
		"882cb02d019ce04fda985984a8d52575fa7bcce79070f40cd3f26b4859c19eb3")

static func load_bow_meshes(actor: CharacterBody3D, root: String) -> Array[Mesh]:
	var meshes: Array[Mesh] = []
	for frame in MESH_HASHES.size():
		var mesh := Source.load_mesh(actor, root, BOW_DIRECTORY, "SM_Bow_F%d" % frame,
			MESH_HASHES[frame], "T_Bow", BOW_TEXTURE_HASH)
		if mesh == null:
			return []
		meshes.append(mesh)
	return meshes

static func combat_profile(root: String) -> Dictionary:
	var result := Source.profile()
	var action := Source.clip(root, BOW_CLIPS, "Player_Bow_Action", ACTION, 49, BOW_ACTION_HASH, "attack")
	var recovery := Source.clip(root, BOW_CLIPS, "Player_Bow_Action", RELEASE, 49, BOW_ACTION_HASH, "recovery")
	result.additional_clips.assign([action, recovery])
	var shot := Source.window(action, recovery, 1.0, 1.0 / 120.0, 1.0 / 60.0, ATTACK_PERIOD_SECONDS)
	shot.attack_duration = ATTACK_PERIOD_SECONDS
	shot.recovery_duration = RELEASE_END - RELEASE_START
	# The actor owns hold/release and samples the authored action on its own clock.
	result.windows.assign([shot, shot, shot])
	return result

static func load_action(actor: CharacterBody3D, root: String) -> bool:
	if not actor.animation_player.has_animation_library(BOW_LIBRARY):
		actor._load_private_combat_clips(combat_profile(root), BOW_LIBRARY)
	return actor.animation_player.has_animation_library(BOW_LIBRARY)

static func mesh_state(action_time: float) -> int:
	# Scale helpers in Player_Bow_Action switch the four authored mesh frames.
	var frame := floori(action_time * 30.0 + 0.0001)
	if (frame >= 33 and frame < 41) or frame == 0:
		return 3
	if frame >= 29 and frame < 33:
		return 2
	if (frame >= 25 and frame < 29) or frame == 1 or frame == 41:
		return 1
	return 0

func _ammo_capacity() -> int:
	return AMMO_LIMIT

func _ammo_recharge_period() -> float:
	return 1.2

func fire_arrow(origin: Vector3, direction: Vector3, serial: int, clearance_start: Vector3,
		charged: bool, launch_sample := -1.0, close_point := Vector3.INF) -> bool:
	if ammo == 0:
		return false
	return _fire_projectile(origin, direction, serial, clearance_start, 90.0 if charged else 45.0,
		CHARGED_STRIKE if charged else NORMAL_STRIKE, charged, launch_sample, close_point)

func _report_impact(hit: Dictionary, direction: Vector3, serial: int, strike: Dictionary) -> void:
	super._report_impact(hit, direction, serial, strike)
	arrow_impact.emit(hit, direction, serial, strike)

func setup_audio(audio: Node, root: String) -> void:
	setup_launch_audio(audio)
	for group: StringName in IMPACT_TAKES:
		audio._groups[group] = IMPACT_TAKES[group]
	audio._groups[&"bow_flight"] = NORMAL_FLIGHT_TAKES
	for i in FIRE_HASHES.size():
		audio._queue_weapon_sample(root, &"bow_fire", BOW_AUDIO + ("fire-%03d.ogg" % (i + 1)), FIRE_HASHES[i])
	for i in DRAW_HASHES.size():
		audio._queue_weapon_sample(root, &"bow_draw", BOW_AUDIO + ("load-%03d.ogg" % (i + 1)), DRAW_HASHES[i])
	audio._queue_weapon_sample(root, &"bow_unequip", BOW_AUDIO + "unequip.ogg", UNEQUIP_HASH)
	# PlayerBow's projectile switch distinguishes the charged whoosh from
	# the ordinary and supercharged branches.
	for i in CHARGED_FLIGHT_HASHES.size():
		audio._queue_weapon_sample(root, &"bow_charged_flight", CHARGED_FLIGHT_AUDIO % (i + 1),
			CHARGED_FLIGHT_HASHES[i])

func _play_release_audio(point: Vector3) -> void:
	_play_audio(&"bow_fire", point, -9.0)

func _flight_audio_group(charged: bool) -> StringName:
	return &"bow_charged_flight" if charged else &"bow_flight"

func play_charge(point: Vector3) -> void:
	_play_audio(&"bow_draw", point, -15.0)

func play_impact(point: Vector3, surface: String, hit_target := false) -> void:
	if is_instance_valid(_combat_audio):
		_combat_audio.play_projectile_impact(StringName("bow_hit_" + surface), point, -11.0, hit_target)

func play_switch(equipped: bool, point: Vector3) -> void:
	if not equipped:
		_play_audio(&"bow_unequip", point, -15.0)

func _play_audio(group: StringName, point: Vector3, gain: float) -> void:
	if is_instance_valid(_combat_audio) and _combat_audio.enabled:
		_combat_audio._play_weapon_cue(group, point, gain)
