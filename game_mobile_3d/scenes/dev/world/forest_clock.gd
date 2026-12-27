extends RefCounted
## Editor cache of lighting scalars only. No camera-space fields, geometry or pixel data.
const Track=preload("../map_and_gameplay/forest_track.gd")
const FILE="user://creek_gameplay_03.bin"
const MORE=["ambient_light_source","ambient_light_sky_contribution","tonemap_mode","tonemap_white","adjustment_enabled","adjustment_brightness","fog_enabled","fog_mode","fog_sky_affect","fog_density","fog_sun_scatter","glow_hdr_scale","glow_hdr_luminance_cap","glow_strength","glow_blend_mode","reflected_light_source"]
const FX=["_review_strength","_air_bloom","_air_response","_air_spread","_bloom_shadow_support","_bloom_local_response","_bloom_prefilter","_coherent_bloom_source","_scene_edge"]
const TORCH=["shadow_bias","shadow_normal_bias","shadow_blur","shadow_enabled"]
const SHADOW=["shadow_bias","shadow_normal_bias","directional_shadow_max_distance","directional_shadow_mode","directional_shadow_blend_splits","directional_shadow_split_1","directional_shadow_split_2","directional_shadow_split_3","directional_shadow_fade_start","light_angular_distance"]
const SIGNALS=["reference_hour","local_exposure_mix_scale","local_exposure_shadow_lift","green_shadow_exposure_trim","reference_finish_mix_scale","daylight_exposure_neighborhood_weight","lantern_exposure_amount","shadow_color_detail_weight","daylight_shadow_grade_weight","daylight_green_grade_weight","daylight_shadow_luminance","daylight_shadow_edge_contrast","night_soft_bloom_weight","twilight_soft_bloom_weight","daylight_bloom_diffusion_weight","daylight_air_chroma","daylight_shade_retention"]
const SCALES=["foot_contact","zoom_exposure_guide","bloom_diffusion","display_edge_strength","humid_depth","daylight_haze","humid_light","daylight_haze_spill"]
static func blade_profile(mat):
	var data=[]
	for field in ["tinted_grass","native_grass_albedo","base_tint","tip_tint","grass_blade_gain","study_grass_up_weight","study_transmission","study_grass_direct_light","splayed_rest_motion","study_grass_shadow_height","study_grass_ground_tone","study_grass_sky_height","grass_step_coverage","study_ground_sky_mix","study_twilight_ground_ambient","ground_mask_enabled","study_grass_sunlight_stability","study_grass_night_albedo"]:
		data.append(mat.get_shader_parameter(field))
	return data

# Orthographic exposure uses independent night and day kernels. The
# previous fixed sample at 14.5 m is exactly 1 even with both enabled.
static func exposure_kernel(sc)->Vector4:
	var profile=sc._biome_profile
	var scale=sc._lighting_scale(&"zoom_exposure_blur")
	var curve=preload("res://scripts/biome_day_night.gd")
	var time=fposmod(sc.hour,24.)/24.
	var day=sc._daylight_grade_phase()*profile.zoom_exposure_blur_strength
	var night=curve.sample_curve(profile.night_zoom_exposure_blur_by_hour,time,0.)
	var detail=curve.sample_curve(profile.daylight_zoom_exposure_footprint_by_hour,time,0.)
	return Vector4(day*scale,clampf(night,0.,1.)*scale,detail*scale,profile.zoom_exposure_reference_size)

static func zoom_response(params:Vector4,size:float)->float:
	if size<=18.:return 1.
	var weight=maxf(params.x,params.y*(1.-smoothstep(26.,29.,size)))
	var base=lerpf(1.,18./minf(size,26.),weight)
	var window=smoothstep(20.,26.,size)*(1.-smoothstep(31.,38.,size))
	return lerpf(base,clampf(params.w/maxf(params.w,size),.5,base),window*params.z)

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
	values["zoom_kernel"]=exposure_kernel(sc)
	# Preserve only the atmospheric response. The source is placed at a real county fixture.
	var source:PackedFloat32Array=sc._path_air_source()
	# Neither the original atlas nor the original placement indices apply to this terrain.
	var sunlight=sc.directional_air.parameters().slice(0,4)
	var response=sc._directional_mist_response()
	var grass=sc.plants.grass_light if sc.plants else null
	var roots=[]
	if grass and grass.active:
		roots=[grass._ground_sky_state,grass._grass_shade_color,grass._turf_ambient_color,
			grass._grass_root_tone,grass._grass_ground_tone,grass._sky_height,grass._grass_root_palette,
			grass._step_coverage,grass._twilight_ambient]
	var point=Track.read_values(sc._player_light,TORCH)
	point.append(sc._player_light.shadow_opacity if sc._player_light.shadow_enabled else 0.)
	var sun=sc.projected_sun
	# Use the running clock, not wall time captured during a lighting bake.
	# Do not transplant the local path alignment from the Forest.
	var clouds=[level.look.direct_clouds_active(),level.look._cloud_shape,sun._weight,
		sun._shift,sun._softness,sun._mip_bias,sun._opening_recovery,sun._contrast]
	return {"clouds":clouds,"roots":roots,"sunlight":sunlight,"response":response,"road_air":source.slice(3) if not source.is_empty() else source,"torch":point,"light":light,"sky":before,"fx":Track.read_values(fx,FX),"sun":Track.read_values(level.get_node("Sun"),SHADOW),
		"mist":mist,"signals":values,"base":sc.mist._base,"lut":env.adjustment_color_correction.resource_path,
		"scatter":scatter,"regions":Vector3(sc.mist._local_gain,sc.mist._other_local_gain,sc.mist._additional_gain),
		"night":sc.mist._additional_region==level.night_mist_region,
		"sky_rgb":env.sky.sky_material.get_shader_parameter("center"),
		"poles":[env.sky.sky_material.get_shader_parameter("vertical"),env.sky.sky_material.get_shader_parameter("horizontal")],"spawn_y":level.spawn_position.y,
		"order":sc.phase_finish.source_order,"radius":sc.mist._radius,"tile":sc.mist.screen_tile_pixels,
		"noise":sc.mist.noise_strength,"kernel":sc.mist.recovered_point_kernel}

