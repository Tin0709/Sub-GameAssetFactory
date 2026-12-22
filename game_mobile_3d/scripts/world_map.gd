extends Node3D
## Authored schematic layout; visual optimization never changes the source cells.
const DATA := "res://assets/maps/world_map/runtime.json"
const CAMERA_OFFSET := Vector3(12,15,16)
const CAMERA_SIZE_DEFAULT := 14.5
const CAMERA_SIZE_MIN := 6.0
const CAMERA_SIZE_MAX := 42.0
const CAMERA_ZOOM_STEP := 1.15
const CUTAWAY_BLEND_SPEED := 9.0
# Extend the orthographic depth range past the view origin for foreground cliffs.
const GAMEPLAY_CAMERA_NEAR := -8.0
const GROVE_REVIEW := preload("res://scripts/world_map_grove.gd")
const MovementDust := preload("res://scripts/mechanic_lab_movement_dust.gd")
const MovementWind := preload("res://scripts/mechanic_lab_movement_wind.gd")
const CombatAudio := preload("res://scripts/mechanic_lab_combat_audio.gd")
const JUMP_REVIEW_PLAYER = preload("res://scenes/characters/CuboidPlayerJumpGifV004.tscn")
const RoofRevealRegion = preload("res://scripts/roof_reveal_region.gd")
const BuildingReveal = preload("res://scripts/building_reveal.gd")
const LocalMistRegion = preload("res://scripts/local_mist_region.gd")
const MistSkyField = preload("res://scripts/mist_sky_field.gd")
const RegionalSkyRegion = preload("res://scripts/regional_sky_region.gd")
const SceneLightingMix = preload("res://scripts/scene_lighting_mix.gd")
const BiomeGraphicsProfile = preload("res://scripts/biome_graphics_profile.gd")
const BiomeGraphics = preload("res://scripts/biome_graphics.gd")
const LocalDiffuseRegion = preload("res://scripts/local_diffuse_region.gd")
const LocalDiffuseField = preload("res://scripts/local_diffuse_field.gd")
const CanopyPlayerCue = preload("res://scripts/world_map_canopy_player_cue.gd")
@export_file("*.json") var map_layout_path := DATA
## Assign a graphics resource independently of the imported layout.
@export var biome_graphics: BiomeGraphicsProfile
## Use the local Overworld rig and skin picker on an imported map in the editor.
## Exported builds and device reviews always retain the portable controller.
@export var preview_overworld_player := false
## Hide isolated flat spans on four posts when entering or walking behind them.
## Explicit roof regions take precedence. Applies to imported Mobile layouts.
@export var auto_reveal_open_spans := true
## Prefer a valid spawn outside the marked buildings. Fall back to the
## original spawn when the layout has no suitable outdoor column.
@export var prefer_exterior_spawn := false
## Optional per-floor roof masks. First matching interior wins.
@export var roof_reveal_regions: Array[RoofRevealRegion] = []
## Imported tree crowns in world metres. Leaf block centres inside these
## boxes stay with the tree even when they overlap a roof reveal region.
@export var tree_canopy_regions: Array[AABB] = []
## Optional ground-level sky coverage baked from the selected block layout.
@export var near_wall_coverage: Texture2D
@export var near_wall_layout_sha256 := ""
## Four corner weights per ground cell, baked from stone surfaces in this layout.
@export var stone_shelf_corners: Texture2D
@export var stone_shelf_layout_sha256 := ""
## Optional sky-occlusion lattice baked for this layout.
@export var mist_sky_field: MistSkyField
## Optional world XZ centre and inner/outer radii of one rear mist lighting region.
@export var mist_rear_ambient_region := Vector4.ZERO
## Optional terrain visibility for portable mist. Loaded only by that renderer path.
@export_file("*.res") var terrain_mist_visibility_path := ""
## Optional directional mist light for the imported terrain and leaf layout.
@export_file("*.res") var terrain_sunlit_mist_path := ""
@export_file("*.res") var terrain_penumbra_path := ""
@export_file("*.res") var terrain_irradiance_path := ""
@export var comparison_biomes: Array[BiomeGraphicsProfile] = []
## Graphics budget for portable biomes. The Forest reference keeps its existing settings.
@export var biome_quality: BiomeGraphics.Quality = BiomeGraphics.Quality.FULL
## Optional world XZ. The light seats itself on the imported terrain.
@export var biome_path_fixture_xz := Vector2.INF
## World Y in free space above the desired floor. Infinity keeps the highest surface.
@export var biome_path_fixture_probe_y := INF
## Optional private ForestA1 lamppost placement and rotation. The biome controls the light phase.
@export var biome_path_lamp_xz := Vector2.INF
@export var biome_path_lamp_yaw_degrees := 0.
## World Y in free space above the desired floor. A blocked post yields to the low fixture.
@export var biome_path_lamp_probe_y := INF
## Rotate the two halves of the player shadow map to keep their join off visible stair treads.
## This affects shadow projection only. Check the result on each layout at night.
@export_range(0., 180., 1., "degrees") var biome_lantern_shadow_yaw_degrees := 0.
@export_group("Biome map overrides", "biome_")
## Starting hour on portable maps. Use -1 to inherit the preset.
@export_range(-1., 24., .25) var biome_start_hour := -1.
## Starting cloud coverage on portable maps. Use -1 to inherit the preset.
@export_range(-1., 1., .01) var biome_start_overcast := -1.
## World Y in metres for height-based air on portable maps. INF uses the spawn elevation.
@export var biome_atmosphere_base_y := INF
@export_group("")
var biome_controller: BiomeGraphics

