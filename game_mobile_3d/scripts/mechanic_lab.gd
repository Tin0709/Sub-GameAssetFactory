extends Node3D

signal preset_trial_ready(slot: String)

const PlayerFactory := preload("res://scripts/world_map_player_factory.gd")
const PlayerPresentation := preload("res://scripts/world_map_presentation.gd")
const SourceTerrain := preload("res://scripts/world_map_source_terrain.gd")
const WorldLook := preload("res://scripts/world_map_look.gd")
const WorldShowcase := preload("res://scripts/world_map_showcase.gd")
const WorldAmbient := preload("res://scripts/world_map_ambient.gd")
const CombatAudio := preload("res://scripts/mechanic_lab_combat_audio.gd")
const STEP_DIRECTORY := "extracted/2026-10-26 12-46-42/Game/Spicewood/Audio/Wwise/Events/Spicewood/Mobs/Mob_Companion/Blub"
# The same checksum-pinned families used by the private terrain ambience manifest.
const FLOOR_STEP_BANKS := {
	"grass": ["sfx_player_stepGrass-%03d_soundWave", [
		["563c4a955a79801b18792cdf18540f7174d26422112d031c4c6f234a3b946fc8", 0.4109583333333333],
		["489163367e0aa59ca62831612dc4d569ba09a81d667d30acf67459410fce708f", 0.5076875],
		["b620f2dce941577f0187926514650fa0c473002a61d0c0e6d4b04c01e914cb80", 0.42802083333333335],
		["d69e3759473ca778bbf93e7e8699d3b0b27694947356c5455c08fa126f5adde2", 0.45277083333333334],
		["4c0e995a7f8493e99a81ac56d9157c7c0d1297e97cdb3949f4ff171d1e918072", 0.5732708333333333],
		["9ee5b276ce70dac9fd60349f3caf1bfef533d2f87ed4cebacbcdbf978380e05f", 0.5477291666666667],
	]],
	"dirt": ["sfx_player_step_carapaceDryDirt-%03d", [
		["00eb92e0d76759bf6cd759237a747946ccbf0b5c5595ad417c61d2064079ef81", 0.2720416666666667],
		["ecff9809f2eab8c68f9fdc38a7dfbddd163dfd44b2cdbb0a9c2529f64ff8a6c7", 0.30285416666666665],
		["b90e7ac6d5b43d738c6e1a9303ed150318ac7577295efabf037bb17dbd1bc27c", 0.368375],
		["6518f75ffe39612af951d02d3d057efd5d040b2316ab47a5b9e9709abd0d7253", 0.5289791666666667],
		["e36cad2fd7e5996af3055a8dc5f02163ce1fe37277584d763e71e47302cb2b3b", 0.40697916666666667],
		["a22a71e0e2c5121e10dd751dc930d208a4036c112bf7ef85f8e0e49c0b3f83d8", 0.41002083333333333],
	]],
	"stone": ["sfx_player_stepStone-%03d_soundWave", [
		["09d68ffcb4fe957525e00202c23dc76104a538c2469125325a39f8307f40c5b0", 0.3658125],
		["94d20506c3a390f86b3020e22441570622e5021d21e2f12256d5293f9a6c8d0d", 0.25397916666666664],
		["0cb0c0d9186a66ece757e4519c81d36da89949b7985bde1a044d0be777f69495", 0.336375],
		["18643c8a0cf9d9fd07ea6f9e9e5fea2cc87db4cabcafbf97212467a6306d4374", 0.303375],
		["7ed8bfe965ada0659afb87f1d1245f97c045e9cb97b93737ae0643d415a63f2e", 0.29654166666666665],
		["c18e06e5c20c27318ed7a4f4fb9187ce059cb31e3b3bfde671bc00014ff9b2b8", 0.31616666666666665],
	]],
}
const MovementDust := preload("res://scripts/mechanic_lab_movement_dust.gd")
const ImpactMarks := preload("res://scripts/mechanic_lab_impact_marks.gd")
const GROUND_SLAM_SHADER := preload("res://materials/mechanic_lab_ground_slam.gdshader")
const GROUND_SPARK_SHADER := preload("res://materials/mechanic_lab_ground_sparks.gdshader")
const BodyWallMask := preload("res://scripts/mechanic_lab_body_wall_mask.gd")
const BLADE_WALL_SHADER := preload("res://materials/mechanic_lab_axe_wall.gdshader")
const SABRE_WALL_SHADER := preload("res://materials/mechanic_lab_sabre_wall.gdshader")
const BLADE_WALL_LIMIT := 4
const BLADE_WALL_PROBE_SIZE := Vector3(4.8, 5.0, 4.8)
const BLADE_WALL_POSE_MARGIN := 0.06
const SPLASH_FLASH_UNDIMMED_COUNT := 6
const SPLASH_FLASH_SMALL_GROUP_COUNT := 2
const SPLASH_FLASH_SMALL_GROUP_PEAK := 0.68
const SPLASH_FLASH_BODY_MARGIN := 0.12
const SPLASH_FLASH_MIN_SCALE := 0.45
const SPLASH_NUMBER_UNDIMMED_COUNT := 12
const SPLASH_NUMBER_MIN_OPACITY := 0.58
const AERIAL_NUMBER_FOCUS_MIN_HITS := 4
const AERIAL_SECONDARY_NUMBER_OPACITY := 0.78
const GROUND_SLAM_RADIUS := 0.68
const COMPACT_GROUND_SLAM_RADIUS := 0.54
const NEON_SLAM_SCALE := 2.25
const GROUND_SLAM_MAX_NEIGHBORS := 8
const GROUND_SLAM_DURATION := 0.23
const GROUND_SLAM_MAX_CLIPS := 8
const GROUND_SLAM_MAX_CANDIDATES := 32
const GROUND_SLAM_SEAM_EPSILON := 0.00001
const GROUND_SLAM_HEIGHT := 0.025
const GROUND_SLAM_CORNERS := [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]
const GROUND_SLAM_SIDES := [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]
const TOOL_SHAKE_HEIGHT_FRACTION := 0.0056
const ZombieStepDust := preload("res://scripts/mechanic_lab_zombie_step_dust.gd")
const LabZombie := preload("res://scripts/mechanic_lab_zombie.gd")
const LabZombieGroup := preload("res://scripts/mechanic_lab_zombies.gd")
const MovementWind := preload("res://scripts/mechanic_lab_movement_wind.gd")
const LabGrass := preload("res://scripts/mechanic_lab_grass.gd")
const PrivateOverworldBundle := preload("res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/private_bundle.gd")
const Sword := preload("res://scripts/mechanic_lab_sword.gd")
const CurvedGreatsword := preload("res://scripts/mechanic_lab_curved_greatsword.gd")
const WeaponSource := preload("res://scripts/mechanic_lab_weapon_source.gd")
const CrossPollinator := preload("res://scripts/mechanic_lab_cross_pollinator.gd")
const Gauntlets := preload("res://scripts/mechanic_lab_gauntlets.gd")
const MeleeTools := preload("res://scripts/mechanic_lab_melee_tools.gd")
const Bow := preload("res://scripts/mechanic_lab_bow.gd")
const PROJECTILE_SHADERS := [CrossPollinator.TRAIL_SHADER, CrossPollinator.ImpactSparks.SHADER,
	Bow.CHARGE_CUE_SHADER, CrossPollinator.EMBEDDED_SHADER]
const SLOW_RENDERER_IDLE_INTERVAL_US := 250000
const SLOW_RENDERER_MAX_FRAME_CREDIT_US := 100000
const CROSSBOW_LOOK_CLIP := "NativeLabCrossbowLook"
const NOVELTY_PREPARE_IDLE_SECONDS := 0.5
const PlayerAppearance := preload("res://scripts/mechanic_lab_player_skin.gd")
const IDLE_NOVELTIES := {
	"NativeLabBowLook": ["Player_Idle_Novelty_LookAround",
		"0961de63ea6a6e30ae524952f937604ad574aac02fa9fd8cd0bf016862556661"],
	CROSSBOW_LOOK_CLIP: ["Player_Idle_Novelty_LookAround_Crossbow",
		"c335441d8c7cac9f55955c05af45f152d8f834cefef681c7bd027e19695a03cd"],
	"NativeLabFistsInspect": ["Player_Idle_Novelty_ExamineWeapon_Fists",
		"d33fc4646df532e404ad9e8ce9e74d7675b0e83795584b61e42755b0c4756c70"],
}
const DamageFeedback := preload("res://scripts/mechanic_lab_zombie_feedback.gd")
const HealthBars := preload("res://scripts/mechanic_lab_health_bars.gd")
const DamageNumbers := preload("res://scripts/mechanic_lab_damage_numbers.gd")
const PLAYER_HIT_FLASH_SHADER := preload("res://materials/mechanic_lab_player_hit_flash.gdshader")
const ContactSparks := preload("res://scripts/mechanic_lab_contact_sparks.gd")
const LabAudioMix := preload("res://scripts/mechanic_lab_audio_mix.gd")
const MovementAudio := LabAudioMix.MovementAudio
const CAMERA_OFFSET := Vector3(12.0, 15.0, 16.0)
const SPAWN := Vector3(0.0, 0.03, 0.0)
const MIN_CAMERA_SIZE := 4.5
const MAX_CAMERA_SIZE := 30.0
const ZOOM_STEP := 1.15
const CLOSE_CAMERA_FRAMING_SIZE := 9.0
const CONTACT_SPARK_VIEW_PADDING := 0.22
const CLOSE_CAMERA_HEADROOM := 1.65
const CAMERA_VERTICAL_SPEED := 10.0
const RIBBON_SAMPLE_CAPACITY := 48
const SABRE_TAP_BUFFER := 0.16
const MAX_PLAYER_HEALTH := 100
const CROWD_SPAWN_COUNTS := [1, 10, 25, 50, 100, 150, 200]
const DEFAULT_CROWD_SPAWN_COUNT := 100
const CROWD_SPAWN_LIMIT_PER_FRAME := 5
const CROWD_SPAWN_BUDGET_USEC := 2500
const CROWD_PREWARM_PAUSE_COUNT := 50
const PLAYER_HIT_FLASH_DURATION := 0.10
const PLAYER_DAMAGE_TINT := Color(1.0, 0.18, 0.22)
const PLAYER_DAMAGE_DRAW_PRIORITY := 103
const PLAYER_DAMAGE_GLYPH_GAP := 0.04
const PLAYER_DAMAGE_IN_FLIGHT_MARGIN := 0.06
const PLAYER_DAMAGE_MAX_SIDE_ADJUSTMENT := 0.5
const CONTACT_LIGHT_DURATION := 0.17
const CONTACT_SHADOW_LAYER := 1 << 18
const CONTACT_SHADOW_LIMIT := 8
const CONTACT_SHADOW_CANDIDATE_LIMIT := 4 * CONTACT_SHADOW_LIMIT
const HEAVY_SHAKE_DURATION := 0.20
const HEAVY_SHAKE_HZ := 15.0
# These finishers share MD2's SmallMildFlashCameraShake class.
# Calibrate its horizontal motion from recorded Sword impacts.
const SMALL_MILD_SHAKE_DURATION := 0.28
const SMALL_MILD_SHAKE_HZ := 8.0
const FINISHER_SHAKE_INNER_RADIUS := 1.5
const FINISHER_SHAKE_OUTER_RADIUS := 3.0
const FINISHER_SHAKE_HEIGHT_FRACTION := 0.008
# Both Gauntlets rows use MD2's SubtleFlashCameraShake class. Its amplitude
# is unrecovered, so use a quieter version of the Lab's existing pulse.
const GAUNTLET_FINISHER_SHAKE_HEIGHT_FRACTION := 0.004
const PRIVATE_CONTROLS := "WASD di chuyển · Shift đi bộ · Space nhảy · Chuột trái / E %s · R về giữa"
const TIME_PRESETS := [2.5, 7.0, 12.0, 16.5, 18.5, 19.5, 22.0]
# AM_Player_Sabre_JumpAttack: first PostAudioEvent minus LandingStart.
const SABRE_LANDING_SWING_DELAY := 0.033083633
# AM_Player_Sabre_JumpAttack: PlayDebrisEffect minus LandingStart.
const SABRE_LANDING_DEBRIS_DELAY := 0.045126423
const SABRE_LANDING_BURST_REACH := 1.5
# The Cleaver dive damages around the player, but the blade meets the floor ahead.
const CLEAVER_LANDING_BURST_REACH := 1.40
const SABRE_LANDING_CUES := [
	{"time": 0.281534761, "effect": MeleeTools.GroundEffect.DUST, "offset": Vector2(0.0, 0.90)},
	{"time": 0.285736203, "effect": MeleeTools.GroundEffect.SHAKE, "medium": true},
	{"time": 0.290357769, "effect": MeleeTools.GroundEffect.SHOCKWAVE, "offset": Vector2(0.0, 1.75), "impact_burst": true},
]
# The Gauntlets debris notify names the impact decal at local Y 180 cm.
# The Lab maps that axis along the strike direction.

# Saved IDs are independent of the menu order. IDs 1–3 belong to retired skins.
enum PlayerSkin { MD2 = 0, JADE = 4, REX, JAKE, ROWAN, FINN, IVY, REID }
const CUSTOM_SKINS := {
	PlayerSkin.JADE: "Jade", PlayerSkin.REX: "Rex", PlayerSkin.JAKE: "Jake",
	PlayerSkin.ROWAN: "Rowan", PlayerSkin.FINN: "Finn",
	PlayerSkin.IVY: "Ivy", PlayerSkin.REID: "Reid",
}
enum CrowdComposition { ADULTS, MIXED, MOSSY, ALL_TYPES }
enum PresetAction { SAVE_A, LOAD_A, SAVE_B, LOAD_B, DEFAULTS, RETRY_A, RETRY_B }
enum SparkBudget { FULL, LOW, BALANCED, OFF }

const SPARK_WALL_BASE_SIZE := Vector3(10.0, 8.0, 10.0)
# Widen only a saturated query around separated contacts. The shader still uses eight slots.
const SPARK_WALL_CANDIDATE_LIMIT := 4 * ContactSparks.MAX_WALL_BOXES
const EFFECT_COVER_CANDIDATE_LIMIT := 4 * ContactSparks.MAX_WALL_BOXES
const SPARK_SPAWN_SCALES := {
	SparkBudget.FULL: 1.0,
	SparkBudget.LOW: 0.6,
	SparkBudget.BALANCED: 0.8,
	SparkBudget.OFF: 0.0,
}

const WALL_RETURN_LEVEL := -1 # Shares the weapon bus.
const MIX_ROWS := {
	LabAudioMix.Layer.MASTER: [&"Master", "Tổng"],
	LabAudioMix.Layer.WEAPON: [&"Weapon", "Vũ khí"],
	WALL_RETURN_LEVEL: [&"WallReturn", "Vang tường"],
	LabAudioMix.Layer.ZOMBIE: [&"Zombie", "Zombie"],
	LabAudioMix.Layer.SURFACE: [&"Surface", "Bước / tiếp đất"],
}
const RAGDOLL_PHYSICS_ROWS := {
	&"Mass": ["Khối lượng", 50.0, 200.0, &"ragdoll_mass_multiplier", "Đổi khối lượng của từng phần cơ thể."],
	&"Damping": ["Độ hãm", 25.0, 200.0, &"ragdoll_damping_multiplier", "Đổi độ hãm khi di chuyển và xoay."],
	&"JointSpan": ["Biên độ khớp", 50.0, 150.0, &"ragdoll_joint_span_multiplier", "Đổi góc xoay tối đa của các khớp."],
}
const PRESET_RANGES := {
	"launch": ^"HUD/RagdollTuning/Launch/Slider",
	"gravity": ^"HUD/RagdollTuning/Gravity/Slider",
	"ragdoll_mass": ^"HUD/RagdollPhysicsPanel/Rows/Mass/Slider",
	"ragdoll_damping": ^"HUD/RagdollPhysicsPanel/Rows/Damping/Slider",
	"ragdoll_joint_span": ^"HUD/RagdollPhysicsPanel/Rows/JointSpan/Slider",
	"corpse_seconds": ^"HUD/RagdollLifetime/Slider",
	"camera_shake": ^"HUD/CameraShake/Slider",
	"hitstop_ms": ^"HUD/Hitstop/Slider",
	"impact_opacity": ^"HUD/ImpactFxPanel/Rows/Opacity/Slider",
	"impact_duration": ^"HUD/ImpactFxPanel/Rows/Duration/Slider",
	"ribbon_opacity": ^"HUD/ImpactFxPanel/Rows/RibbonOpacity/Slider",
	"slam_opacity": ^"HUD/ImpactFxPanel/Rows/SlamOpacity/Slider",
	"slam_duration": ^"HUD/ImpactFxPanel/Rows/SlamDuration/Slider",
	"sfx_master": ^"HUD/AudioMixPanel/Rows/Master/Slider",
	"sfx_wall_return": ^"HUD/AudioMixPanel/Rows/WallReturn/Slider",
	"sfx_weapon": ^"HUD/AudioMixPanel/Rows/Weapon/Slider",
	"sfx_zombie": ^"HUD/AudioMixPanel/Rows/Zombie/Slider",
	"sfx_surface": ^"HUD/AudioMixPanel/Rows/Surface/Slider",
}
const PRESET_OPTIONS := {
	"crowd_count": ^"HUD/CrowdSpawnCount",
	"crowd_composition": ^"HUD/CrowdComposition",
	"zombie_sight": ^"HUD/ZombieSight",
	"zombie_animation": ^"HUD/ZombieGait",
	"render_scale": ^"HUD/RenderScale",
	"frame_rate": ^"HUD/FrameRate",
	"combat_fx_style": ^"HUD/ImpactFxPanel/Rows/CombatStyle",
	"contact_spark_quality": ^"HUD/ImpactFxPanel/Rows/ContactSparkQuality",
	"debris_quality": ^"HUD/ImpactFxPanel/Rows/DebrisQuality",
	"player_cover": ^"HUD/ImpactFxPanel/Rows/PlayerCover",
	"health_bar_mode": ^"HUD/ImpactFxPanel/Rows/HealthBarMode",
	"floor_surface": ^"HUD/FloorSurface",
}
const FLOOR_SURFACES := ["grass", "dirt", "stone"]

const Rifle := preload("res://scripts/mechanic_lab_rifle.gd")
enum Weapon { SABRE, SWORD, CURVED_GREATSWORD, CROSS_POLLINATOR, GAUNTLETS,
	CLEAVER, BOW, BASIC_GAUNTLETS, PICKAXE, SHOVEL, AXE, FLINT, COPPER, BIRCH, MOSS, SLATE, ROCKET_JUMPER }
const FIELD_SET := {
	Weapon.FLINT: "Flint", Weapon.COPPER: "Copper", Weapon.BIRCH: "Birch",
	Weapon.MOSS: "Moss", Weapon.SLATE: "Slate",
}
var _guns := FIELD_SET.merged({Weapon.ROCKET_JUMPER: Rifle.Rocket.LABEL})
var _rifle: Rifle
# Base radius in metres and lifetime in seconds. Some Original rims can spread
# farther when their base footprint covers only a few render pixels.
const AERIAL_SLAM_PROFILES := {
	Weapon.SABRE: {"radius": GROUND_SLAM_RADIUS, "duration": GROUND_SLAM_DURATION, "wide_radius": 0.94},
	Weapon.SWORD: {"radius": 0.72, "duration": 0.23},
	Weapon.CURVED_GREATSWORD: {"radius": 0.96, "duration": 0.30},
	Weapon.GAUNTLETS: {"radius": 0.72, "duration": 0.21},
	Weapon.CLEAVER: {"radius": 0.80, "duration": 0.25},
	Weapon.BASIC_GAUNTLETS: {"radius": 0.68, "duration": 0.19},
	Weapon.PICKAXE: {"radius": 0.78, "duration": 0.23},
	Weapon.SHOVEL: {"radius": 0.88, "duration": 0.28, "wide_radius": 1.10},
	Weapon.AXE: {"radius": 0.90, "duration": 0.26},
}
# DT_MeleePropertyDefinition: the current melee profiles share this
# AttackVariantsResetSeconds value except Shovel, whose profile overrides it.
const MELEE_VARIANT_RESET_SECONDS := 1.15
enum DebrisMode { LIGHT, COLLIDING, OFF }
# These values select the authored families in mechanic_lab_neon_palette.gdshaderinc.
enum NeonPalette { ELECTRIC, AMBER, CORAL, JADE, VIOLET }
const MELEE_NEON_PALETTES := {
	Weapon.SWORD: NeonPalette.AMBER,
	Weapon.CURVED_GREATSWORD: NeonPalette.AMBER,
	Weapon.CLEAVER: NeonPalette.AMBER,
	Weapon.GAUNTLETS: NeonPalette.CORAL,
	Weapon.BASIC_GAUNTLETS: NeonPalette.CORAL,
	Weapon.PICKAXE: NeonPalette.JADE,
	Weapon.SHOVEL: NeonPalette.JADE,
	Weapon.AXE: NeonPalette.JADE,
}
const FIELD_PALETTES := {
	Weapon.FLINT: NeonPalette.CORAL, Weapon.COPPER: NeonPalette.AMBER,
	Weapon.BIRCH: NeonPalette.ELECTRIC, Weapon.MOSS: NeonPalette.JADE,
	Weapon.SLATE: NeonPalette.VIOLET, Weapon.ROCKET_JUMPER: NeonPalette.AMBER,
}
const TOOL_TYPES := {
	Weapon.CLEAVER: MeleeTools.Tool.CLEAVER,
	Weapon.PICKAXE: MeleeTools.Tool.PICKAXE,
	Weapon.SHOVEL: MeleeTools.Tool.SHOVEL,
	Weapon.AXE: MeleeTools.Tool.AXE,
}
const MELEE_AUDIO_NAMES := {
	Weapon.CLEAVER: &"cleaver", Weapon.BASIC_GAUNTLETS: &"gauntlet",
	Weapon.PICKAXE: &"pickaxe", Weapon.SHOVEL: &"shovel", Weapon.AXE: &"axe",
}
const MELEE_HIT_FALLBACKS := {
	&"cleaver": [
		preload("res://assets/audio/melee_hits/cleaver_1.wav"),
		preload("res://assets/audio/melee_hits/cleaver_2.wav"),
	],
	&"axe": [
		preload("res://assets/audio/melee_hits/axe_1.wav"),
		preload("res://assets/audio/melee_hits/axe_2.wav"),
	],
}
const WEAPON_AUDIO_PREVIEWS := {
	Weapon.CROSS_POLLINATOR: &"crossbow_fire",
	Weapon.GAUNTLETS: &"gauntlet_hit",
	Weapon.BOW: &"bow_fire",
}

const MELEE_EQUIPMENT_NAMES := {
	Weapon.SABRE: &"sabre",
	Weapon.SWORD: &"sword",
	Weapon.CURVED_GREATSWORD: &"curved_greatsword",
	Weapon.GAUNTLETS: &"prime_gauntlet",
	Weapon.CLEAVER: &"cleaver",
	Weapon.BASIC_GAUNTLETS: &"gauntlet",
	Weapon.PICKAXE: &"pickaxe",
	Weapon.SHOVEL: &"shovel",
	Weapon.AXE: &"axe",
}

var presentation: Node
var look: WorldLook
var showcase: WorldShowcase
# The flat lab has no forest canopy. The shared lighting expects this property.
var grove: Node3D
# Keep the original shadow split in the flat arena, independent of the map layout.
# WorldShowcase owns the lantern in the Lab, which has no biome controller.
var biome_controller: Node = null
var biome_lantern_shadow_yaw_degrees := 0.0
var view_mode := "gameplay"
var spawn_position := SPAWN
var player_health := float(MAX_PLAYER_HEALTH)
var _crowd_spawns_left := 0
var _crowd_spawn_total := 0
var _crowd_base_health := false
var _crowd_mixed := false
var _crowd_mossy := false
var _mossy_audio_ready := false
var tuning_preset_directory := "user://mechanic_lab_presets"
var _preset_trial: Dictionary = {}
var _default_tuning := {}
var _previous_msaa: Viewport.MSAA
var _previous_3d_scale: float
var _previous_3d_scaling_mode: Viewport.Scaling3DMode
var _render_scale_overridden := false
var _previous_max_fps := 0
var _frame_rate_override := 0
var _previous_physics_step_limit := 0
var _physics_step_limit_override := 0
var _crowd_step_limit_active := false
var _simulation_pace := SimulationPace.new()
var _combat_audio: CombatAudio
var _lab_audio_mix: LabAudioMix
var _zombie_step_dust: ZombieStepDust
var _floor_snap_contact := KinematicCollision3D.new()
var _cue_path_ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 1)
var _step_ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 1)
var _sole_ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 1)
var _floor_surface := "grass"
var _lab_grass: LabGrass
var _gauntlet_impact_marks: ImpactMarks
var _movement_dust: MovementDust
var _movement_wind: MovementWind
var _tool_slam_ring: MeshInstance3D
var _tool_slam_material: ShaderMaterial
var _tool_slam_meshes: Dictionary[float, PlaneMesh] = {}
var _tool_slam_radius := GROUND_SLAM_RADIUS
var _neon_combat_fx := true
var _ground_spark_material: ShaderMaterial
var _landing_spark_origin := Vector3.INF
var _blade_spark_origin := Vector3.INF
var _tool_slam_footprint := PhysicsShapeQueryParameters3D.new()
var _tool_slam_time := -1.0
var _grass_slam_needs_cover := false
var _tool_slam_pending := false
var _tool_slam_receiver_id := 0
var _next_tool_slam: Dictionary
var _pending_rocket_samples: Array[Callable] = []
var _pending_melee_pipeline_samples: Array[Callable] = []
var _pending_air_attack_pipeline_samples: Array[Callable] = []
var _pending_crowd_feedback_samples: Array[Callable] = []
var _tool_slam_duration := GROUND_SLAM_DURATION
var _tool_slam_duration_scale := 1.0
var _tool_slam_opacity := 1.0
var _pending_tool_ground_cues: Array[Dictionary] = []
var _pending_ground_surface_audio: Array[Dictionary] = []
var _projectile_contact: Dictionary = {}
var _impact_audio_generation := 0
var _tool_touchdown: Dictionary = {}
var _floor_tiles: Dictionary[String, Texture2DArray] = {}
var _slam_swing_frame := -1
var _slam_swing_serial := -1
var _slam_audio_frame := -1
var _slam_audio_point: Vector3
var _slam_audio_surface := "grass"
var _contact_sparks: ContactSparks
var _grounded_impact_clock := -1.0
var _pending_melee_contact_fx: Array[Dictionary] = []
var _pending_melee_feedback: Array[Dictionary] = []
var _combat_pose_frame := -1
var _previous_blade_serial := -1
var _previous_blade_base := Vector3.ZERO
var _previous_blade_tip := Vector3.ZERO
var _movement_audio: MovementAudio
var _custom_skins: Dictionary[int, Node3D] = {}
var _selected_skin := PlayerSkin.MD2
var _md2_skin_visibility: Dictionary[MeshInstance3D, bool] = {}
var _weapon_mesh: MeshInstance3D
var _blade_wall_material: ShaderMaterial
var _blade_wall_materials: Dictionary[Mesh, ShaderMaterial] = {}
var _gauntlet_wall_surfaces: Dictionary[MeshInstance3D, Array] = {}
var _blade_wall_probe: PhysicsShapeQueryParameters3D
var _blade_display_mesh_index := -1
var _ranged_wall_mount: MeshInstance3D
var _barrel_probe := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, LabZombie.LIVING_ZOMBIE_LAYER)
var _body_wall_mask := BodyWallMask.new()
var _prepared_ranged_cover_formats: Dictionary[int, bool] = {}
var _spark_wall_probe: PhysicsShapeQueryParameters3D
var _spark_origin_probe: PhysicsRayQueryParameters3D
var _hit_sparks_enabled := true
var _impact_cover: Array[AABB] = []
var _spark_wall_frame := -1
var _spark_wall_bounds := AABB()
var _spark_wall_origins := PackedVector3Array()
var _effect_cover_probe: PhysicsShapeQueryParameters3D
var _blade_base_override: Material
var _blade_blocker_count := 0
var _blade_blocker_cylinders := 0
var _weapon_wall_override_active := false
var _equipped_weapon := Weapon.SABRE
var _sabre_mesh: Mesh
var _sabre_mesh_transform: Transform3D
var _sword_mesh: Mesh
var _curved_mesh: Mesh
var _sabre_blade_base: Vector3
var _sabre_blade_tip: Vector3
var _sabre_profile: Dictionary
var _sword_profile: Dictionary
var _curved_profile: Dictionary
var _curved_air_ready := false
var _curved_locomotion: Dictionary
var _crossbow: CrossPollinator
var _crossbow_mount: MeshInstance3D
var _crossbow_profile: Dictionary
var _crossbow_locomotion: Dictionary
var _right_gauntlet: MeshInstance3D
var _left_gauntlet: MeshInstance3D
var _gauntlet_profile: Dictionary
var _basic_gauntlet_profile: Dictionary
var _basic_gauntlet_mounts: Array[MeshInstance3D]
var _tools := {}
var _bow: Bow
var _bow_mount: MeshInstance3D
var _bow_display_mesh_index := -1
var _crossbow_display_mesh_index := -1
var _bow_profile: Dictionary
var _next_projectile_shader := 0
var _last_combat_preparation_frame_us := 0
var _slow_renderer_idle_us := 0
var _pending_crossbow_clips: Array[Dictionary]
const ROCKET_SHADERS := [Rifle.Rocket.WAVE_SHADER, Rifle.Rocket.DEBRIS_SHADER, Rifle.Rocket.HALO_SHADER]
var _pending_field_shaders: Array[Shader] = []
var _field_preparation: Array[Callable] = []
var _field_surface: StandardMaterial3D
var _field_mist: StandardMaterial3D
var _field_motion: Rifle.Motion
var _pending_gauntlet_clips: Array[Dictionary] = []
var _crossbow_mesh_source := ""
var _pending_crossbow_action: Dictionary
var _pending_idle_novelty := ""
var _pending_idle_novelty_fallback: Dictionary
var _pending_crossbow_mesh_loads: Dictionary[StringName, Callable]
var _prepared_crossbow_meshes: Dictionary[StringName, Mesh]
var _sabre_air_clip: Dictionary
var _default_idle_novelty: Dictionary
var _sabre_air_rate := 1.0
var _sabre_audio_aliases: Dictionary
var _sabre_audio_rates: Dictionary
var _camera_support_height := 0.0
var _camera_frame_height := 0.0
var _combat_view_popups: Array[PopupMenu]
var _shake_serial := -1
var _shake_age := 0.0
var _shake_phase_delay := 0.0
var _shake_duration := 0.0
var _shake_strength := 0.0
var _shake_small_mild := false
var _shake_intensity := 1.0
var _shake_pending := false
var _shake_sample_time := -1.0
var _camera_shake_cues: Array[Dictionary] = []
var _ground_outline_contact_serial := -1
var _ground_outline_contact_time := -1.0
var _slam_burst_frame := -1
var _slam_burst_audio: Callable
var _pending_attack_audio: Array[Dictionary] = []
var _slam_burst_point: Vector3
var _slam_burst_normal := Vector3.UP
var _slam_burst_serial := -1
var _slam_burst_receiver_id := 0
var _pending_landing_sparks: Dictionary = {}
var _light_serial := -1
var _light_remaining := 0.0
var _light_peak := 0.0
var _light_pending := false
var _light_sample_time := -1.0
var _light_receiver_id := 0
var _contact_light_cues: Array[Dictionary] = []
var _player_flash_remaining := 0.0
var _player_flash_pending := false
var _player_flash_material: ShaderMaterial
var _player_flash_meshes: Array[MeshInstance3D] = []
var _player_overlays: Dictionary[MeshInstance3D, Material] = {}
var _player_damage_numbers: Node3D
var _zombie_damage_numbers: DamageNumbers
var _pending_player_damage := 0.0
var _player_damage_batches: Array[Dictionary] = []
var _player_damage_tick := -1
var _player_damage_origin: Vector3
var _player_hit_serial := 0
var _contact_shadow_probe: PhysicsShapeQueryParameters3D
var _contact_shadow_casters: Array[MeshInstance3D] = []
var _contact_box_shadow_mesh: BoxMesh
var _contact_cylinder_shadow_mesh: CylinderMesh
var _foot_contact_tick := -1
var _foot_contact_sole: Vector3
var _foot_contact: Dictionary
var _landing_contact_tick := -1
var _landing_contact_point: Vector3
var _landing_contact: Dictionary
@onready var player: CharacterBody3D = $Actors/Player
@onready var camera: Camera3D = $Camera3D
@onready var _impact_light: OmniLight3D = $CombatImpactLight
@onready var _player_body := player.get_node_or_null("BodyCollision") as CollisionShape3D

func _enter_tree() -> void:
	presentation = PlayerPresentation.new()
	presentation.name = "RenderPresentation"
	add_child(presentation)
	presentation.begin(self)
	var using_private := PlayerFactory.uses_private_player()
	var actor: CharacterBody3D
	const LAB_PLAYER := "res://scripts/mechanic_lab_player.gd"
	if using_private and OS.has_feature("editor") and ResourceLoader.exists(LAB_PLAYER):
		actor = load(LAB_PLAYER).new()
	else:
		actor = PlayerFactory.create(using_private)
	if "native_jump_pose_enabled" in actor:
		actor.native_jump_pose_enabled = true
	actor.name = "Player"
	actor.position = SPAWN
	$Actors.add_child(actor)

