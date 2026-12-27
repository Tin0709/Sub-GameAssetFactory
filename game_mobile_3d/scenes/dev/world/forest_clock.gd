extends RefCounted
## Editor cache of lighting scalars only. No camera-space fields, geometry or pixel data.
const Track=preload("../map_and_gameplay/forest_track.gd")
const FILE="user://creek_gameplay_03.bin"
const MORE=["ambient_light_source","ambient_light_sky_contribution","tonemap_mode","tonemap_white","adjustment_enabled","adjustment_brightness","fog_enabled","fog_mode","fog_sky_affect","fog_density","fog_sun_scatter","glow_hdr_scale","glow_hdr_luminance_cap","glow_strength","glow_blend_mode","reflected_light_source"]
const FX=["_review_strength","_air_bloom","_air_response","_air_spread","_bloom_shadow_support","_bloom_local_response","_bloom_prefilter","_coherent_bloom_source","_scene_edge"]
const SHADOW=["shadow_bias","shadow_normal_bias","directional_shadow_max_distance","directional_shadow_mode","directional_shadow_blend_splits","directional_shadow_split_1","directional_shadow_split_2","directional_shadow_split_3","directional_shadow_fade_start","light_angular_distance"]
const SIGNALS=["reference_hour","local_exposure_mix_scale","local_exposure_shadow_lift","green_shadow_exposure_trim","reference_finish_mix_scale","daylight_exposure_neighborhood_weight","lantern_exposure_amount","shadow_color_detail_weight","daylight_shadow_grade_weight","daylight_green_grade_weight","daylight_shadow_luminance","daylight_shadow_edge_contrast","night_soft_bloom_weight","twilight_soft_bloom_weight","daylight_bloom_diffusion_weight","daylight_air_chroma","daylight_shade_retention"]
const SCALES=["zoom_exposure_guide","bloom_diffusion","display_edge_strength","humid_depth","daylight_haze","humid_light","daylight_haze_spill"]
static func read(level):
	var sc=level.showcase
	var env=level.get_node("WorldEnvironment").environment
	var fx=level.look._exposure_effect
	var light=Track.measure(level)
	var env_keys=Track.SKY+MORE
	var before=Track.read_values(env,env_keys)
	for key in sc.phase_finish._saved:
		before[env_keys.find(key)]=sc.phase_finish._saved[key]
	var mist=sc.mist._profile.duplicate()
	# No WorldMap-specific positions in the county.
	var scatter=mist.get("near_scatter",Vector3.ZERO).z
	for key in ["near_scatter","rear_ambient"]:mist.erase(key)
	var values={}
	for key in SIGNALS:values[key]=sc.call(key)
	for key in SCALES:values[key]=sc._lighting_scale(key)
	values["zoom"]=sc.zoom_exposure_blur_scale(14.5)
	return {"light":light,"sky":before,"fx":Track.read_values(fx,FX),"sun":Track.read_values(level.get_node("Sun"),SHADOW),
		"mist":mist,"signals":values,"base":sc.mist._base,"lut":env.adjustment_color_correction.resource_path,
		"scatter":scatter,"regions":Vector3(sc.mist._local_gain,sc.mist._other_local_gain,sc.mist._additional_gain),
		"night":sc.mist._additional_region==level.night_mist_region,
		"sky_rgb":env.sky.sky_material.get_shader_parameter("center"),
		"poles":[env.sky.sky_material.get_shader_parameter("vertical"),env.sky.sky_material.get_shader_parameter("horizontal")],"spawn_y":level.spawn_position.y,
		"order":sc.phase_finish.source_order,"radius":sc.mist._radius,"tile":sc.mist.screen_tile_pixels,
		"noise":sc.mist.noise_strength,"kernel":sc.mist.recovered_point_kernel}

static func local():
	if not OS.has_feature("editor") or not FileAccess.file_exists(FILE):return []
	var file=FileAccess.open_compressed(FILE,FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
	if not file:return []
	var frames=file.get_var(false)
	if not frames is Array or frames.size()!=1440:return []
	for row in frames:
		if not row is Dictionary or not row.has_all(["scatter","regions","night","poles","mist","light","fx","sky","sun","signals","sky_rgb","lut","tile","order","radius","spawn_y","base","noise","kernel"]):return []
		if row.lut!="res://assets/graphics/meadow_daylight_v5/day_balanced.res" or row.sky.size()!=Track.SKY.size()+MORE.size():return []
		if row.light.size()!=12 or row.fx.size()!=FX.size() or row.sun.size()!=SHADOW.size() or row.mist.is_empty():return []
	return frames