## Scene placement only. The renderer skips this layer when the map layout changes.
@export var distant_terrain_origin := Vector3.INF
@export var distant_terrain_layout_sha := ""
## Optional terrain shadow cache relative to the local research directory.
@export var far_terrain_shadow_cache := ""
@export var cliff_vista_origin := Vector3.INF
@export var cliff_vista_scale := Vector3.ONE
@export var cliff_vista_mesh_anchor := Vector3.ZERO
@export var cliff_vista_sections: PackedStringArray
@export_range(0, 80) var cliff_relief_reach := 0
@export var cliff_relief_tree_sites: PackedVector2Array
## A verified support and sky bake relative to the private research folder.
@export var playable_terrace_profile := ""
@export var playable_terrace_sha256 := ""
## Private stone placement. Leave the anchor unset on maps without this prop.
@export var playable_boulder_xz := Vector2.INF
@export var playable_boulder_yaw_degrees := 0.
@export var playable_boulder_layout_sha := ""
## X, Z, yaw in degrees, source mesh variant. Each rock must sit on an intact level patch.
@export var basin_boulder_placements: PackedVector4Array
## X, Z, yaw in degrees and ForestA1 moss variant. Empty on maps without ledge moss.
@export var forest_moss_placements: PackedVector4Array
## X, Z, yaw in degrees and ForestA1 understory variant. Empty outside configured maps.
@export var forest_understory_placements: PackedVector4Array
## Optional ForestA1 plant replacements keyed by world grass cell.
@export var forest_fern_cells: PackedVector2Array
## World grass cell X/Z and the index of a verified fern variant.
@export var forest_fern_variants: PackedVector3Array
## Optional authored PlainsA1 meadow cells for this terrain layout.
@export_file("*.json") var plains_planting_path := ""
## Optional ForestA1 wall vine anchors, stored as world X, Z, and outward yaw in degrees.
@export var forest_wall_vine_placements: PackedVector3Array
## Metres of render-only foothills beyond the map, with an optional private Forest shape.
@export_range(0, 48) var exterior_ground_reach := 0

@export var local_mist_region: LocalMistRegion
@export var alternate_mist_region: LocalMistRegion
@export var additional_mist_region: LocalMistRegion
@export var night_mist_region: LocalMistRegion
@export var regional_sky_region: RegionalSkyRegion
@export var local_diffuse_region: LocalDiffuseRegion
@export var additional_local_diffuse_region: LocalDiffuseRegion
@export var local_diffuse_field: LocalDiffuseField
## Centre X/Z and radius X/Z of the late-day stone highlight adjustment.
@export var stone_sunset_region := Vector4.ZERO
@export var scene_lighting_mix: SceneLightingMix
@export var additional_lighting_mixes: Array[SceneLightingMix] = []
## Optional origins for the 2 m private Sculk vein meshes, on flat terrain.
@export var sculk_surface_sites: PackedVector2Array
## Optional second position for the fixed forest light, relative to its base anchor.
@export var forest_path_light_offset := Vector2.ZERO
## Optional position for the editor-only decorative Forest emission reference.
@export var forest_replay_site := Vector2.INF
@export var forest_replay_steps_site := Vector2.INF
## Optional, map-specific terrain-light bake relative to the private research folder.
@export var forest_replay_surface_path := ""
@export var forest_replay_surface_sha256 := ""
@export var forest_replay_surface_map_sha256 := ""
@export var forest_replay_surface_origin := Vector3.ZERO
@export var forest_replay_surface_extent := Vector3i.ZERO
@export var forest_replay_surface_source := Vector3.INF
## Optional translation in the two axes of the projected sunlight plane.
@export var projected_sun_shift := Vector2.ZERO
## Optional center X/Z and inner/outer radius in world metres for the projected mask.
@export var projected_sun_local_region := Vector4.ZERO
## Local translation in the two axes of the projected sunlight plane.
@export var projected_sun_local_shift := Vector2.ZERO
## XZ center and inner/outer radii in metres for a local break in projected shade.
@export var projected_path_recovery_region := Vector4.ZERO
## Optional verified, editor-only extension of the directional fog atlas.
@export var directional_air_region_profile := ""
@export var directional_air_region_sha256 := ""
## Optional placement and matched lighting fields for the private Forest.
@export var forest_preferred_layout_profile := ""
@export var forest_preferred_layout_sha256 := ""
@export var forest_canopy_extension_profile := ""
@export var forest_canopy_extension_sha256 := ""
@export var plains_shrub_sky_profile := ""
@export var plains_shrub_sky_sha256 := ""
@export var east_air_profile := ""
@export var east_air_profile_sha256 := ""
## Optional directional lighting for this placement, relative to the research directory.
@export var afternoon_lighting_profile := ""
@export var afternoon_lighting_sha256 := ""
## Optional calibration for the west directional-air atlas in the verified lighting profile.
@export var afternoon_west_air_payload := ""
@export var afternoon_west_air_sha256 := ""
## Optional additional actor ground-return field for the same afternoon directions and layout.
@export var afternoon_east_actor_profile := ""
@export var afternoon_east_actor_sha256 := ""
@export var forest_road_layout_profile := ""
@export var forest_road_layout_sha256 := ""
@export var terrain_canopy_sky_profile := ""
@export var terrain_canopy_sky_sha256 := ""
@export var forest_basin_layout_profile := ""
@export var forest_basin_layout_sha256 := ""
## Previous verified placement for research workspaces missing the current bake.
@export var forest_basin_fallback_profile := ""
@export var forest_basin_fallback_sha256 := ""
## Optional actor bounce field baked against the selected layout's directional atlas.
@export var local_actor_bounce_profile := ""
@export var local_actor_bounce_sha256 := ""

var runtime: Dictionary
var geometry
var columns: Dictionary = {}
var solid_intervals: Dictionary = {}
var spawn_position := Vector3.ZERO
var map_ready := false
var view_mode := "gameplay"
var build_msec := 0
var border_bodies: Array[StaticBody3D] = []
var look
var grove: Node3D
var presentation: Node
var ambient: Node
var actor_fill: Node
var terrain_sky: Node
var terrain_light: Node
var player_light:Node
var canopy_player_cue: Node
var vegetation_visible:=true
var showcase: Node
var far_shadow_review: Node
var heavy_landing_audio: CombatAudio
var _camera_ground_y := NAN
var _camera_size_target := CAMERA_SIZE_DEFAULT
var _camera_zooming := false
var _cutaway_visibility := 0.
var _extended_camera_depth := true
@onready var _original_camera_near: float = $Camera3D.near
@onready var player: CharacterBody3D = $Actors/Player