func _ready() -> void:
	# A foot inside cover must hit the solid first. Its zero normal rejects
	# the step instead of accepting grass through the bottom of the wall.
	_step_ray.hit_from_inside = true
	_cue_path_ray.hit_from_inside = true
	_setup_world_look()
	_setup_render_scale()
	_setup_frame_rate()
	var tiles := _setup_floor_surfaces()
	_setup_arena_layout()

	presentation.setup()
	reset_player()
	camera.look_at(Vector3.ZERO)
	DisplayServer.window_set_title("MechanicLab")

	var using_private := PlayerFactory.uses_private_player()
	var player_ready: bool = not using_private or player.get("primary_ready") == true
	if not player_ready:
		$HUD/Controls.text = "Thiếu dữ liệu player của gameplay chính. Kiểm tra MD2_RESEARCH_ROOT."
	elif using_private:
		$HUD/Controls.text = PRIVATE_CONTROLS % "chém hoặc bổ trên không"
	else:
		$HUD/Controls.text = "WASD di chuyển · Shift chạy · Space nhảy · R về giữa"
	$HUD/Controls.text += " · Cuộn chuột để zoom"
	$HUD/SpawnZombie.disabled = not (using_private and player_ready)
	$HUD/SpawnBabyZombie.disabled = $HUD/SpawnZombie.disabled
	$HUD/SpawnMossy.disabled = $HUD/SpawnZombie.disabled
	$HUD/SpawnCrowd.disabled = $HUD/SpawnZombie.disabled
	var crowd_picker: OptionButton = $HUD/CrowdSpawnCount
	for count: int in CROWD_SPAWN_COUNTS:
		crowd_picker.add_item(str(count), count)
	var default_count := crowd_picker.get_item_index(DEFAULT_CROWD_SPAWN_COUNT)
	crowd_picker.select(default_count)
	crowd_picker.disabled = $HUD/SpawnCrowd.disabled
	crowd_picker.item_selected.connect(_set_crowd_spawn_label)
	_set_crowd_spawn_label(default_count)
	var composition_picker: OptionButton = $HUD/CrowdComposition
	composition_picker.add_item("Đàn · Trưởng thành", CrowdComposition.ADULTS)
	composition_picker.add_item("Đàn · 20% Baby", CrowdComposition.MIXED)
	composition_picker.add_item("Đàn · Mossy", CrowdComposition.MOSSY)
	composition_picker.add_item("Đàn · Cả 3 loại", CrowdComposition.ALL_TYPES)
	composition_picker.select(0)
	composition_picker.disabled = $HUD/SpawnCrowd.disabled
	var sight: OptionButton = $HUD/ZombieSight
	for percent in [50, 100, 150, 200]:
		sight.add_item("Tầm phát hiện · %d%%" % percent, percent)
	sight.select(sight.get_item_index(100))
	sight.item_selected.connect(func(index: int): $Zombies.set_lab_sight_percent(sight.get_item_id(index)))
	var gait_picker: OptionButton = $HUD/ZombieGait
	gait_picker.add_item("Zombie · MD2")
	gait_picker.add_item("Zombie · Actions & Stuff")
	gait_picker.select(0)
	gait_picker.disabled = $HUD/SpawnZombie.disabled
	gait_picker.item_selected.connect(func(index: int): $Zombies.set_actions_stuff_animation(index == 1))
	$HUD/CombatAudioToggle.disabled = $HUD/SpawnZombie.disabled
	$HUD/BaseZombieToggle.disabled = $HUD/SpawnZombie.disabled
	$HUD/RagdollTuning.visible = not $HUD/SpawnZombie.disabled
	$HUD/RagdollLifetime.visible = $HUD/RagdollTuning.visible
	$HUD/CameraShake.visible = $HUD/RagdollTuning.visible
	var lifetime_slider: HSlider = $HUD/RagdollLifetime/Slider
	lifetime_slider.set_value_no_signal($Zombies.corpse_lifetime)
	_set_ragdoll_lifetime(lifetime_slider.value)
	$HUD/DropMedium.disabled = $HUD/SpawnZombie.disabled
	$HUD/DropHigh.disabled = $HUD/SpawnZombie.disabled
	$CombatHUD/PlayerHealth.visible = not $HUD/SpawnZombie.disabled
	$HUD/Weapon.disabled = true
	$HUD/DropMedium.pressed.connect(_drop_player.bind(5.0))
	$HUD/DropHigh.pressed.connect(_drop_player.bind(7.0))
	if not $HUD/SpawnZombie.disabled:
		player.collision_mask |= 4
		var listener := AudioListener3D.new()
		listener.name = "CombatAudioListener"
		player.add_child(listener)
		listener.position.y = 1.55
		listener.global_basis = camera.global_basis
		listener.make_current()
		_lab_audio_mix = LabAudioMix.new()
		_lab_audio_mix.name = "LabAudioMix"
		add_child(_lab_audio_mix)
		_combat_audio = CombatAudio.new()
		_combat_audio.name = "CombatAudio"
		_combat_audio.zombie_listener = listener
		_combat_audio.lab_mix = _lab_audio_mix
		add_child(_combat_audio)
		_combat_audio.queue_base_samples()
		$HUD/SpawnMossy.button_down.connect(_combat_audio.queue_mossy)
		$HUD/SpawnCrowd.button_down.connect(_preload_wave_audio)
		if OS.has_feature("editor"):
			_crossbow_mesh_source = WeaponSource.research_root()
			_pending_crossbow_clips = CrossPollinator.locomotion_entries(_crossbow_mesh_source)
			_pending_crossbow_mesh_loads = _crossbow_mesh_loaders(_crossbow_mesh_source)
			_pending_crossbow_action = CrossPollinator.shot_clip_entry(_crossbow_mesh_source)
			_pending_gauntlet_clips.assign(Gauntlets.combat_profile(_crossbow_mesh_source).additional_clips)
		_setup_movement_audio()
		_gauntlet_impact_marks = ImpactMarks.new()
		_gauntlet_impact_marks.setup($Ground/Mesh)
		_gauntlet_impact_marks.name = "GauntletImpactMarks"
		$CombatEffects.add_child(_gauntlet_impact_marks)
		player.presentation_reset.connect(_gauntlet_impact_marks.clear)
		var dust := MovementDust.new()
		dust.name = "MovementDust"
		if dust.setup(player, null, _player_foot_contact_at, _heavy_debris_delay, _floor_landing_contact_at,
				player.source_step_dust_size, true):
			dust.movement_cover = _closest_effect_cover
			dust.use_source_landing(true)
			dust.use_gauntlet_debris(func() -> bool: return player.gauntlets_equipped)
			add_child(dust)
			player.braking_foot_contact.connect(dust.emit_braking_dust)
			_movement_dust = dust
			var zombie_dust := ZombieStepDust.new()
			zombie_dust.name = "ZombieStepDust"
			if dust.setup_zombie_steps(zombie_dust):
				_zombie_step_dust = zombie_dust
				add_child(zombie_dust)
			else:
				zombie_dust.free()
		else:
			dust.free()
		var wind := MovementWind.new()
		wind.name = "MovementWind"
		# M_WhirlWind_Emissive uses a two-sided material.
		if wind.setup(player, _player_foot_contact_at, true, BaseMaterial3D.CULL_DISABLED):
			wind.cover_resolver = _closest_effect_cover
			_movement_wind = wind
			add_child(wind)
			if is_instance_valid(dust):
				dust.wind_overlaps = wind.overlaps_smoke
		else:
			wind.free()
		var contact_sparks := ContactSparks.new()
		contact_sparks.name = "ContactSparks"
		if contact_sparks.setup(func() -> float: return player.render_presenter.display_clock):
			_contact_sparks = contact_sparks
			add_child(_contact_sparks)
			player.presentation_reset.connect(_contact_sparks.clear)
			var bounds := BoxShape3D.new()
			bounds.size = SPARK_WALL_BASE_SIZE
			_spark_wall_probe = PhysicsShapeQueryParameters3D.new()
			_spark_wall_probe.shape = bounds
			_spark_wall_probe.collision_mask = 1
			_spark_wall_probe.exclude = [$Ground.get_rid(), player.get_rid()]
			_spark_origin_probe = PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 1,
				_spark_wall_probe.exclude)
		else:
			contact_sparks.free()
		_player_flash_material = ShaderMaterial.new()
		_player_flash_material.shader = PLAYER_HIT_FLASH_SHADER
		for mesh: MeshInstance3D in player.model.find_children("*", "MeshInstance3D", true, false):
			if mesh.skin != null:
				_player_flash_meshes.append(mesh)
				_md2_skin_visibility[mesh] = mesh.visible
		_player_damage_numbers = Node3D.new()
		_player_damage_numbers.name = "PlayerDamageNumbers"
		$CombatEffects.add_child(_player_damage_numbers)
		_set_combat_audio(false)
		player.combo.native_tap_buffer_seconds = SABRE_TAP_BUFFER
		player.combo.use_sabre_air_sections = true
		player.attack_accepted_timed.disconnect(player.reference_audio.trigger_attack)
		player.attack_accepted_timed.connect(_on_attack_accepted_timed)
		player.reference_audio.present_sample = _queue_reference_swing
		var bars := HealthBars.new()
		bars.name = "ZombieHealthBars"
		bars.crowd_anchor = player
		add_child(bars)
		bars.prepare_mobile_pipeline($Ground/Mesh, player.global_position)
		$Zombies.health_bars = bars
		$Zombies.setup_combat(player, _can_prewarm_baby_zombie, _is_spawning_mixed_crowd)
		$Zombies.set_lab_camera(camera)
		gait_picker.set_item_disabled(1, not $Zombies.actions_stuff_available)
		if $Zombies.full_actions_stuff_available:
			gait_picker.select(1)
			$Zombies.set_actions_stuff_animation(true)
		elif $Zombies.actions_stuff_available:
			gait_picker.set_item_text(1, "Zombie · A&S cơ bản")
			gait_picker.set_item_tooltip(1, "Cần thư viện Actions & Stuff 1.13 để dùng đủ animation.")
		var glyphs: Array[Texture2D] = $Zombies.damage_digits()
		if glyphs.size() == DamageNumbers.DIGIT_COUNT:
			_zombie_damage_numbers = DamageNumbers.new()
			_zombie_damage_numbers.name = "ZombieDamageNumbers"
			_zombie_damage_numbers.setup(glyphs)
			_zombie_damage_numbers.health_bars = bars
			$CombatEffects.add_child(_zombie_damage_numbers)
			$Zombies.damage_numbers = _zombie_damage_numbers
		player.grounded_melee_aim = _aim_grounded_attack
		player.bow_target = $Zombies.track_bow_aim
		player.bow_drawn.connect(_on_bow_drawn)
		player.bow_released.connect(_on_bow_released)
		player.connect("grounded_sabre_impact", _on_grounded_attack)
		player.connect("heavy_jump_landed", _on_heavy_jump_landed)
		_setup_tool_slam_ring()
		_ground_spark_material = ShaderMaterial.new()
		_ground_spark_material.shader = GROUND_SPARK_SHADER
		player.effects.use_spark_cover(_ground_spark_material, true)
		player.effects.blade_sparks_born.connect(_on_blade_sparks_born)
		player.tool_ground_cue.connect(_queue_tool_ground_cue)
		player.tool_swing_audio_cue.connect(_on_tool_swing_audio_cue)
		player.tool_landing_accent_cue.connect(_on_tool_landing_accent_cue)
		player.tool_recovery_landing_cue.connect(_on_tool_recovery_landing_cue)
		player.physics_pose_ready.connect(_sample_combat_fx)
		player.presentation_reset.connect($Zombies.cancel_pending_landings)
		player.presentation_reset.connect(_cancel_slam_audio)
		player.presentation_reset.connect(_clear_camera_shake)
		player.presentation_reset.connect(_clear_contact_light)
		$Zombies.sabre_contact.connect(_on_sabre_contact)
		$Zombies.melee_contact_visual.connect(_on_melee_contact_visual)
		$Zombies.sabre_landing.connect(_on_sabre_landing)
		$Zombies.player_hit.connect(_on_player_hit)
		$Zombies.zombie_telegraph_audio.connect(_combat_audio.zombie_telegraph)
		$Zombies.zombie_attack_audio.connect(_combat_audio.zombie_attack)
		$Zombies.baby_attack_audio.connect(_combat_audio.zombie_attack.bind(true))
		$Zombies.zombie_swing_audio.connect(_combat_audio.baby_swing)
		$Zombies.zombie_reaction_audio.connect(_on_zombie_reaction_audio)
		$Zombies.corpse_impact.connect(_on_corpse_impact)
		$Zombies.zombie_step_audio.connect(_on_zombie_step)
		$Zombies.zombie_idle_audio.connect(_combat_audio.queue_zombie_idle)
		$Zombies.mossy_idle.connect(_combat_audio.queue_zombie_idle.bind(true))
		$Zombies.mossy_alert.connect(_combat_audio.mossy_alert)
		_setup_weapon_selector()
		if RenderingServer.get_current_rendering_method() == &"mobile" and DisplayServer.get_name() != "headless":
			# The Mobile renderer can spend a full frame creating a cold shader.
			# Submit these during scene entry, before the first crowd or weapon switch.
			for shader: Shader in PROJECTILE_SHADERS:
				shader.get_rid()
			_next_projectile_shader = PROJECTILE_SHADERS.size()
			# Sabre uses its own wall shader, so its mount does not prepare this one.
			BLADE_WALL_SHADER.get_rid()
		_queue_melee_pipeline_samples()
		if _can_prepare_ranged_cover():
			RenderingServer.frame_post_draw.connect(_prepare_ranged_body_cover, CONNECT_ONE_SHOT)
	_setup_skin_selector(using_private and player_ready)
	_setup_impact_fx_controls()
	_setup_audio_mix_controls()
	_setup_ragdoll_physics_controls()
	_setup_md2_grass()
	_setup_tuning_presets()
	$HUD.setup(using_private and player_ready)
	if is_instance_valid(showcase.mist):
		showcase.mist.prepare_visible_receivers()
	if _can_prepare_ranged_cover():
		# Compile the current body cover shader at scene entry. The pipeline
		# sample still draws after the initial camera and player pose settle.
		_body_wall_mask.prepare_shader_rids(_player_flash_meshes, showcase.mist)
		RenderingServer.frame_post_draw.connect(_queue_landing_dust_after_body_cover, CONNECT_ONE_SHOT)
	# An open menu receives keys in its own Window instead of the Lab viewport.
	for control in $HUD.find_children("*", "BaseButton", true, false):
		if control is OptionButton or control is MenuButton:
			var popup: PopupMenu = control.get_popup()
			_combat_view_popups.append(popup)
			popup.window_input.connect(_handle_combat_view_shortcut.bind(popup))
	print("MECHANIC_LAB_READY floor=100x100 player_ready=%s source_tiles=%s" % [player_ready, tiles != null])
	if not _preset_trial.is_empty():
		_run_preset_trial.call_deferred()

func _setup_skin_selector(player_ready: bool) -> void:
	var picker: OptionButton = $HUD/PlayerSkin
	picker.add_item("Skin · MD2", PlayerSkin.MD2)
	for skin: int in CUSTOM_SKINS:
		var character: String = CUSTOM_SKINS[skin]
		picker.add_item("Skin · " + character, skin)
		picker.set_item_disabled(picker.get_item_index(skin), not (player_ready and PlayerAppearance.source_available(character)))
	picker.select(picker.get_item_index(PlayerSkin.MD2))
	picker.disabled = not player_ready
	picker.item_selected.connect(func(index: int): _select_skin(picker.get_item_id(index)))

func _select_skin(id: int) -> void:
	if id != PlayerSkin.MD2 and not CUSTOM_SKINS.has(id):
		return
	if CUSTOM_SKINS.has(id) and not _custom_skins.has(id):
		var candidate := PlayerAppearance.new()
		if not candidate.setup(player, CUSTOM_SKINS[id]):
			candidate.free()
			var picker: OptionButton = $HUD/PlayerSkin
			picker.select(picker.get_item_index(_selected_skin))
			picker.set_item_disabled(picker.get_item_index(id), true)
			$HUD/SpawnStatus.text = "Thiếu bản xuất skin hợp lệ trong MD2 Research."
			return
		_custom_skins[id] = candidate
		if RenderingServer.get_current_rendering_method() == &"mobile" and DisplayServer.get_name() != "headless":
			_pending_crowd_feedback_samples.append(_make_player_hit_pipeline_sample.bind(candidate.meshes))
		var flash_weight := 0.0
		if not _player_overlays.is_empty():
			var flashing: MeshInstance3D = _player_flash_meshes[0]
			flash_weight = float(flashing.get_instance_shader_parameter(&"player_hit_flash"))
		for mesh: MeshInstance3D in candidate.meshes:
			_player_flash_meshes.append(mesh)
			if not _player_overlays.is_empty():
				_player_overlays[mesh] = mesh.material_overlay
				mesh.material_overlay = _player_flash_material
				mesh.set_instance_shader_parameter(&"player_hit_flash", flash_weight)
	_selected_skin = id
	_body_wall_mask.clear()
	var use_md2 := id == PlayerSkin.MD2
	for mesh: MeshInstance3D in _md2_skin_visibility:
		mesh.visible = use_md2 and _md2_skin_visibility[mesh]
	var source_lantern := player.get("lantern") as Node3D
	if source_lantern != null:
		source_lantern.visible = use_md2
	for skin: int in _custom_skins:
		_custom_skins[skin].show_skin(id == skin)
	if _can_prepare_ranged_cover():
		_prepare_ranged_body_cover()

func _can_prepare_ranged_cover() -> bool:
	return RenderingServer.get_current_rendering_method() == &"mobile" and DisplayServer.get_name() != "headless"


func _prepare_ranged_body_cover() -> void:
	_prepare_pipeline_sample(_body_wall_mask.make_pipeline_sample.bind(_player_flash_meshes, showcase.mist))


func _make_ranged_weapon_cover_sample(meshes: Array[Mesh], mount: MeshInstance3D) -> Node3D:
	var group := Node3D.new()
	group.name = "RangedWeaponCoverPipelineSample"
	for mesh in meshes:
		var material := _blade_mask_for(mesh)
		if material == null:
			continue
		var array_mesh := mesh as ArrayMesh
		if array_mesh == null:
			continue
		var format := array_mesh.surface_get_format(0)
		if _prepared_ranged_cover_formats.has(format):
			continue
		_prepared_ranged_cover_formats[format] = true
		var invisible := material.duplicate() as ShaderMaterial
		var axes := PackedVector4Array()
		axes.resize(3 * BLADE_WALL_LIMIT)
		invisible.set_shader_parameter(&"blocker_axes", axes)
		invisible.set_shader_parameter(&"blade_blocker_count", 1)
		var sample := MeshInstance3D.new()
		sample.mesh = mesh
		sample.layers = mount.layers
		sample.cast_shadow = mount.cast_shadow
		sample.material_override = invisible
		group.add_child(sample)
	if group.get_child_count() == 0:
		group.free()
		return null
	return group


func _setup_weapon_selector() -> void:
	$HUD/Weapon.add_item("Sabre")
	$HUD/Weapon.add_item("Sword")
	$HUD/Weapon.add_item("Curved Greatsword")
	_add_weapon_option("The Cross Pollinator", CrossPollinator.icon())
	_add_weapon_option("Prime Enchanter's Gauntlets", Gauntlets.icon())
	_add_weapon_option("Meat Cleaver", MeleeTools.icon(MeleeTools.Tool.CLEAVER))
	_add_weapon_option("Bow", Bow.icon())
	_add_weapon_option("Gauntlets", Gauntlets.icon(true))
	_add_weapon_option("Pickaxe", MeleeTools.icon(MeleeTools.Tool.PICKAXE))
	_add_weapon_option("Shovel", MeleeTools.icon(MeleeTools.Tool.SHOVEL))
	_add_weapon_option("Axe", MeleeTools.icon(MeleeTools.Tool.AXE))
	var catalog := Rifle.manifest()
	if not catalog.is_empty() and RenderingServer.get_current_rendering_method() == &"mobile" and DisplayServer.get_name() != "headless":
		_pending_field_shaders.assign([Rifle.FieldFX.Pulse, Rifle.FieldFX.Brass])
		_pending_field_shaders.append_array(ROCKET_SHADERS)
		_field_preparation.assign([_prepare_field_surface, _prepare_field_mist, _prepare_field_motion])
	for label: String in _guns.values():
		_add_weapon_option(label, Rifle.icon(catalog, label))
	_weapon_mesh = player.model.find_child("SabrePrototypeSabre", true, false) as MeshInstance3D
	if _weapon_mesh == null or not player.combo.native_enabled:
		return
	player.effects.interpolate_ground_trail_edges = true
	player.effects.smooth_ribbon_opacity = true
	player.effects.align_ribbon_head = true
	player.effects.use_historical_ribbon_cover(player)
	# Long spin trails can collect more than 28 poses when a physics tick is subdivided.
	player.effects.ribbon_sample_capacity = RIBBON_SAMPLE_CAPACITY
	_sabre_mesh = _weapon_mesh.mesh
	_sabre_mesh_transform = _weapon_mesh.transform
	_setup_blade_wall_probe()
	_blade_wall_material = _blade_mask_for(_sabre_mesh)
	# The light rig stores surface overrides for the original Sabre mesh.
	_sabre_blade_base = player.marker_base.position
	_sabre_blade_tip = player.marker_tip.position
	_sabre_profile = player.runtime_locomotion_profile.combat.duplicate(true)
	var finisher: Dictionary = _sabre_profile.windows[2]
	var finisher_trail: Dictionary = finisher.get("trail_style", {})
	finisher_trail["sabre_spin_head"] = true
	finisher["trail_style"] = finisher_trail
	_configure_weapon_combo(Weapon.SABRE)
	_sabre_air_clip = player.clips.AirAttack
	player.sabre_landing_cues = SABRE_LANDING_CUES
	_default_idle_novelty = player.clips.InspectWeapon
	_sabre_air_rate = player.combo.air_attack_play_rate
	_sword_profile = Sword.combat_profile(_sabre_profile, player.clips)
	_sabre_audio_aliases = player.reference_audio.clip_aliases.duplicate()
	_sabre_audio_rates = player.reference_audio.clip_play_rates.duplicate()
	$HUD/Weapon.disabled = false
	$HUD/Weapon.item_selected.connect(_select_weapon)

func _prepare_field_surface() -> void:
	_field_surface = Rifle.prepare_surface($HUD/Weapon.get_item_icon(Weapon.COPPER))

func _prepare_field_mist() -> void:
	_field_mist = Rifle.FieldFX.smoke_material()
	_field_mist.get_rid()

func _prepare_field_motion() -> void:
	_field_motion = Rifle.prepare_motion(player.skeleton, Rifle.manifest())

func _add_weapon_option(label: String, icon: Texture2D) -> void:
	if icon == null:
		$HUD/Weapon.add_item(label)
	else:
		$HUD/Weapon.add_icon_item(icon, label)

func _select_weapon(index: int) -> void:
	if index == _equipped_weapon:
		return
	if player_health == 0 or not player.has_ground_support() or player.smooth_step_active \
			or player.combo.active() or player.combo.held or player.bow_busy():
		$HUD/Weapon.select(_equipped_weapon)
		$HUD/SpawnStatus.text = "Chờ đứng trên đất và kết thúc đòn để đổi vũ khí."
		return
	if not _load_weapon(index):
		$HUD/Weapon.select(_equipped_weapon)
		if _guns.has(index):
			$HUD/SpawnStatus.text = "Thiếu hoặc sai dữ liệu %s trong Guns Animation/MechanicLab." % _guns[index]
			return
		$HUD/SpawnStatus.text = "Không tải được dữ liệu %s đã xác minh trong MD2 Research." % $HUD/Weapon.get_item_text(index)
		return
	if not _configure_weapon_combo(index):
		_configure_weapon_combo(_equipped_weapon)
		$HUD/Weapon.select(_equipped_weapon)
		$HUD/SpawnStatus.text = "Không thể tải combo của vũ khí này."
		return
	var mesh := _sabre_mesh
	var blade_base := _sabre_blade_base
	var blade_tip := _sabre_blade_tip
	var aliases := _sabre_audio_aliases
	var rates := _sabre_audio_rates
	var locomotion := {}
	var tool: int = TOOL_TYPES.get(index, -1)
	var tool_weapon: Dictionary = _tools.get(index, {})
	var bow_equipped := index == Weapon.BOW
	var rifle_equipped := _guns.has(index)
	var basic_gauntlets := index == Weapon.BASIC_GAUNTLETS
	var gauntlets_equipped := index == Weapon.GAUNTLETS or basic_gauntlets
	_weapon_mesh.transform = _sabre_mesh_transform
	match index:
		Weapon.SWORD:
			mesh = _sword_mesh
			blade_base = Sword.BLADE_BASE
			blade_tip = Sword.BLADE_TIP
			aliases = Sword.AUDIO_ALIASES
			rates = {"SwordAttack1": 1.0, "SwordAttack2": 1.0, "SwordAttack3": 1.4,
				"SwordAirAttack": player.combo.air_attack_play_rate}
		Weapon.CURVED_GREATSWORD:
			mesh = _curved_mesh
			locomotion = _curved_locomotion
			blade_base = CurvedGreatsword.BLADE_BASE
			blade_tip = CurvedGreatsword.BLADE_TIP
			aliases = {}
			rates = {"NativeCurvedAttack1": CurvedGreatsword.PLAYBACK_RATE,
				"NativeCurvedAttack2": CurvedGreatsword.PLAYBACK_RATE,
				"NativeCurvedAttack3": CurvedGreatsword.PLAYBACK_RATE}
		Weapon.CROSS_POLLINATOR:
			locomotion = _crossbow_locomotion
			blade_tip = blade_base
			aliases = {}
			rates = {}
		_ when gauntlets_equipped or bow_equipped or rifle_equipped:
			blade_tip = blade_base
			aliases = {}
			rates = {}
	if tool >= 0:
		mesh = tool_weapon.mesh
		locomotion = tool_weapon.locomotion
		_weapon_mesh.transform = MeleeTools.mount_transform(tool)
		blade_base = _weapon_mesh.transform * MeleeTools.blade_base(tool)
		blade_tip = _weapon_mesh.transform * MeleeTools.blade_tip(tool)
		aliases = {}
		rates = {}
	# The lighting rig binds Sabre's atlas to this shared mount. Other blades
	# need their own material in both open terrain and the near-wall pass.
	_clear_weapon_wall_mask()
	_clear_ranged_wall_mask()
	var own_blade_material := tool >= 0 or index in [Weapon.SWORD, Weapon.CURVED_GREATSWORD]
	_weapon_mesh.material_override = mesh.surface_get_material(0) if own_blade_material else null
	_weapon_mesh.visible = index != Weapon.CROSS_POLLINATOR and not bow_equipped and not gauntlets_equipped and not rifle_equipped
	if _weapon_mesh.visible:
		_weapon_mesh.mesh = mesh
	if _crossbow_mount != null:
		_crossbow_mount.visible = index == Weapon.CROSS_POLLINATOR
	if _left_gauntlet != null:
		_left_gauntlet.visible = index == Weapon.GAUNTLETS
		_right_gauntlet.visible = index == Weapon.GAUNTLETS
	for mount in _basic_gauntlet_mounts:
		mount.visible = basic_gauntlets
	if _bow_mount != null:
		_bow_mount.visible = bow_equipped
	player.marker_base.position = blade_base
	player.marker_tip.position = blade_tip
	player.effects.blade_trail_enabled = not blade_base.is_equal_approx(blade_tip)
	_blade_wall_material = _blade_mask_for(mesh) if _weapon_mesh.visible and player.effects.blade_trail_enabled else null
	player.reference_audio.reset()
	player.reference_audio.clip_aliases = aliases
	player.reference_audio.clip_play_rates = rates
	# The new blade needs a fresh trail. Emitted particles and queued impact
	# cues still use the outgoing attack's presentation clock.
	player.effects.clear_blade_trail()
	_cancel_slam_audio()
	# Confirmed impacts and enemy cues keep their own lifetimes through a weapon switch.
	_combat_audio.clear_weapon_cues(true)
	var previous := _equipped_weapon
	var was_crossbow := previous == Weapon.CROSS_POLLINATOR
	var was_bow := previous == Weapon.BOW
	_equipped_weapon = index as Weapon
	var sword_equipped := index == Weapon.SWORD
	var palette: int = MELEE_NEON_PALETTES.get(index, NeonPalette.ELECTRIC)
	if rifle_equipped:
		palette = FIELD_PALETTES[index]
	var ribbon_material := player.effects.ribbon.material_override as ShaderMaterial
	if ribbon_material != null:
		ribbon_material.set_shader_parameter(&"sword_ribbon_head", sword_equipped)
		ribbon_material.set_shader_parameter(&"neon_palette", palette)
	if _contact_sparks != null:
		_contact_sparks.neon_palette = palette
	var curved_equipped := index == Weapon.CURVED_GREATSWORD
	var curved_air := curved_equipped and _curved_air_ready
	var crossbow_equipped := index == Weapon.CROSS_POLLINATOR
	if bow_equipped or crossbow_equipped:
		# An immediate shot can reach the trail before the idle queue does.
		var trail_sample := CrossPollinator.make_trail_pipeline_sample
		var pending_trail := _pending_melee_pipeline_samples.find(trail_sample)
		if pending_trail >= 0:
			_pending_melee_pipeline_samples.remove_at(pending_trail)
			_prepare_pipeline_sample(trail_sample)
	var switch_point := player.global_position + Vector3.UP
	if rifle_equipped or _guns.has(previous):
		_rifle.equip(_guns.get(index, ""), switch_point)
		if index == Weapon.ROCKET_JUMPER and not _rifle.rocket.ground_burst.is_connected(_on_rocket_ground_burst):
			_rifle.rocket.ground_burst.connect(_on_rocket_ground_burst)
			_queue_rocket_pipeline_samples()
		if rifle_equipped:
			_apply_field_fx_settings()
		player.rifle = _rifle if rifle_equipped else null
	if _combat_audio.enabled and MELEE_AUDIO_NAMES.has(index):
		_combat_audio.prepare_melee_tool(WeaponSource.research_root(), MELEE_AUDIO_NAMES[index])
	# Give the selected weapon first use of the remaining switch voices.
	_combat_audio.melee_switched(MELEE_EQUIPMENT_NAMES.get(index, &""), true, switch_point)
	if crossbow_equipped and not was_crossbow:
		_combat_audio.crossbow_switched(true, switch_point)
	_combat_audio.melee_switched(MELEE_EQUIPMENT_NAMES.get(previous, &""), false, switch_point)
	if was_crossbow and not crossbow_equipped:
		_combat_audio.crossbow_switched(false, switch_point)
	if bow_equipped != was_bow:
		_bow.play_switch(bow_equipped, switch_point)
	player.active_clip = ""
	# Switching out of a special locomotion profile restores the source slots first.
	player.crossbow_equipped = crossbow_equipped
	player.bow_equipped = bow_equipped
	player.gauntlets_equipped = gauntlets_equipped
	player.basic_gauntlets_equipped = basic_gauntlets
	player.clips.AirAttack = player.clips[Gauntlets.AIR] if gauntlets_equipped else _sabre_air_clip
	player.tool_air_hold = -1.0
	player.tool_air_loop = -1.0
	player.tool_air_landing = -1.0
	if tool >= 0:
		player.clips.AirAttack = player.clips[MeleeTools.air_clip(tool)]
		player.tool_air_hold = MeleeTools.air_hold_time(tool)
		player.tool_air_loop = MeleeTools.air_loop_time(tool)
		player.tool_air_landing = MeleeTools.air_landing_time(tool)
	elif curved_air:
		player.clips.AirAttack = player.clips[CurvedGreatsword.AIR]
	player.combo.air_attack_play_rate = 1.0 if gauntlets_equipped else _sabre_air_rate
	if tool >= 0:
		player.combo.air_attack_play_rate = MeleeTools.air_rate(tool)
	player.combo.use_sabre_air_sections = index == Weapon.SABRE
	_combat_audio.sword_equipped = sword_equipped
	_combat_audio.curved_equipped = curved_equipped
	_combat_audio.gauntlets_equipped = gauntlets_equipped
	$Zombies.sword_equipped = sword_equipped
	$Zombies.curved_equipped = curved_equipped
	$Zombies.gauntlets_equipped = gauntlets_equipped
	$Zombies.crossbow_equipped = crossbow_equipped
	$Zombies.equipped_strikes = MeleeTools.strikes(tool) if tool >= 0 else (Gauntlets.BASE_STRIKES if basic_gauntlets else [])
	$Zombies.equipped_air_strike = MeleeTools.air_strike(tool) if tool >= 0 else (Gauntlets.BASE_AIR_STRIKE if basic_gauntlets else {})
	$Zombies.equipped_air_offset = MeleeTools.air_offset(tool) if tool >= 0 else Gauntlets.AIR_OFFSET
	$Zombies.equipped_air_delay = MeleeTools.air_contact_delay(tool) if tool >= 0 else 0.0
	if curved_air:
		$Zombies.equipped_air_strike = CurvedGreatsword.AIR_STRIKE
		$Zombies.equipped_air_offset = CurvedGreatsword.AIR_OFFSET
		$Zombies.equipped_air_delay = CurvedGreatsword.AIR_CONTACT_DELAY
	$CombatHUD/CrossbowAmmo.visible = crossbow_equipped or bow_equipped or rifle_equipped
	if bow_equipped:
		_set_bow_ammo(_bow.ammo)
	elif crossbow_equipped:
		_set_crossbow_ammo(_crossbow.ammo)
	player.aerial_melee_enabled = (not curved_equipped or curved_air) and not bow_equipped and not rifle_equipped
	player.set_weapon_locomotion({})
	player.clips.InspectWeapon = _default_idle_novelty
	player.set_weapon_locomotion(locomotion)
	_set_weapon_idle_novelty(index)
	$HUD/DropMedium.disabled = curved_equipped and not curved_air
	$HUD/DropHigh.disabled = curved_equipped and not curved_air
	var attack_hint := "chém hoặc bổ trên không"
	if curved_equipped:
		attack_hint = "chém hoặc bổ trên không (thử nghiệm)" if curved_air else "chém dưới đất"
	if crossbow_equipped:
		attack_hint = "bắn nỏ"
	elif bow_equipped:
		attack_hint = "giữ để kéo cung, thả để bắn"
	elif gauntlets_equipped:
		attack_hint = "đấm hoặc bổ trên không"
	$HUD/Controls.text = (PRIVATE_CONTROLS % attack_hint) + " · Cuộn chuột để zoom"
	if rifle_equipped:
		var modes := " · V đổi chế độ" if _rifle.stats.modes.size() > 1 else ""
		var inspect := " · I xem súng" if _rifle.motion.clips.has("inspect") else ""
		$HUD/Controls.text = "WASD · Shift đi bộ · Space nhảy · Chuột trái / E bắn · Chuột phải ngắm%s · R nạp%s · Shift + R về giữa" % [modes, inspect]
	$HUD/SpawnStatus.text = "Thiếu dữ liệu tư thế hai tay đã xác minh." if curved_equipped and _curved_locomotion.is_empty() else ""

func _set_weapon_idle_novelty(index: int) -> void:
	_pending_idle_novelty = ""
	_pending_idle_novelty_fallback = {}
	var key := ""
	match index:
		Weapon.BOW:
			key = "NativeLabBowLook"
		Weapon.CROSS_POLLINATOR:
			key = CROSSBOW_LOOK_CLIP
		Weapon.CURVED_GREATSWORD:
			if not _curved_locomotion.is_empty():
				key = CurvedGreatsword.INSPECT
		Weapon.GAUNTLETS, Weapon.BASIC_GAUNTLETS:
			key = "NativeLabFistsInspect"
	if not key.is_empty():
		if key in [CROSSBOW_LOOK_CLIP, CurvedGreatsword.INSPECT] and not player.clips.has(key):
			# Keep the equipped idle active until its optional clip is ready.
			_pending_idle_novelty = key
			_pending_idle_novelty_fallback = player.clips.InspectWeapon
			player.clips.erase("InspectWeapon")
		elif _load_weapon_idle_novelty(key):
			player.clips.InspectWeapon = player.clips[key]
	if index == Weapon.SHOVEL:
		_keep_idle_face_tracks_invertible(player.clips.Idle)
	player._idle_wait = 0.0
	player._inspect_age = 0.0
	player._inspecting = false

func _load_weapon_idle_novelty(key: String) -> bool:
	if player.clips.has(key):
		return true
	if key == CurvedGreatsword.INSPECT:
		if not CurvedGreatsword.load_inspection(player, WeaponSource.research_root()):
			return false
		_keep_idle_face_tracks_invertible(player.clips[key])
		return true
	var source: Array = IDLE_NOVELTIES[key]
	var clip := WeaponSource.clip(WeaponSource.research_root(), WeaponSource.ANIMATIONS + "Novelties/",
		source[0], key, 80, source[1], "inspection")
	return player._load_private_clip_library([clip], StringName("private_" + key))

func _prepare_idle_novelty() -> void:
	var key := _pending_idle_novelty
	var fallback := _pending_idle_novelty_fallback
	_pending_idle_novelty = ""
	_pending_idle_novelty_fallback = {}
	var loaded := _load_weapon_idle_novelty(key)
	player.clips.InspectWeapon = player.clips[key] if loaded else fallback

func _keep_idle_face_tracks_invertible(clip: Dictionary) -> void:
	var animation: Animation = player.animation_player.get_animation(clip.action)
	if animation.has_meta(&"lab_safe_face_scale"):
		return
	# The source hides some facial elements with exactly zero scale. Keep
	# them visually collapsed while allowing Godot to blend the basis.
	for track in animation.get_track_count():
		if animation.track_get_type(track) != Animation.TYPE_SCALE_3D:
			continue
		if animation.track_get_path(track).get_subname(0) not in [
				&"J_L_EyeIris", &"J_L_EyePupil", &"J_R_EyeIris", &"J_R_EyePupil"]:
			continue
		for frame in animation.track_get_key_count(track):
			var scale: Vector3 = animation.track_get_key_value(track, frame)
			var original := scale
			for axis in 3:
				if absf(scale[axis]) < 0.0001:
					scale[axis] = -0.0001 if scale[axis] < 0.0 else 0.0001
			if scale != original:
				animation.track_set_key_value(track, frame, scale)
	animation.set_meta(&"lab_safe_face_scale", true)

func _configure_weapon_combo(index: int) -> bool:
	var profile := _weapon_profile(index)
	if index != Weapon.BOW and index != Weapon.CROSS_POLLINATOR:
		profile = profile.merged({"variant_reset_seconds": MELEE_VARIANT_RESET_SECONDS})
	return player.combo.configure_native(profile)

func _weapon_profile(index: int) -> Dictionary:
	if _tools.has(index):
		return _tools[index].profile
	match index:
		Weapon.SWORD:
			return _sword_profile
		Weapon.CURVED_GREATSWORD:
			return _curved_profile
		Weapon.CROSS_POLLINATOR:
			return _crossbow_profile
		Weapon.GAUNTLETS:
			return _gauntlet_profile
		Weapon.BASIC_GAUNTLETS:
			return _basic_gauntlet_profile
		Weapon.BOW:
			return _bow_profile
	return _sabre_profile