# Keep the whole day addressable without retaining 1,440 deep dictionaries.
# Slabs are independent so scrubbing the dial does not seek through the day.
const STEP=15
const PACKED="user://creek_gameplay_04.bin"
static func pack_day(frames):
	var slabs=[]
	for first in range(0,1440,STEP):
		var raw=var_to_bytes(frames.slice(first,first+STEP))
		slabs.append([raw.size(),raw.compress(FileAccess.COMPRESSION_ZSTD)])
	return slabs

# Identify the gameplay inputs to the scalar cache independently of art
# content and world layout. The signature follows the slabs so older
# readers can still use the same local edition.
const SOURCES=[
	"scenes/WorldMap.tscn","scenes/dev/map_and_gameplay/forest_track.gd",
	"scripts/world_map_showcase.gd","scripts/world_map_showcase_palette.gd",
	"scripts/world_map_forest_atmosphere.gd","scripts/world_map_ambient_recipe.gd",
	"scenes/dev/actions_stuff_research/overworld_fidelity_v001/world_map_grass_light.gd",
	"scripts/world_map_directional_air.gd","scripts/world_map_look.gd",
	"scripts/world_map_projected_sun.gd","materials/world_map_clouds.gdshaderinc",
	"scripts/world_map_path_lamppost.gd","scripts/world_map_forest_path_light.gd",
	"scripts/world_map_atmosphere_volume.gd","scripts/world_map_phase_finish.gd",
	"scripts/world_map_bloom_source.gd","scripts/world_map_player_lantern.gd",
	"scripts/biome_graphics_profile.gd","scripts/biome_day_night.gd",
	"scripts/biome_render_settings.gd","scripts/ground_haze_profile.gd",
	"scripts/world_map_player_contact.gd","materials/world_map_player_contact.gdshaderinc",
	"assets/graphics/biomes/forest_reference.tres","assets/graphics/biomes/forest_overcast.tres",
	"assets/graphics/biomes/grass_blade_daylight.tres"]
static func signature():
	var keys=PackedStringArray(["clock4.8",Engine.get_version_info().string])
	for path in SOURCES:
		var digest=FileAccess.get_sha256("res://"+path)
		if digest.is_empty():return ""
		keys.append(digest)
	return "".join(keys).sha256_text()

static func store_day(frames,stamp:=""):
	if frames.size()!=1440:return false
	for frame in frames:
		if not valid(frame):return false
	var slabs=pack_day(frames)
	for first in range(0,1440,STEP):
		var seen=unpack(slabs,first)
		if seen.size()!=STEP:return false
		for j in STEP:
			if frames[first+j]!=seen[j]:return false
	var file=FileAccess.open(PACKED+".partial",FileAccess.WRITE)
	if not file:return false
	file.store_var(slabs)
	file.store_pascal_string(stamp)
	file.flush()
	if file.get_error()!=OK:return false
	file.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(PACKED+".partial"),ProjectSettings.globalize_path(PACKED))==OK

static func unpack(slabs,minute):
	var part=slabs[int(minute/STEP)]
	if not part is Array or part.size()!=2 or not part[0] is int or part[0]<1 or part[0]>1048576 or not part[1] is PackedByteArray:return []
	var decoded=part[1].decompress(part[0],FileAccess.COMPRESSION_ZSTD)
	if decoded.size()!=part[0]:return []
	var block=bytes_to_var(decoded)
	if not block is Array or block.size()!=STEP:return []
	return block

static func local(status:Dictionary={}):
	if not OS.has_feature("editor"):return []
	if FileAccess.file_exists(PACKED):
		var source=FileAccess.open(PACKED,FileAccess.READ)
		if not source:return []
		var slabs=source.get_var(false)
		if slabs is Array and slabs.size()*STEP==1440 and not unpack(slabs,720).is_empty():
			var stamp=source.get_pascal_string() if source.get_position()<source.get_length() else ""
			status["current"]=not stamp.is_empty() and stamp==signature()
			return slabs
	if not FileAccess.file_exists(FILE):return []
	var file=FileAccess.open_compressed(FILE,FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
	if not file:return []
	var frames=file.get_var(false)
	if not frames is Array or frames.size()!=1440:return []
	for row in frames:
		if not valid(row):return []
	if store_day(frames):print("Clock compressed · verified 1440 original samples")
	return pack_day(frames)

static func valid(row):
	if not row is Dictionary or not row.has_all(["scatter","regions","night","poles","mist","light","fx","sky","sun","signals","sky_rgb","lut","tile","order","radius","spawn_y","base","noise","kernel"]):return false
	if row.has("roots") and (not row.roots is Array or row.roots.size() not in [0,9]):return false
	if row.has("sunlight") and (not row.sunlight is PackedFloat32Array or row.sunlight.size()!=4 or not row.get("response") is Vector2):return false
	if row.has("road_air") and (not row.road_air is PackedFloat32Array or row.road_air.size() not in [0,9]):return false
	if row.lut!="res://assets/graphics/meadow_daylight_v5/day_balanced.res" or row.sky.size()!=Track.SKY.size()+MORE.size():return false
	if row.light.size()!=12 or row.fx.size()!=FX.size() or row.sun.size()!=SHADOW.size() or row.mist.is_empty():return false
	return true