func _enter_tree() -> void:
	presentation=load("res://scripts/world_map_presentation.gd").new()
	presentation.name="RenderPresentation"
	add_child(presentation);presentation.begin(self)
	# Swap before child _ready callbacks. A nested inherited scene replacement
	# leaves the previous Player orphaned in Godot 4.7; free it explicitly.
	var actors: Node=$Actors
	var previous: Node3D=actors.get_node("Player")
	var index:=previous.get_index()
	showcase=load("res://scripts/world_map_showcase.gd").new()
	showcase.name="UnifiedShowcase";add_child(showcase)
	var portable := _uses_portable_biome()
	var preview := portable and preview_overworld_player and OS.has_feature("editor") and not is_device_review()
	var replacement: Node3D = showcase.make_player(not portable, preview)
	if showcase.private_primary or replacement.has_method("showcase_display_position"):
		for service:String in ["Combat","SpawnDirector"]:
			var old:=get_node_or_null(service)
			if old!=null:remove_child(old);old.free()
	replacement.name=previous.name;replacement.transform=previous.transform
	actors.remove_child(previous);previous.free()
	actors.add_child(replacement);actors.move_child(replacement,index)

func _ready() -> void:
	# A partial private installation can fail rig or motion validation in _ready.
	# Fall back before presentation, lights or settings acquire the player.
	if _uses_portable_biome() and player.get("primary_ready") == false:
		var previous := player
		player = showcase.make_player(false)
		player.name = previous.name
		player.transform = previous.transform
		$Actors.remove_child(previous)
		previous.free()
		$Actors.add_child(player)
		push_warning("Overworld preview unavailable. Using the portable map player.")
	process_physics_priority=2
	var started:=Time.get_ticks_msec()
	$WorldEnvironment.environment=$WorldEnvironment.environment.duplicate()
	$Ground.collision_layer=0
	$Ground/CollisionShape3D.disabled=true
	if has_node("Combat"):$Combat.combat_enabled=false
	if has_node("SpawnDirector"):
		$SpawnDirector.enabled=false
		$SpawnDirector.set_physics_process(false)
	if player.has_node("Pistol"):player.get_node("Pistol").enabled=false
	$HUD/Status.hide()
	get_viewport().msaa_3d=Viewport.MSAA_2X
	if not FileAccess.file_exists(map_layout_path):
		abort_map("Missing World Map package");return
	var parsed=JSON.parse_string(FileAccess.get_file_as_string(map_layout_path))
	if not parsed is Dictionary or parsed.get("schema_version")!=1:
		abort_map("Unsupported World Map package");return
	runtime=parsed
	geometry=load("res://scripts/world_map_geometry.gd").new()
	geometry.name="AuthoredWorld"
	add_child(geometry)
	var batch_sparse_vegetation := _uses_portable_biome() and RenderingServer.get_current_rendering_method() == "mobile"
	geometry.roof_regions = BuildingReveal.collect(self, roof_reveal_regions)
	if _uses_portable_biome():
		geometry.tree_canopy_regions = tree_canopy_regions
	geometry.build(runtime, batch_sparse_vegetation, auto_reveal_open_spans and batch_sparse_vegetation)
	geometry.shell_meshes.bind(self, geometry.roof_regions)
	if not geometry.build_errors.is_empty():
		abort_map("World Map asset/geometry error: "+str(geometry.build_errors));return
	index_columns()
	build_border()
	spawn_position=find_spawn()
	if not spawn_position.is_finite():
		abort_map("No clear spawn in World Map");return
	map_ready=true
	presentation.setup()
	reset_player()
	set_review_view("gameplay")
	if not _uses_portable_biome() and build_grove():
		if not grove.source_oaks:
			grove.build_understory(self)
		set_grove_visible(true, player.global_position)
	look=load("res://scripts/world_map_look.gd").new()
	look.name="ReferenceLook"
	add_child(look);look.setup(self)
	if not _uses_portable_biome():
		if look.atmosphere_review_available(): look.toggle_day_composition()
		if look.day_palette_available(): look.toggle_day_finish()
	ambient=load("res://scripts/world_map_ambient.gd").new()
	ambient.name="DirectionalAmbient"
	add_child(ambient);ambient.setup(self)
	actor_fill=load("res://scripts/world_map_actor_fill.gd").new()
	actor_fill.name="ActorSkyVisibility"
	add_child(actor_fill);actor_fill.setup(self)
	if look.ground_bounce_available(): look.set_ground_bounce(true)
	terrain_sky=load("res://scripts/world_map_terrain_sky.gd").new()
	terrain_sky.name="TerrainSkyVisibility"
	add_child(terrain_sky);terrain_sky.setup(self)
	$HUD/Help.text="WORLD MAP · JUMP + LAND V004\nWASD di chuyển · Shift chạy · SPACE nhảy · Giữ SPACE khi chạy: nhảy liên tiếp · R về điểm bắt đầu\n1/2/3 súng · 0 tay không · V toàn map · H sương · B so màu · F4 nắng qua mây · F3 bóng mây chỉ chặn nắng · F2 bóng tiếp xúc dưới tán"
	if not _uses_portable_biome() and RenderingServer.get_rendering_device()!=null:$HUD/Help.text+="\nF1 bóng nắng mềm"
	if look.ground_bounce_available():$HUD/Help.text+=" · Shift+F1 nắng hắt từ nền"
	if terrain_sky.available():$HUD/Help.text+=" · F12 độ che ánh trời ở vách đá"
	if look.local_exposure_available():$HUD/Help.text+=" · F7 sáng tối cục bộ · Shift+H chiều sâu không khí"
	if look.foliage_light_available():$HUD/Help.text+=" · Y xuyên sáng lá"
	if not _uses_portable_biome() and look.atmosphere_review_available():$HUD/Help.text+=" · U cảnh ban ngày"
	if not _uses_portable_biome() and look.day_palette_available():$HUD/Help.text+=" · P bảng màu · Shift+P màu cân bằng"
	if look.day_palette_available():$HUD/Help.text+=" · F8 so tổng thể"
	if look.leaf_sampling_available():$HUD/Help.text+="\nF9 so mép lá · Shift+F9 MSAA 2× / 4×"
	$HUD/Help.text+="\nG cỏ, hoa và sồi mới · Shift+G đến cụm sồi · Shift+V so mặt cắt camera · N so gió · Shift+N so vệt cỏ · Shift+Y cụm lá\nShift+F2 đất quanh gốc sồi · Alt+N gió tán sồi · F10 nội suy hiển thị"
	if ambient.available(): $HUD/Help.text+=" · F11 ánh sáng trời / đất · Shift+F11 ánh sáng nhân vật dưới cây"
	DisplayServer.window_set_title("World Map · WASD / Shift · V overview")
	build_msec=Time.get_ticks_msec()-started
	_setup_heavy_landing_audio()
	canopy_player_cue = CanopyPlayerCue.new()
	canopy_player_cue.name = "CanopyPlayerCue"
	add_child(canopy_player_cue)
	showcase.setup(self)
	if _uses_portable_biome():
		biome_controller = BiomeGraphics.new()
		biome_controller.name = "BiomeGraphics"
		add_child(biome_controller)
		var profile := biome_graphics
		if profile == null or profile.use_forest_reference:
			profile = preload("res://assets/graphics/biomes/meadow.tres")
		if is_device_review() and map_layout_path == DATA:
			profile = preload("res://assets/graphics/biomes/humid_woodland.tres")
		biome_controller.setup(self, profile, comparison_biomes)
		showcase.build_basic_settings(biome_controller)
		if is_device_review():
			var controls := preload("res://scripts/world_map_device_controls.gd").new()
			controls.name = "DeviceReviewControls"
			$HUD.add_child(controls)
			controls.setup(self)
		get_viewport().size_changed.connect(_fit_imported_overview)
	_setup_movement_effects()
	terrain_light=load("res://scripts/world_map_terrain_transport.gd").new()
	terrain_light.name="TerrainColoredTransport";add_child(terrain_light);terrain_light.setup(self)
	if biome_controller != null:
		if terrain_light.uses_portable_encoding():
			biome_controller.refresh_stone_lighting()
		biome_controller.prepare_stone_penumbra_shaders()
	player_light=load("res://scripts/world_map_player_transport.gd").new()
	player_light.name="PlayerColoredTransport";add_child(player_light);player_light.setup(self)
	showcase.air_light.setup(self)
	if showcase.mist!=null:showcase.mist.light_provider=showcase.air_field
	var spruce_sky := preload("res://scripts/world_map_spruce_sky.gd").new()
	spruce_sky.name = "SpruceSkyVisibility"
	add_child(spruce_sky)
	spruce_sky.setup(self)
	var preferred_layout := spruce_sky.proof_ready \
		and spruce_sky.apply_layout(forest_preferred_layout_profile, forest_preferred_layout_sha256)
	if preferred_layout:
		var extension := spruce_sky.apply_canopy_extension(forest_canopy_extension_profile, forest_canopy_extension_sha256,
			forest_preferred_layout_profile, forest_preferred_layout_sha256)
		if extension:
			spruce_sky.load_directional_ground(terrain_canopy_sky_profile, terrain_canopy_sky_sha256, forest_canopy_extension_sha256)
			spruce_sky.set_local_diffuse_field(local_diffuse_field)
			spruce_sky.load_shrub_sky(plains_shrub_sky_profile, plains_shrub_sky_sha256, forest_canopy_extension_sha256)
		if extension and showcase.mist != null and showcase.directional_air.load_east(
				east_air_profile, east_air_profile_sha256, forest_canopy_extension_sha256, spruce_sky):
			showcase.mist.effect.east_directional_grid = showcase.directional_air.east_texture
	elif spruce_sky.proof_ready \
			and not spruce_sky.apply_layout(forest_road_layout_profile, forest_road_layout_sha256) \
			and not spruce_sky.apply_layout(forest_basin_layout_profile, forest_basin_layout_sha256):
		spruce_sky.apply_layout(forest_basin_fallback_profile, forest_basin_fallback_sha256)
	if showcase.mist != null:
		if mist_sky_field != null:
			showcase.mist.set_sky_field(mist_sky_field)
		elif spruce_sky.proof_ready:
			showcase.mist.set_sky_field(spruce_sky.mist_sky_field(), spruce_sky.mist_sky_current)
		showcase._refresh_lighting_mix(&"mist_sky_scatter")
	showcase.afternoon_lighting.setup(self, spruce_sky)
	showcase.prepare_grass_terrace_shadow()
	showcase.prepare_near_wall_lighting()
	if biome_controller == null:
		showcase.prepare_stone_shelf_lighting()
	_setup_far_shadow_review()
	print("WORLD_MAP_READY cells=%d terrain_triangles=%d build_ms=%d spawn=%s" % [geometry.cells.size(),geometry.terrain_triangles,build_msec,spawn_position])