func _load_weapon(index: int) -> bool:
	if _guns.has(index):
		if _rifle == null:
			var candidate := Rifle.new()
			if not candidate.setup(self, _guns[index], _field_motion):
				candidate.free()
				return false
			_rifle = candidate
			_field_preparation.erase(_prepare_field_motion)
			_field_motion = null
			_rifle.name = "FieldSet"
			$CombatEffects.add_child(_rifle)
			_rifle.reload_visual.set_arena_bounds($ArenaFixtures.active_bounds())
		elif not _rifle.prepare_model(_guns[index]):
			return false
		if index == Weapon.ROCKET_JUMPER:
			# Keep shared shader and material preparation available for a later rifle.
			for shader in ROCKET_SHADERS:
				_pending_field_shaders.erase(shader)
			return true
		if _rifle.fx != null:
			return true
		_rifle.setup_field_fx(self, _field_mist)
		_pending_field_shaders.clear()
		_field_preparation.clear()
		_field_mist = null
		_field_surface = null
		if RenderingServer.get_current_rendering_method() == &"mobile" and DisplayServer.get_name() != "headless":
			# All Field Set models share these four batches. Use idle slots on
			# the first equip only, even if the player changes rifles later.
			for batch in [_rifle.fx._pulse, _rifle.fx._debris, _rifle.fx._ribbons, _rifle.fx._smoke]:
				_pending_crowd_feedback_samples.append(_make_field_pipeline_sample.bind(batch))
		_rifle.fx.set_arena_bounds($ArenaFixtures.active_bounds())
		return true
	if index == Weapon.SABRE or (index == Weapon.SWORD and _sword_mesh != null) \
			or (index == Weapon.CURVED_GREATSWORD and not _curved_profile.is_empty()):
		return true
	var research_root := WeaponSource.research_root()
	if index == Weapon.CROSS_POLLINATOR:
		_pending_crossbow_clips.clear()
		_pending_crossbow_action.clear()
		var loaded := _load_crossbow(research_root)
		player.clear_prepared_crossbow_clips()
		return loaded
	if index == Weapon.BOW:
		return _load_bow(research_root)
	if index == Weapon.GAUNTLETS:
		return _load_gauntlets(research_root)
	if index == Weapon.BASIC_GAUNTLETS:
		return _load_gauntlets(research_root, true)
	if TOOL_TYPES.has(index):
		return _load_tool(index, research_root)
	if index == Weapon.SWORD:
		_sword_mesh = Sword.load_mesh(player, research_root)
		if _sword_mesh == null:
			return false
		var stab_mask := Sword.load_stab_mask()
		if stab_mask != null:
			var ribbon_material := player.effects.ribbon.material_override as ShaderMaterial
			ribbon_material.set_shader_parameter(&"source_stab", stab_mask)
			ribbon_material.set_shader_parameter(&"use_source_stab", true)
			player.effects.thrust_glint_half_height = 0.32
		player.reference_audio.add_manifest(research_root, Sword.MEDIA_MANIFEST)
		return true
	_curved_mesh = CurvedGreatsword.load_mesh(player, research_root)
	if _curved_mesh == null:
		return false
	var profile := CurvedGreatsword.combat_profile(research_root)
	player._load_private_combat_clips(profile, CurvedGreatsword.LIBRARY)
	if not player.animation_player.has_animation_library(CurvedGreatsword.LIBRARY):
		return false
	_curved_profile = profile
	_curved_air_ready = CurvedGreatsword.load_air_attack(player, research_root)
	_curved_locomotion = CurvedGreatsword.load_locomotion(player, research_root)
	player.reference_audio.add_manifest(research_root, CurvedGreatsword.MEDIA_MANIFEST)
	return true

func _crossbow_mesh_loaders(root: String) -> Dictionary[StringName, Callable]:
	return {
		&"carry": CrossPollinator.load_mesh.bind(player, root, false),
		&"recoil": CrossPollinator.load_mesh.bind(player, root, true),
		&"bolt": CrossPollinator.load_bolt.bind(player, root),
	}

func _load_crossbow(root: String) -> bool:
	if _crossbow != null:
		return true
	_pending_crossbow_mesh_loads.clear()
	if root != _crossbow_mesh_source:
		_prepared_crossbow_meshes.clear()
	var loaders := _crossbow_mesh_loaders(root)
	for mesh_name: StringName in loaders:
		if _prepared_crossbow_meshes.get(mesh_name) == null:
			_prepared_crossbow_meshes[mesh_name] = loaders[mesh_name].call() as Mesh
	var carry_mesh: Mesh = _prepared_crossbow_meshes[&"carry"]
	var recoil_mesh: Mesh = _prepared_crossbow_meshes[&"recoil"]
	var bolt: Mesh = _prepared_crossbow_meshes[&"bolt"]
	_prepared_crossbow_meshes.clear()
	if carry_mesh == null or recoil_mesh == null or bolt == null:
		return false
	var profile := CrossPollinator.combat_profile(root)
	if not player.animation_player.has_animation_library(CrossPollinator.LIBRARY):
		player._load_private_combat_clips(profile, CrossPollinator.LIBRARY)
		if not player.animation_player.has_animation_library(CrossPollinator.LIBRARY):
			return false
		CrossPollinator.interpolate_shot_poses(player)
	_crossbow_locomotion = CrossPollinator.load_locomotion(player, root)
	if _crossbow_locomotion.is_empty():
		return false
	var socket := BoneAttachment3D.new()
	socket.name = "LabCrossbowSocket"
	socket.bone_name = &"J_L_Hand"
	player.skeleton.add_child(socket)
	_crossbow_mount = _mount_weapon(carry_mesh, socket, "LabCrossbow",
		Transform3D(Basis.IDENTITY, CrossPollinator.MESH_OFFSET), -CrossPollinator.MESH_OFFSET)
	_crossbow_display_mesh_index = player.render_presenter.meshes.find(_crossbow_mount)
	player.configure_crossbow_mount(_crossbow_mount, carry_mesh, recoil_mesh)
	if _can_prepare_ranged_cover():
		var meshes: Array[Mesh] = [carry_mesh, recoil_mesh]
		_prepare_pipeline_sample(_make_ranged_weapon_cover_sample.bind(meshes, _crossbow_mount))
		_prepare_ranged_body_cover()
	_crossbow_profile = profile
	_crossbow = CrossPollinator.new()
	player.crossbow_can_fire = func() -> bool: return _crossbow.ammo > 0
	_crossbow.name = "CrossPollinator"
	_crossbow.bolt_mesh = bolt
	_crossbow.spark_cover = _arrow_spark_cover
	_crossbow.ammo_changed.connect(_set_crossbow_ammo)
	_crossbow.setup_launch_audio(_combat_audio)
	_crossbow.bolt_impact.connect(_on_crossbow_impact)
	_crossbow.impact_presented.connect(_play_projectile_impact_audio)
	_crossbow.target_impact_presented.connect(_present_projectile_contact.bind(CrossPollinator.SHOT))
	$CombatEffects.add_child(_crossbow)
	_apply_impact_fx_settings()
	_set_crossbow_ammo(_crossbow.ammo)
	_combat_audio.queue_crossbow_samples(root)
	return true

func _on_crossbow_impact(hit: Dictionary, direction: Vector3, serial: int) -> void:
	_strike_projectile(hit, direction, serial, CrossPollinator.STRIKE, CrossPollinator.SHOT)

func _load_gauntlets(root: String, basic := false) -> bool:
	if (basic and not _basic_gauntlet_mounts.is_empty()) or (not basic and _left_gauntlet != null):
		return true
	_pending_gauntlet_clips.clear()
	var mesh := Gauntlets.load_mesh(player, root, basic)
	if mesh == null:
		player.clear_prepared_gauntlet_clips()
		return false
	var profile := Gauntlets.combat_profile(root, basic)
	if not player.animation_player.has_animation_library(Gauntlets.LIBRARY):
		player._load_private_combat_clips(profile, Gauntlets.LIBRARY)
	player.clear_prepared_gauntlet_clips()
	if not player.animation_player.has_animation_library(Gauntlets.LIBRARY):
		return false
	if basic:
		_basic_gauntlet_mounts.assign([_mount_gauntlet(mesh, true, true), _mount_gauntlet(mesh, false, true)])
		_basic_gauntlet_profile = profile
	else:
		_left_gauntlet = _mount_gauntlet(mesh, true)
		_right_gauntlet = _mount_gauntlet(mesh, false)
		_gauntlet_profile = profile
		_combat_audio.queue_gauntlet_samples(root)
	return true

func _mount_gauntlet(mesh: Mesh, left: bool, basic := false) -> MeshInstance3D:
	var socket := BoneAttachment3D.new()
	var mesh_name := "LabLeftGauntlet" if left else "LabRightGauntlet"
	if basic:
		mesh_name += "Basic"
	socket.name = mesh_name + "Socket"
	socket.bone_name = "J_L_Arm" if left else "J_R_Arm"
	player.skeleton.add_child(socket)
	var color := Gauntlets.LEFT_GLOW if left else Gauntlets.RIGHT_GLOW
	var mount := _mount_weapon(mesh if basic else Gauntlets.with_edge_color(mesh, color), socket, mesh_name,
		Gauntlets.mount_transform(left, basic))
	var materials: Array[ShaderMaterial] = []
	for index in mount.mesh.get_surface_count():
		var source := mount.mesh.surface_get_material(index) as BaseMaterial3D
		if source == null:
			return mount
		materials.append(_make_weapon_wall_material(source, false))
	_gauntlet_wall_surfaces[mount] = materials
	return mount

func _gauntlet_knuckle(attack_index: int, sample_time: float) -> Vector3:
	var left := attack_index == Gauntlets.LEFT_PUNCH_INDEX
	var glove: MeshInstance3D
	if player.basic_gauntlets_equipped:
		glove = _basic_gauntlet_mounts[0 if left else 1]
	else:
		glove = _left_gauntlet if left else _right_gauntlet
	var socket := glove.get_parent() as BoneAttachment3D
	var bounds := glove.get_aabb()
	var knuckle := bounds.get_center()
	knuckle.z = bounds.end.z
	var grip: Transform3D = player.render_presenter.attachment_pose_at(socket.bone_idx, sample_time)
	return grip * glove.transform * knuckle

func _load_tool(index: int, root: String) -> bool:
	if _tools.has(index):
		return true
	var tool: int = TOOL_TYPES[index]
	var mesh := MeleeTools.load_mesh(player, root, tool)
	if mesh == null:
		return false
	var profile := MeleeTools.combat_profile(root, tool)
	if not MeleeTools.load_combat_clips(player, profile, tool):
		return false
	var locomotion := MeleeTools.load_locomotion(player, root, tool)
	if index == Weapon.SHOVEL and locomotion.is_empty():
		return false
	if index == Weapon.AXE:
		mesh.surface_set_material(0, _blade_mask_for(mesh))
	_tools[index] = {"mesh": mesh, "profile": profile, "locomotion": locomotion}
	return true

func _setup_blade_wall_probe() -> void:
	var bounds := BoxShape3D.new()
	bounds.size = BLADE_WALL_PROBE_SIZE
	_blade_wall_probe = PhysicsShapeQueryParameters3D.new()
	_blade_wall_probe.shape = bounds
	_blade_wall_probe.collision_mask = 1
	_blade_wall_probe.exclude = [$Ground.get_rid(), player.get_rid()]
	_blade_display_mesh_index = player.render_presenter.meshes.find(_weapon_mesh)

func _blade_mask_for(mesh: Mesh) -> ShaderMaterial:
	if _blade_wall_materials.has(mesh):
		return _blade_wall_materials[mesh]
	var source := mesh.surface_get_material(0) as BaseMaterial3D if mesh.get_surface_count() == 1 else null
	if source == null or source.albedo_texture == null:
		return null
	var material := _make_weapon_wall_material(source, mesh == _sabre_mesh)
	_blade_wall_materials[mesh] = material
	return material

