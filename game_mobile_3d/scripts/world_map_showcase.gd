extends Node
## Owns the unified review, not the private assets or the original controller.
const PlayerFactory := preload("res://scripts/world_map_player_factory.gd")
const RenderSettings = preload("res://scripts/biome_render_settings.gd")
const SurvivorSkin = preload("res://scripts/mechanic_lab_player_skin.gd")
const KaiSkin = preload("res://scripts/mechanic_lab_kai_skin.gd")
const PlayerLantern = preload("res://scripts/world_map_player_lantern.gd")
enum PlayerSkin { MD2, KAI, FIRST_SURVIVOR }
const DayNight = preload("res://scripts/biome_day_night.gd")
const Weather = preload("res://scripts/biome_weather.gd")
const DistantTerrain = preload("res://scripts/world_map_distant_terrain.gd")
const PlayableTerrace = preload("res://scripts/world_map_playable_terrace.gd")
const PlayableBoulder = preload("res://scripts/world_map_boulder.gd")
const ForestMoss = preload("res://scripts/world_map_forest_moss.gd")
const ForestUnderstory = preload("res://scripts/world_map_forest_understory.gd")
const ExteriorGround = preload("res://scripts/world_map_exterior_ground.gd")
const CliffRelief = preload("res://scripts/world_map_cliff_relief.gd")
const WeatherProfile = preload("res://scripts/biome_weather_profile.gd")
const BiomeProfile = preload("res://scripts/biome_graphics_profile.gd")
const BiomeGraphics = preload("res://scripts/biome_graphics.gd")
const DiffuseRegion = preload("res://scripts/local_diffuse_region.gd")
const PALETTE=preload("res://scripts/world_map_showcase_palette.gd")
const FOREST=preload("res://scripts/world_map_forest_atmosphere.gd")
const PHASE_FINISH=preload("res://scripts/world_map_phase_finish.gd")
const CrownWind := preload("res://scripts/world_map_crown_wind.gd")
const DirectionalAir := preload("res://scripts/world_map_directional_air.gd")
const AfternoonLighting := preload("res://scripts/world_map_afternoon_lighting.gd")
const PlayerContact := preload("res://scripts/world_map_player_contact.gd")
const ProjectedSun := preload("res://scripts/world_map_projected_sun.gd")
const DepthDiffusion := preload("res://scripts/world_map_depth_diffusion.gd")
const TerrainGeometry := preload("res://scripts/world_map_geometry.gd")
const LANTERN_SHADOW_ATLAS_SIZE := 1024
const LOCAL_EXPOSURE_STRENGTH:=.12
# User-directed art adjustment; recovered Forest profiles stay untouched.
const GENTLE_NOON_DIRECT_SCALE:=.82
const NOON_SKY_TINT := Vector3(.83, 1., 1.42)
const FOREST_FOG_DEPTH_CURVE := .8
const FOREST_GLOW_THRESHOLD := .86
const DEFAULT_BLOOM_LOCAL_RESPONSE := .65
const PREVIEW_DAY_SECONDS := 300.
const FOREST_DAY_SECONDS := 1200.
const TIME_SHORTCUT_HOURS := [7.0, 12.0, 16.5, 22.0]
## Original WorldMap entry distance and reference height. Extinction is fitted
## to three captured actor rays, normalized by their relative phase density.
const NEAR_HAZE_ENTRY_M := 23.945624
const LATE_DAY_DEPTH_SCATTER_GAIN := 5.6
const NEAR_HAZE_EXTINCTION := 0.00468248024
const NEAR_HAZE_REFERENCE_HEIGHT_M := 1.65
const FOREST_NEAR_SCATTER_CENTER := Vector2(-24.0, 15.0)
const FOREST_NEAR_SCATTER_MAX_GAIN := 2.0
var level:Node3D
var _flat_lab := false
var private_primary:=true
var unavailable_reason:=""
var panel:PanelContainer
var status:Label
var hour:=12.
var _queued_hour := INF
var cycle_enabled:=false
var _weather := Weather.new()
var _weather_profile: WeatherProfile
var _lab_sky_profile: BiomeProfile
var _weather_button: CheckButton
var _applied_weather_weight := 0.
var audio_enabled:=false
var plants:Node3D
var palette:=PALETTE.new()
var key_response=preload("res://scripts/world_map_key_response.gd").new()
var captured_key_response:=true
var key_response_active:=false
var _key_response_toggle:CheckButton
var direction_response=preload("res://scripts/world_map_light_direction.gd").new()
var captured_key_direction:=true
var key_direction_active:=false
var sunrise_elevation_active := false
var _direction_toggle:CheckButton
var _player_source_toggle:CheckButton
var sky_response=preload("res://scripts/world_map_sky_response.gd").new()
var captured_sky_response:=true
var sky_response_active:=false
var captured_mist_source:=true
var mist_source_active:=false
var grove_mist_enabled := true
var _grove_mist_toggle: CheckButton
var _spruce_toggle: CheckButton
var _source_terrain_tiles: Texture2DArray
var source_terrain_active := false
var _source_terrain_toggle: CheckButton
var forest := FOREST.new("", "")
var _biome_profile: BiomeProfile
var _legacy_twilight_profile: BiomeProfile
var distant_terrain := DistantTerrain.new()
var _cliff_vista_enabled := false
var _cliff_relief_enabled := true
var cliff_relief: CliffRelief
var playable_terrace: PlayableTerrace
var playable_boulder: PlayableBoulder
var basin_boulders: Array[PlayableBoulder] = []
var forest_moss: ForestMoss
var forest_understory: ForestUnderstory
var forest_wall_vines: ForestUnderstory
var exterior_ground: ExteriorGround
var exterior_ground_enabled := true
var forest_accents := preload("res://scripts/world_map_forest_accents.gd").new()
var sculk_surface := preload("res://scripts/world_map_sculk_surface.gd").new()
var forest_replay := preload("res://scripts/world_map_forest_replay.gd").new()
var forest_path_light := preload("res://scripts/world_map_forest_path_light.gd").new()
var path_lamppost := preload("res://scripts/world_map_path_lamppost.gd").new()
var atmosphere_review:="combined"
var _forest_expected:Dictionary={}
var _forest_hour:=INF
var _forest_sun:Color
var _forest_energy:float
var _forest_medium_key_energy := -1.
var _forest_shadow_opacity:float
var full_direct_shadows:=true
var projected_sun := ProjectedSun.new()
var _opening_gain := 0.0
var _diffuse_opening := Vector4.ZERO
var _stone_shade_fill := Vector4.ZERO
var _stone_shade_reach := 0.
var _stone_wall_return := 0.
var _sheltered_stone_return := 0.
var _stone_sunset_beam := Vector4.ZERO
var _stone_sun_warmth := Vector4.ZERO
var _stone_warmth_luma_trim := 0.
const STONE_SUN_SPECTRUM := Vector3(1.15, .72, .08)
const STONE_SUN_SPECTRUM_DEFAULT := Vector4(1.15, .72, .08, 0.)
var _stone_sun_spectrum := STONE_SUN_SPECTRUM
var _turf_shade_key := Vector4.ZERO
var _turf_sun_chroma := Vector4.ZERO
const TURF_SUN_BLUE := Vector2(1.75, 1.40)
const TURF_SUN_LOBE := Vector4(1.67, 1.25, 0., 0.)
var _turf_sun_blue := TURF_SUN_BLUE
var _turf_sun_lobe := TURF_SUN_LOBE
var _stone_sunset_region := Vector4.ZERO
var _local_diffuse_source := Vector4.ZERO
var _additional_diffuse_source := Vector4.ZERO
var _shadow_diffuse_state := Vector4.ZERO
var _turf_cast_shade_fill := Vector2.ZERO
var _projected_shadow_fill := 0.
var _ground_shadow_fill_reduction := Vector2.ZERO
var _grass_terrace_shadow_state := Vector4.ZERO
var _grass_terrace_shadow_field: Texture2D
var _near_wall_field: Texture2D
var _near_wall_bound := false
var _near_wall_fill_state := Vector4.ZERO
var _stone_foot_fill := 0.0
var _stone_tread_overcast_mix := 0.0
var _stone_top_shadow_fill := Vector2.ZERO
var _stone_tread_sky_headroom := 0.0
var _stone_tread_local_sky_scale := 1.0
var _stone_shelf_field_ready := false
var _stone_shelf_state := Vector3.ZERO
var _stone_wall_shadow_fill := 0.0
var _path_sun_response := Vector2.ZERO
var _path_sun_core := Vector2.ZERO
var _path_sun_core_direction := Vector4.ZERO
var _path_projector_lift := Vector4.ZERO
var _path_shade_sky := Vector4.ZERO
var _path_sky_chroma := Vector4.ZERO
var _stone_projector_lift := Vector4.ZERO
var _stone_top_sun_gain := 0.
var _shadow_diffuse_tint := Vector3.ONE
const LIGHTING_MIX_CONTROLS := {
	&"day_cycle_pacing": ["Độ dài chu kỳ ngày / đêm", 1.],
	&"sun": ["Direct sunlight", 2.],
	&"surface_sun": ["Nắng và trăng trên bề mặt", 1.],
	&"surface_sky": ["Tương phản ánh trời trên nền", 1.],
	&"overcast_phase_color": ["Giữ sắc nắng theo giờ khi nhiều mây", 1.],
	&"overcast_shadow": ["Dịu bóng trưa nhiều mây", 1.],
	&"overcast_shadow_softness": ["Mép bóng sáng chiều nhiều mây", 1.],
	&"overcast_mist_phase_color": ["Giữ sắc sương theo giờ khi nhiều mây", 1.],
	&"sun_pockets": ["Sunlight pockets", 1.5],
	&"sun_opening": ["Sunlit openings", 1.],
	&"projected_sun": ["Projected sunlight", 1.],
	&"noon_projected_sun": ["Vệt nắng buổi trưa", 1.],
	&"projected_sun_position": ["Projected sunlight placement", 1.],
	&"projected_sun_region_alignment": ["Vị trí vệt nắng cục bộ", 1.],
	&"projected_path_recovery": ["Vệt nắng chiều trên lối đất", 1.],
	&"projected_sun_softness": ["Projected sunlight softness", 1.],
	&"projected_sun_openings": ["Projected sunlight openings", 1.],
	&"moon": ["Moonlight", 2.],
	&"sky": ["Ambient sky", 2.],
	&"ambient_by_hour": ["Ánh trời theo giờ", 1.],
	&"sky_blend": ["Chuyển sắc ánh trời", 1.],
	&"ambient_tint_by_hour": ["Sắc ánh trời theo giờ", 1.],
	&"sky_chroma": ["Sky color", 1.],
	&"noon_sky_chroma": ["Sắc ánh trời buổi trưa", 1.],
	&"twilight_sky_chroma": ["Sắc ánh sáng hắt chạng vạng", 1.],
	&"twilight_ambient": ["Hạ ánh nền chạng vạng", 1.],
	&"night_sky_fill": ["Ánh sáng hắt ban đêm", 1.],
	&"moon_sky_tint": ["Sắc trời dưới trăng", 1.],
	&"dawn_sky_transition": ["Ánh sáng hắt rạng sáng", 1.],
	&"daylight_balance": ["Daylight color balance", 1.],
	&"player_sky": ["Player sky fill", 2.],
	&"player_bounce": ["Ánh nắng hắt lên nhân vật", 1.],
	&"kai_ground_bounce": ["Ánh hắt từ nền lên Kai ban đêm", 1.5],
	&"kai_twilight_ground_bounce": ["Ánh hắt từ nền lên Kai lúc lên đèn", 1.],
	&"valorie_twilight_ground_bounce": ["Ánh hắt từ nền lên Valorie lúc lên đèn", 1.],
	&"foot_contact": ["Bóng tiếp xúc dưới chân", 1.],
	&"grass_sky": ["Grass sky fill", 1.],
	&"turf_ambient_color": ["Sắc ánh hắt trên cỏ lúc tối", 1.],
	&"dawn_turf_ambient": ["Ánh hắt trên cỏ rạng sáng", 1.],
	&"dawn_turf_color": ["Sắc cỏ trong bóng rạng sáng", 1.],
	&"grass_shade_color": ["Grass shade color", 1.],
	&"bark_irradiance": ["Sắc ánh trời trên vỏ cây", 1.],
	&"bark_diffuse_return": ["Ánh hắt dịu trên vỏ cây", 1.],
	&"diffuse_openings": ["Sunlit diffuse fill", 1.],
	&"regional_sky": ["Local cliff skylight (preview)", 1.],
	&"daylight_bounce": ["Ánh sáng hắt ban ngày", 1.],
	&"day_stone_bounce_focus": ["Ánh nắng hắt lên mặt đứng đá", 1.],
	&"stone_diffuse_contrast": ["Stone face lighting transition (preview)", 1.],
	&"stone_day_face_fill": ["Ánh hắt mặt đá ban ngày", 1.],
	&"shadow_diffuse_return": ["Ánh dịu trong bóng trên đất và cỏ", 1.],
	&"projected_shadow_fill": ["Tương phản vệt nắng trên nền cỏ", 1.],
	&"turf_cast_shade_fill": ["Chiều sâu bóng râm trên cỏ", 1.],
	&"ground_shadow_fill_reduction": ["Chiều sâu bóng trên cỏ và mặt đá", 1.],
	&"stone_foot_fill": ["Chiều sâu chân bậc đá", 1.],
	&"portable_stone_penumbra": ["Mép bóng đá buổi chiều", 1.],
	&"portable_terrain_irradiance": ["Ánh trời theo địa hình", 1.],
	&"portable_wall_sky_tint": ["Sắc ánh trời trên vách đá", 1.],
	&"terrain_mist_visibility": ["Ánh sương theo địa hình", 1.],
	&"portable_sunlit_mist": ["Nắng trong sương", 1.],
	&"actor_ground_light": ["Ánh hắt từ nền", 1.],
	&"actor_sun_return": ["Nắng hắt vào vùng râm", 1.],
	&"actor_pool_chroma": ["Màu ánh đèn hắt lên người", 1.],
	&"actor_lamp_spread": ["Ánh đèn hắt lên người", 1.],
	&"stone_top_shadow_fill": ["Chiều sâu bóng trên bậc đá", 1.],
	&"stone_tread_sky_headroom": ["Ánh trời trên mặt bậc đá", 1.],
	&"path_sun_response": ["Tương phản nắng trên lối đất", 1.],
	&"path_sun_core": ["Sắc nắng trên lối đất", 1.],
	&"path_projector_lift": ["Vệt nắng trên đất thoáng", 1.],
	&"path_shade_sky": ["Ánh trời trong bóng lối đất", 1.],
	&"path_sky_chroma": ["Sắc trời trên lối có nắng", 1.],
	&"stone_projector_lift": ["Vệt nắng trên bậc đá", 1.],
	&"stone_shade_fill": ["Ánh hắt trong bóng đá", .55],
	&"stone_shade_reach": ["Ánh hắt tới mặt đá khuất nắng", 1.],
	&"stone_wall_return": ["Ánh phản xạ trên vách đá trong bóng", 1.],
	&"sheltered_stone_return": ["Ánh trời trong bóng sâu của đá", 1.],
	&"local_diffuse_return": ["Ánh hắt cục bộ theo địa hình", .65],
	&"basin_diffuse_return": ["Ánh hắt ở bậc đá", .65],
	&"stone_twilight_sky": ["Ánh trời trên vách đá chiều muộn", 1.],
	&"stone_dusk_sky_chroma": ["Sắc đá trong râm chiều muộn", 1.],
	&"stone_sunset_beam": ["Dịu nắng chiều trên đá", 1.],
	&"stone_sun_warmth": ["Nắng ấm trên mặt đá", 1.],
	&"stone_warmth_luma_trim": ["Giảm chói của nắng ấm trên đá", 1.],
	&"stone_afternoon_spectrum": ["Cân sắc nắng chiều trên đá", 1.],
	&"stone_detail_softness": ["Stone texture softness", 1.],
	&"stone_texture_stability": ["Ổn định vân đá", 1.],
	&"source_path_edge_filter": ["Ổn định mép lối đất", 1.],
	&"source_grass_atlas_blend": ["Phối texture khối cỏ", 1.],
	&"source_grass_top_match": ["Texture mặt trên khối cỏ", 1.],
	&"source_grass_root_match": ["Chân cỏ theo mặt nền", 1.],
	&"meadow_print": ["Họa tiết bãi cỏ", 1.],
	&"grass_blade_color": ["Sắc lá cỏ theo giờ", 1.],
	&"source_path_atlas_blend": ["Vân lối đất", 1.],
	&"source_stone_atlas_blend": ["Vân đá theo atlas", 1.],
	&"night_spatial_sky": ["Night terrain bounce (preview)", 1.],
	&"night_stone_blue_softness": ["Dịu sắc lam trên đá ban đêm", 1.],
	&"dawn_stone_sky_color": ["Sắc ánh trời trên đá rạng sáng", 1.],
	&"stone_day_sky": ["Sắc xanh của đá ban ngày", 1.],
	&"stone_wall_sky": ["Ánh khuếch tán trên mặt đứng đá", 1.],
	&"stone_wall_sky_balance": ["Cân bằng ánh trời trên vách đá", 1.],
	&"stone_top_sky_color": ["Sắc ánh trời trên mặt đá", 1.],
	&"night_stone_fill_balance": ["Cân bằng sắc đá ban đêm", 1.],
	&"night_stone_top_cool": ["Sắc xanh trên mặt đá", 1.],
	&"grass_root_tone": ["Night grass root tone", 1.],
	&"day_grass_sky_height": ["Ánh trời từ gốc đến ngọn cỏ", 1.],
	&"day_grass_ground_tone": ["Hòa màu gốc cỏ với mặt đất", 1.],
	&"grass_terrace_shadow_fill": ["Chiều sâu cỏ qua các bậc", 1.],
	&"canopy_ground_fill": ["Chiều sâu bóng dưới tán", 1.],
	&"near_wall_fill": ["Chiều sâu chân vách", 1.],
	&"stone_wall_shadow_fill": ["Chiều sâu bóng trên vách đá", 1.],
	&"turf_sun_balance": ["Cân nắng giữa nền và lá cỏ", 1.],
	&"turf_shade_key": ["Sắc mát của cỏ trong bóng trưa", 1.],
	&"turf_sun_chroma": ["Sắc nắng trên cỏ và mặt cỏ", 1.],
	&"turf_afternoon_sun_balance": ["Nắng chiều trên nền xanh", 1.],
	&"grass_direct_light": ["Nắng trên lá cỏ", 1.],
	&"grass_step_coverage": ["Cỏ sát bậc địa hình", 1.],
	&"flower_shadow_return": ["Ánh sáng bù cho hoa trong bóng", 1.],
	&"flower_open_return": ["Ánh sáng dịu trên cánh hoa", 1.],
	&"grass_night_albedo": ["Độ dịu lá cỏ ban đêm", 1.],
	&"twilight_grass_albedo": ["Độ dịu lá cỏ chạng vạng", 1.],
	&"lantern_grass_tone": ["Sắc đèn hông trên cỏ", 1.],
	&"grass_shadow_reach": ["Grass shadow reach", 1.],
	&"day_grass_shadow_compactness": ["Day grass shadow compactness", 2.],
	&"day_grass_shadow_footprint": ["Bề ngang bóng cỏ sáng và chiều", 1.],
	&"day_grass_shadow_wind": ["Độ ổn định bóng cỏ", 1.],
	&"day_grass_sunlight_stability": ["Ổn định vệt nắng trên cỏ", 1.],
	&"stone_twilight_color": ["Stone twilight color", 1.],
	&"twilight_shadow_color": ["Twilight shadow color", 1.],
	&"cool_shadow_detail": ["Cool shadow detail", 1.],
	&"daylight_shadow_grade": ["Dịu sắc xanh trong bóng ban ngày", 1.],
	&"daylight_shadow_luminance": ["Chi tiết vùng râm sáng và chiều", 1.],
	&"daylight_shadow_edge_contrast": ["Tương phản rìa bóng râm", 1.],
	&"display_edge_strength": ["Làm mượt mép hình", 1.],
	&"daylight_green_grade": ["Dịu màu cỏ và lá trong bóng", 1.],
	&"spruce_sky": ["Forest canopy sky", 1.],
	&"canopy_edge_fill": ["Ánh trời rìa tán", 1.],
	&"canopy_sky_color": ["Sắc ánh trời dưới tán", 1.],
	&"canopy_edge_return": ["Ánh hắt vùng râm thưa", .40],
	&"pre_twilight_receiver": ["Sắc ánh hắt trước chạng vạng", 1.],
	&"tree_shade": ["Tree shade depth", 1.],
	&"twilight_ground_ambient": ["Ánh hắt mặt đất lúc chạng vạng", 1.],
	&"twilight_ground_transition": ["Hạ ánh hắt sớm khi lên đèn", 1.],
	&"twilight_crown": ["Ánh hắt trên tán lúc chạng vạng", 1.],
	&"oak_leaf_tint": ["MD2 oak leaf tint", 1.],
	&"shadow": ["Shadow strength", 1.],
	&"shadow_softness": ["Shadow softness", 1.5],
	&"lantern": ["Hip lantern", 2.],
	&"evening_lantern": ["Đèn hông chạng vạng", 1.],
	&"afternoon_lantern": ["Đèn hông bật muộn", 1.],
	&"lantern_rise": ["Đèn hông sáng dần", 1.],
	&"lantern_lift": ["Lantern height", 1.5],
	&"lantern_terrain_shadow": ["Địa hình chắn đèn hông", 1.],
	&"path_fixture_shadow": ["Địa hình chắn đèn cố định", 1.],
	&"lantern_air": ["Lantern in mist", 2.],
	&"lantern_glow": ["Lantern glow", 2.],
	&"night_glare_control": ["Giảm chói đèn đêm", 1.],
	&"lamp_highlights": ["Dịu lõi đèn", 1.],
	&"fixed_fixture_body": ["Giữ bệ đá khi tắt đèn", 1.],
	&"fog": ["Fog density", 2.],
	&"near_haze": ["Near haze density", 2.],
	&"near_haze_depth": ["Near haze depth", 1.],
	&"local_mist": ["Local mist volume (preview)", 1.],
	&"alternate_local_mist": ["Sương chân cây sau chạng vạng", 1.],
	&"cliff_mist": ["Cliff mist depth (preview)", 1.],
	&"night_cliff_mist": ["Night cliff mist", 1.],
	&"forest_near_scatter": ["Forest mist depth light", 1.],
	&"sunlit_mist": ["Canopy sunlight in mist", DirectionalAir.MAX_GAIN],
	&"sunlit_mist_response": ["Cân nắng trong sương", 1.],
	&"basin_sunlit_mist": ["Nắng trong sương bậc đá", 1.],
	&"east_sunlit_mist": ["Nắng trong sương phía đông", 1.],
	&"scatter": ["Fog brightness", 2.],
	&"night_mist_light": ["Night mist light", 1.],
	&"night_depth_scatter": ["Ánh xanh trong sương xa", 1.],
	&"night_far_air": ["Chiều sâu sương đêm", 1.],
	&"twilight_depth_scatter": ["Ánh tán xạ xa chạng vạng", 1.],
	&"morning_depth_scatter": ["Tán xạ trung cảnh buổi sáng", 1.],
	&"grove_mist_coherence": ["Sương đồng nhất trên cây", 1.],
	&"scatter_chroma": ["Màu tán xạ sương", 1.],
	&"bloom_local_response": ["Bloom theo sáng tối từng vùng", 1.],
	&"night_bloom_prefilter": ["Lọc nền bloom ban đêm", 1.],
	&"ground_haze": ["Ánh sương thấp sau tán", 1.],
	&"mist_entry_scatter": ["Ánh tán xạ đầu lớp sương", 1.],
	&"mist_entry_depth_balance": ["Chiều sâu ánh sương gần", 1.],
	&"mist_front_transfer": ["Sương nhẹ trung cảnh", 1.],
	&"mist_depth_sampling": ["Độ mịn sương theo chiều sâu", 1.],
	&"mist_midground_clearance": ["Độ trong sương trung cảnh", 1.],
	&"mist_rear_chroma": ["Cân sắc lam của sương xa", 1.],
	&"mist_rear_ambient": ["Độ trong của sương xa", 1.],
	&"mist_sky_scatter": ["Ánh trời trong sương rìa tán", 1.],
	&"mist_canopy_ambient": ["Bóng tán trong sương", 1.],
	&"mist_dusk_sky_scatter": ["Ánh trời trong sương chạng vạng", 1.],
	&"twilight_ground_haze": ["Ánh sương thấp lúc chạng vạng", 1.],
	&"forest_dusk_backdrop": ["Dịu màu nền xa lúc chạng vạng", 1.],
	&"distant_terrain": ["Địa hình xa lúc chạng vạng", 1.],
	&"cliff_vista": ["Địa hình xa sau bậc đá", 1.],
	&"cliff_vista_feather": ["Dịu mép địa hình khi zoom xa", 1.],
	&"zoom_exposure_guide": ["Ổn định sáng tối khi zoom xa", 1.],
	&"exposure_neighborhood_limit": ["Giữ chiều sâu dưới tán", 1.],
	&"lantern_exposure": ["Dịu rìa sáng đèn hông", 1.],
	&"zoom_exposure_blur": ["Giữ ánh sáng ổn định khi cuộn zoom", 1.],
	&"noon_depth_haze": ["Chiều sâu sương buổi trưa", 1.],
	&"morning_depth_optical": ["Mật độ sương trung cảnh buổi sáng", .85],
	&"twilight_far_air": ["Ánh sương sau tán cây", 1.],
	&"twilight_far_air_color": ["Sắc lạnh của sương xa", 1.],
	&"twilight_far_air_red": ["Cân sắc tím sương xa lúc chạng vạng", 1.],
	&"twilight_far_optical": ["Mật độ lớp sương xa", 1.],
	&"dawn_mist_source": ["Ánh sáng sương rạng sáng", 1.],
	&"evening_mist_profile": ["Sương hoàng hôn", 1.],
	&"pre_twilight_air": ["Ánh sương xa trước chạng vạng", 1.],
	&"twilight_air_handoff": ["Chuyển ánh sương xa lúc chạng vạng", 1.],
	&"pre_twilight_midair": ["Sương trung cảnh chiều muộn", 1.],
	&"evening_key_response": ["Ánh trực tiếp lúc chạng vạng", 1.],
	&"evening_balance": ["Cân bằng ánh sáng khi trăng lên", 1.],
	&"dusk_key_fade": ["Tắt nắng dần lúc chạng vạng", 1.],
	&"moon_shadow_handoff": ["Chuyển bóng dịu khi trăng lên và lặn", 1.],
	&"afternoon_key_response": ["Nắng cuối chiều", 1.],
	&"sun_course_adjustment": ["Hướng nắng sáng và chiều", 1.],
	&"day_shadow_shape": ["Độ sâu và mép bóng ban ngày", 1.],
	&"portable_shadow_edge": ["Độ mềm mép bóng theo giờ", 1.],
	&"portable_shadow_grid": ["Ổn định bóng khi nắng di chuyển", 1.],
	&"sunrise_key_response": ["Nắng chuyển lúc bình minh", 1.],
	&"sunrise_elevation": ["Góc nắng rạng sáng", 1.],
	&"forest_accents": ["Forest glow accents", 1.375],
	&"forest_daylight_accents": ["Forest daylight accents", 1.],
	&"sculk_surface": ["Sculk phát sáng", 1.],
	&"forest_replay_emission": ["Ánh bệ đá trong rừng", 1.],
	&"forest_replay_halo": ["Quầng sáng bệ đá", 1.],
	&"forest_replay_bounce": ["Ánh hắt quanh bệ đá", 1.],
	&"forest_replay_surface_bounce": ["Ánh hắt theo mặt đá", 1.],
	&"forest_replay_placement": ["Vị trí bệ đá", 1.],
	&"canopy_player_cue": ["Dáng nhân vật sau tán", 1.],
	&"canopy_cue_day_tone": ["Dịu sắc dáng sau tán ban ngày", 1.],
	&"canopy_cue_tint": ["Dịu sắc xanh sau tán ban đêm", 1.],
	&"canopy_cue_lift": ["Độ sáng dáng người sau tán ban đêm", 1.],
	&"canopy_day_gain": ["Độ sáng dáng người sau tán sáng và chiều", 1.],
	&"canopy_cue_clarity": ["Độ rõ dáng sau tán ban ngày", 1.],
	&"cue_leaf_fill": ["Giảm đốm màu qua kẽ lá", 1.],
	&"trunk_reveal": ["Vén cây trước nhân vật", 1.],
	&"canopy_cue_transition": ["Mở tán dần khi gần trưa", 1.],
	&"canopy_cue_shape": ["Ánh sáng trên phần bị cây che", 1.],
	&"canopy_cue_softness": ["Dịu dáng xanh khi nhìn gần", 1.],
	&"player_sun_shoulder": ["Dịu nắng trên nhân vật", .4],
	&"actor_sunset_sun_shoulder": ["Dịu nắng thấp trên nhân vật", 1.],
	&"player_sun_specular": ["Dịu phản sáng nắng trên Valorie", 1.],
	&"player_canopy_color": ["Sắc ánh trời trên nhân vật", 1.],
	&"actor_shade_sky": ["Ánh trời dịu trên Valorie dưới tán", 1.],
	&"kai_shade_sky": ["Ánh trời dịu trên Kai dưới tán", 1.],
	&"kai_view_fill": ["Ánh bù trên Kai khi trời tối hoặc nhiều mây", 1.],
	&"kai_gear_lamp": ["Dịu viền trang phục Kai", 1.],
	&"sabre_sun_spread": ["Dịu phản nắng trên kiếm", 1.],
	&"survivor_lamp_wrap": ["Ánh đèn hắt lên da và mắt", 1.],
	&"actor_return_sky": ["Sắc trời trong ánh hắt lên Kai", 1.],
	&"actor_side_sky": ["Ánh trời dịu trên mặt bên của Valorie", 1.],
	&"actor_view_fill_chroma": ["Hòa màu ánh bù trên Valorie", 1.],
	&"actor_twilight_view_fill": ["Dịu ánh bù trên Valorie lúc chạng vạng", 1.],
	&"crown_ambient_depth": ["Chiều sâu bóng trên tán", 1.],
	&"twilight_leaf_lamp_shoulder": ["Dịu ánh đèn hông trên lá lúc chạng vạng", 1.],
	&"night_leaf_lamp_shoulder": ["Dịu ánh đèn hông trên lá ban đêm", 1.],
	&"portable_leaf_opening": ["Mở tán lá trước nhân vật", 1.],
	&"portable_moon_balance": ["Tương phản trăng và đèn", 1.],
	&"portable_pool_softness": ["Dịu ánh đèn sát vách", 1.],
	&"canopy_direct_softness": ["Dịu nắng trên tán cao", 1.],
	&"dawn_canopy_response": ["Chiều sâu tán lá buổi sáng", 1.],
	&"late_canopy_sun": ["Dịu nắng còn lại khi lên đèn", 1.],
	&"forest_path_light": ["Forest path light", 1.],
	&"forest_path_dusk": ["Đèn lối rừng lúc chạng vạng", 1.],
	&"forest_path_placement": ["Vị trí đèn lối rừng", 1.],
	&"forest_path_lamppost": ["Cột đèn lối rừng", 1.],
	&"forest_path_beam": ["Path light beam", 1.],
	&"forest_path_air": ["Path light in mist", 1.],
	&"forest_path_air_beam": ["Hướng đèn trong sương", 1.],
	&"bloom": ["Bloom", 2.],
	&"bloom_spread": ["Bloom spread", 2.],
	&"bloom_diffusion": ["Độ mềm bloom", 1.],
	&"daylight_bloom_diffusion": ["Độ mềm bloom sáng / chiều", 1.],
	&"night_soft_bloom": ["Ánh tán mềm ban đêm", 1.],
	&"twilight_soft_bloom": ["Ánh tán mềm chạng vạng", 1.],
	&"world_outline_strength": ["World Outline", 4.],
	&"world_outline_width": ["Độ dày viền", 4.],
	&"daylight_haze": ["Daylight haze softness", 1.],
	&"daylight_haze_spill": ["Light spread into shade", 1.],
	&"humid_light": ["Humid light diffusion", 1.],
	&"humid_depth": ["Diffusion by depth (preview)", 1.],
	&"tree_wind": ["Tree canopy wind", CrownWind.MAX_STRENGTH],
	&"spruce_leaf_filter": ["Dịu chi tiết vân sam khi zoom xa", 1.],
	&"night_path_chroma": ["Night path color", 1.],
	&"source_path_chroma": ["Dịu sắc đất lối rừng", 1.],
	&"day_path_chroma": ["Cân sắc đất lối đi sáng và chiều", 1.],
	&"exposure": ["Local exposure", 1.],
	&"daylight_shadow_lift": ["Daylight shadow lift", 1.],
	&"daylight_air_chroma": ["Sắc không khí theo chiều sâu", 1.],
	&"daylight_vignette_softness": ["Dịu rìa khung ban ngày", 1.],
	&"daylight_shade_retention": ["Chiều sâu bóng râm qua sương", 1.],
	&"green_shadow_exposure_trim": ["Giữ sắc độ cỏ trong râm", 1.],
	&"twilight_shadow_lift": ["Giữ chiều sâu vùng râm", 1.],
	&"grade": ["Reference finish", 1.],
}
const LIGHTING_MIX_PATH := "user://world_map_lighting_mix.cfg"
const LIGHTING_MIX_VERSION := 289
const CANOPY_CUE_CONTROLS := [&"canopy_player_cue", &"canopy_cue_day_tone", &"canopy_cue_tint",
	&"canopy_cue_lift", &"canopy_day_gain", &"canopy_cue_clarity", &"canopy_cue_softness", &"canopy_cue_shape", &"canopy_cue_transition", &"cue_leaf_fill", &"trunk_reveal"]
const SWITCH_CONTROLS := [&"forest_path_placement", &"forest_replay_placement", &"forest_path_lamppost", &"cliff_vista", &"fixed_fixture_body"]
const NIGHT_MIST_MAX_GAIN := 4.0
const PATH_BEAM_AIM_XZ := Vector2(-24.0, 18.0)
const DAYLIGHT_SHADOW_SOFTNESS := 1.15
const NEAR_HAZE_FADE_START := .86
const KEY_LUMA := Vector3(.2126, .7152, .0722)
const MOON_TINT := Color("#b6cdf5")
const DAWN_MOON_HOURS := Vector2(3.5, 4.5)
const DAWN_KEY_RECOVERY_MAX_MINUTES := 30.
const EVENING_MOON_HOURS := Vector2(19.5, 21.)
var moonlight_enabled := true
var night_reference_atmosphere := true
var _night_reference_toggle: CheckButton
const BALANCED_ATMOSPHERE := {
	&"display_edge_strength": 0.,
	&"bloom_local_response": 0.,
	&"night_bloom_prefilter": 0.,
	&"projected_sun": 0.,
	&"noon_projected_sun": 0.,
	&"noon_depth_haze": 0.,
	&"sunlit_mist": 0.,
	&"basin_sunlit_mist": 0.,
	&"daylight_haze": 0.,
	&"daylight_haze_spill": 0.,
	&"sky_chroma": .65,
	&"noon_sky_chroma": 0.,
	&"stone_shade_fill": 0.,
	&"stone_shade_reach": 0.,
	&"grade": .55,
	&"exposure": .9,
	&"player_sky": 1.25,
	&"player_bounce": 0.,
	&"foot_contact": 0.,
	&"daylight_bounce": 0.,
	&"grass_sky": 0.,
	&"spruce_sky": 0.,
	&"tree_shade": 0.,
	&"forest_daylight_accents": 0.,
	&"forest_path_air": 0.,
	&"forest_path_beam": 0.,
	&"lantern_grass_tone": 0.,
	&"oak_leaf_tint": 0.,
	&"near_haze": 1.,
}
const BALANCED_DAY_REFERENCE_FINISH := .75
var _lighting_mix: Dictionary = {}
var _lighting_sliders: Dictionary = {}
var _balanced_preview := false
var _balanced_toggle: CheckButton
const SceneLightingMix = preload("res://scripts/scene_lighting_mix.gd")
var _scene_mix_button: Button
var _additional_mix_buttons: Array[Button] = []
var _near_haze_toggle: CheckButton
var _save_mix_button: Button
var _vignette:ColorRect
var point_response=preload("res://scripts/world_map_point_response.gd").new()
var captured_lantern_dawn:=true
var _lantern_dawn_toggle:CheckButton
## Resting emitter height above the rendered player root, measured in the idle comparison.
const LANTERN_REST_HEIGHT_M := 0.65
## Additional height calibrated to the two captured light-to-face separations.
const LANTERN_OVERHEAD_LIFT_M := 2.06
## Mobile HDR fit from the captured visible lamp core and locked gameplay comparisons.
const LANTERN_EMISSION_GAIN := 16.
var lantern_overhead := true
var _lantern_overhead_toggle: CheckButton
static var _point_kernel_owner:WeakRef
var _point_kernel_camera := Vector3.INF
var _point_lights:Dictionary={}
var point_kernel_state:=Vector4.ZERO
var _lantern_grass_tone := 0.0
var _dawn_turf_color := 0.0
var path_beam_state := Vector4.ZERO
var point_soft_state:=Vector2.ZERO
var player_soft_source:=false
var _soft_source_toggle:CheckButton
var source_point_cutoff:=true
var _point_cutoff_toggle:CheckButton
var source_warm_light:=false
var _warm_kernel_toggle:CheckButton
var noninverse_player_light:=true
var _point_response_toggle:CheckButton
var _player_light:OmniLight3D
var _lantern_shadow_viewport: Viewport
var _lantern_shadow_original_size := 0
var _shadow_player: OmniLight3D
var _shadow_player_weight := 0.
var _shadow_fixture: OmniLight3D
var _shadow_fixture_weight := 0.
var _kai_skin: KaiSkin
var _survivors: Dictionary[int, SurvivorSkin] = {}
var _active_skin := PlayerSkin.MD2
var _skin_picker: OptionButton
var _md2_skin_visibility: Dictionary[MeshInstance3D, bool] = {}
var _evening_lantern_bounds := Vector2.ZERO
var _atmosphere_picker:OptionButton
var _legacy_sky_button:CheckButton
var mist:Node3D
var directional_air := DirectionalAir.new()
var afternoon_lighting := AfternoonLighting.new()
var player_contact: Node
var spatial_mist:=true
var near_haze_enabled: bool:
	get: return float(_lighting_mix.get(&"near_haze", _lighting_scale_default(&"near_haze"))) > 0.
	set(value):
		if value != near_haze_enabled:
			set_lighting_scale(&"near_haze", 1. if value else 0.)
var phase_air=preload("res://scripts/world_map_phase_air.gd").new()
var measured_atmosphere:=true
var coupled_bloom:=true
var coherent_bloom:=true
var measured_bloom_response:=true
var _shape_toggle:CheckButton
var source_bloom_shape:=false
var bloom_response=preload("res://scripts/world_map_bloom_response.gd").new()
var gentle_noon:=true
var grade_review:Node
var phase_finish:Node
var hdr_air:=true
var _hdr_owned:=false
var _hdr_saved:=false
var _hdr_viewport:Viewport
var captured_scatter:=true
var shadowed_scatter:=true
var air_light=preload("res://scripts/world_map_air_light.gd").new()
var _mist_sample:Dictionary={}
var _day:Dictionary={}
var _environment:Environment
var _time_applied:=false
var _environment_edit_depth:=0
var _settings := preload("res://scripts/world_map_settings.gd").new()
var _mix_before_drag: Dictionary = {}
var _hint:Label
var _elapsed:=0.
var _cycle_button:CheckButton
var _exposure_button:CheckButton
var _player_material_note:Label
var _terrain_light_note:Label
var _fps_label:Label
var _fps_elapsed:=0.
const ENV_FIELDS:=["ambient_light_color","ambient_light_energy","background_color","tonemap_exposure","adjustment_saturation","adjustment_contrast","fog_light_color","fog_density","fog_depth_begin","fog_depth_end","fog_depth_curve","fog_light_energy","glow_enabled","glow_intensity","glow_bloom","glow_hdr_threshold"]

func make_player(use_private: bool = true, preview := false)->Node3D:
	private_primary = use_private and PlayerFactory.uses_private_player()
	# The rig may be shared without selecting Forest's map-specific pipeline.
	if preview and PlayerFactory.uses_private_player() and OS.has_feature("editor") and ResourceLoader.exists(PlayerFactory.PRIVATE_ADAPTER):
		var candidate := PlayerFactory.create(true)
		var path: String = candidate.private_model_path()
		if FileAccess.file_exists(path) and FileAccess.file_exists(path.get_basename() + ".json"):
			return candidate
		candidate.free()
	var selected := PlayerFactory.create(private_primary)
	if selected.process_mode == Node.PROCESS_MODE_DISABLED:
		unavailable_reason = "Primary A&S/MD2 + Sabre requires the private editor workspace. No reference assets are included in builds."
	return selected

func _setup_player_contact() -> void:
	player_contact = PlayerContact.new()
	add_child(player_contact)
	player_contact.setup(level)

func _setup_world_plants() -> void:
	if level.player.has_method("setup_world_vegetation"):
		plants = level.player.setup_world_vegetation(level)

func _setup_world_audio() -> void:
	if level.player.has_method("setup_world_audio"):
		level.player.setup_world_audio(level)
	set_audio_enabled(false)

func setup(world:Node3D)->void:
	level=world;process_priority=-10
	_biome_profile = world.get("biome_graphics")
	if private_primary and _biome_profile != null and _biome_profile.use_forest_reference:
		forest = FOREST.new(_biome_profile.atmosphere_reference_path, _biome_profile.atmosphere_reference_sha256)
		_weather_profile = _biome_profile.overcast
		if _weather_profile != null:
			_weather.set_target(_biome_profile.start_overcast, 0.)
		hour = fposmod(_biome_profile.start_hour, 24.)
		cycle_enabled = _biome_profile.auto_cycle
	elif private_primary and _biome_profile == null:
		forest = FOREST.new()
		_legacy_twilight_profile = BiomeProfile.new()
	if private_primary or level._uses_portable_biome():
		_setup_player_contact()
	if not private_primary:
		if level._uses_portable_biome():
			if OS.get_environment("GAF_SHOWCASE_PLAYER") != "original":
				distant_terrain.prepare(level, Vector3.INF, level.distant_terrain_layout_sha)
		else:
			build_basic_settings()
		return
	_setup_point_lighting()
	projected_sun.setup()
	RenderingServer.global_shader_parameter_set("gaf_sun_opening_gain", 0.)
	RenderingServer.global_shader_parameter_set("gaf_diffuse_opening", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_stone_shade_fill", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_shadow_diffuse_sun", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_turf_cast_shade_fill", Vector2.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_projected_shadow_fill", 0.)
	RenderingServer.global_shader_parameter_set("gaf_shadow_diffuse_tint", Vector3.ONE)
	RenderingServer.global_shader_parameter_set("gaf_ground_shadow_fill_reduction", Vector2.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_stone_foot_fill", 0.)
	RenderingServer.global_shader_parameter_set("gaf_stone_top_shadow_fill", Vector2.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_stone_tread_overcast_mix", 0.)
	RenderingServer.global_shader_parameter_set("gaf_stone_tread_sky_headroom", 0.)
	RenderingServer.global_shader_parameter_set("gaf_stone_tread_local_sky_scale", 1.)
	RenderingServer.global_shader_parameter_set("gaf_stone_shelf_state", Vector3.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_stone_wall_shadow_fill", 0.)
	RenderingServer.global_shader_parameter_set("gaf_grass_terrace_shadow_state", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_near_wall_fill", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_path_sun_response", Vector2.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_path_sun_core", Vector2.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_path_sun_core_direction", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_path_projector_lift", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_path_shade_sky", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_path_sky_chroma", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_stone_projector_lift", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_stone_top_sun_gain", 0.)
	RenderingServer.global_shader_parameter_set("gaf_stone_shade_reach", 0.)
	RenderingServer.global_shader_parameter_set("gaf_stone_wall_return", 0.)
	RenderingServer.global_shader_parameter_set("gaf_sheltered_stone_return", 0.)
	RenderingServer.global_shader_parameter_set("gaf_stone_sunset_beam", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_stone_sun_warmth", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_stone_sun_spectrum", STONE_SUN_SPECTRUM_DEFAULT)
	RenderingServer.global_shader_parameter_set("gaf_turf_shade_key", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_turf_sun_chroma", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_turf_sun_blue", TURF_SUN_BLUE)
	RenderingServer.global_shader_parameter_set("gaf_turf_sun_lobe", TURF_SUN_LOBE)
	if not _flat_lab:
		DiffuseRegion.claim(self)
	RenderingServer.global_shader_parameter_set("gaf_replay_bounce", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_replay_surface", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gaf_replay_surface_field", null)
	RenderingServer.global_shader_parameter_set("gaf_path_beam",Vector4.ZERO)
	if level.player.get("primary_ready")!=true and unavailable_reason.is_empty():
		unavailable_reason="Private A&S/MD2 + Sabre data missing. Set MD2_RESEARCH_ROOT to the private research folder and restart."
	level.terrain_sky.set_enabled(false)
	if level.grove == null or not level.grove.source_oaks:
		level.set_grove_visible(false,level.player.global_position)
	_setup_world_plants()
	if level.look.local_exposure_available():
		level.look.set_local_exposure(true)
		level.look._exposure_effect.set_review_strength(bounded_exposure_strength())
	_setup_world_audio()
	_capture_day()
	_setup_atmosphere()
	if mist != null:
		directional_air.setup(level, self)
		if directional_air.available():
			mist.effect.directional_grid = directional_air.texture
			mist.effect.directional_region = directional_air.region_available()
			mist.effect.directional_provider = directional_air.volume_parameters
			if _biome_profile != null and _biome_profile.sunlit_mist_response_by_hour != null:
				mist.effect.directional_response_provider = _directional_mist_response
	var terrace_profile := PlayableTerrace.read_profile(level, level.playable_terrace_profile, level.playable_terrace_sha256)
	distant_terrain.prepare(level, level.distant_terrain_origin, level.distant_terrain_layout_sha,
		StringName(terrace_profile.get("section", "")))
	if level.cliff_relief_reach > 0 and is_instance_valid(distant_terrain.vista):
		var ridge := CliffRelief.new()
		if ridge.build_relief(level, level.cliff_relief_reach, level.cliff_relief_tree_sites):
			cliff_relief = ridge
			ridge.name = "NorthernRidgeline"
			ridge.hide()
			level.add_child(ridge)
		else:
			ridge.free()
	if level.exterior_ground_reach > 0 and is_instance_valid(distant_terrain.vista):
		var foothills := ExteriorGround.new()
		var contacts := _biome_profile != null and _biome_profile.exterior_tread_contact_by_hour != null
		if foothills.build(level, level.exterior_ground_reach, contacts):
			exterior_ground = foothills
			foothills.name = "ExteriorGround"
			foothills.hide()
			level.add_child(foothills)
		else:
			foothills.free()
	if not terrace_profile.is_empty() and distant_terrain.linked_section != null and distant_terrain.material != null:
		var insert := PlayableTerrace.new()
		var atlas: Texture2D = distant_terrain.material.get_shader_parameter("terrain_atlas")
		if insert.configure(level, plants, distant_terrain.linked_section, atlas, terrace_profile):
			playable_terrace = insert
			insert.name = "PlayableTerrace"
			level.add_child(insert)
		else:
			insert.free()
	if level.playable_boulder_xz.is_finite():
		var boulder := PlayableBoulder.new()
		if boulder.configure(level, plants, level.playable_boulder_xz, level.playable_boulder_yaw_degrees, level.playable_boulder_layout_sha):
			playable_boulder = boulder
			boulder.name = "PlayableBoulder"
			level.add_child(boulder)
		else:
			boulder.free()
	_setup_basin_boulders()
	if not level.forest_moss_placements.is_empty():
		var moss := ForestMoss.new()
		if moss.configure(level, level.forest_moss_placements):
			forest_moss = moss
			moss.name = "ForestLedgeMoss"
			level.add_child(moss)
			level.geometry.register_cliff_foliage(forest_moss.material)
		else:
			moss.free()
	if not level.forest_understory_placements.is_empty():
		var understory := ForestUnderstory.new()
		var moss_atlas: Texture2D = forest_moss.material.get_shader_parameter("source_atlas") if forest_moss != null else null
		var forest_atlas: Texture2D = plants.forest_fern_atlas() if plants != null else null
		if understory.configure(level, level.forest_understory_placements, moss_atlas, forest_atlas):
			forest_understory = understory
			understory.name = "ForestUnderstory"
			level.add_child(understory)
			for material in forest_understory.materials:
				level.geometry.register_cliff_foliage(material)
		else:
			understory.free()
	if not level.forest_wall_vine_placements.is_empty():
		var wall_vines := ForestUnderstory.new()
		if wall_vines.configure_wall_vines(level, level.forest_wall_vine_placements):
			forest_wall_vines = wall_vines
			forest_wall_vines.name = "ForestWallVines"
			level.add_child(forest_wall_vines)
			for material: ShaderMaterial in forest_wall_vines.materials:
				level.geometry.register_cliff_foliage(material)
				material.set_shader_parameter("travelling_breeze", level.look.travelling_breeze)
				level.look.wind_materials.append(material)
		else:
			wall_vines.free()
	sync_spruce_leaf_filter()
	_build_ui()
	set_source_terrain(true)
	_refresh_lantern_glow()
	if forest_active() and unavailable_reason.is_empty() and not _balanced_preview \
			and atmosphere_review == "combined" and _lighting_scale(&"forest_replay_emission") > 0.:
		var prepare_surface := _lighting_scale(&"forest_replay_placement") == 1. \
			and _lighting_scale(&"forest_replay_bounce") > 0. and _lighting_scale(&"forest_replay_surface_bounce") > 0.
		forest_replay.prepare(level, prepare_surface)
	phase_finish.prepare_lantern_shader()
	for id in ["Help","Status"]:
		var helper := _settings_hud().get_node_or_null(id) as Control
		if helper != null: helper.hide()
	DisplayServer.window_set_title("GameAssetFactory · Overworld Showcase · A&S / MD2 Sabre · L HUD")
	print("WORLD_MAP_SHOWCASE_READY ",JSON.stringify({"primary_ready":unavailable_reason.is_empty(),"private_external":true,"hour":hour,"experimental_terrain_sky":false}))

func setup_flat_lab(world: Node3D) -> void:
	level = world
	_flat_lab = true
	process_priority = -10
	forest = FOREST.new()
	if forest_active():
		_setup_point_lighting()
		projected_sun.setup()
	_capture_day()
	_setup_atmosphere()
	_create_atmosphere_overlay(level.get_node("HUD"))
	_refresh_lantern_glow()
	apply_time()
	_update_mist()

func _setup_point_lighting() -> void:
	_point_kernel_owner = weakref(self)
	RenderingServer.frame_pre_draw.connect(_sync_point_camera)
	_watch_local_lights()


func _watch_local_lights() -> void:
	if get_tree().node_added.is_connected(_track_point_light):
		return
	get_tree().node_added.connect(_track_point_light)
	for light in get_tree().root.find_children("*", "Light3D", true, false):
		_track_point_light(light)

func create_player_light() -> OmniLight3D:
	_watch_local_lights()
	var light := OmniLight3D.new()
	light.name = "AtmospherePlayerLight"
	light.shadow_caster_mask = TerrainGeometry.LANTERN_TERRAIN_LAYER
	light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	# Align the paraboloid split with the layout, independently of the lantern mesh.
	var yaw: float = level.biome_lantern_shadow_yaw_degrees
	if is_finite(yaw):
		light.rotation.y = deg_to_rad(yaw)
	light.shadow_blur = 1.55
	light.light_cull_mask = 1
	light.hide()
	return light


func _setup_atmosphere() -> void:
	if forest.available():
		_evening_lantern_bounds = Vector2(forest.sample(point_response.EVENING_START).player_light_weight,
			forest.sample(point_response.EVENING_END).player_light_weight)
		_player_light = create_player_light()
		_player_light.omni_range=forest.player_range;_player_light.omni_attenuation=2.;_player_light.position.y=1.4
		level.player.add_child(_player_light)
		mist=preload("res://scripts/world_map_atmosphere_volume.gd").new();level.get_node("Camera3D").add_child(mist);mist.setup();mist.material_provider=_mist_materials;mist.medium_state=_mist_state;mist.path_light_provider=_path_air_source;mist.compositor_owned=func(c):return c==level.look._exposure_compositor
		mist.lantern_light = _player_light
		if not _flat_lab:
			mist.lantern_blockers = level.geometry.mist_blockers
			if level.biome_path_lamp_xz.is_finite() and is_finite(level.biome_path_lamp_probe_y):
				mist.effect.path_blockers = level.geometry.mist_blockers
	grade_review=preload("res://scripts/world_map_grade_review.gd").new();add_child(grade_review);grade_review.setup(self)
	phase_finish=PHASE_FINISH.new();add_child(phase_finish);phase_finish.setup(self)

func _capture_day()->void:
	_environment=level.get_node("WorldEnvironment").environment
	_day.clear()
	for field:String in ENV_FIELDS:_day[field]=_environment.get(field)
	var sun:DirectionalLight3D=level.get_node("Sun")
	_day.sun_rotation=sun.rotation_degrees;_day.sun_color=sun.light_color;_day.sun_energy=sun.light_energy
	_day.sun_shadow_opacity=sun.shadow_opacity
	_time_applied=false
	_forest_expected.clear();_forest_hour=INF

func is_day_anchor()->bool:return is_equal_approx(hour,12.)

func set_audio_enabled(value:bool)->void:
	audio_enabled=value
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"),not value)
	var actor=level.player
	if actor.get("reference_audio")!=null:actor.reference_audio.enabled=value
	if level.heavy_landing_audio != null:level.heavy_landing_audio.set_surface_landing_enabled(value)
	if actor.get("environment_audio")!=null and actor.environment_audio.audio!=null:
		actor.environment_audio.audio.ambient_enabled=value
		actor.environment_audio.audio.footsteps_enabled=value;actor.environment_audio.audio.rustle_enabled=value

func _restore_day()->void:
	_forest_medium_key_energy = -1.
	sunrise_elevation_active = false
	key_response_active=false
	key_direction_active=false
	sky_response_active=false
	mist_source_active=false
	if phase_finish!=null:phase_finish.restore_environment()
	if grade_review!=null:grade_review.release()
	if not _time_applied or _day.is_empty():return
	for field:String in ENV_FIELDS:_environment.set(field,_day[field])
	var sun:DirectionalLight3D=level.get_node("Sun")
	sun.rotation_degrees=_day.sun_rotation;sun.light_color=_day.sun_color;sun.light_energy=_day.sun_energy
	sun.shadow_opacity=_day.sun_shadow_opacity
	_time_applied=false
	_forest_expected.clear();_forest_hour=INF
	if _vignette!=null:_vignette.hide()
	if _player_light!=null:_player_light.hide()
	if mist!=null:mist.hide()
	_mist_sample.clear()

func set_spatial_mist(value:bool)->void:
	_restore_day();spatial_mist=value;apply_time()
	_update_mist()

func set_measured_atmosphere(value:bool)->void:
	measured_atmosphere=value
	_restore_day();apply_time();_update_mist()

static func noon_direct_scale(time:float)->float:
	if not is_finite(time):return 1.
	var h:=fposmod(time,24.)
	var weight:=smoothstep(7.,12.,h) if h<=12. else 1.-smoothstep(12.,16.5,h)
	return lerpf(1.,GENTLE_NOON_DIRECT_SCALE,weight)

func set_gentle_noon(value:bool)->void:
	gentle_noon=value
	if level==null or level.look==null or level.look.stage!=2:return
	_restore_day();apply_time()
	if level.terrain_light!=null:level.terrain_light.bind(true)
	if level.player_light!=null:level.player_light.refresh(true)
	level.look._refresh_ground_bounce();_update_mist()

func set_captured_key_response(value:bool)->void:
	captured_key_response=value
	if level==null or level.look==null or level.look.stage!=2:return
	_restore_day();apply_time()
	if level.terrain_light!=null:level.terrain_light.bind(true)
	if level.player_light!=null:level.player_light.refresh(true)
	level.look._refresh_ground_bounce();_update_mist()

func set_captured_key_direction(value:bool)->void:
	captured_key_direction=value
	if level==null or level.look==null or level.look.stage!=2:return
	_restore_day();apply_time()
	if level.terrain_light!=null:level.terrain_light.bind(true)
	if level.player_light!=null:level.player_light.refresh(true)
	level.look._refresh_ground_bounce();_update_mist()

func _apply_captured_direction(sun:DirectionalLight3D)->void:
	key_direction_active=false
	if not captured_key_direction or not direction_response.available()or is_day_anchor()or _day.is_empty():return
	var noon:=Basis.from_euler(Vector3(_day.sun_rotation)*(PI/180.),sun.rotation_order).z.normalized()
	var direction:Vector3=direction_response.sample(hour,noon)
	if direction==Vector3.ZERO:return
	sun.rotation=Basis.looking_at(-direction,Vector3.UP).get_euler(sun.rotation_order)
	key_direction_active=true

func set_captured_sky_response(value:bool)->void:
	captured_sky_response=value
	_sync_moon_sky_tint_slider()
	if level==null or level.look==null or level.look.stage!=2:return
	_restore_day();apply_time()
	if level.ambient!=null:level.ambient.refresh()
	if level.terrain_light!=null:level.terrain_light.bind(true)
	if level.player_light!=null:level.player_light.refresh(true)
	level.look._refresh_ground_bounce();_update_mist()

func _apply_captured_sky(env:Environment)->void:
	sky_response_active=false
	if not captured_sky_response or not sky_response.available()or is_day_anchor():return
	var noon:=forest.sample(12.)
	var base:Color=Color(_day.ambient_light_color).srgb_to_linear()
	var source:=Vector3(base.r,base.g,base.b);var luma:=Vector3(.2126,.7152,.0722)
	var tinted:Vector3=source*noon.ambient_tint
	tinted*=source.dot(luma)/maxf(tinted.dot(luma),.000001)
	var rgb:Vector3=tinted*_sample_sky_response()
	if not rgb.is_finite()or minf(rgb.x,minf(rgb.y,rgb.z))<0.:return
	var peak:=maxf(1.,maxf(rgb.x,maxf(rgb.y,rgb.z)))
	env.ambient_light_color=Color(rgb.x/peak,rgb.y/peak,rgb.z/peak).linear_to_srgb()
	env.ambient_light_energy=float(_day.ambient_light_energy)*float(noon.ambient_energy_scale)*peak
	sky_response_active=true

func _sample_sky_response() -> Vector3:
	var reference := reference_hour()
	var pinned: Vector3 = sky_response.sample(reference)
	if not _balanced_preview and _biome_profile != null and not _flat_lab:
		pinned = _biome_profile.blend_sky(reference, pinned, sky_response.sample, _lighting_scale(&"sky_blend"))
	var strength := _lighting_scale(&"dawn_sky_transition")
	if _balanced_preview or strength <= 0. or hour >= 4.5 or hour <= reference:
		return pinned
	# Advance the sky source only. Fog and bloom use their existing reference phase.
	return pinned.lerp(sky_response.sample(hour), strength)

func _night_sky_fill_multiplier() -> float:
	if _balanced_preview or not sky_response_active or atmosphere_review != "combined":
		return 1.0
	# The captured sky supplies the phase and color. Calibrate only the scene's
	# diffuse fill relative to the hip light, with the existing moon transition.
	var amount := _lighting_scale(&"night_sky_fill") * moonlight_weight(hour)
	return lerpf(1.0, 3.5, amount)

func _apply_sky_chroma(env: Environment) -> void:
	var manual := lerpf(1., _lighting_scale(&"sky_chroma"), PHASE_FINISH.phase_weight(hour))
	var scale := manual * lerpf(1., .82, _daylight_color_balance_weight())
	if scale == 1.:
		return
	var rgb := env.ambient_light_color.srgb_to_linear()
	var luma := Vector3(rgb.r, rgb.g, rgb.b).dot(Vector3(.2126, .7152, .0722))
	env.ambient_light_color = Color(luma, luma, luma).lerp(rgb, scale).linear_to_srgb()

func _noon_lighting_weight() -> float:
	return smoothstep(10., 12., hour) * (1. - smoothstep(12., 15., hour))

func _apply_noon_sky_chroma(env: Environment) -> void:
	var amount := _lighting_scale(&"noon_sky_chroma") * _noon_lighting_weight()
	if amount <= 0.:
		return
	var color := env.ambient_light_color.srgb_to_linear()
	var source := Vector3(color.r, color.g, color.b)
	# Forest PIX establishes the cool fill target. Calibrate its strength in Godot's diffuse light.
	var tint := Vector3.ONE.lerp(NOON_SKY_TINT, amount)
	var rgb := source * tint
	rgb *= source.dot(KEY_LUMA) / maxf(rgb.dot(KEY_LUMA), .000001)
	var peak := maxf(1., rgb[rgb.max_axis_index()])
	env.ambient_light_color = Color(rgb.x / peak, rgb.y / peak, rgb.z / peak).linear_to_srgb()
	env.ambient_light_energy *= peak

func _apply_twilight_sky(env: Environment) -> void:
	if not sky_response_active or _balanced_preview or not sky_response.twilight_available():
		return
	var profile := _biome_profile if _biome_profile != null else _legacy_twilight_profile
	if profile != null:
		profile.apply_twilight_sky(env, hour, _lighting_scale(&"twilight_sky_chroma"), sky_response.twilight_rgb_to_green)

func _apply_captured_key(sun:DirectionalLight3D)->void:
	key_response_active=false
	if not captured_key_response or not key_response.available()or is_day_anchor():return
	var rgb := _captured_key_rgb(hour)
	if _dusk_key_fade_active():
		var hours := _biome_profile.dusk_key_fade_hours
		var amount := _biome_profile.dusk_key_fade_strength * _lighting_scale(&"dusk_key_fade")
		if amount > 0.:
			rgb = key_response.smooth_dusk_energy(rgb, _captured_key_rgb(hours.x),
				_captured_key_rgb(hours.y), inverse_lerp(hours.x, hours.y, hour), amount)
	if gentle_noon:
		rgb *= noon_direct_scale(hour)
	var peak:=maxf(rgb.x,maxf(rgb.y,rgb.z))
	if peak<=0. or not rgb.is_finite():return
	sun.light_color=Color(rgb.x/peak,rgb.y/peak,rgb.z/peak).linear_to_srgb();sun.light_energy=peak
	key_response_active=true

func _dusk_key_fade_available() -> bool:
	if _biome_profile == null or _balanced_preview or atmosphere_review != "combined" \
			or not captured_key_response or not key_response.evening_available() \
			or RenderingServer.get_current_rendering_method() != &"mobile":
		return false
	var hours := _biome_profile.dusk_key_fade_hours
	return _biome_profile.dusk_key_fade_strength > 0. and hours.is_finite() and hours.x >= 12. \
		and hours.y <= 19.5 and hours.x < hours.y and _lighting_scale(&"evening_key_response") > 0.

func _dusk_key_fade_active() -> bool:
	if not _dusk_key_fade_available():
		return false
	var hours := _biome_profile.dusk_key_fade_hours
	return hour > hours.x and hour < hours.y and not is_equal_approx(hour, hours.x) \
		and not is_equal_approx(hour, hours.y)

func _captured_key_rgb(time:float)->Vector3:
	var noon:=forest.sample(12.)
	var base:Color=Color(_day.sun_color).srgb_to_linear()
	var reference:Vector3=Vector3(base.r,base.g,base.b)*noon.key_color_scale*float(_day.sun_energy)*float(noon.key_scale)
	var evening_strength := 0.0 if _balanced_preview else _lighting_scale(&"evening_key_response")
	var afternoon_weight := 0.0
	if not _balanced_preview and _biome_profile != null:
		afternoon_weight = DayNight.sample_curve(_biome_profile.afternoon_key_by_hour, time / 24., 0.) \
			* _lighting_scale(&"afternoon_key_response")
	return reference * key_response.sample_afternoon(time, evening_strength, afternoon_weight)

func _sync_moon_sky_tint_slider() -> void:
	var slider := _lighting_sliders.get(&"moon_sky_tint") as HSlider
	if slider != null:
		# At the noon anchor the sky is available but deliberately not sampled.
		slider.editable = not _balanced_preview and moonlight_enabled and atmosphere_review == "combined" \
			and captured_sky_response and sky_response.available()

func set_moonlight_enabled(value:bool)->void:
	if moonlight_enabled==value:return
	moonlight_enabled=value
	_sync_moon_sky_tint_slider()
	_forest_hour=INF
	apply_time()
	_update_mist()

static func moonlight_weight(time:float)->float:
	if not is_finite(time):return 0.
	var h:=fposmod(time,24.)
	return 1.-smoothstep(DAWN_MOON_HOURS.x,DAWN_MOON_HOURS.y,h) if h<12. else smoothstep(EVENING_MOON_HOURS.x,EVENING_MOON_HOURS.y,h)

func reference_hour() -> float:
	if not night_reference_atmosphere or phase_air.anchors.is_empty() or not sky_response.available():
		return hour
	var midnight := 24. if hour > 12. else 0.
	return fposmod(lerpf(hour, midnight, moonlight_weight(hour)), 24.)

func set_night_reference_atmosphere(value: bool) -> void:
	if night_reference_atmosphere == value:
		return
	night_reference_atmosphere = value
	if _night_reference_toggle != null:
		_night_reference_toggle.set_pressed_no_signal(value)
	if level == null:
		return
	_forest_hour = INF
	apply_time()
	level.look._refresh_ground_bounce()
	_update_mist()

func _moon_shadow_handoff_available() -> bool:
	return not _balanced_preview and atmosphere_review == "combined" and forest_active() \
		and _biome_profile != null and is_finite(_biome_profile.moon_shadow_handoff_strength) \
		and _biome_profile.moon_shadow_handoff_strength > 0.


func _moon_shadow_progress(weight: float) -> float:
	var ramp := _biome_profile.moon_shadow_turn_ramp
	if not is_finite(ramp) or ramp <= 0.:
		return weight
	ramp = minf(ramp, .40)
	var phase := inverse_lerp(EVENING_MOON_HOURS.x, EVENING_MOON_HOURS.y, hour)
	# Integrate a smoothly rising speed, a steady turn, and a mirrored slowdown.
	var half_phase := minf(phase, 1. - phase)
	var ease := minf(half_phase / ramp, 1.)
	var ease_progress := ramp * ease * ease * ease * (1. - .5 * ease)
	var progress := (ease_progress + maxf(half_phase - ramp, 0.)) / (1. - ramp)
	return progress if phase <= .5 else 1. - progress


func _dawn_handoff_window() -> Vector4:
	if not moonlight_enabled or hour <= DAWN_MOON_HOURS.x \
			or hour >= DAWN_MOON_HOURS.y + DAWN_KEY_RECOVERY_MAX_MINUTES / 60. \
			or not _moon_shadow_handoff_available():
		return Vector4.ZERO
	var window: Vector4 = _biome_profile.dawn_shadow_handoff_hours
	if not window.is_finite() or window.x < DAWN_MOON_HOURS.x or window.w > DAWN_MOON_HOURS.y \
			or window.x >= window.y or window.y >= window.z or window.z >= window.w:
		return Vector4.ZERO
	return window if hour > window.x and hour < _dawn_key_recovery_end(window) else Vector4.ZERO


func _dawn_key_recovery_end(window: Vector4) -> float:
	var extension := _biome_profile.dawn_key_recovery_extension_minutes
	if not is_finite(extension):
		return window.w
	return window.w + clampf(extension, 0., DAWN_KEY_RECOVERY_MAX_MINUTES) / 60.


func _dawn_beam_gain(window: Vector4, mix: float) -> float:
	var recovery := smoothstep(window.z, _dawn_key_recovery_end(window), hour)
	var power := _biome_profile.dawn_key_recovery_power
	if is_finite(power) and power > 1.:
		recovery = pow(recovery, minf(power, 2.))
	# Dim the direct moonlight while the shadow turns, then restore sunlight.
	var beam := 1. - smoothstep(window.x, window.y, hour) + recovery
	return lerpf(1., beam, mix)


func _apply_key_mix(sun: DirectionalLight3D, dawn: Vector4, dawn_mix: float, solar_scale: float) -> void:
	var weight:=moonlight_weight(hour) if moonlight_enabled else 0.
	var sunlight:=_lighting_scale(&"sun") * solar_scale
	if weight<=0.:
		sun.light_energy*=sunlight
		return
	var source:=sun.light_color.srgb_to_linear()
	var solar:=Vector3(source.r,source.g,source.b)*sun.light_energy*sunlight
	var tint:=MOON_TINT.srgb_to_linear()
	var moon:=Vector3(tint.r,tint.g,tint.b)
	# The native midnight key anchors luminance. The cool color and schedule
	# are original art choices. A single directional light owns both phases.
	var night_luma:=_captured_key_rgb(0.).dot(KEY_LUMA) if key_response.available() else float(_day.sun_energy)*.012
	moon*=night_luma*_lighting_scale(&"moon")/moon.dot(KEY_LUMA)
	var rgb:=solar.lerp(moon,weight)
	var peak:=maxf(rgb.x,maxf(rgb.y,rgb.z))
	sun.light_energy=peak
	if peak>0.:
		sun.light_color=Color(rgb.x/peak,rgb.y/peak,rgb.z/peak).linear_to_srgb()
	var noon_rotation:=Vector3(_day.sun_rotation)*(PI/180.)
	var noon_direction:=Basis.from_euler(noon_rotation,sun.rotation_order).z.normalized()
	var direction:Vector3=direction_response.sample(0.,noon_direction) if captured_key_direction else Vector3.ZERO
	if direction==Vector3.ZERO:
		var midnight:=palette.sample(0.)
		var noon:=palette.sample(12.)
		var rotation:=noon_rotation+Vector3(midnight.pitch-noon.pitch,midnight.yaw-noon.yaw,0.)*(PI/180.)
		direction=Basis.from_euler(rotation,sun.rotation_order).z
	var direction_mix := smoothstep(.65, 1., weight)
	if hour > 12. and weight < 1. and _moon_shadow_handoff_available():
		var amount := _biome_profile.moon_shadow_handoff_strength * _lighting_scale(&"moon_shadow_handoff")
		direction_mix = lerpf(direction_mix, _moon_shadow_progress(weight), clampf(amount, 0., 1.))
	if dawn_mix > 0. and hour < dawn.w:
		var solar_direction := sun.basis.z.normalized()
		var stock_direction := solar_direction.slerp(direction, direction_mix).normalized()
		var turn := smoothstep(dawn.y, dawn.z, hour)
		var azimuth := lerp_angle(atan2(direction.x, direction.z), atan2(solar_direction.x, solar_direction.z), turn)
		var elevation := lerpf(asin(direction.y), asin(solar_direction.y), turn)
		var dawn_direction := Vector3(sin(azimuth) * cos(elevation), sin(elevation), cos(azimuth) * cos(elevation))
		var heading := stock_direction.slerp(dawn_direction, dawn_mix).normalized()
		sun.rotation = Basis.looking_at(-heading, Vector3.UP).get_euler(sun.rotation_order)
		return
	if direction_mix>0.:
		direction=sun.basis.z.normalized().slerp(direction,direction_mix).normalized()
		sun.rotation=Basis.looking_at(-direction,Vector3.UP).get_euler(sun.rotation_order)

func _apply_sunrise_key(sun: DirectionalLight3D) -> void:
	if _balanced_preview or atmosphere_review != "combined" or not captured_key_response or not key_response.sunrise_available():
		return
	var weight := .65 * _lighting_scale(&"sunrise_key_response") * smoothstep(3.5, 4.0, hour) * (1.0 - smoothstep(7.0, 9.0, hour))
	if weight <= 0.0:
		return
	var color := sun.light_color.srgb_to_linear()
	var current := Vector3(color.r, color.g, color.b) * sun.light_energy
	var reference := _captured_key_rgb(12.0) * _lighting_scale(&"sun")
	# The WorldMap clock placement and partial blend are art calibration.
	var rgb := current.lerp(reference * key_response.sample_sunrise(hour), weight)
	var peak := maxf(rgb.x, maxf(rgb.y, rgb.z))
	if peak > 0.0:
		sun.light_color = Color(rgb.x / peak, rgb.y / peak, rgb.z / peak).linear_to_srgb()
		sun.light_energy = peak

func _apply_sunrise_elevation(sun: DirectionalLight3D) -> void:
	sunrise_elevation_active = false
	if _balanced_preview or atmosphere_review != "combined" or not key_direction_active \
			or not key_response.sunrise_elevation_available() or hour <= 4.5 or hour >= 8.5:
		return
	var weight := _lighting_scale(&"sunrise_elevation") * smoothstep(4.5, 5.5, hour)
	weight *= lerpf(0.50, 0.30, smoothstep(6.0, 7.0, hour)) * (1.0 - smoothstep(7.0, 8.5, hour))
	if weight <= 0.0:
		return
	var noon := Basis.from_euler(Vector3(_day.sun_rotation) * (PI / 180.0), sun.rotation_order).z
	var target: float = key_response.sample_sunrise_up(hour) * noon.y / direction_response.anchors[-1].y
	var direction := sun.basis.z
	var up := lerpf(direction.y, clampf(target, 0.0, noon.y), weight)
	if is_equal_approx(up, direction.y):
		return
	var horizontal := Vector3(direction.x, 0.0, direction.z).normalized()
	var adjusted := horizontal * sqrt(1.0 - up * up) + Vector3.UP * up
	sun.rotation = Basis.looking_at(-adjusted, Vector3.UP).get_euler(sun.rotation_order)
	sunrise_elevation_active = true


func set_source_bloom_shape(value:bool)->void:
	source_bloom_shape=value;set_coupled_bloom(coupled_bloom)

func set_measured_bloom_response(value:bool)->void:
	measured_bloom_response=value;set_coupled_bloom(coupled_bloom)

func night_soft_bloom_weight() -> float:
	if _balanced_preview or atmosphere_review != "combined" or not coupled_bloom \
		or not measured_bloom_response or not bloom_response.available():
		return 0.0
	return _lighting_scale(&"night_soft_bloom") * moonlight_weight(hour)

func twilight_finish_weight() -> float:
	if _balanced_preview or atmosphere_review != "combined" or not sky_response.twilight_available():
		return 0.0
	return _twilight_window()

func _twilight_window() -> float:
	# WorldMap times assigned to the measured evening sequence.
	return smoothstep(19.0, 19.5, hour) * (1.0 - smoothstep(20.0, 21.0, hour))

func twilight_soft_bloom_weight() -> float:
	if not coupled_bloom or not measured_bloom_response or not bloom_response.available():
		return 0.0
	return _lighting_scale(&"twilight_soft_bloom") * twilight_finish_weight()

func set_coupled_bloom(value:bool)->void:
	coupled_bloom=value
	if level.look._exposure_effect!=null:
		var enabled:bool=value and forest_active() and atmosphere_review in ["haze","combined"]
		level.look._exposure_effect.set_air_bloom(enabled)
		var local_response := _lighting_scale(&"bloom_local_response") * local_exposure_mix_scale()
		var balance := _biome_profile.bloom_balance_at(_night_glare_weight()) if _biome_profile != null else Vector3.ONE
		level.look._exposure_effect.set_bloom_local_response(BiomeProfile.balanced_bloom_response(local_response, balance.z) if enabled else 0.)
		var dark_phase := maxf(moonlight_weight(hour), .45 * _twilight_window())
		var prefilter := _lighting_scale(&"night_bloom_prefilter") * dark_phase
		level.look._exposure_effect.set_bloom_prefilter(prefilter if enabled and atmosphere_review == "combined" else 0.)
		var response:float=bloom_response.sample(reference_hour())if enabled and measured_bloom_response else 1.
		# Keep the original main Bloom control and allow it to turn the contribution off.
		var strength := lerpf(1.0, 1.7, night_soft_bloom_weight())
		var twilight := twilight_soft_bloom_weight()
		strength *= lerpf(1.0, 1.35, twilight) * balance.x
		level.look._exposure_effect.set_air_bloom_response(response * _lighting_scale(&"bloom") * strength if enabled else response)
		var spread := lerpf(1., _lighting_scale(&"bloom_spread"), PHASE_FINISH.phase_weight(hour)) if enabled else 1.
		level.look._exposure_effect.set_air_bloom_spread(spread * lerpf(1.0, 1.6, twilight) * lerpf(1.0, .84, _night_glare_weight()) * balance.y)
		var shape_weight:float=phase_finish.phase_weight(hour)if phase_finish!=null and phase_finish.requested else 0.
		if level.look._exposure_effect.has_method("set_bloom_shape"):
			level.look._exposure_effect.set_bloom_shape(source_bloom_shape and enabled and coherent_bloom,shape_weight)

func set_coherent_bloom(value:bool)->void:
	coherent_bloom=value
	if level!=null and level.look._exposure_effect!=null:level.look._exposure_effect.set_coherent_bloom_source(value)

func set_source_grade(value:bool)->void:
	if value and phase_finish!=null:phase_finish.set_requested(false)
	if grade_review!=null:grade_review.set_requested(value)

func set_hdr_air(value:bool)->void:
	hdr_air=value;_update_hdr_air()

func _update_hdr_air()->void:
	if level==null:return
	var viewport:Viewport=level.get_viewport()
	var rd:=RenderingServer.get_rendering_device()
	var usage:=RenderingDevice.TEXTURE_USAGE_COLOR_ATTACHMENT_BIT|RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	var wanted:bool=hdr_air and forest_active() and rd!=null and rd.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT,usage)
	if wanted and not _hdr_owned:
		_hdr_viewport=viewport;_hdr_saved=viewport.use_hdr_2d;_hdr_owned=true
		viewport.use_hdr_2d=true
	elif not wanted and _hdr_owned:
		viewport.use_hdr_2d=_hdr_saved;_hdr_owned=false

func _exit_tree()->void:
	DiffuseRegion.release(self)
	if RenderingServer.frame_pre_draw.is_connected(_sync_fixture_only):
		RenderingServer.frame_pre_draw.disconnect(_sync_fixture_only)
	_release_lantern_shadow_atlas()
	if RenderingServer.frame_pre_draw.is_connected(_sync_point_camera):
		RenderingServer.frame_pre_draw.disconnect(_sync_point_camera)
	if _point_kernel_owner!=null and _point_kernel_owner.get_ref()==self:
		projected_sun.release()
		RenderingServer.global_shader_parameter_set("gaf_sun_opening_gain", 0.)
		if not _flat_lab:
			RenderingServer.global_shader_parameter_set("gaf_diffuse_opening", Vector4.ZERO)
			RenderingServer.global_shader_parameter_set("gaf_stone_shade_fill", Vector4.ZERO)
			RenderingServer.global_shader_parameter_set("gaf_shadow_diffuse_sun", Vector4.ZERO)
			RenderingServer.global_shader_parameter_set("gaf_turf_cast_shade_fill", Vector2.ZERO)
			RenderingServer.global_shader_parameter_set("gaf_projected_shadow_fill", 0.)
			RenderingServer.global_shader_parameter_set("gaf_shadow_diffuse_tint", Vector3.ONE)
			RenderingServer.global_shader_parameter_set("gaf_ground_shadow_fill_reduction", Vector2.ZERO)
			RenderingServer.global_shader_parameter_set("gaf_stone_foot_fill", 0.)
			RenderingServer.global_shader_parameter_set("gaf_stone_top_shadow_fill", Vector2.ZERO)
			RenderingServer.global_shader_parameter_set("gaf_stone_tread_overcast_mix", 0.)
			RenderingServer.global_shader_parameter_set("gaf_stone_tread_sky_headroom", 0.)
			RenderingServer.global_shader_parameter_set("gaf_stone_tread_local_sky_scale", 1.)
			RenderingServer.global_shader_parameter_set("gaf_stone_shelf_state", Vector3.ZERO)
			RenderingServer.global_shader_parameter_set("gaf_stone_shelf_field", null)
			RenderingServer.global_shader_parameter_set("gaf_stone_wall_shadow_fill", 0.)
			RenderingServer.global_shader_parameter_set("gaf_grass_terrace_shadow_state", Vector4.ZERO)
			RenderingServer.global_shader_parameter_set("gaf_grass_terrace_shadow_field", null)
			RenderingServer.global_shader_parameter_set("gaf_near_wall_fill", Vector4.ZERO)
			RenderingServer.global_shader_parameter_set("gaf_near_wall_field", null)
			RenderingServer.global_shader_parameter_set("gaf_path_sun_response", Vector2.ZERO)
			RenderingServer.global_shader_parameter_set("gaf_path_sun_core", Vector2.ZERO)
			RenderingServer.global_shader_parameter_set("gaf_path_sun_core_direction", Vector4.ZERO)
			RenderingServer.global_shader_parameter_set("gaf_path_projector_lift", Vector4.ZERO)
			RenderingServer.global_shader_parameter_set("gaf_path_shade_sky", Vector4.ZERO)
			RenderingServer.global_shader_parameter_set("gaf_path_sky_chroma", Vector4.ZERO)
			RenderingServer.global_shader_parameter_set("gaf_stone_projector_lift", Vector4.ZERO)
			RenderingServer.global_shader_parameter_set("gaf_stone_top_sun_gain", 0.)
			RenderingServer.global_shader_parameter_set("gaf_stone_shade_reach", 0.)
			RenderingServer.global_shader_parameter_set("gaf_stone_wall_return", 0.)
			RenderingServer.global_shader_parameter_set("gaf_sheltered_stone_return", 0.)
			RenderingServer.global_shader_parameter_set("gaf_stone_sunset_beam", Vector4.ZERO)
			RenderingServer.global_shader_parameter_set("gaf_stone_sun_warmth", Vector4.ZERO)
			RenderingServer.global_shader_parameter_set("gaf_stone_sun_spectrum", STONE_SUN_SPECTRUM_DEFAULT)
			RenderingServer.global_shader_parameter_set("gaf_turf_shade_key", Vector4.ZERO)
			RenderingServer.global_shader_parameter_set("gaf_turf_sun_chroma", Vector4.ZERO)
			RenderingServer.global_shader_parameter_set("gaf_turf_sun_blue", TURF_SUN_BLUE)
			RenderingServer.global_shader_parameter_set("gaf_turf_sun_lobe", TURF_SUN_LOBE)
			forest_replay.publish_bounce(0.0)
			forest_replay.release_surface()
		RenderingServer.global_shader_parameter_set("gaf_point_kernel",Vector4.ZERO);_point_kernel_owner=null
		RenderingServer.global_shader_parameter_set("gaf_point_soft",Vector2.ZERO)
		RenderingServer.global_shader_parameter_set("gaf_point_mixed",false)
		RenderingServer.global_shader_parameter_set("gaf_path_beam",Vector4.ZERO)
		RenderingServer.global_shader_parameter_set("gaf_lantern_grass_tone",0.0)
		_lantern_grass_tone = 0.0
		RenderingServer.global_shader_parameter_set("gaf_dawn_turf_color", 0.0)
		_dawn_turf_color = 0.0
	if grade_review!=null:grade_review.release()
	if _hdr_owned and is_instance_valid(_hdr_viewport):_hdr_viewport.use_hdr_2d=_hdr_saved

# Streamed labs can opt into the shared atmosphere without installing the
# Forest-only geometry, probes, or static sky maps on their host.
func set_lab_weather_profile(profile: WeatherProfile) -> void:
	if not _flat_lab or profile == _weather_profile:
		return
	_weather_profile = profile
	_weather.set_target(0., 0.)
	_forest_expected.clear()
	apply_time()
	_update_mist()

# A streaming lab can borrow a sky balance without enabling the Forest-only
# terrain, probes and lights. Rebuild from the original day, never yesterday's tint.
func set_lab_sky_profile(profile: BiomeProfile) -> void:
	if not _flat_lab or profile == _lab_sky_profile:
		return
	_lab_sky_profile = profile
	_forest_expected.clear()
	apply_time()
	_update_mist()

func weather_target() -> float:
	return _weather.target

func weather_weight() -> float:
	return _weather.weight

func set_weather(overcast: float, seconds: float = 2.5) -> void:
	if not _flat_lab and level != null and level.get("biome_controller") != null:
		level.biome_controller.set_weather(overcast, seconds)
		return
	if _weather_profile == null:
		return
	var old_weight := _weather.weight
	_weather.set_target(overcast, seconds)
	if _weather_button != null:
		_weather_button.set_pressed_no_signal(_weather.target > 0.)
	if _weather.weight != old_weight:
		apply_time()
		_update_mist()

func sync_cliff_vista(enabled: bool) -> void:
	_cliff_vista_enabled = enabled
	refresh_cliff_vista()

func refresh_cliff_vista() -> void:
	if not is_instance_valid(distant_terrain.vista):
		return
	var env: Environment = level.get_node("WorldEnvironment").environment
	var camera: Camera3D = level.get_node("Camera3D")
	var active: bool = _cliff_vista_enabled and level.look.stage == 2 and level.view_mode == "gameplay"
	var use_relief: bool = active and source_terrain_active and _cliff_relief_enabled and is_instance_valid(cliff_relief)
	var feather := _lighting_scale(&"cliff_vista_feather") if private_primary else 1.
	if is_instance_valid(cliff_relief):
		cliff_relief.visible = use_relief
		if use_relief:
			var entry := 0.0
			var crest := Vector2.ZERO
			if _biome_profile != null:
				entry = DayNight.sample_curve(_biome_profile.cliff_air_entry_softness_by_hour, hour / 24., 0.)
				var strength := DayNight.sample_curve(_biome_profile.cliff_air_crest_join_by_hour, hour / 24., 0.)
				if is_finite(_biome_profile.cliff_air_crest_join_metres) and strength > 0. and feather > 0.:
					crest = Vector2(clampf(_biome_profile.cliff_air_crest_join_metres, 4., 40.),
						clampf(strength * feather, 0., 1.))
			cliff_relief.set_air(env, hour, clampf(entry * feather, 0., 1.), crest)
	distant_terrain.update_vista(active and not use_relief, env, camera, hour, feather)

func _sync_distant_terrain() -> void:
	refresh_exterior_ground()
	if private_primary:
		sync_cliff_vista(forest_active() and atmosphere_review == "combined" and not _balanced_preview
			and _source_terrain_toggle != null and _source_terrain_toggle.button_pressed and _lighting_scale(&"cliff_vista") > 0.)
	if not is_instance_valid(distant_terrain.visual):
		return
	var env: Environment = level.get_node("WorldEnvironment").environment
	var camera: Camera3D = level.get_node("Camera3D")
	var gain := 0.
	var subject_uv := Vector2(.5, .5)
	if (forest_active() and atmosphere_review == "combined" and not _balanced_preview and spatial_mist
			and env.fog_enabled and env.background_mode == Environment.BG_COLOR
			and camera.is_current() and camera.projection == Camera3D.PROJECTION_ORTHOGONAL
			and _source_terrain_toggle.button_pressed and mist.failure().is_empty()):
		# The close camera uses translucent cliff cutaways around the player.
		# Reserve the distant layer for the wider view and blend it in on zoom-out.
		var wide_view := smoothstep(14.5, 21., camera.size)
		gain = DistantTerrain.phase_weight(hour) * wide_view * _lighting_scale(&"distant_terrain")
		if gain > 0.:
			var subject: Vector3 = level.presentation.player_position() + Vector3.UP
			subject_uv = camera.unproject_position(subject) / camera.get_viewport().get_visible_rect().size
	distant_terrain.update(gain, env.fog_light_color, subject_uv)

func _mist_entry_depth_available() -> bool:
	return mist != null and _biome_profile != null and _biome_profile.mist_entry_scatter_by_hour != null \
		and _biome_profile.mist_entry_depth_balance > 0. \
		and RenderingServer.get_current_rendering_method() == &"mobile" \
		and RenderingServer.get_rendering_device() != null

func _mist_front_transfer_available() -> bool:
	return not _flat_lab and not _balanced_preview and atmosphere_review == "combined" \
		and forest_active() and captured_mist_source and measured_atmosphere \
		and _biome_profile != null and (_biome_profile.mist_front_transfer_by_hour != null \
			or _biome_profile.mist_front_scatter_by_hour != null) \
		and RenderingServer.get_current_rendering_method() == &"mobile" \
		and RenderingServer.get_rendering_device() != null

func _mist_depth_sampling_available() -> bool:
	return not _flat_lab and not _balanced_preview and _biome_profile != null \
		and _biome_profile.mist_depth_sampling_by_hour != null \
		and RenderingServer.get_current_rendering_method() == &"mobile"

func _directional_mist_response() -> Vector2:
	if _biome_profile == null or not forest_active() or atmosphere_review != "combined" or _balanced_preview:
		return Vector2.ZERO
	var weight := DayNight.sample_curve(_biome_profile.sunlit_mist_response_by_hour, hour / 24., 0.)
	var scale := _lighting_scale(&"sunlit_mist_response")
	return Vector2(_biome_profile.sunlit_mist_ambient_limit, clampf(weight * scale, 0., 1.))

func _has_mist_sky_scatter(dusk := false) -> bool:
	if mist == null or not mist.has_sky_field() or _biome_profile == null:
		return false
	return (_biome_profile.mist_dusk_sky_scatter_by_hour if dusk else _biome_profile.mist_sky_scatter_by_hour) != null

func _update_mist()->void:
	_sync_distant_terrain()
	mist_source_active=false
	_update_player_falloff()
	_update_hdr_air()
	set_coherent_bloom(coherent_bloom)
	if level!=null and level.look._exposure_effect!=null:
		_apply_bounded_exposure_mix()
		set_coupled_bloom(coupled_bloom)
	if mist==null:return
	var env:Environment=level.get_node("WorldEnvironment").environment
	if forest_active() and atmosphere_review in ["haze","combined"] and level.look._exposure_effect!=null:
		var state:Dictionary=level.look._exposure_effect.snapshot()
		env.glow_enabled=not(coupled_bloom and state.frames>0 and str(state.error).is_empty())
		_forest_expected.glow_enabled=env.glow_enabled
	mist.visible=forest_active() and spatial_mist and atmosphere_review in ["haze","combined"] and env.fog_enabled and not _mist_sample.is_empty()
	if not mist.visible:return
	var ready:bool=mist.effect.snapshot().ready and mist.failure().is_empty()
	env.fog_density=0. if ready else float(_mist_sample.fog_opacity);_forest_expected.fog_density=env.fog_density
	if not mist.failure().is_empty():
		env.fog_density=float(_mist_sample.fog_opacity);_forest_expected.fog_density=env.fog_density;mist.hide();return
	var camera:Camera3D=level.get_node("Camera3D")
	var local_phase := 0.
	if atmosphere_review == "combined" and not _balanced_preview and level.view_mode == "gameplay":
		local_phase = PHASE_FINISH.phase_weight(hour)
	var daylight := _balanced_daylight_weight()
	var fog_gain := _lighting_scale(&"fog") * minf(1., _lighting_scale(&"near_haze"))
	# These daylight and night windows meet at 19:30 with zero strength.
	var night_weight := moonlight_weight(hour) if local_phase > 0. else 0.
	if not _flat_lab:
		var alternate_weight := 0.
		if local_phase > 0. and _biome_profile != null:
			alternate_weight = clampf(DayNight.sample_curve(_biome_profile.alternate_mist_by_hour, hour / 24., 0.), 0., 1.)
		mist.set_local_region_for_phase(level.local_mist_region, _lighting_scale(&"local_mist") * local_phase * daylight * fog_gain,
			level.alternate_mist_region, _lighting_scale(&"alternate_local_mist") * alternate_weight * fog_gain)
		if night_weight > 0.:
			mist.set_additional_local_region(level.night_mist_region, _lighting_scale(&"night_cliff_mist") * night_weight * fog_gain)
		else:
			mist.set_additional_local_region(level.additional_mist_region, _lighting_scale(&"cliff_mist") * local_phase * daylight * fog_gain)
	var luma:=Vector3(.2126,.7152,.0722);var ambient:=env.ambient_light_color.srgb_to_linear()
	var sun:DirectionalLight3D=level.get_node("Sun");var key:=sun.light_color.srgb_to_linear()
	var medium_key := mist_key_energy(sun.light_energy)
	var incoming:=Vector3(ambient.r,ambient.g,ambient.b).dot(luma)*env.ambient_light_energy*.75+Vector3(key.r,key.g,key.b).dot(luma)*medium_key*.03
	var rgb:Vector3=_mist_sample.fog_color;var color:=Color(rgb.x,rgb.y,rgb.z).srgb_to_linear()
	var linear:=Vector3(color.r,color.g,color.b)
	if captured_scatter:linear=air_light.scatter_color(linear,hour)
	var sample:=_mist_sample.duplicate()
	var measured := _sample_mist_phase()
	if not measured.is_empty():
		# Source chromaticity in linear space; retain the approved incident-light energy.
		var source:Vector3=measured.linear_scatter
		linear=source*linear.dot(luma)/maxf(source.dot(luma),.0001)
		sample.volume_density*=measured.density_ratio
		sample.height_falloff=measured.height_falloff_m
		sample.fog_begin=measured.start_m
	sample.linear_scatter_rgb=linear
	sample.scatter_energy=clampf(incoming,.015,.18)/maxf(linear.dot(luma),.0001)
	_apply_mist_source(sample,measured,linear)
	sample.scatter_energy *= _lighting_scale(&"scatter")
	if atmosphere_review == "combined" and not measured.is_empty():
		# Scale only the existing cool source. Optical depth and the warm emitter
		# stay independent, so the distant haze can lift without hiding the actor.
		var night_mix := moonlight_weight(hour) * _lighting_scale(&"night_mist_light")
		sample.scatter_energy *= lerpf(1.0, NIGHT_MIST_MAX_GAIN, night_mix)
		var distant_night := _night_far_air_weight(night_weight)
		sample.depth_scatter = _mist_depth_scatter(night_weight, distant_night)
		sample.depth_scatter_color = _mist_depth_scatter_color(linear, distant_night)
		sample.depth_optical = _mist_depth_optical()
		var evening := _pre_twilight_air_weight()
		if evening > 0.0:
			# Existing volume: change only the illumination of distant air.
			sample.depth_scatter = LATE_DAY_DEPTH_SCATTER_GAIN * evening
			var midair := _lighting_scale(&"pre_twilight_midair")
			sample.depth_scatter_offset = lerpf(30.0, 26.0, midair) - NEAR_HAZE_ENTRY_M
			sample.depth_scatter_ramp = lerpf(6.0, 8.0, midair)
			var cooler := linear * Vector3(.76, .85, 1.44)
			sample.depth_scatter_color = (cooler * (linear.dot(luma) / maxf(cooler.dot(luma), .000001)) - linear) * evening
		_apply_twilight_air_handoff(sample)
		var morning := _morning_depth_weight()
		sample.morning_optical = morning * _lighting_scale(&"morning_depth_optical")
		morning *= _lighting_scale(&"morning_depth_scatter")
		if morning > 0.0:
			sample.depth_scatter = 1.5 * morning
			sample.depth_scatter_offset = 0.0
	sample.player_light_weight *= _lighting_scale(&"lantern") * _lighting_scale(&"lantern_air")
	var near_scale := _lighting_scale(&"near_haze")
	if near_scale > 0. and not measured.is_empty() and camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		var phase := PHASE_FINISH.phase_weight(hour)
		var noon := 0.
		if not _flat_lab and not _balanced_preview and atmosphere_review == "combined":
			noon = _lighting_scale(&"noon_depth_haze") * _noon_lighting_weight()
		var strength: float = NEAR_HAZE_EXTINCTION * measured.density_ratio * (phase + .46 * noon) * near_scale
		strength *= _lighting_scale(&"fog")
		sample.near_layer = Vector3(NEAR_HAZE_ENTRY_M, strength, level.spawn_position.y + NEAR_HAZE_REFERENCE_HEIGHT_M)
		if noon > 0.:
			# Calibrated from the foreground and midground split in the Forest captures.
			sample.depth_scatter = 1.65 * noon
			sample.depth_scatter_offset = mist.effect.DEPTH_SCATTER_START_M
			sample.depth_scatter_ramp = mist.effect.DEPTH_SCATTER_RAMP_M
			var cooler := linear * Vector3(.76, .85, 1.44)
			sample.depth_scatter_color = (cooler * (linear.dot(luma) / maxf(cooler.dot(luma), .000001)) - linear) * noon
		if _mist_front_transfer_available():
			var front := _biome_profile.sample_mist_front(hour / 24., _lighting_scale(&"mist_front_transfer"))
			sample.front_transfer_m = front.x
			sample.front_scatter_advance_m = front.y
		var depth_mix := _lighting_scale(&"near_haze_depth")
		if depth_mix > 0.:
			sample.near_fade_start = lerpf(.4, NEAR_HAZE_FADE_START, depth_mix)
		if phase > 0.0 and strength > 0.0 and not _flat_lab and atmosphere_review == "combined" and level.grove != null and level.grove.spruce_visible():
			var gain := _lighting_scale(&"forest_near_scatter") * FOREST_NEAR_SCATTER_MAX_GAIN
			if noon > 0.:
				gain *= phase / (phase + .46 * noon)
			if gain > 0.0:
				sample.near_scatter = Vector3(FOREST_NEAR_SCATTER_CENTER.x, FOREST_NEAR_SCATTER_CENTER.y, gain)
	var emitter:Vector3=level.presentation.player_position()
	if not _flat_lab and not _balanced_preview and atmosphere_review == "combined" \
			and _biome_profile != null and level.view_mode == "gameplay" and sample.has("near_layer"):
		var subject_depth: float = -camera.global_basis.z.dot(emitter - camera.global_position)
		sample.depth_sampling_weight = DayNight.sample_curve(_biome_profile.mist_depth_sampling_by_hour, hour / 24., 0.) \
			* _lighting_scale(&"mist_depth_sampling")
		var ground_haze := _biome_profile.sample_ground_haze(hour, subject_depth, level.spawn_position.y,
			_lighting_scale(&"ground_haze"), _lighting_scale(&"twilight_ground_haze"))
		sample.rear_ambient = _biome_profile.sample_mist_rear_ambient(hour / 24.,
			level.mist_rear_ambient_region, subject_depth, _lighting_scale(&"mist_rear_ambient"))
		if _mist_rear_chroma_available():
			var daylight_window := smoothstep(5.4, 7., hour) * (1. - smoothstep(16.5, 18.7, hour))
			var rear_chroma := clampf(_biome_profile.mist_rear_chroma * _lighting_scale(&"mist_rear_chroma"), 0., 1.)
			rear_chroma *= local_phase * daylight * daylight_window
			if rear_chroma > 0. and is_finite(subject_depth):
				# The volume's existing ground-haze buffer has two reserved lanes.
				ground_haze.resize(8)
				ground_haze[5] = rear_chroma
				ground_haze[6] = subject_depth
		sample.ground_haze = ground_haze
		if mist.has_sky_field():
			var scatter_strength := _lighting_scale(&"scatter")
			sample.sky_scatter_source = _biome_profile.sample_mist_sky_scatter(
				hour / 24., env, _lighting_scale(&"mist_sky_scatter") * scatter_strength,
				_lighting_scale(&"mist_dusk_sky_scatter") * scatter_strength, _weather.weight)
			var canopy_ambient := DayNight.sample_curve(_biome_profile.mist_canopy_ambient_by_hour, hour / 24., 0.)
			sample.canopy_scatter_occlusion = Vector2(canopy_ambient * _lighting_scale(&"mist_canopy_ambient"), subject_depth)
		sample.entry_scatter_gain = (_biome_profile.sample_mist_entry_scatter(hour / 24.)
			* _lighting_scale(&"mist_entry_scatter"))
		if sample.entry_scatter_gain > 0. and _mist_entry_depth_available():
			sample.entry_depth_balance = _biome_profile.mist_entry_depth_balance \
				* _lighting_scale(&"mist_entry_depth_balance")
	var lantern_point := _lantern_emitter_point()
	if lantern_point.is_finite():
		var origin := _lantern_light_origin(lantern_point)
		_position_lantern_light(origin)
		emitter=origin-Vector3.UP*1.4
	var scatter_chroma := _lighting_scale(&"scatter_chroma")
	if scatter_chroma < 1.:
		# Change only the hue of the depth source and its signed depth correction.
		var source: Vector3 = sample.linear_scatter_rgb
		sample.linear_scatter_rgb = (Vector3.ONE * source.dot(luma)).lerp(source, scatter_chroma)
		if sample.has("depth_scatter_color"):
			var depth_delta: Vector3 = sample.depth_scatter_color
			sample.depth_scatter_color = (Vector3.ONE * depth_delta.dot(luma)).lerp(depth_delta, scatter_chroma)
	var phase_retention := 0. if _balanced_preview else _lighting_scale(&"overcast_mist_phase_color")
	_weather.apply_medium(_weather_profile, sample, hour / 24., phase_retention)
	_apply_twilight_far_air_red(sample, luma, scatter_chroma)
	mist.publish(sample,emitter,level.spawn_position.y-1.,level.look.elapsed,camera.projection==Camera3D.PROJECTION_ORTHOGONAL,forest.player_range)

func mist_key_energy(surface_energy: float) -> float:
	return _forest_medium_key_energy if _forest_medium_key_energy >= 0. else surface_energy

func _apply_surface_sun(sun: DirectionalLight3D, source_energy: float) -> void:
	_forest_medium_key_energy = -1.
	var scale := 1.
	if atmosphere_review == "combined" and _biome_profile != null and not _balanced_preview and not _flat_lab:
		scale = _biome_profile.surface_sun_scale(hour, _lighting_scale(&"surface_sun"))
		if scale != 1.:
			# Use the original key energy for both mist sources.
			_forest_medium_key_energy = source_energy
	sun.light_energy = source_energy * scale

func _overcast_mist_phase_color_editable() -> bool:
	return RenderingServer.get_current_rendering_method() == "mobile" \
		and RenderingServer.get_rendering_device() != null and _weather_profile != null \
		and _weather_profile.mist_phase_color_by_hour != null

func _apply_twilight_far_air_red(sample: Dictionary, luma: Vector3, chroma: float) -> void:
	if _biome_profile == null or not _biome_profile.has_twilight_far_air_red() \
			or _balanced_preview or not captured_mist_source or not near_haze_enabled \
			or atmosphere_review != "combined" or level.view_mode != "gameplay" \
			or phase_air.evening_anchors.is_empty() or sample.get("depth_scatter", 0.) <= 0.:
		return
	var times := _biome_profile.twilight_far_air_red_hours
	if hour <= times.x or hour >= times.w:
		return
	var phase := smoothstep(times.x, times.y, hour) * (1. - smoothstep(times.z, times.w, hour))
	var amount := phase * .8 * lerpf(1., .82, _weather.weight) * chroma \
		* _lighting_scale(&"twilight_far_air_red") * _lighting_scale(&"twilight_depth_scatter")
	if amount <= 0.:
		return
	var source: Vector3 = sample.linear_scatter_rgb
	var distant: Vector3 = source + sample.get("depth_scatter_color", Vector3.ZERO)
	var red_gain := pow(2., clampf(_biome_profile.twilight_far_air_red_ev, 0., .6))
	var tinted := distant * Vector3(red_gain, 1., 1.)
	var tinted_luma := tinted.dot(luma)
	if tinted_luma > .000001:
		sample.depth_scatter_color = distant.lerp(tinted * (distant.dot(luma) / tinted_luma), amount) - source


func _twilight_air_handoff_available() -> bool:
	return _biome_profile != null and _biome_profile.has_twilight_air_handoff() \
		and not phase_air.evening_anchors.is_empty()


func _apply_twilight_air_handoff(sample: Dictionary) -> void:
	if not _twilight_air_handoff_available() or not near_haze_enabled or _balanced_preview \
			or not captured_mist_source or level.view_mode != "gameplay":
		return
	var times := _biome_profile.twilight_air_handoff_hours
	if hour <= times.x or hour >= times.z:
		return
	var connected_sources := minf(_lighting_scale(&"evening_mist_profile"),
		minf(_lighting_scale(&"pre_twilight_air"), _lighting_scale(&"twilight_depth_scatter")))
	var strength := _lighting_scale(&"twilight_air_handoff") * connected_sources
	if strength <= 0.:
		return
	var phase := smoothstep(times.x, times.y, hour) * (1. - smoothstep(times.y, times.z, hour))
	var gain: float = sample.depth_scatter
	var room := maxf(0., 1. - gain / LATE_DAY_DEPTH_SCATTER_GAIN)
	sample.depth_scatter = gain + clampf(_biome_profile.twilight_air_handoff_gain, 0., 3.2) \
		* strength * lerpf(1., .85, _weather.weight) * phase * room
	if hour < times.y and sample.depth_optical == 0.:
		# Join the two source ramps before the optical correction begins.
		var approach := smoothstep(lerpf(times.x, times.y, .5), times.y, hour)
		var start: float = mist.effect.DEPTH_SCATTER_START_M
		var ramp: float = mist.effect.DEPTH_SCATTER_RAMP_M
		sample.depth_scatter_offset = lerpf(sample.get("depth_scatter_offset", start), start, approach)
		sample.depth_scatter_ramp = lerpf(sample.get("depth_scatter_ramp", ramp), ramp, approach)


func _pre_twilight_air_weight() -> float:
	if _balanced_preview or atmosphere_review != "combined" or not captured_mist_source \
			or not measured_atmosphere or phase_air.evening_anchors.is_empty() \
			or level.view_mode != "gameplay" or not near_haze_enabled:
		return 0.0
	# WorldMap review hours. The observed MD2 captures establish phase order.
	var phase := smoothstep(17.0, 18.25, hour) * (1.0 - smoothstep(18.5, 19.0, hour))
	return phase * _lighting_scale(&"pre_twilight_air") * _lighting_scale(&"evening_mist_profile")

func _night_far_air_weight(night_weight: float) -> float:
	if not captured_mist_source or atmosphere_review != "combined" or _balanced_preview:
		return 0.0
	return night_weight * (1.0 - _twilight_window()) * _lighting_scale(&"night_far_air")

func _morning_depth_weight() -> float:
	if _balanced_preview or not captured_mist_source or level.view_mode != "gameplay":
		return 0.0
	# WorldMap clock calibration shared by the independent source and density controls.
	return smoothstep(4.5, 5.5, hour) * (1.0 - smoothstep(7.0, 8.5, hour))

func _mist_depth_scatter(night_weight: float, distant_night: float = 0.0) -> float:
	var night := maxf(night_weight * _lighting_scale(&"night_depth_scatter"), 2.4 * distant_night)
	if _balanced_preview or atmosphere_review != "combined" or not captured_mist_source \
			or phase_air.evening_anchors.is_empty():
		return night
	# Reuse the depth ramp of the existing camera medium and blend just its source light.
	var gain := lerpf(2.4, 6.0, _lighting_scale(&"twilight_far_air"))
	var twilight := gain * _lighting_scale(&"twilight_depth_scatter") * _twilight_window()
	return maxf(night, twilight)

func _mist_depth_optical() -> float:
	if _balanced_preview or not captured_mist_source or atmosphere_review != "combined" \
			or phase_air.evening_anchors.is_empty():
		return 0.0
	# Fit the distant transmission to the Forest comparison without moving the near boundary.
	return .85 * _twilight_window() * _lighting_scale(&"twilight_far_optical")

func _mist_depth_scatter_color(source: Vector3, distant_night: float = 0.0) -> Vector3:
	if _balanced_preview or not captured_mist_source or atmosphere_review != "combined":
		return Vector3.ZERO
	const LUMA := Vector3(.2126, .7152, .0722)
	var offset := Vector3.ZERO
	if not phase_air.evening_anchors.is_empty() and _lighting_scale(&"twilight_depth_scatter") > 0.0:
		var weight := .4 * _twilight_window() * _lighting_scale(&"twilight_far_air_color")
		if weight > 0.0:
			var cooler := source * Vector3(.87, .65, 1.38)
			var cooler_luma := cooler.dot(LUMA)
			if cooler_luma > 0.0:
				offset = (cooler * (source.dot(LUMA) / cooler_luma) - source) * weight
	if distant_night > 0.0:
		# Forest GPU haze chromaticities. Retain the local profile's source luminance.
		var dawn := smoothstep(0.0, 2.5, hour) if hour < 12.0 else 0.0
		var color := Vector3(.550, 1.0, 1.294).lerp(Vector3(1.022, 1.0, .922), dawn)
		offset = offset.lerp(color * (source.dot(LUMA) / color.dot(LUMA)) - source, distant_night)
	return offset

func set_captured_mist_source(value:bool)->void:
	captured_mist_source=value;_update_mist()

func _sample_mist_phase() -> Dictionary:
	if not measured_atmosphere:
		return {}
	var reference := reference_hour()
	var measured: Dictionary = phase_air.sample(reference)
	if measured.is_empty() or not captured_mist_source or atmosphere_review != "combined" or _balanced_preview:
		return measured
	phase_air.blend_evening(measured, hour, _lighting_scale(&"evening_mist_profile"))
	var strength := _lighting_scale(&"dawn_mist_source")
	if strength <= 0. or hour >= 4.5 or hour <= reference:
		return measured
	var dawn: Dictionary = phase_air.sample(hour)
	# Advance the light source while retaining the existing optical profile.
	var pinned: Vector3 = measured.linear_scatter
	measured.linear_scatter = pinned.lerp(dawn.linear_scatter, strength)
	return measured

func _apply_mist_source(sample:Dictionary,measured:Dictionary,linear:Vector3)->void:
	# Relative source coefficients only. Clock, extinction and spatial transport
	# remain original adapters; this is not absolute native fog radiometry.
	if not captured_mist_source or not measured_atmosphere or measured.is_empty()or atmosphere_review!="combined"or is_day_anchor()or _day.is_empty():return
	var noon:Dictionary=forest.sample(12.)
	var reference:Dictionary=phase_air.sample(12.)
	if noon.is_empty()or reference.is_empty():return
	var luma:=Vector3(.2126,.7152,.0722)
	var ambient:Color=Color(_day.ambient_light_color).srgb_to_linear()
	var key:Color=Color(_day.sun_color).srgb_to_linear()
	# Noon ambient tint preserves luminance; key color/energy peak normalization
	# also preserves their linear product. Derive the anchor without changing time.
	var incoming:=Vector3(ambient.r,ambient.g,ambient.b).dot(luma)*float(_day.ambient_light_energy)*float(noon.ambient_energy_scale)*.75
	var noon_key_scale:=float(noon.key_scale)*(noon_direct_scale(12.)if gentle_noon else 1.)
	incoming+=(Vector3(key.r,key.g,key.b)*noon.key_color_scale).dot(luma)*float(_day.sun_energy)*noon_key_scale*.03
	var source:Vector3=measured.linear_scatter
	var anchor:Vector3=reference.linear_scatter
	var denominator:=anchor.dot(luma)*linear.dot(luma)
	if not source.is_finite()or not is_finite(incoming)or not is_finite(denominator)or denominator<=.00000001:return
	var energy:=source.dot(luma)*clampf(incoming,.015,.18)/denominator
	if not is_finite(energy)or energy<0.:return
	sample.scatter_energy=energy
	mist_source_active=true

func set_source_point_cutoff(value:bool)->void:
	source_point_cutoff=value;_publish_point_cutoff()

func set_captured_lantern_dawn(value:bool)->void:
	if captured_lantern_dawn==value:return
	captured_lantern_dawn=value
	_forest_hour=INF
	apply_time()
	_update_mist()

func set_player_soft_source(value:bool)->void:
	player_soft_source=value;_publish_point_cutoff()

func set_source_warm_light(value:bool)->void:
	source_warm_light=value;_update_player_falloff()

func set_noninverse_player_light(value:bool)->void:
	noninverse_player_light=value;_update_player_falloff()

func _update_player_falloff()->void:
	if _player_light==null:return
	var verified:bool=noninverse_player_light and forest_active()and point_response.available()and is_equal_approx(_player_light.omni_range,point_response.radius_m)
	var decay:=0. if verified else 2.
	if _player_light.omni_attenuation!=decay:_player_light.omni_attenuation=decay
	if mist!=null:mist.recovered_point_kernel=verified and source_warm_light and point_response.kernel_available()
	_publish_point_cutoff()

func _track_point_light(node:Node)->void:
	if level != null and node is Light3D and not node is DirectionalLight3D:
		_point_lights[node.get_instance_id()] = weakref(node)

func _point_scope_supported() -> bool:
	for key in _point_lights.keys():
		var light: Light3D = _point_lights[key].get_ref()
		if light==null:_point_lights.erase(key);continue
		if light == _player_light or not light.is_inside_tree() or light.get_world_3d() != level.get_world_3d() \
			or not light.is_visible_in_tree() or light.light_energy <= 0.0 or (light.light_cull_mask & 1) == 0:
			continue
		if (not forest_path_light.is_compatible_secondary(light) and not path_lamppost.is_compatible_secondary(light)) \
				or _player_light.light_color.b <= 0.0:
			return false
	return true

func _point_receiver_scope()->bool:
	if level==null or level.look==null:return false
	if not level.look.direct_clouds_active()or not level.look.player_adapter_enabled or not level.look.player_cloud_enabled or not level.look.player_effects_available():return false
	if ProjectSettings.get_setting_with_override("rendering/shading/overrides/force_vertex_shading"):return false
	if plants!=null and plants.visible and not plants.grass_lighting_enabled:return false
	return true

func _publish_point_cutoff()->void:
	if _point_kernel_owner==null or _point_kernel_owner.get_ref()!=self:return
	var receiver_scope := _player_light != null and forest_active() and _point_scope_supported() and _point_receiver_scope()
	var eligible:bool=receiver_scope and source_point_cutoff and noninverse_player_light and point_response.kernel_available()and _player_light.omni_attenuation==0. and _player_light.visible and _player_light.light_energy>0. and is_equal_approx(_player_light.omni_range,point_response.radius_m)
	var point:Vector3=_player_light.global_position if _player_light!=null else Vector3.ZERO
	point_kernel_state=Vector4(point.x,point.y,point.z,_player_light.omni_range if eligible else 0.)
	var lamp_active := is_instance_valid(path_lamppost.fixture) and path_lamppost.fixture.visible
	var secondary: OmniLight3D = path_lamppost.light if lamp_active else forest_path_light.light
	var secondary_active := receiver_scope and is_instance_valid(secondary) and secondary.is_visible_in_tree() \
		and secondary.light_energy > 0.0 and (secondary.light_cull_mask & 1) != 0
	RenderingServer.global_shader_parameter_set("gaf_point_kernel",point_kernel_state)
	RenderingServer.global_shader_parameter_set("gaf_point_mixed",eligible and secondary_active)
	var tone := _lighting_scale(&"lantern_grass_tone") if eligible and atmosphere_review == "combined" else 0.0
	if tone > 0.0 and _biome_profile != null and is_finite(_biome_profile.night_turf_lamp_chroma):
		var gain := clampf(_biome_profile.night_turf_lamp_chroma, 1., 1.8)
		tone = minf(1.8, tone * lerpf(1., gain, moonlight_weight(hour)))
	if tone != _lantern_grass_tone:
		_lantern_grass_tone = tone
		RenderingServer.global_shader_parameter_set("gaf_lantern_grass_tone",tone)
	var beam_strength := _lighting_scale(&"forest_path_beam") if secondary_active and not lamp_active else 0.0
	var beam := Vector4.ZERO
	if beam_strength > 0.0:
		# PIX establishes the inclination. Aim its horizontal component along
		# our path, whose orientation is independent of the captured map.
		var position := secondary.global_position
		var back := (Vector2(position.x, position.z) - PATH_BEAM_AIM_XZ).normalized()
		beam = Vector4(back.x * sqrt(.5), sqrt(.5), back.y * sqrt(.5), beam_strength)
	if beam != path_beam_state:
		path_beam_state = beam
		RenderingServer.global_shader_parameter_set("gaf_path_beam",beam)
	point_soft_state=point_response.soft_settings if eligible and player_soft_source and point_response.soft_available()else Vector2.ZERO
	RenderingServer.global_shader_parameter_set("gaf_point_soft",point_soft_state)

func _sync_point_camera() -> void:
	if _point_kernel_owner == null or _point_kernel_owner.get_ref() != self:
		return
	# The gameplay camera follows the rendered actor after the light update.
	# Publish its final position so the shader's camera guard also passes while moving.
	var camera_position: Vector3 = level.get_node("Camera3D").global_position
	if camera_position != _point_kernel_camera:
		_point_kernel_camera = camera_position
		RenderingServer.global_shader_parameter_set("gaf_point_kernel_camera", camera_position)
	_sync_lantern_terrain_shadow()
	if not _flat_lab:
		_sync_diffuse_opening()
		_sync_stone_shade_fill()
		_sync_stone_sunset_beam()
		_sync_stone_sun_warmth()
		_sync_turf_sun_chroma()
		_sync_local_diffuse_return()
		_sync_shadow_diffuse()


func _lantern_terrain_shadow_available() -> bool:
	return not _flat_lab and is_instance_valid(_player_light) and _biome_profile != null \
		and is_finite(_biome_profile.lantern_terrain_shadow) and _biome_profile.lantern_terrain_shadow > 0. \
		and RenderingServer.get_current_rendering_method() == "mobile"


func _sync_lantern_terrain_shadow() -> void:
	if not is_instance_valid(_player_light):
		_sync_local_shadow_budget()
		return
	var weight := 0.
	var view: Viewport = level.get_viewport()
	if view != null and _lantern_terrain_shadow_available() and forest_active() and not _balanced_preview \
			and atmosphere_review == "combined" and level.view_mode == "gameplay" \
			and level.get_node("Camera3D").is_current() and view.positional_shadow_atlas_size > 0 \
			and _player_light.visible and _player_light.light_energy > 0.:
		weight = clampf(_biome_profile.lantern_terrain_shadow, 0., 1.) * _lighting_scale(&"lantern_terrain_shadow")
	apply_player_shadow(_player_light, weight)


# A probed fixture and the player can share the same compact atlas. Any
# unrelated local shadow takes priority over both, including while paused.
func apply_player_shadow(light: OmniLight3D, weight: float) -> void:
	_shadow_player = light
	_shadow_player_weight = weight if is_finite(weight) else 0.
	_sync_local_shadow_budget()

func apply_fixture_shadow(light: OmniLight3D, strength: float) -> void:
	var enabled := is_instance_valid(light) and is_finite(strength) and strength > 0. \
		and light.is_visible_in_tree() and light.light_energy > 0.
	var source := light if enabled else null
	if source != _shadow_fixture:
		if is_instance_valid(_shadow_fixture):
			_shadow_fixture.shadow_enabled = false
		_shadow_fixture = source
		if source == null and RenderingServer.frame_pre_draw.is_connected(_sync_fixture_only):
			RenderingServer.frame_pre_draw.disconnect(_sync_fixture_only)
		if source != null:
			_watch_local_lights()
			if not RenderingServer.frame_pre_draw.is_connected(_sync_fixture_only):
				RenderingServer.frame_pre_draw.connect(_sync_fixture_only)
			source.shadow_caster_mask = TerrainGeometry.LANTERN_TERRAIN_LAYER
			source.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
			source.shadow_blur = 1.8
	elif source == null:
		return
	_shadow_fixture_weight = clampf(strength, 0., 1.) * _lighting_scale(&"path_fixture_shadow") if enabled else 0.
	_sync_local_shadow_budget()

func _sync_fixture_only() -> void:
	# Portable maps stop following the player when the player's light is off.
	if not is_instance_valid(_shadow_player) or not _shadow_player.visible:
		_sync_local_shadow_budget()

func _sync_local_shadow_budget() -> void:
	var view := level.get_viewport() as Viewport
	var player := _shadow_player_weight if is_instance_valid(_shadow_player) else 0.
	var fixed := _shadow_fixture_weight if is_instance_valid(_shadow_fixture) and level.view_mode == "gameplay" \
		and level.get_node("Camera3D").is_current() else 0.
	if view == null or view.positional_shadow_atlas_size <= 0:
		player = 0.
		fixed = 0.
	if player > 0. or fixed > 0.:
		for key in _point_lights.keys():
			var other: Light3D = _point_lights[key].get_ref()
			if other == null:
				_point_lights.erase(key)
				continue
			if is_instance_valid(other) and other != _shadow_player and other != _shadow_fixture and other.is_inside_tree() \
					and other.get_world_3d() == level.get_world_3d() and other.is_visible_in_tree() \
					and other.light_energy > 0. and other.shadow_enabled:
				player = 0.
				fixed = 0.
				break
	_set_local_shadow(_shadow_player, player)
	_set_local_shadow(_shadow_fixture, fixed)
	if player <= 0. and fixed <= 0.:
		_release_lantern_shadow_atlas()
		return
	if _lantern_shadow_viewport == null and view.positional_shadow_atlas_size > LANTERN_SHADOW_ATLAS_SIZE:
		_lantern_shadow_viewport = view
		_lantern_shadow_original_size = view.positional_shadow_atlas_size
		view.positional_shadow_atlas_size = LANTERN_SHADOW_ATLAS_SIZE

func _set_local_shadow(light: OmniLight3D, weight: float) -> void:
	if not is_instance_valid(light):
		return
	if light.shadow_enabled != (weight > 0.):
		light.shadow_enabled = weight > 0.
	if weight > 0. and not is_equal_approx(light.shadow_opacity, weight):
		light.shadow_opacity = weight


func _release_lantern_shadow_atlas() -> void:
	if is_instance_valid(_lantern_shadow_viewport) \
			and _lantern_shadow_viewport.positional_shadow_atlas_size == LANTERN_SHADOW_ATLAS_SIZE:
		_lantern_shadow_viewport.positional_shadow_atlas_size = _lantern_shadow_original_size
	_lantern_shadow_viewport = null

func _turf_shade_available() -> bool:
	if level != null and level.biome_controller != null:
		return level.biome_controller.turf_shade_available()
	return not _flat_lab and _biome_profile != null and source_terrain_active and level != null \
		and RenderingServer.get_current_rendering_method() == &"mobile" and level.look.direct_clouds_active()


func _turf_sun_chroma_available() -> bool:
	return not _flat_lab and _biome_profile != null and is_finite(_biome_profile.turf_sun_chroma) \
		and _biome_profile.turf_sun_chroma > 0. and source_terrain_active and level != null \
		and RenderingServer.get_current_rendering_method() == &"mobile" and level.look.direct_clouds_active()


func _turf_afternoon_sun_available() -> bool:
	if not _turf_sun_chroma_available():
		return false
	var target: Vector4 = _biome_profile.turf_afternoon_sun_target
	return target.is_finite() and target.x > 0. and target.y > 0. and target.z > 0. and target.w > 0. \
		and _biome_profile.turf_afternoon_sun_lift.is_finite()


func _sync_turf_sun_controls() -> void:
	var shade: HSlider = _lighting_sliders.get(&"turf_shade_key")
	if shade != null:
		shade.editable = not _balanced_preview and _turf_shade_available()
	var previous: HSlider = _lighting_sliders.get(&"turf_sun_chroma")
	if previous != null:
		previous.editable = not _balanced_preview and _turf_sun_chroma_available()
	var balance: HSlider = _lighting_sliders.get(&"turf_sun_balance")
	if balance != null:
		balance.editable = not _balanced_preview and _turf_sun_chroma_available() and _biome_profile.has_turf_balance()
	var afternoon: HSlider = _lighting_sliders.get(&"turf_afternoon_sun_balance")
	if afternoon != null:
		afternoon.editable = not _balanced_preview and _turf_afternoon_sun_available()


func _sync_turf_sun_chroma() -> void:
	if _point_kernel_owner == null or _point_kernel_owner.get_ref() != self:
		return
	var state := Vector4.ZERO
	var shade_key := Vector4.ZERO
	if _turf_shade_available() and not _balanced_preview and level.view_mode == "gameplay" \
			and atmosphere_review == "combined" and level.look.terrain_review == "combined":
		var weight := BiomeProfile.turf_shade_weight(hour, _weather.weight, _lighting_scale(&"turf_shade_key"))
		var key: DirectionalLight3D = level.get_node("Sun")
		if weight > 0. and key.shadow_enabled and key.is_visible_in_tree() and key.light_energy > 0.:
			var axis := key.global_basis.z.normalized()
			shade_key = Vector4(axis.x, axis.y, axis.z, weight)
	if shade_key != _turf_shade_key:
		_turf_shade_key = shade_key
		RenderingServer.global_shader_parameter_set("gaf_turf_shade_key", shade_key)
	var blue := TURF_SUN_BLUE
	var lobe := TURF_SUN_LOBE
	if _turf_sun_chroma_available() and not _balanced_preview and level.view_mode == "gameplay" \
			and atmosphere_review == "combined" and level.look.terrain_review == "combined":
		var phase := PHASE_FINISH.phase_weight(hour) * smoothstep(5.4, 7., hour) * (1. - smoothstep(16.5, 18.7, hour))
		var gain := phase * clampf(_biome_profile.turf_sun_chroma * _lighting_scale(&"turf_sun_chroma"), 0., 1.)
		var sun: DirectionalLight3D = level.get_node("Sun")
		if gain > 0. and sun.is_visible_in_tree() and sun.light_energy > 0.:
			var direction := sun.global_basis.z.normalized()
			state = Vector4(direction.x, direction.y, direction.z, gain)
			var warmth := 0.
			var dawn: float = _biome_profile.turf_morning_sun_warmth
			if is_finite(dawn) and dawn > 0. and hour < 10.5:
				var morning_weight := smoothstep(6., 7., hour) * (1. - smoothstep(7., 10.5, hour))
				warmth = clampf(dawn, 0., 1.) * morning_weight
			var afternoon: float = _biome_profile.turf_afternoon_sun_warmth
			if is_finite(afternoon) and afternoon > 0. and hour > 13.75:
				# The direct-light gain already fades before dusk.
				warmth = clampf(afternoon, 0., 1.) * smoothstep(13.75, 16.5, hour)
			blue = TURF_SUN_BLUE.lerp(Vector2(.80, .84), warmth)
			if hour > 13.75 and _turf_afternoon_sun_available():
				var weight := smoothstep(13.75, 16.5, hour) * lerpf(1., .45, _weather.weight) \
					* _lighting_scale(&"turf_afternoon_sun_balance")
				var target: Vector4 = _biome_profile.turf_afternoon_sun_target.clamp(
					Vector4(.25, .25, .25, .25), Vector4(2., 2., 2., 2.))
				var lift: Vector2 = _biome_profile.turf_afternoon_sun_lift.clamp(Vector2.ZERO, Vector2(.5, .5))
				blue = blue.lerp(Vector2(target.y, target.w), weight)
				lobe = lobe.lerp(Vector4(target.x, target.z, lift.x, lift.y), weight)
			var balance: float = _biome_profile.turf_balance_weight(hour, _weather.weight, _lighting_scale(&"turf_sun_balance"))
			if balance > 0.:
				var offset: Vector4 = _biome_profile.turf_morning_chroma_offset.lerp(\
					_biome_profile.turf_afternoon_chroma_offset, smoothstep(10.5, 13.5, hour))
				if offset.is_finite():
					blue = (blue + Vector2(offset.y, offset.w) * balance).clampf(.25, 2.)
					lobe.x = clampf(lobe.x + offset.x * balance, .25, 2.)
					lobe.y = clampf(lobe.y + offset.z * balance, .25, 2.)
				lobe.z = minf(.5, lobe.z + _biome_profile.turf_balance_lift(hour, balance))
	if state != _turf_sun_chroma:
		_turf_sun_chroma = state
		RenderingServer.global_shader_parameter_set("gaf_turf_sun_chroma", state)
	if blue != _turf_sun_blue:
		_turf_sun_blue = blue
		RenderingServer.global_shader_parameter_set("gaf_turf_sun_blue", blue)
	if lobe != _turf_sun_lobe:
		_turf_sun_lobe = lobe
		RenderingServer.global_shader_parameter_set("gaf_turf_sun_lobe", lobe)

func _stone_sun_warmth_available() -> bool:
	return not _flat_lab and _biome_profile != null and _biome_profile.stone_sun_warmth > 0. \
		and level != null and RenderingServer.get_current_rendering_method() == &"mobile" \
		and level.look.direct_clouds_active()

func _stone_afternoon_spectrum_available() -> bool:
	return _stone_sun_warmth_available() and _biome_profile.stone_afternoon_sun_response.is_finite() \
		and _biome_profile.stone_afternoon_sun_response != Vector4.ZERO

func _sync_stone_sun_warmth() -> void:
	if _point_kernel_owner == null or _point_kernel_owner.get_ref() != self:
		return
	var state := Vector4.ZERO
	if _stone_sun_warmth_available() and not _balanced_preview and level.view_mode == "gameplay" \
			and atmosphere_review == "combined" and level.look.terrain_review == "combined":
		var phase := DayNight.sample_curve(_biome_profile.shadow_grade_recovery_by_hour, hour / 24., 0.)
		# Hand over to the existing sunset profile before the late beam is strongest.
		phase = clampf(phase, 0., 1.) * (1. - smoothstep(16.5, 17.5, hour))
		var gain := phase * _biome_profile.stone_sun_warmth * _lighting_scale(&"stone_sun_warmth")
		var sun: DirectionalLight3D = level.get_node("Sun")
		if gain > 0. and sun.is_visible_in_tree() and sun.light_energy > 0.:
			var direction := sun.global_basis.z.normalized()
			state = Vector4(direction.x, direction.y, direction.z, gain)
	if state != _stone_sun_warmth:
		_stone_sun_warmth = state
		RenderingServer.global_shader_parameter_set("gaf_stone_sun_warmth", state)
	var trim := 0.
	var spectrum := STONE_SUN_SPECTRUM
	if state.w > 0. and is_finite(_biome_profile.stone_warmth_luma_trim):
		trim = _biome_profile.stone_warmth_luma_trim
		var afternoon := _biome_profile.stone_afternoon_sun_response
		if hour > 13.75 and afternoon.is_finite() and afternoon != Vector4.ZERO:
			var weight := smoothstep(13.75, 16.5, hour) * _lighting_scale(&"stone_afternoon_spectrum")
			var tint := Vector3(afternoon.x, afternoon.y, afternoon.z).clamp(Vector3.ZERO, Vector3.ONE * 2.)
			spectrum = spectrum.lerp(tint, weight)
			trim = lerpf(trim, clampf(afternoon.w, 0., 1.), weight)
		trim = clampf(trim * _lighting_scale(&"stone_warmth_luma_trim"), 0., 1.)
	if spectrum != _stone_sun_spectrum or trim != _stone_warmth_luma_trim:
		_stone_sun_spectrum = spectrum
		_stone_warmth_luma_trim = trim
		RenderingServer.global_shader_parameter_set("gaf_stone_sun_spectrum", Vector4(spectrum.x, spectrum.y, spectrum.z, trim))

func _stone_sunset_available() -> bool:
	if _flat_lab or level == null:
		return false
	var region: Vector4 = level.stone_sunset_region
	return region.is_finite() and region.z >= 0.1 and region.w >= 0.1

func _sync_stone_sunset_beam() -> void:
	if _point_kernel_owner == null or _point_kernel_owner.get_ref() != self:
		return
	var state := Vector4.ZERO
	if not _balanced_preview and _stone_sunset_available() and forest_active() and atmosphere_review == "combined":
		var phase := smoothstep(16.75, 17.75, hour) * (1.0 - smoothstep(18.75, 19.5, hour))
		var gain := .35 * phase * _lighting_scale(&"stone_sunset_beam")
		var sun: DirectionalLight3D = level.get_node("Sun")
		if gain > 0.0 and sun.is_visible_in_tree() and sun.light_energy > 0.0:
			var region: Vector4 = level.stone_sunset_region
			if region != _stone_sunset_region:
				_stone_sunset_region = region
				RenderingServer.global_shader_parameter_set("gaf_stone_sunset_region", region)
			var direction := sun.global_basis.z.normalized()
			state = Vector4(direction.x, direction.y, direction.z, gain)
	if state != _stone_sunset_beam:
		_stone_sunset_beam = state
		RenderingServer.global_shader_parameter_set("gaf_stone_sunset_beam", state)

func _sync_local_diffuse_return() -> void:
	if not DiffuseRegion.owns(self):
		return
	var source := Vector4.ZERO
	var phase := 0.0
	if not _balanced_preview and atmosphere_review == "combined" and forest_active() \
			and level.view_mode == "gameplay" and level.terrain_light != null and level.terrain_light.is_active():
		var morning := smoothstep(5.5, 7., hour) * (1. - smoothstep(7., 11.5, hour))
		var afternoon := smoothstep(12.5, 16.5, hour) * (1. - smoothstep(16.5, 18.5, hour))
		phase = morning + afternoon
	var gain := _lighting_scale(&"local_diffuse_return") * phase
	if gain > 0. and level.local_diffuse_region != null and level.local_diffuse_region.is_valid():
		source = level.local_diffuse_region.source(gain)
	_additional_diffuse_source = DiffuseRegion.publish_additional(level.additional_local_diffuse_region,
		_lighting_scale(&"basin_diffuse_return") * phase, _additional_diffuse_source)
	if source == _local_diffuse_source:
		return
	_local_diffuse_source = source
	if source.w > 0.:
		RenderingServer.global_shader_parameter_set("gaf_local_diffuse_region", level.local_diffuse_region.bounds())
	RenderingServer.global_shader_parameter_set("gaf_local_diffuse_source", source)

func _shadow_diffuse_available() -> bool:
	return (not _flat_lab and _biome_profile != null and _biome_profile.shadow_diffuse_by_hour != null
		and level.terrain_light != null and level.terrain_light.installed
		and RenderingServer.get_current_rendering_method() == &"mobile"
		and RenderingServer.get_rendering_device() != null)

func _projected_shadow_fill_available() -> bool:
	return _shadow_diffuse_available() and projected_sun.available() \
		and is_finite(_biome_profile.projected_shadow_fill) and _biome_profile.projected_shadow_fill > 0.


func _turf_cast_shade_available() -> bool:
	return _near_wall_field != null and _path_sun_available() \
		and _biome_profile.turf_cast_shade_fill.is_finite() \
		and _biome_profile.turf_cast_shade_fill != Vector2.ZERO


func _sync_shadow_diffuse() -> void:
	if _point_kernel_owner == null or _point_kernel_owner.get_ref() != self:
		return
	var state := Vector4.ZERO
	var core := Vector2.ZERO
	var core_direction := Vector4.ZERO
	var path_projector := Vector4.ZERO
	var path_shade_sky := Vector4.ZERO
	var path_sky_chroma := Vector4.ZERO
	var stone_projector := Vector4.ZERO
	var stone_top_sun_gain := 0.
	if (not _balanced_preview and _shadow_diffuse_available() and atmosphere_review == "combined"
			and forest_active() and level.terrain_light.is_active()):
		var sun: DirectionalLight3D = level.get_node("Sun")
		var gain := clampf(DayNight.sample_curve(_biome_profile.shadow_diffuse_by_hour, hour / 24., 0.), 0., .10)
		gain *= _lighting_scale(&"shadow_diffuse_return") * smoothstep(0., .2, sun.shadow_opacity)
		if sun.shadow_enabled and sun.light_energy > 0. and sun.is_visible_in_tree():
			if _path_projector_lift_available():
				var strength := clampf(_biome_profile.path_projector_lift, 0., .82)
				strength *= _day_grass_shadow_weight() * _lighting_scale(&"path_projector_lift")
				if strength > 0.:
					var key_direction := sun.global_basis.z.normalized()
					path_projector = Vector4(key_direction.x, key_direction.y, key_direction.z, strength)
			if _stone_projector_lift_available():
				var patch_weight := _day_grass_shadow_weight() * _lighting_scale(&"stone_projector_lift")
				var strength := clampf(_biome_profile.stone_projector_lift, 0., .20) * patch_weight
				strength *= lerpf(1., .55, _weather.weight)
				if strength > 0.:
					var direction := sun.global_basis.z.normalized()
					stone_projector = Vector4(direction.x, direction.y, direction.z, strength)
					if is_finite(_biome_profile.stone_top_sun_gain):
						stone_top_sun_gain = clampf(_biome_profile.stone_top_sun_gain, 0., .55) \
							* patch_weight * lerpf(1., .60, _weather.weight)
			if _path_sky_chroma_available():
				var strength := clampf(_biome_profile.path_sky_chroma, 0., 1.)
				strength *= _day_grass_shadow_weight() * _lighting_scale(&"path_sky_chroma")
				if strength > 0.:
					var direction := sun.global_basis.z.normalized()
					path_sky_chroma = Vector4(direction.x, direction.y, direction.z, strength)
			if _path_shade_sky_available():
				var strength := clampf(_biome_profile.path_shade_sky, 0., 1.)
				strength *= _day_grass_shadow_weight() * _lighting_scale(&"path_shade_sky")
				strength *= smoothstep(0., .2, sun.shadow_opacity)
				if strength > 0.:
					var direction := sun.global_basis.z.normalized()
					path_shade_sky = Vector4(direction.x, direction.y, direction.z, strength)
			if _path_sun_core_available():
				var weather_scale := Vector2.ONE.lerp(Vector2(.72, .45), _weather.weight)
				core = _biome_profile.path_sun_core.clamp(Vector2.ZERO, Vector2(.36, 1.))
				var phase_weight := _day_grass_shadow_weight() * _lighting_scale(&"path_sun_core")
				core *= phase_weight * weather_scale
				if core != Vector2.ZERO:
					var direction := sun.global_basis.z.normalized()
					var penumbra := clampf(_biome_profile.path_penumbra_response, 0., 1.)
					core_direction = Vector4(direction.x, direction.y, direction.z, penumbra * clampf(phase_weight, 0., 1.))
			if gain > 0.:
				var direction := sun.global_basis.z.normalized()
				state = Vector4(direction.x, direction.y, direction.z, gain)
				var env: Environment = level.get_node("WorldEnvironment").environment
				var c := env.ambient_light_color.srgb_to_linear()
				var rgb := Vector3(c.r, c.g, c.b)
				var tint := Vector3.ONE.lerp(rgb / maxf(rgb.dot(KEY_LUMA), .0001), .44)
				if tint != _shadow_diffuse_tint:
					_shadow_diffuse_tint = tint
					RenderingServer.global_shader_parameter_set("gaf_shadow_diffuse_tint", tint)
	if state != _shadow_diffuse_state:
		_shadow_diffuse_state = state
		RenderingServer.global_shader_parameter_set("gaf_shadow_diffuse_sun", state)
	var turf_fill := Vector2.ZERO
	if state.w > 0. and _turf_cast_shade_available():
		var phase := _day_grass_shadow_weight() * (.75 if hour < 12. else 1.)
		var strength := phase * lerpf(1., .55, _weather.weight) * _lighting_scale(&"turf_cast_shade_fill")
		turf_fill = _biome_profile.turf_cast_shade_fill.clamp(Vector2.ZERO, Vector2.ONE) * strength
	if turf_fill != _turf_cast_shade_fill:
		_turf_cast_shade_fill = turf_fill
		RenderingServer.global_shader_parameter_set("gaf_turf_cast_shade_fill", turf_fill)
	var projected_fill := 0.
	if state.w > 0. and _projected_shadow_fill_available():
		projected_fill = clampf(_biome_profile.projected_shadow_fill * _lighting_scale(&"projected_shadow_fill"), 0., 1.)
		projected_fill *= _day_grass_shadow_weight()
	if projected_fill != _projected_shadow_fill:
		_projected_shadow_fill = projected_fill
		RenderingServer.global_shader_parameter_set("gaf_projected_shadow_fill", projected_fill)
	var reduction := Vector2.ZERO
	if _ground_shadow_fill_available() and (state.w > 0. or _stone_shade_fill.w > 0.):
		reduction = _biome_profile.ground_shadow_fill_reduction.clamp(Vector2.ZERO, Vector2.ONE)
		reduction *= _lighting_scale(&"ground_shadow_fill_reduction")
	if reduction != _ground_shadow_fill_reduction:
		_ground_shadow_fill_reduction = reduction
		RenderingServer.global_shader_parameter_set("gaf_ground_shadow_fill_reduction", reduction)
	_sync_grass_terrace_shadow(state.w > 0.)
	_sync_near_wall_lighting(state.w > 0.)
	var foot := 0.
	if state.w > 0. and _stone_foot_fill_available():
		foot = clampf(_biome_profile.stone_foot_fill, 0., .66) * _day_grass_shadow_weight() * _lighting_scale(&"stone_foot_fill")
	if foot != _stone_foot_fill:
		_stone_foot_fill = foot
		RenderingServer.global_shader_parameter_set("gaf_stone_foot_fill", foot)
	var stone_top := Vector2.ZERO
	if state.w > 0. and _stone_top_shadow_fill_available():
		var amount := _day_grass_shadow_weight() * _lighting_scale(&"stone_top_shadow_fill")
		if amount > 0.:
			var phase := smoothstep(7., 16.5, hour)
			var pivot := lerpf(_biome_profile.stone_top_shadow_fill_pivot.x, _biome_profile.stone_top_shadow_fill_pivot.y, phase)
			stone_top = Vector2(amount, pivot)
	if stone_top != _stone_top_shadow_fill:
		_stone_top_shadow_fill = stone_top
		RenderingServer.global_shader_parameter_set("gaf_stone_top_shadow_fill", stone_top)
	var tread_mix := 0.
	if stone_top.x > 0. and is_finite(_biome_profile.stone_tread_overcast_balance):
		tread_mix = clampf(_biome_profile.stone_tread_overcast_balance, 0., 1.)
		tread_mix *= smoothstep(.55, .95, _weather.weight)
	if tread_mix != _stone_tread_overcast_mix:
		_stone_tread_overcast_mix = tread_mix
		RenderingServer.global_shader_parameter_set("gaf_stone_tread_overcast_mix", tread_mix)
	_sync_stone_shelf_lighting(stone_top.x)
	var stone_wall := 0.
	if state.w > 0. and _stone_wall_shadow_fill_available():
		stone_wall = clampf(_biome_profile.stone_wall_shadow_fill, 0., .56)
		stone_wall *= _day_grass_shadow_weight() * _lighting_scale(&"stone_wall_shadow_fill")
	if stone_wall != _stone_wall_shadow_fill:
		_stone_wall_shadow_fill = stone_wall
		RenderingServer.global_shader_parameter_set("gaf_stone_wall_shadow_fill", stone_wall)
	var path := Vector2.ZERO
	if state.w > 0. and _path_sun_response_available():
		# Cap the midrange curve so brighter incoming sunlight stays brighter.
		path = _biome_profile.path_sun_response.clamp(Vector2.ZERO, Vector2(.65, .25))
		path *= _day_grass_shadow_weight() * _lighting_scale(&"path_sun_response")
	if path != _path_sun_response:
		_path_sun_response = path
		RenderingServer.global_shader_parameter_set("gaf_path_sun_response", path)

	if core != _path_sun_core:
		_path_sun_core = core
		RenderingServer.global_shader_parameter_set("gaf_path_sun_core", core)
	if core_direction != _path_sun_core_direction:
		_path_sun_core_direction = core_direction
		RenderingServer.global_shader_parameter_set("gaf_path_sun_core_direction", core_direction)
	if path_projector != _path_projector_lift:
		_path_projector_lift = path_projector
		RenderingServer.global_shader_parameter_set("gaf_path_projector_lift", path_projector)
	if path_shade_sky != _path_shade_sky:
		_path_shade_sky = path_shade_sky
		RenderingServer.global_shader_parameter_set("gaf_path_shade_sky", path_shade_sky)
	if path_sky_chroma != _path_sky_chroma:
		_path_sky_chroma = path_sky_chroma
		RenderingServer.global_shader_parameter_set("gaf_path_sky_chroma", path_sky_chroma)
	if stone_projector != _stone_projector_lift:
		_stone_projector_lift = stone_projector
		RenderingServer.global_shader_parameter_set("gaf_stone_projector_lift", stone_projector)
	if stone_top_sun_gain != _stone_top_sun_gain:
		_stone_top_sun_gain = stone_top_sun_gain
		RenderingServer.global_shader_parameter_set("gaf_stone_top_sun_gain", stone_top_sun_gain)

func prepare_grass_terrace_shadow() -> void:
	if _grass_terrace_shadow_available() and _lighting_scale(&"grass_terrace_shadow_fill") > 0.:
		level.look.get_terrace_relief()

func _sync_grass_terrace_shadow(has_shadow_fill: bool) -> void:
	var state := Vector4.ZERO
	if has_shadow_fill and _grass_terrace_shadow_available():
		var profile := _biome_profile.grass_terrace_shadow_fill.clamp(Vector2.ZERO, Vector2(1.5, 1.5))
		var gain := lerpf(profile.x, profile.y, _weather.weight) * _day_grass_shadow_weight() * _lighting_scale(&"grass_terrace_shadow_fill")
		if gain > 0.:
			var field: Texture2D = level.look.get_terrace_relief()
			if field != null:
				if field != _grass_terrace_shadow_field:
					_grass_terrace_shadow_field = field
					RenderingServer.global_shader_parameter_set("gaf_grass_terrace_shadow_field", field)
				var origin: Vector2 = level.look.path_map_origin
				state = Vector4(origin.x, origin.y, gain, 0.)
	if state != _grass_terrace_shadow_state:
		_grass_terrace_shadow_state = state
		RenderingServer.global_shader_parameter_set("gaf_grass_terrace_shadow_state", state)

func _grass_terrace_shadow_available() -> bool:
	return _path_sun_available() and _biome_profile.grass_terrace_shadow_fill.is_finite() \
		and _biome_profile.grass_terrace_shadow_fill != Vector2.ZERO and level.look.path_map_image != null \
		and plants != null and plants.grass_light != null and plants.grass_light.active

func prepare_near_wall_lighting() -> void:
	var field: Texture2D = level.near_wall_coverage
	if (_path_sun_available() and field != null and field.get_size() == level.look.path_map_size
			and level.near_wall_layout_sha256.length() == 64
			and FileAccess.get_sha256(level.map_layout_path) == level.near_wall_layout_sha256):
		_near_wall_field = level.look.refine_near_wall_coverage(field, _biome_profile.near_wall_coplanar_relief)
		if _biome_profile.near_wall_coplanar_feather:
			_near_wall_field = level.look.feather_near_wall_coverage(_near_wall_field)
	_refresh_terrain_shadow_sliders()

func _near_wall_fill_available() -> bool:
	return (_near_wall_field != null and _path_sun_available()
		and _biome_profile.near_wall_fill.is_finite() and _biome_profile.near_wall_fill != Vector2.ZERO)

func _refresh_terrain_shadow_sliders() -> void:
	var turf_fill: HSlider = _lighting_sliders.get(&"turf_cast_shade_fill")
	if turf_fill != null:
		turf_fill.editable = _turf_cast_shade_available()
	var projected_fill: HSlider = _lighting_sliders.get(&"projected_shadow_fill")
	if projected_fill != null:
		projected_fill.editable = _projected_shadow_fill_available() and not _balanced_preview
	var slider: HSlider = _lighting_sliders.get(&"near_wall_fill")
	if slider != null:
		slider.editable = _near_wall_fill_available()
	var stone_wall: HSlider = _lighting_sliders.get(&"stone_wall_shadow_fill")
	if stone_wall != null:
		stone_wall.editable = _stone_wall_shadow_fill_available()
	var tread_sky: HSlider = _lighting_sliders.get(&"stone_tread_sky_headroom")
	if tread_sky != null:
		tread_sky.editable = _stone_tread_sky_available()
	var path_projector: HSlider = _lighting_sliders.get(&"path_projector_lift")
	if path_projector != null:
		path_projector.editable = _path_projector_lift_available()
	var path_shade: HSlider = _lighting_sliders.get(&"path_shade_sky")
	if path_shade != null:
		path_shade.editable = _path_shade_sky_available()
	var path_chroma: HSlider = _lighting_sliders.get(&"path_sky_chroma")
	if path_chroma != null:
		path_chroma.editable = _path_sky_chroma_available()
	var stone_projector: HSlider = _lighting_sliders.get(&"stone_projector_lift")
	if stone_projector != null:
		stone_projector.editable = _stone_projector_lift_available()

func _sync_near_wall_lighting(has_shadow_fill: bool) -> void:
	var state := Vector4.ZERO
	if has_shadow_fill and _near_wall_fill_available():
		var amount := _lighting_scale(&"near_wall_fill") * _day_grass_shadow_weight()
		var cloudy := clampf(_biome_profile.near_wall_fill_overcast, 0., 1.)
		var gain := _biome_profile.near_wall_fill.clamp(Vector2.ZERO, Vector2(.44, .90))
		gain *= amount * lerpf(1., cloudy, _weather.weight)
		if gain != Vector2.ZERO:
			if not _near_wall_bound:
				RenderingServer.global_shader_parameter_set("gaf_near_wall_field", _near_wall_field)
				_near_wall_bound = true
			var origin: Vector2 = level.look.path_map_origin
			state = Vector4(origin.x, origin.y, gain.x, gain.y)
	if state != _near_wall_fill_state:
		_near_wall_fill_state = state
		RenderingServer.global_shader_parameter_set("gaf_near_wall_fill", state)

func _canopy_ground_fill_available() -> bool:
	if (level == null or not _path_sun_available() or not _biome_profile.canopy_ground_fill.is_finite()
			or _biome_profile.canopy_ground_fill.x <= 0.):
		return false
	var sky := level.get_node_or_null("SpruceSkyVisibility")
	return sky != null and sky.proof_ready

func canopy_ground_fill_strength() -> Vector2:
	if not _canopy_ground_fill_available():
		return Vector2.ZERO
	var gains := _biome_profile.canopy_ground_fill.clamp(Vector2.ZERO, Vector2(.75, 1.10))
	var cloudy := clampf(_biome_profile.canopy_ground_fill_overcast, 0., 1.)
	return gains * lerpf(1., cloudy, _weather.weight) * (_day_grass_shadow_weight() * _lighting_scale(&"canopy_ground_fill"))

func canopy_terrain_contrast() -> float:
	var contrast := _biome_profile.canopy_terrain_contrast if _biome_profile != null else 1.
	return clampf(contrast, 1., 2.) if is_finite(contrast) else 1.

func _path_sun_available() -> bool:
	return source_terrain_active and _shadow_diffuse_available() and not _balanced_preview \
		and atmosphere_review == "combined" and forest_active()

func _path_sun_response_available() -> bool:
	return _path_sun_available() and _biome_profile.path_sun_response.is_finite() \
		and _biome_profile.path_sun_response != Vector2.ZERO

func _path_sun_core_available() -> bool:
	return _path_sun_available() and _biome_profile.path_sun_core.is_finite() \
		and _biome_profile.path_sun_core != Vector2.ZERO

func _path_projector_lift_available() -> bool:
	return _path_sun_available() and projected_sun.available() \
		and is_finite(_biome_profile.path_projector_lift) and _biome_profile.path_projector_lift > 0.

func _stone_projector_lift_available() -> bool:
	return _path_sun_available() and projected_sun.available() \
		and is_finite(_biome_profile.stone_projector_lift) and _biome_profile.stone_projector_lift > 0.

func _path_sky_chroma_available() -> bool:
	if not _path_sun_available() or not is_finite(_biome_profile.path_sky_chroma) or _biome_profile.path_sky_chroma <= 0.:
		return false
	var sky := level.get_node_or_null("SpruceSkyVisibility")
	return sky != null and sky.proof_ready

func _path_shade_sky_available() -> bool:
	if not _path_sun_available() or not is_finite(_biome_profile.path_shade_sky) or _biome_profile.path_shade_sky <= 0.:
		return false
	var sky := level.get_node_or_null("SpruceSkyVisibility")
	return sky != null and sky.proof_ready

func prepare_stone_shelf_lighting() -> void:
	var field: Texture2D = level.validated_stone_shelf_corners() if _path_sun_available() else null
	_stone_shelf_field_ready = field != null
	RenderingServer.global_shader_parameter_set("gaf_stone_shelf_field", field)
	_sync_stone_shelf_lighting(_stone_top_shadow_fill.x)

func _sync_stone_shelf_lighting(stone_top_amount: float) -> void:
	var state := Vector3.ZERO
	if _stone_shelf_field_ready and stone_top_amount > 0.0 and is_finite(_biome_profile.stone_shelf_redistribution):
		var strength := clampf(_biome_profile.stone_shelf_redistribution, 0.0, 1.0)
		if strength > 0.0:
			var origin: Vector2 = level.look.path_map_origin
			state = Vector3(origin.x, origin.y, strength)
	if state != _stone_shelf_state:
		_stone_shelf_state = state
		RenderingServer.global_shader_parameter_set("gaf_stone_shelf_state", state)
	var headroom := 0.
	if state.z > 0. and _stone_tread_sky_available():
		headroom = clampf(_biome_profile.stone_tread_sky_headroom, 0., 1.) * _lighting_scale(&"stone_tread_sky_headroom")
	if headroom != _stone_tread_sky_headroom:
		_stone_tread_sky_headroom = headroom
		RenderingServer.global_shader_parameter_set("gaf_stone_tread_sky_headroom", headroom)
	var local_scale := 1.
	if state.z > 0. and is_finite(_biome_profile.stone_tread_local_sky_scale):
		local_scale = clampf(_biome_profile.stone_tread_local_sky_scale, 0., 1.)
	if local_scale != _stone_tread_local_sky_scale:
		_stone_tread_local_sky_scale = local_scale
		RenderingServer.global_shader_parameter_set("gaf_stone_tread_local_sky_scale", local_scale)

func _stone_tread_sky_available() -> bool:
	return _stone_shelf_field_ready and _stone_top_shadow_fill_available() \
		and is_finite(_biome_profile.stone_tread_sky_headroom) and _biome_profile.stone_tread_sky_headroom > 0.

func _stone_top_shadow_fill_available() -> bool:
	return _path_sun_available() and _biome_profile.stone_top_shadow_fill_pivot.is_finite() \
		and _biome_profile.stone_top_shadow_fill_pivot.x > 0. and _biome_profile.stone_top_shadow_fill_pivot.y > 0.

func _stone_foot_fill_available() -> bool:
	return _path_sun_available() and is_finite(_biome_profile.stone_foot_fill) and _biome_profile.stone_foot_fill > 0.

func _stone_wall_shadow_fill_available() -> bool:
	return _path_sun_available() and is_finite(_biome_profile.stone_wall_shadow_fill) and _biome_profile.stone_wall_shadow_fill > 0.

func _ground_shadow_fill_available() -> bool:
	return (_shadow_diffuse_available() and not _balanced_preview and atmosphere_review == "combined"
		and forest_active() and _biome_profile.ground_shadow_fill_reduction.is_finite()
		and _biome_profile.ground_shadow_fill_reduction != Vector2.ZERO)

func _sync_stone_shade_fill() -> void:
	var state := Vector4.ZERO
	var morning := smoothstep(5.5, 7., hour) * (1. - smoothstep(7., 11.5, hour))
	var afternoon := smoothstep(12.5, 16.5, hour) * (1. - smoothstep(16.5, 18.5, hour))
	var phase := morning + afternoon
	var gain := _lighting_scale(&"stone_shade_fill") * phase
	var wall_return := 0.
	var sheltered_return := 0.
	if _biome_profile != null and not _balanced_preview:
		wall_return = _biome_profile.shadowed_wall_return_scale * _lighting_scale(&"stone_wall_return") * phase
		sheltered_return = _biome_profile.sheltered_stone_return_scale * _lighting_scale(&"sheltered_stone_return") * phase
	var applied_wall_return := 0.
	var applied_sheltered_return := 0.
	if maxf(gain, maxf(wall_return, sheltered_return)) > 0. and atmosphere_review == "combined" and forest_active() \
			and level.terrain_light != null and level.terrain_light.is_active():
		var sun: DirectionalLight3D = level.get_node("Sun")
		if sun.shadow_enabled and sun.shadow_opacity > 0. and sun.is_visible_in_tree() and sun.light_energy > 0.:
			var direction := sun.global_basis.z.normalized()
			var shadows := smoothstep(0., .2, sun.shadow_opacity)
			state = Vector4(direction.x, direction.y, direction.z, gain * shadows)
			if not level.terrain_light.day_bounce_key.is_zero_approx():
				applied_wall_return = wall_return * shadows
				applied_sheltered_return = sheltered_return * shadows
	if applied_wall_return != _stone_wall_return:
		_stone_wall_return = applied_wall_return
		RenderingServer.global_shader_parameter_set("gaf_stone_wall_return", applied_wall_return)
	if applied_sheltered_return != _sheltered_stone_return:
		_sheltered_stone_return = applied_sheltered_return
		RenderingServer.global_shader_parameter_set("gaf_sheltered_stone_return", applied_sheltered_return)
	var reach := _lighting_scale(&"stone_shade_reach") if state.w > 0. else 0.
	if reach != _stone_shade_reach:
		_stone_shade_reach = reach
		RenderingServer.global_shader_parameter_set("gaf_stone_shade_reach", reach)
	if state != _stone_shade_fill:
		_stone_shade_fill = state
		RenderingServer.global_shader_parameter_set("gaf_stone_shade_fill", state)

func _sync_diffuse_opening() -> void:
	var state := Vector4.ZERO
	var gain := _lighting_scale(&"diffuse_openings")
	if gain > 0. and not _balanced_preview and atmosphere_review == "combined" and forest_active() \
		and level.terrain_light != null and level.terrain_light.is_active():
		gain *= PHASE_FINISH.phase_weight(hour) * _balanced_daylight_weight()
		var sun: DirectionalLight3D = level.get_node("Sun")
		if gain > 0. and sun.is_visible_in_tree() and sun.shadow_enabled and sun.light_energy > 0.:
			var direction := sun.global_basis.z.normalized()
			state = Vector4(direction.x, direction.y, direction.z, gain)
	if state != _diffuse_opening:
		_diffuse_opening = state
		RenderingServer.global_shader_parameter_set("gaf_diffuse_opening", state)

func set_lantern_overhead(value: bool) -> void:
	if lantern_overhead == value:
		return
	lantern_overhead = value
	if _lantern_overhead_toggle != null:
		_lantern_overhead_toggle.set_pressed_no_signal(value)
	_refresh_lantern_position()

func _refresh_lantern_position() -> void:
	_apply_lantern_emitter(_lantern_emitter_point())

func _lantern_emitter_point() -> Vector3:
	if level == null:
		return Vector3.INF
	if is_instance_valid(_kai_skin) and _kai_skin.visible:
		var point := _kai_skin.lantern_position()
		if point.is_finite():
			return point
	var lantern = level.player.get("lantern")
	if lantern != null and lantern.ready_private:
		return lantern.emitter_position()
	return Vector3.INF

func _refresh_lantern_glow() -> void:
	if level == null or not forest.available() or RenderingServer.get_current_rendering_method() != "mobile":
		return
	var lantern = level.player.get("lantern")
	if lantern != null and lantern.ready_private:
		lantern.set_emission_gain(LANTERN_EMISSION_GAIN * _lantern_glass_scale(), _lamp_compression())

func _lamp_compression() -> float:
	if _biome_profile == null or _balanced_preview or atmosphere_review != "combined" or not forest_active():
		return 0.
	return _biome_profile.lamp_highlight_compression * _lighting_scale(&"lamp_highlights")

func _lantern_glass_scale() -> float:
	var gain := _lighting_scale(&"lantern_glow") * lerpf(1.0, .82, _night_glare_weight())
	# Use the shared phase before the separate air, point and glass controls.
	if _biome_profile != null and not _mist_sample.is_empty() and forest_active() and atmosphere_review == "combined":
		gain *= _biome_profile.lantern_glass_scale(_mist_sample.player_light_weight)
	return gain

func _sync_kai_lantern_glass() -> void:
	var original = level.player.get("lantern")
	var lit := is_instance_valid(_player_light) and _player_light.visible
	# Keep Kai's material gain and texture while following the original lamp's
	# grow/shrink timing and the same WorldMap glare control.
	var envelope := float(lit)
	if original != null and original.ready_private:
		envelope = clampf(original.visual_scale, 0., 1.)
	_kai_skin.set_lantern_gain(_lantern_glass_scale() * envelope, _lamp_compression())

func _night_glare_weight() -> float:
	if _balanced_preview or not forest_active() or atmosphere_review != "combined":
		return 0.0
	return moonlight_weight(hour) * _lighting_scale(&"night_glare_control")

func _lantern_light_origin(hip: Vector3) -> Vector3:
	if not lantern_overhead:
		return hip
	return overhead_light_origin(_lighting_scale(&"lantern_lift"))


func overhead_light_origin(lift_scale := 1.) -> Vector3:
	# Keep the direct source and the warm emitter in mist at the same rendered pose.
	return overhead_light_origin_at(level.presentation.player_position(), lift_scale)

func overhead_light_origin_at(feet: Vector3, lift_scale := 1.) -> Vector3:
	var height := LANTERN_REST_HEIGHT_M + LANTERN_OVERHEAD_LIFT_M * lift_scale
	if not _flat_lab and level.geometry != null:
		height = level.geometry.overhead_light_height(feet, height)
	return feet + Vector3.UP * height

func _position_lantern_light(origin: Vector3) -> void:
	if _player_light == null:
		return
	_player_light.top_level = true
	_player_light.light_cull_mask = 1
	_player_light.global_position = origin

func sync_lantern_emitter(point:Vector3)->void:
	if level != null and level.biome_controller != null:
		return
	if is_instance_valid(_kai_skin) and _kai_skin.visible:
		_sync_kai_lantern_glass()
		_apply_lantern_emitter(_lantern_emitter_point())
	else:
		_apply_lantern_emitter(point)

func _apply_lantern_emitter(point: Vector3) -> void:
	if not point.is_finite():return
	var origin := _lantern_light_origin(point)
	_position_lantern_light(origin)
	if mist!=null and mist.visible:mist.set_warm_emitter(origin)
	_publish_point_cutoff()

func air_field()->Dictionary:
	var result:Dictionary=air_light.field()
	if not shadowed_scatter:result.valid=false
	return result

func _path_air_source() -> PackedFloat32Array:
	if not forest_active() or atmosphere_review != "combined":
		return PackedFloat32Array()
	if is_instance_valid(path_lamppost.fixture) and path_lamppost.fixture.visible:
		return path_lamppost.air_parameters(_lighting_scale(&"forest_path_air"))
	var beam := path_beam_state
	beam.w *= _lighting_scale(&"forest_path_air_beam")
	return forest_path_light.air_parameters(_lighting_scale(&"forest_path_air"), beam)

func _mist_state(ready:bool,error:String)->void:
	if mist==null or not mist.visible or _mist_sample.is_empty():return
	# Called late, AFTER configure invalidates a resized field in this same frame.
	var env:Environment=level.get_node("WorldEnvironment").environment
	env.fog_density=0. if ready and error.is_empty() else float(_mist_sample.fog_opacity)
	_forest_expected.fog_density=env.fog_density

func _setup_basin_boulders() -> void:
	if level.basin_boulder_placements.is_empty():
		return
	var shared_atlas: Texture2D
	var occupied: Array[AABB] = []
	if is_instance_valid(playable_boulder):
		shared_atlas = playable_boulder.material.get_shader_parameter("source_atlas")
		occupied.append(playable_boulder.placement_bounds().grow(.35))
	var prepared: Array[PlayableBoulder] = []
	for placement: Vector4 in level.basin_boulder_placements:
		var rock := PlayableBoulder.new()
		prepared.append(rock)
		if not placement.is_finite() or placement.w != floorf(placement.w) \
				or not rock.configure(level, plants, Vector2(placement.x, placement.y), placement.z,
					level.playable_boulder_layout_sha, int(placement.w), shared_atlas) \
				or not rock.seats_on_level_ground():
			break
		var bounds := rock.placement_bounds().grow(.35)
		if occupied.any(func(other: AABB) -> bool: return bounds.intersects(other)):
			break
		if shared_atlas == null:
			shared_atlas = rock.material.get_shader_parameter("source_atlas")
		occupied.append(bounds)
		basin_boulders.append(rock)
	if basin_boulders.size() != level.basin_boulder_placements.size():
		basin_boulders.clear()
		for rock in prepared:
			rock.free()
		return
	for i in basin_boulders.size():
		var rock := basin_boulders[i]
		rock.name = "BasinBoulders" if i == 0 else "BasinBoulder%d" % (i + 1)
		level.add_child(rock)

func _scene_light_materials() -> Array:
	var result:Array=level.look.materials.values()
	result.append_array(level.look._direct_actor_materials)
	if _flat_lab:
		return result
	if plants!=null:result.append_array(plants.materials)
	for chunk:Dictionary in level.geometry._cutaway_chunks:result.append_array(chunk.materials)
	if forest_path_light.material != null:
		result.append(forest_path_light.material)
	if path_lamppost.material != null:
		result.append(path_lamppost.material)
	if distant_terrain.visible():
		result.append(distant_terrain.material)
	if distant_terrain.vista_visible():
		result.append(distant_terrain.vista_material)
	if is_instance_valid(playable_terrace) and playable_terrace.active:
		result.append(playable_terrace.material)
	if is_instance_valid(playable_boulder) and playable_boulder.active:
		result.append(playable_boulder.material)
	for rock in basin_boulders:
		if is_instance_valid(rock) and rock.active:
			result.append(rock.material)
	if is_instance_valid(forest_moss) and forest_moss.visible:
		result.append(forest_moss.material)
	if is_instance_valid(forest_understory) and forest_understory.visible:
		result.append_array(forest_understory.materials)
	if is_instance_valid(forest_wall_vines) and forest_wall_vines.visible:
		result.append_array(forest_wall_vines.materials)
	return result

func far_terrain_shading_materials() -> Array:
	var result := _scene_light_materials()
	if not _flat_lab and is_instance_valid(level.grove):
		result.append_array(level.grove.visible_shading_materials())
	return result

func _mist_materials()->Array:
	var result := _scene_light_materials()
	if not _flat_lab:
		result.append_array(level.geometry.shell_meshes.materials)
	if not _flat_lab and grove_mist_enabled and level.grove != null:
		var tree_weight := PHASE_FINISH.phase_weight(hour)
		if _biome_profile != null:
			var authored := DayNight.sample_curve(_biome_profile.grove_mist_by_hour, hour / 24., tree_weight)
			tree_weight = lerpf(tree_weight, clampf(authored, tree_weight, 1.), _lighting_scale(&"grove_mist_coherence"))
		result.append_array(level.grove.mist_receivers(tree_weight))
	return result

func set_grove_mist(enabled: bool) -> void:
	grove_mist_enabled = enabled
	if _grove_mist_toggle != null:
		_grove_mist_toggle.set_pressed_no_signal(enabled)

func set_forest_spruce_visible(enabled: bool) -> void:
	var grove = level.grove
	if grove == null or not grove.spruce_available():
		return
	var collider := level.player.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collider == null:
		collider = level.player.get_node_or_null("BodyCollision") as CollisionShape3D
	var capsule := collider.shape as CapsuleShape3D if collider != null else null
	if capsule != null and grove.set_spruce_visible(enabled, level.player.global_position, capsule):
		if enabled:
			level.look.refresh_grove_lighting()
			grove.update_focus(level.get_node("Camera3D"), level.player.global_position, level.view_mode == "gameplay")
	if _spruce_toggle != null:
		_spruce_toggle.set_pressed_no_signal(grove.spruce_visible())
	_sync_forest_night_lights()

func refresh_exterior_ground() -> void:
	if is_instance_valid(exterior_ground):
		exterior_ground.visible = exterior_ground_enabled and source_terrain_active and forest_active() \
			and atmosphere_review == "combined" and not _balanced_preview
		var weight := 0.
		if exterior_ground.visible and _biome_profile != null:
			weight = DayNight.sample_curve(_biome_profile.exterior_tread_contact_by_hour, hour / 24., 0.)
		exterior_ground.set_tread_contact_weight(weight)

func set_source_terrain(enabled: bool) -> bool:
	if not private_primary:
		return false
	if enabled and _source_terrain_tiles == null:
		const SOURCE_ATLAS = preload("res://scripts/world_map_source_terrain.gd")
		if _biome_profile == null:
			_source_terrain_tiles = SOURCE_ATLAS.load_tiles()
		else:
			_source_terrain_tiles = SOURCE_ATLAS.load_tiles(_biome_profile.source_grass_atlas_tiles,
				_biome_profile.source_ground_atlas_tiles, _biome_profile.source_path_atlas_mix)
	enabled = enabled and _source_terrain_tiles != null
	source_terrain_active = enabled
	_sync_source_path_edge_filter()
	if is_instance_valid(cliff_relief):
		cliff_relief.material.set_shader_parameter("source_terrain_tiles", _source_terrain_tiles if enabled else null)
	if is_instance_valid(exterior_ground):
		exterior_ground.material.set_shader_parameter("source_terrain_tiles", _source_terrain_tiles if enabled else null)
	var grass_side: Texture2D = _source_terrain_tiles.get_meta(&"grass_side_clamped", null) if enabled else null
	var alternate_side: Texture2D = _source_terrain_tiles.get_meta(&"alternate_grass_side", null) if enabled else null
	var bound: Dictionary[ShaderMaterial, bool] = {}
	for item: Array in level.look.terrain_materials:
		var material: ShaderMaterial = item[3]
		if bound.has(material):
			continue
		bound[material] = true
		material.set_shader_parameter("use_source_terrain", enabled)
		material.set_shader_parameter("source_terrain_tiles", _source_terrain_tiles if enabled else null)
		if material.get_shader_parameter("ground_grade") == 1:
			material.set_shader_parameter("source_grass_side", grass_side)
			material.set_shader_parameter("use_clamped_grass_side", grass_side != null)
			material.set_shader_parameter("source_alternate_grass_side", alternate_side)
	_sync_source_grass_atlas_blend()
	_sync_source_ground_atlas_blend()
	level.geometry.reset_cutaway_materials()
	level.geometry.update_cutaway(level.player.position, level.get_node("Camera3D").position, level.view_mode == "gameplay")
	if _source_terrain_toggle != null:
		_source_terrain_toggle.set_pressed_no_signal(enabled)
	var stone_detail: HSlider = _lighting_sliders.get(&"stone_detail_softness")
	if stone_detail != null:
		stone_detail.editable = _stone_detail_editable()
	var stone_stability: HSlider = _lighting_sliders.get(&"stone_texture_stability")
	if stone_stability != null:
		stone_stability.editable = _stone_texture_stability_available()
	_sync_stone_texture_filter()
	var grass_atlas_blend: HSlider = _lighting_sliders.get(&"source_grass_atlas_blend")
	if grass_atlas_blend != null:
		grass_atlas_blend.editable = _source_grass_atlas_blend_available()
	var grass_top_match: HSlider = _lighting_sliders.get(&"source_grass_top_match")
	if grass_top_match != null:
		grass_top_match.editable = _source_grass_top_match_available()
	var grass_root_match: HSlider = _lighting_sliders.get(&"source_grass_root_match")
	if grass_root_match != null:
		grass_root_match.editable = _source_grass_root_match_available()
	var blades: HSlider = _lighting_sliders.get(&"grass_blade_color")
	if blades != null:
		blades.editable = _grass_blade_available()
	for entry: Array in [[&"source_path_atlas_blend", &"alternate_path"], [&"source_stone_atlas_blend", &"alternate_stone"]]:
		var slider: HSlider = _lighting_sliders.get(entry[0])
		if slider != null:
			slider.editable = _source_ground_atlas_blend_available(entry[1])
	var path_edge_filter: HSlider = _lighting_sliders.get(&"source_path_edge_filter")
	if path_edge_filter != null:
		path_edge_filter.editable = _source_path_edge_filter_available() and not _balanced_preview
	var stone_sky: HSlider = _lighting_sliders.get(&"stone_day_sky")
	if stone_sky != null:
		stone_sky.editable = _stone_day_sky_editable()
	_sync_distant_terrain()
	_sync_turf_sun_chroma()
	_sync_turf_sun_controls()
	var path_sun: HSlider = _lighting_sliders.get(&"path_sun_response")
	if path_sun != null:
		path_sun.editable = _path_sun_response_available()
	var path_core: HSlider = _lighting_sliders.get(&"path_sun_core")
	if path_core != null:
		path_core.editable = _path_sun_core_available()
	var grass_terrace: HSlider = _lighting_sliders.get(&"grass_terrace_shadow_fill")
	if grass_terrace != null:
		grass_terrace.editable = _grass_terrace_shadow_available()
	_refresh_terrain_shadow_sliders()
	var stone_top: HSlider = _lighting_sliders.get(&"stone_top_shadow_fill")
	if stone_top != null:
		stone_top.editable = _stone_top_shadow_fill_available()
	var stone_foot: HSlider = _lighting_sliders.get(&"stone_foot_fill")
	if stone_foot != null:
		stone_foot.editable = _stone_foot_fill_available()
	_sync_shadow_diffuse()
	return enabled

func forest_active()->bool:
	return private_primary and level!=null and level.look.stage==2 and level.view_mode=="gameplay" and atmosphere_review!="previous" and forest.available()

func set_atmosphere_review(mode:String)->void:
	if not mode in ["previous","haze","lighting","combined"]:return
	_restore_day();atmosphere_review=mode;_forest_expected.clear();apply_time()
	_sync_moon_sky_tint_slider()
	_sync_shadow_diffuse()
	_refresh_terrain_shadow_sliders()
	var mist_transfer: HSlider = _lighting_sliders.get(&"mist_front_transfer")
	if mist_transfer != null:
		mist_transfer.editable = _mist_front_transfer_available()
	if mode!="previous" and level!=null and level.terrain_sky.enabled:level.terrain_sky.set_enabled(false)
	if level!=null:level.look._refresh_ground_bounce()

func set_full_direct_shadows(value:bool)->void:
	full_direct_shadows=value
	_refresh_direct_shadow_opacity()

func _refresh_direct_shadow_opacity() -> void:
	if _time_applied and forest_active() and atmosphere_review in ["lighting", "combined"]:
		_apply_direct_shadow_opacity(level.get_node("Sun"))

func _lighting_scale_default(effect: StringName) -> float:
	if effect == &"turf_shade_key":
		if level != null and level.biome_controller != null:
			return level.biome_controller.turf_shade_default()
		if _biome_profile != null and is_finite(_biome_profile.turf_shade_key):
			return clampf(_biome_profile.turf_shade_key, 0., 1.)
		return 0.
	if effect == &"display_edge_strength":
		if not _flat_lab and level != null and level.biome_controller != null:
			return level.biome_controller.display_edge_default()
		return _biome_profile.display_edge_strength if _biome_profile != null else 0.
	if effect == &"twilight_ground_ambient" and _biome_profile != null:
		return _biome_profile.twilight_ground_shade_strength
	if effect == &"alternate_local_mist":
		return .42
	if effect == &"ground_haze":
		return .65
	if effect == &"daylight_shadow_luminance":
		return .70
	if effect == &"kai_ground_bounce":
		return 1.35
	if effect == &"night_bloom_prefilter":
		return .25
	if effect in [&"actor_view_fill_chroma", &"actor_twilight_view_fill"]:
		return .60
	if effect == &"bloom_local_response":
		return DEFAULT_BLOOM_LOCAL_RESPONSE
	if effect == &"world_outline_width":
		return 1.
	if effect == &"stone_dusk_sky_chroma":
		return .5
	if effect == &"world_outline_strength":
		return 0.
	if effect == &"dawn_sky_transition":
		return .35
	if effect == &"twilight_sky_chroma":
		return .5
	if effect in [&"grass_night_albedo", &"twilight_grass_albedo"]:
		return .55
	if effect == &"dawn_mist_source":
		return .65
	if effect == &"night_stone_fill_balance":
		return .48
	if effect == &"night_stone_top_cool":
		return .12
	if effect == &"sculk_surface":
		return _biome_profile.sculk_surface_strength if _biome_profile != null else 0.
	if effect in [&"forest_path_placement", &"forest_path_air_beam", &"night_depth_scatter"]:
		return 0.
	if effect == &"forest_daylight_accents":
		return .65
	if effect == &"daylight_haze":
		return .65
	if effect == &"daylight_bloom_diffusion":
		return .66
	if effect == &"sun_opening":
		return .75
	if effect == &"twilight_shadow_color":
		return .65
	if effect == &"cool_shadow_detail":
		return 0.
	if effect in [&"stone_diffuse_contrast", &"stone_detail_softness", &"bloom_diffusion"]:
		return 0.
	if effect == &"projected_sun_position":
		return 1.
	if effect == &"projected_sun_softness":
		return .40
	if effect == &"projected_sun_openings":
		return .60
	if effect == &"daylight_bounce":
		return .75
	if effect in [&"forest_path_light", &"forest_near_scatter", &"grass_shade_color", &"stone_twilight_color"]:
		return .7
	if effect in [&"humid_light", &"humid_depth", &"diffuse_openings", &"local_mist", &"regional_sky", &"night_spatial_sky"]:
		return 0.
	if effect == &"cliff_mist":
		return .22
	if effect == &"night_cliff_mist":
		return .75
	if effect == &"sunlit_mist":
		return .33
	if effect == &"foot_contact":
		return .45
	if effect in [&"player_bounce", &"player_canopy_color"]:
		return .5
	if effect == &"player_sun_shoulder":
		return .2
	if effect == &"canopy_sky_color":
		return .85
	if effect == &"canopy_edge_return":
		return .16
	if effect == &"stone_day_sky":
		return .3
	if effect == &"daylight_shadow_grade":
		return .5
	if effect == &"daylight_green_grade":
		return .65
	if effect == &"stone_day_face_fill":
		return .55
	if effect == &"stone_shade_fill":
		return .30
	if effect == &"stone_shade_reach":
		return .50
	if effect in [&"stone_wall_return", &"sheltered_stone_return"]:
		return .50
	if effect == &"local_diffuse_return":
		return .35
	if effect == &"basin_diffuse_return":
		return .45
	if effect == &"morning_depth_optical":
		return .35
	if effect == &"projected_sun":
		return .40
	if effect == &"night_path_chroma":
		return .75
	if effect == &"source_path_chroma":
		return .45
	if effect == &"grass_root_tone":
		return .85
	if effect == &"day_grass_shadow_compactness" and _biome_profile != null:
		return _biome_profile.day_grass_shadow_compactness
	if effect == &"forest_path_beam":
		return .65
	if effect in [&"night_mist_light", &"forest_path_air"]:
		return .5
	if effect == &"shadow_softness":
		return DAYLIGHT_SHADOW_SOFTNESS
	if effect == &"tree_shade":
		return .85
	if effect == &"spruce_sky":
		return .5
	if effect == &"tree_wind":
		return CrownWind.DEFAULT_STRENGTH
	return 1.

func _lighting_scale(effect: StringName) -> float:
	var default := _lighting_scale_default(effect)
	if _balanced_preview:
		return BALANCED_ATMOSPHERE.get(effect, default)
	return _lighting_mix.get(effect, default)

func set_balanced_atmosphere_preview(enabled: bool) -> void:
	if _balanced_preview == enabled:
		return
	_balanced_preview = enabled
	_refresh_lighting_mix()

func balanced_shadow_weight() -> float:
	if not _balanced_preview or atmosphere_review not in ["lighting", "combined"] or not forest_active():
		return 0.
	# Keep the approved Noon and night filtering. This is a Godot look blend.
	return PHASE_FINISH.phase_weight(hour) * _balanced_daylight_weight()

func _mist_rear_chroma_available() -> bool:
	return not _flat_lab and _biome_profile != null and is_finite(_biome_profile.mist_rear_chroma) \
		and _biome_profile.mist_rear_chroma > 0. and RenderingServer.get_current_rendering_method() == &"mobile"

func _mist_rear_ambient_available() -> bool:
	return not _flat_lab and _biome_profile != null and _biome_profile.mist_rear_ambient_by_hour != null \
		and level.mist_rear_ambient_region.w > level.mist_rear_ambient_region.z \
		and RenderingServer.get_current_rendering_method() == &"mobile"

func _balanced_daylight_weight() -> float:
	return smoothstep(5.5, 7., hour) * (1. - smoothstep(16.5, 19.5, hour))

func _daylight_color_balance_weight() -> float:
	if _balanced_preview or atmosphere_review != "combined" or not forest_active():
		return 0.
	return _lighting_scale(&"daylight_balance") * PHASE_FINISH.phase_weight(hour) * _balanced_daylight_weight()

func shadow_softness_mix_scale() -> float:
	if _balanced_preview or not forest_active() or atmosphere_review not in ["lighting", "combined"]:
		return 1.
	var weight := PHASE_FINISH.phase_weight(hour) * _balanced_daylight_weight()
	var softness := _lighting_scale(&"shadow_softness")
	var clear_scale := lerpf(1., softness, weight)
	if _biome_profile != null:
		clear_scale *= _biome_profile.shadow_edge_blur_hour_scale(hour, softness / DAYLIGHT_SHADOW_SOFTNESS)
	return _weather.shadow_blur(_weather_profile, clear_scale, hour, _lighting_scale(&"overcast_shadow_softness"))

func sunlight_pockets_weight() -> float:
	if not forest_active() or atmosphere_review not in ["lighting", "combined"]:
		return 0.
	return .65 * _lighting_scale(&"sun_pockets") * PHASE_FINISH.phase_weight(hour) * _balanced_daylight_weight()

func refresh_daylight_shading() -> void:
	if _point_kernel_owner == null or _point_kernel_owner.get_ref() != self:
		return
	var phase := 0.0
	var noon_projection := 0.0
	if forest_active() and atmosphere_review in ["lighting", "combined"] and level.look.direct_clouds_active():
		phase = PHASE_FINISH.phase_weight(hour) * _balanced_daylight_weight()
		if not _flat_lab:
			# Calibrated in the WorldMap 12:00 A/B against the captured Forest light pattern.
			noon_projection = .32 * _lighting_scale(&"noon_projected_sun") * _noon_lighting_weight()
	projected_sun.set_weight(_lighting_scale(&"projected_sun") * (phase + noon_projection))
	var weather_mip_bias := 0.
	if phase > 0. and not _flat_lab and not _balanced_preview and _weather_profile != null:
		weather_mip_bias = _weather_profile.projected_sun_mip_bias * _weather.weight \
			* _day_grass_shadow_weight() * _lighting_scale(&"overcast_shadow_softness")
	projected_sun.set_weather_mip_bias(weather_mip_bias)
	var shift := Vector2.ZERO if _flat_lab else level.projected_sun_shift as Vector2
	projected_sun.set_shift(shift * _lighting_scale(&"projected_sun_position"))
	var region_available := _projected_region_available()
	if region_available and phase > 0.:
		var local_strength := _lighting_scale(&"projected_sun_region_alignment") * phase
		projected_sun.set_local_alignment(level.projected_sun_local_region, level.projected_sun_local_shift * local_strength)
	else:
		projected_sun.set_local_alignment(Vector4.ZERO, Vector2.ZERO)
	projected_sun.set_softness(0. if _balanced_preview else _lighting_scale(&"projected_sun_softness"))
	var opening_phase := phase * (1. - smoothstep(16.5, 18.5, hour))
	var opening_response := 0.
	if opening_phase > 0. and _biome_profile != null:
		opening_response = DayNight.sample_curve(_biome_profile.projected_opening_recovery_by_hour, hour / 24., 0.)
		opening_response *= 1. - _weather.weight
	projected_sun.set_opening_recovery(0. if _balanced_preview or _flat_lab else
		_lighting_scale(&"projected_sun_openings") * opening_phase, opening_response)
	var path_recovery_available := _projected_path_recovery_available()
	if path_recovery_available and phase > 0. and atmosphere_review == "combined":
		var amount := DayNight.sample_curve(_biome_profile.projected_path_recovery_by_hour, hour / 24., 0.)
		var weather_scale := lerpf(1., _biome_profile.projected_path_recovery_overcast_scale, _weather.weight)
		projected_sun.set_path_recovery(level.projected_path_recovery_region,
			amount * weather_scale * _lighting_scale(&"projected_path_recovery"))
	else:
		projected_sun.set_path_recovery(Vector4.ZERO, 0.)
	var gain := .64 * _lighting_scale(&"sun_opening") * phase if not _balanced_preview else 0.
	var patch_contrast := 0.
	if gain > 0. and atmosphere_review == "combined" and _biome_profile != null:
		var weather_scale := lerpf(1., _biome_profile.projected_sun_patch_overcast_scale, _weather.weight)
		patch_contrast = _biome_profile.projected_sun_patch_contrast * weather_scale * clampf(gain / (.64 * .75), 0., 1.)
	var patch_direction: Vector3 = level.get_node("Sun").global_basis.z if patch_contrast > 0. else Vector3.ZERO
	projected_sun.set_contrast(patch_direction, patch_contrast)
	if gain != _opening_gain:
		_opening_gain = gain
		RenderingServer.global_shader_parameter_set("gaf_sun_opening_gain", gain)
	for id: StringName in [&"projected_sun", &"noon_projected_sun", &"projected_sun_openings"]:
		var slider: HSlider = _lighting_sliders.get(id)
		if slider != null:
			slider.editable = not _balanced_preview and projected_sun.available()
	var placement: HSlider = _lighting_sliders.get(&"projected_sun_position")
	if placement != null:
		placement.editable = _projected_placement_available()
	var alignment: HSlider = _lighting_sliders.get(&"projected_sun_region_alignment")
	if alignment != null:
		alignment.editable = region_available
	var path_recovery: HSlider = _lighting_sliders.get(&"projected_path_recovery")
	if path_recovery != null:
		path_recovery.editable = path_recovery_available
	var softness: HSlider = _lighting_sliders.get(&"projected_sun_softness")
	if softness != null:
		softness.editable = not _balanced_preview and projected_sun.softness_available()

func _projected_placement_available() -> bool:
	return not _balanced_preview and projected_sun.available() and level != null \
		and level.projected_sun_shift.is_finite() and level.projected_sun_shift != Vector2.ZERO

func _projected_path_recovery_available() -> bool:
	return not _balanced_preview and not _flat_lab and level != null and projected_sun.available() \
		and _biome_profile != null and _biome_profile.projected_path_recovery_by_hour != null \
		and projected_sun.valid_local_region(level.projected_path_recovery_region)

func _projected_region_available() -> bool:
	return not _balanced_preview and not _flat_lab and level != null and projected_sun.available() \
		and projected_sun.valid_local_alignment(level.projected_sun_local_region, level.projected_sun_local_shift)

func local_exposure_mix_scale() -> float:
	if forest_active() and atmosphere_review in ["haze", "combined"]:
		var scale := _lighting_scale(&"exposure")
		return lerpf(1., scale, PHASE_FINISH.phase_weight(hour)) if _balanced_preview else scale
	return 1.

func daylight_bloom_diffusion_weight() -> float:
	if _balanced_preview or not forest_active() or atmosphere_review != "combined":
		return 0.
	var morning := smoothstep(5.5, 7., hour) * (1. - smoothstep(7., 12., hour))
	var afternoon := smoothstep(12., 16.5, hour) * (1. - smoothstep(16.5, 19., hour))
	return _lighting_scale(&"daylight_bloom_diffusion") * (morning + afternoon)

func local_exposure_shadow_lift() -> float:
	if _balanced_preview:
		return 1.
	var daylight := smoothstep(5.5, 7., hour) * (1. - smoothstep(16.5, 19., hour))
	var detail := _lighting_scale(&"twilight_shadow_lift")
	var lift := lerpf(1., _lighting_scale(&"daylight_shadow_lift"), daylight)
	lift *= lerpf(1., .94, twilight_finish_weight() * detail)
	if _biome_profile != null and atmosphere_review == "combined" and is_finite(_biome_profile.night_shadow_lift_trim):
		lift *= 1. - clampf(_biome_profile.night_shadow_lift_trim, 0., .1) * moonlight_weight(hour) * detail
	return lift

func bounded_exposure_strength() -> float:
	return LOCAL_EXPOSURE_STRENGTH * local_exposure_mix_scale()

func reference_finish_mix_scale() -> float:
	var base := _lighting_scale(&"grade")
	if _balanced_preview:
		return lerpf(base, BALANCED_DAY_REFERENCE_FINISH, _balanced_daylight_weight())
	return base * lerpf(1., .77, _daylight_color_balance_weight())

func player_sky_fill_mix_scale() -> float:
	if forest_spatial_sky_context():
		return lerpf(1., _lighting_scale(&"player_sky"), PHASE_FINISH.phase_weight(hour))
	return 1.

func player_sun_shoulder_weight() -> float:
	if _balanced_preview or not forest_spatial_sky_context() or not level.look.player_material.available():
		return 0.
	var daylight := _lighting_scale(&"player_sun_shoulder") * PHASE_FINISH.phase_weight(hour) * _balanced_daylight_weight()
	if not _actor_sunset_sun_shoulder_available():
		return daylight
	var amount := DayNight.sample_curve(_biome_profile.actor_sunset_sun_shoulder_by_hour, hour / 24., 0.)
	return maxf(daylight, clampf(amount, 0., .6) * _lighting_scale(&"actor_sunset_sun_shoulder"))

func _actor_sunset_sun_shoulder_available() -> bool:
	return not _balanced_preview and atmosphere_review == "combined" and forest_spatial_sky_context() \
		and _biome_profile != null and _biome_profile.actor_sunset_sun_shoulder_by_hour != null \
		and level.look.player_material.available() and RenderingServer.get_current_rendering_method() == &"mobile"

func canopy_cue_day_tone_weight() -> float:
	if _balanced_preview or atmosphere_review != "combined" or not forest_active():
		return 0.
	return _lighting_scale(&"canopy_cue_day_tone") * PHASE_FINISH.phase_weight(hour) * _balanced_daylight_weight()

func canopy_cue_response() -> Vector2:
	if _balanced_preview or atmosphere_review != "combined":
		return Vector2.ONE
	if level.biome_controller != null:
		return level.biome_controller.tree_cue_response(hour)
	if _biome_profile == null or _biome_profile.canopy_cue_lift_by_hour == null:
		return Vector2.ONE
	return _biome_profile.canopy_response(hour, _lighting_scale(&"canopy_cue_lift"))


func canopy_cue_tint() -> Vector3:
	if _biome_profile == null or _balanced_preview or atmosphere_review != "combined":
		return Vector3.ONE
	var tint := _biome_profile.canopy_tint(hour, _lighting_scale(&"canopy_cue_tint"))
	var gain := _biome_profile.canopy_day_gain
	if level.biome_controller != null:
		gain = level.biome_controller.tree_day_gain()
	if gain == Vector3.ONE or not gain.is_finite() or not is_finite(hour):
		return tint
	var amount := _canopy_day_window() * _lighting_scale(&"canopy_day_gain")
	return tint * Vector3.ONE.lerp(gain.clampf(0., 4.), clampf(amount, 0., 1.))

func _canopy_transition_mix() -> float:
	if _biome_profile == null or not is_finite(_biome_profile.canopy_cue_transition):
		return 0.
	return clampf(_biome_profile.canopy_cue_transition, 0., 1.)

func canopy_cue_transition_weight() -> float:
	if _balanced_preview or atmosphere_review != "combined":
		return 0.
	return _canopy_transition_mix() * _lighting_scale(&"canopy_cue_transition")

func _trunk_reveal_mix() -> float:
	if _biome_profile == null or not is_finite(_biome_profile.trunk_reveal):
		return 0.
	return clampf(_biome_profile.trunk_reveal, 0., 1.)

func trunk_reveal_weight() -> float:
	if _balanced_preview or atmosphere_review != "combined":
		return 0.
	return _trunk_reveal_mix() * _lighting_scale(&"trunk_reveal")

func cue_leaf_fill_weight() -> float:
	if _biome_profile == null or _balanced_preview or atmosphere_review != "combined":
		return 0.
	var amount := _biome_profile.cue_leaf_fill
	return clampf(amount, 0., 1.) * _lighting_scale(&"cue_leaf_fill") if is_finite(amount) else 0.

func _cue_control_available(effect: StringName) -> bool:
	if not level.canopy_player_cue.available(level):
		return false
	if effect == &"cue_leaf_fill":
		return _biome_profile != null and is_finite(_biome_profile.cue_leaf_fill) and _biome_profile.cue_leaf_fill > 0.
	if effect == &"trunk_reveal":
		return _trunk_reveal_mix() > 0.
	if effect == &"canopy_cue_transition":
		return _canopy_transition_mix() > 0.
	if effect == &"canopy_day_gain":
		return _biome_profile != null and _biome_profile.canopy_day_gain != Vector3.ONE
	if effect == &"canopy_cue_lift":
		return _biome_profile != null and _biome_profile.canopy_cue_lift_by_hour != null \
			and _biome_profile.canopy_cue_lift_by_hour.point_count > 0 and _biome_profile.canopy_cue_response != Vector2.ONE
	if effect == &"canopy_cue_tint":
		return _biome_profile != null and _biome_profile.canopy_cue_tint_by_hour != null \
			and _biome_profile.canopy_cue_tint_by_hour.point_count > 0 and _biome_profile.canopy_cue_tint != Vector3.ONE
	return effect != &"canopy_cue_shape" or _has_canopy_cue_shape()

func canopy_cue_opacity_scale(zoom: float) -> float:
	if _biome_profile == null or _biome_profile.daylight_canopy_cue_opacity >= 1.:
		return 1.
	var fade: Vector2 = _biome_profile.canopy_cue_zoom_fade
	var near_weight := 1. - smoothstep(fade.x, maxf(fade.x + .01, fade.y), zoom)
	var amount := near_weight * _canopy_cue_daylight_mix() * _lighting_scale(&"canopy_cue_softness")
	return lerpf(1., _biome_profile.daylight_canopy_cue_opacity, amount)

func canopy_cue_clarity_weight() -> float:
	return _lighting_scale(&"canopy_cue_clarity") * _canopy_cue_daylight_mix()

func _has_canopy_cue_shape() -> bool:
	if _biome_profile == null:
		return false
	for curve: Curve in [_biome_profile.canopy_cue_shape_by_hour, _biome_profile.canopy_cue_night_by_hour]:
		if curve != null and curve.point_count > 0:
			return true
	return false

func canopy_cue_shape_weight(night := false) -> float:
	if _biome_profile == null or _balanced_preview or atmosphere_review != "combined":
		return 0.
	var curve := _biome_profile.canopy_cue_night_by_hour if night else _biome_profile.canopy_cue_shape_by_hour
	if curve == null or curve.point_count == 0:
		return 0.
	var shape := DayNight.sample_curve(curve, hour / 24., 0.)
	return clampf(shape, 0., 1.) * _lighting_scale(&"canopy_cue_shape") if is_finite(shape) else 0.

func _canopy_cue_daylight_mix() -> float:
	if _balanced_preview or atmosphere_review != "combined" or not forest_active():
		return 0.
	return _canopy_day_window()

func _canopy_day_window() -> float:
	var time := fposmod(hour, 24.)
	var daylight := smoothstep(5.5, 7., time) * (1. - smoothstep(16.5, 18.5, time))
	return PHASE_FINISH.phase_weight(time) * daylight

func player_sun_specular_weight() -> float:
	if _balanced_preview or atmosphere_review != "combined" or not forest_spatial_sky_context() or not level.look.player_effects_available():
		return 0.
	return _lighting_scale(&"player_sun_specular") * PHASE_FINISH.phase_weight(hour) * _balanced_daylight_weight()

func pre_twilight_receiver_weight() -> float:
	if _balanced_preview or atmosphere_review != "combined" or not forest_spatial_sky_context() \
			or not captured_sky_response or not sky_response.available() or phase_air.evening_anchors.is_empty() \
			or level.view_mode != "gameplay":
		return 0.0
	var phase := smoothstep(17.0, 18.25, hour) * (1.0 - smoothstep(18.5, 19.5, hour))
	return phase * _lighting_scale(&"pre_twilight_receiver")

func actor_view_fill_chroma_weight() -> float:
	if _balanced_preview or atmosphere_review != "combined" or not forest_spatial_sky_context() \
			or not level.look.player_effects_available():
		return 0.
	var distance_from_noon := (hour - 12.) * .5
	var phase := 1. - exp(-distance_from_noon * distance_from_noon)
	return phase * _lighting_scale(&"actor_view_fill_chroma")

func player_canopy_color_weight() -> float:
	if _balanced_preview or atmosphere_review != "combined" or not forest_spatial_sky_context():
		return 0.
	return _lighting_scale(&"player_canopy_color") * PHASE_FINISH.phase_weight(hour) * _balanced_daylight_weight()

func actor_shade_sky_weight(control: StringName = &"actor_shade_sky") -> float:
	if _balanced_preview or atmosphere_review != "combined" or not forest_spatial_sky_context() or _biome_profile == null:
		return 0.
	var gain := DayNight.sample_curve(_biome_profile.actor_shade_sky_by_hour, hour / 24., 0.)
	return clampf(gain, 0., 1.) * _lighting_scale(control)

func survivor_lamp_wrap_weight() -> float:
	if _balanced_preview or atmosphere_review != "combined" or _biome_profile == null or level.view_mode != "gameplay":
		return 0.
	var gain: float = _biome_profile.survivor_lamp_wrap
	return clampf(gain, 0., 1.) * _lighting_scale(&"survivor_lamp_wrap") if is_finite(gain) else 0.

func actor_return_sky_weight() -> float:
	if _balanced_preview or atmosphere_review != "combined" or _biome_profile == null or level.view_mode != "gameplay":
		return 0.
	return clampf(_biome_profile.actor_return_sky_mix, 0., 1.) * moonlight_weight(hour) * _lighting_scale(&"actor_return_sky")

func kai_gear_lamp_weight() -> float:
	if _balanced_preview or atmosphere_review != "combined" or _biome_profile == null or level.view_mode != "gameplay":
		return 0.
	return _biome_profile.kai_gear_lamp_compression * _lighting_scale(&"kai_gear_lamp")

func kai_view_fill_weight() -> float:
	if _balanced_preview or atmosphere_review != "combined" or _biome_profile == null or level.view_mode != "gameplay":
		return 0.
	var gain := DayNight.sample_curve(_biome_profile.kai_view_fill_by_hour, hour / 24., 0.)
	if _biome_profile.kai_view_fill_by_hour != null and _biome_profile.kai_cloud_fill_by_hour != null and _weather.weight > 0.:
		gain += _weather.weight * DayNight.sample_curve(_biome_profile.kai_cloud_fill_by_hour, hour / 24., 0.)
	return clampf(gain, 0., .12) * _lighting_scale(&"kai_view_fill") if is_finite(gain) else 0.

func _kai_shade_sky_editable() -> bool:
	return RenderingServer.get_current_rendering_method() == "mobile" \
		and RenderingServer.get_rendering_device() != null and level.look.player_material.available() \
		and _biome_profile != null and _biome_profile.actor_shade_sky_by_hour != null

func actor_side_sky_weight() -> float:
	if _balanced_preview or atmosphere_review != "combined" or not forest_spatial_sky_context() or _biome_profile == null:
		return 0.
	var gain := DayNight.sample_curve(_biome_profile.actor_side_sky_by_hour, hour / 24., 0.)
	return clampf(gain, 0., 1.) * _lighting_scale(&"actor_side_sky")

func actor_twilight_view_fill_weight() -> float:
	if _balanced_preview or atmosphere_review != "combined" or not forest_spatial_sky_context() \
			or not level.look.player_effects_available():
		return 0.
	var dusk := smoothstep(18.35, 19., hour) * (1. - smoothstep(20.15, 21.35, hour))
	return dusk * _lighting_scale(&"actor_twilight_view_fill")

func grass_sky_fill_mix_scale() -> float:
	if forest_spatial_sky_context():
		return _lighting_scale(&"grass_sky") * PHASE_FINISH.phase_weight(hour)
	return 0.

func day_grass_ground_tone() -> Vector2:
	if not _grass_ground_tone_editable() or atmosphere_review != "combined":
		return Vector2.ZERO
	var tone := _biome_profile.grass_ground_tone.clamp(Vector2.ZERO, Vector2(1., .5))
	return tone * _lighting_scale(&"day_grass_ground_tone") \
		* PHASE_FINISH.phase_weight(hour) * _balanced_daylight_weight()

func _grass_ground_tone_editable() -> bool:
	return not _balanced_preview and _biome_profile != null and _biome_profile.grass_ground_tone.is_finite() \
		and _biome_profile.grass_ground_tone != Vector2.ZERO \
		and plants != null and plants.grass_light != null and plants.grass_light.active

func grass_sky_height_mix() -> float:
	if not _grass_sky_height_editable() or atmosphere_review != "combined" or not forest_spatial_sky_context():
		return 0.
	return _biome_profile.grass_sky_height * _lighting_scale(&"day_grass_sky_height") \
		* PHASE_FINISH.phase_weight(hour) * _balanced_daylight_weight()

func _grass_sky_height_editable() -> bool:
	return not _balanced_preview and _biome_profile != null and _biome_profile.grass_sky_height > 0. \
		and plants != null and plants.grass_light != null and plants.grass_light.active

func grass_shade_color_mix() -> Vector3:
	if _balanced_preview or atmosphere_review != "combined" or not forest_spatial_sky_context():
		return Vector3.ZERO
	var strength := _lighting_scale(&"grass_shade_color") * PHASE_FINISH.phase_weight(hour) * _balanced_daylight_weight()
	var tint := Vector2(.80, 1.24).lerp(Vector2(.84, 1.14), smoothstep(7., 16.5, hour))
	return Vector3(tint.x, tint.y, strength) if strength > 0. else Vector3.ZERO

func night_stone_blue_softness() -> float:
	if _balanced_preview or atmosphere_review != "combined" or not forest_spatial_sky_context() \
			or not captured_sky_response or not sky_response.available() or not moonlight_enabled:
		return 0.0
	return moonlight_weight(hour) * _lighting_scale(&"night_stone_blue_softness")

func dawn_stone_sky_color() -> float:
	if _balanced_preview or atmosphere_review != "combined" or not forest_spatial_sky_context() \
			or not captured_sky_response or not sky_response.available() or not moonlight_enabled:
		return 0.0
	return _dawn_shadow_weight() * _lighting_scale(&"dawn_stone_sky_color")

func stone_day_face_fill_weight() -> float:
	if not _stone_detail_editable():
		return 0.
	return _lighting_scale(&"stone_day_face_fill") * PHASE_FINISH.phase_weight(hour) * _balanced_daylight_weight()

func stone_day_sky_weight() -> float:
	if atmosphere_review != "combined" or not forest_spatial_sky_context() or not _stone_detail_editable():
		return 0.
	return _lighting_scale(&"stone_day_sky") * PHASE_FINISH.phase_weight(hour) * _balanced_daylight_weight()

func stone_wall_sky_weight() -> float:
	if (atmosphere_review != "combined" or not forest_spatial_sky_context() or not _stone_day_sky_editable()
			or level.look.terrain_review != "combined" or _biome_profile == null):
		return 0.
	var gain := DayNight.sample_curve(_biome_profile.stone_wall_sky_by_hour, hour / 24., 0.)
	return clampf(gain, 0., 1.) * _lighting_scale(&"stone_wall_sky")

func stone_wall_sky_balance_weight() -> float:
	if (atmosphere_review != "combined" or not _stone_day_sky_editable()
			or level.view_mode != "gameplay" or level.look.terrain_review != "combined" or _biome_profile == null):
		return 0.
	var gain := DayNight.sample_curve(_biome_profile.stone_wall_sky_balance_by_hour, hour / 24., 0.)
	return clampf(gain, 0., 1.) * _lighting_scale(&"stone_wall_sky_balance")

func stone_top_sky_gain() -> Vector2:
	if (_biome_profile == null or _biome_profile.stone_top_sky_by_hour == null
			or atmosphere_review != "combined" or not _stone_day_sky_editable()
			or level.view_mode != "gameplay" or level.look.terrain_review != "combined"):
		return Vector2.ZERO
	var phase := DayNight.sample_curve(_biome_profile.stone_top_sky_by_hour, hour / 24., 0.)
	var strength := clampf(phase, 0., 1.) * _lighting_scale(&"stone_top_sky_color")
	var chroma := _biome_profile.stone_top_sky_chroma_ev
	if strength <= 0. or not chroma.is_finite() or chroma == Vector2.ZERO:
		return Vector2.ZERO
	chroma = chroma.clamp(Vector2(-1., -1.), Vector2.ONE) * strength
	return Vector2(pow(2., chroma.x), pow(2., chroma.y))

func _dawn_shadow_weight() -> float:
	return smoothstep(0.0, 2.5, hour) * (1.0 - smoothstep(2.5, 4.5, hour))

func _publish_dawn_turf_color() -> void:
	if _point_kernel_owner == null or _point_kernel_owner.get_ref() != self:
		return
	var strength := 0.0
	if not _balanced_preview and atmosphere_review == "combined" and forest_spatial_sky_context() \
			and captured_sky_response and sky_response.available() and moonlight_enabled \
			and (_flat_lab or (plants != null and plants.grass_light.active)) and is_instance_valid(_player_light):
		strength = _dawn_shadow_weight() * _lighting_scale(&"dawn_turf_color")
	if strength != _dawn_turf_color:
		_dawn_turf_color = strength
		RenderingServer.global_shader_parameter_set("gaf_dawn_turf_color", strength)

func turf_ambient_color() -> Vector3:
	if _balanced_preview or atmosphere_review != "combined" or not forest_spatial_sky_context() \
			or not captured_sky_response or not sky_response.available() or plants == null or not plants.grass_light.active:
		return Vector3.ONE
	# PIX confirms a shared incident color on paired receivers. These gains are calibrated to the WorldMap palette.
	var twilight := Vector3.ONE.lerp(Vector3(1.4, 1.75, .88), twilight_finish_weight())
	var night := moonlight_weight(hour) if moonlight_enabled else 0.0
	var gain := twilight.lerp(Vector3(.9, 1.7, .88), night)
	var base := Vector3.ONE.lerp(gain, .65 * _lighting_scale(&"turf_ambient_color"))
	# The matched Forest 30/32 receivers shift away from blue in the early dawn
	# transition. These bounded gains are tuned for the WorldMap materials.
	var dawn := smoothstep(0., 2.5, hour) * (1. - smoothstep(2.5, 4.5, hour))
	return base * Vector3.ONE.lerp(Vector3(1.75, .79, .82),
		.8 * dawn * night * _lighting_scale(&"dawn_turf_ambient"))

func twilight_ground_ambient_scale() -> float:
	if not forest_spatial_sky_context() or not captured_sky_response or plants == null or not plants.grass_light.active:
		return 1.0
	# Calibrated on the same three WorldMap views, with fog and direct lights fixed.
	var weight := twilight_finish_weight()
	if weight > 0.0 and hour < 19.5:
		# Adjust the approach to the same peak. Both ends have zero added slope.
		# These are WorldMap review hours, not the original game clock.
		var travel := clampf(inverse_lerp(19.0, 19.5, hour), 0.0, 1.0)
		var shoulder := sin(PI * travel)
		weight = minf(1.0, weight + .38 * shoulder * shoulder * _lighting_scale(&"twilight_ground_transition"))
	return lerpf(1.0, .55, weight * _lighting_scale(&"twilight_ground_ambient"))

func surface_sky_scale() -> float:
	var strength := _lighting_scale(&"surface_sky")
	if level != null and level.biome_controller != null:
		return level.biome_controller.surface_sky_scale(hour, strength)
	if _biome_profile == null or not forest_spatial_sky_context():
		return 1.
	return _biome_profile.surface_sky_scale(hour, _weather.weight, strength)

func grass_root_tone_mix() -> float:
	return _lighting_scale(&"grass_root_tone") * _night_grass_weight()

func _flower_daylight_weight(standalone: BiomeProfile = null) -> float:
	if standalone == null and (_biome_profile == null or _balanced_preview or level.view_mode != "gameplay" or atmosphere_review != "combined"):
		return 0.
	return smoothstep(8., 11., hour) * (1. - smoothstep(14., 17.5, hour))


func flower_open_return_strength(standalone: BiomeProfile = null) -> float:
	var profile := standalone if standalone != null else _biome_profile
	if profile == null or not is_finite(profile.flower_open_return):
		return 0.
	return clampf(profile.flower_open_return, 0., 1.) * _lighting_scale(&"flower_open_return")


func flower_overcast_weight() -> float:
	return smoothstep(.18, .82, _weather.weight)


func flower_shadow_return_strength(standalone: BiomeProfile = null) -> float:
	var profile := standalone if standalone != null else _biome_profile
	var phase := _flower_daylight_weight(standalone)
	if phase <= 0. or not is_finite(profile.flower_shadow_return):
		return 0.
	return phase * clampf(profile.flower_shadow_return, 0., .12) * _lighting_scale(&"flower_shadow_return")


func flower_sun_response(standalone: BiomeProfile = null) -> Vector4:
	var profile := standalone if standalone != null else _biome_profile
	var phase := _flower_daylight_weight(standalone)
	if phase <= 0.:
		return Vector4.ZERO
	var softness := profile.flower_sun_softness
	if not is_finite(softness):
		softness = 0.
	if softness <= 0. and profile.flower_shadow_return <= 0.:
		return Vector4.ZERO
	var sun: DirectionalLight3D = level.get_node("Sun")
	if not sun.is_visible_in_tree() or sun.light_energy <= 0.:
		return Vector4.ZERO
	var ray := sun.global_basis.z.normalized()
	return Vector4(ray.x, ray.y, ray.z, clampf(softness, 0., 1.) * phase)


func grass_night_albedo_mix() -> float:
	if _balanced_preview or atmosphere_review != "combined" or not forest_active():
		return 0.0
	return _blend_grass_albedo(moonlight_weight(hour))

func _blend_grass_albedo(night: float) -> float:
	var night_albedo := _lighting_scale(&"grass_night_albedo") * night
	if twilight_finish_weight() <= 0.0:
		return night_albedo
	# Use the same blade response as at night and hand it over as moonlight rises.
	var twilight := _lighting_scale(&"twilight_grass_albedo") * smoothstep(19.0, 19.5, hour)
	return night_albedo + twilight * (1.0 - night)

func _night_grass_weight() -> float:
	if _balanced_preview or not forest_active() or atmosphere_review != "combined":
		return 0.0
	return moonlight_weight(hour)

func lantern_ground_return_weight(kai: bool) -> float:
	if _balanced_preview or not forest_active() or atmosphere_review != "combined":
		return 0.
	var night := moonlight_weight(hour)
	# Valorie already has a night fill. Use the same terrain return as Kai
	# only for the gap between the lantern coming on and full moonlight.
	var night_return := night * _lighting_scale(&"kai_ground_bounce") if kai else 0.
	if night >= 1. or _biome_profile == null:
		return night_return
	var twilight := _biome_profile.lantern_handoff_weight(hour, night)
	var control := &"kai_twilight_ground_bounce" if kai else &"valorie_twilight_ground_bounce"
	return night_return + twilight * _lighting_scale(control)

func _twilight_ground_bounce_editable() -> bool:
	return RenderingServer.get_current_rendering_method() == "mobile" \
		and RenderingServer.get_rendering_device() != null and level.look.player_material.available() \
		and _biome_profile != null and _biome_profile.lantern_ground_return_by_hour != null

func grass_shadow_height_scale() -> float:
	var height := _twilight_grass_shadow_height_scale()
	if not forest_active() or atmosphere_review != "combined" or _balanced_preview or not level.look.direct_clouds_active():
		return height
	var phase := _day_grass_shadow_weight()
	var strength := _lighting_scale(&"day_grass_shadow_compactness")
	var original_range := height * (1.0 - .15 * minf(strength, 1.) * phase)
	# Keep saved values through 100%. Beyond that, approach the tested height
	# without multiplying the existing low-sun correction a second time.
	return lerpf(original_range, minf(original_range, .70), maxf(0., strength - 1.) * phase)

func grass_shadow_tip_taper() -> float:
	if _biome_profile == null or atmosphere_review != "combined" or _balanced_preview or not level.look.direct_clouds_active():
		return 0.
	var taper := DayNight.sample_curve(_biome_profile.grass_shadow_tip_taper_by_hour, hour / 24., 0.)
	var compactness := _lighting_scale(&"day_grass_shadow_compactness") / maxf(1., _biome_profile.day_grass_shadow_compactness)
	return clampf(taper * compactness, 0., .55)

func grass_shadow_footprint_scale() -> float:
	if _biome_profile == null or atmosphere_review != "combined" or _balanced_preview or not level.look.direct_clouds_active():
		return 1.0
	var reduction := _biome_profile.day_grass_shadow_footprint_reduction
	return 1.0 - reduction * _day_grass_shadow_weight() * _lighting_scale(&"day_grass_shadow_footprint")

func grass_shadow_wind_scale() -> float:
	if _biome_profile == null or atmosphere_review != "combined" or _balanced_preview:
		return 1.
	return 1. - _biome_profile.day_grass_shadow_wind_reduction * _day_grass_shadow_weight() \
		* _lighting_scale(&"day_grass_shadow_wind")

func grass_direct_light_state() -> Vector4:
	if _biome_profile == null or atmosphere_review != "combined" or _balanced_preview or not level.look.direct_clouds_active():
		return Vector4.ZERO
	var gain := DayNight.sample_curve(_biome_profile.grass_direct_light_by_hour, hour / 24., 0.)
	gain = clampf(gain * _lighting_scale(&"grass_direct_light"), 0., .30) if is_finite(gain) else 0.
	var sun: DirectionalLight3D = level.get_node("Sun")
	if gain <= 0. or sun.light_energy <= 0. or not sun.is_visible_in_tree():
		return Vector4.ZERO
	var direction := sun.global_basis.z.normalized()
	return Vector4(direction.x, direction.y, direction.z, gain)

func grass_sunlight_stability() -> float:
	if _biome_profile == null or atmosphere_review != "combined" or _balanced_preview or not level.look.direct_clouds_active():
		return 0.
	return clampf(_biome_profile.day_grass_sunlight_stability * _day_grass_shadow_weight() \
		* _lighting_scale(&"day_grass_sunlight_stability"), 0., 1.)

func _day_grass_shadow_weight() -> float:
	var morning := smoothstep(5.5, 7.0, hour) * (1.0 - smoothstep(7.0, 12.0, hour))
	var afternoon := smoothstep(12.0, 16.5, hour) * (1.0 - smoothstep(16.5, 19.0, hour))
	return morning + afternoon

func _twilight_grass_shadow_height_scale() -> float:
	var strength := _lighting_scale(&"grass_shadow_reach") * twilight_color_weight()
	if strength <= 0. or not key_direction_active or not direction_response.available() or _day.is_empty():
		return 1.
	if moonlight_enabled:
		strength *= 1. - moonlight_weight(hour)
	var sun: DirectionalLight3D = level.get_node("Sun")
	var noon := Basis.from_euler(Vector3(_day.sun_rotation) * (PI / 180.), sun.rotation_order).z.normalized()
	var up := sun.global_basis.z.normalized().y
	if up <= .001 or up >= .999 or noon.y <= .001:
		return 1.
	var source_up: float = clampf(up * direction_response.anchors[-1].y / noon.y, .001, .999)
	# At a common grass height, horizontal shadow reach is height * cot(elevation).
	var game_reach := sqrt(1. - up * up) / up
	var source_reach := sqrt(1. - source_up * source_up) / source_up
	return lerpf(1., clampf(source_reach / game_reach, .5, 1.), strength)

func _sync_twilight_crown() -> void:
	if level == null or level.grove == null:
		return
	var amount := 0.0
	var depth := 0.0
	if forest_active() and captured_sky_response:
		var occlusion := .86 if _biome_profile == null else clampf(_biome_profile.twilight_crown_occlusion, 0., 1.)
		amount = occlusion * twilight_finish_weight() * _lighting_scale(&"twilight_crown")
		if level.grove.source_oaks and sky_response.available() and atmosphere_review == "combined" and not _balanced_preview:
			var night := moonlight_weight(hour)
			depth = lerpf(0.32 * twilight_finish_weight(), 0.62, night) * _lighting_scale(&"crown_ambient_depth")
	level.grove.set_crown_dusk_occlusion(amount)
	level.grove.set_crown_ambient_depth(clampf(depth + _dawn_canopy_gain().y, 0., 1.))
	var lamp_shoulder := 0.
	if level.look.stage == 2 and atmosphere_review == "combined" and not _balanced_preview:
		if forest_active() and _leaf_lamp_editable(&"twilight_leaf_lamp_shoulder"):
			lamp_shoulder = _biome_profile.twilight_leaf_lamp_shoulder_strength * twilight_finish_weight() \
				* _lighting_scale(&"twilight_leaf_lamp_shoulder")
		if _leaf_lamp_editable(&"night_leaf_lamp_shoulder"):
			var night_mix := moonlight_weight(hour) * _lighting_scale(&"night_leaf_lamp_shoulder")
			lamp_shoulder = lerpf(lamp_shoulder, _biome_profile.night_leaf_lamp_shoulder_strength, night_mix)
	level.grove.set_twilight_leaf_lamp_shoulder(lamp_shoulder)

func _leaf_lamp_editable(effect: StringName) -> bool:
	if RenderingServer.get_current_rendering_method() != &"mobile" or not is_instance_valid(level.grove) \
			or not level.grove.source_oaks or _biome_profile == null:
		return false
	if effect == &"night_leaf_lamp_shoulder":
		return _biome_profile.night_leaf_lamp_shoulder_strength > 0.
	return _biome_profile.twilight_leaf_lamp_shoulder_strength > 0.

func _dawn_canopy_available() -> bool:
	return not _flat_lab and _biome_profile != null and _biome_profile.dawn_canopy_by_hour != null \
		and _biome_profile.dawn_canopy_response != Vector2.ZERO and level != null \
		and is_instance_valid(level.grove) and level.grove.source_oaks \
		and RenderingServer.get_current_rendering_method() == &"mobile" and RenderingServer.get_rendering_device() != null

func _dawn_canopy_gain() -> Vector2:
	if _balanced_preview or atmosphere_review != "combined" or not _dawn_canopy_available() \
			or level.look.stage != 2 or level.view_mode != "gameplay":
		return Vector2.ZERO
	var weight := DayNight.sample_curve(_biome_profile.dawn_canopy_by_hour, fposmod(hour, 24.) / 24., 0.)
	return _biome_profile.dawn_canopy_response.clamp(Vector2.ZERO, Vector2.ONE) \
		* clampf(weight, 0., 1.) * _lighting_scale(&"dawn_canopy_response")

func _sync_canopy_direct() -> void:
	if level == null or not is_instance_valid(level.grove):
		return
	var state := Vector4.ZERO
	var gain := _dawn_canopy_gain().x
	if level.grove.source_oaks and forest_active() and atmosphere_review == "combined" and not _balanced_preview:
		var time := fposmod(hour, 24.)
		var afternoon := smoothstep(14.5, 16.5, time) * (1. - smoothstep(18.5, 19.5, time))
		gain += .34 * afternoon * _lighting_scale(&"canopy_direct_softness")
		# Keep the afternoon response and lower the remaining high-leaf highlights
		# only during the handoff to the local lamps.
		var transition := smoothstep(18.5, 19.25, time) * (1. - smoothstep(19.25, 19.5, time))
		gain += .42 * transition * _lighting_scale(&"late_canopy_sun")
	if gain > 0.:
		var direction: Vector3 = level.get_node("Sun").global_basis.z.normalized()
		state = Vector4(direction.x, direction.y, direction.z, minf(gain, 1.))
	level.grove.set_canopy_direct(state, Vector2(2.5, 6.0) + Vector2.ONE * level.spawn_position.y)

func _spruce_leaf_filter_editable() -> bool:
	return level != null and _biome_profile != null and _biome_profile.spruce_leaf_filter > 0. \
		and level.biome_quality != BiomeGraphics.Quality.ESSENTIAL \
		and is_instance_valid(level.grove) and level.grove.spruce_leaf_filter_available()

func sync_spruce_leaf_filter() -> void:
	if _flat_lab or level == null or not is_instance_valid(level.grove):
		return
	var strength := 0.0
	var minification := 0.0
	if not _balanced_preview and level.look.stage == 2 and _spruce_leaf_filter_editable():
		strength = _biome_profile.spruce_leaf_filter * _lighting_scale(&"spruce_leaf_filter")
		var phase := DayNight.sample_curve(_biome_profile.spruce_leaf_minification_by_hour, hour / 24., 0.)
		minification = clampf(phase * strength, 0., 1.)
	var bark := minification * clampf(_biome_profile.spruce_bark_minification, 0., 1.) if minification > 0.0 else 0.0
	level.grove.set_spruce_leaf_filter(strength, minification, bark)

func _sync_bark_irradiance() -> void:
	if level == null or level.grove == null:
		return
	var state := Vector4.ZERO
	var tint := Vector3.ONE
	var diffuse_return := Vector3.ZERO
	if _biome_profile != null and not _balanced_preview and forest_active() and atmosphere_review == "combined" \
			and level.ambient != null and level.ambient.is_active() and level.view_mode == "gameplay":
		var time := hour / 24.
		var strength := clampf(DayNight.sample_curve(_biome_profile.bark_irradiance_by_hour, time, 0.), 0., 1.)
		strength *= _lighting_scale(&"bark_irradiance")
		var fill := clampf(DayNight.sample_curve(_biome_profile.bark_diffuse_return_by_hour, time, 0.), 0., .45)
		fill *= _lighting_scale(&"bark_diffuse_return")
		var environment: Environment = level.get_node("WorldEnvironment").environment
		if (strength > 0. or fill > 0.) and environment == level.ambient._environment and environment.sky == level.ambient._sky \
				and environment.ambient_light_source == Environment.AMBIENT_SOURCE_SKY \
				and is_equal_approx(environment.ambient_light_sky_contribution, 1.):
			var linear := environment.ambient_light_color.srgb_to_linear()
			var incident := Vector3(linear.r, linear.g, linear.b) * environment.ambient_light_energy
			if incident.is_finite() and not incident.is_zero_approx():
				tint = _biome_profile.bark_irradiance_tint.clamp(Vector3(.05, .05, .05), Vector3(3., 3., 3.))
				if tint.is_finite():
					state = Vector4(incident.x, incident.y, incident.z, strength)
				else:
					tint = Vector3.ONE
				if fill > 0. and _biome_profile.bark_diffuse_return_tint.is_finite():
					var returned := incident * _biome_profile.bark_diffuse_return_tint.clamp(Vector3.ZERO, Vector3(3., 3., 3.))
					const LUMA := Vector3(.2126, .7152, .0722)
					diffuse_return = returned * (fill * incident.dot(LUMA) / maxf(returned.dot(LUMA), .000001))
	level.grove.set_bark_irradiance(state, tint, diffuse_return)

func _sync_oak_leaf_tint() -> void:
	if level == null or level.grove == null:
		return
	var strength := 0.
	if forest_active() and atmosphere_review == "combined" and level.grove.visible:
		strength = _lighting_scale(&"oak_leaf_tint") * PHASE_FINISH.phase_weight(hour)
	level.grove.set_source_leaf_tint(strength)

func _apply_bounded_exposure_mix() -> void:
	if phase_finish != null and phase_finish.active:
		return
	var effect = level.look._exposure_effect
	var strength := bounded_exposure_strength()
	if effect != null and effect._review_strength != strength:
		effect.set_review_strength(strength)

func set_lighting_scale(effect: StringName, value: float) -> void:
	if not LIGHTING_MIX_CONTROLS.has(effect) or not is_finite(value):
		return
	var scale := clampf(value, 0., LIGHTING_MIX_CONTROLS[effect][1])
	if effect == &"world_outline_width":
		scale = clampf(roundf(scale), 1., 4.)
	if effect in SWITCH_CONTROLS:
		scale = roundf(scale)
	if scale == float(_lighting_mix.get(effect, _lighting_scale_default(effect))):
		return
	_lighting_mix[effect] = scale
	_refresh_lighting_mix(effect)

func reset_lighting_mix() -> void:
	_balanced_preview = false
	_lighting_mix.clear()
	_refresh_lighting_mix()

func _mix_snapshot(include_biome := false) -> Dictionary:
	var strengths := {}
	for effect: StringName in LIGHTING_MIX_CONTROLS:
		strengths[effect] = float(_lighting_mix.get(effect, _lighting_scale_default(effect)))
	var snapshot := {"strengths": strengths, "balanced": _balanced_preview}
	if include_biome and level.biome_controller != null:
		snapshot["biome"] = level.biome_controller.recipe_selection()
	return snapshot

func _remember_mix_edit(before: Dictionary) -> void:
	if before != _mix_snapshot(before.has("biome")):
		_settings.remember_edit(_restore_mix_snapshot.bind(before))

func _restore_mix_snapshot(snapshot: Dictionary) -> void:
	_lighting_mix = snapshot.strengths.duplicate()
	_balanced_preview = snapshot.balanced
	if snapshot.has("biome") and level.biome_controller != null:
		level.biome_controller.apply_recipe_selection(snapshot.biome)
	_refresh_lighting_mix()

func _begin_mix_drag() -> void:
	_mix_before_drag = _mix_snapshot()

func _end_mix_drag(_changed: bool) -> void:
	if _mix_before_drag.is_empty():
		return
	_remember_mix_edit(_mix_before_drag)
	_mix_before_drag = {}

func apply_scene_lighting_mix(preset: SceneLightingMix) -> bool:
	if preset == null or preset.strengths.is_empty() or _balanced_preview:
		return false
	for effect: StringName in preset.strengths:
		var strength: float = preset.strengths[effect]
		if not LIGHTING_MIX_CONTROLS.has(effect) or not is_finite(strength) \
				or strength < 0. or strength > float(LIGHTING_MIX_CONTROLS[effect][1]):
			return false
		if effect in SWITCH_CONTROLS and strength != roundf(strength):
			return false
	_lighting_mix.merge(preset.strengths, true)
	_refresh_lighting_mix()
	return true

func save_lighting_mix(path: String = LIGHTING_MIX_PATH) -> Error:
	var config := ConfigFile.new()
	config.set_value("recipe", "version", LIGHTING_MIX_VERSION)
	if level.biome_controller != null:
		var selection: Dictionary = level.biome_controller.recipe_selection()
		if not selection.profile.is_empty():
			config.set_value("biome", "profile", selection.profile)
			config.set_value("biome", "quality", selection.quality)
	for effect: StringName in LIGHTING_MIX_CONTROLS:
		config.set_value("strengths", String(effect), float(_lighting_mix.get(effect, _lighting_scale_default(effect))))
	var temporary_path := path + ".tmp"
	var error := config.save(temporary_path)
	if error == OK:
		error = DirAccess.rename_absolute(temporary_path, path)
	if error != OK and FileAccess.file_exists(temporary_path):
		DirAccess.remove_absolute(temporary_path)
	return error

func load_lighting_mix(path: String = LIGHTING_MIX_PATH) -> Error:
	var config := ConfigFile.new()
	var error := config.load(path)
	if error != OK:
		return error
	var version: Variant = config.get_value("recipe", "version", 0)
	if not version is int or version < 1 or version > LIGHTING_MIX_VERSION:
		return ERR_FILE_UNRECOGNIZED
	var restored := {}
	for effect: StringName in LIGHTING_MIX_CONTROLS:
		var from_older_recipe: bool = (version == 1 and effect == &"grade") \
			or (version < 3 and effect == &"sky_chroma") or (version < 4 and effect == &"player_sky") \
			or (version < 5 and effect in [&"near_haze", &"bloom_spread"]) \
			or (version < 7 and effect == &"moon") \
			or (version < 8 and effect in [&"lantern_lift", &"lantern_air"]) \
			or (version < 9 and effect == &"lantern_glow") \
			or (version < 10 and effect == &"shadow_softness") \
			or (version < 11 and effect == &"sun_pockets")
		var missing_value := _lighting_scale_default(effect) if from_older_recipe else -1.
		if version < 240 and effect == &"stone_afternoon_spectrum":
			missing_value = 0.
		if version < 12 and effect == &"daylight_balance":
			missing_value = 0. # Keep saved looks as they were before this calibration.
		if version < 6 and effect == &"grass_sky":
			missing_value = 0.
		if version < 14 and effect == &"oak_leaf_tint":
			missing_value = 0.
		if version < 15 and effect == &"spruce_sky":
			missing_value = 0.
		if version < 16 and effect == &"humid_light":
			missing_value = 0.
		if version < 17 and effect == &"tree_wind":
			missing_value = CrownWind.DEFAULT_STRENGTH
		if version < 18 and effect == &"night_path_chroma":
			missing_value = 0.
		if version < 19 and effect == &"night_mist_light":
			missing_value = 0.
		if version < 20 and effect == &"forest_accents":
			missing_value = 0.
		if version < 21 and effect == &"forest_path_light":
			missing_value = 0.
		if version < 22 and effect == &"forest_near_scatter":
			missing_value = 0.
		if version < 23 and effect == &"grass_shade_color":
			missing_value = 0.
		if version < 24 and effect == &"stone_twilight_color":
			missing_value = 0.
		if version < 25 and effect == &"twilight_shadow_color":
			missing_value = 0.
		if version < 110 and effect == &"day_grass_shadow_compactness":
			missing_value = 0.
		if version < 26 and effect == &"grass_shadow_reach":
			missing_value = 0.
		if version < 27 and effect == &"forest_path_air":
			missing_value = 0.
		if version < 28 and effect == &"forest_path_beam":
			missing_value = 0.
		if version < 29 and effect == &"grass_root_tone":
			missing_value = 0.
		if version < 111 and effect == &"sunlit_mist":
			missing_value = 0. if version < 30 else .24
		if version < 255 and effect == &"sunlit_mist_response":
			missing_value = 0.
		if version < 255 and effect == &"portable_sunlit_mist":
			missing_value = 1.
		if version < 103 and effect == &"foot_contact":
			missing_value = 0.
		if version < 33 and effect == &"projected_sun":
			missing_value = 0.
		if version < 34 and effect == &"humid_depth":
			missing_value = 0.
		if version < 37 and effect == &"tree_shade":
			missing_value = 0.
		if version < 38 and effect == &"forest_daylight_accents":
			missing_value = 0.
		if version < 39 and effect == &"daylight_haze_spill":
			missing_value = 0.
		if version < 40 and effect == &"daylight_shadow_lift":
			missing_value = 1.
		if version < 42 and effect == &"local_mist":
			missing_value = 0.
		if version < 43 and effect == &"regional_sky":
			missing_value = 0.
		if version < 44 and effect == &"cliff_mist":
			missing_value = 0.
		if version < 140 and effect == &"local_diffuse_return":
			missing_value = 0.
		if version < 45 and effect in [&"night_spatial_sky", &"night_stone_fill_balance"]:
			missing_value = 0.
		if version < 85 and effect == &"night_cliff_mist":
			missing_value = 0.
		if version < 48 and effect == &"stone_diffuse_contrast":
			missing_value = 0.
		if version < 49 and effect == &"stone_detail_softness":
			missing_value = 0.
		if version < 50 and effect == &"projected_sun_position":
			missing_value = 0.
		if version < 112 and effect == &"daylight_bloom_diffusion":
			missing_value = 0.
		if version < 51 and effect == &"bloom_diffusion":
			missing_value = 0.
		if version < 52 and effect == &"sculk_surface":
			missing_value = 0.
		if version < 53 and effect in [&"world_outline_strength", &"world_outline_width"]:
			missing_value = _lighting_scale_default(effect)
		if version < 54 and effect == &"projected_sun_softness":
			missing_value = 0.
		if version < 55 and effect == &"cool_shadow_detail":
			missing_value = 0.
		if version < 56 and effect == &"forest_path_placement":
			missing_value = 0.
		if version < 57 and effect == &"forest_path_air_beam":
			missing_value = 0.
		if version < 58 and effect == &"night_depth_scatter":
			missing_value = 0.
		if version < 59 and effect == &"night_stone_top_cool":
			missing_value = 0.
		if version < 60 and effect == &"dawn_sky_transition":
			missing_value = 0.
		if version < 61 and effect == &"grass_night_albedo":
			missing_value = 0.
		if version < 62 and effect == &"dawn_mist_source":
			missing_value = 0.
		if version < 63 and effect == &"lantern_grass_tone":
			missing_value = 0.
		if version < 64 and effect == &"night_sky_fill":
			missing_value = 0.
		if version < 65 and effect == &"night_soft_bloom":
			missing_value = 0.
		if version < 66 and effect == &"evening_mist_profile":
			missing_value = 0.
		if version < 67 and effect == &"evening_key_response":
			missing_value = 0.
		if version < 68 and effect == &"twilight_sky_chroma":
			missing_value = 0.
		if version < 69 and effect in [&"twilight_ambient", &"twilight_soft_bloom"]:
			missing_value = 0.
		if version < 70 and effect == &"twilight_grass_albedo":
			missing_value = 0.
		if version < 71 and effect == &"twilight_depth_scatter":
			missing_value = 0.
		if version < 72 and effect == &"evening_lantern":
			missing_value = 0.
		if version < 122 and effect == &"noon_sky_chroma":
			missing_value = 0.
		if version < 136 and effect == &"stone_shade_reach":
			missing_value = 0.
		if version < 123 and effect == &"stone_shade_fill":
			missing_value = 0.
		if version < 124 and effect == &"noon_projected_sun":
			missing_value = 0.
		if version < 125 and effect == &"noon_depth_haze":
			missing_value = 0.
		if version < 130 and effect == &"ground_haze":
			missing_value = 0.
		if version < 129 and effect == &"actor_view_fill_chroma":
			missing_value = 0.
		if version < 151 and effect == &"actor_twilight_view_fill":
			missing_value = 0.
		if version < 152 and effect == &"grass_step_coverage":
			missing_value = 0.
		if version < 153 and effect == &"forest_path_lamppost":
			missing_value = 0.
		if version < 154 and effect == &"grove_mist_coherence":
			missing_value = 0.
		if version < 155 and effect == &"alternate_local_mist":
			missing_value = 0.
		if version < 156 and effect == &"afternoon_key_response":
			missing_value = 0.
		if version < 157 and effect == &"basin_diffuse_return":
			missing_value = 0.
		if version < 158 and effect == &"cliff_vista":
			missing_value = 0.
		if version < 159 and effect == &"cliff_vista_feather":
			missing_value = 0.
		if version < 160 and effect == &"zoom_exposure_guide":
			missing_value = 0.
		if version < 162 and effect == &"daylight_shadow_grade":
			missing_value = 0.
		if version < 163 and effect == &"stone_wall_return":
			missing_value = 0.
		if version < 164 and effect == &"overcast_phase_color":
			missing_value = 0.
		if version < 165 and effect == &"sheltered_stone_return":
			missing_value = 0.
		if version < 166 and effect == &"daylight_green_grade":
			missing_value = 0.
		if version < 167 and effect == &"ambient_by_hour":
			missing_value = 0.
		if version < 168 and effect == &"canopy_cue_softness":
			missing_value = 0.
		if version < 169 and effect == &"mist_entry_scatter":
			missing_value = 0.
		if version < 170 and effect == &"stone_wall_sky":
			missing_value = 0.
		if version < 171 and effect == &"actor_shade_sky":
			missing_value = 0.
		if version < 172 and effect == &"daylight_shadow_luminance":
			missing_value = 0.
		if version < 173 and effect == &"shadow_diffuse_return":
			missing_value = 0.
		if version < 174 and effect == &"zoom_exposure_blur":
			missing_value = 0.
		if version < 178 and effect == &"actor_side_sky":
			missing_value = 0.
		if version < 180 and effect == &"mist_dusk_sky_scatter":
			missing_value = 0.
		if version < 203 and effect == &"actor_sunset_sun_shoulder":
			missing_value = 0.
		if version < 204 and effect == &"overcast_shadow":
			missing_value = 0.
		if version < 208 and effect == &"overcast_shadow_softness":
			missing_value = 0.
		if version < 209 and effect == &"ground_shadow_fill_reduction":
			missing_value = 0.
		if version < 202 and effect == &"dusk_key_fade":
			missing_value = 0.
		if version < 237 and effect == &"moon_shadow_handoff":
			missing_value = 0.
		if version < 201 and effect == &"mist_rear_chroma":
			missing_value = 0.
		if version < 200 and effect == &"turf_sun_chroma":
			missing_value = 0.
		if version < 199 and effect == &"stone_warmth_luma_trim":
			missing_value = 0.
		if version < 198 and effect == &"day_grass_ground_tone":
			missing_value = 0.
		if version < 197 and effect == &"exposure_neighborhood_limit":
			missing_value = 0.
		if version < 196 and effect == &"day_grass_sky_height":
			missing_value = 0.
		if version < 195 and effect == &"day_stone_bounce_focus":
			missing_value = 0.
		if version < 194 and effect == &"projected_sun_region_alignment":
			missing_value = 0.
		if version < 193 and effect == &"daylight_air_chroma":
			missing_value = 0.
		if version < 192 and effect == &"day_grass_shadow_footprint":
			missing_value = 0.
		if version < 210 and effect == &"day_grass_shadow_wind":
			missing_value = 0.
		if version < 211 and effect == &"source_path_edge_filter":
			missing_value = 0.
		if version < 212 and effect == &"day_grass_sunlight_stability":
			missing_value = 0.
		if version < 213 and effect == &"dawn_canopy_response":
			missing_value = 0.
		if version < 214 and effect == &"projected_path_recovery":
			missing_value = 0.
		if version < 215 and effect == &"path_sun_response":
			missing_value = 0.
		if version < 216 and effect == &"path_sun_core":
			missing_value = 0.
		if version < 218 and effect == &"mist_entry_depth_balance":
			missing_value = 0.
		if version < 220 and effect == &"grass_terrace_shadow_fill":
			missing_value = 0.
		if version < 221 and effect == &"canopy_ground_fill":
			missing_value = 0.
		if version < 222 and effect == &"near_wall_fill":
			missing_value = 0.
		if version < 223 and effect == &"stone_wall_shadow_fill":
			missing_value = 0.
		if version < 224 and effect == &"path_projector_lift":
			missing_value = 0.
		if version < 225 and effect == &"path_shade_sky":
			missing_value = 0.
		if version < 226 and effect == &"stone_projector_lift":
			missing_value = 0.
		if version < 227 and effect == &"path_sky_chroma":
			missing_value = 0.
		if version < 228 and effect == &"mist_front_transfer":
			missing_value = 0.
		if version < 229 and effect == &"daylight_shadow_edge_contrast":
			missing_value = 0.
		if version < 230 and effect == &"display_edge_strength":
			missing_value = 0.
		if version < 219 and effect == &"stone_top_shadow_fill":
			missing_value = 0.
		if version < 217 and effect == &"stone_foot_fill":
			missing_value = 0.
		if version < 191 and effect == &"night_leaf_lamp_shoulder":
			missing_value = 0.
		if version < 190 and effect == &"day_path_chroma":
			missing_value = 0.
		if version < 189 and effect == &"spruce_leaf_filter":
			missing_value = 0.
		if version < 188 and effect == &"overcast_mist_phase_color":
			missing_value = 0.
		if version < 268 and effect == &"valorie_twilight_ground_bounce":
			missing_value = 0.
		if version < 187 and effect == &"kai_twilight_ground_bounce":
			missing_value = 0.
		if version < 186 and effect == &"kai_shade_sky":
			missing_value = 0.
		if version < 185 and effect == &"stone_sun_warmth":
			missing_value = 0.
		if version < 184 and effect == &"green_shadow_exposure_trim":
			missing_value = 0.
		if version < 183 and effect == &"kai_ground_bounce":
			missing_value = 0.
		if version < 182 and effect == &"daylight_shade_retention":
			missing_value = 0.
		if version < 181 and effect == &"twilight_leaf_lamp_shoulder":
			missing_value = 0.
		if version < 177 and effect == &"bark_diffuse_return":
			missing_value = 0.
		if version < 176 and effect == &"mist_sky_scatter":
			missing_value = 0.
		if version < 175 and effect == &"bark_irradiance":
			missing_value = 0.
		if version < 128 and effect == &"night_bloom_prefilter":
			missing_value = 0.
		if version < 127 and effect == &"bloom_local_response":
			missing_value = 0.
		if version < 127 and effect == &"scatter_chroma":
			missing_value = 1.
		if version < 126 and effect == &"day_cycle_pacing":
			missing_value = 0.
		if version < 121 and effect == &"stone_dusk_sky_chroma":
			missing_value = 0.
		if version < 120 and effect == &"basin_sunlit_mist":
			missing_value = 0.
		if version < 119 and effect == &"canopy_cue_day_tone":
			missing_value = 0.
		if version < 141 and effect == &"canopy_cue_clarity":
			missing_value = 0.
		if version < 118 and effect == &"player_sun_specular":
			missing_value = 0.
		if version < 117 and effect == &"pre_twilight_midair":
			missing_value = 0.
		if version < 116 and effect == &"stone_twilight_sky":
			missing_value = 0.
		if version < 115 and effect == &"pre_twilight_receiver":
			missing_value = 0.
		if version < 114 and effect == &"pre_twilight_air":
			missing_value = 0.
		if version < 113 and effect == &"afternoon_lantern":
			missing_value = 0.
		if version < 269 and effect == &"lantern_rise":
			missing_value = 0.
		if version < 270 and effect == &"actor_sun_return":
			missing_value = 0.
		if version < 271 and effect == &"portable_shadow_grid":
			missing_value = 0.
		if version < 272 and effect == &"lamp_highlights":
			missing_value = 0.
		if version < 273 and effect == &"fixed_fixture_body":
			missing_value = 0.
		if version < 274 and effect == &"canopy_cue_tint":
			missing_value = 0.
		if version < 275 and effect == &"path_fixture_shadow":
			missing_value = 0.
		if version < 276 and effect == &"portable_pool_softness":
			missing_value = 0.
		if version < 277 and effect == &"kai_view_fill":
			missing_value = 0.
		if version < 278 and effect == &"kai_gear_lamp":
			missing_value = 0.
		if version < 279 and effect == &"actor_lamp_spread":
			missing_value = 0.
		if version < 280 and effect == &"moon_sky_tint":
			missing_value = 0.
		if version < 289 and effect == &"cue_leaf_fill":
			missing_value = 0.
		if version < 288 and effect == &"canopy_day_gain":
			missing_value = 0.
		if version < 287 and effect == &"canopy_cue_lift":
			missing_value = 0.
		if version < 286 and effect == &"trunk_reveal":
			missing_value = 0.
		if version < 285 and effect == &"sabre_sun_spread":
			missing_value = 0.
		if version < 284 and effect == &"survivor_lamp_wrap":
			missing_value = 0.
		if version < 283 and effect == &"canopy_cue_transition":
			missing_value = 0.
		if version < 282 and effect == &"actor_pool_chroma":
			missing_value = 0.
		if version < 281 and effect == &"actor_return_sky":
			missing_value = 0.
		if version < 73 and effect == &"twilight_crown":
			missing_value = 0.
		if version < 74 and effect == &"twilight_ground_ambient":
			missing_value = 0.
		if version < 75 and effect in [&"twilight_shadow_lift", &"twilight_far_air"]:
			missing_value = 0.
		if version < 76 and effect == &"twilight_far_air_color":
			missing_value = 0.
		if version < 77 and effect == &"twilight_far_optical":
			missing_value = 0.
		if version < 78 and effect == &"forest_replay_emission":
			missing_value = 0.
		if version < 79 and effect == &"forest_replay_bounce":
			missing_value = 0.
		if version < 86 and effect == &"forest_replay_placement":
			missing_value = 0.
		if version < 87 and effect == &"forest_replay_surface_bounce":
			missing_value = 0.
		if version < 88 and effect == &"forest_replay_halo":
			missing_value = 0.
		if version < 89 and effect == &"night_far_air":
			missing_value = 0.
		if version < 90 and effect == &"dawn_turf_color":
			missing_value = 0.
		if version < 91 and effect == &"dawn_stone_sky_color":
			missing_value = 0.
		if version < 92 and effect == &"sunrise_key_response":
			missing_value = 0.
		if version < 93 and effect == &"sunrise_elevation":
			missing_value = 0.
		if version < 94 and effect == &"night_glare_control":
			missing_value = 0.
		if version < 95 and effect == &"morning_depth_scatter":
			missing_value = 0.
		if version < 96 and effect == &"player_bounce":
			missing_value = 0.
		if version < 97 and effect == &"daylight_bounce":
			missing_value = 0.
		if version < 98 and effect == &"canopy_edge_fill":
			missing_value = 0.
		if version < 104 and effect == &"player_canopy_color":
			missing_value = 0.
		if version < 99 and effect == &"player_sun_shoulder":
			missing_value = 0.
		if version < 137 and effect == &"canopy_edge_return":
			missing_value = 0.
		if version < 139 and effect == &"projected_sun_openings":
			missing_value = 0.
		if version < 100 and effect == &"canopy_sky_color":
			missing_value = 0.
		if version < 107 and effect == &"stone_day_face_fill":
			missing_value = 0.
		if version < 101 and effect == &"stone_day_sky":
			missing_value = 0.
		if version < 102 and effect == &"morning_depth_optical":
			missing_value = 0.
		if version < 80 and effect == &"canopy_player_cue":
			missing_value = 0.
		if version < 84 and effect == &"night_stone_blue_softness":
			missing_value = 0.
		if version < 83 and effect == &"dawn_turf_ambient":
			missing_value = 0.
		if version < 82 and effect == &"turf_ambient_color":
			missing_value = 0.
		if version < 81 and effect == &"crown_ambient_depth":
			missing_value = 0.
		if version < 142 and effect == &"canopy_direct_softness":
			missing_value = 0.
		if version < 143 and effect == &"stone_sunset_beam":
			missing_value = 0.
		if version < 144 and effect == &"twilight_ground_transition":
			missing_value = 0.
		if version < 145 and effect == &"late_canopy_sun":
			missing_value = 0.
		if version < 146 and effect == &"forest_path_dusk":
			missing_value = 0.
		if version < 147 and effect == &"twilight_ground_haze":
			missing_value = 0.
		if version < 148 and effect == &"source_path_chroma":
			missing_value = 0.
		if (version < 149 and effect == &"forest_dusk_backdrop") or (version < 150 and effect == &"distant_terrain"):
			missing_value = 0.
		if version < 41 and effect == &"diffuse_openings":
			missing_value = 0.
		if version < 36 and effect == &"daylight_haze":
			missing_value = 0.
		if version < 35 and effect == &"sun_opening":
			missing_value = 0.
		if (version < 13 and effect == &"near_haze_depth") or (version < 5 and effect == &"near_haze"):
			missing_value = 0.
		if version < 205 and effect == &"lantern_exposure":
			missing_value = 0.
		if version < 206 and effect == &"ambient_tint_by_hour":
			missing_value = 0.
		if version < 207 and effect == &"east_sunlit_mist":
			missing_value = 0.
		if version < 231 and effect == &"actor_ground_light":
			missing_value = _lighting_scale_default(effect)
		if version < 232 and effect == &"mist_rear_ambient":
			missing_value = 0.
		if version < 233 and effect == &"mist_midground_clearance":
			missing_value = 0.
		if version < 234 and effect == &"flower_shadow_return":
			missing_value = 0.
		if version < 235 and effect == &"flower_open_return":
			missing_value = 0.
		if version < 236 and effect == &"stone_top_sky_color":
			missing_value = 0.
		if version < 238 and effect == &"stone_texture_stability":
			missing_value = 0.
		if version < 239 and effect == &"stone_tread_sky_headroom":
			missing_value = 0.
		if version < 241 and effect == &"lantern_terrain_shadow":
			missing_value = 0.
		if version < 242 and effect == &"sun_course_adjustment":
			missing_value = 0.
		if version < 243 and effect == &"day_shadow_shape":
			missing_value = 0.
		if (version < 244 and effect == &"surface_sun") or (version < 245 and effect == &"surface_sky") \
				or (version < 246 and effect == &"daylight_vignette_softness") \
				or (version < 247 and effect == &"grass_direct_light") \
				or (version < 248 and effect == &"projected_shadow_fill"):
			missing_value = 0.
		if version < 249 and effect == &"source_grass_atlas_blend":
			missing_value = 0.
		if (version < 256 and effect == &"source_grass_top_match") \
				or (version < 257 and effect == &"source_grass_root_match"):
			missing_value = 0.
		if version < 250 and effect in [&"source_path_atlas_blend", &"source_stone_atlas_blend"]:
			missing_value = 0.
		if version < 251 and effect == &"turf_afternoon_sun_balance":
			missing_value = 0.
		if version < 252 and effect == &"turf_cast_shade_fill":
			missing_value = 0.
		if version < 253 and effect == &"twilight_air_handoff":
			missing_value = 0.
		if version < 254 and effect == &"twilight_far_air_red":
			missing_value = 0.
		if version < 259 and effect == &"portable_shadow_edge":
			missing_value = 0.
		if version < 263 and effect == &"sky_blend":
			missing_value = 0.
		if version < 264 and effect == &"evening_balance":
			missing_value = 0.
		if version < 265 and effect == &"canopy_cue_shape":
			missing_value = 0.
		if version < 266 and effect == &"portable_leaf_opening":
			missing_value = 0.
		if version < 267 and effect == &"portable_moon_balance":
			missing_value = 0.
		if version < 262 and effect == &"turf_sun_balance":
			missing_value = 0.
		if version < 261 and effect == &"grass_blade_color":
			missing_value = 0.
		if version < 260 and effect == &"portable_wall_sky_tint":
			missing_value = 0.
		var value: Variant = config.get_value("strengths", String(effect), missing_value)
		var maximum: float = LIGHTING_MIX_CONTROLS[effect][1]
		if not (value is int or value is float) or not is_finite(value) or value < 0. or value > maximum:
			return ERR_INVALID_DATA
		if effect == &"world_outline_width" and (value < 1. or value != roundf(value)):
			return ERR_INVALID_DATA
		if effect in SWITCH_CONTROLS and value != roundf(value):
			return ERR_INVALID_DATA
		if version < 258 and effect == &"source_grass_root_match" and level.biome_controller != null:
			value = 0.
		if version < 267 and effect == &"lantern_air" and level.biome_controller != null:
			value = 0.
		restored[effect] = float(value)
	_lighting_mix = restored
	_balanced_preview = false
	if level.biome_controller != null and config.has_section("biome"):
		level.biome_controller.apply_recipe_selection({
			"profile": config.get_value("biome", "profile", ""),
			"quality": config.get_value("biome", "quality", -1),
		})
	_refresh_lighting_mix()
	return OK

var _sabre_state := Vector4.INF

func sync_sabre_sun() -> void:
	if _flat_lab or level == null or level.look == null: return
	var mat: ShaderMaterial = level.look.player_material.sabre
	if mat == null: return
	var profile: BiomeProfile = level.biome_controller._profile if level.biome_controller != null else _biome_profile
	var state := Vector4.ZERO
	if profile != null and is_finite(profile.sabre_sun_spread) and profile.sabre_sun_spread > 0. \
			and not _balanced_preview and level.look.stage == 2 and level.view_mode == "gameplay":
		var gain := clampf(profile.sabre_sun_spread, 0., 1.) * _lighting_scale(&"sabre_sun_spread")
		# Keep the approved overhead sun and moon response intact.
		gain *= smoothstep(5., 6.5, hour) * (1. - smoothstep(17., 18.75, hour)) * smoothstep(.25, 1.8, absf(hour - 12.))
		var sun: DirectionalLight3D = level.get_node("Sun")
		var cam: Camera3D = level.get_node("Camera3D")
		if gain > 0. and sun.light_energy > 0. and sun.light_specular > 0. and sun.is_visible_in_tree() and cam.projection == Camera3D.PROJECTION_ORTHOGONAL:
			var axis := (sun.global_basis.z + cam.global_basis.z).normalized()
			if axis.is_finite() and not axis.is_zero_approx():
				state = Vector4(axis.x, axis.y, axis.z, gain)
	if state != _sabre_state:
		mat.set_shader_parameter("sabre_sun", state)
		_sabre_state = state

func _refresh_lighting_mix(changed_effect: StringName = &"") -> void:
	if changed_effect in [&"", &"sabre_sun_spread"]:
		sync_sabre_sun()
		if changed_effect != &"":
			if level.biome_controller != null: level.biome_controller.refresh()
			return
	if changed_effect in [&"lamp_highlights", &"fixed_fixture_body", &"path_fixture_shadow"] and level.biome_controller != null:
		level.biome_controller.refresh()
		return
	if changed_effect in [&"lantern", &"lantern_air", &"lantern_rise", &"lantern_terrain_shadow",
			&"portable_pool_softness", &"lantern_grass_tone", &"night_leaf_lamp_shoulder"] and level.biome_controller != null:
		level.biome_controller.refresh_player_pool()
		return
	if changed_effect in [&"portable_shadow_edge", &"portable_leaf_opening", &"portable_moon_balance"]:
		if level.biome_controller != null:
			level.biome_controller.refresh()
		return
	if changed_effect in [&"meadow_print", &"source_grass_root_match", &"grass_blade_color", &"turf_sun_balance", &"turf_shade_key"] and level.biome_controller != null:
		level.biome_controller.refresh_grass_root_contact_settings()
		return
	if changed_effect in [&"", &"ambient_tint_by_hour", &"sky_blend", &"twilight_sky_chroma", &"twilight_ambient", &"dusk_key_fade",
			&"evening_balance", &"sun_course_adjustment", &"portable_shadow_grid", &"day_shadow_shape", &"surface_sun"] \
			and level.biome_controller != null:
		level.biome_controller.refresh()
		if changed_effect != &"":
			return
	if changed_effect == &"sun_course_adjustment" and (not afternoon_lighting.active \
			or _biome_profile == null or _biome_profile.afternoon_direction_hour(hour, 1.0) == hour):
		return
	if changed_effect in [&"", &"mist_front_transfer", &"mist_midground_clearance", &"mist_depth_sampling",
			&"twilight_ground_haze", &"portable_sunlit_mist"] and level.biome_controller != null:
		level.biome_controller.refresh_mist_settings()
		if changed_effect != &"":
			return
	if changed_effect in [&"", &"foot_contact"] and level.biome_controller != null:
		level.biome_controller.refresh_sole_settings()
		if changed_effect != &"":
			return
	if changed_effect in [&"", &"actor_ground_light", &"actor_sun_return", &"actor_lamp_spread", &"actor_pool_chroma", &"survivor_lamp_wrap"] and level.biome_controller != null:
		level.biome_controller.refresh_actor_ground_settings()
		if changed_effect != &"":
			return
	if changed_effect in [&"", &"terrain_mist_visibility"] and level.biome_controller != null:
		level.biome_controller.refresh_mist_visibility()
		if changed_effect == &"terrain_mist_visibility":
			return
	if changed_effect in [&"", &"stone_foot_fill", &"stone_top_shadow_fill", &"portable_stone_penumbra",
			&"portable_terrain_irradiance", &"portable_wall_sky_tint"] and level.biome_controller != null:
		level.biome_controller.refresh_stone_lighting()
		if changed_effect != &"":
			return
	if changed_effect in [&"", &"display_edge_strength", &"night_soft_bloom"] \
			and level != null and level.biome_controller != null:
		level.biome_controller.refresh_finish_settings()
		if changed_effect != &"":
			return
	if _balanced_toggle != null:
		_balanced_toggle.set_pressed_no_signal(_balanced_preview)
	if _near_haze_toggle != null:
		_near_haze_toggle.set_pressed_no_signal(near_haze_enabled or _balanced_preview)
		_near_haze_toggle.disabled = _balanced_preview
	if _save_mix_button != null:
		_save_mix_button.disabled = _balanced_preview
	if _scene_mix_button != null:
		_scene_mix_button.disabled = _balanced_preview
	for button in _additional_mix_buttons:
		button.disabled = _balanced_preview
	for effect: StringName in _lighting_sliders:
		var slider: HSlider = _lighting_sliders[effect]
		slider.editable = not _balanced_preview and (effect not in [&"sunlit_mist", &"sunlit_mist_response"] or directional_air.available())
		if effect == &"sunlit_mist_response":
			slider.editable = slider.editable and _biome_profile != null and _biome_profile.sunlit_mist_response_by_hour != null
		if effect == &"ground_shadow_fill_reduction":
			slider.editable = _ground_shadow_fill_available()
		if effect == &"path_sun_response":
			slider.editable = _path_sun_response_available()
		if effect == &"path_sun_core":
			slider.editable = _path_sun_core_available()
		if effect == &"path_projector_lift":
			slider.editable = _path_projector_lift_available()
		if effect == &"path_shade_sky":
			slider.editable = _path_shade_sky_available()
		if effect == &"path_sky_chroma":
			slider.editable = _path_sky_chroma_available()
		if effect == &"stone_projector_lift":
			slider.editable = _stone_projector_lift_available()
		if effect == &"grass_terrace_shadow_fill":
			slider.editable = _grass_terrace_shadow_available()
		if effect == &"canopy_ground_fill":
			slider.editable = _canopy_ground_fill_available()
		if effect == &"near_wall_fill":
			slider.editable = _near_wall_fill_available()
		if effect == &"stone_wall_shadow_fill":
			slider.editable = _stone_wall_shadow_fill_available()
		if effect == &"stone_top_shadow_fill":
			slider.editable = _stone_top_shadow_fill_available()
		if effect == &"stone_foot_fill":
			slider.editable = _stone_foot_fill_available()
		if effect == &"alternate_local_mist":
			slider.editable = slider.editable and _biome_profile != null and _biome_profile.alternate_mist_by_hour != null \
				and level.alternate_mist_region != null
		if effect == &"ground_haze":
			slider.editable = slider.editable and _biome_profile != null and _biome_profile.ground_haze != null
		if effect == &"mist_sky_scatter":
			slider.editable = slider.editable and _has_mist_sky_scatter()
		if effect == &"mist_canopy_ambient":
			slider.editable = slider.editable and mist != null and mist.has_sky_field() \
				and _biome_profile != null and _biome_profile.mist_canopy_ambient_by_hour != null
		if effect == &"mist_dusk_sky_scatter":
			slider.editable = slider.editable and _has_mist_sky_scatter(true)
		if effect == &"overcast_mist_phase_color":
			slider.editable = slider.editable and _overcast_mist_phase_color_editable()
		if effect == &"mist_entry_scatter":
			slider.editable = slider.editable and mist != null and _biome_profile != null and _biome_profile.mist_entry_scatter_by_hour != null
		if effect == &"mist_entry_depth_balance":
			slider.editable = slider.editable and _mist_entry_depth_available()
		if effect == &"mist_front_transfer":
			slider.editable = _mist_front_transfer_available()
		if effect == &"mist_depth_sampling":
			slider.editable = _mist_depth_sampling_available()
		if effect == &"grove_mist_coherence":
			slider.editable = slider.editable and _biome_profile != null and _biome_profile.grove_mist_by_hour != null \
				and is_instance_valid(level.grove)
		if effect == &"mist_rear_chroma":
			slider.editable = slider.editable and _mist_rear_chroma_available()
		if effect == &"mist_rear_ambient":
			slider.editable = slider.editable and _mist_rear_ambient_available()
		if effect == &"twilight_ground_haze":
			slider.editable = slider.editable and _biome_profile != null and _biome_profile.twilight_ground_haze != null
		if effect == &"distant_terrain":
			slider.editable = slider.editable and is_instance_valid(distant_terrain.visual)
		if effect in [&"cliff_vista", &"cliff_vista_feather"]:
			slider.editable = slider.editable and is_instance_valid(distant_terrain.vista)
		if effect == &"local_diffuse_return":
			slider.editable = slider.editable and not _flat_lab and level.local_diffuse_region != null
		if effect == &"basin_diffuse_return":
			slider.editable = slider.editable and not _flat_lab and level.additional_local_diffuse_region != null
		if effect == &"basin_sunlit_mist":
			slider.editable = slider.editable and directional_air.region_available()
		if effect == &"east_sunlit_mist":
			slider.editable = slider.editable and directional_air.east_available()
		if effect in [&"dawn_sky_transition", &"night_sky_fill"]:
			slider.editable = slider.editable and sky_response.available()
		if effect == &"moon_sky_tint":
			_sync_moon_sky_tint_slider()
		if effect in [&"dawn_mist_source", &"morning_depth_scatter", &"morning_depth_optical", &"noon_depth_haze"]:
			slider.editable = slider.editable and not phase_air.anchors.is_empty()
		if effect in [&"evening_mist_profile", &"pre_twilight_air", &"pre_twilight_midair", &"twilight_depth_scatter", &"twilight_far_air", &"twilight_far_air_color", &"twilight_far_optical"]:
			slider.editable = slider.editable and not phase_air.evening_anchors.is_empty()
		if effect == &"twilight_air_handoff":
			slider.editable = slider.editable and _twilight_air_handoff_available()
		if effect == &"twilight_far_air_red":
			slider.editable = slider.editable and _biome_profile != null \
				and _biome_profile.has_twilight_far_air_red() and not phase_air.evening_anchors.is_empty()
		if effect == &"sunrise_key_response":
			slider.editable = slider.editable and key_response.sunrise_available()
		if effect == &"sunrise_elevation":
			slider.editable = slider.editable and key_response.sunrise_elevation_available() and direction_response.available()
		if effect == &"surface_sun":
			slider.editable = slider.editable and _biome_profile != null and _biome_profile.surface_sun_gain_by_hour != null
		if effect == &"surface_sky":
			slider.editable = slider.editable and _biome_profile != null and _biome_profile.surface_sky_reduction_by_hour != null
		if effect == &"dusk_key_fade":
			slider.editable = slider.editable and _dusk_key_fade_available()
		if effect == &"moon_shadow_handoff":
			slider.editable = slider.editable and _moon_shadow_handoff_available()
		if effect == &"evening_key_response":
			slider.editable = slider.editable and key_response.evening_available()
		if effect == &"evening_balance":
			slider.editable = slider.editable and _biome_profile != null and _biome_profile.has_evening_balance()
		if effect == &"afternoon_key_response":
			slider.editable = slider.editable and key_response.evening_available() \
				and _biome_profile != null and _biome_profile.afternoon_key_by_hour != null
		if effect in [&"evening_lantern", &"afternoon_lantern"]:
			slider.editable = slider.editable and point_response.evening_available()
		if effect == &"lantern_rise":
			slider.editable = slider.editable and _can_shape_lantern_rise()
		if effect == &"pre_twilight_receiver":
			slider.editable = slider.editable and sky_response.available() and not phase_air.evening_anchors.is_empty()
		if effect == &"sky_blend":
			slider.editable = slider.editable and sky_response.available() and _biome_profile != null and _biome_profile.has_sky_blend()
		if effect in [&"twilight_sky_chroma", &"twilight_ambient", &"twilight_crown"]:
			slider.editable = slider.editable and sky_response.twilight_available()
		if effect == &"dawn_canopy_response":
			slider.editable = not _balanced_preview and _dawn_canopy_available()
		if effect == &"crown_ambient_depth":
			slider.editable = slider.editable and is_instance_valid(level.grove) and level.grove.source_oaks and sky_response.available()
		if effect in [&"twilight_leaf_lamp_shoulder", &"night_leaf_lamp_shoulder"]:
			slider.editable = slider.editable and _leaf_lamp_editable(effect)
		if effect in [&"canopy_direct_softness", &"late_canopy_sun"]:
			slider.editable = slider.editable and is_instance_valid(level.grove) and level.grove.source_oaks
		if effect == &"actor_sunset_sun_shoulder":
			slider.editable = slider.editable and _actor_sunset_sun_shoulder_available()
		if effect in [&"player_sun_shoulder", &"player_sun_specular", &"player_canopy_color", &"actor_view_fill_chroma", &"actor_twilight_view_fill"]:
			slider.editable = slider.editable and level.look.player_material.available()
		if effect == &"actor_shade_sky":
			slider.editable = slider.editable and level.look.player_material.available() and _biome_profile != null and _biome_profile.actor_shade_sky_by_hour != null
		if effect == &"kai_shade_sky":
			slider.editable = slider.editable and _kai_shade_sky_editable()
		if effect == &"kai_view_fill":
			slider.editable = slider.editable and _biome_profile != null and _biome_profile.kai_view_fill_by_hour != null and level.look.player_material.available()
		if effect == &"kai_gear_lamp":
			slider.editable = slider.editable and _biome_profile != null and _biome_profile.kai_gear_lamp_compression > 0. and level.look.player_material.available()
		if effect == &"actor_return_sky":
			slider.editable = slider.editable and _biome_profile != null and _biome_profile.actor_return_sky_mix > 0. and level.look.player_material.available()
		if effect == &"sabre_sun_spread":
			slider.editable = slider.editable and _biome_profile != null and _biome_profile.sabre_sun_spread > 0. and level.look.player_material.sabre != null
		if effect == &"survivor_lamp_wrap":
			slider.editable = slider.editable and _biome_profile != null and _biome_profile.survivor_lamp_wrap > 0. and level.look.player_material.available()
		if effect in [&"kai_twilight_ground_bounce", &"valorie_twilight_ground_bounce"]:
			slider.editable = slider.editable and _twilight_ground_bounce_editable()
		if effect == &"spruce_leaf_filter":
			slider.editable = slider.editable and _spruce_leaf_filter_editable()
		if effect == &"day_path_chroma":
			slider.editable = slider.editable and _biome_profile != null and _biome_profile.day_path_chroma_by_hour != null
		if effect == &"actor_side_sky":
			slider.editable = slider.editable and level.look.player_material.available() and _biome_profile != null and _biome_profile.actor_side_sky_by_hour != null
		if effect in [&"dawn_turf_ambient", &"dawn_turf_color"]:
			slider.editable = slider.editable and sky_response.available() and plants != null and plants.grass_light.active
		if effect == &"flower_open_return":
			slider.editable = slider.editable and _biome_profile != null and _biome_profile.flower_open_return > 0. \
				and _biome_profile.flower_sun_softness > 0. \
				and plants != null and not plants.grass_light._flower_materials.is_empty()
		if effect == &"flower_shadow_return":
			slider.editable = slider.editable and _biome_profile != null and _biome_profile.flower_shadow_return > 0. \
				and plants != null and not plants.grass_light._flower_materials.is_empty()
		if effect == &"grass_step_coverage":
			slider.editable = slider.editable and plants != null and plants.grass_light.active and plants.dense_grass_review
		if effect == &"day_grass_shadow_footprint":
			slider.editable = slider.editable and plants != null and plants.grass_light.active \
				and _biome_profile != null and _biome_profile.day_grass_shadow_footprint_reduction > 0.
		if effect == &"day_grass_shadow_wind":
			slider.editable = slider.editable and plants != null and plants.grass_light.active \
				and _biome_profile != null and _biome_profile.day_grass_shadow_wind_reduction > 0.
		if effect == &"grass_direct_light":
			slider.editable = slider.editable and plants != null and plants.grass_light.active \
				and _biome_profile != null and _biome_profile.grass_direct_light_by_hour != null
		if effect == &"day_grass_sunlight_stability":
			slider.editable = slider.editable and plants != null and plants.grass_light.active \
				and _biome_profile != null and _biome_profile.day_grass_sunlight_stability > 0.
		if effect in [&"twilight_grass_albedo", &"twilight_ground_ambient", &"twilight_ground_transition", &"turf_ambient_color"]:
			slider.editable = slider.editable and sky_response.twilight_available() and plants != null and plants.grass_light.active
		if effect == &"lantern_exposure":
			slider.editable = slider.editable and _lantern_exposure_editable()
		if effect == &"lantern_terrain_shadow":
			slider.editable = slider.editable and _lantern_terrain_shadow_available()
		if effect == &"exposure_neighborhood_limit":
			slider.editable = slider.editable and _exposure_neighborhood_editable()
		if effect == &"green_shadow_exposure_trim":
			slider.editable = slider.editable and _green_shadow_exposure_editable()
		if effect == &"daylight_air_chroma":
			slider.editable = slider.editable and _daylight_air_chroma_editable()
		if effect == &"daylight_shade_retention":
			slider.editable = slider.editable and _daylight_shade_retention_editable()
		if effect == &"daylight_shadow_luminance":
			slider.editable = slider.editable and phase_finish != null and phase_finish.available()
		if effect == &"daylight_shadow_edge_contrast":
			slider.editable = slider.editable and _shadow_edge_contrast_editable()
		if effect == &"twilight_shadow_lift":
			slider.editable = slider.editable and phase_finish != null and phase_finish.available() and sky_response.twilight_available()
		if effect == &"twilight_soft_bloom":
			slider.editable = slider.editable and sky_response.twilight_available() and bloom_response.available()
		if effect == &"sculk_surface":
			slider.editable = slider.editable and sculk_surface.available(level)
		if effect in [&"forest_replay_emission", &"forest_replay_bounce"]:
			slider.editable = slider.editable and forest_replay.available(level)
		if effect == &"forest_replay_placement":
			slider.editable = slider.editable and forest_replay.available(level) and forest_replay.has_step_site(level)
		if effect == &"forest_replay_halo":
			slider.editable = slider.editable and forest_replay.available(level) and forest_replay.has_step_site(level)
		if effect == &"forest_replay_surface_bounce":
			slider.editable = slider.editable and forest_replay.surface_available(level)
		if effect in CANOPY_CUE_CONTROLS:
			slider.editable = slider.editable and _cue_control_available(effect)
		if effect == &"forest_path_placement":
			slider.editable = slider.editable and level.forest_path_light_offset.is_finite() \
				and not level.forest_path_light_offset.is_zero_approx()
		if effect == &"forest_path_lamppost":
			slider.editable = slider.editable and level.biome_path_lamp_xz.is_finite()
		if effect == &"foot_contact":
			slider.editable = slider.editable and player_contact.available()
		if effect in [&"projected_sun", &"noon_projected_sun", &"projected_sun_openings"]:
			slider.editable = slider.editable and projected_sun.available()
		if effect == &"projected_sun_position":
			slider.editable = _projected_placement_available()
		if effect == &"projected_sun_region_alignment":
			slider.editable = _projected_region_available()
		if effect == &"projected_path_recovery":
			slider.editable = _projected_path_recovery_available()
		if effect == &"projected_sun_softness":
			slider.editable = slider.editable and projected_sun.softness_available()
		if effect == &"regional_sky":
			slider.editable = _regional_sky_editable()
		if effect == &"daylight_bounce":
			slider.editable = _day_bounce_editable()
		if effect == &"day_stone_bounce_focus":
			slider.editable = _stone_bounce_focus_editable()
		if effect == &"day_grass_ground_tone":
			slider.editable = _grass_ground_tone_editable()
		if effect == &"turf_sun_balance":
			slider.editable = slider.editable and _turf_sun_chroma_available() and _biome_profile.has_turf_balance()
		if effect == &"turf_shade_key":
			slider.editable = slider.editable and _turf_shade_available()
		if effect == &"turf_sun_chroma":
			slider.editable = slider.editable and _turf_sun_chroma_available()
		if effect == &"turf_afternoon_sun_balance":
			slider.editable = slider.editable and _turf_afternoon_sun_available()
		if effect == &"day_grass_sky_height":
			slider.editable = _grass_sky_height_editable()
		if effect in [&"night_stone_blue_softness", &"dawn_stone_sky_color"]:
			slider.editable = slider.editable and sky_response.available() and level.terrain_light.installed
		if effect == &"stone_twilight_sky":
			slider.editable = level.terrain_light.stone_twilight_available()
		if effect == &"stone_dusk_sky_chroma":
			slider.editable = _stone_day_sky_editable()
		if effect == &"stone_warmth_luma_trim":
			slider.editable = slider.editable and _stone_sun_warmth_available() and _biome_profile.stone_warmth_luma_trim > 0.
		if effect == &"stone_sun_warmth":
			slider.editable = slider.editable and _stone_sun_warmth_available()
		if effect == &"stone_afternoon_spectrum":
			slider.editable = slider.editable and _stone_afternoon_spectrum_available()
		if effect == &"stone_sunset_beam":
			slider.editable = slider.editable and _stone_sunset_available()
		if effect == &"stone_diffuse_contrast":
			slider.editable = _stone_diffuse_editable()
		if effect == &"stone_day_face_fill":
			slider.editable = _stone_diffuse_editable() and _stone_detail_editable()
		if effect == &"stone_detail_softness":
			slider.editable = _stone_detail_editable()
		if effect == &"stone_texture_stability":
			slider.editable = _stone_texture_stability_available()
		if effect == &"source_grass_atlas_blend":
			slider.editable = slider.editable and _source_grass_atlas_blend_available()
		if effect == &"source_grass_top_match":
			slider.editable = slider.editable and _source_grass_top_match_available()
		if effect == &"source_grass_root_match":
			slider.editable = slider.editable and _source_grass_root_match_available()
		if effect == &"grass_blade_color":
			slider.editable = slider.editable and _grass_blade_available()
		if effect == &"source_path_atlas_blend":
			slider.editable = slider.editable and _source_ground_atlas_blend_available(&"alternate_path")
		if effect == &"source_stone_atlas_blend":
			slider.editable = slider.editable and _source_ground_atlas_blend_available(&"alternate_stone")
		if effect == &"source_path_edge_filter":
			slider.editable = slider.editable and _source_path_edge_filter_available()
		if effect == &"stone_day_sky":
			slider.editable = _stone_day_sky_editable()
		if effect == &"stone_wall_sky":
			slider.editable = _stone_day_sky_editable() and _biome_profile != null and _biome_profile.stone_wall_sky_by_hour != null
		if effect == &"stone_wall_sky_balance":
			slider.editable = _stone_day_sky_editable() and _biome_profile != null and _biome_profile.stone_wall_sky_balance_by_hour != null
		if effect == &"stone_top_sky_color":
			slider.editable = _stone_day_sky_editable() and _biome_profile != null and _biome_profile.stone_top_sky_by_hour != null
		if effect in [&"night_spatial_sky", &"night_stone_fill_balance", &"night_stone_top_cool"]:
			slider.editable = _night_sky_editable()
		if effect == &"cliff_mist":
			slider.editable = slider.editable and level != null and level.additional_mist_region != null
		if effect == &"night_cliff_mist":
			slider.editable = slider.editable and level != null and level.night_mist_region != null
		if effect in [&"daylight_haze", &"daylight_haze_spill", &"humid_depth"]:
			slider.editable = slider.editable and DepthDiffusion.supported(level.get_viewport())
		if effect == &"daylight_vignette_softness":
			slider.editable = slider.editable and _biome_profile != null and _biome_profile.daylight_vignette_reduction_by_hour != null
		var scale := _lighting_scale(effect)
		slider.set_value_no_signal(scale)
		slider.get_meta("readout").text = _mix_readout(effect, scale)
	if changed_effect == &"daylight_vignette_softness":
		if forest_active():
			_sync_atmosphere_vignette(forest.sample(hour).vignette)
		return
	if changed_effect in [&"", &"world_outline_strength", &"world_outline_width"]:
		sync_world_outline()
		if changed_effect != &"":
			return
	if changed_effect in [&"", &"stone_detail_softness", &"stone_texture_stability"]:
		_sync_stone_texture_filter()
		if changed_effect != &"":
			return
	if changed_effect in [&"", &"source_grass_atlas_blend", &"source_grass_top_match", &"source_grass_root_match", &"grass_blade_color"]:
		_sync_source_grass_atlas_blend()
		if changed_effect != &"":
			return
	if changed_effect in [&"", &"source_path_atlas_blend", &"source_stone_atlas_blend"]:
		_sync_source_ground_atlas_blend()
		if changed_effect != &"":
			return
	if changed_effect in [&"", &"source_path_edge_filter"]:
		_sync_source_path_edge_filter()
		if changed_effect == &"source_path_edge_filter":
			return
	if changed_effect in [&"projected_sun", &"noon_projected_sun", &"projected_sun_position", &"projected_sun_region_alignment", &"projected_path_recovery", &"projected_sun_softness", &"projected_sun_openings", &"sun_opening"]:
		refresh_daylight_shading()
		return
	if changed_effect == &"day_cycle_pacing":
		return
	if changed_effect == &"overcast_shadow":
		_refresh_direct_shadow_opacity()
		return
	if changed_effect in [&"", &"stone_tread_sky_headroom"]:
		_sync_stone_shelf_lighting(_stone_top_shadow_fill.x)
		if changed_effect != &"":
			return
	if changed_effect == &"":
		_sync_shadow_diffuse()
	if changed_effect in [&"shadow_diffuse_return", &"projected_shadow_fill", &"turf_cast_shade_fill", &"ground_shadow_fill_reduction", &"path_sun_response", &"path_sun_core", &"path_projector_lift", &"path_shade_sky", &"path_sky_chroma", &"stone_projector_lift", &"stone_foot_fill", &"stone_top_shadow_fill", &"stone_wall_shadow_fill", &"grass_terrace_shadow_fill", &"near_wall_fill"]:
		_sync_shadow_diffuse()
		return
	if changed_effect in [&"diffuse_openings", &"stone_shade_fill", &"stone_shade_reach", &"stone_wall_return", &"sheltered_stone_return", &"local_diffuse_return", &"basin_diffuse_return"]:
		return # Published with the final camera and sun before drawing.
	if changed_effect in [&"night_stone_blue_softness", &"dawn_stone_sky_color", &"stone_day_sky", &"stone_wall_sky",
			&"stone_wall_sky_balance", &"stone_top_sky_color"]:
		level.terrain_light.bind()
		return
	if changed_effect in [&"", &"stone_twilight_sky", &"stone_dusk_sky_chroma"]:
		level.terrain_light._refresh_stone_diffuse()
		if changed_effect != &"":
			return
	if changed_effect in [&"regional_sky", &"daylight_bounce", &"day_stone_bounce_focus", &"stone_diffuse_contrast", &"stone_day_face_fill", &"night_spatial_sky", &"night_stone_fill_balance", &"night_stone_top_cool"]:
		return # Terrain transport refreshes both receivers together.
	if changed_effect in [&"night_soft_bloom", &"twilight_soft_bloom"] and level != null:
		set_coupled_bloom(coupled_bloom)
	if changed_effect in [&"night_soft_bloom", &"twilight_soft_bloom", &"bloom_diffusion", &"daylight_bloom_diffusion", &"daylight_haze", &"daylight_haze_spill", &"humid_light", &"humid_depth", &"daylight_shade_retention", &"daylight_air_chroma"]:
		if phase_finish != null:
			phase_finish.refresh()
		return
	if changed_effect in [&"", &"spruce_leaf_filter"]:
		sync_spruce_leaf_filter()
		if changed_effect == &"spruce_leaf_filter":
			return
	if changed_effect in [&"", &"tree_wind"] and level != null and level.look != null:
		level.look._publish_crown_wind()
		if changed_effect == &"tree_wind":
			return
	if changed_effect in [&"forest_path_beam", &"lantern_grass_tone"]:
		_publish_point_cutoff()
		return
	if changed_effect in [&"forest_path_air", &"forest_path_air_beam", &"sunlit_mist", &"sunlit_mist_response",
			&"basin_sunlit_mist", &"east_sunlit_mist"]:
		return # The volume reads the live fixture and mix immediately before dispatch.
	if changed_effect in [&"", &"foot_contact"] and player_contact != null:
		player_contact.refresh()
		if changed_effect == &"foot_contact":
			return
	if changed_effect in [&"fixed_fixture_body", &"path_fixture_shadow"]:
		_sync_forest_night_lights()
		return
	if changed_effect in [&"night_glare_control", &"lamp_highlights"]:
		_refresh_lantern_glow()
		if is_instance_valid(_kai_skin) and _kai_skin.visible:
			_sync_kai_lantern_glass()
		_sync_forest_night_lights()
		if changed_effect == &"night_glare_control":
			set_coupled_bloom(coupled_bloom)
		return
	if changed_effect == &"mist_rear_ambient" and level.biome_controller != null:
		level.biome_controller._update_spatial_mist()
		return
	if changed_effect == &"mist_canopy_ambient":
		_update_mist()
		if level != null and level.biome_controller != null:
			level.biome_controller._update_spatial_mist()
		return
	if changed_effect == &"mist_depth_sampling":
		_update_mist()
		return
	if changed_effect in [&"ground_haze", &"twilight_ground_haze", &"mist_rear_chroma", &"mist_rear_ambient", &"mist_entry_scatter", &"mist_entry_depth_balance", &"mist_front_transfer", &"mist_sky_scatter", &"mist_dusk_sky_scatter", &"scatter_chroma", &"morning_depth_scatter", &"morning_depth_optical", &"noon_depth_haze", &"grove_mist_coherence"]:
		_update_mist()
		return
	if changed_effect in [&"night_path_chroma", &"source_path_chroma", &"day_path_chroma"]:
		_publish_path_chroma()
		return
	if changed_effect in [&"forest_dusk_backdrop", &"distant_terrain"]:
		_forest_hour = INF
		apply_time()
		_update_mist()
		return
	if changed_effect in [&"cliff_vista", &"cliff_vista_feather"]:
		_update_mist()
		return
	if changed_effect in [&"zoom_exposure_guide", &"zoom_exposure_blur", &"green_shadow_exposure_trim", &"exposure_neighborhood_limit", &"lantern_exposure"]:
		if phase_finish != null:
			phase_finish.refresh()
		return
	if changed_effect in [&"bark_irradiance", &"bark_diffuse_return"]:
		_sync_bark_irradiance()
		return
	if changed_effect == &"stone_twilight_color":
		_publish_stone_twilight_color()
		return
	if changed_effect in [&"twilight_shadow_color", &"cool_shadow_detail", &"daylight_shadow_grade",
			&"daylight_green_grade", &"daylight_shadow_luminance", &"daylight_shadow_edge_contrast", &"display_edge_strength"]:
		if phase_finish != null:
			phase_finish.refresh()
		return
	if changed_effect in [&"forest_accents", &"forest_daylight_accents", &"forest_path_light", &"forest_path_dusk", &"forest_path_placement", &"forest_path_lamppost", &"sculk_surface", &"forest_replay_emission", &"forest_replay_bounce", &"forest_replay_placement", &"forest_replay_surface_bounce", &"forest_replay_halo"]:
		_sync_forest_night_lights()
		return
	if changed_effect in CANOPY_CUE_CONTROLS:
		level.sync_canopy_player_cue()
		return
	if changed_effect == &"dawn_turf_color":
		_publish_dawn_turf_color()
		return
	if changed_effect == &"moon_shadow_handoff":
		var evening_turn := hour > EVENING_MOON_HOURS.x and hour < EVENING_MOON_HOURS.y
		if moonlight_enabled and ((evening_turn and _moon_shadow_handoff_available()) or _dawn_handoff_window() != Vector4.ZERO):
			_forest_hour = INF
			set_hour(hour)
		return
	if changed_effect == &"dusk_key_fade" and not _dusk_key_fade_active():
		return
	if changed_effect == &"twilight_ground_transition" and (hour <= 19.0 or hour >= 19.5 or twilight_finish_weight() <= 0.0):
		return
	if changed_effect in [&"surface_sky", &"twilight_ground_ambient", &"twilight_ground_transition", &"turf_ambient_color", &"dawn_turf_ambient"]:
		level.terrain_light.bind()
		if plants != null:
			plants.grass_light.sync()
		return
	if changed_effect == &"dawn_canopy_response":
		_sync_twilight_crown()
		_sync_canopy_direct()
		return
	if changed_effect in [&"twilight_crown", &"crown_ambient_depth", &"twilight_leaf_lamp_shoulder", &"night_leaf_lamp_shoulder"]:
		_sync_twilight_crown()
		return
	if changed_effect in [&"canopy_direct_softness", &"late_canopy_sun"]:
		_sync_canopy_direct()
		return
	if changed_effect in [&"turf_shade_key", &"turf_sun_chroma", &"turf_afternoon_sun_balance", &"turf_sun_balance"]:
		_sync_turf_sun_chroma()
		return
	if changed_effect in [&"stone_sun_warmth", &"stone_warmth_luma_trim", &"stone_afternoon_spectrum"]:
		_sync_stone_sun_warmth()
		return
	if changed_effect == &"stone_sunset_beam":
		_sync_stone_sunset_beam()
		return
	if changed_effect in [&"", &"oak_leaf_tint"]:
		_sync_oak_leaf_tint()
		if changed_effect == &"oak_leaf_tint":
			return
	if changed_effect in [&"", &"lantern_glow"]:
		_refresh_lantern_glow()
		if changed_effect == &"lantern_glow":
			return
	if not forest_active():
		return
	if changed_effect == &"surface_sun":
		var key: DirectionalLight3D = level.get_node("Sun")
		if _forest_time_matches(_environment, key):
			_apply_surface_sun(key, mist_key_energy(key.light_energy))
			_forest_energy = key.light_energy
		else:
			_forest_hour = INF
			apply_time()
		level.look._refresh_ground_bounce()
		return
	if changed_effect in [&"shadow_softness", &"overcast_shadow_softness"]:
		level.look.refresh_directional_shadow_blur(level.get_node("Sun"))
		if changed_effect == &"overcast_shadow_softness":
			refresh_daylight_shading()
		return
	if changed_effect == &"sun_pockets":
		level.look.refresh_daylight_cloud_shape()
		return
	if changed_effect == &"lantern_lift":
		_refresh_lantern_position()
		return
	if changed_effect == &"lantern_terrain_shadow":
		_sync_lantern_terrain_shadow()
		return
	if changed_effect == &"overcast_mist_phase_color":
		_update_mist()
		return
	if changed_effect in [&"near_haze", &"near_haze_depth", &"local_mist", &"alternate_local_mist", &"cliff_mist", &"night_cliff_mist", &"forest_near_scatter", &"bloom_spread", &"lantern_air", &"night_mist_light", &"night_depth_scatter", &"night_far_air", &"twilight_depth_scatter", &"twilight_far_air", &"twilight_far_air_color", &"twilight_far_optical", &"dawn_mist_source", &"evening_mist_profile", &"pre_twilight_air", &"pre_twilight_midair", &"twilight_air_handoff", &"twilight_far_air_red"]:
		_update_mist()
		return
	if changed_effect == &"pre_twilight_receiver":
		return
	if changed_effect == &"canopy_ground_fill":
		var sky := level.get_node_or_null("SpruceSkyVisibility")
		if sky != null:
			sky.refresh()
		return
	if changed_effect in [&"flower_open_return", &"flower_shadow_return", &"grass_step_coverage", &"day_grass_shadow_compactness", &"day_grass_shadow_footprint", &"day_grass_shadow_wind", &"day_grass_sunlight_stability", &"grass_direct_light"]:
		if plants != null:
			plants.grass_light.sync()
		return
	if changed_effect in [&"grass_sky", &"grass_shade_color", &"day_grass_sky_height", &"day_grass_ground_tone", &"grass_root_tone", &"grass_night_albedo", &"twilight_grass_albedo", &"grass_shadow_reach", &"spruce_sky", &"canopy_edge_fill", &"canopy_sky_color", &"canopy_edge_return", &"tree_shade"]:
		return
	if changed_effect in [&"actor_shade_sky", &"actor_side_sky", &"kai_shade_sky"]:
		if level.player_light != null:
			level.player_light.refresh_shade_sky()
		return
	if changed_effect in [&"player_sky", &"player_bounce", &"kai_ground_bounce", &"kai_twilight_ground_bounce",
			&"valorie_twilight_ground_bounce", &"kai_view_fill", &"kai_gear_lamp", &"actor_return_sky", &"survivor_lamp_wrap", &"sabre_sun_spread",
			&"player_sun_shoulder", &"actor_sunset_sun_shoulder", &"player_sun_specular", &"player_canopy_color", &"actor_view_fill_chroma", &"actor_twilight_view_fill"]:
		if level.player_light != null:
			level.player_light.refresh()
		return
	if changed_effect in [&"bloom_local_response", &"night_bloom_prefilter"]:
		set_coupled_bloom(coupled_bloom)
		return
	if changed_effect in [&"exposure", &"daylight_shadow_lift", &"twilight_shadow_lift", &"grade"]:
		if changed_effect == &"exposure":
			set_coupled_bloom(coupled_bloom)
		_apply_bounded_exposure_mix()
		if phase_finish != null:
			phase_finish.refresh()
		return
	if changed_effect == &"noon_sky_chroma" and (hour <= 10. or hour >= 15.):
		return
	if changed_effect == &"evening_balance" and (_biome_profile == null or not moonlight_enabled \
			or _biome_profile.evening_light_scale(hour, 1.) == Vector2.ONE):
		return
	if changed_effect == &"overcast_phase_color":
		if _weather_profile == null or _weather.weight <= 0. or DayNight.sample_curve(
				_weather_profile.phase_color_by_hour, hour / 24., 1.) <= 0.:
			return
	# Re-evaluate the authored preset before applying scales to prevent compounding.
	_forest_hour = INF
	apply_time()
	level.look._refresh_ground_bounce()
	if changed_effect.is_empty():
		_sync_turf_sun_chroma()
		# Undo and preset loads restore a full snapshot, including while the clock is paused.
		level.sync_canopy_player_cue()
	if changed_effect.is_empty() and plants != null and plants.grass_light != null:
		plants.grass_light.sync()
	_update_mist()
	_sync_bark_irradiance()
	if level.player_light != null:
		level.player_light.refresh_shade_sky()
	if changed_effect == &"daylight_balance" and phase_finish != null:
		phase_finish.refresh()

func _apply_direct_shadow_opacity(sun:DirectionalLight3D)->void:
	var opacity:=float(_day.sun_shadow_opacity)
	if full_direct_shadows and not is_day_anchor():
		opacity=lerpf(opacity,1.,PHASE_FINISH.phase_weight(hour))
	opacity *= _lighting_scale(&"shadow")
	sun.shadow_opacity = _weather.shadow_opacity(_weather_profile, opacity, hour,
		0. if _balanced_preview else _lighting_scale(&"overcast_shadow"))
	_forest_shadow_opacity=sun.shadow_opacity

func terrain_ambient_reference()->Color:
	if forest_active() and atmosphere_review in ["lighting","combined"] and not _forest_expected.is_empty():return _day.ambient_light_color
	return Color(-1,-1,-1)

func forest_spatial_sky_context()->bool:
	return forest_active() and atmosphere_review in ["lighting","combined"] and not _forest_expected.is_empty()

func terrain_ambient_matches(color:Color,source:Color)->bool:
	return terrain_ambient_reference().is_equal_approx(source) and _forest_expected.get("ambient_light_color")==color

func _apply_forest_dusk_backdrop(env: Environment) -> void:
	if _flat_lab or _balanced_preview or atmosphere_review != "combined" \
			or level.view_mode != "gameplay" or env.background_mode != Environment.BG_COLOR:
		return
	# This is the solid clear beyond world geometry, with its own luminance.
	var phase := smoothstep(17., 18.5, hour) * (1. - smoothstep(19.5, 21., hour))
	var weight := phase * _lighting_scale(&"forest_dusk_backdrop")
	if weight > 0.:
		var linear := env.fog_light_color.srgb_to_linear()
		var backdrop := Color(.34 * linear.r, .34 * linear.g, .34 * linear.b)
		env.background_color = env.background_color.lerp(backdrop, weight)

func _sync_atmosphere_vignette(strength: float) -> void:
	if _vignette == null:
		return
	if atmosphere_review == "combined" and not _balanced_preview and _biome_profile != null:
		strength *= _biome_profile.daylight_vignette_scale(hour, _lighting_scale(&"daylight_vignette_softness"))
	_vignette.material.set_shader_parameter("strength", strength)

func _uses_shadow_grid(sun: DirectionalLight3D) -> bool:
	return not _flat_lab and _biome_profile != null \
		and RenderSettings.supports_shadow_grid(sun, _biome_profile.shadow_grid_roll_by_hour) \
		and RenderingServer.get_current_rendering_method() == &"mobile" and RenderingServer.get_rendering_device() != null

func _apply_forest(env:Environment,sun:DirectionalLight3D)->void:
	_forest_medium_key_energy = -1.
	afternoon_lighting.active=false
	key_response_active=false
	sunrise_elevation_active = false
	key_direction_active=false
	sky_response_active=false
	var p:=forest.sample(hour)
	if captured_lantern_dawn and point_response.dawn_available() and hour < 12. and p.player_light_weight > 0.:
		# Hold the last measured dawn sample until the authored morning reaches zero.
		# Falling back just after the final anchor briefly relights the lamp.
		var source_hour := minf(hour, point_response.dawn_profile.latest_source_hour)
		var source:Dictionary=phase_air.sample(source_hour)
		if not source.is_empty():
			# Use the captured transition fraction, independent of the user's fog slider.
			p.player_light_weight=point_response.dawn_gain(source_hour,source.density_ratio,p.player_light_weight)
	if not _balanced_preview and atmosphere_review == "combined":
		var evening_mix := _lighting_scale(&"evening_lantern")
		p.player_light_weight = point_response.evening_lantern_energy(hour, p.player_light_weight,
			evening_mix, _evening_lantern_bounds)
		if hour > 12. and hour < point_response.EVENING_HOURS[1]:
			var end_hour: float = point_response.EVENING_HOURS[1]
			var endpoint := point_response.evening_lantern_energy(end_hour,
				forest.sample(end_hour).player_light_weight, evening_mix, _evening_lantern_bounds)
			var lamp_hour := hour
			if hour > point_response.EVENING_START and hour < point_response.EVENING_HOURS[0] and _can_shape_lantern_rise():
				lamp_hour = _biome_profile.lantern_sample_hour(hour, _lighting_scale(&"lantern_rise"))
			p.player_light_weight = point_response.afternoon_lantern_energy(lamp_hour, p.player_light_weight,
				_lighting_scale(&"afternoon_lantern"), endpoint)
	# Clock accumulation can leave ~1e-13 energy at an off anchor. A positive
	# value would still start the mesh animation and reserve a shadow atlas.
	if p.player_light_weight < 1e-12:
		p.player_light_weight = 0.
	if atmosphere_review in ["lighting","combined"]:
		var linear:=env.ambient_light_color.srgb_to_linear();var source:=Vector3(linear.r,linear.g,linear.b)
		var tinted:Vector3=source*p.ambient_tint;var luma:=Vector3(.2126,.7152,.0722)
		tinted*=source.dot(luma)/maxf(tinted.dot(luma),.000001)
		env.ambient_light_color=Color(tinted.x,tinted.y,tinted.z).linear_to_srgb()
		env.ambient_light_energy*=p.ambient_energy_scale
		_apply_captured_sky(env)
		_apply_sky_chroma(env)
		_apply_noon_sky_chroma(env)
		_apply_twilight_sky(env)
		var key:=sun.light_color.srgb_to_linear();var rgb:Vector3=Vector3(key.r,key.g,key.b)*p.key_color_scale
		var peak:=maxf(1.,maxf(rgb.x,maxf(rgb.y,rgb.z)))
		sun.light_color=Color(rgb.x/peak,rgb.y/peak,rgb.z/peak).linear_to_srgb();sun.light_energy*=p.key_scale*peak
		if gentle_noon:sun.light_energy*=noon_direct_scale(hour)
		_apply_captured_key(sun)
		_apply_captured_direction(sun)
		env.ambient_light_energy *= _lighting_scale(&"sky") * _night_sky_fill_multiplier()
		var evening := Vector2.ONE
		if _biome_profile != null and not _balanced_preview:
			if moonlight_enabled:
				evening = _biome_profile.evening_light_scale(hour, _lighting_scale(&"evening_balance"))
				env.ambient_light_energy *= evening.y
			env.ambient_light_energy *= _biome_profile.ambient_hour_scale(hour, _lighting_scale(&"ambient_by_hour"))
		if sky_response_active:
			env.ambient_light_energy *= lerpf(1.0, .75, _lighting_scale(&"twilight_ambient") * twilight_finish_weight())
		var dawn := _dawn_handoff_window()
		var dawn_mix := clampf(_lighting_scale(&"moon_shadow_handoff"), 0., 1.) if dawn != Vector4.ZERO else 0.
		_apply_key_mix(sun, dawn, dawn_mix, evening.x)
		_apply_sunrise_key(sun)
		if dawn_mix > 0.:
			sun.light_energy *= _dawn_beam_gain(dawn, dawn_mix)
		_apply_sunrise_elevation(sun)
		afternoon_lighting.apply(sun)
		# Apply only after the direction adapters have rebuilt the key from the day anchor.
		if not _balanced_preview and _uses_shadow_grid(sun):
			var roll := RenderSettings.shadow_roll_degrees(_biome_profile.shadow_grid_roll_by_hour,
				hour / 24., _lighting_scale(&"portable_shadow_grid"))
			if roll != 0.:
				sun.rotation_degrees.z += roll
		# In full shade, block the direct beam and leave ambient fill to its own path.
		_apply_direct_shadow_opacity(sun)
		if _player_light!=null:
			var warm:Vector3=p.player_light_color
			_player_light.light_color=Color(warm.x,warm.y,warm.z);_player_light.light_energy=p.player_light_weight
			_player_light.light_energy *= _lighting_scale(&"lantern")
			_player_light.visible=_player_light.light_energy>0.
	if atmosphere_review in ["haze","combined"]:
		p.fog_opacity *= _lighting_scale(&"fog")
		p.volume_density *= _lighting_scale(&"fog")
		var fog:Vector3=p.fog_color
		RenderSettings.apply_depth_fog(env, Color(fog.x, fog.y, fog.z), p.fog_opacity, p.fog_begin, p.fog_end)
		env.fog_light_energy *= _lighting_scale(&"scatter")
		env.fog_depth_curve=FOREST_FOG_DEPTH_CURVE
		RenderSettings.apply_grade(env, float(_day.adjustment_contrast) * p.contrast_scale,
			env.adjustment_saturation * p.saturation_scale)
		RenderSettings.apply_bloom(env, true, float(_day.glow_intensity) * p.glow_scale * _lighting_scale(&"bloom"),
			float(_day.glow_bloom) * p.bloom_scale, FOREST_GLOW_THRESHOLD)
	if _vignette!=null:
		_vignette.visible=atmosphere_review in ["haze","combined"]
	_sync_atmosphere_vignette(p.vignette)
	_apply_forest_dusk_backdrop(env)
	if atmosphere_review in ["lighting", "combined"]:
		_weather.apply_lighting(_weather_profile, sun, env, hour, _lighting_scale(&"overcast_phase_color"))
		if _biome_profile != null and not _balanced_preview and not _flat_lab:
			if sky_response_active and atmosphere_review == "combined" and sky_response.twilight_available():
				env.ambient_light_color = _biome_profile.twilight_ambient_color(hour, env.ambient_light_color,
					_lighting_scale(&"twilight_ambient"), _weather.weight if _weather_profile != null else 0.)
			env.ambient_light_color = _biome_profile.tint_ambient(hour, env.ambient_light_color,
				_lighting_scale(&"ambient_tint_by_hour"))
			if moonlight_enabled:
				env.ambient_light_color = _biome_profile.evening_sky_color(hour, env.ambient_light_color,
					_lighting_scale(&"evening_balance"))
				if sky_response_active and atmosphere_review == "combined":
					var balance := _biome_profile.moon_balance_weight(hour, _lighting_scale(&"moon_sky_tint"))
					env.ambient_light_color = BiomeProfile.moon_light_color(env.ambient_light_color,
						_biome_profile.moon_sky_rgb, balance)
		if _flat_lab and _lab_sky_profile != null and moonlight_enabled and not _balanced_preview:
			var sky_mix := _lab_sky_profile.moon_balance_weight(hour, 1.)
			if sky_mix > 0.:
				env.ambient_light_color = BiomeProfile.moon_light_color(env.ambient_light_color,
					_lab_sky_profile.moon_sky_rgb, sky_mix)
		_apply_surface_sun(sun, sun.light_energy)
	if atmosphere_review in ["haze", "combined"]:
		if _weather.weight > 0.:
			_weather.apply_air(_weather_profile, env, _lighting_scale(&"fog"))
			p.fog_opacity = env.fog_density
		if spatial_mist and mist != null and mist.failure().is_empty() and mist.effect.snapshot().ready:
			env.fog_density = 0.
	if not env.fog_enabled:
		env.background_color = RenderSettings.mobile_clear_color(env, env.background_color)
	_applied_weather_weight = _weather.weight
	_forest_expected.clear()
	for field:String in ENV_FIELDS:_forest_expected[field]=env.get(field)
	_forest_sun=sun.light_color;_forest_energy=sun.light_energy;_forest_hour=hour
	_forest_shadow_opacity=sun.shadow_opacity
	_mist_sample=p
	_refresh_lantern_glow()
	_sync_distant_terrain()
	_sync_canopy_direct()

func begin_environment_edit()->void:
	if not private_primary or _day.is_empty():return
	if _environment_edit_depth==0:_restore_day()
	_environment_edit_depth+=1

func end_environment_edit()->void:
	if _environment_edit_depth==0:return
	_environment_edit_depth-=1
	if _environment_edit_depth==0 and level.look.stage==2:
		_capture_day();apply_time()

func set_hour(value:float)->void:
	if not is_finite(value):
		return
	if is_finite(_queued_hour):
		_queued_hour = INF
		phase_finish.cancel_hour_change()
	hour=fposmod(value,24.)
	if not _flat_lab and level != null and level.get("biome_controller") != null:
		level.biome_controller.refresh()
		return
	apply_time()
	if _flat_lab:
		_publish_dawn_turf_color()
		_update_mist()
	elif level!=null:
		level.look._refresh_ground_bounce()

func next_shortcut_hour() -> float:
	return DayNight.next_hour(_queued_hour if is_finite(_queued_hour) else hour, TIME_SHORTCUT_HOURS)

func _choose_hour(value: float) -> void:
	if not is_finite(value):
		return
	var previous := _queued_hour if is_finite(_queued_hour) else hour
	if not is_equal_approx(previous, value):
		_settings.remember_edit(_choose_hour.bind(previous))
	if not _flat_lab and phase_finish != null and is_processing() and phase_finish.prepare_hour_change(value):
		_queued_hour = value
		return
	set_hour(value)

func _publish_path_chroma() -> void:
	if level == null or level.look == null:
		return
	var strength := 0.0
	if forest_active() and atmosphere_review in ["lighting", "combined"]:
		strength = moonlight_weight(hour) * _lighting_scale(&"night_path_chroma")
	level.look.set_night_path_chroma(strength)
	var atlas_gain := 0.0
	if forest_active() and atmosphere_review == "combined" and not _balanced_preview:
		atlas_gain = maxf(moonlight_weight(hour), _twilight_window()) * _lighting_scale(&"source_path_chroma")
		if _biome_profile != null:
			var day_gain := clampf(DayNight.sample_curve(_biome_profile.day_path_chroma_by_hour, hour / 24., 0.), 0., 1.)
			atlas_gain = lerpf(atlas_gain, 1., day_gain * _lighting_scale(&"day_path_chroma"))
	level.look.set_source_path_chroma(atlas_gain)

func twilight_color_weight() -> float:
	if not forest_active() or atmosphere_review != "combined" or _balanced_preview:
		return 0.0
	var dawn := smoothstep(4.5, 5.5, hour) * (1.0 - smoothstep(5.5, 8.0, hour))
	var dusk := smoothstep(16.5, 19.0, hour) * (1.0 - smoothstep(19.0, 20.75, hour))
	return dawn + dusk

func shadow_color_detail_weight() -> float:
	var twilight := twilight_color_weight() * _lighting_scale(&"twilight_shadow_color")
	var strength := _lighting_scale(&"cool_shadow_detail")
	if strength <= 0.0 or not forest_active() or atmosphere_review != "combined" or _balanced_preview:
		return twilight
	var daylight := 0.70 * _balanced_daylight_weight()
	var night := 0.40 * moonlight_weight(hour)
	var phase_target := PHASE_FINISH.phase_weight(hour) * maxf(daylight, night)
	# Share the existing correction so overlapping time windows cannot stack.
	return lerpf(twilight, maxf(twilight, phase_target), strength)

func _daylight_grade_phase() -> float:
	if _biome_profile == null or _balanced_preview or not forest_active() or atmosphere_review != "combined":
		return 0.
	var weight := DayNight.sample_curve(_biome_profile.shadow_grade_recovery_by_hour, hour / 24., 0.)
	return clampf(weight, 0., 1.)

func daylight_shadow_grade_weight() -> float:
	return _daylight_grade_phase() * _lighting_scale(&"daylight_shadow_grade")

func green_shadow_exposure_trim() -> float:
	if _biome_profile == null or _balanced_preview or level.look.stage != 2 or atmosphere_review != "combined":
		return 0.
	var phase := DayNight.sample_curve(_biome_profile.shadow_grade_recovery_by_hour, hour / 24., 0.)
	return clampf(phase, 0., 1.) * _biome_profile.green_shadow_exposure_trim * _lighting_scale(&"green_shadow_exposure_trim")

func daylight_exposure_neighborhood_weight() -> float:
	if _biome_profile == null or _balanced_preview:
		return 0.
	var time := fposmod(hour, 24.)
	var daylight := smoothstep(5.5, 7., time) * (1. - smoothstep(17.5, 19.5, time))
	var away_from_noon := smoothstep(.25, 3.4, absf(time - 12.))
	return _lighting_scale(&"exposure_neighborhood_limit") * daylight * away_from_noon

func _can_shape_lantern_rise() -> bool:
	# The reference path must not move any measured key or change the off interval.
	return _biome_profile != null and _biome_profile.has_lantern_rise() and point_response.evening_available() \
		and _biome_profile.lantern_rise_hours.x >= point_response.EVENING_START \
		and _biome_profile.lantern_rise_hours.y <= point_response.EVENING_HOURS[0]

func lantern_exposure_configured() -> bool:
	return _biome_profile != null and _biome_profile.lantern_exposure > 0. \
		and not _balanced_preview and not _flat_lab and lantern_overhead and level.view_mode == "gameplay" \
		and is_instance_valid(_player_light) and _lighting_scale(&"lantern_exposure") > 0. \
		and _lighting_scale(&"lantern") > 0.

func lantern_exposure_amount() -> float:
	if not lantern_exposure_configured() or not _player_light.visible:
		return 0.
	return _biome_profile.lantern_exposure * _lighting_scale(&"lantern_exposure") \
		* smoothstep(.25, .65, _player_light.light_energy)

func _lantern_exposure_editable() -> bool:
	return _biome_profile != null and _biome_profile.lantern_exposure > 0. \
		and not _flat_lab and DepthDiffusion.supported(level.get_viewport()) \
		and phase_finish != null and phase_finish.available()

func _exposure_neighborhood_editable() -> bool:
	return _biome_profile != null and maxf(_biome_profile.exposure_neighborhood_limit, \
		_biome_profile.exposure_sun_shadow_retention) > 0. \
		and phase_finish != null and phase_finish.available()

func _green_shadow_exposure_editable() -> bool:
	return _biome_profile != null and _biome_profile.green_shadow_exposure_trim > 0. \
		and phase_finish != null and phase_finish.available()

func daylight_air_chroma() -> float:
	if _balanced_preview or _biome_profile == null:
		return 0.
	return _biome_profile.daylight_air_chroma * _lighting_scale(&"daylight_air_chroma")

func _daylight_air_chroma_editable() -> bool:
	return _biome_profile != null and _biome_profile.daylight_air_chroma > 0. \
		and DepthDiffusion.supported(level.get_viewport()) and phase_finish != null and phase_finish.available()

func daylight_shade_retention() -> float:
	if _balanced_preview or _biome_profile == null:
		return 0.
	return _biome_profile.daylight_shade_retention * _lighting_scale(&"daylight_shade_retention")

func _daylight_shade_retention_editable() -> bool:
	return _biome_profile != null and _biome_profile.daylight_shade_retention > 0. \
		and DepthDiffusion.supported(level.get_viewport()) and phase_finish != null and phase_finish.available()

func daylight_shadow_luminance() -> float:
	if _biome_profile == null:
		return 0.
	return _daylight_grade_phase() * _biome_profile.daylight_shadow_luminance_scale * _lighting_scale(&"daylight_shadow_luminance")

func daylight_shadow_edge_contrast() -> float:
	if _biome_profile == null:
		return 0.
	return _daylight_grade_phase() * _biome_profile.daylight_shadow_edge_contrast \
		* _lighting_scale(&"daylight_shadow_edge_contrast")

func _shadow_edge_contrast_editable() -> bool:
	return _biome_profile != null and _biome_profile.daylight_shadow_edge_contrast > 0. \
		and phase_finish != null and phase_finish.available() and DepthDiffusion.supported(level.get_viewport())

func daylight_green_grade_weight() -> float:
	if _biome_profile == null:
		return 0.
	return _daylight_grade_phase() * _biome_profile.daylight_green_grade_scale * _lighting_scale(&"daylight_green_grade")

func zoom_exposure_blur_weight(zoom: float) -> float:
	if _biome_profile == null:
		return 0.
	var daylight := _daylight_grade_phase() * _biome_profile.zoom_exposure_blur_strength
	var night := 0.
	if not _flat_lab and not _balanced_preview and atmosphere_review == "combined" \
			and level.view_mode == "gameplay":
		# At very wide zoom, the finer kernel reacts too strongly to the canopy.
		var falloff := 1. - smoothstep(26., 29., zoom)
		var phase := DayNight.sample_curve(_biome_profile.night_zoom_exposure_blur_by_hour, hour / 24., 0.)
		night = clampf(phase, 0., 1.) * falloff
	return maxf(daylight, night) * _lighting_scale(&"zoom_exposure_blur")

func zoom_exposure_blur_scale(zoom: float) -> float:
	var existing := lerpf(1., 18. / clampf(zoom, 18., 26.), zoom_exposure_blur_weight(zoom))
	if _biome_profile == null or _balanced_preview or _flat_lab or atmosphere_review != "combined":
		return existing
	var track := _biome_profile.daylight_zoom_exposure_footprint_by_hour
	var phase := DayNight.sample_curve(track, fposmod(hour, 24.) / 24., 0.)
	var window := smoothstep(20., 26., zoom) * (1. - smoothstep(31., 38., zoom))
	var reference := _biome_profile.zoom_exposure_reference_size
	var footprint := clampf(reference / maxf(reference, zoom), .5, existing)
	return lerpf(existing, footprint, window * phase * _lighting_scale(&"zoom_exposure_blur"))

func _publish_stone_twilight_color() -> void:
	if level != null and level.look != null:
		level.look.set_stone_twilight_color(twilight_color_weight() * _lighting_scale(&"stone_twilight_color"))

func keep_unlit_fixtures(profile: BiomeProfile) -> bool:
	return profile != null and profile.keep_unlit_fixtures and not _balanced_preview \
		and _lighting_scale(&"fixed_fixture_body") == 1.

func _sync_forest_night_lights() -> void:
	if level == null:
		return
	var phase := 0.0
	var day := 0.0
	var replay_phase := 0.0
	var path_phase := 0.0
	var keep_unlit := false
	var night_strength := _lighting_scale(&"forest_accents")
	var day_strength := _lighting_scale(&"forest_daylight_accents")
	var sculk_strength := _lighting_scale(&"sculk_surface")
	if forest_active() and unavailable_reason.is_empty() and atmosphere_review == "combined" and level.grove != null and level.grove.spruce_visible():
		# The first clock tick outside Noon should only reveal an already prepared batch.
		if day_strength > 0.0 or night_strength > 0.0:
			forest_accents.prepare(level)
		if sculk_strength > 0.0 and not _balanced_preview:
			sculk_surface.prepare(level)
		phase = moonlight_weight(hour)
		day = PHASE_FINISH.phase_weight(hour) * _balanced_daylight_weight()
		path_phase = phase
		if not _balanced_preview:
			keep_unlit = keep_unlit_fixtures(_biome_profile)
			replay_phase = forest_replay.evening_weight(hour)
			path_phase = forest_path_light.dusk_phase(hour, phase, _lighting_scale(&"forest_path_dusk"))
	if day > 0.0 and day_strength > 0.0:
		forest_accents.update(level, day, day_strength)
	else:
		forest_accents.update(level, phase, night_strength)
	var sculk_phase := phase if _biome_profile != null and _biome_profile.sculk_surface_night_only else maxf(day, phase)
	sculk_surface.update(level, 0. if _balanced_preview else sculk_phase, sculk_strength)
	var compression := _lamp_compression()
	forest_replay.update(level, replay_phase, _lighting_scale(&"forest_replay_emission"),
		_lighting_scale(&"forest_replay_placement") == 1., _lighting_scale(&"forest_replay_halo") * lerpf(1.0, .67, _night_glare_weight()),
		compression, keep_unlit)
	if _point_kernel_owner != null and _point_kernel_owner.get_ref() == self:
		forest_replay.publish_bounce(_lighting_scale(&"forest_replay_bounce"))
		forest_replay.publish_surface(level, _lighting_scale(&"forest_replay_surface_bounce"))
	var offset: Vector2 = level.forest_path_light_offset if _lighting_scale(&"forest_path_placement") == 1. else Vector2.ZERO
	var lamp_wanted: bool = private_primary and level.look.stage == 2 and forest.available() and atmosphere_review == "combined" \
		and unavailable_reason.is_empty() and _lighting_scale(&"forest_path_lamppost") == 1. and level.biome_path_lamp_xz.is_finite()
	var lamp_phase := 0.
	if lamp_wanted and _biome_profile != null:
		var curve_phase := DayNight.sample_curve(_biome_profile.path_fixture_by_hour, hour / 24., 0.)
		lamp_phase = maxf(phase, curve_phase * _lighting_scale(&"forest_path_dusk"))
	var strength := _lighting_scale(&"forest_path_light")
	var prior_lamp_lit := is_instance_valid(path_lamppost.light) and path_lamppost.light.light_energy > 0.
	var lamp_active := path_lamppost.update(level, lamp_wanted, lamp_phase, strength, compression)
	if not _flat_lab and level.biome_controller == null and is_finite(level.biome_path_lamp_probe_y):
		apply_fixture_shadow(path_lamppost.light, _biome_profile.path_fixture_shadow \
			if lamp_active and _biome_profile != null and not _balanced_preview else 0.)
	var old_fixture_changed := forest_path_light.update(level, 0. if lamp_active else path_phase, strength,
		offset, forest_path_light.ANCHOR, keep_unlit and not lamp_active)
	if old_fixture_changed or prior_lamp_lit != (lamp_active and path_lamppost.light.light_energy > 0.):
		_publish_point_cutoff()

func sync_world_outline() -> void:
	if level == null or level.look == null:
		return
	var strength := _lighting_scale(&"world_outline_strength")
	if level.look.stage != 2 or _balanced_preview:
		strength = 0.
	level.look.set_terrain_outline(strength, _lighting_scale(&"world_outline_width"))

func _forest_time_matches(env: Environment, sun: DirectionalLight3D) -> bool:
	if _forest_hour != hour or _applied_weather_weight != _weather.weight or _forest_expected.is_empty() \
			or sun.light_color != _forest_sun or sun.light_energy != _forest_energy or sun.shadow_opacity != _forest_shadow_opacity:
		return false
	for field: String in _forest_expected:
		if env.get(field) != _forest_expected[field]:
			return false
	return true

func apply_time(reuse_current_forest := false) -> void:
	if (not private_primary and not _flat_lab) or level==null or level.look==null:
		sky_response_active=false;key_direction_active=false;return
	var env: Environment = level.get_node("WorldEnvironment").environment
	var sun: DirectionalLight3D = level.get_node("Sun")
	if reuse_current_forest and is_processing() and level.look.stage == 2 and env == _environment \
			and forest_active() and _forest_time_matches(env, sun):
		# These consumers need the final sun direction or camera pose for this frame.
		projected_sun.update_contrast_direction(sun.global_basis.z)
		_sync_distant_terrain()
		_sync_canopy_direct()
		return
	_sync_stone_texture_filter()
	_sync_source_grass_atlas_blend()
	_sync_source_ground_atlas_blend()
	refresh_daylight_shading()
	if not _flat_lab:
		_sync_distant_terrain()
		_publish_path_chroma()
		_publish_stone_twilight_color()
		_sync_twilight_crown()
		if _biome_profile != null and _biome_profile.spruce_leaf_minification_by_hour != null:
			sync_spruce_leaf_filter()
		if level.grove != null and level.grove.spruce_gap_coverage_available():
			var amount := 1.0
			if _biome_profile != null:
				amount = DayNight.sample_curve(_biome_profile.spruce_gap_coverage_by_hour, hour / 24., 1.)
			level.grove.set_spruce_gap_coverage_weight(clampf(amount, 0., 1.))
		_sync_forest_night_lights()
		_publish_dawn_turf_color()
	if level.look.stage!=2:
		afternoon_lighting.active=false
		_sync_canopy_direct()
		key_response_active=false
		key_direction_active=false
		sky_response_active=false
		if _time_applied:
			_refresh_lantern_glow()
		_time_applied=false;_forest_expected.clear()
		if _vignette!=null:_vignette.hide()
		if _player_light!=null:_player_light.hide()
		return
	if env!=_environment:_capture_day()
	var use_forest:=forest_active()
	if not use_forest:
		afternoon_lighting.active=false
	level.look.refresh_directional_shadow_blur(sun)
	level.look.refresh_daylight_cloud_shape()
	if use_forest and _forest_time_matches(env, sun):
		_sync_canopy_direct()
		return
	if not use_forest:
		_refresh_lantern_glow()
	if _time_applied:_restore_day()
	if is_day_anchor() and (use_forest or _weather.weight <= 0.):
		if use_forest:
			# The captured noon baseline already stores a display-compensated clear
			# when H is off. Start the weather blend with the original sky.
			if not env.fog_enabled and level.look.atmosphere_review_active():
				env.background_color = level.look.ATMOSPHERE_BACKDROP
			_apply_forest(env, sun)
			_time_applied = true
		else:_sync_canopy_direct()
		return
	var p:Dictionary=palette.sample(hour);var noon:Dictionary=palette.sample(12.)
	RenderSettings.apply_lighting(sun, env, p, noon, _day.sun_rotation, _day.sun_color,
		_day.sun_energy, _day.ambient_light_color, _day.ambient_light_energy)
	env.background_color=p.sky
	env.tonemap_exposure=float(_day.tonemap_exposure)*float(p.exposure)/float(noon.exposure)
	env.adjustment_saturation=float(_day.adjustment_saturation)*float(p.saturation)/float(noon.saturation)
	env.fog_light_color=p.fog
	env.fog_density=float(_day.fog_density)*float(p.fog_amount)/float(noon.fog_amount)
	if use_forest:
		_apply_forest(env,sun)
	else:
		_weather.apply_lighting(_weather_profile, sun, env, hour, _lighting_scale(&"overcast_phase_color"))
		_weather.apply_air(_weather_profile, env, _lighting_scale(&"fog"))
		if not env.fog_enabled:
			env.background_color = RenderSettings.mobile_clear_color(env, env.background_color)
		_sync_canopy_direct()
	_time_applied=true

func compare_baseline()->void:
	# Day is restored before changing owners. Time preview is intentionally paused
	# in baseline, and resumes at the chosen hour after restoring the combined look.
	if level.look.stage==2:
		var saved:=hour;hour=12.;apply_time();hour=saved
		level.look.set_stage(0)
	else:
		level.look.set_stage(2);_capture_day();apply_time()

func _compare_from_settings() -> void:
	_settings.remember_edit(_restore_comparison_stage.bind(int(level.look.stage)))
	compare_baseline()

func _restore_comparison_stage(previous: int) -> void:
	if previous == level.look.stage:
		return
	if previous == 2 or level.look.stage == 2:
		compare_baseline()
	if previous != level.look.stage:
		level.look.set_stage(previous)

func _update_shape_control()->void:
	var sun_course: HSlider = _lighting_sliders.get(&"sun_course_adjustment")
	if sun_course != null:
		sun_course.editable = not _balanced_preview and level.look.stage == 2 and captured_key_direction \
			and atmosphere_review == "combined" and afternoon_lighting.ready
	_sync_turf_sun_controls()
	var luma_trim: HSlider = _lighting_sliders.get(&"stone_warmth_luma_trim")
	if luma_trim != null:
		luma_trim.editable = not _balanced_preview and _stone_sun_warmth_available() and _biome_profile.stone_warmth_luma_trim > 0.
	var stone_warmth: HSlider = _lighting_sliders.get(&"stone_sun_warmth")
	if stone_warmth != null:
		stone_warmth.editable = not _balanced_preview and _stone_sun_warmth_available()
	var stone_spectrum: HSlider = _lighting_sliders.get(&"stone_afternoon_spectrum")
	if stone_spectrum != null:
		stone_spectrum.editable = not _balanced_preview and _stone_afternoon_spectrum_available()
	var lantern_exposure_slider: HSlider = _lighting_sliders.get(&"lantern_exposure")
	if lantern_exposure_slider != null:
		lantern_exposure_slider.editable = not _balanced_preview and _lantern_exposure_editable()
	var neighborhood: HSlider = _lighting_sliders.get(&"exposure_neighborhood_limit")
	if neighborhood != null:
		neighborhood.editable = not _balanced_preview and _exposure_neighborhood_editable()
	var green_shadow: HSlider = _lighting_sliders.get(&"green_shadow_exposure_trim")
	if green_shadow != null:
		green_shadow.editable = not _balanced_preview and _green_shadow_exposure_editable()
	var air_chroma: HSlider = _lighting_sliders.get(&"daylight_air_chroma")
	if air_chroma != null:
		air_chroma.editable = not _balanced_preview and _daylight_air_chroma_editable()
	var shade_retention: HSlider = _lighting_sliders.get(&"daylight_shade_retention")
	if shade_retention != null:
		shade_retention.editable = not _balanced_preview and _daylight_shade_retention_editable()
	for effect: StringName in [&"daylight_haze", &"daylight_haze_spill", &"humid_depth"]:
		var depth_slider: HSlider = _lighting_sliders.get(effect)
		if depth_slider != null:
			depth_slider.editable = not _balanced_preview and DepthDiffusion.supported(level.get_viewport())
	if _lantern_dawn_toggle!=null:
		_lantern_dawn_toggle.disabled=not point_response.dawn_available() or phase_air.anchors.is_empty() or not forest.available()
		_lantern_dawn_toggle.set_pressed_no_signal(captured_lantern_dawn)
	if _player_source_toggle!=null and level.player_light!=null:
		_player_source_toggle.disabled=not level.player_light.source_field.available()or not captured_sky_response
		_player_source_toggle.set_pressed_no_signal(level.player_light.source_field_enabled)
	if _direction_toggle!=null:
		_direction_toggle.disabled=not direction_response.available()or not forest.available()
		_direction_toggle.set_pressed_no_signal(captured_key_direction)
	if _key_response_toggle!=null:
		_key_response_toggle.disabled=not key_response.available()or not forest.available()
		_key_response_toggle.set_pressed_no_signal(captured_key_response)
	if _soft_source_toggle!=null:
		_soft_source_toggle.disabled=not point_response.soft_available()or not forest.available()or not source_point_cutoff or not noninverse_player_light or not _point_receiver_scope()
		_soft_source_toggle.set_pressed_no_signal(player_soft_source)
	if _point_cutoff_toggle!=null:
		_point_cutoff_toggle.disabled=not point_response.kernel_available()or not forest.available()or not noninverse_player_light or not _point_receiver_scope()
		_point_cutoff_toggle.set_pressed_no_signal(source_point_cutoff)
	if _warm_kernel_toggle!=null:
		_warm_kernel_toggle.disabled=not point_response.kernel_available()or not forest.available()or not noninverse_player_light
		_warm_kernel_toggle.set_pressed_no_signal(source_warm_light)
	if _point_response_toggle!=null:
		_point_response_toggle.disabled=not point_response.available()or not forest.available()
		_point_response_toggle.set_pressed_no_signal(noninverse_player_light)
	if _shape_toggle==null:return
	var effect=level.look._exposure_effect if level!=null and level.look!=null else null
	_shape_toggle.disabled=effect==null or not effect.has_method("multiscale_available")or not effect.multiscale_available()or not level.look.local_exposure_active()
	_shape_toggle.set_pressed_no_signal(source_bloom_shape)

func _regional_sky_editable() -> bool:
	return not _balanced_preview and level != null and level.terrain_light != null and level.terrain_light.regional_sky_available()

func _night_sky_editable() -> bool:
	return not _balanced_preview and level != null and level.terrain_light != null and level.terrain_light.night_sky_available()

func _day_bounce_editable() -> bool:
	return not _balanced_preview and level != null and level.terrain_light != null and level.terrain_light.day_bounce_available()

func stone_bounce_focus_weight() -> float:
	if not _stone_bounce_focus_editable():
		return 0.
	return _biome_profile.stone_bounce_focus * _lighting_scale(&"day_stone_bounce_focus") \
		* PHASE_FINISH.phase_weight(hour) * _balanced_daylight_weight()

func stone_bounce_limit_weight() -> float:
	if _biome_profile == null:
		return 0.
	return clampf(DayNight.sample_curve(_biome_profile.stone_bounce_limit_by_hour, hour / 24., 0.), 0., 1.)

func _stone_bounce_focus_editable() -> bool:
	return _biome_profile != null and _biome_profile.stone_bounce_focus > 0. and _day_bounce_editable()

func _stone_diffuse_editable() -> bool:
	return not _balanced_preview and level != null and level.terrain_light != null and level.terrain_light.stone_diffuse_available()

func _source_grass_atlas_blend_available() -> bool:
	if not source_terrain_active or _source_terrain_tiles == null or _biome_profile == null:
		return false
	return _biome_profile.source_grass_atlas_blend_by_hour != null and _source_terrain_tiles.has_meta(&"alternate_grass_side")

func _source_grass_top_match_available() -> bool:
	return _source_grass_atlas_blend_available() and _biome_profile.source_grass_top_atlas_scale > 1.

func _source_grass_root_match_available() -> bool:
	return _source_grass_atlas_blend_available() and plants != null and plants.grass_light != null \
		and plants.grass_light.active and is_finite(_biome_profile.source_grass_root_contact_ev) \
		and _biome_profile.source_grass_root_contact_ev > 0.

func _grass_blade_available() -> bool:
	return _biome_profile != null and _biome_profile.grass_blade_by_hour != null \
		and plants != null and plants.grass_light != null and plants.grass_light.active

func grass_blade_gain() -> Vector3:
	if not _grass_blade_available() or _balanced_preview or atmosphere_review != "combined" or level.look.stage != 2:
		return Vector3.ONE
	return _biome_profile.grass_blade_gain(hour, _lighting_scale(&"grass_blade_color"))

func source_grass_root_palette() -> Vector2:
	if not _source_grass_root_match_available():
		return Vector2.ZERO
	var amount := clampf(level.look._source_grass_top_atlas_blend * _lighting_scale(&"source_grass_root_match"), 0., 1.)
	return Vector2(amount, amount * clampf(_biome_profile.source_grass_root_contact_ev, 0., .6))

func _sync_source_grass_atlas_blend() -> void:
	if level == null or level.look == null:
		return
	var amount := 0.
	var top_amount := 0.
	if _source_grass_atlas_blend_available() and not _balanced_preview and atmosphere_review == "combined" and level.look.stage == 2:
		var authored := _biome_profile.sample_source_grass_atlas_blend(hour)
		var strength := _lighting_scale(&"source_grass_atlas_blend")
		var matched := minf(1., authored * _biome_profile.source_grass_top_atlas_scale)
		amount = authored * strength
		top_amount = lerpf(authored, matched, _lighting_scale(&"source_grass_top_match")) * strength
	level.look.set_source_grass_atlas_blend(amount, top_amount)
	if plants != null and plants.grass_light != null:
		plants.grass_light.sync_root_palette()

func _source_ground_atlas_blend_available(tile: StringName) -> bool:
	if not source_terrain_active or _source_terrain_tiles == null or _biome_profile == null:
		return false
	return _biome_profile.source_ground_atlas_blend_by_hour != null and _source_terrain_tiles.has_meta(tile)

func _sync_source_ground_atlas_blend() -> void:
	if level == null or level.look == null:
		return
	var amount := Vector2.ZERO
	var path_available := _source_ground_atlas_blend_available(&"alternate_path")
	var stone_available := _source_ground_atlas_blend_available(&"alternate_stone")
	if (path_available or stone_available) and not _balanced_preview and atmosphere_review == "combined" and level.look.stage == 2:
		var phase := _biome_profile.sample_source_ground_atlas_blend(hour)
		amount.x = phase * _lighting_scale(&"source_path_atlas_blend") if path_available else 0.
		amount.y = phase * _lighting_scale(&"source_stone_atlas_blend") if stone_available else 0.
	level.look.set_source_ground_atlas_blend(amount)

func _source_path_edge_filter_available() -> bool:
	return source_terrain_active and _biome_profile != null and _biome_profile.source_path_edge_filter > 0.

func _sync_source_path_edge_filter() -> void:
	if level == null or level.look == null:
		return
	var amount := 0.
	if _source_path_edge_filter_available() and not _balanced_preview:
		amount = _biome_profile.source_path_edge_filter * _lighting_scale(&"source_path_edge_filter")
	level.look.set_source_path_edge_filter(amount)

func _stone_detail_editable() -> bool:
	return not _balanced_preview and _source_terrain_toggle != null and _source_terrain_toggle.button_pressed

func _stone_texture_stability_available() -> bool:
	return source_terrain_active and not _balanced_preview and _biome_profile != null \
		and _biome_profile.stone_texture_stability_by_hour != null

func _sync_stone_texture_filter() -> void:
	if level == null or level.look == null:
		return
	var strength := _lighting_scale(&"stone_detail_softness")
	if _stone_texture_stability_available() and atmosphere_review == "combined" and level.look.stage == 2:
		var phase := DayNight.sample_curve(_biome_profile.stone_texture_stability_by_hour, hour / 24., 0.)
		strength = maxf(strength, clampf(phase, 0., 1.) * _lighting_scale(&"stone_texture_stability"))
	level.look.set_stone_detail_softness(strength)

func _stone_day_sky_editable() -> bool:
	return _stone_detail_editable() and level != null and level.terrain_light != null and level.terrain_light.installed

const LampMasks = preload("res://scripts/world_map_lamp_masks.gd")
var _glass_banks := {}

func _update_glass_zoom(portable: Node3D = null, profile = _biome_profile) -> void:
	var viewport := get_viewport()
	var camera := viewport.get_camera_3d()
	if camera == null or camera.projection != Camera3D.PROJECTION_ORTHOGONAL:
		return
	var size: Vector2i = viewport.size
	var pixels := float(size.y if camera.keep_aspect == Camera3D.KEEP_HEIGHT else size.x)
	var weight := 1. - smoothstep(13., 28., pixels * viewport.scaling_3d_scale / camera.size)
	var target := roundi(LampMasks.STEPS * weight * clampf(_lighting_scale(&"lamp_highlights"), 0., 1.)) if profile != null and profile.lamp_highlight_compression > 0. else 0
	if _glass_banks.is_empty() and (profile == null or profile.lamp_highlight_compression <= 0.):
		return
	if portable != null and not (is_instance_valid(_kai_skin) and _kai_skin.visible):
		for mat in portable._emission_materials:
			_set_glass_mask(mat, target, .24)
	elif is_instance_valid(_kai_skin) and _kai_skin.visible and _kai_skin._lantern != null:
		_set_glass_mask(_kai_skin._lantern.get_active_material(0), target, .31)
	elif level.player.lantern != null:
		for mat in level.player.lantern._emission_materials:
			_set_glass_mask(mat, target, .24)

func _set_glass_mask(mat: Material, target: int, gain: float) -> void:
	if not (mat is StandardMaterial3D or mat is ShaderMaterial):
		return
	if not _glass_banks.has(mat):
		_glass_banks[mat] = LampMasks.new()
	_glass_banks[mat].update(mat, target, gain)

func _update_terrain_controls()->void:
	var canopy_ground: HSlider = _lighting_sliders.get(&"canopy_ground_fill")
	if canopy_ground != null:
		canopy_ground.editable = _canopy_ground_fill_available()
	var regional_slider: HSlider = _lighting_sliders.get(&"regional_sky")
	if regional_slider != null:
		regional_slider.editable = _regional_sky_editable()
	var grass_ground_tone: HSlider = _lighting_sliders.get(&"day_grass_ground_tone")
	if grass_ground_tone != null:
		grass_ground_tone.editable = _grass_ground_tone_editable()
	var grass_height: HSlider = _lighting_sliders.get(&"day_grass_sky_height")
	if grass_height != null:
		grass_height.editable = _grass_sky_height_editable()
	var day_bounce_slider: HSlider = _lighting_sliders.get(&"daylight_bounce")
	if day_bounce_slider != null:
		day_bounce_slider.editable = _day_bounce_editable()
	var stone_bounce: HSlider = _lighting_sliders.get(&"day_stone_bounce_focus")
	if stone_bounce != null:
		stone_bounce.editable = _stone_bounce_focus_editable()
	var stone_diffuse_slider: HSlider = _lighting_sliders.get(&"stone_diffuse_contrast")
	if stone_diffuse_slider != null:
		stone_diffuse_slider.editable = _stone_diffuse_editable()
	var stone_twilight_slider: HSlider = _lighting_sliders.get(&"stone_twilight_sky")
	if stone_twilight_slider != null:
		stone_twilight_slider.editable = level.terrain_light.stone_twilight_available()
	var stone_dusk_slider: HSlider = _lighting_sliders.get(&"stone_dusk_sky_chroma")
	if stone_dusk_slider != null:
		stone_dusk_slider.editable = _stone_day_sky_editable()
	var stone_day_face_slider: HSlider = _lighting_sliders.get(&"stone_day_face_fill")
	if stone_day_face_slider != null:
		stone_day_face_slider.editable = _stone_diffuse_editable() and _stone_detail_editable()
	var stone_sky: HSlider = _lighting_sliders.get(&"stone_day_sky")
	if stone_sky != null:
		stone_sky.editable = _stone_day_sky_editable()
	var wall_sky: HSlider = _lighting_sliders.get(&"stone_wall_sky")
	if wall_sky != null:
		wall_sky.editable = _stone_day_sky_editable() and _biome_profile != null and _biome_profile.stone_wall_sky_by_hour != null
	var shade_diffuse: HSlider = _lighting_sliders.get(&"shadow_diffuse_return")
	if shade_diffuse != null:
		shade_diffuse.editable = _shadow_diffuse_available()
	var ground_shadow_fill: HSlider = _lighting_sliders.get(&"ground_shadow_fill_reduction")
	if ground_shadow_fill != null:
		ground_shadow_fill.editable = _ground_shadow_fill_available()
	var night_editable := _night_sky_editable()
	for effect in [&"night_spatial_sky", &"night_stone_fill_balance", &"night_stone_top_cool"]:
		var slider: HSlider = _lighting_sliders.get(effect)
		if slider != null:
			slider.editable = night_editable

func _process(delta:float)->void:
	if _flat_lab:
		if _weather_profile != null and _weather.advance(delta):
			apply_time()
		_update_mist()
		return
	_update_shape_control()
	if not private_primary or level==null:return
	_update_glass_zoom()
	_update_terrain_controls()
	_fps_elapsed+=delta
	if _fps_label!=null and _fps_elapsed>=.5:
		_fps_elapsed=0.
		_fps_label.text="FPS: %d"%Engine.get_frames_per_second()
	_elapsed+=delta
	if is_finite(_queued_hour):
		if not phase_finish.waiting_for_hour():
			set_hour(_queued_hour)
	elif cycle_enabled and level.look.stage == 2:
		var profile = level.biome_graphics
		var cycle_seconds := _day_cycle_seconds(_lighting_scale(&"day_cycle_pacing"))
		if profile != null and profile.use_forest_reference:
			cycle_seconds *= profile.cycle_minutes * 60. / FOREST_DAY_SECONDS
		hour = DayNight.advance(hour, delta, cycle_seconds)
	_weather.advance(delta)
	apply_time()
	if is_instance_valid(_kai_skin) and _kai_skin.visible:
		var lantern = level.player.get("lantern")
		if lantern == null or not lantern.ready_private:
			_sync_kai_lantern_glass()
			_refresh_lantern_position()
	_update_mist()
	_sync_bark_irradiance()
	_sync_oak_leaf_tint()
	if _hint!=null and unavailable_reason.is_empty():_hint.visible=_elapsed<12. and not panel.visible
	if status!=null and panel.visible:
		_settings.update_phase(hour < 6. or hour >= 20.)
		_atmosphere_picker.select(["previous","haze","lighting","combined"].find(atmosphere_review))
		_legacy_sky_button.set_pressed_no_signal(level.terrain_sky.enabled)
		_terrain_light_note.text="Local field: %s · original GAF transport\nSky RGB retint; sun transport stays Day-guarded."%("active" if level.terrain_light!=null and level.terrain_light.is_active() else "suspended / off")
		var profile_scope:="nine captured phases" if level.look.player_phase_material_enabled and level.look.player_material.phase_verified else "Day-only comparison"
		if is_instance_valid(_kai_skin) and _kai_skin.visible:
			_player_material_note.text = "Kai dùng ánh sáng của cảnh và thông số vật liệu từ bản xuất gốc."
		else:
			_player_material_note.text="Same scene light / pose. Material: %s.\nB suspends adapter; F3 also gates direct clouds."%(profile_scope if level.look.player_effects_available() else "suspended outside verified scope")
		_cycle_button.set_pressed_no_signal(cycle_enabled)
		_exposure_button.set_pressed_no_signal(level.look.local_exposure_active())
		var msaa:String=["Off","2×","4×","8×"][level.get_viewport().msaa_3d]
		status.text="%s · %02d:%02d · %s · %d FPS · %s · MSAA %s"%["Tổng hợp" if level.look.stage==2 else "Bản gốc",int(hour),int(fmod(hour,1.)*60.),"Tự chuyển" if cycle_enabled else "Cố định",Engine.get_frames_per_second(),RenderingServer.get_current_rendering_method(),msaa]

static func _day_cycle_seconds(value: float) -> float:
	return lerpf(PREVIEW_DAY_SECONDS, FOREST_DAY_SECONDS, value)

static func _mix_readout(effect: StringName, value: float) -> String:
	if effect == &"day_cycle_pacing":
		var seconds := roundi(_day_cycle_seconds(value))
		var minutes := seconds / 60
		return "%d phút" % minutes if seconds % 60 == 0 else "%d phút %02d giây" % [minutes, seconds % 60]
	if effect == &"world_outline_width":
		return "%d px" % roundi(value)
	if effect == &"forest_path_placement":
		return "Lệch lối" if value == 1. else "Gốc"
	if effect == &"forest_replay_placement":
		return "Bậc đá" if value == 1. else "Lối rừng"
	if effect == &"fixed_fixture_body":
		return "Bật" if value == 1. else "Tắt"
	return "%d%%" % roundi(value * 100.)

func _preset_path(slot: int) -> String:
	return LIGHTING_MIX_PATH if slot == 1 else "user://world_map_lighting_mix_%d.cfg" % slot

func _build_lighting_presets(box: VBoxContainer, include_scene_presets: bool) -> void:
	var header := HBoxContainer.new()
	box.add_child(header)
	var title := Label.new()
	title.text = "Lighting mix"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var preset := OptionButton.new()
	preset.name = "LightingMixPreset"
	preset.focus_mode = Control.FOCUS_NONE
	preset.tooltip_text = "Choose which local preset to save or load."
	for slot in range(1, 5):
		preset.add_item("Preset %d" % slot, slot)
	preset.select(0)
	header.add_child(preset)
	var preset_path := func() -> String:
		var slot := preset.get_selected_id()
		return _preset_path(slot)
	var actions := HBoxContainer.new()
	box.add_child(actions)
	var save := Button.new()
	_save_mix_button = save
	save.name = "LightingMixSave"
	save.text = "Save mix"
	save.tooltip_text = "Save the current mix. On imported maps, this also saves biome and quality."
	save.focus_mode = Control.FOCUS_NONE
	actions.add_child(save)
	var load_button := Button.new()
	load_button.name = "LightingMixLoad"
	load_button.text = "Load mix"
	load_button.tooltip_text = "Apply the saved mix at the current time. Restore its biome and quality if available here."
	load_button.focus_mode = Control.FOCUS_NONE
	actions.add_child(load_button)
	var reset := Button.new()
	reset.text = "Reset mix"
	reset.tooltip_text = "Reset the live slider values without changing saved presets."
	reset.focus_mode = Control.FOCUS_NONE
	reset.pressed.connect(func():
		var before := _mix_snapshot()
		reset_lighting_mix()
		_remember_mix_edit(before))
	actions.add_child(reset)
	var message := Label.new()
	message.name = "SettingsPresetMessage"
	message.hide()
	box.add_child(message)
	var scene_mix: SceneLightingMix = level.scene_lighting_mix
	if include_scene_presets and scene_mix != null and not scene_mix.strengths.is_empty():
		_scene_mix_button = _make_scene_mix_button(scene_mix, message)
		_scene_mix_button.name = "SceneLightingMix"
		actions.add_sibling(_scene_mix_button)
	for preset_index: int in (level.additional_lighting_mixes.size() if include_scene_presets else 0):
		var extra: SceneLightingMix = level.additional_lighting_mixes[preset_index]
		if extra == null or extra.strengths.is_empty():
			continue
		var button := _make_scene_mix_button(extra, message)
		button.set_meta("settings_item_id", "apply-map-mix-%d" % preset_index)
		button.set_meta("settings_item_copy", [extra.display_name, extra.display_name,
			extra.description if not extra.description.is_empty() else "Áp dụng công thức ánh sáng của bản đồ.",
			extra.review_tip if not extra.review_tip.is_empty() else "Dùng Hoàn tác để khôi phục công thức trước."])
		_additional_mix_buttons.append(button)
		box.add_child(button)
	preset.item_selected.connect(func(_index: int): message.hide())
	save.pressed.connect(func():
		var error := save_lighting_mix(preset_path.call())
		message.text = "Preset %d saved on this device." % preset.get_selected_id() if error == OK else "Could not save mix: " + error_string(error)
		message.show())
	load_button.pressed.connect(func():
		var before := _mix_snapshot(true)
		var error := load_lighting_mix(preset_path.call())
		if error == OK:
			_remember_mix_edit(before)
			message.text = "Preset %d applied." % preset.get_selected_id()
		elif error == ERR_FILE_NOT_FOUND:
			message.text = "Preset %d is empty." % preset.get_selected_id()
		else:
			message.text = "Could not load mix: " + error_string(error)
		message.show())

func _has_fixed_fixture() -> bool:
	return not _flat_lab and forest_replay.available(level)

func _build_lighting_mix(box: VBoxContainer) -> void:
	_build_lighting_presets(box, true)
	for effect: StringName in LIGHTING_MIX_CONTROLS:
		if effect == &"path_fixture_shadow" and (_flat_lab or _biome_profile == null or _biome_profile.path_fixture_shadow <= 0. \
				or not level.biome_path_lamp_xz.is_finite() or not is_finite(level.biome_path_lamp_probe_y)):
			continue
		if effect == &"fixed_fixture_body" and (_biome_profile == null or not _biome_profile.keep_unlit_fixtures \
				or not _has_fixed_fixture()):
			continue
		if effect == &"lamp_highlights" and (_biome_profile == null or _biome_profile.lamp_highlight_compression <= 0. \
				or _flat_lab or RenderingServer.get_current_rendering_method() != &"mobile"):
			continue
		if effect == &"moon_sky_tint" and (_biome_profile == null or _biome_profile.moon_balance_by_hour == null \
				or _biome_profile.moon_sky_rgb == Vector3.ONE):
			continue
		if effect == &"portable_shadow_grid" and not _uses_shadow_grid(level.get_node("Sun")):
			continue
		if effect in [&"actor_ground_light", &"actor_sun_return", &"actor_lamp_spread", &"actor_pool_chroma", &"mist_midground_clearance", &"day_shadow_shape", &"portable_shadow_edge",
				&"portable_stone_penumbra", &"portable_terrain_irradiance", &"portable_wall_sky_tint",
				&"portable_leaf_opening", &"portable_moon_balance", &"portable_pool_softness"]:
			continue
		if effect == &"sun_course_adjustment" and (_biome_profile == null or not _biome_profile.has_afternoon_zenith_pacing()):
			continue
		var spec: Array = LIGHTING_MIX_CONTROLS[effect]
		var row := HBoxContainer.new()
		box.add_child(row)
		var label := Label.new()
		label.text = spec[0]
		label.custom_minimum_size.x = 130
		row.add_child(label)
		var slider := HSlider.new()
		slider.accessibility_name = label.text
		slider.tooltip_text = "100% uses the current time preset. Original graphics (B) ignores this mix."
		if effect == &"ground_shadow_fill_reduction":
			slider.editable = _ground_shadow_fill_available()
		if effect == &"lantern_rise":
			slider.editable = _can_shape_lantern_rise()
		if effect == &"path_sun_response":
			slider.editable = _path_sun_response_available()
		if effect == &"path_sun_core":
			slider.editable = _path_sun_core_available()
		if effect == &"path_projector_lift":
			slider.editable = _path_projector_lift_available()
		if effect == &"path_shade_sky":
			slider.editable = _path_shade_sky_available()
		if effect == &"path_sky_chroma":
			slider.editable = _path_sky_chroma_available()
		if effect == &"stone_projector_lift":
			slider.editable = _stone_projector_lift_available()
		if effect == &"grass_terrace_shadow_fill":
			slider.editable = _grass_terrace_shadow_available()
		if effect == &"canopy_ground_fill":
			slider.editable = _canopy_ground_fill_available()
		if effect == &"near_wall_fill":
			slider.editable = _near_wall_fill_available()
		if effect == &"stone_wall_shadow_fill":
			slider.editable = _stone_wall_shadow_fill_available()
		if effect == &"stone_top_shadow_fill":
			slider.editable = _stone_top_shadow_fill_available()
		if effect == &"stone_foot_fill":
			slider.editable = _stone_foot_fill_available()
		if effect == &"overcast_mist_phase_color":
			slider.editable = not _balanced_preview and _overcast_mist_phase_color_editable()
		if effect == &"kai_shade_sky":
			slider.editable = not _balanced_preview and _kai_shade_sky_editable()
		if effect == &"kai_view_fill":
			slider.editable = not _balanced_preview and _biome_profile != null and _biome_profile.kai_view_fill_by_hour != null and level.look.player_material.available()
		if effect == &"kai_gear_lamp":
			slider.editable = not _balanced_preview and _biome_profile != null and _biome_profile.kai_gear_lamp_compression > 0. and level.look.player_material.available()
		if effect == &"actor_return_sky":
			slider.editable = not _balanced_preview and _biome_profile != null and _biome_profile.actor_return_sky_mix > 0. and level.look.player_material.available()
		if effect == &"sabre_sun_spread":
			slider.editable = not _balanced_preview and _biome_profile != null and _biome_profile.sabre_sun_spread > 0. and level.look.player_material.sabre != null
		if effect == &"survivor_lamp_wrap":
			slider.editable = not _balanced_preview and _biome_profile != null and _biome_profile.survivor_lamp_wrap > 0. and level.look.player_material.available()
		if effect in [&"kai_twilight_ground_bounce", &"valorie_twilight_ground_bounce"]:
			slider.editable = not _balanced_preview and _twilight_ground_bounce_editable()
		if effect in CANOPY_CUE_CONTROLS:
			slider.editable = _cue_control_available(effect)
		if effect == &"dawn_canopy_response":
			slider.editable = not _balanced_preview and _dawn_canopy_available()
		if effect == &"crown_ambient_depth":
			slider.editable = is_instance_valid(level.grove) and level.grove.source_oaks and sky_response.available()
		if effect == &"exposure":
			slider.tooltip_text = "Scales local contrast gain. The color grade remains active."
		if effect == &"daylight_shadow_lift":
			slider.tooltip_text = "Try 75% at 07:00 or 16:30 to deepen shaded areas. 100% restores the current look. Requires the humid Forest finish and local exposure."
		if effect == &"moon":
			slider.tooltip_text = "Scales the cool directional night light. Hip lantern, ambient sky, and daytime sunlight are independent."
		if effect == &"grade":
			slider.tooltip_text = "Blend the captured-reference finish with the original palette and tone curve. Local exposure stays active."
		if effect == &"sky_chroma":
			slider.tooltip_text = "Reduce the color of ambient sky light at fixed luminance. Noon uses its approved sky color."
		if effect == &"dawn_sky_transition":
			slider.editable = sky_response.available()
			slider.tooltip_text = "Thử 35% lúc 02:30 để ánh sáng hắt chuyển dần sang rạng sáng. 0% dùng cấu hình gốc."
		if effect == &"dawn_mist_source":
			slider.editable = not phase_air.anchors.is_empty()
			slider.tooltip_text = "Thử 65% lúc 02:30 để xem ánh sáng trong lớp sương xa. 0% dùng cấu hình gốc."
		if effect == &"daylight_balance":
			slider.tooltip_text = "Reduce the blue cast of daytime shadows in Combined mode. 0% restores the previous balance. Noon and night keep their own look."
		if effect == &"player_sky":
			slider.tooltip_text = "Scale sky fill on the player outside noon. Terrain, direct lights, and the fog keep their own settings."
		if effect == &"player_bounce":
			slider.tooltip_text = "Ánh nắng hắt từ nền đất lên Valorie và Sabre. Thử ở lối rừng lúc 07:00 hoặc 16:30. Chọn 0% để so sánh."
		if effect == &"grass_sky":
			slider.tooltip_text = "Blend the existing grass ambient light with the terrain's baked sky fill at each root. The approved Noon is retained."
		if effect == &"grass_root_tone":
			slider.tooltip_text = "Blend the lower blades towards the nearby terrain hue at night. Leaves the existing grass lighting and shadows active."
		if effect == &"grass_night_albedo":
			slider.tooltip_text = "Thử 55% ở lối rừng ban đêm. 0% dùng màu lá hiện tại."
		if effect == &"grass_shade_color":
			slider.tooltip_text = "Cool the baked sky light on grass beneath the forest canopy. Uses Grass sky fill in Combined mode. Noon and night keep their current lighting."
		if effect == &"diffuse_openings":
			slider.tooltip_text = "Try 100% at 07:00 or 16:30. Adds diffuse fill to grass and terrain in openings. Requires Combined lighting and the local terrain field."
		if effect == &"regional_sky":
			slider.tooltip_text = "Try 40% at the northwest cliff at 07:00 in Combined mode. Lifts diffuse skylight on terrain and nearby grass. 0% restores the original lighting."
		if effect == &"night_spatial_sky":
			slider.tooltip_text = "Try 65% at 22:00 at the northwest cliff. Replaces some sky fill with local bounce on terrain and grass. Requires the private source atlas."
		if effect == &"night_stone_fill_balance":
			slider.tooltip_text = "Mặc định 48%. Thử 0% ở 22:00 để so màu đá tại cùng góc."
		if effect == &"grass_shadow_reach":
			slider.tooltip_text = "Correct the length of grass shadows at dawn and dusk for the captured sun elevation. 0% uses the previous length."
		if effect == &"stone_twilight_color":
			slider.tooltip_text = "Reduce the baked blue tint of stone at dawn and dusk in Combined mode. The source atlas preview uses its own colors."
		if effect == &"twilight_shadow_color":
			slider.tooltip_text = "Recover color in deep blue shadows at dawn and dusk while keeping their brightness. Requires the reference finish in Combined mode."
		if effect == &"spruce_sky":
			slider.tooltip_text = "Reduce sky fill under the private spruce on terrain, grass, and the player. Zero restores the prior fill. Noon fades to zero."
		if effect == &"tree_shade":
			slider.tooltip_text = "Use Forest canopy sky on the trees in daylight. The trunks pick up more shade than the leaves. 0% compares the previous lighting."
		if effect == &"near_haze":
			slider.tooltip_text = "0% disables the near layer. 100% uses the reference-fitted strength. Fog density is the master scale."
		if effect == &"near_haze_depth":
			slider.tooltip_text = "Extend the near haze into the middle distance. 0% restores the previous taper. Requires Near haze density above 0%."
		if effect == &"local_mist":
			slider.tooltip_text = "Scales the map's local fog volume in morning and afternoon. 0% uses the existing mist."
		if effect == &"cliff_mist":
			slider.editable = level.additional_mist_region != null
			slider.tooltip_text = "Adds a thin mist layer across the northwest cliff in daylight. Try 100% at 07:00 or 16:30 in Combined mode."
		if effect == &"night_cliff_mist":
			slider.editable = level.night_mist_region != null
			slider.tooltip_text = "Adds a thin layer of cool air around the northwest cliff at night. Try 65–100% at 22:00 in Combined mode."
		if effect == &"forest_near_scatter":
			slider.tooltip_text = "Add depth between trees by lifting light in the existing near mist. 0% restores the prior light. Requires Combined mode and Near haze density above 0%."
		if effect == &"ground_haze":
			slider.editable = slider.editable and _biome_profile != null and _biome_profile.ground_haze != null
		if effect == &"mist_sky_scatter":
			slider.editable = _has_mist_sky_scatter()
		if effect == &"mist_dusk_sky_scatter":
			slider.editable = _has_mist_sky_scatter(true)
		if effect in [&"twilight_leaf_lamp_shoulder", &"night_leaf_lamp_shoulder"]:
			slider.editable = _leaf_lamp_editable(effect)
		if effect == &"mist_entry_scatter":
			slider.editable = mist != null and _biome_profile != null and _biome_profile.mist_entry_scatter_by_hour != null
		if effect == &"mist_entry_depth_balance":
			slider.editable = slider.editable and _mist_entry_depth_available()
		if effect == &"mist_rear_ambient":
			slider.editable = _mist_rear_ambient_available()
		if effect == &"mist_front_transfer":
			slider.editable = _mist_front_transfer_available()
		if effect == &"mist_depth_sampling":
			slider.editable = _mist_depth_sampling_available()
		if effect == &"daylight_shadow_edge_contrast":
			slider.editable = _shadow_edge_contrast_editable()
		if effect == &"display_edge_strength":
			slider.editable = slider.editable and phase_finish.available()
		if effect == &"basin_sunlit_mist":
			slider.editable = directional_air.region_available()
		if effect == &"east_sunlit_mist":
			slider.editable = directional_air.east_available()
		if effect == &"sunlit_mist":
			slider.editable = directional_air.available()
		if effect == &"sunlit_mist_response":
			slider.editable = directional_air.available() and _biome_profile != null \
				and _biome_profile.sunlit_mist_response_by_hour != null
			slider.tooltip_text = "Compare the 33% default against 24% at 07:00 or 16:30. Adds scattered sunlight behind canopy gaps; fades to zero at noon and night." if slider.editable else "Requires the verified private canopy field and the Mobile renderer."
		if effect == &"foot_contact":
			slider.editable = player_contact.available()
			slider.tooltip_text = "Bóng mềm trong ánh gián tiếp dưới từng chân. So 0% và 45% trên bậc đá lúc 07:00. Hiệu ứng giảm khi chân rời đất và tắt lúc 12:00."
		if effect == &"forest_path_beam":
			slider.tooltip_text = "Aim the fixed forest light downward across the path using the captured angular falloff. Set 0% to compare the previous beam."
		if effect == &"forest_path_air":
			slider.tooltip_text = "Warm the existing mist near the fixed forest lamp. Set 0% for the prior look. Requires Combined mode and Forest path light."
		if effect == &"night_mist_light":
			slider.tooltip_text = "Lift cool scattered light at night in Combined mode. 0% restores the old color intensity. Fog density and the warm lantern are separate."
		if effect == &"forest_accents":
			slider.tooltip_text = "Adjust the private blue mushroom accents along the forest path at night. 0% hides them. The player lantern stays independent."
		if effect == &"forest_daylight_accents":
			slider.tooltip_text = "Adjust the blue mushrooms along the forest path in morning and afternoon. Noon and the night mix keep their own settings."
		if effect == &"forest_path_light":
			slider.tooltip_text = "Adjust the fixed warm light beside the forest path. 0% hides the fixture and its light. Works at night in Combined mode."
		if effect == &"shadow_softness":
			slider.tooltip_text = "Điều chỉnh độ mềm của mép bóng nắng lúc rạng sáng, buổi sáng và buổi chiều."
		if effect == &"sun_pockets":
			slider.tooltip_text = "Deepen the existing F3 daylight shade on terrain, grass and the player. 0% restores the previous light pattern. Noon and night keep their current lighting."
		if effect == &"sun_opening":
			slider.tooltip_text = "Làm rõ ánh nắng tại khoảng hở dưới tán. Thử lúc 07:00 hoặc 16:30 trong Forest khi bật F3."
		if effect == &"projected_sun":
			slider.editable = projected_sun.available()
			slider.tooltip_text = "Try 65% at 07:00 or 16:30. The private Forest projection shapes the sunlight between shadows. Requires F3 direct cloud shading and the verified private reference."
		if effect == &"lantern_lift":
			slider.tooltip_text = "Height above the hip mount when lantern from above is enabled. 100% uses the captured face-to-light distance fit, 66% approximates the previous height."
		if effect == &"lantern_air":
			slider.tooltip_text = "Scales only lantern light scattered by the existing mist. Surface lighting and fog density have separate controls."
		if effect == &"lantern_glow":
			slider.tooltip_text = "Adjusts the glowing lantern glass on Mobile. Around 6% matches its previous brightness. The point light and mist keep their own strengths."
		if effect == &"bloom_spread":
			slider.tooltip_text = "Adjust the base glow radius independently of Bloom brightness. Leaves the approved noon look intact."
		if effect == &"daylight_haze":
			slider.editable = DepthDiffusion.supported(level.get_viewport())
			slider.tooltip_text = "Soften the distant lit mist in the morning and afternoon. 0% restores the prior finish. Requires sampleable 2× or 4× MSAA depth on Mobile Vulkan or D3D12."
		if effect == &"daylight_haze_spill":
			slider.editable = DepthDiffusion.supported(level.get_viewport())
			slider.tooltip_text = "Blend from the earlier daylight haze to light spilling from bright areas into nearby shade. Requires Daylight haze softness."
		if effect == &"humid_light":
			slider.tooltip_text = "Soften lit areas into the surrounding haze. Try 65% at 16:30. Requires Combined mist and the Mobile Forest finish. Noon keeps its approved look."
		if effect == &"humid_depth":
			slider.editable = DepthDiffusion.supported(level.get_viewport())
			slider.tooltip_text = "At 100%, move Humid light diffusion from near surfaces to the distant mist. Try Humid light diffusion at 65% and time 16:30. Requires sampleable 2× or 4× MSAA depth on Mobile Vulkan or D3D12."
		if effect == &"tree_wind":
			slider.tooltip_text = "Adjust sway for the source oaks and spruces. 100% is the previous response, 125% is the new default. Alt+N toggles sway."
		if effect == &"spruce_leaf_filter":
			slider.editable = not _balanced_preview and _spruce_leaf_filter_editable()
		if effect == &"night_path_chroma":
			slider.tooltip_text = "Soften warm dirt color at night using the Forest reference. 0% restores the original path color. Daylight and the source atlas preview keep their own color."
		slider.focus_mode = Control.FOCUS_NONE
		slider.max_value = spec[1]
		slider.step = .01
		if effect == &"world_outline_width":
			slider.min_value = 1.
			slider.step = 1.
		if effect in SWITCH_CONTROLS:
			slider.step = 1.
		slider.value = _lighting_scale(effect)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(slider)
		var readout := Label.new()
		readout.custom_minimum_size.x = 48
		readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		readout.text = _mix_readout(effect, slider.value)
		row.add_child(readout)
		slider.set_meta("readout", readout)
		_lighting_sliders[effect] = slider
		slider.value_changed.connect(func(value: float): set_lighting_scale(effect, value))
		slider.drag_started.connect(_begin_mix_drag)
		slider.drag_ended.connect(_end_mix_drag)

func _make_scene_mix_button(mix: SceneLightingMix, message: Label) -> Button:
	var button := Button.new()
	button.text = "Apply " + mix.display_name
	button.tooltip_text = "Áp dụng công thức cho các thanh trượt đang dùng."
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func():
		var before := _mix_snapshot()
		var applied := apply_scene_lighting_mix(mix)
		if applied:
			_remember_mix_edit(before)
		message.text = ("Đã áp dụng " if applied else "Chưa áp dụng được ") + mix.display_name
		message.show())
	return button

func build_basic_settings(biome: Node = null) -> void:
	var hud: CanvasLayer = level.get_node("HUD")
	panel = PanelContainer.new()
	panel.name = "ShowcaseOptions"
	hud.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var status: Label
	if biome != null:
		status = biome.add_settings_controls(box)
		if level.player.get("primary_ready") == true:
			_add_player_skin_picker(box)
		_build_lighting_presets(box, false)
	var help := Label.new()
	help.name = "SettingsKeysHelp"
	if biome != null:
		help.text = "WASD di chuyển · Shift chạy · Space nhảy · Cuộn chuột zoom · R về điểm bắt đầu · V toàn map\n"
		if level.player.get("primary_ready") == true:
			help.text = "WASD di chuyển · Shift đi chậm · Space nhảy · E tấn công · Cuộn chuột zoom · R về điểm đầu · V toàn map\n"
		help.text += "T đổi giờ · Shift+T chạy đồng hồ · F6 trời quang / nhiều mây · F8 đổi biome\n"
		help.text += "H bật / tắt sương · J so spatial mist · Shift+J tán xạ đèn · Alt+J ánh hắt\n"
		help.text += "F7 so hậu kỳ · Shift+F7 đổi chất lượng · B so đồ họa gốc · L ẩn / hiện HUD"
	else:
		help.text = level.get_node("HUD/Help").text + "\nL ẩn / hiện HUD"
	box.add_child(help)
	_settings.setup(hud, panel, box, {}, status, false)
	level.get_node("HUD/Help").hide()

func _add_terrain_toggle(parent: Control, prop: Node3D, title: String, companions: Array = []) -> void:
	var toggle := CheckButton.new()
	toggle.name = prop.name
	toggle.text = title
	toggle.button_pressed = prop.requested
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.tooltip_text = "So hình khối, cỏ và va chạm. Nếu đang đứng ở chỗ sẽ xuất hiện, hãy bước ra để áp dụng."
	parent.add_child(toggle)
	toggle.toggled.connect(func(value: bool):
		var previous: bool = prop.requested
		_settings.remember_edit(func():
			toggle.set_pressed_no_signal(previous)
			prop.set_requested(previous)
			for companion: Node3D in companions:
				companion.set_requested(previous))
		prop.set_requested(value)
		for companion: Node3D in companions:
			companion.set_requested(value))

func _add_player_skin_picker(box: VBoxContainer) -> void:
	_skin_picker = OptionButton.new()
	_skin_picker.name = "PlayerSkin"
	_skin_picker.focus_mode = Control.FOCUS_NONE
	_skin_picker.add_item("Skin · MD2", PlayerSkin.MD2)
	_skin_picker.add_item("Skin · Kai Survival 3D", PlayerSkin.KAI)
	for character: String in SurvivorSkin.CHECKSUMS:
		var index := _skin_picker.item_count
		_skin_picker.add_item("Skin · " + character, index)
		_skin_picker.set_item_metadata(index, character)
		_skin_picker.set_item_disabled(index, level.player.get("primary_ready") != true or not SurvivorSkin.source_available(character))
	_skin_picker.select(PlayerSkin.MD2)
	var ready_for_kai: bool = level.player.get("primary_ready") == true and KaiSkin.source_available()
	_skin_picker.set_item_disabled(PlayerSkin.KAI, not ready_for_kai)
	if not ready_for_kai:
		_skin_picker.tooltip_text = "Cần bản xuất Kai đã xác minh trong MD2 Research và nhân vật MD2 đang hoạt động."
	_skin_picker.item_selected.connect(_select_player_skin)
	box.add_child(_skin_picker)

func _prepare_skin(index: int) -> bool:
	var actor: CharacterBody3D = level.player
	var meshes: Array[MeshInstance3D]
	var character := ""
	if index == PlayerSkin.KAI and _kai_skin == null:
		var candidate := KaiSkin.new()
		if not candidate.setup(actor):
			candidate.free()
			return false
		_kai_skin = candidate
		_kai_skin.set_lantern_receive_layers(PlayerLantern.FIXTURE_LAYER)
		meshes = candidate.meshes
	elif index >= PlayerSkin.FIRST_SURVIVOR and not _survivors.has(index):
		character = _skin_picker.get_item_metadata(index)
		var survivor := SurvivorSkin.new()
		if not survivor.setup(actor, character):
			survivor.free()
			return false
		_survivors[index] = survivor
		meshes = survivor.meshes
	else:
		return true
	if _md2_skin_visibility.is_empty():
		for mesh: MeshInstance3D in actor.render_presenter.meshes:
			if mesh.skin != null:
				_md2_skin_visibility[mesh] = mesh.visible
	level.look.register_alternate_materials(meshes, character, index)
	if level.biome_controller != null:
		level.biome_controller.register_player_meshes(meshes)
	if level.get("far_shadow_review") != null:
		level.far_shadow_review.prepare_actor_shaders()
	return true

func _select_player_skin(index: int) -> void:
	if index < 0 or index >= _skin_picker.item_count or _skin_picker.is_item_disabled(index) or not _prepare_skin(index):
		if index >= 0 and index < _skin_picker.item_count:
			_skin_picker.set_item_disabled(index, true)
		_skin_picker.select(_active_skin)
		return
	if _active_skin == index:
		return
	if _survivors.has(_active_skin):
		_survivors[_active_skin].show_skin(false)
	_active_skin = index
	for mesh in _md2_skin_visibility:
		mesh.visible = index == PlayerSkin.MD2 and _md2_skin_visibility[mesh]
	var lantern := level.player.get("lantern") as Node3D
	if lantern != null:
		lantern.visible = index != PlayerSkin.KAI
	if _kai_skin != null:
		_kai_skin.show_skin(index == PlayerSkin.KAI)
	if index == PlayerSkin.KAI:
		level.canopy_player_cue.set_alternate(_kai_skin, _kai_skin.canopy_silhouette())
		if level.biome_controller == null:
			_sync_kai_lantern_glass()
	elif _survivors.has(index):
		var survivor := _survivors[index]
		survivor.show_skin(true)
		level.canopy_player_cue.set_alternate(survivor, survivor.meshes)
	if level.biome_controller != null:
		level.biome_controller.refresh_player_pool()
		return
	_refresh_lantern_position()
	level.sync_canopy_player_cue()
	if level.get("player_light") != null:
		level.player_light.refresh(true)

func _settings_hud() -> CanvasLayer:
	return level.get_node("HUD")

func _add_level_controls(_box: VBoxContainer) -> void:
	pass

func _build_ui()->void:
	var hud:=_settings_hud()
	_fps_label=Label.new();_fps_label.name="ShowcaseFPS";_fps_label.position=Vector2(18,6)
	_fps_label.text="FPS: %d"%Engine.get_frames_per_second();_fps_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_fps_label.add_theme_font_size_override("font_size",18)
	_fps_label.add_theme_color_override("font_color",Color.WHITE)
	_fps_label.add_theme_color_override("font_outline_color",Color(0,0,0,.85))
	_fps_label.add_theme_constant_override("outline_size",4);hud.add_child(_fps_label)
	panel=PanelContainer.new();panel.name="ShowcaseOptions";hud.add_child(panel)
	var box:=VBoxContainer.new();panel.add_child(box)
	status=Label.new();box.add_child(status)
	var controls:=Label.new();controls.name="SettingsKeysHelp"
	controls.text="WASD di chuyển · Shift đi chậm · Space nhảy\nChuột trái / E đánh combo · Trên không: đánh xuống\nChuột phải ngắm / đi ngang · Q / C xoay · R về điểm đầu\nLăn chuột thu phóng · V xem toàn bản đồ\nL ẩn / hiện HUD · B so sánh đồ họa gốc\nT chuyển thời điểm · Shift+T tự chuyển ngày / đêm · F6 trời nhiều mây\nF1 bóng mềm · F2 bóng tiếp xúc · F3 bóng mây\nF7 exposure cục bộ · F8 màu ban ngày · F9 mép lá\nF10 nội suy · F11 ánh sáng môi trường · F12 cache địa hình"
	box.add_child(controls)
	var atmosphere:=OptionButton.new();atmosphere.name="AtmosphereComparison";atmosphere.focus_mode=Control.FOCUS_NONE
	_atmosphere_picker=atmosphere
	for label:String in ["Previous atmosphere","Forest entrance · haze / bloom only","Forest entrance · lighting only","Forest entrance · combined"]:atmosphere.add_item(label)
	var modes=["previous","haze","lighting","combined"];atmosphere.select(modes.find(atmosphere_review));box.add_child(atmosphere)
	atmosphere.item_selected.connect(func(index:int):set_atmosphere_review(modes[index]))
	atmosphere.tooltip_text="Forest A1 Day: read live in MD2. Other phases: recovered presets. Fog, bloom and light transfer are original Mobile approximations."
	_build_lighting_mix(box)
	var balanced := CheckButton.new()
	_balanced_toggle = balanced
	balanced.name = "BalancedAtmospherePreview"
	balanced.text = "Balanced atmosphere (preview)"
	balanced.tooltip_text = "Compare near haze, cooler shaded surfaces and softer F1 shadow edges during the day. Turn off to restore your mix."
	balanced.focus_mode = Control.FOCUS_NONE
	balanced.toggled.connect(set_balanced_atmosphere_preview)
	box.add_child(balanced)
	var near_haze := CheckButton.new()
	_near_haze_toggle = near_haze
	near_haze.name = "NearHazePreview"
	near_haze.text = "Air · near haze"
	near_haze.focus_mode = Control.FOCUS_NONE
	near_haze.button_pressed = near_haze_enabled
	near_haze.tooltip_text = "A light layer behind the player before the distant fog. Compare outside noon in Combined or Haze mode."
	near_haze.toggled.connect(func(enabled: bool):
		near_haze_enabled = enabled
	)
	box.add_child(near_haze)
	var grove_mist := CheckButton.new()
	_grove_mist_toggle = grove_mist
	grove_mist.text = "Air · shared grove mist"
	grove_mist.focus_mode = Control.FOCUS_NONE
	grove_mist.button_pressed = grove_mist_enabled
	grove_mist.tooltip_text = "Apply the existing spatial mist to tree bark and crowns when the grove is visible. Fades out at Noon. Turn off to compare."
	grove_mist.toggled.connect(set_grove_mist)
	box.add_child(grove_mist)
	if level.grove != null and level.grove.spruce_available():
		var spruce := CheckButton.new()
		spruce.name = "ForestSpruce"
		spruce.text = "Forest · MD2 tall spruce (Ctrl+G)"
		spruce.focus_mode = Control.FOCUS_NONE
		spruce.button_pressed = level.grove.spruce_visible()
		spruce.toggled.connect(set_forest_spruce_visible)
		box.add_child(spruce)
		_spruce_toggle = spruce
		var shadows := CheckButton.new()
		shadows.name = "ForestSpruceShadows"
		var cover := CheckButton.new()
		cover.text = "Forest · softer player reveal"
		cover.tooltip_text = "Softer edges where trees hide the player. Uses Mobile D3D12 with 2× MSAA."
		cover.focus_mode = Control.FOCUS_NONE
		cover.button_pressed = level.look.grove_reveal_coverage_requested
		cover.toggled.connect(level.look.set_grove_reveal_coverage)
		box.add_child(cover)
		if level.grove.spruce_gap_coverage_available():
			var gaps := CheckButton.new()
			gaps.name = "SpruceGapCoverageToggle"
			gaps.focus_mode = Control.FOCUS_NONE
			gaps.button_pressed = level.grove.spruce_gap_coverage_enabled
			gaps.toggled.connect(level.grove.set_spruce_gap_coverage)
			box.add_child(gaps)
		shadows.text = "Forest · spruce shadows"
		shadows.focus_mode = Control.FOCUS_NONE
		shadows.button_pressed = level.grove.spruce_shadows
		shadows.toggled.connect(level.grove.set_spruce_shadows)
		box.add_child(shadows)
	var terrain_atlas := CheckButton.new()
	_source_terrain_toggle = terrain_atlas
	terrain_atlas.text = "Terrain · MD2 atlas"
	terrain_atlas.focus_mode = Control.FOCUS_NONE
	terrain_atlas.tooltip_text = "Use MD2 surface tiles from the private research workspace. Turn this off to compare the previous tiles. B compares the full original graphics."
	terrain_atlas.toggled.connect(set_source_terrain)
	box.add_child(terrain_atlas)
	var gentle:=CheckButton.new();gentle.name="GentleNoon";gentle.text="Light · gentle midday sunlight";gentle.button_pressed=gentle_noon;gentle.focus_mode=Control.FOCUS_NONE;box.add_child(gentle)
	gentle.tooltip_text="18% less direct sunlight at noon, smoothly returning to the previous morning/evening lighting. Ambient and source presets unchanged. OFF compares the previous result."
	gentle.toggled.connect(set_gentle_noon)
	var point_mode:=CheckButton.new();point_mode.name="NoninversePlayerLight";point_mode.text="Light - recovered non-inverse player falloff";point_mode.focus_mode=Control.FOCUS_NONE;point_mode.button_pressed=noninverse_player_light;point_mode.disabled=not point_response.available()or not forest.available();box.add_child(point_mode)
	point_mode.tooltip_text="Native point light has inverse-square falloff OFF. Removes Godot distance^-2 while retaining its range cutoff and existing phase intensity. Not exact native radial cutoff or photometry. OFF restores previous falloff."
	point_mode.toggled.connect(set_noninverse_player_light);_point_response_toggle=point_mode
	var dawn:=CheckButton.new()
	dawn.name="CapturedLanternDawn"
	dawn.text="Light · captured lantern fade at dawn"
	dawn.focus_mode=Control.FOCUS_NONE
	dawn.button_pressed=captured_lantern_dawn
	dawn.tooltip_text="Matches the relative lantern strength in the captured dawn transition. Uses the existing Godot time mapping. Turn off to compare the previous curve."
	dawn.toggled.connect(set_captured_lantern_dawn)
	box.add_child(dawn)
	_lantern_dawn_toggle=dawn
	var overhead := CheckButton.new()
	overhead.name = "LanternOverhead"
	overhead.text = "Light · lantern from above"
	overhead.button_pressed = lantern_overhead
	overhead.focus_mode = Control.FOCUS_NONE
	overhead.tooltip_text = "Raise the light source above the visible hip lantern. Turn off to compare hip-level lighting."
	overhead.toggled.connect(set_lantern_overhead)
	box.add_child(overhead)
	_lantern_overhead_toggle = overhead
	var cutoff:=CheckButton.new();cutoff.name="SourcePointCutoff";cutoff.text="Light - recovered point radial cutoff";cutoff.focus_mode=Control.FOCUS_NONE;cutoff.button_pressed=source_point_cutoff;cutoff.disabled=not point_response.kernel_available()or not forest.available();box.add_child(cutoff)
	cutoff.tooltip_text="Captured8m/power2 squared-radius kernel. Original algebraic correction of Godot's range window for the owned local light; energy/materials unchanged. OFF restores prior non-inverse quartic response. Not full native radiometry or soft source."
	cutoff.toggled.connect(set_source_point_cutoff);_point_cutoff_toggle=cutoff
	var soft:=CheckButton.new();soft.name="PlayerSoftSource";soft.text="Player - finite-source specular (comparison)";soft.focus_mode=Control.FOCUS_NONE;soft.button_pressed=player_soft_source;soft.disabled=not point_response.soft_available();box.add_child(soft)
	soft.tooltip_text="Source-backed point specular broadening only. Does not change diffuse, sunlight, ambient or fog. Full native SSS/radiometry remains unverified."
	soft.toggled.connect(set_player_soft_source);_soft_source_toggle=soft
	var key:=CheckButton.new();key.name="CapturedKeyResponse";key.text="Light - captured direct-key phase response";key.focus_mode=Control.FOCUS_NONE;key.button_pressed=captured_key_response;key.disabled=not key_response.available();box.add_child(key)
	key.tooltip_text="Captured relative direct-light RGB, anchored to the approved Noon. Clock placement/mirrored evening are original. No native lux, sun trajectory or indirect-light claim. OFF restores prior palette."
	key.toggled.connect(set_captured_key_response);_key_response_toggle=key
	var moon:=CheckButton.new()
	moon.name="NightMoonlight"
	moon.text="Light · moonlight at night"
	moon.button_pressed=moonlight_enabled
	moon.focus_mode=Control.FOCUS_NONE
	moon.tooltip_text="Fade sunlight to a cool night key. Turn off to compare the previous evening lighting."
	moon.toggled.connect(set_moonlight_enabled)
	box.add_child(moon)
	var night_air := CheckButton.new()
	night_air.name = "NightReferenceAtmosphere"
	night_air.text = "Air · captured night atmosphere"
	night_air.focus_mode = Control.FOCUS_NONE
	night_air.button_pressed = night_reference_atmosphere
	night_air.disabled = phase_air.anchors.is_empty() or not sky_response.available()
	night_air.tooltip_text = "Use the captured midnight sky, fog, bloom and grade together when the moon phase is fully active."
	night_air.toggled.connect(set_night_reference_atmosphere)
	box.add_child(night_air)
	_night_reference_toggle = night_air
	var direction:=CheckButton.new();direction.name="CapturedKeyDirection";direction.text="Light - captured primary direction (Noon anchored)";direction.focus_mode=Control.FOCUS_NONE;direction.button_pressed=captured_key_direction;direction.disabled=not direction_response.available();box.add_child(direction)
	direction.tooltip_text="Measured primary-light azimuth and relative ground NdotL, anchored to approved Noon. Night uses the primary CB, not fog Sun. Clock, handoff interpolation and Noon normalization are original. OFF restores prior trajectory."
	direction.toggled.connect(set_captured_key_direction);_direction_toggle=direction
	var shadow:=CheckButton.new()
	shadow.name="FullDirectShadows"
	shadow.text="Light - full direct shadows"
	shadow.focus_mode=Control.FOCUS_NONE
	shadow.button_pressed=full_direct_shadows
	shadow.disabled=not forest.available()
	shadow.tooltip_text="Fully blocks direct sunlight in deep shadow outside the Noon blend. Turn off to compare the previous shadow strength."
	box.add_child(shadow)
	shadow.toggled.connect(set_full_direct_shadows)
	var sky_source:=CheckButton.new();sky_source.name="CapturedSkyResponse";sky_source.text="Light - captured sky phase response";sky_source.focus_mode=Control.FOCUS_NONE;sky_source.button_pressed=captured_sky_response;sky_source.disabled=not sky_response.available();box.add_child(sky_source)
	sky_source.tooltip_text="Relative directional-environment angular mean from existing captures, anchored to approved Noon. Retains original spatial visibility; not full Lumen, native hours or absolute irradiance. OFF restores prior ambient palette."
	sky_source.toggled.connect(set_captured_sky_response)
	# Player transport is installed after showcase.setup; enable on its first refresh.
	var actor_source:=CheckButton.new();actor_source.name="ActorSourceField";actor_source.text="Player - spatial sky phase field (experimental)";actor_source.focus_mode=Control.FOCUS_NONE;actor_source.disabled=true;box.add_child(actor_source)
	actor_source.tooltip_text="Original geometry-filtered captured sky response on the existing voxel/reserve model. Noon unchanged; clock and visibility remain approximations. First activation reads 6.4 MB of private CPU data; no extra GPU pass. OFF restores previous actor lighting."
	actor_source.toggled.connect(func(value):level.player_light.set_source_field(value);_update_shape_control());_player_source_toggle=actor_source
	var fog_source:=CheckButton.new();fog_source.name="CapturedMistSource";fog_source.text="Air - captured fog-source phase response";fog_source.focus_mode=Control.FOCUS_NONE;fog_source.button_pressed=captured_mist_source;fog_source.disabled=phase_air.anchors.is_empty();box.add_child(fog_source)
	fog_source.tooltip_text="Relative measured fog-source RGB anchored to approved Noon. Density, local lamp and spatial transport unchanged. Native hours/absolute radiometry not recovered. OFF restores previous incident-light amplitude."
	fog_source.toggled.connect(set_captured_mist_source)
	var warm_kernel:=CheckButton.new();warm_kernel.name="SourceWarmLight";warm_kernel.text="Air - local-light radial source (experimental)";warm_kernel.focus_mode=Control.FOCUS_NONE;warm_kernel.button_pressed=source_warm_light;warm_kernel.disabled=not point_response.kernel_available()or not forest.available();box.add_child(warm_kernel)
	warm_kernel.tooltip_text="Verified point-light squared-radius kernel transferred into our original Mobile mist. Only warm incoming light changes; extinction/noise/amplitude unchanged. Native full volumetric transport remains approximate. OFF restores prior linear-radius source."
	warm_kernel.toggled.connect(set_source_warm_light);_warm_kernel_toggle=warm_kernel
	var volume:=CheckButton.new();volume.text="Spatial mist · world height / patches";volume.button_pressed=spatial_mist;volume.focus_mode=Control.FOCUS_NONE;box.add_child(volume)
	volume.toggled.connect(set_spatial_mist)
	var measured:=CheckButton.new();measured.text="Air · measured night / dawn / day";measured.button_pressed=measured_atmosphere;measured.focus_mode=Control.FOCUS_NONE;box.add_child(measured);measured.toggled.connect(set_measured_atmosphere)
	var bloom_air:=CheckButton.new();bloom_air.text="Air · exposure-shaped soft light";bloom_air.button_pressed=coupled_bloom;bloom_air.focus_mode=Control.FOCUS_NONE;box.add_child(bloom_air);bloom_air.toggled.connect(set_coupled_bloom)
	var response:=CheckButton.new();response.name="MeasuredBloomResponse";response.text="Air - measured bloom response (all phases)";response.button_pressed=measured_bloom_response;response.disabled=not bloom_response.available();response.focus_mode=Control.FOCUS_NONE;box.add_child(response)
	response.tooltip_text="Relative bloom gain from nine captured Forest pipelines. Preserves approved Noon gain and existing shape; original clock placement and mirrored evening. Not native radiometry or the full six-scale kernel. OFF restores previous fixed response."
	response.toggled.connect(set_measured_bloom_response)
	var shape:=CheckButton.new();shape.name="SourceBloomShape";shape.text="Air - six-scale spread (experimental)";shape.focus_mode=Control.FOCUS_NONE;shape.button_pressed=source_bloom_shape;box.add_child(shape)
	shape.tooltip_text="Private captured numeric kernels in an original six-level pyramid. Energy normalized; source-relative intensity is separate. Original viewport mapping and phase fade preserve Noon. Higher pass/bandwidth cost; OFF pending validation."
	shape.toggled.connect(set_source_bloom_shape);_shape_toggle=shape;_update_shape_control()
	var source_order:=CheckButton.new();source_order.name="BloomSourceOrder";source_order.text="Air - raw downsample before exposure (experimental)";source_order.focus_mode=Control.FOCUS_NONE;source_order.button_pressed=phase_finish.source_order;box.add_child(source_order)
	source_order.tooltip_text="Original source-order reconstruction with existing exposure statistics. Same intensity; preserved Noon. Mutually exclusive with six-scale spread. Quarter-resolution/phase blend remain approximations."
	source_order.toggled.connect(phase_finish.set_source_order);phase_finish.source_order_toggle=source_order
	var coherent_toggle:=CheckButton.new();coherent_toggle.text="Air · consistent scene / bloom exposure";coherent_toggle.button_pressed=coherent_bloom;coherent_toggle.focus_mode=Control.FOCUS_NONE;coherent_toggle.tooltip_text="Use the same bounded exposure gain for scene and bloom source, before filtering. OFF restores previous source equation. Original Mobile formula, not full native Unreal local exposure.";box.add_child(coherent_toggle);coherent_toggle.toggled.connect(set_coherent_bloom)
	var grade_toggle:=CheckButton.new();grade_toggle.text="Air · private Forest phase LUTs (experimental)";grade_toggle.focus_mode=Control.FOCUS_NONE;grade_toggle.button_pressed=false;grade_toggle.disabled=not grade_review.available();grade_toggle.tooltip_text="Eight captured Forest LUTs at unity input gain; original clock interpolation/mirrored evening. Replaces final grade, not lighting. HDR/F7 only; OFF by default. Native radiometry/clock unresolved.";box.add_child(grade_toggle);grade_toggle.toggled.connect(set_source_grade)
	var finish_toggle:=CheckButton.new();finish_toggle.name="PhaseFinish";finish_toggle.text="Air · humid Forest finishing (Noon preserved)";finish_toggle.button_pressed=phase_finish.requested;finish_toggle.disabled=not phase_finish.available();finish_toggle.focus_mode=Control.FOCUS_NONE;box.add_child(finish_toggle)
	finish_toggle.tooltip_text="Original phase bridge: recovered-shaped exposure and private grading, smoothly returning to the approved Noon. Rendering units/clock are original mappings; phone cost unverified. OFF restores the previous finish."
	finish_toggle.toggled.connect(phase_finish.set_requested);phase_finish.toggle=finish_toggle;phase_finish.source_toggle=grade_toggle
	var hdr_toggle:=CheckButton.new();hdr_toggle.text="Air · preserve HDR highlights (higher bandwidth)";hdr_toggle.button_pressed=hdr_air;hdr_toggle.focus_mode=Control.FOCUS_NONE;box.add_child(hdr_toggle);hdr_toggle.toggled.connect(set_hdr_air)
	var times:=HBoxContainer.new();box.add_child(times)
	for entry:Array in [["Morning",7.],["Day",12.],["Golden",16.5],["Sunset",18.5],["Lantern onset",19.25],["Twilight",19.5],["Night",22.],["Dawn",2.5]]:
		var button:=Button.new();button.text=entry[0];button.focus_mode=Control.FOCUS_NONE;times.add_child(button)
		button.pressed.connect(_choose_hour.bind(float(entry[1])))
	if level.alternate_mist_region != null:
		var low_mist_time := Button.new()
		low_mist_time.text = "Low mist"
		low_mist_time.focus_mode = Control.FOCUS_NONE
		times.add_child(low_mist_time)
		low_mist_time.pressed.connect(_choose_hour.bind(20.25))
	if _weather_profile != null:
		_weather_button = CheckButton.new()
		_weather_button.name = "ForestWeather"
		_weather_button.focus_mode = Control.FOCUS_NONE
		_weather_button.button_pressed = _weather.target > 0.
		_weather_button.toggled.connect(func(value: bool): set_weather(1. if value else 0.))
		box.add_child(_weather_button)
	if is_instance_valid(playable_terrace):
		_add_terrain_toggle(box, playable_terrace, "Bậc thấp cạnh đường rừng")
	if is_instance_valid(playable_boulder):
		_add_terrain_toggle(box, playable_boulder, "Cụm đá ven đường rừng")
	if not basin_boulders.is_empty():
		_add_terrain_toggle(box, basin_boulders[0], "Hai cụm đá ở chân bậc", basin_boulders.slice(1))
	if is_instance_valid(forest_moss):
		var moss := CheckButton.new()
		moss.name = "ForestLedgeMossToggle"
		moss.button_pressed = forest_moss.visible
		moss.focus_mode = Control.FOCUS_NONE
		box.add_child(moss)
		moss.toggled.connect(forest_moss.set_visible)
	if is_instance_valid(forest_understory):
		var understory := CheckButton.new()
		understory.name = "ForestUnderstoryToggle"
		understory.button_pressed = forest_understory.visible
		understory.focus_mode = Control.FOCUS_NONE
		box.add_child(understory)
		understory.toggled.connect(forest_understory.set_visible)
	if is_instance_valid(forest_wall_vines):
		var vines := CheckButton.new()
		vines.name = "ForestWallVinesToggle"
		vines.button_pressed = forest_wall_vines.visible
		vines.focus_mode = Control.FOCUS_NONE
		box.add_child(vines)
		vines.toggled.connect(forest_wall_vines.set_visible)
	if is_instance_valid(exterior_ground):
		var foothills := CheckButton.new()
		foothills.name = "ExteriorGroundToggle"
		foothills.button_pressed = exterior_ground_enabled
		foothills.focus_mode = Control.FOCUS_NONE
		box.add_child(foothills)
		foothills.toggled.connect(func(enabled: bool):
			exterior_ground_enabled = enabled
			refresh_exterior_ground())
	if is_instance_valid(cliff_relief):
		var ridge := CheckButton.new()
		ridge.name = "NorthernRidgelineToggle"
		ridge.button_pressed = _cliff_relief_enabled
		ridge.focus_mode = Control.FOCUS_NONE
		box.add_child(ridge)
		ridge.toggled.connect(func(enabled: bool):
			_cliff_relief_enabled = enabled
			refresh_cliff_vista())
	var cycle:=CheckButton.new();cycle.text="Original GAF day/night preview";cycle.focus_mode=Control.FOCUS_NONE;box.add_child(cycle)
	_cycle_button=cycle
	cycle.toggled.connect(func(value:bool):cycle_enabled=value)
	var compare:=Button.new();compare.text="Compare original / combined graphics (B)";compare.focus_mode=Control.FOCUS_NONE;box.add_child(compare);compare.pressed.connect(_compare_from_settings)
	_exposure_button=CheckButton.new();_exposure_button.text="Bounded local exposure (F7)";_exposure_button.focus_mode=Control.FOCUS_NONE;box.add_child(_exposure_button)
	_exposure_button.disabled=not level.look.local_exposure_available()
	_exposure_button.toggled.connect(func(value:bool):
		level.look.set_local_exposure(value)
		if level.look._exposure_effect!=null:level.look._exposure_effect.set_review_strength(bounded_exposure_strength()))
	var experimental:=CheckButton.new();experimental.text="Legacy sky-only · F12 (replaces local GI)";experimental.focus_mode=Control.FOCUS_NONE;box.add_child(experimental)
	_legacy_sky_button=experimental
	experimental.tooltip_text="Experimental older visibility-only comparison. It replaces the default colored terrain indirect lighting; the two systems never stack."
	experimental.toggled.connect(func(value:bool):level.terrain_sky.set_enabled(value))
	var audio:=CheckButton.new();audio.text="Enable test audio (default off)";audio.button_pressed=audio_enabled;audio.focus_mode=Control.FOCUS_NONE;box.add_child(audio)
	audio.toggled.connect(set_audio_enabled)
	var material_modes:=["original","neutral","cloud","roughness","self_light","combined"]
	_add_player_skin_picker(box)
	var material_picker:=OptionButton.new();material_picker.name="PlayerMaterialComparison";material_picker.focus_mode=Control.FOCUS_NONE
	for label:String in ["Original materials (previous player)","Neutral adapter · no new effects","Cloud shading only","Recovered Valorie roughness only","Recovered view self-light only","Combined · current default"]:material_picker.add_item(label)
	material_picker.select(material_modes.find(level.look.player_material_review));box.add_child(material_picker)
	material_picker.item_selected.connect(func(index:int):level.look.set_player_material_review(material_modes[index]))
	for entry in [["player_local_light_enabled","Player · local colored indirect"],["player_reflection_enabled","Player · broad rough reflection"],["player_skin_enabled","Player · skin softness (approximation)"]]:
		var toggle:=CheckButton.new();toggle.name=entry[0];toggle.text=entry[1];toggle.focus_mode=Control.FOCUS_NONE
		toggle.button_pressed=level.look.get(entry[0]);box.add_child(toggle)
		var property:String=entry[0]
		toggle.toggled.connect(func(value:bool):level.look.set(property,value);if level.get("player_light")!=null:level.player_light.refresh(true))
	_player_material_note=Label.new();_player_material_note.name="SettingsPlayerNote";box.add_child(_player_material_note)
	var phase_material:=CheckButton.new();phase_material.name="PlayerPhaseMaterial";phase_material.text="Player · verified material across phases";phase_material.button_pressed=level.look.player_phase_material_enabled;phase_material.disabled=not level.look.player_material.phase_verified;phase_material.focus_mode=Control.FOCUS_NONE;box.add_child(phase_material)
	phase_material.tooltip_text="Nine captured night-to-day draws use identical Valorie shader, skin/MRES and material scalars. OFF restores the previous Day-only scope. Skin wrap remains an original Mobile approximation."
	phase_material.toggled.connect(level.look.set_player_phase_material)
	var phase_sky:=CheckButton.new();phase_sky.name="PlayerPhaseSky";phase_sky.text="Player · phase-aware indirect (all day)";phase_sky.button_pressed=true;phase_sky.focus_mode=Control.FOCUS_NONE;box.add_child(phase_sky)
	phase_sky.tooltip_text="Original spatial sky follows attributed Forest lighting at all hours. Captured material response has a separate control; rotated sunlight never reuses cached Day bounce. OFF restores the previous sky scope."
	phase_sky.toggled.connect(func(value:bool):
		if level.get("player_light")!=null:level.player_light.set_phase_sky(value))
	var terrain_modes:=["previous","materials","lighting","combined"]
	var terrain_picker:=OptionButton.new();terrain_picker.name="TerrainLightComparison";terrain_picker.focus_mode=Control.FOCUS_NONE
	for label:String in ["Previous terrain graphics","PBR materials only","Local colored indirect only","Combined terrain (default)"]:terrain_picker.add_item(label)
	terrain_picker.select(terrain_modes.find(level.look.terrain_review));box.add_child(terrain_picker)
	terrain_picker.item_selected.connect(func(index:int):level.look.set_terrain_review(terrain_modes[index]))
	var terrain_response:=CheckButton.new();terrain_response.name="TerrainVisibilityResponse";terrain_response.text="Terrain · colored corner response"
	terrain_response.button_pressed=level.look.terrain_visibility_response;terrain_response.focus_mode=Control.FOCUS_NONE;box.add_child(terrain_response)
	terrain_response.toggled.connect(level.look.set_terrain_visibility_response)
	var terrain_sheen:=CheckButton.new();terrain_sheen.name="TerrainDielectricResponse";terrain_sheen.text="Terrain · soft dielectric / reflected light";terrain_sheen.button_pressed=level.look.terrain_dielectric_response;terrain_sheen.focus_mode=Control.FOCUS_NONE;box.add_child(terrain_sheen)
	terrain_sheen.toggled.connect(level.look.set_terrain_dielectric_response)
	for entry in [["captured_scatter","Air · captured Forest scatter color"],["shadowed_scatter","Air · terrain-shadowed scattering"]]:
		var toggle:=CheckButton.new();toggle.name=entry[0];toggle.text=entry[1];toggle.button_pressed=get(entry[0]);toggle.focus_mode=Control.FOCUS_NONE;box.add_child(toggle)
		var property:String=entry[0];toggle.toggled.connect(func(value:bool):set(property,value))
	_terrain_light_note=Label.new();_terrain_light_note.name="SettingsTerrainNote";box.add_child(_terrain_light_note)
	if plants!=null:
		var grass_light:=CheckButton.new();grass_light.text="Grass lighting · MD2 study";grass_light.button_pressed=plants.grass_lighting_enabled
		grass_light.focus_mode=Control.FOCUS_NONE;box.add_child(grass_light);grass_light.toggled.connect(plants.set_grass_lighting)
		var grass_edges:=CheckButton.new()
		grass_edges.name="GrassEdgeSampling"
		grass_edges.text="Khử răng cưa thực vật"
		grass_edges.tooltip_text="Làm mượt mép cắt của cỏ và giảm nhấp nháy màu của hoa, bụi lá ở xa khi dùng Mobile MSAA."
		grass_edges.button_pressed=plants.grass_edge_sampling_enabled
		grass_edges.focus_mode=Control.FOCUS_NONE
		box.add_child(grass_edges)
		grass_edges.toggled.connect(plants.set_grass_edge_sampling)
		var splay:=CheckButton.new();splay.text="Grass spread · captured inclinations";splay.button_pressed=plants.grass_splay_enabled
		splay.focus_mode=Control.FOCUS_NONE;box.add_child(splay);splay.toggled.connect(plants.set_grass_splay)
		var gusts:=CheckButton.new();gusts.text="Grass gusts · recovered MD2 wind";gusts.button_pressed=plants.recovered_wind_enabled
		gusts.focus_mode=Control.FOCUS_NONE;box.add_child(gusts);gusts.toggled.connect(plants.set_recovered_wind)
		var density:=CheckButton.new();density.text="Dense grass only · native card scale";density.button_pressed=plants.dense_grass_review
		density.focus_mode=Control.FOCUS_NONE;box.add_child(density);density.toggled.connect(plants.set_dense_review)
		if not plants.forest_cover_species.is_empty():
			var cover := CheckButton.new()
			cover.name = "ForestCoverGrass"
			cover.text = "Cỏ phủ đất Forest"
			cover.button_pressed = plants.forest_cover_enabled
			cover.focus_mode = Control.FOCUS_NONE
			box.add_child(cover)
			cover.toggled.connect(plants.set_forest_cover)
		if plants.has_forest_ferns():
			var fern := CheckButton.new()
			fern.name = "ForestFernToggle"
			fern.button_pressed = plants.forest_fern_enabled
			fern.focus_mode = Control.FOCUS_NONE
			box.add_child(fern)
			fern.toggled.connect(plants.set_forest_fern)
		for option:String in ["wind_enabled","interactions_enabled"]:
			var toggle:=CheckButton.new();toggle.text="Grass wind" if option=="wind_enabled" else "Player grass / flower interaction"
			toggle.name = "GrassWind" if option == "wind_enabled" else "GrassContact"
			toggle.button_pressed=true;toggle.focus_mode=Control.FOCUS_NONE;box.add_child(toggle)
			toggle.toggled.connect(func(value:bool):plants.set(option,value))
	panel.hide()
	_hint=Label.new();_hint.name="ShowcaseHint";_hint.position=Vector2(18,34);_hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_hint.text="WASD di chuyển · Space nhảy · Chuột trái / E đánh · L ẩn / hiện HUD"
	if not unavailable_reason.is_empty():_hint.text=unavailable_reason;_hint.modulate=Color(1.,.6,.35)
	hud.add_child(_hint)
	_create_atmosphere_overlay(hud)
	_add_level_controls(box)
	_settings.setup(hud, panel, box, _lighting_sliders, status, true)
	panel.visibility_changed.connect(func():
		if not panel.is_visible_in_tree():
			_end_mix_drag(false))

func _create_atmosphere_overlay(hud: CanvasLayer) -> void:
	_vignette=ColorRect.new();_vignette.name="AtmosphereVignette";_vignette.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);_vignette.z_index=-20
	var material:=ShaderMaterial.new();material.shader=preload("res://materials/world_map_atmosphere_vignette.gdshader");_vignette.material=material
	var atmosphere_layer := CanvasLayer.new()
	atmosphere_layer.name = "AtmosphereOverlay"
	atmosphere_layer.layer = hud.layer - 1
	level.add_child(atmosphere_layer)
	atmosphere_layer.add_child(_vignette);_vignette.hide()

func handle_hud_key(event: InputEventKey) -> bool:
	if event.physical_keycode == KEY_L:
		if _settings.search.has_focus() and not event.ctrl_pressed:
			return false
		_settings.toggle_hud()
		return true
	if event.physical_keycode == KEY_ESCAPE:
		return _settings.handle_escape()
	return false

func handle_key(event:InputEventKey)->bool:
	if not private_primary:return false
	if event.physical_keycode == KEY_G and event.ctrl_pressed and level.grove != null and level.grove.spruce_available():
		set_forest_spruce_visible(not level.grove.spruce_visible())
		return true
	if event.physical_keycode==KEY_G and not event.shift_pressed and plants!=null:
		plants.visible=not plants.visible
		if not plants.visible:plants.reset()
		return true
	if event.physical_keycode==KEY_B:_compare_from_settings();return true
	if event.physical_keycode == KEY_F6 and _weather_profile != null:
		var previous := _weather.target
		_settings.remember_edit(set_weather.bind(previous))
		set_weather(0. if previous > 0. else 1.)
		return true
	if event.physical_keycode==KEY_T:
		if event.shift_pressed:
			var previous := cycle_enabled
			_settings.remember_edit(func(): cycle_enabled = previous)
			cycle_enabled=not cycle_enabled
		else:
			_choose_hour(next_shortcut_hour())
		return true
	return false