func _setup_far_shadow_review() -> void:
	if not OS.has_feature("editor") or _uses_portable_biome() or not showcase.private_primary:
		return
	if RenderingServer.get_current_rendering_method() != "mobile" or RenderingServer.get_rendering_device() == null:
		return
	var directory := OS.get_environment("GAF_FAR_SHADOW_CACHE")
	if directory.is_empty():
		if far_terrain_shadow_cache.is_empty():
			return
		var research := OS.get_environment("MD2_RESEARCH_ROOT")
		if research.is_empty():
			research = OS.get_environment("USERPROFILE").path_join("Desktop/MD2 Research")
		directory = research.path_join(far_terrain_shadow_cache)
	var review := preload("res://scripts/world_map_far_shadow_review.gd").new()
	if review.configure(self, directory):
		far_shadow_review = review
		review.name = "FarTerrainShadows"
		add_child(review)
		$HUD/Help.text += "\nCtrl+J so bóng địa hình xa"
	else:
		review.free()

func validated_stone_shelf_corners() -> Texture2D:
	if stone_shelf_corners == null or stone_shelf_corners.get_size() != look.path_map_size:
		return null
	if stone_shelf_layout_sha256.length() != 64 or FileAccess.get_sha256(map_layout_path) != stone_shelf_layout_sha256:
		return null
	return stone_shelf_corners