func _make_weapon_wall_material(source: BaseMaterial3D, packed_sabre: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SABRE_WALL_SHADER if packed_sabre else BLADE_WALL_SHADER
	material.set_shader_parameter(&"blade_texture", source.albedo_texture)
	material.set_shader_parameter(&"blade_blocker_count", 0)
	if packed_sabre:
		# Sabre packs roughness into green and metal into blue, and multiplies
		# its white emission by a separate texture.
		material.set_shader_parameter(&"metallic_map", source.metallic_texture)
		material.set_shader_parameter(&"roughness_map", source.roughness_texture)
		material.set_shader_parameter(&"emission_map", source.emission_texture)
	else:
		material.set_shader_parameter(&"surface_tint", source.albedo_color)
		if source.emission_enabled:
			material.set_shader_parameter(&"emission_tint", source.emission)
			material.set_shader_parameter(&"emission_gain", source.emission_energy_multiplier)
	return material

func _sample_weapon_wall_boxes() -> void:
	var mask_weapon: bool = player.combo.active()
	player.presented_blade_boxes.clear()
	var samples: Array[Dictionary] = player.effects.samples
	var mask_tail := _blade_wall_material != null and not samples.is_empty()
	if not player.review_clip.is_empty() or (not mask_weapon and not mask_tail):
		_clear_weapon_wall_mask()
		return
	var centre: Vector3 = player.global_position + Vector3.UP
	var footprint := AABB(centre - BLADE_WALL_PROBE_SIZE * 0.5, BLADE_WALL_PROBE_SIZE)
	var blade_reach := AABB()
	if _blade_wall_material != null:
		# A long thrust can leave the near-player box. Include both poses
		# used for interpolation while attacking. After a jump cancels the
		# combo, only the surviving ribbon still needs to be masked.
		var previous: Dictionary = player.render_presenter.previous
		var sweep: AABB
		if mask_weapon:
			var local_bounds := _weapon_mesh.get_aabb()
			sweep = _weapon_mesh.global_transform * local_bounds
			if _blade_display_mesh_index >= 0 and not previous.is_empty():
				var pose: Transform3D = previous.meshes[_blade_display_mesh_index]
				sweep = sweep.merge(pose * local_bounds)
		else:
			sweep = AABB(samples[0].base, Vector3.ZERO)
		for sample in samples:
			sweep = sweep.expand(sample.base).expand(sample.tip)
			if _neon_combat_fx:
				sweep = sweep.expand(player.effects.displayed_ribbon_tip(sample))
			if _neon_combat_fx and is_finite(float(sample.thrust_glint_started)):
				var glint_height := Vector3.UP * float(player.effects.displayed_thrust_half_height())
				sweep = sweep.expand(Vector3(sample.base) - glint_height).expand(Vector3(sample.base) + glint_height)
				sweep = sweep.expand(Vector3(sample.tip) - glint_height).expand(Vector3(sample.tip) + glint_height)
			if sample.has("cover_origin"):
				var origin: Vector2 = sample.cover_origin
				sweep = sweep.expand(Vector3(origin.x, Vector3(sample.base).y, origin.y))
		# Include the displayed player's origin for the live blade as well.
		var mid_y := sweep.get_center().y
		sweep = sweep.expand(Vector3(centre.x, mid_y, centre.z))
		if not previous.is_empty():
			var previous_actor: Vector3 = previous.actor
			sweep = sweep.expand(Vector3(previous_actor.x, mid_y, previous_actor.z))
		blade_reach = sweep.grow(BLADE_WALL_POSE_MARGIN)
		footprint = footprint.merge(blade_reach) if mask_weapon else blade_reach
	var bounds := _blade_wall_probe.shape as BoxShape3D
	if not bounds.size.is_equal_approx(footprint.size):
		bounds.size = footprint.size
	_blade_wall_probe.transform = Transform3D(Basis.IDENTITY, footprint.get_center())
	var space := get_world_3d().direct_space_state
	var hits := space.intersect_shape(_blade_wall_probe, BLADE_WALL_LIMIT)
	if hits.size() == BLADE_WALL_LIMIT and mask_weapon and _blade_wall_material != null:
		# In clutter, low or off-axis boxes can reserve every shader slot.
		# Use the actual blade and ribbon height and reach before spending them.
		bounds.size = blade_reach.size
		_blade_wall_probe.transform.origin = blade_reach.get_center()
		hits = space.intersect_shape(_blade_wall_probe, BLADE_WALL_LIMIT)
		footprint = blade_reach
	var exact_cover := mask_weapon and _blade_wall_material != null and hits.size() < BLADE_WALL_LIMIT
	var axes := PackedVector4Array()
	var cylinders := 0
	for hit in hits:
		var obstacle := _solid_blocker(hit, true)
		if obstacle.get("cylinder", false):
			cylinders |= 1 << floori(axes.size() / 3.0)
		if exact_cover:
			if hit.collider is StaticBody3D and not hit.collider is AnimatableBody3D \
					and not obstacle.is_empty() and not obstacle.get("cylinder", false):
				player.presented_blade_boxes.append(obstacle)
			else:
				exact_cover = false
		axes.append_array(_unit_box_axes(obstacle))
	if exact_cover:
		player.presented_blade_bounds = footprint
	else:
		player.presented_blade_boxes.clear()
	if axes.is_empty():
		_clear_weapon_wall_mask()
		return
	_set_weapon_wall_mask(mask_weapon)
	var count := floori(axes.size() / 3.0)
	player.effects.ribbon_has_cover = count > 0
	if count != _blade_blocker_count:
		_blade_blocker_count = count
		_set_weapon_wall_parameter(&"blade_blocker_count", count)
	if cylinders != _blade_blocker_cylinders:
		_blade_blocker_cylinders = cylinders
		_set_weapon_wall_parameter(&"blade_blocker_cylinders", cylinders)
	axes.resize(3 * BLADE_WALL_LIMIT)
	_set_weapon_wall_parameter(&"blocker_axes", axes)

func _set_weapon_wall_parameter(parameter: StringName, value: Variant) -> void:
	if _blade_wall_material != null:
		_blade_wall_material.set_shader_parameter(parameter, value)
		var ribbon_material := player.effects.ribbon.material_override as ShaderMaterial
		ribbon_material.set_shader_parameter(parameter, value)
		return
	for glove in _gauntlet_wall_surfaces:
		if glove.visible:
			for material: ShaderMaterial in _gauntlet_wall_surfaces[glove]:
				material.set_shader_parameter(parameter, value)

func _set_weapon_wall_mask(enabled: bool) -> void:
	if enabled == _weapon_wall_override_active:
		return
	_weapon_wall_override_active = enabled
	if _blade_wall_material != null:
		if enabled:
			_blade_base_override = _weapon_mesh.material_override
			_weapon_mesh.material_override = _blade_wall_material
		else:
			_weapon_mesh.material_override = _blade_base_override
			_blade_base_override = null
		return
	for glove in _gauntlet_wall_surfaces:
		if glove.visible:
			var materials: Array = _gauntlet_wall_surfaces[glove]
			for index in materials.size():
				glove.set_surface_override_material(index, materials[index] if enabled else null)

func _clear_weapon_wall_mask() -> void:
	player.presented_blade_boxes.clear()
	player.effects.ribbon_has_cover = false
	if _blade_blocker_count == 0:
		return
	_blade_blocker_count = 0
	_set_weapon_wall_parameter(&"blade_blocker_count", 0)
	if _blade_blocker_cylinders != 0:
		_blade_blocker_cylinders = 0
		_set_weapon_wall_parameter(&"blade_blocker_cylinders", 0)
	_set_weapon_wall_mask(false)

# Only the gun uses these extra boxes. Clipping the arms against a zombie's
# entire movement capsule would make the hands vanish before actual contact.
func _append_barrel_cover(axes: PackedVector4Array, tip: Vector3) -> void:
	if axes.size() >= 3 * BLADE_WALL_LIMIT or $Zombies.get_child_count() == 0:
		return
	_barrel_probe.from = Vector3(player.global_position.x, tip.y, player.global_position.z)
	_barrel_probe.to = tip
	var hit := get_world_3d().direct_space_state.intersect_ray(_barrel_probe)
	var zombie := hit.get("collider") as LabZombie
	if zombie == null or zombie.health <= 0:
		return
	var rig := zombie.ragdoll.skeleton
	for bone: PhysicalBone3D in [zombie.ragdoll.bodies.Head, zombie.ragdoll.bodies.Chest]:
		var shape := (bone.get_child(0) as CollisionShape3D).shape as BoxShape3D
		if shape == null:
			continue
		var pose := rig.global_transform * rig.get_bone_global_pose(bone.get_bone_id()) * bone.body_offset
		axes.append_array(_unit_box_axes({"transform": pose, "size": shape.size}))
		if axes.size() >= 3 * BLADE_WALL_LIMIT:
			break

func _sample_ranged_wall_mask() -> void:
	var mount := _bow_mount if player.bow_equipped else _crossbow_mount
	if player.rifle != null:
		mount = _rifle.mount
	if mount == null or not mount.is_visible_in_tree() or not player.review_clip.is_empty():
		_clear_ranged_wall_mask()
		return
	var index := _bow_display_mesh_index if player.bow_equipped else _crossbow_display_mesh_index
	if player.rifle != null:
		index = _rifle.mesh_index
	var local_bounds := mount.mesh.get_aabb()
	var sweep := mount.global_transform * local_bounds
	var player_position: Vector3 = player.global_position
	var height := sweep.get_center().y
	sweep = sweep.expand(Vector3(player_position.x, height, player_position.z))
	var previous: Dictionary = player.render_presenter.previous
	if not previous.is_empty():
		var pose: Transform3D = previous.meshes[index]
		var previous_actor: Vector3 = previous.actor
		sweep = sweep.merge(pose * local_bounds).expand(Vector3(previous_actor.x, height, previous_actor.z))
	# Query the volume between the held mesh and the player at both samples.
	var reach := sweep.size.length() * 0.5 + BLADE_WALL_POSE_MARGIN
	var cover := _closest_effect_cover(sweep.get_center(), reach, BLADE_WALL_LIMIT)
	var axes: PackedVector4Array = cover.get("axes", PackedVector4Array())
	var walls := floori(axes.size() / 3.0)
	var cylinders: int = cover.get("cylinder_mask", 0)
	if player.rifle != null:
		_append_barrel_cover(axes, mount.global_transform * Vector3(_rifle.profile.tip))
	var material := _blade_mask_for(mount.mesh) if not axes.is_empty() else null
	if material == null:
		_clear_ranged_wall_mask()
		return
	var count := floori(axes.size() / 3.0)
	material.set_shader_parameter(&"blade_blocker_count", count)
	material.set_shader_parameter(&"blade_blocker_cylinders", cylinders)
	axes.resize(3 * BLADE_WALL_LIMIT)
	material.set_shader_parameter(&"blocker_axes", axes)
	if walls > 0:
		_body_wall_mask.sample(_player_flash_meshes, axes, walls, cylinders, _player_flash_material, showcase.mist)
	else:
		_body_wall_mask.clear()
	if mount.material_override != material:
		mount.material_override = material
	_ranged_wall_mount = mount


func _clear_ranged_wall_mask() -> void:
	if _ranged_wall_mount != null:
		_ranged_wall_mount.material_override = null
		_ranged_wall_mount = null
		_body_wall_mask.clear()


func _load_bow(root: String) -> bool:
	if _bow != null:
		return true
	var meshes := Bow.load_bow_meshes(player, root)
	var arrow := Bow.load_bolt(player, root)
	if meshes.is_empty() or arrow == null or not Bow.load_action(player, root):
		return false
	var socket := BoneAttachment3D.new()
	socket.name = "LabBowSocket"
	socket.bone_name = &"J_L_Hand"
	player.skeleton.add_child(socket)
	_bow_mount = _mount_weapon(meshes[0], socket, "LabBow", Transform3D.IDENTITY)
	_bow_display_mesh_index = player.render_presenter.meshes.find(_bow_mount)
	player.configure_bow_mount(_bow_mount, meshes)
	if _can_prepare_ranged_cover():
		_prepare_pipeline_sample(_make_ranged_weapon_cover_sample.bind(meshes, _bow_mount))
		_prepare_ranged_body_cover()
	_bow_profile = Bow.combat_profile(root)
	_bow = Bow.new()
	_bow.name = "Bow"
	_bow.bolt_mesh = arrow
	_bow.spark_cover = _arrow_spark_cover
	_bow.charge_wall_cover = _closest_effect_cover
	_bow.ammo_changed.connect(_set_bow_ammo)
	_bow.arrow_impact.connect(_on_bow_impact)
	_bow.impact_presented.connect(_play_projectile_impact_audio)
	_bow.target_impact_presented.connect(_present_projectile_contact.bind(Bow.ACTION))
	$CombatEffects.add_child(_bow)
	_apply_impact_fx_settings()
	_bow.setup_audio(_combat_audio, root)
	player.bow_can_draw = func() -> bool: return _bow.ammo > 0
	return true

func _on_bow_drawn() -> void:
	$Zombies.begin_bow_aim()
	if _bow.ammo > 0:
		_bow.play_charge(player.global_position + Vector3.UP)

func _on_bow_released(serial: int, charged: bool, target: Variant) -> void:
	var forward: Vector3 = player.visual.global_basis.z.normalized()
	var origin := _bow_mount.to_global(Bow.ARROW_OFFSET)
	# The posed bow can clear cover that screened the player's sight line
	# during the draw. Recheck from the arrow if the draw found no usable lock.
	if not player.combat_requested and (not target is Vector3 or not _bow.has_clear_aim_path(target, origin)):
		target = $Zombies.bow_aim_point(Bow.AIM_RANGE, forward, _bow.has_clear_aim_path.bind(origin))
	var direction := forward
	if target is Vector3:
		var aim: Vector3 = target - origin
		if player.combat_requested:
			aim.y = 0.0
		if not aim.is_zero_approx():
			direction = aim.normalized()
	var clearance := Vector3(player.global_position.x, origin.y, player.global_position.z)
	var close_point := Vector3.INF
	if player.combat_requested:
		var aim_point_3d: Vector3 = $Zombies.manual_elevation_point(player.manual_aim_base(), origin, direction, Bow.AIM_RANGE)
		if aim_point_3d.is_finite():
			# A close target can be underneath the posed arrow. Sweep outwards
			# from the archer instead of sending a projectile backwards.
			var along := (aim_point_3d - origin).dot(direction)
			if along <= 0.0:
				close_point = aim_point_3d
			else:
				direction = (direction * along + Vector3.UP * (aim_point_3d.y - origin.y)).normalized()
	_bow.fire_arrow(origin, direction, serial, clearance, charged, player.bow_release_pose_time, close_point)

func _on_bow_impact(hit: Dictionary, direction: Vector3, serial: int, strike: Dictionary) -> void:
	var surface := "target"
	if hit.collider is StaticBody3D:
		surface = _floor_surface if hit.collider == $Ground else "stone"
	hit.impact_surface = surface
	_strike_projectile(hit, direction, serial, strike, Bow.ACTION)

func _queue_projectile_impact_audio(hit: Dictionary, hit_target: bool) -> void:
	if not _combat_audio.enabled:
		return
	hit.audio_generation = _impact_audio_generation
	hit.audio_target_contact = hit_target
	if not hit.get("presentation_pending", false):
		_play_projectile_impact_audio(hit)

func _play_projectile_impact_audio(hit: Dictionary) -> void:
	if hit.get("audio_generation", -1) != _impact_audio_generation:
		return
	hit.erase("audio_generation")
	var hit_target := bool(hit.get("audio_target_contact", false))
	hit.erase("audio_target_contact")
	if hit.has("impact_surface"):
		_bow.play_impact(hit.position, hit.impact_surface, hit_target)
	else:
		_combat_audio.crossbow_impact(hit.position, hit_target)
	var reaction: Array = hit.get("reaction_audio", [])
	if not reaction.is_empty():
		_combat_audio.zombie_reaction(hit.position, reaction[0], reaction[1], reaction.size() > 2 and reaction[2])
		hit.erase("reaction_audio")

func _on_zombie_reaction_audio(point: Vector3, lethal: bool, baby: bool, mossy := false) -> void:
	if not _combat_audio.enabled:
		return
	if _projectile_contact.is_empty():
		_combat_audio.zombie_reaction(point, lethal, baby, mossy)
	else:
		_projectile_contact.reaction_audio = [lethal, baby, mossy]

func _strike_projectile(hit: Dictionary, direction: Vector3, serial: int, strike: Dictionary, clip: String) -> void:
	# The damage signals are synchronous. Keep their display sample with
	# this impact until the projectile renderer reaches the swept contact.
	if hit.get("defer_feedback", false):
		_projectile_contact = hit
	var hit_target: bool = $Zombies.strike_bolt(hit, direction, serial, strike, clip)
	_projectile_contact = {}
	_queue_projectile_impact_audio(hit, hit_target)

func _present_projectile_contact(hit: Dictionary, direction: Vector3, serial: int, clip: String) -> void:
	var feedback: Dictionary = hit.get("feedback", {})
	if feedback.is_empty() or not is_instance_valid(feedback.zombie) or feedback.zombie.is_queued_for_deletion():
		return
	feedback.zombie.show_deferred_hit(feedback)
	_show_contact_fx(hit.position, direction, clip, serial)

func _mount_weapon(mesh: Mesh, socket: BoneAttachment3D, mesh_name: String, offset: Transform3D, pivot := Vector3.ZERO) -> MeshInstance3D:
	var mount := MeshInstance3D.new()
	mount.name = mesh_name
	mount.mesh = mesh
	mount.transform = offset
	mount.hide()
	socket.add_child(mount)
	player.render_presenter.track_bone_mesh(mount, socket, pivot)
	return mount

func _set_crossbow_ammo(amount: int) -> void:
	if _equipped_weapon == Weapon.CROSS_POLLINATOR:
		$CombatHUD/CrossbowAmmo.text = "Đạn nỏ  %d / %d" % [amount, CrossPollinator.AMMO_MAX]

func _set_bow_ammo(amount: int) -> void:
	if _equipped_weapon == Weapon.BOW:
		$CombatHUD/CrossbowAmmo.text = "Mũi tên  %d / %d" % [amount, Bow.AMMO_LIMIT]

func _aim_grounded_attack(index: int, serial: int, movement: Vector3) -> Vector3:
	if player.keeps_manual_melee_aim(serial):
		return player.visual.global_basis.z.slide(Vector3.UP)
	return $Zombies.aim_sabre(index, serial, movement)

func _on_grounded_attack(index: int, clip: String, serial: int, sample_time: float) -> void:
	_ground_outline_contact_serial = serial
	_ground_outline_contact_time = player.crossbow_release_pose_time if clip == CrossPollinator.SHOT else sample_time
	if clip != CrossPollinator.SHOT:
		_grounded_impact_clock = sample_time
		$Zombies.strike_sabre(index, clip, serial, player.combat_requested or player.keeps_manual_melee_aim(serial))
		_grounded_impact_clock = -1.0
		return
	var forward: Vector3 = player.visual.global_basis.z.normalized()
	var muzzle := _crossbow_mount.to_global(CrossPollinator.MUZZLE)
	var direction := forward
	if player.combat_requested:
		if player.has_aim_point:
			var aim: Vector3 = player.aim_point - player.global_position
			aim.y = 0.0
			if not aim.is_zero_approx():
				direction = aim.normalized()
		var aim_point_3d: Vector3 = $Zombies.manual_elevation_point(player.manual_aim_base(), muzzle, direction, CrossPollinator.AIM_RANGE)
		if aim_point_3d.is_finite():
			var along := (aim_point_3d - muzzle).dot(direction)
			if along > 0.0:
				direction = (direction * along + Vector3.UP * (aim_point_3d.y - muzzle.y)).normalized()
	else:
		direction = $Zombies.bolt_direction(muzzle, forward, serial, _crossbow.has_clear_aim_path.bind(muzzle))
	var clearance_start := Vector3(player.global_position.x, muzzle.y, player.global_position.z)
	_crossbow.fire(muzzle, direction, serial, clearance_start, player.crossbow_release_pose_time)

func _setup_world_look() -> void:
	var viewport := get_viewport()
	_previous_msaa = viewport.msaa_3d
	viewport.msaa_3d = Viewport.MSAA_2X
	showcase = WorldShowcase.new()
	showcase.name = "WorldTime"
	showcase.private_primary = PlayerFactory.uses_private_player()
	add_child(showcase)
	look = WorldLook.new()
	look.name = "WorldLook"
	add_child(look)
	var ground := ShaderMaterial.new()
	$Ground/Mesh.material_override = ground
	look.setup_flat_lab(self, ground)
	ground.set_shader_parameter("albedo_tint", Color(0.4366, 0.5745, 0.2828))
	var ambient := WorldAmbient.new()
	ambient.name = "DirectionalAmbient"
	add_child(ambient)
	ambient.setup(self)
	showcase.setup_flat_lab(self)
	_update_time_label()

func _setup_floor_surfaces() -> Texture2DArray:
	var picker: OptionButton = $HUD/FloorSurface
	for title in ["Nền thử · Cỏ", "Nền thử · Đất", "Nền thử · Đá"]:
		picker.add_item(title)
	picker.select(0)
	_floor_tiles = SourceTerrain.load_lab_tiles()
	for index in range(1, FLOOR_SURFACES.size()):
		picker.set_item_disabled(index, not _floor_tiles.has(FLOOR_SURFACES[index]))
	var tiles: Texture2DArray = _floor_tiles.get("grass")
	picker.disabled = tiles == null
	if tiles != null:
		var material := $Ground/Mesh.material_override as ShaderMaterial
		material.set_shader_parameter("source_terrain_tiles", tiles)
		material.set_shader_parameter("use_source_terrain", true)
		picker.item_selected.connect(_select_floor_surface)
	return tiles

func _setup_md2_grass() -> void:
	var toggle: CheckButton = $HUD/MD2GrassToggle
	var grass := LabGrass.new()
	grass.name = "MD2Grass"
	add_child(grass)
	if not grass.setup_lab(self, $Ground/Collision):
		grass.free()
		toggle.disabled = true
		toggle.tooltip_text = "Thiếu dữ liệu cỏ MD2 đã xác minh trong MD2 Research."
		return
	_lab_grass = grass
	toggle.set_pressed_no_signal(true)
	toggle.toggled.connect(_lab_grass.set_grass_visible)
	if RenderingServer.get_current_rendering_method() == &"mobile" and DisplayServer.get_name() != "headless":
		# Prepare the extra foliage and ribbon draws before the first attack.
		RenderingServer.frame_post_draw.connect(
			_prepare_pipeline_sample.bind(grass.make_slash_pipeline_sample), CONNECT_ONE_SHOT)

func _select_floor_surface(index: int) -> void:
	var surface: String = FLOOR_SURFACES[index]
	if surface == _floor_surface:
		return
	var tiles: Texture2DArray = _floor_tiles.get(surface)
	if tiles == null:
		$HUD/FloorSurface.select(FLOOR_SURFACES.find(_floor_surface))
		$HUD/SpawnStatus.text = "Thiếu texture nền đã xác minh trong MD2 Research."
		return
	var material := $Ground/Mesh.material_override as ShaderMaterial
	material.set_shader_parameter("source_terrain_tiles", tiles)
	_floor_surface = surface
	if _gauntlet_impact_marks != null:
		_gauntlet_impact_marks.clear_floor_marks()
	_foot_contact_tick = -1
	_landing_contact_tick = -1
	_prepare_surface_audio(surface)

func _prepare_surface_audio(surface: String) -> void:
	if _combat_audio != null:
		_combat_audio.queue_landing_surface(WeaponSource.research_root(), surface)
	if _movement_audio == null:
		return
	if not _movement_audio.groups.has(surface):
		var bundle := PrivateOverworldBundle.new()
		if _use_local_movement_bank(bundle, surface):
			_movement_audio.load_surface_bank(surface, bundle)
	if _combat_audio != null and surface != "grass":
		# Share the verified material samples with player movement. The zombie
		# bank still owns its playback gain, spatial range and mixer budget.
		var rows: Array = _movement_audio.groups.get(surface, [])
		_combat_audio.register_zombie_step_surface(surface, rows.map(func(row: Dictionary) -> AudioStream: return row.stream))

func _setup_arena_layout() -> void:
	var picker: OptionButton = $HUD/ArenaLayout
	for title in ["Sân · Trống", "Sân · Vách đá", "Sân · Góc vách", "Sân · Bậc 1 block",
			"Sân · Tường 2 block"]:
		picker.add_item(title)
	picker.set_item_tooltip($ArenaFixtures.JUMP_LAYOUT,
		"Tường cao 2 block, dày 1 block. Từ giữa sân, giữ A + S và nhấn Space khi còn cách tường khoảng 1,3 block.")
	picker.select(0)
	if not _floor_tiles.has("stone"):
		for index in range(1, picker.item_count):
			picker.set_item_disabled(index, true)
		picker.tooltip_text = "Sân thử cần texture đá đã xác minh trong MD2 Research."
	picker.item_selected.connect(_select_arena_layout)

func _select_arena_layout(index: int) -> bool:
	var picker: OptionButton = $HUD/ArenaLayout
	var fixtures := $ArenaFixtures
	var current := fixtures.get_child_count()
	if index != current:
		if picker.is_item_disabled(index):
			picker.select(current)
			$HUD/SpawnStatus.text = "Thiếu texture đá đã xác minh để đặt vách."
			return false
		var actor_layers := player.collision_layer | LabZombie.LIVING_ZOMBIE_LAYER | LabZombie.CORPSE_COLLISION_LAYER
		if not fixtures.apply_layout(index, _floor_tiles.get("stone"), actor_layers):
			picker.select(current)
			$HUD/SpawnStatus.text = "Chỗ đặt vách đang có nhân vật hoặc zombie."
			return false
		var bounds: Array[AABB] = fixtures.active_bounds()
		_refresh_ground_audio_cover(bounds)
		_impact_cover = bounds
		if _combat_audio != null:
			_combat_audio.reflections.set_walls(bounds)
			_combat_audio.mob_sound.set_walls(bounds)
		$Zombies.set_lab_spawn_obstacles(bounds, fixtures.get_children())
		if _rifle != null:
			if _rifle.fx != null:
				_rifle.fx.set_arena_bounds(bounds)
			_rifle.reload_visual.set_arena_bounds(bounds)
		if _lab_grass != null:
			_lab_grass.refresh_caps(fixtures)
		if _zombie_step_dust != null:
			_zombie_step_dust.set_wall_bounds(bounds)
		_spark_wall_frame = -1
		# The layout can change between hits, while their visible effects live on.
		if _contact_sparks != null and _contact_sparks.is_processing():
			_sample_spark_walls()
		if _light_pending or _impact_light.visible:
			_sample_contact_shadows(_impact_light.global_position)
		if _blade_wall_material != null or player.gauntlets_equipped:
			_sample_weapon_wall_boxes()
		if player.crossbow_equipped or player.bow_equipped or player.rifle != null:
			_sample_ranged_wall_mask()
		for ranged in [_crossbow, _bow]:
			if ranged != null:
				ranged.refresh_flight_cover()
				ranged.refresh_impact_cover()
		_refresh_tool_slam_cover()
		if _landing_spark_origin.is_finite():
			_sample_arc_spark_cover(_landing_spark_origin)
		if _blade_spark_origin.is_finite():
			_sample_arc_spark_cover(_blade_spark_origin, "blade_")
		if _movement_dust != null:
			if index < current:
				_movement_dust.resume_unsupported_debris()
			_movement_dust.refresh_combat_cover(_closest_effect_cover)
		if _movement_wind != null:
			_movement_wind.refresh_cover()
		_foot_contact_tick = -1
		_landing_contact_tick = -1
		if index > 0:
			_prepare_surface_audio("stone")
	player.auto_step_enabled = index >= fixtures.STEP_LAYOUT
	picker.select(index)
	return true

func _setup_render_scale() -> void:
	var picker: OptionButton = $HUD/RenderScale
	if RenderingServer.get_current_rendering_method() != &"mobile":
		picker.hide()
		return
	var viewport := get_viewport()
	_previous_3d_scale = viewport.scaling_3d_scale
	_previous_3d_scaling_mode = viewport.scaling_3d_mode
	picker.add_item("3D · Mặc định (%d%%)" % roundi(_previous_3d_scale * 100.0), 0)
	for percent in [85, 75]:
		picker.add_item("3D · %d%%" % percent, percent)
	picker.select(0)
	picker.item_selected.connect(_set_render_scale)

func _set_render_scale(index: int) -> void:
	var percent: int = $HUD/RenderScale.get_item_id(index)
	var viewport := get_viewport()
	_render_scale_overridden = percent > 0
	if _render_scale_overridden:
		viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		viewport.scaling_3d_scale = percent * 0.01
	else:
		viewport.scaling_3d_mode = _previous_3d_scaling_mode
		viewport.scaling_3d_scale = _previous_3d_scale

func _setup_frame_rate() -> void:
	var picker: OptionButton = $HUD/FrameRate
	picker.add_item("FPS · Theo ứng dụng", 0)
	for fps in [60, 30]:
		picker.add_item("FPS · %d" % fps, fps)
	picker.select(0)
	picker.item_selected.connect(_set_frame_rate)
	$Zombies.child_order_changed.connect(_sync_crowd_step_limit)

func _set_frame_rate(index: int) -> void:
	# The cap belongs to the process. Snapshot it when this Lab begins an
	# override, and respect any newer change made outside the Lab.
	if _frame_rate_override == 0 or Engine.max_fps != _frame_rate_override:
		_previous_max_fps = Engine.max_fps
	_frame_rate_override = $HUD/FrameRate.get_item_id(index)
	Engine.max_fps = _previous_max_fps if _frame_rate_override == 0 else _frame_rate_override
	_restore_physics_step_limit()
	_crowd_step_limit_active = false
	if _frame_rate_override == 30:
		_limit_physics_catchup()
	elif _frame_rate_override == 60:
		_sync_crowd_step_limit()

func _sync_crowd_step_limit() -> void:
	if _frame_rate_override != 60 or not is_inside_tree():
		return
	# Keep falling bodies in the budget until they leave the simulation.
	var crowded := $Zombies.get_child_count() >= LabZombie.CROWD_RETRY_MIN_ZOMBIES
	if crowded == _crowd_step_limit_active:
		return
	_crowd_step_limit_active = crowded
	if crowded and Engine.max_fps == _frame_rate_override:
		_limit_physics_catchup()
	else:
		_restore_physics_step_limit()

func _limit_physics_catchup() -> void:
	# Allow a 30 FPS frame plus one recovery step. At 60 Hz this stops
	# an occasional slow draw from triggering eight consecutive crowd solves.
	var frame_budget := ceili(Engine.physics_ticks_per_second / 30.0) + 1
	if frame_budget < Engine.max_physics_steps_per_frame:
		_previous_physics_step_limit = Engine.max_physics_steps_per_frame
		_physics_step_limit_override = frame_budget
		Engine.max_physics_steps_per_frame = frame_budget

func _restore_physics_step_limit() -> void:
	if _physics_step_limit_override > 0 and Engine.max_physics_steps_per_frame == _physics_step_limit_override:
		Engine.max_physics_steps_per_frame = _previous_physics_step_limit
	_physics_step_limit_override = 0

class SimulationPace:
	# Compare completed steps to wall time. A deliberate 30 FPS render cap
	# still runs 60 physics steps per second and should not show a warning.
	var _start_us := -1
	var _last_us := -1
	var _start_tick := 0
	var _rate := 0
	var _was_slow := false
	var _suffix := ""

	func sample(now_us: int, tick: int, hz: int) -> String:
		var gap := now_us - _last_us
		_last_us = now_us
		if _start_us < 0 or hz != _rate or hz <= 0 or gap > 1250000 or tick < _start_tick:
			_start_us = now_us
			_start_tick = tick
			_rate = hz
			_was_slow = false
			_suffix = ""
		elif now_us - _start_us >= 900000:
			var pace := (tick - _start_tick) * 1000000.0 / ((now_us - _start_us) * hz)
			_start_us = now_us
			_start_tick = tick
			# Ignore one-off stalls and avoid flicker while recovering.
			var slow := pace < 0.94
			if pace >= 0.97:
				_suffix = ""
			elif not _suffix.is_empty() or (slow and _was_slow):
				_suffix = " · Mô phỏng %d%%" % roundi(pace * 100.0)
			_was_slow = slow
		return _suffix

func _update_live_fps() -> void:
	var rate := Engine.physics_ticks_per_second if Engine.time_scale == 1.0 else 0
	var pace := _simulation_pace.sample(Time.get_ticks_usec(), Engine.get_physics_frames(), rate)
	$CombatHUD/LiveFPS.text = "%d FPS" % Engine.get_frames_per_second() + pace

func _exit_tree() -> void:
	_restore_physics_step_limit()
	if _frame_rate_override > 0 and Engine.max_fps == _frame_rate_override:
		Engine.max_fps = _previous_max_fps
	# Drop the weapon overrides before Forward Mobile tears down the mount's dependencies.
	_clear_weapon_wall_mask()
	if is_instance_valid(_weapon_mesh) and _weapon_mesh.material_override != null:
		_weapon_mesh.material_override = null
	var viewport := get_viewport()
	viewport.msaa_3d = _previous_msaa
	if _render_scale_overridden:
		viewport.scaling_3d_mode = _previous_3d_scaling_mode
		viewport.scaling_3d_scale = _previous_3d_scale

func _update_time_label() -> void:
	var minutes := roundi(showcase.hour * 60.0)
	$HUD/TimeOfDay.text = "%02d:%02d  ·  T đổi giờ" % [floori(minutes / 60.0), minutes % 60]

func _present_aim_outline() -> void:
	if player.is_dead or player.combat_requested or not player.review_clip.is_empty() \
			or player.keeps_manual_melee_aim(player.combo.serial):
		$Zombies.present_target_outline(-1, false)
		return
	var display_time: float = player.render_presenter.display_clock
	var serial: int = player.combo.serial
	var awaiting_ground_contact := serial == _ground_outline_contact_serial 		and display_time + ContactSparks.CONTACT_TIME_EPSILON < _ground_outline_contact_time
	var ground_windup: bool = player.has_ground_support() and player.combo.ground_windup_active()
	var ground_serial := serial if ground_windup or awaiting_ground_contact else -1
	var waiting_for_bow_release: bool = is_finite(player.bow_release_pose_time) 		and display_time + 0.000001 < player.bow_release_pose_time
	# The input may be released before the displayed draw pose lets the arrow go.
	var bow_aiming: bool = player.bow_equipped and (player._bow_drawing or waiting_for_bow_release)
	$Zombies.present_target_outline(ground_serial, bow_aiming, awaiting_ground_contact)

# Ease from the stationary floor anchor to one-to-one tracking at the frame edge.
# The quadratic joins both slopes continuously, even on the way back down.
static func _edge_lift(excess: float, margin: float) -> float:
	if excess <= -margin:
		return 0.0
	if excess >= margin:
		return excess
	return (excess + margin) * (excess + margin) / (4.0 * margin)

func _frame_player(focus: Vector3, delta: float) -> void:
	if player.smooth_step_active:
		_camera_support_height = focus.y
	elif player.has_ground_support():
		var standing_height: float = player.global_position.y
		_camera_support_height = standing_height if absf(standing_height) >= 0.05 else 0.0
	var close_zoom := clampf(inverse_lerp(CLOSE_CAMERA_FRAMING_SIZE, MIN_CAMERA_SIZE, camera.size), 0.0, 1.0)
	var frame_height := _camera_support_height + close_zoom * CLOSE_CAMERA_HEADROOM
	_camera_frame_height = move_toward(_camera_frame_height, frame_height, CAMERA_VERTICAL_SPEED * delta)
	# Orthographic KEEP_HEIGHT. Reserve 19% for the toolbar and head corners,
	# and 10% below the boots. Use the displayed pose, not the next physics tick.
	var span := camera.size / maxf(camera.basis.y.y, 0.001)
	# Discard hidden lag when running off a ledge so the view settles at touchdown.
	var foot_margin := 0.45
	_camera_frame_height = minf(_camera_frame_height, focus.y + 0.40 * span + foot_margin)
	var rise := focus.y - _camera_frame_height
	var lift := _edge_lift(rise + 2.0 - 0.31 * span, 1.15)
	var drop := _edge_lift(-rise - 0.40 * span, foot_margin)
	camera.position = CAMERA_OFFSET + Vector3(focus.x, _camera_frame_height + lift - drop, focus.z)

func _process(delta: float) -> void:
	_present_player_damage()
	_present_aim_outline()
	if _combat_audio != null:
		_combat_audio.flush_zombie_steps()
		_combat_audio.flush_zombie_idle()
	if _crowd_spawns_left > 0:
		_slow_renderer_idle_us = 0
		# Prepare renderer resources between batches after the first actors appear.
		# Use a separate frame while the active crowd is still small.
		var can_prepare_renderer := _crowd_spawn_total >= CROWD_PREWARM_PAUSE_COUNT \
			and _crowd_spawns_left < _crowd_spawn_total \
			and $Zombies.get_child_count() < CROWD_PREWARM_PAUSE_COUNT
		if not can_prepare_renderer or not _prepare_combat_resource(true):
			_spawn_crowd_frame()
	elif _combat_audio != null:
		_combat_audio.prepare_queued_samples()
		_prepare_combat_resource()
	if _crossbow != null:
		var display_time: float = player.render_presenter.display_clock if player.crossbow_equipped and not player.is_dead else INF
		_crossbow.present_projectiles(display_time)
	var focus: Vector3 = presentation.player_position()
	if _bow != null:
		# The player presenter has already sampled the interpolated grip.
		var presenter = player.render_presenter
		var display_time: float = presenter.display_clock if player.bow_equipped and not player.is_dead else INF
		_bow.present_projectiles(display_time)
		var charge_age: float = player.bow_charge_cue_age(display_time) if _bow_mount.is_visible_in_tree() else -1.0
		_bow.present_charge_cue(charge_age, presenter.display_meshes[_bow_display_mesh_index], focus)
	if _blade_blocker_count > 0:
		_set_weapon_wall_parameter(&"actor_xz", Vector2(focus.x, focus.z))
	if _ranged_wall_mount != null:
		var material := _ranged_wall_mount.material_override as ShaderMaterial
		var actor_xz := Vector2(focus.x, focus.z)
		material.set_shader_parameter(&"actor_xz", actor_xz)
		_body_wall_mask.present(actor_xz)
	_frame_player(focus, delta)
	$Zombies.present_player_cover(camera.get_camera_transform().affine_inverse() * (focus + Vector3.UP))
	if not _pending_melee_feedback.is_empty():
		_present_melee_feedback(player.render_presenter.display_clock)
	if not _pending_ground_surface_audio.is_empty():
		_present_ground_surface_audio()
	if not _pending_attack_audio.is_empty():
		var ready_time: float = player.render_presenter.display_clock + ContactSparks.CONTACT_TIME_EPSILON
		while not _pending_attack_audio.is_empty() and _pending_attack_audio.front().time <= ready_time:
			var cue: Dictionary = _pending_attack_audio.pop_front()
			cue.play.call()
	if _combat_audio != null:
		_combat_audio.flush_zombie_combat_cues()
		if _combat_audio.enabled:
			_combat_audio.update_listener(delta)
	if not _next_tool_slam.is_empty() \
			and player.render_presenter.display_clock + ContactSparks.CONTACT_TIME_EPSILON >= _next_tool_slam.time:
		var next := _next_tool_slam
		_next_tool_slam = {}
		if next.receiver_id == 0 or is_instance_id_valid(next.receiver_id):
			_start_tool_slam(next.wave, next.material, next.time, next.duration, next.receiver_id, next.radius)
	if _tool_slam_time >= 0.0 and _tool_slam_receiver_id != 0 and instance_from_id(_tool_slam_receiver_id) == null:
		_tool_slam_time = -1.0
		_tool_slam_pending = false
		_tool_slam_ring.hide()
	if _tool_slam_time >= 0.0:
		var display_time: float = player.render_presenter.display_clock
		var age := display_time - _tool_slam_time
		# Dust and the mark can already be visible at the same sampled frame.
		if absf(age) <= ContactSparks.CONTACT_TIME_EPSILON:
			age = 0.0
		if _tool_slam_pending and age >= 0.0:
			_tool_slam_pending = false
			# Preserve interpolation on normal frames. After a hitch, the
			# first visible wave should still expand from the impact point.
			var first_step := get_physics_process_delta_time()
			if age > first_step:
				age = first_step
				_tool_slam_time = display_time - age
		_tool_slam_ring.visible = _tool_slam_opacity > 0.0 and age >= 0.0 and age < _tool_slam_duration
		if age >= _tool_slam_duration:
			_tool_slam_time = -1.0
		elif age >= 0.0:
			var progress := age / _tool_slam_duration
			_tool_slam_material.set_shader_parameter(&"progress", progress)
			if _tool_slam_ring.visible and _lab_grass != null and _lab_grass.visible \
					and _tool_slam_material.get_shader_parameter(&"aerial"):
				if _grass_slam_needs_cover or not _lab_grass.has_bound_shockwave():
					var open_floor: bool = _tool_slam_receiver_id == 0 and $Zombies.has_only_lab_floor($Ground/Collision)
					_lab_grass.bind_shockwave(_tool_slam_ring.global_transform, _tool_slam_material,
						_tool_slam_radius, GROUND_SLAM_HEIGHT, open_floor)
					_grass_slam_needs_cover = false
				_lab_grass.present_shockwave(progress, camera)
	if _lab_grass != null and (_tool_slam_ring == null or not _tool_slam_ring.visible):
		_lab_grass.clear_shockwave()
	# Age the focus after hits are presented so glyphs avoid only the bars drawn this frame.
	var health_bars: HealthBars = $Zombies.health_bars
	if health_bars != null:
		health_bars.advance_focus(delta)
	# Publish glyphs even when this frame activated a previously idle batch.
	if _zombie_damage_numbers != null:
		_zombie_damage_numbers.present(delta, _player_damage_numbers)
	if not _player_overlays.is_empty():
		if _player_flash_pending:
			_player_flash_pending = false
		else:
			_player_flash_remaining = maxf(0.0, _player_flash_remaining - delta)
			if _player_flash_remaining <= 0.0:
				_clear_player_flash()
			else:
				var weight := smoothstep(0.0, PLAYER_HIT_FLASH_DURATION * 0.65, _player_flash_remaining)
				for mesh: MeshInstance3D in _player_overlays:
					mesh.set_instance_shader_parameter(&"player_hit_flash", weight)
	if _shake_duration > 0.0 or not _camera_shake_cues.is_empty():
		_present_camera_shake(delta)
	$Zombies.present_lab_zombie_poses()
	_present_contact_light(delta)

func _prepare_combat_resource(early_crowd := false) -> bool:
	var has_shader := _next_projectile_shader < PROJECTILE_SHADERS.size()
	var has_feedback_sample := not _pending_crowd_feedback_samples.is_empty()
	var has_idle_novelty := not _pending_idle_novelty.is_empty()
	var preparing_rocket := _equipped_weapon == Weapon.ROCKET_JUMPER and not _pending_rocket_samples.is_empty()
	if not preparing_rocket and not has_shader and not has_feedback_sample and (early_crowd or (_pending_crossbow_clips.is_empty()
		and _pending_melee_pipeline_samples.is_empty() and _pending_crossbow_mesh_loads.is_empty()
		and _pending_crossbow_action.is_empty() and _pending_gauntlet_clips.is_empty()
		and _pending_field_shaders.is_empty() and _field_preparation.is_empty() and not has_idle_novelty)):
		return false
	var now := Time.get_ticks_usec()
	var previous := _last_combat_preparation_frame_us
	_last_combat_preparation_frame_us = now
	if previous == 0:
		_slow_renderer_idle_us = 0
		return false
	var frame_rate := Engine.max_fps if Engine.max_fps > 0 else Engine.physics_ticks_per_second
	var elapsed := now - previous
	var slow_frame := elapsed > 1500000.0 / frame_rate
	if not player.has_ground_support():
		_slow_renderer_idle_us = 0
		return _prepare_air_attack_pipeline_sample() if not early_crowd and not slow_frame else false
	# Holding aim keeps combat_requested true. Prepare just the selected
	# launcher's draws before firing, without opening the asset import queue.
	if preparing_rocket and not slow_frame and not player.is_dead \
			and not _rifle.held \
			and not _rifle._pressed and not _rifle.rocket.is_physics_processing():
		var draw: Callable = _pending_rocket_samples.pop_front()
		if draw.get_object() == _rifle.rocket or _pending_melee_pipeline_samples.has(draw):
			_pending_melee_pipeline_samples.erase(draw)
			_pending_air_attack_pipeline_samples.erase(draw)
			_prepare_pipeline_sample(draw)
			return true
	if player.combat_requested or player.combo.active() or player.bow_busy():
		_slow_renderer_idle_us = 0
		return false
	var prepare_idle_novelty: bool = has_idle_novelty and not early_crowd \
		and player.active_clip == "Idle" and player._idle_wait >= NOVELTY_PREPARE_IDLE_SECONDS and not player.combo.held \
		and not player.is_dead and not $Zombies.has_retained_corpses() and _player_still_for_preparation()
	if slow_frame:
		# A slow device still needs to submit these renderer samples before
		# its first fight. Keep model and animation imports on fast frames.
		if early_crowd or (not has_shader and not has_feedback_sample
				and _pending_melee_pipeline_samples.is_empty() and not prepare_idle_novelty) \
				or player.is_dead or $Zombies.get_child_count() > 0:
			_slow_renderer_idle_us = 0
			return false
		if not _player_still_for_preparation():
			_slow_renderer_idle_us = 0
			return false
		# A single stall or focus change cannot earn a preparation slot.
		_slow_renderer_idle_us += mini(elapsed, SLOW_RENDERER_MAX_FRAME_CREDIT_US)
		if _slow_renderer_idle_us < SLOW_RENDERER_IDLE_INTERVAL_US:
			return false
	_slow_renderer_idle_us = 0
	# The model and clip imports are synchronous. Leave recovery frames to
	# ragdoll simulation and cleanup. Explicit equips still load on demand.
	var can_import_crossbow: bool = not early_crowd and not slow_frame and not $Zombies.has_retained_corpses()
	# Only small launcher shaders may use spare time in a live crowd.
	# Keep animation imports and larger Field shaders on the empty-arena path.
	if not early_crowd and not _pending_field_shaders.is_empty() and not player.is_dead \
			and _pending_field_shaders.back() in ROCKET_SHADERS and $Zombies.get_child_count() > 0 \
			and elapsed < 600000.0 / maxi(frame_rate, 60) and $HUD/Weapon.get_popup().visible \
			and not $Zombies.has_retained_corpses() and _player_still_for_preparation():
		var shader: Shader = _pending_field_shaders.pop_back()
		shader.get_rid()
		_last_combat_preparation_frame_us = 0
		return true
	var can_prepare_field: bool = not early_crowd and not slow_frame and not player.is_dead \
		and (not _pending_field_shaders.is_empty() or not _field_preparation.is_empty()) \
		and $Zombies.get_child_count() == 0 and _player_still_for_preparation()
	if can_prepare_field and ($HUD/Weapon.get_popup().visible or _equipped_weapon == Weapon.ROCKET_JUMPER):
		# A cold launcher skipped conventional gun effects. Use quiet slots
		# after its own draws to prepare the next switch before other imports.
		_prepare_field_resource()
	elif has_shader:
		# The preloaded resources submit their code on first RID access.
		PROJECTILE_SHADERS[_next_projectile_shader].get_rid()
		_next_projectile_shader += 1
	elif can_import_crossbow and not _pending_crossbow_clips.is_empty():
		player.prepare_crossbow_clip(_pending_crossbow_clips.pop_front())
	elif has_feedback_sample:
		_prepare_pipeline_sample(_pending_crowd_feedback_samples.pop_front())
	elif prepare_idle_novelty:
		_prepare_idle_novelty()
	elif not _pending_melee_pipeline_samples.is_empty():
		var sample: Callable = _pending_melee_pipeline_samples.pop_front()
		_pending_air_attack_pipeline_samples.erase(sample)
		_prepare_pipeline_sample(sample)
	elif can_import_crossbow and not _pending_crossbow_mesh_loads.is_empty():
		var mesh_name: StringName = _pending_crossbow_mesh_loads.keys().front()
		var import_mesh := _pending_crossbow_mesh_loads[mesh_name]
		_pending_crossbow_mesh_loads.erase(mesh_name)
		_prepared_crossbow_meshes[mesh_name] = import_mesh.call() as Mesh
	elif can_import_crossbow and not _pending_crossbow_action.is_empty():
		player.prepare_crossbow_clip(_pending_crossbow_action)
		_pending_crossbow_action.clear()
	elif not _pending_gauntlet_clips.is_empty() and not slow_frame and not player.is_dead \
			and $Zombies.get_child_count() == 0 and _player_still_for_preparation():
		player.prepare_gauntlet_clip(_pending_gauntlet_clips.pop_front())
	elif can_prepare_field:
		_prepare_field_resource()
	else:
		return false
	return true

func _prepare_field_resource() -> void:
	# One shared resource per quiet frame. Models and sounds stay on demand.
	if not _pending_field_shaders.is_empty():
		var shader: Shader = _pending_field_shaders.pop_front()
		shader.get_rid()
	else:
		var prepare: Callable = _field_preparation.pop_front()
		prepare.call()
	# Leave a normal presentation interval between cold shader builds.
	_last_combat_preparation_frame_us = 0

func _prepare_air_attack_pipeline_sample() -> bool:
	if _pending_air_attack_pipeline_samples.is_empty() or player.velocity.y >= 0.0 \
			or player.combo.phase != &"air_attack" or player.combo.air_landing_started:
		return false
	# The first scene draws also prepare body cover and landing dust.
	if not $CombatEffects.find_children("*PipelineSample", "Node3D", false, false).is_empty():
		return false
	var sample: Callable = _pending_air_attack_pipeline_samples.pop_front()
	_pending_melee_pipeline_samples.erase(sample)
	# The gameplay camera follows the last support height during a fall.
	_prepare_pipeline_sample(sample, _camera_support_height)
	return true

func _player_still_for_preparation() -> bool:
	var movement: Vector2 = player.requested_direction if player.scripted_input else \
		Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var jumping: bool = player.requested_jump if player.scripted_input else Input.is_action_pressed("jump")
	var velocity_xz := Vector2(player.velocity.x, player.velocity.z)
	return movement.is_zero_approx() and not jumping and velocity_xz.is_zero_approx()

func _setup_movement_audio() -> void:
	var configured_manifest := OS.get_environment("MD2_OVERWORLD_BUNDLE")
	var bundle := PrivateOverworldBundle.new()
	bundle.rebase_extracted_audio = true
	# The pinned Lab bank has the same default samples and mix. Read the
	# larger ambience manifest first only when it was explicitly configured.
	var uses_manifest := not configured_manifest.is_empty() and bundle.read_audio(configured_manifest, "grass")
	if not uses_manifest and not _use_local_movement_bank(bundle):
		return
	_movement_audio = _prepare_movement_audio(bundle)
	if _movement_audio.groups.grass.is_empty():
		var fallback := PrivateOverworldBundle.new()
		fallback.rebase_extracted_audio = true
		var has_fallback := false
		if uses_manifest:
			has_fallback = _use_local_movement_bank(fallback)
		elif configured_manifest.is_empty():
			var manifest := WeaponSource.research_root().path_join("godot_lab/overworld_fidelity_v001/bundle.private.json")
			has_fallback = fallback.read_audio(manifest, "grass")
		if has_fallback:
			var alternative := _prepare_movement_audio(fallback)
			if alternative.groups.grass.is_empty():
				alternative.free()
			else:
				_movement_audio.free()
				_movement_audio = alternative
	_movement_audio.name = "MovementAudio"
	add_child(_movement_audio)

func _prepare_movement_audio(bundle: PrivateOverworldBundle) -> MovementAudio:
	var source_root := WeaponSource.research_root().simplify_path().replace("\\", "/").trim_suffix("/")
	var landing_fallback: PrivateOverworldBundle
	# A relocated ambience bundle may contain steps without the Jump bank.
	if bundle.root != source_root:
		landing_fallback = PrivateOverworldBundle.new()
		landing_fallback.root = source_root
	var movement := MovementAudio.new()
	movement.setup(player, null, bundle, _player_foot_contact_at, landing_fallback)
	movement.landing_contact = _floor_landing_contact_at
	movement.protect_landing_voice = true
	movement.allow_footstep_as_landing = false
	for voice: AudioStreamPlayer3D in movement.step_voices:
		voice.bus = _lab_audio_mix.bus_name(LabAudioMix.Layer.SURFACE)
		# Quieter voices already lose highs through 3D attenuation. Retain
		# some surface texture without filtering the bag or heavy impacts.
		voice.attenuation_filter_db = -20.0
	return movement

func _use_local_movement_bank(bundle: PrivateOverworldBundle, surface := "grass") -> bool:
	bundle.root = WeaponSource.research_root().simplify_path().replace("\\", "/").trim_suffix("/")
	var directory := bundle.root.path_join(STEP_DIRECTORY)
	if not bundle.permitted(directory):
		return false
	var bank: Array = FLOOR_STEP_BANKS[surface]
	var samples: Array[Dictionary] = []
	for i in bank[1].size():
		var name: String = bank[0] % (i + 1)
		var sample: Array = bank[1][i]
		samples.append({
			"name": name, "path": directory.path_join(name + ".ogg"),
			"sha256": sample[0], "seconds": sample[1],
		})
	bundle.data = {
		"audio": {surface: samples},
		"audio_config": {"footstep_radius_m": 70.0, "footsteps_db": -8.0, "landing_db": -5.0},
		"audio_scope": "Checksum-pinned MechanicLab surface media. Native Wwise routing and mix unverified.",
	}
	bundle.error = ""
	return true

func _player_foot_contact_at(sole: Vector3) -> Dictionary:
	# Audio, dust and wind receive the same planted-foot event in the same tick.
	var tick := Engine.get_physics_frames()
	if tick != _foot_contact_tick or sole != _foot_contact_sole:
		_foot_contact_tick = tick
		_foot_contact_sole = sole
		# Wall slides can move the capsule sideways without an advancing step.
		_foot_contact = _floor_step_contact_at(sole, player) if player.accepts_step_during_wall_contact() else {}
	return _foot_contact

func _floor_step_contact_at(sole: Vector3, actor: CharacterBody3D) -> Dictionary:
	var ground := _floor_contact_at(sole, true, _step_ray)
	if not ground.is_empty() and actor != null:
		# A snapped capsule can stay on a slope with no recorded floor slide.
		# Probe when the sole ray lands at a different height from the capsule.
		var verify_snap: bool = actor.is_on_floor() and absf(actor.global_position.y - ground.position.y) > actor.safe_margin * 2.0
		# A confirmed sole hit on the only level body cannot disagree with
		# a slide receiver. Keep the ray for arena edges and airborne feet.
		if actor is LabZombie and not verify_snap and not ground.has("receiver") \
				and $Zombies.has_only_lab_floor($Ground/Collision):
			return ground
		var support := _actor_floor_support(actor, sole, verify_snap)
		var supported_by_receiver: bool = not support.is_empty() and support.body == ground.get("receiver", $Ground)
		if not supported_by_receiver and (verify_snap or not support.is_empty()):
			return {}
	return ground

func _floor_contact_at(sole: Vector3, include_stone := false, ray: PhysicsRayQueryParameters3D = _sole_ray) -> Dictionary:
	ray.from = sole + Vector3.UP * 0.08
	ray.to = sole - Vector3.UP * 0.30
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or (not include_stone and hit.collider != $Ground) or hit.normal.y < cos(player.floor_max_angle):
		return {}
	return _ground_surface_contact(hit.collider, hit.position, hit.normal)

func _ground_surface_contact(body: CollisionObject3D, point: Vector3, normal: Vector3) -> Dictionary:
	if body == $Ground:
		return {"position": point, "normal": normal, "surface": _floor_surface}
	# Arena walls use the Lab's verified stone tiles. Unclassified colliders
	# can support the actor without supplying combat surface effects.
	if body != null and body.get_parent() == $ArenaFixtures:
		return {"position": point, "normal": normal, "surface": "stone", "receiver": body}
	return {}

func _on_corpse_impact(point: Vector3, receiver: CollisionObject3D, impulse: float) -> void:
	var support := _ground_surface_contact(receiver, point, Vector3.UP)
	if not support.is_empty():
		_combat_audio.queue_corpse_impact(point, support.surface, impulse)

func _floor_landing_contact_at(point: Vector3) -> Dictionary:
	var tick := Engine.get_physics_frames()
	if tick != _landing_contact_tick or point != _landing_contact_point:
		_landing_contact_tick = tick
		_landing_contact_point = point
		var support := _player_landing_support(point)
		if support.is_empty():
			_landing_contact = _floor_contact_at(point, true)
		else:
			_landing_contact = _ground_surface_contact(support.body, support.position, support.normal)
	return _landing_contact

func _player_landing_support(point: Vector3) -> Dictionary:
	var support := _actor_floor_support(player, point)
	if support.is_empty() or support.normal == Vector3.UP:
		return support
	# The capsule can graze a block rim even when the strike points onto
	# its flat top. Project cues along that face, not the separation normal.
	var body: CollisionObject3D = support.body
	if body == $Ground or body.get_parent() == $ArenaFixtures:
		var floor := body.get_node_or_null("Collision") as CollisionShape3D
		var box := floor.shape as BoxShape3D if floor != null else null
		if box != null and is_equal_approx(floor.to_local(support.position).y, box.size.y * 0.5):
			var face := floor.global_basis.y.normalized()
			if face.y >= cos(player.floor_max_angle):
				support.normal = face
	return support

func _actor_floor_support(actor: CharacterBody3D, point: Vector3, verify_snap := false) -> Dictionary:
	# A sole outside a ledge can raycast to the stage below. Prefer the
	# actual floor contact from this move_and_slide, including other bodies.
	var min_normal_y := cos(actor.floor_max_angle)
	var closest := INF
	var nearest := Vector3.ZERO
	var nearest_normal := Vector3.UP
	var floor_body: CollisionObject3D
	var slide_count := actor.get_slide_collision_count()
	for i in slide_count + int(verify_snap):
		var collision: KinematicCollision3D
		if i < slide_count:
			collision = actor.get_slide_collision(i)
		else:
			var snap := -actor.up_direction * maxf(actor.floor_snap_length, actor.safe_margin)
			if floor_body != null or not actor.test_move(actor.global_transform, snap,
					_floor_snap_contact, actor.safe_margin, true, 4):
				break
			collision = _floor_snap_contact
		for index in collision.get_collision_count():
			var normal := collision.get_normal(index)
			if normal.y < min_normal_y:
				continue
			var collider := collision.get_collider(index) as CollisionObject3D
			if collider == null or (collider.collision_layer & 1) == 0:
				continue
			var position := collision.get_position(index)
			var distance := position.distance_squared_to(point)
			if distance < closest:
				closest = distance
				nearest = position
				nearest_normal = normal
				floor_body = collider
	return {"position": nearest, "normal": nearest_normal, "body": floor_body} if floor_body != null else {}

func _on_zombie_step(sole: Vector3, actor: CharacterBody3D = null) -> void:
	if _zombie_step_dust == null and not _combat_audio.enabled:
		return
	# Snapshot the support now, before later physics ticks move the actor.
	var support := _floor_step_contact_at(sole, actor)
	if support.is_empty():
		return
	if _zombie_step_dust != null:
		_zombie_step_dust.burst(support.position, support.surface)
	_combat_audio.queue_zombie_step(support.position, support.surface, actor is LabZombie and actor.is_mossy)

func _heavy_debris_delay() -> float:
	if _equipped_weapon == Weapon.SABRE:
		return SABRE_LANDING_DEBRIS_DELAY
	# The Axe uses the blade contact. Other tools with ground cues
	# dispatch their debris independently of the physical touchdown.
	if _equipped_weapon == Weapon.AXE or player.clips.get("AirAttack", {}).has("ground_effects"):
		return -1.0
	return 0.0

func _on_attack_accepted_timed(index: int, clip: String, serial: int, at: float) -> void:
	if not _combat_audio.enabled:
		return
	# Accepted attacks already have a substep timestamp. The Lab's pose and
	# simulation clocks start together and advance by the same substeps.
	var point: Vector3 = player.global_position + Vector3.UP
	if MELEE_AUDIO_NAMES.has(_equipped_weapon):
		var airborne := clip == "AirAttack"
		if airborne and player.clips.AirAttack.has("flight_audio_time"):
			return
		if not airborne and player.combo.native_enabled and player.combo.native_windows[index].has("swing_audio_time"):
			# A notify at zero belongs to the accepted attack, before the clip advances.
			if player.combo.native_windows[index].swing_audio_time <= 0.0:
				_on_tool_swing_audio_cue(index, false, at)
			return
		_queue_attack_audio(_combat_audio.tool_swung.bind(MELEE_AUDIO_NAMES[_equipped_weapon], point, index, airborne),
			at)
	elif _equipped_weapon == Weapon.GAUNTLETS:
		_queue_attack_audio(_combat_audio.gauntlet_swung.bind(point, index, clip == "AirAttack"), at)
	elif clip != "AirAttack" or _equipped_weapon != Weapon.SABRE:
		player.reference_audio.trigger_attack(index, clip, serial, at)

func _queue_reference_swing(stream: AudioStream, event_time: float) -> void:
	# The source scheduler checks the attack in physics. Translate the accepted
	# sample time into the pose timeline before committing it to presentation.
	var sample_time: float = player.effects.clock + event_time - player.simulation_clock
	_queue_attack_audio(player.reference_audio.play_sample.bind(stream), sample_time)

func _on_tool_swing_audio_cue(index: int, airborne: bool, sample_time: float) -> void:
	if not _combat_audio.enabled:
		return
	var play := _combat_audio.tool_swung.bind(MELEE_AUDIO_NAMES[_equipped_weapon],
		player.global_position + Vector3.UP, index, airborne)
	_queue_attack_audio(play, sample_time)

func _queue_attack_audio(play: Callable, sample_time: float) -> void:
	# Distinct callbacks can arrive out of timestamp order within one physics tick.
	var slot := _pending_attack_audio.size()
	while slot > 0 and _pending_attack_audio[slot - 1].time > sample_time:
		slot -= 1
	_pending_attack_audio.insert(slot, {"play": play, "time": sample_time})

func _landing_sample_time(clip_time: float) -> float:
	var at: float = player.effects.clock + (clip_time - player.combo.time) / player.combo.playback_rate()
	# A sectioned landing holds its first pose for this tick.
	if player.combo.has_air_sections():
		at += get_physics_process_delta_time()
	return at

func _on_tool_landing_accent_cue(serial: int, sample_time: float) -> void:
	if not _combat_audio.enabled or _tool_touchdown.get("serial") != serial:
		return
	var contact: Dictionary = _tool_touchdown.surface_contact
	if _equipped_weapon == Weapon.CLEAVER:
		# Use the verified player landing family for the unresolved HJA media.
		if _movement_audio != null and not contact.is_empty():
			_queue_attack_audio(_movement_audio.play_landing_at.bind(contact.position, contact.surface), sample_time)
		return
	var point: Vector3 = contact.get("position", _tool_touchdown.origin)
	_queue_attack_audio(_combat_audio.tool_landing_accent.bind(MELEE_AUDIO_NAMES[_equipped_weapon], point), sample_time)

func _on_tool_recovery_landing_cue(serial: int, sample_time: float) -> void:
	if not _combat_audio.enabled or _movement_audio == null or _tool_touchdown.get("serial") != serial:
		return
	var contact := _floor_landing_contact_at(player.global_position)
	if not contact.is_empty():
		_queue_attack_audio(_movement_audio.play_landing_at.bind(contact.position, contact.surface), sample_time)

func _cancel_slam_audio() -> void:
	_slam_audio_frame = -1
	_slam_swing_frame = -1

func _set_combat_audio(enabled: bool) -> void:
	if _combat_audio == null:
		return
	if enabled and not _combat_audio.enabled:
		for tool: StringName in MELEE_HIT_FALLBACKS:
			_combat_audio.register_tool_hit_fallback(tool, MELEE_HIT_FALLBACKS[tool])
	elif not enabled:
		_cancel_slam_audio()
		_pending_ground_surface_audio.clear()
		_slam_burst_audio = Callable()
		_pending_attack_audio.clear()
		_impact_audio_generation += 1
	if player.reference_audio != null:
		player.reference_audio.enabled = enabled
	if _movement_audio != null:
		_movement_audio.footsteps_enabled = enabled
		if not enabled:
			_movement_audio.reset_contacts()
	var melee_tool: StringName = MELEE_AUDIO_NAMES.get(_equipped_weapon, &"")
	var preview: StringName = _rifle.preview_sound() if _guns.has(_equipped_weapon) else WEAPON_AUDIO_PREVIEWS.get(_equipped_weapon, &"")
	_combat_audio.set_enabled(enabled, player.global_position + Vector3.UP, melee_tool, preview)
	$Zombies.corpse_impact_audio_enabled = _combat_audio.enabled

func _on_sabre_contact(point: Vector3, direction: Vector3, clip: String, index: int, serial: int, _lethal: bool) -> void:
	if clip == Rifle.CLIP:
		_show_contact_fx(point, direction, clip, serial)
		return
	if _grounded_impact_clock >= 0.0:
		player.confirm_ground_melee_contact(serial)
	var tool_hit: StringName = MELEE_AUDIO_NAMES.get(_equipped_weapon, &"") if clip != Bow.ACTION and clip != CrossPollinator.SHOT else &""
	if not _projectile_contact.is_empty():
		return
	if _grounded_impact_clock >= 0.0 or clip == "AirAttack":
		# Keep the weapon family that produced the hit through a delayed display or switch.
		var weapon_audio := _combat_audio.take_weapon_contact_group(serial, clip, tool_hit)
		_pending_melee_contact_fx.append({"point": point, "direction": direction, "clip": clip, "serial": serial,
			"index": index, "sample_time": _grounded_impact_clock, "weapon_audio": weapon_audio})
		return
	_combat_audio.weapon_contact(point, serial, clip, tool_hit)
	_show_contact_fx(point, direction, clip, serial)

func _on_melee_contact_visual(zombie: CharacterBody3D, point: Vector3, serial: int, visual: Dictionary) -> void:
	visual.zombie = zombie
	visual.serial = serial
	if not _projectile_contact.is_empty():
		_projectile_contact.feedback = visual
		return
	if _combat_audio.enabled:
		visual.audio_generation = _impact_audio_generation
		visual.audio_point = point
		visual.audio_baby = zombie.is_baby
		visual.audio_mossy = zombie.is_mossy
	var pose_ready := _combat_pose_frame == Engine.get_physics_frames()
	if not _pending_melee_contact_fx.is_empty():
		var contact: Dictionary = _pending_melee_contact_fx.back()
		if contact.serial == serial and contact.point == point:
			contact.feedback = visual
			if _grounded_impact_clock >= 0.0 and (player.effects.blade_trail_enabled or player.gauntlets_equipped):
				contact.capsule = zombie.contact_capsule_dimensions()
			elif contact.clip == "AirAttack" and player.effects.blade_trail_enabled:
				# Preserve the damage probe as a separate anchor from the body capsule.
				contact.spark_center = zombie.combat_center()
				contact.capsule = zombie.contact_capsule_dimensions()
			if pose_ready:
				_pending_melee_contact_fx.pop_back()
				_publish_melee_contact(contact, player.effects.clock, _blade_contact_points(contact.sample_time))
			return
	if pose_ready:
		visual.time = player.effects.clock
		_pending_melee_feedback.append(visual)
	else:
		_combat_audio.zombie_reaction(point, visual.remaining <= 0, zombie.is_baby, zombie.is_mossy)

func _contact_spark_view_rank(point: Vector3) -> ContactSparks.ContactView:
	var view := camera.get_viewport().get_visible_rect()
	var span := view.size.y if camera.keep_aspect == Camera3D.KEEP_HEIGHT else view.size.x
	var padding := span * CONTACT_SPARK_VIEW_PADDING / camera.size
	var screen := camera.unproject_position(point)
	if camera.is_position_behind(point) or not view.grow(padding).has_point(screen):
		return ContactSparks.ContactView.OUT_OF_FRAME
	if not view.has_point(screen):
		return ContactSparks.ContactView.FRAME_EDGE
	return ContactSparks.ContactView.IN_FRAME

func _show_contact_fx(point: Vector3, direction: Vector3, clip: String, serial: int, sample_time := -1.0,
		capsule := Vector2.ZERO, weapon_points := PackedVector3Array(), punch_axis := Vector3.ZERO,
		splash := false, spark_priority_distance_squared := -1.0, sparse_splash := false,
		impact_anchor := Vector3.INF) -> void:
	var aerial_splash := splash and clip == "AirAttack" and impact_anchor.is_finite()
	var has_surface := capsule.x > 0.0 and not weapon_points.is_empty() and not aerial_splash
	var punch := not punch_axis.is_zero_approx()
	var blade_surface := has_surface and not punch
	var blade_splash := blade_surface and clip != "AirAttack" and splash
	var has_arrow_sparks := clip == CrossPollinator.SHOT and _crossbow != null and _crossbow.impact_sparks != null
	has_arrow_sparks = has_arrow_sparks or (clip == Bow.ACTION and _bow != null and _bow.impact_sparks != null)
	var has_contact_sparks := not has_arrow_sparks and _contact_sparks != null
	var use_contact_sparks := has_contact_sparks and _hit_sparks_enabled
	var light_contact := _light_serial != serial and (clip != "AirAttack" or _equipped_weapon != Weapon.SABRE)
	# Area hits keep their own anchor even when the blade never visits the target.
	var effect_point := impact_anchor if aerial_splash else point
	var rank_by_view := use_contact_sparks and (clip == "AirAttack" or has_surface) \
		and camera.size < CLOSE_CAMERA_FRAMING_SIZE and camera.projection == Camera3D.PROJECTION_ORTHOGONAL
	# At close zoom, rank melee by the actual emitting surface. A capsule
	# centre can be outside while the blade or fist hits its visible side.
	# Keep point-only ground effects and projectile impacts distance-ranked.
	if has_surface and (punch or rank_by_view):
		var view_axis := Vector3.ZERO if punch else camera.global_basis.z
		effect_point = ContactSparks.contact_surface_point(point, capsule, weapon_points, direction, view_axis)
	var spark_index := -1
	var priority_distance := spark_priority_distance_squared
	var spark_view_rank := ContactSparks.ContactView.IN_FRAME
	if use_contact_sparks:
		# Dive attacks supply their own distance to the damage centre.
		if priority_distance < 0.0:
			var priority_point := effect_point if punch else point
			priority_distance = priority_point.distance_squared_to(player.global_position + Vector3.UP)
		if rank_by_view:
			spark_view_rank = _contact_spark_view_rank(effect_point)
		spark_index = _contact_sparks.contact_queue_index(priority_distance, splash, spark_view_rank)
	var accepted := spark_index >= 0
	if has_surface and not punch and not rank_by_view and (accepted or light_contact):
		effect_point = ContactSparks.contact_surface_point(point, capsule, weapon_points, direction,
			camera.global_basis.z)
	if has_contact_sparks and (accepted or light_contact):
		if accepted or has_surface:
			_sample_spark_walls(effect_point)
		var sweep_axis := Vector3.ZERO
		var splash_normal := Vector3.ZERO
		var correct_seed := aerial_splash or (has_surface and (punch or not splash))
		var seed_capsule := capsule if accepted and correct_seed else Vector2.ZERO
		if accepted and has_surface and not splash and clip != "AirAttack" and weapon_points.size() == 2 \
				and serial == _previous_blade_serial:
			sweep_axis = _blade_sweep_direction(weapon_points, effect_point)
		if accepted and blade_splash:
			var axis := Vector3.UP * capsule.y
			var closest := Geometry3D.get_closest_point_to_segment(effect_point, point - axis, point + axis)
			splash_normal = (effect_point - closest).normalized()
		if has_surface and _contact_sparks.has_wall_cover():
			# Keep the spark and flash on the first surface in front of the capsule.
			_spark_origin_probe.from = point
			_spark_origin_probe.to = effect_point
			var blocker := get_world_3d().direct_space_state.intersect_ray(_spark_origin_probe)
			if not blocker.is_empty():
				effect_point = blocker.position + Vector3(blocker.normal) * 0.006
				splash_normal = Vector3.ZERO
				seed_capsule = Vector2.ZERO
		if accepted:
			var near_feet := clip == "AirAttack" and has_surface and not punch \
				and effect_point.y - (point.y - capsule.y - capsule.x) <= 0.10
			var sabre_direct := _equipped_weapon == Weapon.SABRE and clip != "AirAttack" \
				and not splash and has_surface and weapon_points.size() == 2
			# The two longest grounded Sabre streaks retain more speed in the reference recording.
			var travel_damping := 0.30 if sabre_direct else ContactSparks.DEFAULT_TRAVEL_DAMPING
			_contact_sparks.queue_contact(effect_point, direction, priority_distance, sample_time, punch_axis,
				near_feet, splash, sweep_axis, travel_damping, spark_index, splash_normal, blade_splash and sparse_splash,
				point, seed_capsule, spark_view_rank)
	elif _hit_sparks_enabled and not has_arrow_sparks and _contact_sparks == null:
		player.effects.contact(effect_point if punch or aerial_splash else point, direction, sample_time >= 0.0)
	var finisher := clip in ["Attack3", "NativeFinisher", "NativeCurvedAttack3", "NativeGauntletAttack3",
		"NativeCleaverAttack3", "NativeAxeAttack3"]
	if light_contact:
		_start_contact_light(effect_point, serial, 2.3 if finisher else 1.8, sample_time)
	# These finishers share the source radii and non-oriented shake.
	# Approximate StartMatineeCameraShakeAtPawn using the capsule center.
	if not finisher or _shake_serial == serial or _player_body == null:
		return
	var distance := _player_body.global_position.distance_to(point)
	var falloff := 1.0 - clampf(inverse_lerp(FINISHER_SHAKE_INNER_RADIUS, FINISHER_SHAKE_OUTER_RADIUS, distance), 0.0, 1.0)
	if falloff <= 0.0:
		return
	_shake_serial = serial
	var small_mild := clip != "NativeGauntletAttack3"
	var strength := FINISHER_SHAKE_HEIGHT_FRACTION if small_mild else GAUNTLET_FINISHER_SHAKE_HEIGHT_FRACTION
	_start_camera_shake(strength * falloff, sample_time, small_mild)

func _start_camera_shake(strength: float, sample_time := -1.0, small_mild := false) -> void:
	if _shake_duration > 0.0 or not _camera_shake_cues.is_empty():
		_camera_shake_cues.append({"strength": strength, "time": sample_time, "small_mild": small_mild})
	else:
		_set_camera_shake(strength, sample_time, small_mild)

func _set_camera_shake(strength: float, sample_time: float, small_mild: bool) -> void:
	_shake_strength = strength
	_shake_age = 0.0
	_shake_phase_delay = 0.0
	_shake_small_mild = small_mild
	_shake_duration = SMALL_MILD_SHAKE_DURATION if small_mild else HEAVY_SHAKE_DURATION
	_shake_pending = true
	_shake_sample_time = sample_time

func _present_camera_shake(delta: float) -> void:
	var display_time: float = player.render_presenter.display_clock
	if not _camera_shake_cues.is_empty():
		var ready: Dictionary = {}
		for index in range(_camera_shake_cues.size() - 1, -1, -1):
			var cue := _camera_shake_cues[index]
			if cue.time > display_time:
				continue
			# Present the most recently requested ready cue when several share a frame.
			if ready.is_empty():
				ready = cue
			_camera_shake_cues.remove_at(index)
		if not ready.is_empty():
			if _shake_pending and _shake_sample_time > display_time:
				_camera_shake_cues.push_front({
					"strength": _shake_strength, "time": _shake_sample_time, "small_mild": _shake_small_mild,
				})
			_set_camera_shake(ready.strength, ready.time, ready.small_mild)

	if _shake_duration > 0.0:
		# Start the pulse at its full kick on the first eligible display frame.
		var previous_age := maxf(_shake_age, 0.0)
		if _shake_sample_time >= 0.0:
			_shake_age = minf(display_time - _shake_sample_time, _shake_duration)
			if _shake_pending and _shake_age >= 0.0:
				_shake_sample_time = display_time
				_shake_age = 0.0
				_shake_pending = false
		elif _shake_pending:
			_shake_pending = false
		else:
			_shake_age = minf(_shake_age + delta, _shake_duration)
		var decay := 1.0 - _shake_age / _shake_duration
		var frequency := SMALL_MILD_SHAKE_HZ if _shake_small_mild else HEAVY_SHAKE_HZ
		var envelope := decay if _shake_small_mild else decay * decay
		if not _shake_small_mild:
			# An entire cycle between draws looks like a sideways shove.
			# Limit the phase step while fading on the original display clock.
			var cycles := (_shake_age - previous_age) * frequency
			if cycles > 0.500001:
				_shake_phase_delay += cycles - 0.5
		var angle := TAU * frequency * _shake_age - TAU * _shake_phase_delay
		var pulse := cos(angle) * envelope if _shake_age >= 0.0 else 0.0
		camera.h_offset = camera.size * _shake_strength * pulse * _shake_intensity
		if _shake_age >= _shake_duration:
			_shake_duration = 0.0

func _clear_camera_shake() -> void:
	_shake_serial = -1
	_camera_shake_cues.clear()
	_shake_duration = 0.0
	_shake_small_mild = false
	_shake_pending = false
	_shake_sample_time = -1.0
	camera.h_offset = 0.0
	camera.v_offset = 0.0

func _landing_floor_height(point: Vector3) -> float:
	var min_normal_y := cos(player.floor_max_angle)
	var probe := Vector3.UP * 0.08
	var ray := PhysicsRayQueryParameters3D.create(point + probe, point - probe, player.collision_mask, [player.get_rid()])
	var support := get_world_3d().direct_space_state.intersect_ray(ray)
	if not support.is_empty() and support.normal.y >= min_normal_y:
		return support.position.y

	# The capsule can land on the edge with its centre beyond the floor.
	# Reuse the upward contact reported by the same move_and_slide call.
	var height := point.y
	for i in player.get_slide_collision_count():
		var collision := player.get_slide_collision(i)
		for index in collision.get_collision_count():
			var normal_y := collision.get_normal(index).y
			if normal_y < min_normal_y:
				continue
			var collider := collision.get_collider(index) as CollisionObject3D
			if collider == null or (collider.collision_layer & 1) == 0:
				continue
			height = collision.get_position(index).y
			min_normal_y = normal_y
	return height

func _on_heavy_jump_landed(point: Vector3, facing: Vector3, serial: int, fall_height: float) -> void:
	if _equipped_weapon in [Weapon.GAUNTLETS, Weapon.BASIC_GAUNTLETS]:
		player.begin_gauntlet_landing()
	elif TOOL_TYPES.has(_equipped_weapon):
		player.begin_tool_landing()
	var debris_delay := _heavy_debris_delay()
	if _equipped_weapon == Weapon.SABRE or player.clips.get("AirAttack", {}).has("ground_effects"):
		_tool_touchdown = {"origin": point, "forward": facing.slide(Vector3.UP).normalized(),
			"surface_contact": _floor_landing_contact_at(point), "serial": serial}
	# Evaluate the height tiers against the support rather than the capsule origin.
	var floor_height := _landing_floor_height(point)
	fall_height = maxf(0.0, fall_height + point.y - floor_height)
	var burst_reach: float = $Zombies.air_centre_offset()
	match _equipped_weapon:
		Weapon.SABRE:
			burst_reach = SABRE_LANDING_BURST_REACH
		Weapon.CLEAVER:
			burst_reach = CLEAVER_LANDING_BURST_REACH
	# Tools can contact several frames later, when this touchdown's slide
	# contacts may already be gone.
	var burst := _landing_impact_anchor(point, facing, floor_height, burst_reach)
	_slam_burst_point = burst.position
	_slam_burst_normal = burst.normal
	_slam_burst_serial = serial
	_slam_burst_receiver_id = burst.receiver_id
	# Queue the primary impact once on contact. Re-jumping may skip the
	# animation notify. Body and recovery sounds still follow their poses.
	if _combat_audio.enabled and MELEE_AUDIO_NAMES.has(_equipped_weapon):
		var landing_time: float = player.clips.get("AirAttack", {}).get("landing_audio_time", 0.0)
		if landing_time > 0.0:
			var tool: StringName = MELEE_AUDIO_NAMES[_equipped_weapon]
			_queue_attack_audio(_combat_audio.tool_landed.bind(tool, burst.position), _landing_sample_time(landing_time))
	# Contact commits every ground layer, even if the next jump interrupts
	# the clip. Keep each authored time, including distinct puffs in one hit.
	var authored_wave := false
	if _tool_touchdown.get("serial") == serial:
		for cue: Dictionary in player.air_ground_effect_cues():
			authored_wave = authored_wave or cue.effect == MeleeTools.GroundEffect.SHOCKWAVE
			_schedule_tool_ground_cue(cue, serial, _landing_sample_time(cue.time), true)
	# Axe, Sword and Gauntlets place the wave with their existing ground impact.
	if not authored_wave and _tool_slam_opacity > 0.0 and _equipped_weapon not in [Weapon.AXE, Weapon.SWORD] and not player.gauntlets_equipped:
		var support := _floor_landing_contact_at(point)
		if not support.is_empty():
			var contact_time: float = player.effects.clock + get_physics_process_delta_time()
			_show_tool_slam_ring(support.position, support.surface, contact_time, support.normal,
				support.get("receiver"), false, true)
	$Zombies.land_sabre(point, facing, serial, fall_height)
	if player.gauntlets_equipped:
		var support := _floor_landing_contact_at(point)
		if not support.is_empty():
			_show_gauntlet_ground_impact(support.position, facing, support.surface, support.normal, support.get("receiver"))
		return
	if not _combat_audio.enabled or debris_delay < 0.0:
		return
	if _equipped_weapon == Weapon.SABRE:
		_slam_swing_serial = serial
		_slam_swing_frame = Engine.get_physics_frames() + ceili(SABRE_LANDING_SWING_DELAY * Engine.physics_ticks_per_second)
	var sword_impact := _equipped_weapon == Weapon.SWORD
	var contact := _floor_landing_contact_at(point)
	if contact.is_empty() and sword_impact:
		# The blade still hits a solid support with no classified debris surface.
		var support := _actor_floor_support(player, point, true)
		if not support.is_empty():
			contact = {"position": support.position, "surface": ""}
	if contact.is_empty():
		return
	var delay_ticks := ceili(debris_delay * Engine.physics_ticks_per_second)
	if delay_ticks > 0:
		_slam_audio_point = contact.position
		_slam_audio_surface = contact.surface
		_slam_audio_frame = Engine.get_physics_frames() + delay_ticks
	else:
		var cue := {"tick": Engine.get_physics_frames(), "point": contact.position, "surface": contact.surface}
		if sword_impact:
			# The surface layer stays with the debris at the feet.
			cue.sword_point = burst.position if not contact.surface.is_empty() else contact.position
		_pending_ground_surface_audio.append(cue)

func _show_gauntlet_ground_impact(touchdown: Vector3, facing: Vector3, surface: String, normal := Vector3.UP,
		receiver: StaticBody3D = null) -> void:
	# The source debris notify owns the crack and the surface sound as well.
	var support := {"position": touchdown, "normal": normal, "surface": surface}
	if receiver != null:
		support.receiver = receiver
	var debris_contact := _tool_ground_contact(Vector2(0.0, MovementDust.GAUNTLET_DEBRIS_FORWARD), facing, touchdown, support)
	debris_contact = _try_stamp_ground_impact(debris_contact, touchdown)
	if debris_contact.is_empty():
		debris_contact = support
		_try_stamp_ground_impact(support, touchdown)
	var anchor: Vector3 = debris_contact.position
	if _tool_slam_opacity > 0.0:
		var sample_time: float = player.effects.clock + get_physics_process_delta_time()
		_show_tool_slam_ring(anchor, debris_contact.surface, sample_time, debris_contact.normal,
			debris_contact.get("receiver"), false, true)
	if _movement_dust != null:
		var puff_contact := _tool_ground_contact(Vector2(0.0, MovementDust.GAUNTLET_IMPACT_DUST_FORWARD), facing, touchdown, support)
		var puff: Vector3 = puff_contact.get("position", touchdown)
		_movement_dust.emit_gauntlet_impact(anchor, puff, debris_contact.surface, _combat_puff_cover(puff), _combat_debris_cover(anchor))
	if _combat_audio.enabled:
		_pending_ground_surface_audio.append({"tick": Engine.get_physics_frames(), "point": anchor, "surface": debris_contact.surface})

func _try_stamp_ground_impact(contact: Dictionary, supported_origin: Vector3, elapsed_ticks := 0.0) -> Dictionary:
	if contact.is_empty() or _gauntlet_impact_marks == null:
		return contact
	var receiver := contact.get("receiver") as StaticBody3D
	var receiver_mesh: MeshInstance3D
	if receiver != null:
		receiver_mesh = receiver.get_node("Mesh") as MeshInstance3D
	var point: Vector3 = contact.position
	if _gauntlet_impact_marks.stamp(point, contact.surface, elapsed_ticks, receiver_mesh):
		return contact
	if point == supported_origin:
		return {}
	# Keep the shared cue near the strike and on the same supported surface.
	var clear_point := _gauntlet_impact_marks.clear_position_along(supported_origin, point, receiver_mesh)
	if clear_point == point:
		return {}
	var candidate := _floor_contact_at(clear_point, receiver != null)
	if candidate.is_empty() or candidate.get("receiver") != receiver \
			or absf(Vector3(contact.normal).dot(candidate.position - point)) > 0.06:
		return {}
	if _gauntlet_impact_marks.stamp(candidate.position, candidate.surface, elapsed_ticks, receiver_mesh):
		return candidate
	return {}

func _landing_impact_anchor(point: Vector3, facing: Vector3, floor_height: float, reach: float) -> Dictionary:
	var origin := Vector3(point.x, floor_height, point.z)
	var support := _player_landing_support(point)
	var normal: Vector3 = support.get("normal", Vector3.UP)
	if normal != Vector3.UP:
		origin.y -= normal.dot(origin - Vector3(support.position)) / normal.y
	var forward := facing.slide(Vector3.UP).normalized()
	# Preserve the strike's horizontal reach while following the support plane.
	var along_surface := forward - Vector3.UP * (normal.dot(forward) / normal.y)
	var probe := Vector3.UP * 0.12
	var space := get_world_3d().direct_space_state
	var distance := reach
	var ray := PhysicsRayQueryParameters3D.create(origin + probe, origin - probe, 1, [player.get_rid()])
	if distance > 0.0 and not forward.is_zero_approx():
		ray.to = ray.from + along_surface * distance
		var obstruction := space.intersect_ray(ray)
		if not obstruction.is_empty():
			distance = maxf(0.0, (Vector3(obstruction.position) - origin).dot(forward) - 0.08)
	var candidate := origin + along_surface * distance
	ray.from = candidate + probe
	ray.to = candidate - probe
	var floor_contact := space.intersect_ray(ray)
	var receiver: CollisionObject3D = support.get("body")
	if not floor_contact.is_empty() and floor_contact.normal.y >= cos(player.floor_max_angle):
		# The endpoint alone cannot distinguish a seam from a gap between caps.
		if receiver == null or receiver == floor_contact.collider or receiver.get_parent() != $ArenaFixtures \
				or _ground_cue_crosses_stone_caps(receiver as StaticBody3D, floor_contact.collider as StaticBody3D,
					support.position, floor_contact.position):
			return {"position": floor_contact.position, "normal": floor_contact.normal,
				"receiver_id": floor_contact.collider_id}

	# At a ledge, use the sole's actual touchdown support even if the
	# projected burst would reach the lower floor or empty space.
	return {"position": support.get("position", origin), "normal": normal,
		"receiver_id": receiver.get_instance_id() if receiver != null else 0}

func _on_sabre_landing(point: Vector3, serial: int) -> void:
	if _equipped_weapon == Weapon.SABRE:
		return
	var landing_audio := Callable()
	if _combat_audio.enabled:
		# The damage centre can lie behind a wall or across a gap.
		var impact := _slam_burst_point if _slam_burst_serial == serial else point
		if _equipped_weapon == Weapon.GAUNTLETS:
			landing_audio = _combat_audio.gauntlet_slam_landed.bind(impact)
		elif MELEE_AUDIO_NAMES.has(_equipped_weapon) and not player.clips.AirAttack.has("landing_audio_time"):
			landing_audio = _combat_audio.tool_landed.bind(MELEE_AUDIO_NAMES[_equipped_weapon], impact)
	if _slam_burst_serial != serial:
		_slam_burst_point = point
		_slam_burst_normal = Vector3.UP
		_slam_burst_serial = serial
		_slam_burst_receiver_id = 0
	var frame := Engine.get_physics_frames()
	if _combat_pose_frame == frame:
		_show_landing_burst(_slam_burst_point, serial, player.effects.clock, landing_audio)
		return
	_slam_burst_audio = landing_audio
	_slam_burst_frame = frame

func _show_landing_burst(point: Vector3, serial: int, sample_time: float, landing_audio := Callable()) -> void:
	var spark_origin := point + _slam_burst_normal * 0.12
	var delayed := _equipped_weapon == Weapon.CURVED_GREATSWORD
	if delayed:
		sample_time += CurvedGreatsword.AIR_SURFACE_POSE_DELAY
	var receiver_id := _slam_burst_receiver_id if serial == _slam_burst_serial else 0
	var has_receiver := _impact_origin_clear(receiver_id, spark_origin)
	if has_receiver:
		if delayed:
			# The legacy spark pool clamps future birth times to its current clock.
			_pending_landing_sparks = {"origin": spark_origin, "normal": _slam_burst_normal,
				"time": sample_time, "receiver_id": receiver_id}
		else:
			_emit_landing_sparks(spark_origin, _slam_burst_normal, sample_time)
		_start_contact_light(point + Vector3.UP * 0.60, serial, 2.3, sample_time, receiver_id)
	if landing_audio.is_valid():
		_queue_attack_audio(landing_audio, sample_time)
	if not has_receiver or _equipped_weapon not in [Weapon.AXE, Weapon.SWORD]:
		return
	var contact := _floor_contact_at(point, true)
	if contact.is_empty() or absf(contact.position.y - point.y) > 0.06:
		return
	if _tool_slam_opacity > 0.0:
		_show_tool_slam_ring(contact.position, contact.surface, sample_time, contact.normal,
			contact.get("receiver"), false, true)
	if _equipped_weapon == Weapon.AXE:
		if _movement_dust != null:
			_movement_dust.emit_heavy_ground_contact(contact.position, contact.surface, contact.normal)
		if _combat_audio.enabled:
			# The dust pool reveals this burst on the contact render tick.
			_pending_ground_surface_audio.append({"tick": Engine.get_physics_frames(),
				"point": contact.position, "surface": contact.surface})

func _impact_origin_clear(receiver_id: int, origin: Vector3) -> bool:
	if not _impact_receiver_exists(receiver_id):
		return false
	# The ground survives layout changes even where a new wall covers it.
	# Only delayed ground impacts need this check, never ordinary hit lights.
	if not _impact_cover.is_empty() and receiver_id == $Ground.get_instance_id():
		for wall in _impact_cover:
			if wall.has_point(origin):
				return false
	return true

static func _impact_receiver_exists(receiver_id: int) -> bool:
	if receiver_id == 0:
		return true
	var receiver := instance_from_id(receiver_id) as CollisionObject3D
	return receiver != null and receiver.is_inside_tree() and not receiver.is_queued_for_deletion()

func _emit_landing_sparks(origin: Vector3, normal: Vector3, sample_time: float) -> void:
	_landing_spark_origin = origin
	_sample_arc_spark_cover(origin)
	player.effects.landing_contact(origin, sample_time, normal)

func _on_blade_sparks_born(point: Vector3) -> void:
	_blade_spark_origin = point
	_sample_arc_spark_cover(point, "blade_")

func _sample_arc_spark_cover(origin: Vector3, prefix := "") -> void:
	# Refresh the shader without respawning a queued or visible burst.
	var cover := {}
	if origin.is_finite():
		# The longest legacy spark lives for 0.3 s and travels under half a metre.
		cover = _closest_effect_cover(origin, 0.61 if _neon_combat_fx else 0.50, MovementDust.COMBAT_PARTICLE_COVER_BOXES)
	var axes: PackedVector4Array = cover.get("axes", PackedVector4Array())
	_ground_spark_material.set_shader_parameter(prefix + "cover_count", axes.size() / 3)
	_ground_spark_material.set_shader_parameter(prefix + "cover_cylinder_mask", cover.get("cylinder_mask", 0))
	if not axes.is_empty():
		axes.resize(MovementDust.COMBAT_PARTICLE_COVER_BOXES * 3)
		_ground_spark_material.set_shader_parameter(prefix + "cover_axes", axes)

func _setup_tool_slam_ring() -> void:
	var radii: Array[float] = [GROUND_SLAM_RADIUS, COMPACT_GROUND_SLAM_RADIUS]
	for profile: Dictionary in AERIAL_SLAM_PROFILES.values():
		var radius: float = profile.radius
		if radius not in radii:
			radii.append(radius)
	for base_radius in radii:
		for radius: float in [base_radius, base_radius * NEON_SLAM_SCALE]:
			var mesh := PlaneMesh.new()
			mesh.size = Vector2.ONE * radius * 2.0
			_tool_slam_meshes[radius] = mesh
	for profile: Dictionary in AERIAL_SLAM_PROFILES.values():
		if profile.has("wide_radius"):
			var wide_radius: float = profile.wide_radius
			var mesh := PlaneMesh.new()
			mesh.size = Vector2.ONE * wide_radius * 2.0
			_tool_slam_meshes[wide_radius] = mesh
	_tool_slam_material = ShaderMaterial.new()
	_tool_slam_material.shader = GROUND_SLAM_SHADER
	_tool_slam_ring = MeshInstance3D.new()
	_tool_slam_ring.name = "ToolGroundSlam"
	_tool_slam_ring.mesh = _tool_slam_meshes[GROUND_SLAM_RADIUS]
	_tool_slam_ring.material_override = _tool_slam_material
	_tool_slam_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tool_slam_ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_tool_slam_ring.hide()
	$CombatEffects.add_child(_tool_slam_ring)
	# Match the ring's maximum footprint and keep the query thin around its
	# render plane so distant props and overhangs leave clipping slots free.
	var disc := CylinderShape3D.new()
	disc.radius = GROUND_SLAM_RADIUS
	disc.height = 0.01
	_tool_slam_footprint.shape = disc
	_tool_slam_footprint.collision_mask = 1

func _queue_rocket_pipeline_samples() -> void:
	if RenderingServer.get_current_rendering_method() != &"mobile" or DisplayServer.get_name() == "headless":
		return
	_pending_rocket_samples.push_front(_rifle.rocket.make_wave_sample)
	_pending_rocket_samples.push_front(_rifle.rocket.make_halo_sample)
	_pending_rocket_samples.push_front(_rifle.rocket.make_trail_sample)

func _queue_melee_pipeline_samples() -> void:
	if RenderingServer.get_current_rendering_method() != &"mobile" or DisplayServer.get_name() == "headless":
		return
	var ground_slam := _make_ground_slam_pipeline_sample
	var ribbon: Callable = player.effects.make_ribbon_pipeline_sample
	_pending_air_attack_pipeline_samples.append_array([ribbon, ground_slam])
	_pending_melee_pipeline_samples.append(ground_slam)
	_pending_crowd_feedback_samples.append(_make_player_hit_pipeline_sample.bind(_player_flash_meshes.duplicate()))
	if _movement_dust != null:
		_pending_melee_pipeline_samples.append(_movement_dust.make_ground_sprite_pipeline_sample)
	if _movement_wind != null:
		_pending_melee_pipeline_samples.append(_movement_wind.make_cover_pipeline_sample)
	if _zombie_step_dust != null or _zombie_damage_numbers != null:
		_pending_crowd_feedback_samples.append(_make_dust_and_damage_pipeline_sample)
	_pending_melee_pipeline_samples.append(ribbon)
	_pending_melee_pipeline_samples.append(_make_contact_light_pipeline_sample)
	if _contact_sparks != null:
		var sparks := _make_contact_batch_pipeline_sample.bind(
			_contact_sparks.get_node("Streaks"), &"ContactSparksPipelineSample")
		_pending_melee_pipeline_samples.append(sparks)
		_pending_air_attack_pipeline_samples.append(sparks)
		_pending_rocket_samples.append(sparks)
	if _zombie_damage_numbers != null:
		var numbers := _make_contact_batch_pipeline_sample.bind(
			_zombie_damage_numbers, &"DamageNumbersPipelineSample")
		_pending_melee_pipeline_samples.append(numbers)
		_pending_air_attack_pipeline_samples.append(numbers)
		_pending_rocket_samples.append(numbers)
	var ground_sparks := _make_contact_batch_pipeline_sample.bind(player.effects.sparks, &"GroundSparksPipelineSample")
	_pending_melee_pipeline_samples.append(ground_sparks)
	_pending_air_attack_pipeline_samples.append(ground_sparks)
	# Include the first rendered frames of the Bow charge and shared arrow effects.
	_pending_melee_pipeline_samples.append(Bow.make_charge_pipeline_sample)
	_pending_melee_pipeline_samples.append(CrossPollinator.ImpactSparks.make_pipeline_sample)
	_pending_melee_pipeline_samples.append(CrossPollinator.make_trail_pipeline_sample)

func _queue_landing_dust_after_body_cover() -> void:
	# Give the initial body-cover draw its own interval before preparing dust.
	RenderingServer.frame_post_draw.connect(_prepare_landing_dust_pipeline_samples, CONNECT_ONE_SHOT)


func _prepare_landing_dust_pipeline_samples() -> void:
	if _movement_dust == null:
		return
	# Wait for the entry camera and player position to settle. Split the dust
	# variants across the next two draws so a quick jump can use either one.
	var landing_batch := _movement_dust.get_node_or_null("LandingDustBatch") as MultiMeshInstance3D
	if landing_batch != null:
		_prepare_pipeline_sample(_make_contact_batch_pipeline_sample.bind(
			landing_batch, &"LandingDustPipelineSample", Color(0.0, 0.0, 1.0, 0.0)))
	RenderingServer.frame_post_draw.connect(
		_prepare_pipeline_sample.bind(_movement_dust.make_ground_sprite_pipeline_sample.bind(true)), CONNECT_ONE_SHOT)

func _prepare_pipeline_sample(make_sample: Callable, support_height := INF) -> void:
	var sample := make_sample.call() as Node3D
	if sample == null:
		return
	var offset := Vector3(1.5, GROUND_SLAM_HEIGHT, 1.5)
	if sample is GeometryInstance3D:
		sample.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if sample is MultiMeshInstance3D:
			offset.y = 1.0
	elif sample is OmniLight3D:
		var forward: Vector3 = player.visual.global_basis.z.slide(Vector3.UP).normalized()
		offset = Vector3.UP * 0.60 + forward * 1.50
	# Draw the sample for one frame without touching the live effect.
	sample.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	$CombatEffects.add_child(sample)
	var origin := player.global_position
	if is_finite(support_height):
		origin.y = support_height
	sample.global_position = origin + offset
	RenderingServer.frame_post_draw.connect(sample.queue_free, CONNECT_ONE_SHOT)

func _make_player_hit_pipeline_sample(meshes: Array[MeshInstance3D]) -> Node3D:
	var sample := Node3D.new()
	sample.name = "PlayerHitPipelineSample"
	for mesh in meshes:
		if not is_instance_valid(mesh) or mesh.mesh == null:
			continue
		var skeleton := mesh.get_node_or_null(mesh.skeleton) as Skeleton3D
		var surface := MeshInstance3D.new()
		surface.mesh = mesh.mesh
		if skeleton != null and mesh.skin != null:
			surface.skin = mesh.skin
			surface.skeleton = skeleton.get_path()
		surface.layers = mesh.layers
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The flash shader defaults to zero alpha on this instance.
		surface.material_override = _player_flash_material
		sample.add_child(surface)
	return sample

func _make_dust_and_damage_pipeline_sample() -> Node3D:
	var dust := _zombie_step_dust.make_pipeline_sample() if _zombie_step_dust != null else null
	var glyphs: Array[Texture2D] = $Zombies.damage_digits()
	if glyphs.size() != DamageNumbers.DIGIT_COUNT:
		return dust
	# Warm the red number on the same draw as the dust to keep the spawn schedule.
	var glyph := DamageFeedback.make_number_glyph(glyphs[0], Color.TRANSPARENT, PLAYER_DAMAGE_DRAW_PRIORITY)
	glyph.name = "PlayerDamageGlyphPipelineSample"
	if dust == null:
		return glyph
	dust.add_child(glyph)
	return dust

func _make_contact_light_pipeline_sample() -> OmniLight3D:
	if _light_pending or _impact_light.visible or not _contact_light_cues.is_empty():
		return null
	# Forward Mobile specializes visible local lights even at zero energy.
	var sample := _impact_light.duplicate(0) as OmniLight3D
	sample.name = "ContactLightPipelineSample"
	sample.light_energy = 0.0
	sample.shadow_enabled = false
	sample.show()
	return sample

func _make_ground_slam_pipeline_sample() -> MeshInstance3D:
	var sample := MeshInstance3D.new()
	sample.name = "GroundSlamPipelineSample"
	sample.mesh = _tool_slam_ring.mesh
	var material := _tool_slam_material.duplicate() as ShaderMaterial
	material.set_shader_parameter(&"opacity_scale", 0.0)
	sample.material_override = material
	return sample

func _make_field_pipeline_sample(source: MultiMeshInstance3D) -> MultiMeshInstance3D:
	var sample := _make_contact_batch_pipeline_sample(source, &"FieldPipelineSample")
	if sample != null:
		# Keep the real vertex format and material, but collapse every triangle
		# to one point inside the batch. Even opaque brass covers no pixels.
		sample.multimesh.custom_aabb = AABB(-Vector3.ONE * 0.1, Vector3.ONE * 0.2)
		sample.multimesh.set_instance_transform(0, Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO))
	return sample

func _make_contact_batch_pipeline_sample(source: MultiMeshInstance3D, sample_name: StringName,
		instance_data := Color(0.0, 0.0, 0.0, 0.0)) -> MultiMeshInstance3D:
	var original := source.multimesh
	if original.visible_instance_count != 0:
		return null
	# Preserve the input layout without consuming a slot in the live batch.
	var batch := MultiMesh.new()
	batch.transform_format = original.transform_format
	batch.use_colors = original.use_colors
	batch.use_custom_data = original.use_custom_data
	batch.mesh = original.mesh
	batch.instance_count = 1
	batch.set_instance_transform(0, Transform3D.IDENTITY)
	if batch.use_colors:
		# Spark shaders read alpha from the per-instance color.
		batch.set_instance_color(0, Color(1.0, 1.0, 1.0, 0.0))
	if batch.use_custom_data:
		batch.set_instance_custom_data(0, instance_data)
	var sample := MultiMeshInstance3D.new()
	sample.name = sample_name
	sample.multimesh = batch
	sample.material_override = source.material_override
	return sample

func _queue_tool_ground_cue(cue: Dictionary, serial: int, sample_time: float) -> void:
	var landing: bool = player.combo.phase == &"air_attack"
	if landing and _tool_touchdown.get("serial") == serial:
		return # Already scheduled at touchdown.
	_schedule_tool_ground_cue(cue, serial, sample_time, landing)