func _uses_portable_biome() -> bool:
	return is_device_review() or map_layout_path != DATA or (biome_graphics != null and not biome_graphics.use_forest_reference)

func is_device_review() -> bool:
	return OS.has_feature("gaf_device_review") or (OS.has_feature("editor") and "--gaf-device-review" in OS.get_cmdline_user_args())

func abort_map(message: String) -> void:
	push_error(message)
	$HUD/Help.text=message
	player.set_physics_process(false)
	set_process(false)
	set_physics_process(false)

func source_to_world(cell: Vector3i) -> Vector3:
	var offset: Array=runtime.offset
	return Vector3(cell)+Vector3(offset[0]+.5,offset[1],offset[2]+.5)

func index_columns() -> void:
	for cell: Vector3i in geometry.cells:
		var entry: Dictionary=runtime.palette[geometry.cells[cell]]
		if entry.category!="terrain":continue
		var column:=Vector2i(cell.x,cell.z)
		var low:=float(cell.y)+float(entry.base_y_offset)
		var high:=low+float(entry.height)
		if not solid_intervals.has(column):solid_intervals[column]=[]
		solid_intervals[column].append(Vector2(low,high))
		if entry.category=="terrain":columns[column]=maxf(float(columns.get(column,-INF)),high)

func _setup_movement_effects() -> void:
	if player.get("primary_ready") != true:
		return
	var dust := MovementDust.new()
	dust.name = "MovementDust"
	if dust.setup(player, null, terrain_contact_at):
		add_child(dust)
	else:
		dust.free()
	var wind := MovementWind.new()
	wind.name = "MovementWind"
	if wind.setup(player):
		add_child(wind)
	else:
		wind.free()

func _setup_heavy_landing_audio() -> void:
	if player.get("primary_ready") != true:
		return
	heavy_landing_audio = CombatAudio.new()
	heavy_landing_audio.name = "HeavyLandingAudio"
	add_child(heavy_landing_audio)
	player.heavy_jump_landed.connect(_play_heavy_landing)
	player.presentation_reset.connect(heavy_landing_audio.reset)

func _play_heavy_landing(point: Vector3, _forward: Vector3, _serial: int, _fall_height: float) -> void:
	if not heavy_landing_audio.enabled:
		return
	var contact := terrain_contact_at(point)
	if not contact.is_empty():
		heavy_landing_audio.slam_landed(contact.position, contact.surface)