func _schedule_tool_ground_cue(cue: Dictionary, serial: int, sample_time: float, landing: bool) -> void:
	# The source notifies retain their timing and spacing. These delays align the
	# ground layers with the equipped tool reaching the floor in the Lab pose.
	var visual_delay := 0.0
	if _equipped_weapon == Weapon.PICKAXE:
		visual_delay = 0.0375 if landing else 0.0292
	elif _equipped_weapon == Weapon.CLEAVER and landing:
		visual_delay = 0.0292
	elif _equipped_weapon == Weapon.CURVED_GREATSWORD and landing:
		visual_delay = CurvedGreatsword.AIR_SURFACE_POSE_DELAY
	_pending_tool_ground_cues.append({"cue": cue, "serial": serial, "pose_time": sample_time,
		"sample_time": sample_time + visual_delay, "landing": landing})

func _ground_path_blocked(start: Vector3, end: Vector3) -> bool:
	_cue_path_ray.from = start
	_cue_path_ray.to = end
	return not get_world_3d().direct_space_state.intersect_ray(_cue_path_ray).is_empty()

func _tool_ground_contact(offset: Vector2, forward: Vector3, origin: Vector3, support: Dictionary) -> Dictionary:
	var receiver = support.get("receiver")
	if support.is_empty() or (support.has("receiver") and not is_instance_valid(receiver)):
		return {}
	var normal: Vector3 = support.normal
	var foot: Vector3 = support.position
	origin.y = foot.y
	origin.y -= normal.dot(origin - foot) / normal.y
	var tangent := forward.slide(normal).normalized()
	var path := normal.cross(tangent) * offset.x + tangent * offset.y
	# Follow the contacted surface and stop at a wall or a change of floor.
	var start := origin + normal * 0.12
	if _ground_path_blocked(start, start + path + path.normalized() * 0.08):
		return {}
	var contact := _floor_contact_at(origin + path, receiver != null)
	if contact.is_empty() or absf(normal.dot(Vector3(contact.position) - origin)) > 0.06:
		return {}
	var destination := contact.get("receiver") as StaticBody3D
	if destination != receiver and not _ground_cue_crosses_stone_caps(receiver, destination, origin, contact.position):
		return {}
	return contact

func _ground_cue_crosses_stone_caps(receiver: StaticBody3D, destination: StaticBody3D, origin: Vector3,
		point: Vector3) -> bool:
	if receiver == null or destination == null or receiver.get_parent() != $ArenaFixtures \
			or destination.get_parent() != $ArenaFixtures:
		return false
	var floor := receiver.get_node_or_null("Collision") as CollisionShape3D
	var box := floor.shape as BoxShape3D if floor != null else null
	if box == null or floor.disabled:
		return false
	var to_floor := floor.global_transform.affine_inverse()
	var start := to_floor * origin
	var finish := to_floor * point
	var from := Vector2(start.x, start.z)
	var to := Vector2(finish.x, finish.z)
	var half := Vector2(box.size.x, box.size.z) * 0.5
	var candidates := _stone_cap_candidates(receiver, to_floor, box.size.y * 0.5)
	var reachable: Array[Rect2] = [Rect2(-half, half * 2.0)]
	var index := 0
	while index < reachable.size():
		var cap := reachable[index]
		index += 1
		for i in range(candidates.size() - 1, -1, -1):
			var next := candidates[i]
			if not _stone_cap_path_crosses(cap, next.bounds, from, to):
				continue
			if next.body == destination:
				return true
			reachable.append(next.bounds)
			candidates.remove_at(i)
	return false

func _stone_cap_candidates(receiver: Node, to_floor: Transform3D, top: float) -> Array[Dictionary]:
	var caps: Array[Dictionary] = []
	for body in $ArenaFixtures.get_children():
		if body == receiver or not body is StaticBody3D or (body.collision_layer & 1) == 0:
			continue
		var collision := body.get_node_or_null("Collision") as CollisionShape3D
		var box := collision.shape as BoxShape3D if collision != null else null
		if box == null or collision.disabled:
			continue
		var pose := to_floor * collision.global_transform
		if not pose.basis.y.is_equal_approx(Vector3.UP) \
				or absf(top - (pose.origin.y + box.size.y * 0.5)) > GROUND_SLAM_SEAM_EPSILON:
			continue
		# Quarter turns keep a rectangular footprint in the receiver's plane.
		var local_x := pose.basis.x.abs()
		var local_z := pose.basis.z.abs()
		var size := Vector2(box.size.x, box.size.z)
		if local_x.is_equal_approx(Vector3.BACK) and local_z.is_equal_approx(Vector3.RIGHT):
			size = Vector2(size.y, size.x)
		elif not (local_x.is_equal_approx(Vector3.RIGHT) and local_z.is_equal_approx(Vector3.BACK)):
			continue
		var center := Vector2(pose.origin.x, pose.origin.z)
		caps.append({"body": body, "bounds": Rect2(center - size * 0.5, size)})
	return caps

static func _stone_cap_path_crosses(cap: Rect2, next: Rect2, from: Vector2, to: Vector2) -> bool:
	if not _stone_caps_connect(cap, next):
		return false
	var lower := cap.position.max(next.position)
	var upper := cap.end.min(next.end).max(lower)
	var path := to - from
	var entry := 0.0
	var exit := 1.0
	# Intersect the finite path with the shared footprint, including areas
	# where level caps overlap and edges where they meet without a gap.
	for axis in 2:
		if absf(path[axis]) <= GROUND_SLAM_SEAM_EPSILON:
			if from[axis] < lower[axis] or from[axis] > upper[axis]:
				return false
			continue
		var first := (lower[axis] - from[axis]) / path[axis]
		var last := (upper[axis] - from[axis]) / path[axis]
		entry = maxf(entry, minf(first, last))
		exit = minf(exit, maxf(first, last))
	return entry <= exit

static func _stone_caps_connect(cap: Rect2, next: Rect2) -> bool:
	var overlap := cap.end.min(next.end) - cap.position.max(next.position)
	# Contact at only one corner is not a continuous receiving surface.
	return minf(overlap.x, overlap.y) >= -GROUND_SLAM_SEAM_EPSILON \
		and maxf(overlap.x, overlap.y) > GROUND_SLAM_SEAM_EPSILON

func _show_tool_slam_ring(point: Vector3, surface: String, sample_time: float, normal := Vector3.UP,
		receiver: StaticBody3D = null, compact := false, aerial := false) -> void:
	var radius := COMPACT_GROUND_SLAM_RADIUS if compact else GROUND_SLAM_RADIUS
	var lifetime := GROUND_SLAM_DURATION
	var wide_radius := 0.0
	if aerial and not compact:
		var profile: Dictionary = AERIAL_SLAM_PROFILES.get(_equipped_weapon, {})
		radius = profile.get("radius", radius)
		lifetime = profile.get("duration", lifetime)
		if not _neon_combat_fx:
			wide_radius = profile.get("wide_radius", 0.0)
	if _neon_combat_fx:
		radius *= NEON_SLAM_SCALE
	var spread := 0.0
	if wide_radius > radius and camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		var viewport := get_viewport()
		var view := viewport.get_visible_rect().size
		var span := view.y if camera.keep_aspect == Camera3D.KEEP_HEIGHT else view.x
		var diameter := 2.0 * radius * span * viewport.scaling_3d_scale / camera.size
		spread = 1.0 - smoothstep(24.0, 44.0, diameter)
	var floor: CollisionShape3D = $Ground/Collision if receiver == null else receiver.get_node("Collision")
	var box := floor.shape as BoxShape3D
	if aerial and box != null and is_equal_approx(floor.to_local(point).y, box.size.y * 0.5):
		# An overhanging capsule can report a diagonal normal at the rim of a flat cap.
		# Spread the wave on the receiving face so the shader can clip it at that rim.
		normal = floor.global_basis.y.normalized()
	var basis := Basis.looking_at(Vector3.BACK.slide(normal), normal, true)
	var wave := Transform3D(basis, point + normal * GROUND_SLAM_HEIGHT)
	# Sample support on the physics tick without overwriting a wave already on screen.
	var wait_for_display: bool = _tool_slam_time >= 0.0 and sample_time > player.render_presenter.display_clock
	var material := _tool_slam_material
	if wait_for_display:
		material = _next_tool_slam.get("material") as ShaderMaterial
		if material == null:
			material = _tool_slam_material.duplicate() as ShaderMaterial
			# A queued impact must not inherit the live grass stencil variant.
			material.shader = GROUND_SLAM_SHADER
	var radius_range := Vector2.ONE
	if spread > 0.0 and _sample_tool_slam_cover(point, wave, floor, material, wide_radius):
		# Keep the contact-sized start and lock the spread for this wave.
		radius_range = Vector2(radius, lerpf(radius, wide_radius, spread)) / wide_radius
		radius = wide_radius
	elif not _sample_tool_slam_cover(point, wave, floor, material, radius):
		return
	material.set_shader_parameter(&"neon", _neon_combat_fx)
	material.set_shader_parameter(&"aerial", aerial)
	material.set_shader_parameter(&"original_aerial_radius_range", radius_range)
	material.set_shader_parameter(&"stone_receiver", surface == "stone")
	material.set_shader_parameter(&"tint", MovementDust.SURFACE_DUST[surface].lightened(0.36))
	material.set_shader_parameter(&"neon_palette", MELEE_NEON_PALETTES.get(_equipped_weapon, NeonPalette.ELECTRIC))
	var duration := lifetime * _tool_slam_duration_scale
	var receiver_id := receiver.get_instance_id() if receiver != null else 0
	if wait_for_display:
		# Keep the most recent cue when a stalled display still has an update waiting.
		_next_tool_slam = {"wave": wave, "material": material, "time": sample_time,
			"duration": duration, "receiver_id": receiver_id, "radius": radius}
	else:
		_next_tool_slam.clear()
		_start_tool_slam(wave, material, sample_time, duration, receiver_id, radius)
	if _tool_slam_opacity > 0.0:
		_pending_melee_pipeline_samples.erase(_make_ground_slam_pipeline_sample)
		_pending_air_attack_pipeline_samples.erase(_make_ground_slam_pipeline_sample)

func _start_tool_slam(wave: Transform3D, material: ShaderMaterial, sample_time: float,
		duration: float, receiver_id: int, radius: float) -> void:
	_grass_slam_needs_cover = true
	if _lab_grass != null:
		_lab_grass.clear_shockwave()
	if _tool_slam_material != material:
		_tool_slam_material = material
		material.set_shader_parameter(&"opacity_scale", _tool_slam_opacity)
		_tool_slam_ring.material_override = material
	_tool_slam_ring.global_transform = wave
	if _tool_slam_radius != radius:
		_tool_slam_radius = radius
		_tool_slam_ring.mesh = _tool_slam_meshes[radius]
	_tool_slam_ring.hide()
	_tool_slam_duration = duration
	_tool_slam_time = sample_time
	_tool_slam_receiver_id = receiver_id
	_tool_slam_pending = true

func _refresh_tool_slam_cover() -> void:
	_grass_slam_needs_cover = true
	if not _next_tool_slam.is_empty() and not _resample_tool_slam_cover(
			_next_tool_slam.wave, _next_tool_slam.receiver_id, _next_tool_slam.material, _next_tool_slam.radius):
		_next_tool_slam.clear()
	if _tool_slam_time < 0.0:
		return
	if _resample_tool_slam_cover(_tool_slam_ring.global_transform, _tool_slam_receiver_id,
			_tool_slam_material, _tool_slam_radius):
		return
	_tool_slam_time = -1.0
	_tool_slam_pending = false
	_tool_slam_ring.hide()

func _resample_tool_slam_cover(wave: Transform3D, receiver_id: int, material: ShaderMaterial, radius: float) -> bool:
	var receiver := instance_from_id(receiver_id) as StaticBody3D if receiver_id != 0 else null
	if receiver_id != 0 and receiver == null:
		return false
	var floor: CollisionShape3D = $Ground/Collision if receiver == null else receiver.get_node("Collision")
	var point := wave.origin - wave.basis.y * GROUND_SLAM_HEIGHT
	return _sample_tool_slam_cover(point, wave, floor, material, radius)

func _sample_tool_slam_cover(point: Vector3, wave: Transform3D, floor: CollisionShape3D,
		material: ShaderMaterial, radius: float) -> bool:
	var planes := PackedVector3Array()
	var box_axes := PackedVector4Array()
	var blocker_axes := PackedVector4Array()
	if not _clip_slam_to_stage(point, wave.basis, planes, floor, radius):
		return false
	var support_plane_count := planes.size()
	if not _clip_slam_at_walls(wave, planes, box_axes, blocker_axes, radius):
		return false
	_set_neighbor_cap_clip(point, wave.basis, floor, support_plane_count, material, radius)
	# The shader reads the cylinders first, then boxes in the same array.
	material.set_shader_parameter(&"cylinder_count", blocker_axes.size() / 3)
	blocker_axes.append_array(box_axes)
	material.set_shader_parameter(&"blocker_count", blocker_axes.size() / 3)
	if not blocker_axes.is_empty():
		blocker_axes.resize(3 * GROUND_SLAM_MAX_CLIPS)
		material.set_shader_parameter(&"blocker_axes", blocker_axes)
	material.set_shader_parameter(&"clip_count", planes.size())
	if not planes.is_empty():
		planes.resize(GROUND_SLAM_MAX_CLIPS)
		material.set_shader_parameter(&"clip_planes", planes)
	return true

func _set_neighbor_cap_clip(point: Vector3, basis: Basis, floor: CollisionShape3D, support_plane_count: int,
		material: ShaderMaterial, radius: float) -> void:
	var receiver := floor.get_parent()
	var box := floor.shape as BoxShape3D
	if support_plane_count == 0 or box == null or receiver.get_parent() != $ArenaFixtures:
		material.set_shader_parameter(&"neighbor_count", 0)
		return
	var to_floor := floor.global_transform.affine_inverse()
	var transform := to_floor.basis * basis
	var local := to_floor * point
	var center := Vector2(local.x, local.z)
	var local_radius := radius * maxf(Vector2(transform.x.x, transform.z.x).length(),
		Vector2(transform.x.z, transform.z.z).length())
	var candidates := _stone_cap_candidates(receiver, to_floor, box.size.y * 0.5)
	for i in range(candidates.size() - 1, -1, -1):
		var bounds: Rect2 = candidates[i].bounds
		var distance_squared := center.distance_squared_to(center.clamp(bounds.position, bounds.end))
		if distance_squared < local_radius * local_radius:
			candidates[i].distance_squared = distance_squared
		else:
			candidates.remove_at(i)
	var half := Vector2(box.size.x, box.size.z) * 0.5
	var reachable: Array[Rect2] = [Rect2(-half, half * 2.0)]
	# Keep the closest connected caps within the shader budget.
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.distance_squared != b.distance_squared:
			return a.distance_squared < b.distance_squared
		var first: Rect2 = a.bounds
		var second: Rect2 = b.bounds
		return first.position.x < second.position.x if first.position.x != second.position.x \
			else first.position.y < second.position.y)
	while reachable.size() <= GROUND_SLAM_MAX_NEIGHBORS:
		var index := candidates.find_custom(func(candidate: Dictionary) -> bool:
			return reachable.any(func(cap: Rect2) -> bool: return _stone_caps_connect(cap, candidate.bounds)))
		if index < 0:
			break
		reachable.append(candidates[index].bounds)
		candidates.remove_at(index)
	var count := reachable.size() - 1
	material.set_shader_parameter(&"neighbor_count", count)
	if count == 0:
		return
	# All footprints use the receiver's axes and the wave's origin.
	var caps := PackedVector4Array()
	for bounds in reachable:
		var lower := bounds.position - center
		var upper := bounds.end - center
		caps.append(Vector4(lower.x, lower.y, upper.x, upper.y))
	caps.resize(GROUND_SLAM_MAX_NEIGHBORS + 1)
	material.set_shader_parameter(&"support_plane_count", support_plane_count)
	material.set_shader_parameter(&"wave_to_support", Vector4(
		transform.x.x, transform.z.x, transform.x.z, transform.z.z))
	material.set_shader_parameter(&"support_caps", caps)

func _clip_slam_to_stage(point: Vector3, basis: Basis, planes: PackedVector3Array,
		floor: CollisionShape3D, radius: float) -> bool:
	var box := floor.shape as BoxShape3D
	if box == null or not floor.global_basis.y.normalized().is_equal_approx(basis.y):
		for corner: Vector3 in GROUND_SLAM_CORNERS:
			if _floor_contact_at(point + basis * corner * radius).is_empty():
				return false
		return true
	var to_floor := floor.global_transform.affine_inverse()
	var centre := to_floor * point
	var half := box.size * 0.5
	# Express the sides of the receiver box in the wave's plane.
	var wave_to_floor := to_floor.basis * basis
	var floor_x := Vector2(wave_to_floor.x.x, wave_to_floor.z.x)
	var floor_z := Vector2(wave_to_floor.x.z, wave_to_floor.z.z)
	for plane in [Vector3(floor_x.x, floor_x.y, half.x + centre.x),
			Vector3(-floor_x.x, -floor_x.y, half.x - centre.x),
			Vector3(floor_z.x, floor_z.y, half.z + centre.z),
			Vector3(-floor_z.x, -floor_z.y, half.z - centre.z)]:
		if plane.z < radius * (absf(plane.x) + absf(plane.y)):
			planes.append(plane)
	return true

func _clip_slam_at_walls(wave: Transform3D, planes: PackedVector3Array, box_axes: PackedVector4Array,
		cylinder_axes := PackedVector4Array(), radius := GROUND_SLAM_RADIUS) -> bool:
	var space := get_world_3d().direct_space_state
	var start := wave.origin
	var disc := _tool_slam_footprint.shape as CylinderShape3D
	if not is_equal_approx(disc.radius, radius):
		disc.radius = radius
	_tool_slam_footprint.transform = wave
	var available := GROUND_SLAM_MAX_CLIPS - planes.size()
	var blockers := space.intersect_shape(_tool_slam_footprint, available + 1)
	if blockers.size() > available:
		# A segmented wall can use one shader slot. Count its actual
		# coverage after filtering and merging the overlapping shapes.
		blockers = space.intersect_shape(_tool_slam_footprint, GROUND_SLAM_MAX_CANDIDATES + 1)
		if blockers.size() > GROUND_SLAM_MAX_CANDIDATES:
			return false
	if blockers.is_empty():
		return true
	var to_wave := wave.affine_inverse()
	var boxes: Array[Dictionary] = []
	for i in range(blockers.size() - 1, -1, -1):
		var solid := _solid_blocker(blockers[i], true)
		if solid.is_empty():
			continue
		blockers.remove_at(i)
		var pose := to_wave * Transform3D(solid.transform)
		var height := Vector3(pose.basis.x.y, pose.basis.y.y, pose.basis.z.y).abs()
		var half := Vector3(solid.size) * 0.5
		var cylinder: bool = solid.get("cylinder", false)
		var vertical_extent := height.y * half.y
		vertical_extent += Vector2(height.x, height.z).length() * half.x if cylinder else height.x * half.x + height.z * half.z
		# Ignore shapes caught by the thin query that miss the render plane.
		if absf(pose.origin.y) <= vertical_extent:
			solid.transform = pose
			if cylinder:
				cylinder_axes.append_array(_unit_box_axes(solid))
			else:
				boxes.append(solid)
	var remaining := available - cylinder_axes.size() / 3 - blockers.size()
	if boxes.size() > remaining:
		_merge_slam_boxes(boxes)
		if boxes.size() > remaining:
			return false
	for box in boxes:
		box_axes.append_array(_unit_box_axes(box))
	if blockers.is_empty():
		return true
	var ray := PhysicsRayQueryParameters3D.create(start, start, 1)
	for direction: Vector3 in GROUND_SLAM_SIDES + GROUND_SLAM_CORNERS:
		ray.to = start + wave.basis * direction * radius
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			continue
		var index := blockers.find_custom(func(blocker): return blocker.rid == hit.rid and blocker.shape == hit.shape)
		if index < 0:
			continue
		var normal := (to_wave.basis * Vector3(hit.normal)).slide(Vector3.UP).normalized()
		if normal.is_zero_approx():
			continue
		var distance := -(to_wave * Vector3(hit.position)).dot(normal)
		planes.append(Vector3(normal.x, normal.z, distance - 0.004))
		blockers.remove_at(index)
		if blockers.is_empty():
			return true
	# Preserve the conservative behavior for obstructions without a sampled
	# face at the ring height.
	return false

static func _merge_slam_boxes(boxes: Array[Dictionary]) -> void:
	var index := 0
	while index < boxes.size():
		var merged := false
		for other in range(index + 1, boxes.size()):
			if _join_slam_boxes(boxes[index], boxes[other]):
				boxes.remove_at(other)
				merged = true
				break
		# A larger box can now line up with one that was already checked.
		index = 0 if merged else index + 1

static func _join_slam_boxes(first: Dictionary, second: Dictionary) -> bool:
	var pose: Transform3D = first.transform
	var other: Transform3D = second.transform
	if pose.basis != other.basis:
		return false
	var a_size: Vector3 = first.size
	var b_size: Vector3 = second.size
	var offset := pose.basis.inverse() * (other.origin - pose.origin)
	var a := AABB(-a_size * 0.5, a_size)
	var b := AABB(offset - b_size * 0.5, b_size)
	# A box union remains a box only when the cross sections match and
	# the remaining intervals touch or overlap. Leave real seams open.
	var joining_axis := -1
	for axis in 3:
		if absf(a.position[axis] - b.position[axis]) <= GROUND_SLAM_SEAM_EPSILON \
				and absf(a.end[axis] - b.end[axis]) <= GROUND_SLAM_SEAM_EPSILON:
			continue
		if joining_axis >= 0 or maxf(a.position[axis], b.position[axis]) \
				> minf(a.end[axis], b.end[axis]) + GROUND_SLAM_SEAM_EPSILON:
			return false
		joining_axis = axis
	var joined := a.merge(b)
	first.transform = pose.translated_local(joined.get_center())
	first.size = joined.size
	return true

func _sample_spark_walls(point := Vector3.INF) -> void:
	var frame := Engine.get_physics_frames()
	var has_contact := point.is_finite()
	var contact_bounds := AABB(point, Vector3.ZERO).grow(_contact_sparks.wall_search_margin()) if has_contact else AABB()
	if _spark_wall_frame == frame:
		if not has_contact or (_spark_wall_bounds.encloses(contact_bounds)
				and (_spark_wall_origins.is_empty() or _spark_wall_origins.has(point))):
			return
	else:
		var centre := player.global_position + Vector3.UP
		_spark_wall_bounds = AABB(centre - SPARK_WALL_BASE_SIZE * 0.5, SPARK_WALL_BASE_SIZE)
		if _contact_sparks.is_processing():
			_spark_wall_bounds = _contact_sparks.extend_wall_search(_spark_wall_bounds)
	if has_contact:
		_spark_wall_bounds = _spark_wall_bounds.merge(contact_bounds)
	_spark_wall_frame = frame
	_spark_wall_origins.clear()
	var hits := _query_spark_walls(_spark_wall_bounds)
	if hits.size() == ContactSparks.MAX_WALL_BOXES:
		# The player footprint can fill the shader slots with shapes the
		# sparks cannot reach. Include both queued and already visible contacts.
		var spark_bounds := _contact_sparks.extend_wall_search(contact_bounds)
		if spark_bounds.has_volume():
			_spark_wall_bounds = spark_bounds
			# Query past the shader limit once. A complete list can clip the
			# long tips normally, even when it fills the last shader slot.
			hits = _query_spark_walls(spark_bounds, SPARK_WALL_CANDIDATE_LIMIT)
			if hits.size() > ContactSparks.MAX_WALL_BOXES:
				_spark_wall_origins = _contact_sparks.wall_search_origins(point)
	# A full broad query may just mean there is clutter near the player.
	# Restrict the fan only when the shader cannot see all potential blockers.
	var incomplete := hits.size() == SPARK_WALL_CANDIDATE_LIMIT
	var obstacles: Array[Dictionary] = []
	for hit in hits:
		if not hit.collider is StaticBody3D:
			continue
		var obstacle := _solid_blocker(hit, true)
		if obstacle.is_empty():
			continue
		if not _spark_wall_origins.is_empty():
			var size: Vector3 = obstacle.size
			var pose: Transform3D = obstacle.transform
			var reach := (pose * AABB(-size * 0.5, size)).grow(ContactSparks.WALL_SEARCH_MARGIN + 0.001)
			var distance_squared := INF
			for origin in _spark_wall_origins:
				if reach.has_point(origin):
					distance_squared = minf(distance_squared, _effect_cover_distance_squared(obstacle, origin))
			if not is_finite(distance_squared):
				incomplete = true
				continue
			obstacle.distance_squared = distance_squared
		obstacles.append(obstacle)
	if obstacles.size() > ContactSparks.MAX_WALL_BOXES:
		incomplete = true
		obstacles.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.distance_squared < b.distance_squared)
	var axes := PackedVector4Array()
	var cylinder_mask := 0
	for index in mini(obstacles.size(), ContactSparks.MAX_WALL_BOXES):
		var obstacle := obstacles[index]
		if obstacle.get("cylinder", false):
			cylinder_mask |= 1 << index
		axes.append_array(_unit_box_axes(obstacle))
	_contact_sparks.set_wall_boxes(axes, cylinder_mask, incomplete)

func _query_spark_walls(bounds: AABB, limit := ContactSparks.MAX_WALL_BOXES) -> Array[Dictionary]:
	var box := _spark_wall_probe.shape as BoxShape3D
	if box.size != bounds.size:
		box.size = bounds.size
	_spark_wall_probe.transform = Transform3D(Basis.IDENTITY, bounds.get_center())
	return get_world_3d().direct_space_state.intersect_shape(_spark_wall_probe, limit)

func _arrow_spark_cover(impact: Dictionary) -> Dictionary:
	return _closest_effect_cover(impact.position, 3.0, CrossPollinator.ImpactSparks.COVER_BOXES_PER_IMPACT,
		impact.rid, impact.shape)

func _combat_puff_cover(point: Vector3) -> Dictionary:
	return _closest_effect_cover(point + MovementDust.COMBAT_PUFF_OFFSET, MovementDust.COMBAT_PUFF_COVER_RADIUS,
		MovementDust.COMBAT_PARTICLE_COVER_BOXES)

func _combat_debris_cover(point: Vector3) -> Dictionary:
	if not _movement_dust.combat_debris_enabled or _movement_dust.detailed_debris:
		return {}
	return _closest_effect_cover(point, MovementDust.COMBAT_DEBRIS_COVER_RADIUS, MovementDust.COMBAT_PARTICLE_COVER_BOXES)

func _closest_effect_cover(point: Vector3, radius: float, limit: int, receiver := RID(),
		receiver_shape := -1, reference := Vector3.ZERO) -> Dictionary:
	if _effect_cover_probe == null:
		_effect_cover_probe = PhysicsShapeQueryParameters3D.new()
		_effect_cover_probe.shape = SphereShape3D.new()
		_effect_cover_probe.collision_mask = 1
		_effect_cover_probe.exclude = [$Ground.get_rid(), player.get_rid()]
	var bounds := _effect_cover_probe.shape as SphereShape3D
	if not is_equal_approx(bounds.radius, radius):
		bounds.radius = radius
	_effect_cover_probe.transform = Transform3D(Basis.IDENTITY, point)
	var space := get_world_3d().direct_space_state
	var hits := space.intersect_shape(_effect_cover_probe, ContactSparks.MAX_WALL_BOXES)
	if hits.size() == ContactSparks.MAX_WALL_BOXES:
		# Physics returns capped hits before we rank them by distance. Include
		# more candidates so farther props cannot crowd out the nearby cover.
		hits = space.intersect_shape(_effect_cover_probe, EFFECT_COVER_CANDIDATE_LIMIT)
	if hits.is_empty():
		return {}
	var candidates: Array[Dictionary] = []
	for hit in hits:
		# The receiving surface already has its own contact plane.
		if not hit.collider is StaticBody3D or (hit.rid == receiver and hit.shape == receiver_shape):
			continue
		var shape := _solid_blocker(hit, true)
		if shape.is_empty():
			continue
		candidates.append({"shape": shape, "distance_squared": _effect_cover_distance_squared(shape, point)})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.distance_squared < b.distance_squared)
	var axes := PackedVector4Array()
	var cylinder_mask := 0
	for index in mini(candidates.size(), limit):
		var shape: Dictionary = candidates[index].shape
		if shape.get("cylinder", false):
			cylinder_mask |= 1 << index
		axes.append_array(_unit_box_axes(shape, reference))
	if axes.is_empty():
		return {}
	return {"axes": axes, "cylinder_mask": cylinder_mask,
		"nearest_distance_squared": candidates[0].distance_squared}

func _effect_cover_distance_squared(shape: Dictionary, point: Vector3) -> float:
	var pose: Transform3D = shape.transform
	var half: Vector3 = shape.size * 0.5
	var local_point := pose.affine_inverse() * point
	var nearest := local_point.clamp(-half, half)
	if shape.get("cylinder", false):
		var radial := Vector2(local_point.x, local_point.z).limit_length(half.x)
		nearest.x = radial.x
		nearest.z = radial.y
	return point.distance_squared_to(pose * nearest)

func _box_blocker(blocker: Dictionary) -> Dictionary:
	return _solid_blocker(blocker)

func _solid_blocker(blocker: Dictionary, include_cylinders := false) -> Dictionary:
	var body := blocker.collider as CollisionObject3D
	if body == null:
		return {}
	var shape_index: int = blocker.shape
	var owner := body.shape_find_owner(shape_index)
	for local_index in body.shape_owner_get_shape_count(owner):
		if body.shape_owner_get_shape_index(owner, local_index) != shape_index:
			continue
		var shape := body.shape_owner_get_shape(owner, local_index)
		if shape is BoxShape3D:
			return {"transform": body.global_transform * body.shape_owner_get_transform(owner), "size": shape.size}
		if include_cylinders and shape is CylinderShape3D:
			var diameter: float = shape.radius * 2.0
			return {"transform": body.global_transform * body.shape_owner_get_transform(owner),
				"size": Vector3(diameter, shape.height, diameter), "cylinder": true}
		return {}
	return {}

func _unit_box_axes(box: Dictionary, reference := Vector3.ZERO) -> PackedVector4Array:
	if box.is_empty():
		return PackedVector4Array()
	# Map world points to [-1, 1] on each axis of the actual box.
	var inverse: Transform3D = box.transform.affine_inverse()
	var rows := inverse.basis.transposed()
	var half: Vector3 = box.size * 0.5
	var offset := inverse * reference
	return PackedVector4Array([
		Vector4(rows.x.x, rows.x.y, rows.x.z, offset.x) / half.x,
		Vector4(rows.y.x, rows.y.y, rows.y.z, offset.y) / half.y,
		Vector4(rows.z.x, rows.z.y, rows.z.z, offset.z) / half.z,
	])

func _grounded_cue_pose_at(sample_time: float) -> Transform3D:
	var forward: Vector3 = player.visual.global_basis.z
	var heading := atan2(forward.x, forward.z)
	var origin: Vector3 = player.global_position
	var presenter = player.render_presenter
	var previous: Dictionary = presenter.previous
	var current: Dictionary = presenter.current
	if presenter.enabled and not previous.is_empty() and not current.is_empty() and current.clock > previous.clock:
		var alpha := clampf(inverse_lerp(float(previous.clock), float(current.clock), sample_time), 0.0, 1.0)
		origin = Vector3(previous.actor).lerp(current.actor, alpha)
		# Use the same rig yaw change as the rendered pose, retaining the
		# character's forward axis even when the imported rig faces differently.
		var previous_axis := Transform3D(previous.rig).basis.z.slide(Vector3.UP)
		var current_axis := Transform3D(current.rig).basis.z.slide(Vector3.UP)
		if not previous_axis.is_zero_approx() and not current_axis.is_zero_approx():
			heading -= previous_axis.signed_angle_to(current_axis, Vector3.UP) * (1.0 - alpha)
	return Transform3D(Basis(Vector3.UP, heading), origin)