func terrain_contact_at(sole: Vector3, depth := .30, clearance := .08, include_lamp_patch := false) -> Dictionary:
	# Follow the support below the foot, including slabs under a ledge.
	var query := PhysicsRayQueryParameters3D.create(sole + Vector3.UP * clearance, sole - Vector3.UP * depth, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit.normal.y < 0.7:
		return {}
	if hit.collider.get_meta(&"gaf_boulder_support", false):
		return {"position": hit.position, "surface": "stone"}
	if not geometry.is_ancestor_of(hit.collider):
		# A mesh floor is a local reflector only. Do not change footsteps,
		# physics or how the rest of the world identifies terrain.
		if include_lamp_patch and hit.collider is StaticBody3D:
			var owner_node: Node = hit.collider.get_parent()
			while owner_node != null and owner_node != self:
				if owner_node is BuildingReveal:
					return owner_node.lamp_patch(hit.position)
				owner_node = owner_node.get_parent()
		return {}
	var position: Vector3 = hit.position
	var surface := _terrain_surface_at(position - Vector3.UP * .01)
	return {"position": position, "surface": surface} if not surface.is_empty() else {}

func terrain_wall_contact_at(origin: Vector3, along: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(origin, origin + along, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or absf(hit.normal.y) > .23 or origin.distance_squared_to(hit.position) < .36 * .36:
		return {}
	var surface := ""
	if hit.collider.get_meta(&"gaf_boulder_support", false):
		surface = "stone"
	elif geometry.is_ancestor_of(hit.collider):
		surface = _terrain_surface_at(hit.position - hit.normal * .02)
	return {"position": hit.position, "normal": hit.normal, "surface": surface} if not surface.is_empty() else {}

func _terrain_surface_at(inside: Vector3) -> String:
	var offset: Array = runtime.offset
	var block := Vector3i(floori(inside.x - float(offset[0])),
		floori(inside.y - float(offset[1])), floori(inside.z - float(offset[2])))
	var tile: Dictionary = runtime.palette[geometry.cells[block]] if geometry.cells.has(block) else {}
	if tile.get("category") != "terrain":
		return ""
	var kind: String = tile.kind
	if kind.begins_with("dirt"):
		return "dirt"
	if kind.begins_with("stone"):
		return "stone"
	return "grass"

func surface_height(x: float,z: float) -> float:
	var column:=Vector2i(floori(x-float(runtime.offset[0])),floori(z-float(runtime.offset[2])))
	return float(columns.get(column,NAN))+float(runtime.offset[1])

func has_path_floor_probe() -> bool:
	return (biome_path_fixture_xz.is_finite() and is_finite(biome_path_fixture_probe_y)) \
		or (biome_path_lamp_xz.is_finite() and is_finite(biome_path_lamp_probe_y))

## Find support below a fixture or sole. A slab can form either a floor or a ceiling.
func fixture_floor(point: Vector2, probe_y: float) -> float:
	if probe_y == INF:
		return surface_height(point.x, point.y)
	if not is_finite(probe_y):
		return NAN
	var offset: Array = runtime.offset
	var column := Vector2i(floori(point.x - offset[0]), floori(point.y - offset[2]))
	var probe := probe_y - float(offset[1])
	var floor_y := -INF
	for interval: Vector2 in solid_intervals.get(column, []):
		if interval.x <= probe and probe < interval.y:
			return NAN
		if interval.y <= probe:
			floor_y = maxf(floor_y, interval.y)
	return floor_y + float(offset[1]) if is_finite(floor_y) else NAN

## Check all columns under the body and emitter, including those beside a rotated shaft.
func fixture_space_clear(bounds: AABB) -> bool:
	var offset: Array = runtime.offset
	var start := bounds.position - Vector3(offset[0], offset[1], offset[2])
	var end := start + bounds.size
	for z in range(floori(start.z + .001), ceili(end.z - .001)):
		for x in range(floori(start.x + .001), ceili(end.x - .001)):
			for interval: Vector2 in solid_intervals.get(Vector2i(x, z), []):
				if interval.x < end.y - .001 and interval.y > start.y + .001:
					return false
	return true

func clear_standing_space(column: Vector2i,height: float) -> bool:
	for interval: Vector2 in solid_intervals.get(column,[]):
		if interval.x<height+1.9 and interval.y>height+.01:return false
	return true

func find_spawn() -> Vector3:
	var best:=Vector3(NAN,NAN,NAN)
	var best_score:=INF
	var outside := Vector3.INF
	var outside_score := INF
	for column: Vector2i in columns:
		var height: float=columns[column]
		var point:=source_to_world(Vector3i(column.x,0,column.y))
		point.y=height+float(runtime.offset[1])+.02
		if point.x < float(runtime.border.min[0]) + 3. or point.x > float(runtime.border.max[0]) - 3. \
				or point.z < float(runtime.border.min[2]) + 3. or point.z > float(runtime.border.max[2]) - 3.:
			continue
		if not clear_standing_space(column,height):continue
		var exits:=0
		for direction in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var neighbour: Vector2i=column+direction
			var neighbour_height: float=columns.get(neighbour,INF)
			if absf(neighbour_height-height)<=.5 and clear_standing_space(neighbour,neighbour_height):exits+=1
		if exits<3:continue
		var score:=point.x*point.x+point.z*point.z
		if score<best_score:best=point;best_score=score
		if prefer_exterior_spawn and score < outside_score and not _over_house(point):
			outside = point
			outside_score = score
	return outside if outside.is_finite() else best


func _over_house(point: Vector3) -> bool:
	for region in roof_reveal_regions:
		if region == null or region.wall_width() <= 0.:
			continue
		var bounds := region.cover
		if point.x >= bounds.position.x and point.x < bounds.end.x \
				and point.z >= bounds.position.z and point.z < bounds.end.z:
			return true
	return false

func build_border() -> void:
	var a: Array=runtime.border.min
	var b: Array=runtime.border.max
	var low:=Vector3(a[0],a[1],a[2])
	var high:=Vector3(b[0],b[1],b[2])
	var center: Vector3=(low+high)*.5
	var height:=high.y-low.y
	var thickness:=.5
	var specs: Array[Dictionary]=[
		{"name":"West","center":Vector3(low.x-thickness*.5,center.y,center.z),"size":Vector3(thickness,height,high.z-low.z+thickness*2)},
		{"name":"East","center":Vector3(high.x+thickness*.5,center.y,center.z),"size":Vector3(thickness,height,high.z-low.z+thickness*2)},
		{"name":"North","center":Vector3(center.x,center.y,low.z-thickness*.5),"size":Vector3(high.x-low.x,height,thickness)},
		{"name":"South","center":Vector3(center.x,center.y,high.z+thickness*.5),"size":Vector3(high.x-low.x,height,thickness)}]
	var border:=Node3D.new()
	border.name="InvisibleBorder"
	add_child(border)
	for spec in specs:
		var body:=StaticBody3D.new()
		body.name=spec.name
		body.position=spec.center
		body.collision_layer=1;body.collision_mask=2
		var collider:=CollisionShape3D.new()
		var shape:=BoxShape3D.new()
		shape.size=spec.size;collider.shape=shape
		body.add_child(collider)
		border.add_child(body)
		border_bodies.append(body)

func reset_player() -> void:
	if not map_ready:return
	if player.is_dead:
		get_tree().call_deferred("reload_current_scene");return
	player.position=spawn_position
	_camera_ground_y=spawn_position.y
	player.velocity=Vector3.ZERO
	if player.has_method("cancel_jump"):player.cancel_jump()
	player.reset_physics_interpolation()

func _physics_process(_delta: float) -> void:
	if map_ready and player.position.y<float(runtime.border.min[1])-1.0:reset_player()

func _process(delta: float) -> void:
	if not map_ready:return
	if not is_finite(_camera_ground_y):_camera_ground_y=player.global_position.y
	# Hold the last supported elevation through the jump. Horizontal tracking
	# remains exact; a different landing elevation settles without a camera pop.
	var jumping:bool=player.get("jump_active")==true
	var landed:bool=player.get("_landed")==true
	if (player.is_on_floor() or player.smooth_step_active) and (not jumping or landed):
		_camera_ground_y=lerpf(_camera_ground_y,player.global_position.y,1.0-exp(-delta/.16))
	if view_mode=="gameplay":
		var camera: Camera3D = $Camera3D
		if _camera_zooming:
			camera.size = lerpf(camera.size, _camera_size_target, 1.0 - exp(-delta / 0.08))
			if absf(camera.size - _camera_size_target) < 0.002:
				camera.size = _camera_size_target
				_camera_zooming = false
			showcase.refresh_cliff_vista()
		var focus: Vector3 = presentation.player_position()
		# Keep the actor in frame on a long drop between linked floors.
		# Follow the displayed pose, leaving ascent and outdoor jumps alone.
		if jumping and not landed and geometry.descending_storey:
			_camera_ground_y = lerpf(_camera_ground_y, focus.y, 1. - exp(-delta / .065))
		_update_camera_near(camera)
		camera.position=Vector3(focus.x,_camera_ground_y,focus.z)+CAMERA_OFFSET
		refresh_terrain_cutaway(focus, delta, jumping and not landed)
		if grove != null and (grove.visible or grove.spruce_visible()):grove.update_focus(camera,focus,true)
	sync_canopy_player_cue()
	if presentation.enabled and look != null and look.active:
		look.publish_render_wind(presentation.wind_time(look.motion.clock))

func sync_canopy_player_cue() -> void:
	if canopy_player_cue != null:
		canopy_player_cue.sync(self, showcase._lighting_scale(&"canopy_player_cue"),
			showcase.canopy_cue_day_tone_weight(), showcase.canopy_cue_clarity_weight(),
			showcase.canopy_cue_opacity_scale($Camera3D.size), showcase.canopy_cue_shape_weight(),
			showcase.canopy_cue_shape_weight(true))

func refresh_terrain_cutaway(focus: Vector3, delta: float = 0., airborne: bool = false) -> void:
	var camera: Camera3D = $Camera3D
	# Give the fade one blend interval to open before the player runs under
	# a lip. Keep the actual cutaway and its shadow anchored to the live pose.
	var lead := Vector3.ZERO
	if delta > 0. and view_mode == "gameplay":
		lead = (player.velocity / CUTAWAY_BLEND_SPEED).limit_length(1.)
	var gear_tip := Vector3.INF
	var gear_mid := Vector3.INF
	if view_mode == "gameplay" and not geometry.roof_regions.is_empty() and player.has_method("showcase_display_tip"):
		gear_tip = player.showcase_display_tip()
		if gear_tip.is_finite() and player.has_method("showcase_display_base"):
			var base: Vector3 = player.showcase_display_base()
			if base.is_finite():
				gear_mid = base.lerp(gear_tip, .5)
	var wanted: float = geometry.cutaway_visibility(focus, camera, lead, gear_tip, gear_mid) if view_mode == "gameplay" else 0.
	_cutaway_visibility = move_toward(_cutaway_visibility, wanted, delta * CUTAWAY_BLEND_SPEED) if delta > 0. else wanted
	geometry.update_cutaway(focus, camera.global_position, view_mode == "gameplay", _cutaway_visibility, delta, airborne,
		camera.global_basis.z if camera.projection == Camera3D.PROJECTION_ORTHOGONAL else Vector3.ZERO)
	if biome_controller != null and geometry.has_imported_leaf_blocks():
		biome_controller.follow_leaf_opening(focus, camera)


func set_review_view(mode: String) -> void:
	if showcase!=null:showcase.begin_environment_edit()
	view_mode=mode
	var camera: Camera3D=$Camera3D
	if mode=="gameplay":
		camera.size=_camera_size_target;camera.far=72.0
		_camera_zooming = false
		camera.rotation_degrees=Vector3(-36.315886,36.869898,0)
		camera.position=Vector3(player.global_position.x,_camera_ground_y,player.global_position.z)+CAMERA_OFFSET
	else:
		camera.rotation_degrees=Vector3(-90,0,0)
		if _uses_portable_biome():
			_fit_imported_overview()
		else:
			camera.far=300.0;camera.size=150.0
			camera.position=Vector3(-8.5,140,-1)
		# Explicitly disable openings even if the map origin is inside a room.
		refresh_terrain_cutaway(Vector3.ZERO)
	_update_camera_near(camera)
	if look != null:look.refresh_atmosphere()
	if biome_controller != null:biome_controller.refresh()
	if grove != null and (grove.visible or grove.spruce_visible()):grove.update_focus(camera,player.global_position,mode=="gameplay")
	if showcase!=null:showcase.end_environment_edit()
	if showcase != null:
		showcase.refresh_exterior_ground()

func _fit_imported_overview() -> void:
	if not map_ready or view_mode == "gameplay":
		return
	var camera: Camera3D = $Camera3D
	var low := Vector3(runtime.border.min[0], runtime.border.min[1], runtime.border.min[2])
	var high := Vector3(runtime.border.max[0], runtime.border.max[1], runtime.border.max[2])
	var center := (low + high) * .5
	var extent := high - low
	var viewport_size := get_viewport().get_visible_rect().size
	var aspect := maxf(viewport_size.x, 1.) / maxf(viewport_size.y, 1.)
	var fit := maxf(extent.z, extent.x / aspect) if camera.keep_aspect == Camera3D.KEEP_HEIGHT \
		else maxf(extent.x, extent.z * aspect)
	camera.size = fit * 1.12
	camera.position = Vector3(center.x, high.y + 12., center.z)
	camera.far = extent.y + 24.

func _update_camera_near(camera: Camera3D) -> void:
	var extend := _extended_camera_depth and view_mode == "gameplay" and camera.projection == Camera3D.PROJECTION_ORTHOGONAL
	var near_plane := GAMEPLAY_CAMERA_NEAR if extend else _original_camera_near
	if camera.near != near_plane: camera.near = near_plane

func build_grove() -> bool:
	var candidate := GROVE_REVIEW.new()
	candidate.name = "GroveReview"
	if not candidate.build(self):
		candidate.free()
		push_warning("WorldMap grove source unavailable; trees are omitted in the private showcase." if showcase.private_primary else "WorldMap grove assets or support unavailable.")
		return false
	grove = candidate
	add_child(grove)
	return true

func set_grove_visible(enabled: bool, at: Vector3) -> bool:
	var collider:=player.get_node_or_null("CollisionShape3D")
	if collider==null:collider=player.get_node_or_null("BodyCollision")
	var player_shape := collider.shape as CapsuleShape3D
	if grove != null and not grove.set_enabled(enabled, at, player_shape): return false
	vegetation_visible=enabled and not showcase.private_primary
	for batch: MultiMeshInstance3D in geometry.vegetation_batches+geometry.accent_batches:
		batch.visible = vegetation_visible
	if enabled and grove != null:
		grove.update_focus($Camera3D, player.global_position, view_mode == "gameplay")
		if look != null: look.refresh_grove_lighting()
	if look != null:
		look.refresh_vegetation_ground_detail()
		look.refresh_canopy_contact()
		look.refresh_oak_root_beds()
	return true

func review_grove(visit: bool) -> void:
	if grove == null: return
	var point: Vector2 = GROVE_REVIEW.REVIEW_POSITION
	var destination := Vector3(point.x, surface_height(point.x, point.y) + 0.02, point.y)
	if not set_grove_visible(visit or not grove.visible, destination if visit else player.global_position): return
	if visit:
		player.position = destination
		player.velocity = Vector3.ZERO
		player.cancel_jump()
		player.reset_physics_interpolation()
		_camera_ground_y = destination.y
		set_review_view("gameplay")

func update_status() -> void:
	$HUD/Defeated.visible=player.is_dead

func step_gameplay_zoom(steps: float) -> void:
	_camera_size_target = clampf(_camera_size_target * pow(CAMERA_ZOOM_STEP, steps), CAMERA_SIZE_MIN, CAMERA_SIZE_MAX)
	_camera_zooming = true

func set_reference_look(enabled: bool) -> void:
	look.set_stage(2 if enabled else 0)
	if biome_controller != null:
		biome_controller.refresh()
	elif showcase.private_primary:
		showcase._sync_forest_night_lights()

func _input(event: InputEvent) -> void:
	if map_ready and event is InputEventKey and event.pressed and not event.echo:
		if biome_controller != null and biome_controller.handle_key(event):
			get_viewport().set_input_as_handled()
			return
		if showcase.handle_hud_key(event):
			get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if not map_ready:return
	if view_mode == "gameplay" and event is InputEventMouseButton and event.pressed:
		var wheel_up: bool = event.button_index == MOUSE_BUTTON_WHEEL_UP
		if wheel_up or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			var steps: float = event.factor if event.factor > 0.0 else 1.0
			step_gameplay_zoom(-steps if wheel_up else steps)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("reset_test"):reset_player()
	if event is InputEventKey and event.pressed and not event.echo:
		if showcase.handle_key(event):
			get_viewport().set_input_as_handled();return
		showcase.begin_environment_edit()
		if event.physical_keycode == KEY_F11:
			if event.shift_pressed:
				actor_fill.set_enabled(not actor_fill.enabled)
			else:
				ambient.set_enabled(not ambient.enabled)
			get_viewport().set_input_as_handled()
		if event.physical_keycode == KEY_F10:
			presentation.set_enabled(not presentation.enabled)
			get_viewport().set_input_as_handled()
		if event.physical_keycode == KEY_G:
			review_grove(event.shift_pressed)
			get_viewport().set_input_as_handled()
		if event.physical_keycode == KEY_N and look.stage != 0:
			if event.alt_pressed:
				look.set_oak_crown_wind(not look.oak_crown_wind)
			elif event.shift_pressed:
				look.set_segment_passage_height(not look.segment_passage_height)
			else:
				look.set_travelling_breeze(not look.travelling_breeze)
			get_viewport().set_input_as_handled()
		if event.physical_keycode == KEY_H:
			if event.shift_pressed and look.atmosphere_review_available():
				if look.stage == 2 and view_mode == "gameplay":
					look.set_atmosphere_review(not look.atmosphere_review_active())
			else:
				$WorldEnvironment.environment.fog_enabled = not $WorldEnvironment.environment.fog_enabled
				if look.atmosphere_review_active():look.refresh_atmosphere()
			get_viewport().set_input_as_handled()
		if event.physical_keycode == KEY_V:
			if event.shift_pressed:
				_extended_camera_depth = not _extended_camera_depth
				_update_camera_near($Camera3D)
			else:
				set_review_view("overview" if view_mode == "gameplay" else "gameplay")
			get_viewport().set_input_as_handled()
		if event.physical_keycode==KEY_B:set_reference_look(look.stage==0)
		if event.physical_keycode == KEY_F8 and look.stage == 2:
			look.toggle_day_finish()
			get_viewport().set_input_as_handled()
		if event.physical_keycode == KEY_F9:
			if event.shift_pressed:
				var viewport := get_viewport()
				viewport.msaa_3d = Viewport.MSAA_2X if viewport.msaa_3d == Viewport.MSAA_4X else Viewport.MSAA_4X
			elif look.stage == 2:
				look.toggle_leaf_sampling()
			get_viewport().set_input_as_handled()
		if event.physical_keycode == KEY_U and biome_controller == null and look.stage == 2 and look.atmosphere_review_available():
			look.toggle_day_composition()
			get_viewport().set_input_as_handled()
		if event.physical_keycode == KEY_P and biome_controller == null and look.stage == 2 and look.day_palette_available():
			look.set_day_palette(not look.day_palette_active(event.shift_pressed), event.shift_pressed)
			get_viewport().set_input_as_handled()
		if event.physical_keycode == KEY_Y and look.stage == 2:
			if event.shift_pressed:
				look.toggle_crown_detail()
				get_viewport().set_input_as_handled()
			elif look.foliage_light_available():
				look.set_foliage_light(not look.foliage_light_active())
				get_viewport().set_input_as_handled()
		if event.physical_keycode==KEY_F7 and look.stage==2 and look.local_exposure_available():
			look.set_local_exposure(not look.local_exposure_active())
			get_viewport().set_input_as_handled()
		if event.physical_keycode==KEY_F1 and look.stage==2:
			if event.shift_pressed:
				look.set_ground_bounce(not look.ground_bounce_active())
			elif biome_controller == null:
				look.set_directional_shadow_review(not look.directional_shadow_review_active())
			get_viewport().set_input_as_handled()
		if event.physical_keycode==KEY_F12:
			terrain_sky.set_enabled(not terrain_sky.enabled)
			get_viewport().set_input_as_handled()
		if event.physical_keycode==KEY_F2 and look.stage==2:
			if event.shift_pressed:
				look.toggle_oak_root_beds()
			else:
				look.set_canopy_contact(not look.canopy_contact_active())
			get_viewport().set_input_as_handled()
		if event.physical_keycode==KEY_F3 and look.stage==2:
			look.set_direct_clouds(not look.direct_clouds_active())
			get_viewport().set_input_as_handled()
		if event.physical_keycode==KEY_F4 and look.stage==2:
			look.set_daylight_pockets(not look.daylight_pockets_active())
			get_viewport().set_input_as_handled()
		showcase.end_environment_edit()