func _aerial_wave_support(support: Dictionary, serial: int) -> Dictionary:
	if support.is_empty() or _slam_burst_serial != serial or not _impact_receiver_exists(_slam_burst_receiver_id):
		return {}
	if support.has("receiver") and not is_instance_valid(support.receiver):
		return {}
	var landing_cap := support.get("receiver") as StaticBody3D
	if landing_cap != null and landing_cap.is_queued_for_deletion():
		return {}
	# A queued shockwave may outlive a change of cover. Check the saved
	# landing and the segment to the old burst against the current arena.
	var start: Vector3 = support.position + support.normal * 0.12
	if _ground_path_blocked(start, support.position + support.normal * 0.04):
		return {}
	# The original cue can overrun the floor or point into a wall. The sampled
	# ground burst already accounts for the wall and can share its valid contact.
	var body := instance_from_id(_slam_burst_receiver_id) as CollisionObject3D if _slam_burst_receiver_id != 0 else null
	var contact := _ground_surface_contact(body, _slam_burst_point, _slam_burst_normal)
	if contact.is_empty():
		return support
	var end: Vector3 = contact.position + contact.normal * 0.12
	if not start.is_equal_approx(end) and _ground_path_blocked(start, end):
		return support
	var impact_cap := contact.get("receiver") as StaticBody3D
	if impact_cap == landing_cap:
		contact.surface = support.surface
		return contact
	if _ground_cue_crosses_stone_caps(landing_cap, impact_cap, support.position, contact.position):
		return contact
	return support


func _show_tool_ground_cues() -> void:
	var clock: float = player.effects.clock
	var waiting := 0
	for event in _pending_tool_ground_cues:
		var cue: Dictionary = event.cue
		var sample_time: float = event.sample_time
		if event.landing and _tool_touchdown.get("serial") != event.serial:
			continue
		if event.landing and event.pose_time > clock + ContactSparks.CONTACT_TIME_EPSILON:
			_pending_tool_ground_cues[waiting] = event
			waiting += 1
			continue
		if cue.get("impact_burst", false):
			_show_landing_burst(_slam_burst_point, event.serial, sample_time)
		if cue.effect == MeleeTools.GroundEffect.SHAKE:
			_shake_serial = event.serial
			var strength := FINISHER_SHAKE_HEIGHT_FRACTION if cue.get("medium", false) else TOOL_SHAKE_HEIGHT_FRACTION
			_start_camera_shake(strength, sample_time)
			continue
		var pose := Transform3D.IDENTITY
		if not event.landing:
			if sample_time > clock + ContactSparks.CONTACT_TIME_EPSILON:
				# The visual delay can land in a later physics interval.
				# Keep the notify pose in case the strike is interrupted.
				if not event.has("notify_pose"):
					event.notify_pose = _grounded_cue_pose_at(event.pose_time)
				_pending_tool_ground_cues[waiting] = event
				waiting += 1
				continue
			var same_grounded_strike: bool = player.combo.serial == event.serial \
				and player.combo.phase == &"attack" and player.has_ground_support()
			if same_grounded_strike:
				pose = _grounded_cue_pose_at(sample_time)
			elif event.has("notify_pose"):
				pose = event.notify_pose
			else:
				pose = _grounded_cue_pose_at(event.pose_time)
		var origin: Vector3 = _tool_touchdown.origin if event.landing else pose.origin
		var forward: Vector3 = _tool_touchdown.forward if event.landing else pose.basis.z
		var support: Dictionary = _tool_touchdown.surface_contact if event.landing else _floor_landing_contact_at(origin)
		var contact := _tool_ground_contact(cue.offset, forward, origin, support)
		if contact.is_empty() and event.landing and cue.effect == MeleeTools.GroundEffect.SHOCKWAVE:
			contact = _aerial_wave_support(support, event.serial)
		if contact.is_empty():
			continue
		var elapsed_ticks: float = (clock - sample_time) / get_physics_process_delta_time()
		var tick := Engine.get_physics_frames() - elapsed_ticks
		var receiver: StaticBody3D = contact.get("receiver")
		match cue.effect:
			MeleeTools.GroundEffect.SHOCKWAVE:
				_show_tool_slam_ring(contact.position, contact.surface, sample_time, contact.normal, receiver,
					cue.get("compact", false), event.landing)
			MeleeTools.GroundEffect.DEBRIS:
				# Pickaxe and Cleaver author the crack and debris in the same notify.
				if cue.get("mark", false):
					var marked := _try_stamp_ground_impact(contact, support.position, elapsed_ticks)
					if not marked.is_empty():
						contact = marked
				if _movement_dust != null:
					var basis := Basis.looking_at(forward, Vector3.UP, true) \
						* Basis(Vector3.UP, deg_to_rad(cue.get("yaw", 0.0))) \
						* Basis(Vector3.RIGHT, deg_to_rad(cue.get("roll", 0.0)))
					_movement_dust.emit_combat_debris(contact.position, contact.surface, tick, cue.get("medium", false),
						basis, _combat_debris_cover(contact.position))
				if _combat_audio.enabled and cue.get("play_surface_audio", true):
					_pending_ground_surface_audio.append({"tick": tick, "point": contact.position, "surface": contact.surface})
			MeleeTools.GroundEffect.DUST:
				if _movement_dust != null:
					_movement_dust.emit_combat_puff(contact.position, contact.surface, tick,
						_combat_puff_cover(contact.position))
	_pending_tool_ground_cues.resize(waiting)

func _refresh_ground_audio_cover(bounds: Array[AABB]) -> void:
	# Only layout edits need to revisit queued audio. Keep weapon swings
	# and already playing tails independent of the delayed surface layer.
	if _slam_audio_frame >= 0 and _changed_audio_support(_slam_audio_point, bounds):
		_slam_audio_frame = -1
	for i in range(_pending_ground_surface_audio.size() - 1, -1, -1):
		var cue := _pending_ground_surface_audio[i]
		if _changed_audio_support(cue.point, bounds):
			_pending_ground_surface_audio.remove_at(i)
		elif cue.has("sword_point") and _changed_audio_support(cue.sword_point, bounds):
			cue.sword_point = cue.point

func _changed_audio_support(point: Vector3, bounds: Array[AABB]) -> bool:
	# Arena layouts add or remove a suffix of the same ordered fixtures.
	# Sample just above the floor and just below the cap to tolerate seams.
	if bounds.size() > _impact_cover.size():
		for i in range(_impact_cover.size(), bounds.size()):
			if bounds[i].has_point(point + Vector3.UP * 0.01):
				return true
	else:
		for i in range(bounds.size(), _impact_cover.size()):
			if _impact_cover[i].has_point(point - Vector3.UP * 0.01):
				for kept in bounds:
					if kept.has_point(point - Vector3.UP * 0.01):
						return false
				return true
	return false

func _present_ground_surface_audio() -> void:
	# Use the same presentation tick as the dust and fragments.
	var tick := MovementDust.contact_render_tick()
	# Animation notifies can arrive after a landing with an earlier fractional
	# tick. Keep waiting cues in order without blocking already visible hits.
	var waiting := 0
	for cue in _pending_ground_surface_audio:
		if cue.tick > tick:
			_pending_ground_surface_audio[waiting] = cue
			waiting += 1
			continue
		if cue.has("sword_point"):
			_combat_audio.sword_landing_impact(cue.sword_point)
		_combat_audio.surface_impact(cue.point, cue.surface)
	_pending_ground_surface_audio.resize(waiting)

func _sample_combat_fx() -> void:
	# Immediate melee can be dispatched before this sample. Delayed air contacts
	# can also arrive after it and use the pose already sampled in this tick.
	_combat_pose_frame = Engine.get_physics_frames()
	if _blade_wall_material != null or player.gauntlets_equipped:
		_sample_weapon_wall_boxes()
	if player.crossbow_equipped or player.bow_equipped or player.rifle != null:
		_sample_ranged_wall_mask()
	if not _pending_tool_ground_cues.is_empty():
		_show_tool_ground_cues()
	if not _pending_landing_sparks.is_empty():
		if not _impact_origin_clear(_pending_landing_sparks.receiver_id, _pending_landing_sparks.origin):
			_pending_landing_sparks.clear()
		elif _pending_landing_sparks.time <= player.effects.clock:
			_emit_landing_sparks(_pending_landing_sparks.origin, _pending_landing_sparks.normal, _pending_landing_sparks.time)
			_pending_landing_sparks.clear()
	if _pending_melee_contact_fx.is_empty() and _slam_burst_frame < 0:
		_remember_blade_pose()
		return
	var sample_time: float = player.effects.clock
	# Keep the floor flash first when both contacts request light for the same swing.
	if _slam_burst_frame >= 0 and _combat_pose_frame >= _slam_burst_frame:
		_slam_burst_frame = -1
		_show_landing_burst(_slam_burst_point, _slam_burst_serial, sample_time, _slam_burst_audio)
		_slam_burst_audio = Callable()
	if not _pending_melee_contact_fx.is_empty():
		var weapon_points := PackedVector3Array()
		var weapon_sample_time := INF
		var punch_index := -1
		var impact_axis := Vector3.ZERO
		for contact in _pending_melee_contact_fx:
			var capsule: Vector2 = contact.get("capsule", Vector2.ZERO)
			var is_punch: bool = player.gauntlets_equipped and capsule.x > 0.0
			var index: int = contact.index if is_punch else -1
			if contact.sample_time != weapon_sample_time or index != punch_index:
				weapon_sample_time = contact.sample_time
				punch_index = index
				if is_punch:
					weapon_points = PackedVector3Array([_gauntlet_knuckle(punch_index, weapon_sample_time)])
					impact_axis = player.visual.global_basis * Gauntlets.CONTACT_AXES[punch_index]
				else:
					weapon_points = _blade_contact_points(weapon_sample_time)
			_publish_melee_contact(contact, sample_time, weapon_points, impact_axis if is_punch else Vector3.ZERO)
	_pending_melee_contact_fx.clear()
	_remember_blade_pose()

func _remember_blade_pose() -> void:
	if player.combo.phase != &"attack" or not player.effects.blade_trail_enabled:
		_previous_blade_serial = -1
		return
	_previous_blade_base = player.marker_base.global_position
	_previous_blade_tip = player.marker_tip.global_position
	_previous_blade_serial = player.combo.serial

func _blade_contact_points(sample_time: float) -> PackedVector3Array:
	if not player.effects.blade_trail_enabled:
		return PackedVector3Array()
	if sample_time < 0.0:
		return PackedVector3Array([player.marker_base.global_position, player.marker_tip.global_position])
	var presenter = player.render_presenter
	var grip: Transform3D = presenter.attachment_pose_at(player._weapon_attachment.bone_idx, sample_time)
	var base: Transform3D = presenter.marker_offset(player.marker_base)
	var tip: Transform3D = presenter.marker_offset(player.marker_tip)
	return PackedVector3Array([grip * base.origin, grip * tip.origin])

func _blade_sweep_direction(weapon_points: PackedVector3Array, surface: Vector3) -> Vector3:
	var base := weapon_points[0]
	var cut := weapon_points[1] - base
	if cut.is_zero_approx():
		return Vector3.ZERO
	var fraction := clampf((surface - base).dot(cut) / cut.length_squared(), 0.0, 1.0)
	# Measure direction across the whole tick, including a hit at its opening edge.
	var current: Vector3 = player.marker_base.global_position.lerp(player.marker_tip.global_position, fraction)
	var travel := current - _previous_blade_base.lerp(_previous_blade_tip, fraction)
	return travel.normalized() if travel.length_squared() >= 0.000025 else Vector3.ZERO

func _publish_melee_contact(contact: Dictionary, sample_time: float, weapon_points: PackedVector3Array,
		punch_axis := Vector3.ZERO) -> void:
	if contact.sample_time >= 0.0:
		sample_time = contact.sample_time
	var visual: Dictionary = contact.get("feedback", {})
	if not visual.is_empty():
		visual.time = sample_time
		visual.weapon_audio = contact.weapon_audio
		_pending_melee_feedback.append(visual)
	else:
		_combat_audio.play_weapon_contact(contact.point, contact.weapon_audio)
	var spark_center: Vector3 = contact.get("spark_center", contact.point)
	var capsule: Vector2 = contact.get("capsule", Vector2.ZERO)
	var splash: bool = visual.get("splash", false)
	_show_contact_fx(spark_center, contact.direction, contact.clip, contact.serial,
		sample_time, capsule, weapon_points, punch_axis, splash,
		visual.get("spark_priority_distance_squared", -1.0), visual.get("sparse_splash", false), contact.point)

func _present_melee_feedback(display_time: float) -> void:
	if _pending_melee_feedback.is_empty():
		return
	# Size splash feedback per attack, including when a slow frame presents multiple strikes.
	var ready_time := display_time + ContactSparks.CONTACT_TIME_EPSILON
	var splashes_by_strike: Dictionary[int, int] = {}
	var visible_splashes_by_strike: Dictionary[int, float] = {}
	var aerial_full_hits: Dictionary[int, int] = {}
	var closest_aerial_hit: Dictionary[int, Dictionary] = {}
	var measure_view := (_pending_melee_feedback.size() > 1 and _neon_combat_fx
		and camera.size < CLOSE_CAMERA_FRAMING_SIZE and camera.projection == Camera3D.PROJECTION_ORTHOGONAL)
	var view := camera.get_viewport().get_visible_rect() if measure_view else Rect2()
	if _pending_melee_feedback.size() > 1:
		for visual in _pending_melee_feedback:
			if visual.time > ready_time:
				break
			if not is_instance_valid(visual.zombie) or visual.zombie.is_queued_for_deletion():
				continue
			if visual.splash:
				splashes_by_strike[visual.serial] = splashes_by_strike.get(visual.serial, 0) + 1
				if measure_view:
					var weight := _visible_splash_area(visual.zombie, view)
					visible_splashes_by_strike[visual.serial] = visible_splashes_by_strike.get(visual.serial, 0.0) + weight
			elif visual.has("spark_priority_distance_squared"):
				# The aerial contact supplies its distance from the centre of impact.
				aerial_full_hits[visual.serial] = aerial_full_hits.get(visual.serial, 0) + 1
				var closest: Dictionary = closest_aerial_hit.get(visual.serial, {})
				if closest.is_empty() or visual.spark_priority_distance_squared < closest.spark_priority_distance_squared:
					closest_aerial_hit[visual.serial] = visual
	var presented := 0
	for visual in _pending_melee_feedback:
		if visual.time > ready_time:
			break
		if visual.get("audio_generation", -1) == _impact_audio_generation:
			var weapon_audio: StringName = visual.get("weapon_audio", &"")
			if weapon_audio != &"":
				_combat_audio.play_weapon_contact(_weapon_contact_audio_position(visual, presented), weapon_audio)
			_combat_audio.zombie_reaction(visual.audio_point, visual.remaining <= 0, visual.audio_baby, visual.get("audio_mossy", false))
		if is_instance_valid(visual.zombie) and not visual.zombie.is_queued_for_deletion():
			var number_opacity := 1.0
			if visual.splash:
				var count: int = splashes_by_strike.get(visual.serial, 0)
				# Offscreen bodies don't add glare. Number opacity still follows
				# the whole strike because the labels move across the frame.
				var flash_count: float = visible_splashes_by_strike.get(visual.serial, float(count))
				if flash_count > SPLASH_FLASH_UNDIMMED_COUNT:
					var scale := sqrt(float(SPLASH_FLASH_UNDIMMED_COUNT) / flash_count)
					visual.peak *= maxf(SPLASH_FLASH_MIN_SCALE, scale)
				elif visual.peak > 0.0:
					# Small cleaves have readable contact flashes without crowd-wide glare.
					var crowd_weight := smoothstep(SPLASH_FLASH_SMALL_GROUP_COUNT, SPLASH_FLASH_UNDIMMED_COUNT, flash_count)
					visual.peak = lerpf(maxf(visual.peak, SPLASH_FLASH_SMALL_GROUP_PEAK), visual.peak, crowd_weight)
				if count > SPLASH_NUMBER_UNDIMMED_COUNT:
					number_opacity = maxf(SPLASH_NUMBER_MIN_OPACITY, sqrt(float(SPLASH_NUMBER_UNDIMMED_COUNT) / count))
			# In a dense dive, let the central number linger and show every other
			# hit on its original target with the shorter popup.
			var short_number: bool = not visual.splash and visual.has("spark_priority_distance_squared") \
					and aerial_full_hits.get(visual.serial, 0) >= AERIAL_NUMBER_FOCUS_MIN_HITS \
					and visual.zombie != closest_aerial_hit[visual.serial].zombie
			if short_number:
				number_opacity = AERIAL_SECONDARY_NUMBER_OPACITY
			visual.zombie.show_deferred_hit(visual, number_opacity, short_number)
		presented += 1
	if presented == _pending_melee_feedback.size():
		_pending_melee_feedback.clear()
	elif presented > 0:
		_pending_melee_feedback = _pending_melee_feedback.slice(presented)

func _visible_splash_area(zombie: LabZombie, view: Rect2) -> float:
	var center := zombie.combat_center()
	if camera.is_position_behind(center) or not view.has_area():
		return 0.0
	var span := view.size.y if camera.keep_aspect == Camera3D.KEEP_HEIGHT else view.size.x
	var pixels_per_meter := span / camera.size
	var dimensions := zombie.contact_capsule_dimensions()
	var projected_up := Vector2(absf(camera.global_basis.x.y), absf(camera.global_basis.y.y))
	var extent := (Vector2.ONE * (dimensions.x + SPLASH_FLASH_BODY_MARGIN) + projected_up * dimensions.y) * pixels_per_meter
	var screen := camera.unproject_position(center)
	var bounds := Rect2(screen - extent, extent * 2.0)
	if view.encloses(bounds):
		return 1.0
	return bounds.intersection(view).get_area() / bounds.get_area()

func _weapon_contact_audio_position(visual: Dictionary, index: int) -> Vector3:
	var point: Vector3 = visual.audio_point
	var closest: float = visual.get("spark_priority_distance_squared", -1.0)
	if closest < 0.0:
		return point
	# Diving hits share a presentation sample and report their distance to the landing center.
	# Use the closest contact for the single weapon cue before playing the individual reactions.
	for i in range(index + 1, _pending_melee_feedback.size()):
		var contact := _pending_melee_feedback[i]
		if contact.serial != visual.serial or contact.time != visual.time:
			break
		var distance: float = contact.get("spark_priority_distance_squared", -1.0)
		if distance >= 0.0 and distance < closest and contact.get("audio_generation", -1) == _impact_audio_generation:
			closest = distance
			point = contact.audio_point
	return point

func _start_contact_light(point: Vector3, serial: int, energy: float, sample_time := -1.0,
		receiver_id := 0) -> void:
	if _light_serial == serial:
		return
	_light_serial = serial
	var idle := not _light_pending and not _impact_light.visible
	var immediate := sample_time < 0.0 and (not _light_pending or _light_sample_time < 0.0)
	if _contact_light_cues.is_empty() and (idle or immediate):
		_set_contact_light(point, energy, sample_time, receiver_id)
		_light_pending = true
		_impact_light.visible = sample_time < 0.0
		return
	_contact_light_cues.append({"point": point, "energy": energy, "time": sample_time, "receiver_id": receiver_id})

func _set_contact_light(point: Vector3, energy: float, sample_time: float, receiver_id: int) -> void:
	_light_peak = energy
	_light_remaining = CONTACT_LIGHT_DURATION
	_light_sample_time = sample_time
	_light_receiver_id = receiver_id
	_impact_light.global_position = point
	_sample_contact_shadows(point)
	_impact_light.light_energy = _light_peak

func _present_contact_light(delta: float) -> void:
	if not _light_pending and not _impact_light.visible and _contact_light_cues.is_empty():
		return
	if _light_pending and not _impact_light.visible and not _impact_origin_clear(_light_receiver_id, _impact_light.global_position):
		_light_pending = false
		_light_sample_time = -1.0
		_light_receiver_id = 0
		_clear_contact_shadows()
	var ready_time: float = player.render_presenter.display_clock + ContactSparks.CONTACT_TIME_EPSILON
	var ready: Dictionary = {}
	# Keep the active light until its replacement can draw. If several
	# impacts share a frame, only the most recently requested ready cue needs the light.
	for index in range(_contact_light_cues.size() - 1, -1, -1):
		var cue := _contact_light_cues[index]
		if not _impact_origin_clear(cue.receiver_id, cue.point):
			_contact_light_cues.remove_at(index)
			continue
		if cue.time > ready_time:
			continue
		if ready.is_empty():
			ready = cue
		_contact_light_cues.remove_at(index)
	if not ready.is_empty():
		if _light_pending and _light_sample_time > ready_time:
			_contact_light_cues.push_front({
				"point": _impact_light.global_position, "energy": _light_peak, "time": _light_sample_time,
				"receiver_id": _light_receiver_id,
			})
		_set_contact_light(ready.point, ready.energy, ready.time, ready.receiver_id)
		_light_pending = false
		_impact_light.show()
	elif _light_pending:
		# The first cue can prepare its shadows while the lamp is still hidden.
		if _light_sample_time <= ready_time:
			_light_pending = false
			_impact_light.show()
	elif _impact_light.visible:
		_light_remaining = maxf(0.0, _light_remaining - delta)
		var decay := _light_remaining / CONTACT_LIGHT_DURATION
		_impact_light.light_energy = _light_peak * decay * decay
		_impact_light.visible = _light_remaining > 0.0
		if not _impact_light.visible:
			_light_sample_time = -1.0
			_clear_contact_shadows()

func _sample_contact_shadows(point: Vector3) -> void:
	if _contact_shadow_probe == null:
		var bounds := SphereShape3D.new()
		bounds.radius = _impact_light.omni_range
		_contact_shadow_probe = PhysicsShapeQueryParameters3D.new()
		_contact_shadow_probe.shape = bounds
		_contact_shadow_probe.collision_mask = 1
		_contact_shadow_probe.exclude = [$Ground.get_rid(), player.get_rid()]
	_contact_shadow_probe.transform = Transform3D(Basis.IDENTITY, point)
	var space := get_world_3d().direct_space_state
	var hits := space.intersect_shape(_contact_shadow_probe, CONTACT_SHADOW_LIMIT)
	var saturated := hits.size() == CONTACT_SHADOW_LIMIT
	if saturated:
		# The physics query can omit a nearby wall when its result fills with small props.
		hits = space.intersect_shape(_contact_shadow_probe, CONTACT_SHADOW_CANDIDATE_LIMIT)
	var samples: Array[Dictionary] = []
	for hit in hits:
		if not hit.collider is StaticBody3D:
			continue
		var sample := _solid_blocker(hit, true)
		if sample.is_empty():
			continue
		if saturated:
			sample.distance_squared = _effect_cover_distance_squared(sample, point)
		samples.append(sample)
	if samples.size() > CONTACT_SHADOW_LIMIT:
		samples.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.distance_squared < b.distance_squared)
	var count := mini(samples.size(), CONTACT_SHADOW_LIMIT)
	for index in count:
		var sample := samples[index]
		if index == _contact_shadow_casters.size():
			var caster := MeshInstance3D.new()
			if _contact_shadow_casters.is_empty():
				_impact_light.shadow_caster_mask = CONTACT_SHADOW_LAYER
				_impact_light.shadow_bias = 0.01
				_impact_light.shadow_normal_bias = 0.1
				$Sun.shadow_caster_mask &= ~CONTACT_SHADOW_LAYER
			caster.layers = CONTACT_SHADOW_LAYER
			caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			caster.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			$CombatEffects.add_child(caster)
			_contact_shadow_casters.append(caster)
		var caster := _contact_shadow_casters[index]
		var mesh := _contact_shadow_mesh(sample.get("cylinder", false))
		if caster.mesh != mesh:
			caster.mesh = mesh
		caster.global_transform = sample.transform.scaled_local(sample.size)
		caster.show()
	for index in range(count, _contact_shadow_casters.size()):
		_contact_shadow_casters[index].hide()
	# Only nearby supported colliders enter the short-lived positional shadow pass.
	_impact_light.shadow_enabled = count > 0

func _contact_shadow_mesh(cylinder: bool) -> Mesh:
	if not cylinder:
		if _contact_box_shadow_mesh == null:
			_contact_box_shadow_mesh = BoxMesh.new()
		return _contact_box_shadow_mesh
	if _contact_cylinder_shadow_mesh == null:
		_contact_cylinder_shadow_mesh = CylinderMesh.new()
		_contact_cylinder_shadow_mesh.height = 1.0
		# A straight-sided caster needs no extra height subdivisions.
		_contact_cylinder_shadow_mesh.rings = 0
		_contact_cylinder_shadow_mesh.radial_segments = 32
	return _contact_cylinder_shadow_mesh

func _clear_contact_shadows() -> void:
	if not _impact_light.shadow_enabled:
		return
	_impact_light.shadow_enabled = false
	for caster in _contact_shadow_casters:
		caster.hide()

func _clear_contact_light() -> void:
	_ground_outline_contact_serial = -1
	_ground_outline_contact_time = -1.0
	$Zombies.present_target_outline(-1, false)
	_clear_weapon_wall_mask()
	if _landing_spark_origin.is_finite():
		_landing_spark_origin = Vector3.INF
		_sample_arc_spark_cover(_landing_spark_origin)
	if _blade_spark_origin.is_finite():
		_blade_spark_origin = Vector3.INF
		_sample_arc_spark_cover(_blade_spark_origin, "blade_")
	if not _pending_melee_contact_fx.is_empty() or not _pending_melee_feedback.is_empty():
		# A reset discards the old pose and transient effects. Show the health
		# already committed by simulation, even if its last cue was pending.
		for zombie in $Zombies.get_children():
			zombie.sync_hit_health()
	_pending_melee_contact_fx.clear()
	_pending_melee_feedback.clear()
	_pending_tool_ground_cues.clear()
	_pending_ground_surface_audio.clear()
	_pending_attack_audio.clear()
	_tool_touchdown.clear()
	_tool_slam_time = -1.0
	_tool_slam_pending = false
	_next_tool_slam.clear()
	if _tool_slam_ring != null:
		_tool_slam_ring.hide()
	_combat_pose_frame = -1
	_previous_blade_serial = -1
	_slam_burst_frame = -1
	_slam_burst_audio = Callable()
	_slam_burst_serial = -1
	_slam_burst_receiver_id = 0
	_pending_landing_sparks.clear()
	_light_serial = -1
	_light_remaining = 0.0
	_light_pending = false
	_contact_light_cues.clear()
	_light_sample_time = -1.0
	_light_receiver_id = 0
	_impact_light.light_energy = 0.0
	_impact_light.hide()
	_clear_contact_shadows()

func _physics_process(_delta: float) -> void:
	if player.position.y < -5.0:
		reset_player()
	var frame := Engine.get_physics_frames()
	if _slam_swing_frame >= 0 and frame >= _slam_swing_frame:
		_slam_swing_frame = -1
		if player.combo.serial == _slam_swing_serial and player.combo.active():
			player.reference_audio.trigger_attack_at_notify("AirAttack", _slam_swing_serial)
	if _slam_audio_frame >= 0 and frame >= _slam_audio_frame:
		_cancel_slam_audio()
		_pending_ground_surface_audio.append({"tick": frame,
			"point": _slam_audio_point, "surface": _slam_audio_surface})

func _input(_event: InputEvent) -> void:
	if not _preset_trial.is_empty():
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if _handle_combat_view_shortcut(event, get_viewport()):
		return
	if event is InputEventKey and event.physical_keycode == KEY_I and event.pressed and not event.echo \
			and player.rifle != null and player.rifle.action.is_empty() and player_health > 0:
		if player.rifle.motion.request_inspection(player):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.physical_keycode == KEY_G and event.pressed and not event.echo \
			and not event.shift_pressed and is_instance_valid(_lab_grass):
		$HUD/MD2GrassToggle.button_pressed = not $HUD/MD2GrassToggle.button_pressed
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.physical_keycode == KEY_T and event.pressed and not event.echo:
		var next_hour: float = TIME_PRESETS[0]
		for preset: float in TIME_PRESETS:
			if preset > showcase.hour:
				next_hour = preset
				break
		showcase.set_hour(next_hour)
		_update_time_label()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.physical_keycode == KEY_V and event.pressed and not event.echo \
			and player.rifle != null and player_health > 0:
		_rifle.cycle_mode()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("reset_test"):
		if player.rifle != null and player_health > 0 and event is InputEventKey and not event.shift_pressed:
			_rifle.begin_reload()
			get_viewport().set_input_as_handled()
			return
		reset_player()
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				camera.size = maxf(MIN_CAMERA_SIZE, camera.size / ZOOM_STEP)
			MOUSE_BUTTON_WHEEL_DOWN:
				camera.size = minf(MAX_CAMERA_SIZE, camera.size * ZOOM_STEP)
			_:
				return
		get_viewport().set_input_as_handled()

func _handle_combat_view_shortcut(event: InputEvent, viewport: Viewport) -> bool:
	if event is InputEventKey and event.physical_keycode == KEY_F1 and event.pressed and not event.echo:
		viewport.set_input_as_handled()
		_toggle_combat_view()
		return true
	return false

func _toggle_combat_view() -> void:
	var hud: CanvasLayer = $HUD
	if hud.visible:
		for popup in _combat_view_popups:
			if popup.visible:
				popup.hide()
	hud.visible = not hud.visible
	$CombatHUD/ViewMode.text = "Xem combat · F1" if hud.visible else "Điều khiển · F1"

func _set_ragdoll_launch(percent: float) -> void:
	$Zombies.ragdoll_launch_multiplier = percent * 0.01
	$HUD/RagdollTuning/Launch/Value.text = "Lực văng ragdoll · %d%%" % roundi(percent)

func _set_ragdoll_gravity(percent: float) -> void:
	$Zombies.ragdoll_gravity_multiplier = percent * 0.01
	$HUD/RagdollTuning/Gravity/Value.text = "Trọng lực ragdoll · %d%%" % roundi(percent)

func _set_ragdoll_lifetime(seconds: float) -> void:
	$Zombies.corpse_lifetime = seconds
	$HUD/RagdollLifetime/Value.text = "Xác biến mất · %.1f s" % seconds

func _set_camera_shake_intensity(percent: float) -> void:
	_shake_intensity = percent * 0.01
	$HUD/CameraShake/Value.text = "Rung camera · %d%%" % roundi(percent)
	if _shake_intensity == 0.0:
		camera.h_offset = 0.0

func _set_hitstop(milliseconds: float) -> void:
	$HUD/Hitstop/Value.text = "Hitstop thử · %d ms" % roundi(milliseconds)
	if is_instance_valid(player):
		player.hitstop_seconds = milliseconds / 1000.0

func _setup_impact_fx_controls() -> void:
	var button: Button = $HUD/ImpactFxButton
	var panel: PanelContainer = $HUD/ImpactFxPanel
	button.visible = _contact_sparks != null or _tool_slam_material != null or $Zombies.health_bars != null
	if not button.visible:
		return
	button.toggled.connect(panel.set_visible)
	var style := panel.get_node("Rows/CombatStyle") as OptionButton
	style.add_item("Phong cách · Neon", 1)
	style.add_item("Phong cách · Gốc", 0)
	style.select(0)
	style.item_selected.connect(_apply_impact_fx_settings.unbind(1))
	var picker := panel.get_node("Rows/ContactSparkQuality") as OptionButton
	picker.add_item("Số tia · Đầy đủ", SparkBudget.FULL)
	picker.add_item("Số tia · Cân bằng", SparkBudget.BALANCED)
	picker.add_item("Số tia · Nhẹ", SparkBudget.LOW)
	picker.add_item("Tia trúng đòn · Tắt", SparkBudget.OFF)
	picker.select(0)
	picker.item_selected.connect(_apply_impact_fx_settings.unbind(1))
	var debris := panel.get_node("Rows/DebrisQuality") as OptionButton
	debris.add_item("Mảnh văng · Gọn", DebrisMode.LIGHT)
	debris.add_item("Mảnh văng · Có va chạm", DebrisMode.COLLIDING)
	debris.add_item("Mảnh văng · Tắt", DebrisMode.OFF)
	debris.select(0)
	debris.disabled = _movement_dust == null
	debris.item_selected.connect(_apply_impact_fx_settings.unbind(1))
	var bars := panel.get_node("Rows/HealthBarMode") as OptionButton
	bars.add_item("Thanh máu · Đầy đủ", HealthBars.Mode.FULL)
	bars.add_item("Thanh máu · Vừa trúng chính", HealthBars.Mode.FOCUSED)
	bars.add_item("Thanh máu · Tự động theo đàn", HealthBars.Mode.AUTOMATIC)
	bars.select(0)
	bars.disabled = $Zombies.health_bars == null
	bars.item_selected.connect(_apply_impact_fx_settings.unbind(1))
	var cover := panel.get_node("Rows/PlayerCover") as OptionButton
	cover.add_item("Làm mờ zombie che nhân vật · Bật", 1)
	cover.add_item("Làm mờ zombie che nhân vật · Tắt", 0)
	cover.select(0)
	cover.item_selected.connect(_apply_impact_fx_settings.unbind(1))
	for row in ["Opacity", "Duration", "RibbonOpacity", "SlamOpacity", "SlamDuration"]:
		var slider := panel.get_node("Rows/" + row + "/Slider") as HSlider
		slider.value_changed.connect(_apply_impact_fx_settings.unbind(1))
	_apply_impact_fx_settings()

func _apply_impact_fx_settings() -> void:
	$Zombies.player_cover_enabled = $HUD/ImpactFxPanel/Rows/PlayerCover.get_selected_id() == 1
	if $Zombies.health_bars != null:
		var mode: int = $HUD/ImpactFxPanel/Rows/HealthBarMode.get_selected_id()
		$Zombies.health_bars.set_mode(mode as HealthBars.Mode)
	var opacity: float = $HUD/ImpactFxPanel/Rows/Opacity/Slider.value
	var duration: float = $HUD/ImpactFxPanel/Rows/Duration/Slider.value
	var style_id: int = $HUD/ImpactFxPanel/Rows/CombatStyle.get_selected_id()
	if style_id >= 0:
		_neon_combat_fx = style_id == 1
	$Zombies.set_neon_surface_flash(_neon_combat_fx)
	var budget: int = $HUD/ImpactFxPanel/Rows/ContactSparkQuality.get_selected_id()
	var spawn_scale: float = SPARK_SPAWN_SCALES.get(budget, 1.0)
	_hit_sparks_enabled = spawn_scale > 0.0
	if _movement_dust != null:
		var debris_mode: int = $HUD/ImpactFxPanel/Rows/DebrisQuality.get_selected_id()
		_movement_dust.detailed_debris = debris_mode == DebrisMode.COLLIDING
		_movement_dust.combat_debris_enabled = debris_mode != DebrisMode.OFF
	$HUD/ImpactFxPanel/Rows/Opacity/Value.text = "Độ rõ tia · %d%%" % roundi(opacity)
	$HUD/ImpactFxPanel/Rows/Duration/Value.text = "Thời gian tia · %d%%" % roundi(duration)
	if _ground_spark_material != null:
		_ground_spark_material.set_shader_parameter(&"opacity_scale", opacity * 0.01)
		_ground_spark_material.set_shader_parameter(&"neon", _neon_combat_fx)
		player.effects.sparks.extra_cull_margin = 0.10 if _neon_combat_fx else 0.0
	player.effects.spark_duration_scale = duration * 0.01
	player.effects.neon_combat = _neon_combat_fx
	if _contact_sparks != null:
		_contact_sparks.set_neon_style(_neon_combat_fx)
		_contact_sparks.set_opacity(opacity * 0.01)
		_contact_sparks.duration_scale = duration * 0.01
		_contact_sparks.set_budget_scale(spawn_scale)
	for projectile: CrossPollinator in [_crossbow, _bow]:
		if projectile != null:
			var palette := NeonPalette.VIOLET if projectile == _bow else NeonPalette.ELECTRIC
			projectile.set_neon_style(_neon_combat_fx, palette)
			projectile.set_impact_spark_quality(opacity * 0.01, duration * 0.01, spawn_scale)
	_apply_weapon_vfx_settings()

func _apply_weapon_vfx_settings() -> void:
	var rows := $HUD/ImpactFxPanel/Rows
	var ribbon: float = rows.get_node("RibbonOpacity/Slider").value
	var slam: float = rows.get_node("SlamOpacity/Slider").value
	var duration: float = rows.get_node("SlamDuration/Slider").value
	rows.get_node("RibbonOpacity/Value").text = "Vệt vũ khí · %d%%" % roundi(ribbon)
	rows.get_node("SlamOpacity/Value").text = "Vòng xung kích · %d%%" % roundi(slam)
	rows.get_node("SlamDuration/Value").text = "Thời gian vòng · %d%%" % roundi(duration)
	_tool_slam_duration_scale = duration * 0.01
	_tool_slam_opacity = slam * 0.01
	if _tool_slam_material != null:
		# A wave takes its style, radius and cover together when it is spawned.
		_tool_slam_material.set_shader_parameter(&"opacity_scale", _tool_slam_opacity)
		if _tool_slam_opacity == 0.0:
			_tool_slam_ring.hide()
	var trail_opacity := ribbon * 0.01
	if _guns.has(_equipped_weapon):
		_apply_field_fx_settings()
	# A fired rocket survives switching to another weapon.
	if _equipped_weapon != Weapon.ROCKET_JUMPER and _rifle != null and _rifle.rocket != null \
			and _rifle.rocket.is_physics_processing():
		_apply_rocket_fx_settings(rows)
	if player.effects != null and player.effects.ribbon != null:
		var blade_ribbon: MeshInstance3D = player.effects.ribbon
		blade_ribbon.visible = trail_opacity > 0.0
		var melee_material := blade_ribbon.material_override
		if melee_material is ShaderMaterial:
			melee_material.set_shader_parameter(&"opacity_scale", trail_opacity)
			melee_material.set_shader_parameter(&"neon", _neon_combat_fx)
		elif melee_material is StandardMaterial3D:
			melee_material.albedo_color = Color(melee_material.albedo_color, trail_opacity)
	for projectile: CrossPollinator in [_crossbow, _bow]:
		if projectile != null:
			projectile.set_trail_opacity(trail_opacity)

func _apply_field_fx_settings() -> void:
	var rows := $HUD/ImpactFxPanel/Rows
	if _rifle.fx != null:
		_rifle.fx.configure(_neon_combat_fx, FIELD_PALETTES[_equipped_weapon],
			rows.get_node("Opacity/Slider").value * 0.01, rows.get_node("Duration/Slider").value * 0.01,
			rows.get_node("RibbonOpacity/Slider").value * 0.01, rows.get_node("DebrisQuality").get_selected_id())
	if _equipped_weapon == Weapon.ROCKET_JUMPER:
		_apply_rocket_fx_settings(rows)

func _on_rocket_ground_burst(ground: Dictionary) -> void:
	var rocket := _rifle.rocket
	var body := ground.collider as CollisionObject3D
	var owner_id := body.shape_find_owner(ground.shape)
	var floor := body.shape_owner_get_owner(owner_id) as CollisionShape3D
	var wave := Transform3D(Basis.IDENTITY, ground.position + Vector3.UP * Rifle.Rocket.WAVE_LIFT)
	# Capture the receiver and blockers once. The melee ring has its own material.
	if floor == null or not _sample_tool_slam_cover(ground.position, wave, floor, rocket.mat, Rifle.Rocket.WAVE_BOUNDS):
		rocket.ring.position.y = -10.0
		rocket._dust_enabled = false
		return
	var clipped := int(rocket.mat.get_shader_parameter("clip_count")) > 0 \
		or int(rocket.mat.get_shader_parameter("blocker_count")) > 0
	if clipped:
		LabGrass._sync_effect_uniforms(rocket.mat, rocket.debris_material, LabGrass.SLAM_COVER_PARAMETERS)
		rocket.debris_material.set_shader_parameter("wave_origin", wave.origin)
		rocket.debris_material.set_shader_parameter("clipped", true)
	if _lab_grass != null and _lab_grass.visible:
		_lab_grass.start_blast(ground.position, rocket.mat if clipped else null)

func _apply_rocket_fx_settings(rows: Node) -> void:
	var budget: int = rows.get_node("ContactSparkQuality").get_selected_id()
	_rifle.rocket.configure_fx(SPARK_SPAWN_SCALES.get(budget, 1.0),
		rows.get_node("Opacity/Slider").value * 0.01, rows.get_node("Duration/Slider").value * 0.01,
		rows.get_node("RibbonOpacity/Slider").value * 0.01,
		rows.get_node("SlamOpacity/Slider").value * 0.01, rows.get_node("SlamDuration/Slider").value * 0.01,
		rows.get_node("DebrisQuality").get_selected_id() != DebrisMode.OFF, _neon_combat_fx)

func _on_casing_landed(point: Vector3, on_fixture: bool, hull: bool, generation: int) -> void:
	if generation == _combat_audio.playback_generation:
		_combat_audio.play_casing(point, "stone" if on_fixture else _floor_surface, hull)

func _setup_audio_mix_controls() -> void:
	var button: Button = $HUD/AudioMixButton
	var panel: PanelContainer = $HUD/AudioMixPanel
	button.visible = _lab_audio_mix != null
	if not button.visible:
		return
	if player.reference_audio != null:
		for voice: AudioStreamPlayer in player.reference_audio.voices:
			voice.bus = _lab_audio_mix.bus_name(LabAudioMix.Layer.WEAPON)
	button.toggled.connect(panel.set_visible)
	for layer: int in MIX_ROWS:
		var row := HBoxContainer.new()
		row.name = MIX_ROWS[layer][0]
		panel.get_node("Rows").add_child(row)
		var label := Label.new()
		label.custom_minimum_size.x = 148.0
		label.add_theme_font_size_override("font_size", 14)
		row.add_child(label)
		var slider := HSlider.new()
		slider.name = "Slider"
		slider.custom_minimum_size.y = 32.0
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.focus_mode = Control.FOCUS_NONE
		slider.step = 5.0
		slider.scrollable = false
		slider.value = 100.0
		slider.value_changed.connect(_set_mix_level.bind(layer, label))
		row.add_child(slider)
		_set_mix_level(slider.value, layer, label)

func _set_mix_level(percent: float, layer: int, label: Label) -> void:
	label.text = "%s · %d%%" % [MIX_ROWS[layer][1], roundi(percent)]
	if layer == WALL_RETURN_LEVEL:
		_combat_audio.reflections.set_level(percent)
		label.tooltip_text = "Phản xạ sớm của cả 5 khẩu súng gần tường đá. Giữ nguyên tiếng súng và đuôi vang."
	else:
		_lab_audio_mix.set_level(layer, percent)

func _setup_ragdoll_physics_controls() -> void:
	var button: Button = $HUD/RagdollPhysicsButton
	var panel: PanelContainer = $HUD/RagdollPhysicsPanel
	button.visible = $HUD/RagdollTuning.visible
	if not button.visible:
		return
	button.toggled.connect(panel.set_visible)
	for name: StringName in RAGDOLL_PHYSICS_ROWS:
		var settings: Array = RAGDOLL_PHYSICS_ROWS[name]
		var row := HBoxContainer.new()
		row.name = name
		panel.get_node("Rows").add_child(row)
		var label := Label.new()
		label.custom_minimum_size.x = 145.0
		label.add_theme_font_size_override("font_size", 14)
		label.text = "%s · 100%%" % settings[0]
		row.add_child(label)
		var slider := HSlider.new()
		slider.name = "Slider"
		slider.custom_minimum_size.y = 32.0
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.focus_mode = Control.FOCUS_NONE
		slider.scrollable = false
		slider.tooltip_text = settings[4] + " Áp dụng từ cú kết liễu tiếp theo."
		slider.min_value = settings[1]
		slider.max_value = settings[2]
		slider.step = 5.0
		slider.value = 100.0
		slider.value_changed.connect(_set_ragdoll_physics.bind(settings[3], settings[0], label))
		row.add_child(slider)

func _set_ragdoll_physics(percent: float, property: StringName, title: String, label: Label) -> void:
	$Zombies.set(property, percent * 0.01)
	label.text = "%s · %d%%" % [title, roundi(percent)]

func _setup_tuning_presets() -> void:
	var button: MenuButton = $HUD/TuningPresets
	button.visible = $HUD/RagdollTuning.visible
	if not button.visible:
		return
	_default_tuning = _capture_tuning()
	var menu := button.get_popup()
	menu.add_item("Lưu ô A", PresetAction.SAVE_A)
	menu.add_item("Nạp ô A", PresetAction.LOAD_A)
	menu.add_item("Lưu ô B", PresetAction.SAVE_B)
	menu.add_item("Nạp ô B", PresetAction.LOAD_B)
	menu.add_item("Khôi phục mặc định", PresetAction.DEFAULTS)
	menu.add_item("Thử lại ô A · Tạo đàn mới", PresetAction.RETRY_A)
	menu.add_item("Thử lại ô B · Tạo đàn mới", PresetAction.RETRY_B)
	menu.about_to_popup.connect(func():
		var embedded := get_tree().current_scene != self
		for action in [PresetAction.RETRY_A, PresetAction.RETRY_B]:
			menu.set_item_disabled(menu.get_item_index(action), embedded))
	menu.id_pressed.connect(_apply_preset_action)

func _capture_tuning() -> Dictionary:
	var settings := {
		"base_zombie": $HUD/BaseZombieToggle.button_pressed,
		"arena_layout": $ArenaFixtures.get_child_count(),
		"md2_grass": $HUD/MD2GrassToggle.button_pressed,
	}
	for key: String in PRESET_RANGES:
		settings[key] = (get_node(PRESET_RANGES[key]) as Range).value
	for key: String in PRESET_OPTIONS:
		settings[key] = (get_node(PRESET_OPTIONS[key]) as OptionButton).get_selected_id()
	return settings

func _merged_tuning(settings: Dictionary) -> Dictionary:
	var values := _default_tuning.merged(settings, true)
	# A preset saved without the Mobile renderer has no render-scale selection.
	if values.render_scale == -1:
		values.render_scale = _default_tuning.render_scale
	return values

func _apply_tuning(settings: Dictionary) -> bool:
	var values := _merged_tuning(settings)
	var problem := _tuning_problem(values)
	if not problem.is_empty():
		$HUD/SpawnStatus.text = problem
		return false
	if not _select_arena_layout(values.arena_layout):
		return false
	for key: String in PRESET_RANGES:
		(get_node(PRESET_RANGES[key]) as Range).value = float(values[key])
	for key: String in PRESET_OPTIONS:
		var picker := get_node(PRESET_OPTIONS[key]) as OptionButton
		if picker.item_count == 0:
			continue
		var index := picker.get_item_index(values[key])
		picker.select(index)
		picker.item_selected.emit(index)
	$HUD/BaseZombieToggle.button_pressed = values.base_zombie
	if _lab_grass != null:
		$HUD/MD2GrassToggle.button_pressed = values.md2_grass
	return true

func _preset_index_available(picker: OptionButton, index: Variant) -> bool:
	return index is int and index >= 0 and index < picker.item_count and not picker.is_item_disabled(index)

func _tuning_problem(values: Dictionary) -> String:
	if not _preset_index_available($HUD/ArenaLayout, values.arena_layout):
		return "Bố cục sân đã lưu hiện không khả dụng."
	if not values.base_zombie is bool:
		return "Thiết lập zombie trong preset không hợp lệ."
	if not values.md2_grass is bool:
		return "Thiết lập cỏ trong preset không hợp lệ."
	for key: String in PRESET_RANGES:
		var value: Variant = values[key]
		if not (value is float or value is int) or not is_finite(float(value)):
			return "Preset có giá trị điều chỉnh không hợp lệ."
	for key: String in PRESET_OPTIONS:
		var picker := get_node(PRESET_OPTIONS[key]) as OptionButton
		if picker.item_count == 0:
			continue
		var id: Variant = values[key]
		var index := picker.get_item_index(id) if id is int else -1
		if not _preset_index_available(picker, index):
			return "Một tùy chọn trong preset hiện không khả dụng."
	return ""

func _preset_skin_index(fixture: Dictionary) -> int:
	var id: Variant = fixture.get("skin", PlayerSkin.MD2)
	if not id is int:
		return -1
	# Older trials keep their gameplay settings with the default appearance.
	if id in [1, 2, 3]:
		id = PlayerSkin.MD2
	if id != PlayerSkin.MD2 and not CUSTOM_SKINS.has(id):
		return -1
	return $HUD/PlayerSkin.get_item_index(id)

func _preset_trial_problem(settings: Dictionary, fixture: Variant) -> String:
	if not fixture is Dictionary:
		return "Không thể đọc thiết lập lượt thử."
	if not _preset_index_available($HUD/Weapon, fixture.get("weapon", Weapon.SABRE)):
		return "Vũ khí đã lưu hiện không khả dụng."
	if not fixture.get("duffel", false) is bool:
		return "Tùy chọn túi trong preset không hợp lệ."
	if fixture.get("duffel", false) and ($HUD/PinkDuffel.disabled or $HUD.Duffel.verified_mesh_path().is_empty()):
		return "Thiếu dữ liệu túi hồng đã lưu."
	if fixture.has("fire_mode"):
		var label: String = _guns.get(fixture.get("weapon", Weapon.SABRE), "")
		if label.is_empty() or not fixture.fire_mode is String:
			return "Chế độ bắn trong preset không hợp lệ."
		var catalog := Rifle.Field.new()
		if not catalog.load_catalog(Rifle.library().path_join("MechanicLab")):
			return "Không đọc được thông số súng đã lưu."
		catalog.profiles[Rifle.Rocket.LABEL] = Rifle.Rocket.STATS
		if not catalog.profiles.has(label):
			return "Không đọc được thông số súng đã lưu."
		if not fixture.fire_mode in catalog.profiles[label].modes:
			return "Súng đã lưu không hỗ trợ chế độ bắn này."
	if not _preset_index_available($HUD/PlayerSkin, _preset_skin_index(fixture)):
		return "Thiếu skin đã lưu."
	var merged := _merged_tuning(settings)
	var problem := _tuning_problem(merged)
	if problem.is_empty() and _wave_has_mossy(merged.crowd_composition, merged.crowd_count) and not $Zombies.prepare_mossy_wave():
		return "Thiếu dữ liệu đàn Mossy."
	return problem

func _apply_preset_action(action: int) -> void:
	if not _preset_trial.is_empty():
		return
	if action == PresetAction.DEFAULTS:
		if _apply_tuning(_default_tuning):
			$HUD/SpawnStatus.text = "Đã khôi phục thiết lập mặc định."
		return
	var slot := "A" if action in [PresetAction.SAVE_A, PresetAction.LOAD_A, PresetAction.RETRY_A] else "B"
	var path := tuning_preset_directory.path_join(slot.to_lower() + ".cfg")
	var config := ConfigFile.new()
	if action in [PresetAction.SAVE_A, PresetAction.SAVE_B]:
		config.set_value("preset", "settings", _capture_tuning())
		var fixture := {
			"weapon": _equipped_weapon, "skin": $HUD/PlayerSkin.get_selected_id(),
			"duffel": $HUD/PinkDuffel.button_pressed,
			"hour": showcase.hour, "zoom": camera.size,
		}
		if _guns.has(_equipped_weapon) and player.rifle != null:
			fixture["fire_mode"] = player.rifle.mode
		config.set_value("preset", "trial", fixture)
		var error := DirAccess.make_dir_recursive_absolute(tuning_preset_directory)
		var staging := "%s.%d.%d.tmp" % [path, OS.get_process_id(), Time.get_ticks_usec()]
		if error == OK:
			error = config.save(staging)
		if error == OK:
			error = DirAccess.rename_absolute(staging, path)
		if error != OK and FileAccess.file_exists(staging):
			DirAccess.remove_absolute(staging)
		$HUD/SpawnStatus.text = ("Đã lưu cấu hình %s." if error == OK else "Không thể lưu cấu hình %s.") % slot
		return
	if not FileAccess.file_exists(path):
		$HUD/SpawnStatus.text = "Ô %s chưa có cấu hình." % slot
		return
	var error := config.load(path)
	var settings: Variant = config.get_value("preset", "settings", null) if error == OK else null
	if settings is Dictionary:
		if action in [PresetAction.RETRY_A, PresetAction.RETRY_B]:
			if get_tree().current_scene != self:
				return
			var trial: Variant = config.get_value("preset", "trial", {})
			var problem := _preset_trial_problem(settings, trial)
			if not problem.is_empty():
				$HUD/SpawnStatus.text = "Ô %s · %s" % [slot, problem]
				return
			_preset_trial = {
				"slot": slot, "settings": settings, "fixture": trial,
				"audio": $HUD/CombatAudioToggle.button_pressed,
			}
			_restart_preset_trial.call_deferred()
		elif _apply_tuning(settings):
			$HUD/SpawnStatus.text = "Đã nạp cấu hình %s." % slot
	else:
		$HUD/SpawnStatus.text = "Không thể đọc cấu hình %s." % slot

func _restart_preset_trial() -> void:
	var packed := load(scene_file_path) as PackedScene
	var replacement := packed.instantiate() if packed != null else null
	if replacement != null:
		replacement.tuning_preset_directory = tuning_preset_directory
		replacement._preset_trial = _preset_trial
		if get_tree().change_scene_to_node(replacement) == OK:
			return
		replacement.free()
	$HUD/SpawnStatus.text = "Không thể bắt đầu lại ô %s." % _preset_trial.slot
	_preset_trial = {}

func _run_preset_trial() -> void:
	var slot: String = _preset_trial.slot
	var input_enabled: bool = player.is_processing_input()
	var unhandled_enabled: bool = player.is_processing_unhandled_input()
	var scripted: bool = player.scripted_input
	player.scripted_input = true
	player.set_process_input(false)
	player.set_process_unhandled_input(false)
	$HUD/TuningPresets.disabled = true
	$HUD/SpawnStatus.text = "Đang chuẩn bị ô %s…" % slot
	var failure := await _prepare_preset_trial(_preset_trial.settings, _preset_trial.fixture)
	player.scripted_input = scripted
	player.set_process_input(input_enabled)
	player.set_process_unhandled_input(unhandled_enabled)
	player.set_physics_process(true)
	$HUD/TuningPresets.disabled = false
	if _preset_trial.audio:
		$HUD/CombatAudioToggle.button_pressed = true
	_preset_trial = {}
	if not failure.is_empty():
		$HUD/SpawnStatus.text = "Ô %s · %s" % [slot, failure]
		return
	$HUD/SpawnStatus.text = "Ô %s sẵn sàng · %d zombie" % [slot, $Zombies.get_child_count()]
	preset_trial_ready.emit(slot)

func _prepare_preset_trial(settings: Dictionary, fixture: Dictionary) -> String:
	if $HUD/SpawnCrowd.disabled or not _apply_tuning(settings):
		return "Thiếu dữ liệu để dựng lại sân hoặc đàn zombie."
	for key in ["crowd_count", "crowd_composition", "zombie_animation", "floor_surface"]:
		if settings.has(key) and settings[key] != get_node(PRESET_OPTIONS[key]).get_selected_id():
			return "Thiết lập đã lưu hiện không khả dụng."
	for tick in 20:
		if player.has_ground_support():
			break
		await get_tree().physics_frame
	if not player.has_ground_support():
		return "Player chưa chạm đất."
	var weapon: Variant = fixture.get("weapon", Weapon.SABRE)
	if not _preset_index_available($HUD/Weapon, weapon):
		return "Vũ khí đã lưu hiện không khả dụng."
	$HUD/Weapon.select(weapon)
	_select_weapon(weapon)
	if _equipped_weapon != weapon:
		return "Không tải được vũ khí đã lưu."
	if fixture.has("fire_mode"):
		if player.rifle == null or not player.rifle.restore_fire_mode(fixture.fire_mode):
			return "Không khôi phục được chế độ bắn."
	var skin_index := _preset_skin_index(fixture)
	if not _preset_index_available($HUD/PlayerSkin, skin_index):
		return "Thiếu skin đã lưu."
	$HUD/PlayerSkin.select(skin_index)
	var skin: int = $HUD/PlayerSkin.get_item_id(skin_index)
	_select_skin(skin)
	if _selected_skin != skin:
		return "Không tải được skin đã lưu."
	var worn: bool = fixture.get("duffel", false)
	$HUD/PinkDuffel.button_pressed = worn
	if $HUD/PinkDuffel.button_pressed != worn:
		return "Không khôi phục được túi hồng."
	var hour: Variant = fixture.get("hour")
	if (hour is float or hour is int) and is_finite(float(hour)) and hour >= 0.0 and hour < 24.0:
		showcase.set_hour(float(hour))
		_update_time_label()
	var zoom: Variant = fixture.get("zoom")
	if (zoom is float or zoom is int) and is_finite(float(zoom)):
		camera.size = clampf(float(zoom), MIN_CAMERA_SIZE, MAX_CAMERA_SIZE)
	# Keep every actor at its spawn pose until the same starting wave is ready.
	player.set_physics_process(false)
	var group: Node = $Zombies
	var hold := func(zombie: Node):
		if zombie.is_node_ready():
			zombie.set_physics_process(false)
		else:
			zombie.ready.connect(zombie.set_physics_process.bind(false), CONNECT_ONE_SHOT)
	group.child_entered_tree.connect(hold)
	group.set_trial_skin_order(true)
	_start_crowd_spawn()
	while _crowd_spawns_left > 0:
		await get_tree().process_frame
	group.set_trial_skin_order(false)
	group.child_entered_tree.disconnect(hold)
	if group.get_child_count() != _crowd_spawn_total:
		for zombie in group.get_children():
			zombie.queue_free()
		return "Không tạo được đủ zombie cho lượt thử."
	await get_tree().physics_frame
	for zombie in group.get_children():
		zombie.set_physics_process(true)
	return ""

func _spawn_one_zombie(base_health: bool) -> bool:
	var facing := Basis(Vector3.UP, player.visual.rotation.y)
	return $Zombies.spawn(player, facing, $CombatEffects, base_health)

func _spawn_zombie() -> void:
	if _spawn_one_zombie($HUD/BaseZombieToggle.button_pressed):
		if _crowd_spawns_left == 0:
			$HUD/SpawnStatus.text = ""
	else:
		$HUD/SpawnStatus.text = "Không thể tạo zombie. Kiểm tra dữ liệu MD2 Research và chỗ trống."

func _can_prewarm_baby_zombie() -> bool:
	# Count corpses as well: the last hit can start a full crowd of ragdolls.
	if _is_spawning_mixed_crowd():
		return true
	return _crowd_spawns_left == 0 and $Zombies.get_child_count() < CROWD_PREWARM_PAUSE_COUNT

func _is_spawning_mixed_crowd() -> bool:
	return _crowd_spawns_left > 0 and _crowd_mixed

func _spawn_mossy() -> void:
	if $HUD/SpawnMossy.disabled or player_health == 0:
		return
	var facing := Basis(Vector3.UP, player.visual.rotation.y)
	if not $Zombies.spawn(player, facing, $CombatEffects, $HUD/BaseZombieToggle.button_pressed, false, true):
		$HUD/SpawnStatus.text = "Kiểm tra bộ Mossy Zombie trong Blender BackUp và chỗ trống."
	elif not _combat_audio.prepare_mossy():
		$HUD/SpawnStatus.text = "Thiếu âm thanh Mossy B. Đang dùng âm thanh zombie thường."
	elif _crowd_spawns_left == 0:
		$HUD/SpawnStatus.text = ""

func _spawn_baby_zombie() -> void:
	if $HUD/SpawnBabyZombie.disabled or player_health == 0:
		return
	var facing := Basis(Vector3.UP, player.visual.rotation.y)
	if $Zombies.spawn(player, facing, $CombatEffects, true, true):
		if _crowd_spawns_left == 0:
			$HUD/SpawnStatus.text = ""
	else:
		$HUD/SpawnStatus.text = "Không thể tạo Baby Zombie. Kiểm tra dữ liệu MD2 Research và chỗ trống."

func _set_crowd_spawn_label(index: int) -> void:
	$HUD/SpawnCrowd.text = "Spawn %d zombie" % $HUD/CrowdSpawnCount.get_item_id(index)

static func _wave_has_mossy(composition: int, count: int) -> bool:
	return composition == CrowdComposition.MOSSY or (composition == CrowdComposition.ALL_TYPES and count >= LabZombieGroup.MIXED_CROWD_BABY_INTERVAL)

func _preload_wave_audio() -> void:
	# A real press gives the worker a head start before release. Presets
	# can still invoke _start_crowd_spawn directly without an input event.
	if _wave_has_mossy($HUD/CrowdComposition.get_selected_id(), $HUD/CrowdSpawnCount.get_selected_id()):
		_combat_audio.queue_mossy()

func _start_crowd_spawn() -> void:
	if $HUD/SpawnCrowd.disabled or player_health == 0:
		return
	var count: int = $HUD/CrowdSpawnCount.get_selected_id()
	if count <= 0:
		return
	var composition: int = $HUD/CrowdComposition.get_selected_id()
	_crowd_mossy = _wave_has_mossy(composition, count)
	if _crowd_mossy:
		if not $Zombies.prepare_mossy_wave():
			_crowd_spawn_total = -1
			$HUD/SpawnStatus.text = "Thiếu dữ liệu đàn Mossy."
			return
		_combat_audio.queue_mossy()
		_mossy_audio_ready = false
	_crowd_spawn_total = count
	_crowd_spawns_left = count
	_crowd_base_health = $HUD/BaseZombieToggle.button_pressed
	_crowd_mixed = composition in [CrowdComposition.MIXED, CrowdComposition.ALL_TYPES] \
		and count >= LabZombieGroup.MIXED_CROWD_BABY_INTERVAL
	$HUD/SpawnCrowd.disabled = true
	$HUD/CrowdSpawnCount.disabled = true
	$HUD/CrowdComposition.disabled = true
	$HUD/SpawnStatus.text = "Đang chuẩn bị Baby Zombie cho đàn…" if _crowd_mixed and not $Zombies.has_baby_spawn_assets() \
		else "Đang tạo zombie… 0/%d" % count

func _spawn_crowd_frame() -> void:
	if _crowd_mixed and not $Zombies.has_baby_spawn_assets():
		if not $Zombies.baby_assets_preparing:
			_stop_crowd_spawn()
			$HUD/SpawnStatus.text = "Thiếu dữ liệu Baby Zombie. Kiểm tra thư mục MD2 Research."
		return
	if _crowd_mossy and _crowd_spawns_left == _crowd_spawn_total:
		if _combat_audio.mossy_loading():
			return
		_mossy_audio_ready = _combat_audio.prepare_mossy()
	var deadline := Time.get_ticks_usec() + CROWD_SPAWN_BUDGET_USEC
	var facing := Basis(Vector3.UP, player.visual.rotation.y)
	var limit := mini(_crowd_spawns_left, CROWD_SPAWN_LIMIT_PER_FRAME)
	var spawned_so_far := _crowd_spawn_total - _crowd_spawns_left
	var mixed_offset := spawned_so_far if _crowd_mixed else -1
	var batch: Dictionary = $Zombies.spawn_batch(player, facing, $CombatEffects, _crowd_base_health, limit, deadline, mixed_offset, _crowd_mossy)
	_crowd_spawns_left -= int(batch.count)
	var created := _crowd_spawn_total - _crowd_spawns_left
	if batch.blocked:
		_stop_crowd_spawn()
		$HUD/SpawnStatus.text = "Đã tạo %d/%d zombie. Hãy kiểm tra chỗ trống hoặc dữ liệu MD2." % [created, _crowd_spawn_total]
		return
	if _crowd_spawns_left == 0:
		_stop_crowd_spawn()
		if _crowd_mossy:
			if _crowd_mixed:
				var each := floori(float(created) / LabZombieGroup.MIXED_CROWD_BABY_INTERVAL)
				$HUD/SpawnStatus.text = "Đã tạo %d zombie, gồm %d Mossy và %d Baby." % [created, each, each]
			else:
				$HUD/SpawnStatus.text = "Đã tạo %d Mossy." % created
			if not _mossy_audio_ready:
				$HUD/SpawnStatus.text += " Đang dùng âm thanh zombie thường."
		elif _crowd_mixed:
			var babies := floori(float(created) / LabZombieGroup.MIXED_CROWD_BABY_INTERVAL)
			$HUD/SpawnStatus.text = "Đã tạo %d zombie, gồm %d Baby." % [created, babies]
		else:
			$HUD/SpawnStatus.text = "Đã tạo %d zombie." % created
	else:
		$HUD/SpawnStatus.text = "Đang tạo zombie… %d/%d" % [created, _crowd_spawn_total]

func _stop_crowd_spawn() -> void:
	if _crowd_spawns_left > 0:
		$HUD/SpawnStatus.text = ""
	_crowd_spawns_left = 0
	$HUD/SpawnCrowd.disabled = $HUD/SpawnZombie.disabled or player_health == 0
	$HUD/CrowdSpawnCount.disabled = $HUD/SpawnCrowd.disabled
	$HUD/CrowdComposition.disabled = $HUD/SpawnCrowd.disabled

func _drop_player(height: float) -> void:
	if player_health == 0:
		return
	if player.drop_for_lab(height):
		$HUD/SpawnStatus.text = ""
	else:
		$HUD/SpawnStatus.text = "Chờ player chạm đất để thử lại."

func _on_player_hit(amount: float) -> void:
	if player_health == 0 or amount <= 0:
		return
	var lost := minf(player_health, amount)
	player_health -= lost
	$CombatHUD/PlayerHealth.text = "%s / %d HP" % [DamageFeedback.amount_text(player_health), MAX_PLAYER_HEALTH]
	_combat_audio.player_hurt()
	_show_player_hit(lost)
	if player_health == 0:
		_combat_audio.player_defeated()
		_stop_crowd_spawn()
		player.enter_lab_defeat()
		# The popup captures keyboard input while it is open, including R.
		$HUD/Weapon.get_popup().hide()
		$HUD/PlayerSkin.get_popup().hide()
		$HUD/CrowdSpawnCount.get_popup().hide()
		$HUD/CrowdComposition.get_popup().hide()
		$HUD/Weapon.disabled = true
		$HUD/PlayerSkin.disabled = true
		$CombatHUD/Defeat.show()

func _show_player_hit(lost: float) -> void:
	if _player_overlays.is_empty():
		for mesh: MeshInstance3D in _player_flash_meshes:
			_player_overlays[mesh] = mesh.material_overlay
			mesh.material_overlay = _player_flash_material
	for mesh: MeshInstance3D in _player_overlays:
		mesh.set_instance_shader_parameter(&"player_hit_flash", 1.0)
	_player_flash_remaining = PLAYER_HIT_FLASH_DURATION
	_player_flash_pending = true
	# Several physics ticks can run before the next frame is drawn.
	var tick := Engine.get_physics_frames()
	if _player_damage_tick != tick:
		_queue_player_damage()
		_player_damage_tick = tick
	if _pending_player_damage == 0:
		_player_damage_origin = player.global_position + Vector3.UP * 2.32
	_pending_player_damage += lost

func _queue_player_damage() -> void:
	if _pending_player_damage == 0:
		return
	_player_damage_batches.append({"amount": _pending_player_damage, "origin": _player_damage_origin})
	_pending_player_damage = 0

func _present_player_damage() -> void:
	_queue_player_damage()
	if _player_damage_batches.is_empty():
		return
	var view := camera.global_basis
	var pixel_size := DamageNumbers.NUMBER_PIXEL_SIZE * DamageNumbers.direct_glyph_scale(camera)
	var same_frame := _player_damage_batches.size() > 1
	var occupied: Array[Rect2] = []
	for number: Node3D in _player_damage_numbers.get_children():
		if not number.is_queued_for_deletion():
			var glyph := number.get_child(0) as Sprite3D
			var bounds := _player_damage_footprint(float(number.get_meta("amount")), number.global_position, view, glyph.pixel_size)
			# Earlier tweens can advance again before the new glyph gets its first draw.
			occupied.append(bounds.grow(PLAYER_DAMAGE_IN_FLIGHT_MARGIN))
	occupied.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.y < b.position.y)
	var glyphs: Array[Texture2D] = $Zombies.damage_digits()
	for batch in _player_damage_batches:
		var lateral := view.x * (1.0 if _player_hit_serial % 2 == 0 else -1.0)
		_player_hit_serial += 1
		var origin: Vector3 = batch.origin
		if same_frame or not occupied.is_empty():
			origin = _separate_player_damage(batch.amount, origin, lateral, view, occupied, same_frame, pixel_size)
		var tween := DamageFeedback.spawn_number(batch.amount, glyphs, _player_damage_numbers,
			origin, lateral, PLAYER_DAMAGE_TINT, PLAYER_DAMAGE_DRAW_PRIORITY, pixel_size)
		if tween != null:
			# The current frame's delta can include time before the hit.
			tween.pause()
			get_tree().process_frame.connect(tween.play, CONNECT_ONE_SHOT)
	_player_damage_batches.clear()

func _player_damage_footprint(amount: float, center: Vector3, view: Basis, pixel_size: float) -> Rect2:
	var width := DamageFeedback.DamageNumbers.DIGIT_SIZE \
		+ (DamageFeedback.amount_text(amount).length() - 1) * DamageFeedback.DamageNumbers.DIGIT_ADVANCE
	var size := Vector2(width, DamageFeedback.DamageNumbers.DIGIT_SIZE) \
		* (pixel_size * DamageNumbers.LAYOUT_POP_SCALE)
	return Rect2(Vector2(center.dot(view.x), center.dot(view.y)) - size * 0.5, size)

func _separate_player_damage(amount: float, origin: Vector3, lateral: Vector3, view: Basis,
		occupied: Array[Rect2], same_frame: bool, pixel_size: float) -> Vector3:
	# Place the new billboard without moving numbers already in flight.
	var side := lateral.dot(view.x)
	var center := origin + lateral * DamageFeedback.NUMBER_START_SIDE_OFFSET
	var footprint := _player_damage_footprint(amount, center, view, pixel_size)
	var start := footprint.position
	if same_frame:
		footprint.position.x += side * (footprint.size.x * 0.5 + PLAYER_DAMAGE_GLYPH_GAP \
			- DamageFeedback.NUMBER_START_SIDE_OFFSET)
	var preferred_x := footprint.position.x
	# A small outward step usually preserves the hit height. Keep larger
	# groups close to the character by allowing the overflow to rise instead.
	for _attempt in occupied.size():
		var before := footprint.position.x
		for earlier in occupied:
			if footprint.intersects(earlier.grow(PLAYER_DAMAGE_GLYPH_GAP)):
				footprint.position.x = earlier.end.x + PLAYER_DAMAGE_GLYPH_GAP if side > 0.0 \
					else earlier.position.x - footprint.size.x - PLAYER_DAMAGE_GLYPH_GAP
		if is_equal_approx(footprint.position.x, before):
			break
		if absf(footprint.position.x - preferred_x) > PLAYER_DAMAGE_MAX_SIDE_ADJUSTMENT:
			footprint.position.x = preferred_x
			break
	for earlier in occupied:
		if footprint.intersects(earlier.grow(PLAYER_DAMAGE_GLYPH_GAP)):
			footprint.position.y = earlier.end.y + PLAYER_DAMAGE_GLYPH_GAP
	var index := occupied.size()
	while index > 0 and footprint.position.y < occupied[index - 1].position.y:
		index -= 1
	occupied.insert(index, footprint)
	var offset := footprint.position - start
	return origin + view.x * offset.x + view.y * offset.y

func _clear_player_flash() -> void:
	for mesh: MeshInstance3D in _player_overlays:
		mesh.set_instance_shader_parameter(&"player_hit_flash", 0.0)
		mesh.material_overlay = _player_overlays[mesh]
	_player_overlays.clear()
	_player_flash_remaining = 0.0
	_player_flash_pending = false

func reset_player() -> void:
	_foot_contact_tick = -1
	_landing_contact_tick = -1
	if player_health == 0:
		player.is_dead = false
		player.set_process_input(true)
		player.set_process_unhandled_input(true)
		$CombatHUD/Defeat.hide()
		$HUD/Weapon.disabled = _weapon_mesh == null or not player.combo.native_enabled
		$HUD/PlayerSkin.disabled = false
	player_health = MAX_PLAYER_HEALTH
	_stop_crowd_spawn()
	$CombatHUD/PlayerHealth.text = "%d / %d HP" % [player_health, MAX_PLAYER_HEALTH]
	_clear_player_flash()
	_pending_player_damage = 0
	_player_damage_batches.clear()
	if _player_damage_numbers != null:
		for number: Node3D in _player_damage_numbers.get_children():
			number.hide()
			number.queue_free()
	_clear_camera_shake()
	_clear_contact_light()
	if _combat_audio != null:
		_combat_audio.reset()
	if _zombie_step_dust != null:
		_zombie_step_dust.clear()
	if _crossbow != null:
		_crossbow.reset()
	if _rifle != null:
		_rifle.reset(true)
	if _bow != null:
		_bow.reset()
	for zombie in $Zombies.get_children():
		zombie.sync_hit_health()
	player.position = SPAWN
	player.velocity = Vector3.ZERO
	player.clear_braking_contact()
	if player.has_method("cancel_jump"):
		player.cancel_jump()
	if _movement_audio != null:
		_movement_audio.reset_contacts()
	player.reset_physics_interpolation()
	_camera_support_height = 0.0
	_camera_frame_height = 0.0
	camera.position = CAMERA_OFFSET
