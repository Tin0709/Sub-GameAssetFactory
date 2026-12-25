extends RefCounted
## Private editor review cache. Only light parameters, never geometry, textures or probes.
const FILE:="user://pine_forest_light_v1.bin"
const SAMPLE_COUNT:=1440
const LIGHT:= ["basis","light_color","light_energy","shadow_opacity","shadow_blur"]
const SKY:= ["ambient_light_color","ambient_light_energy","tonemap_exposure","adjustment_saturation",
	"adjustment_contrast","fog_light_color","fog_depth_begin","fog_depth_end","fog_depth_curve",
	"fog_light_energy","glow_intensity","glow_bloom","glow_hdr_threshold","glow_enabled"]
const LAMP:= ["light_energy","light_color","omni_range","omni_attenuation","visible"]
var samples:Array=[]

static func read_values(source:Object,keys:Array)->Array:
	var values:=[]
	for key in keys:values.append(source.get(key))
	return values

static func write_values(dest:Object,keys:Array,values:Array)->void:
	for i in keys.size():dest.set(keys[i],values[i])

static func measure(world:Node)->Array:
	var sc=world.showcase
	var env:Environment=world.get_node("WorldEnvironment").environment
	return [read_values(world.get_node("Sun"),LIGHT),read_values(env,SKY),read_values(sc._player_light,LAMP),
		sc.grass_blade_gain(),sc.grass_shadow_height_scale(),sc.grass_shadow_tip_taper(),
		sc.grass_shadow_footprint_scale(),sc.grass_shadow_wind_scale(),sc.grass_sunlight_stability(),
		sc.grass_direct_light_state(),sc.grass_night_albedo_mix(),sc._forest_medium_key_energy]

func load_local()->bool:
	if not OS.has_feature("editor") or not FileAccess.file_exists(FILE):return false
	var file:=FileAccess.open_compressed(FILE,FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
	if not file:return false
	var data:Variant=file.get_var(false)
	if not data is Array or data.size()!=SAMPLE_COUNT:return false
	for row in data:
		if not row is Array or row.size()!=12 or row[0].size()!=LIGHT.size() or row[1].size()!=SKY.size() or row[2].size()!=LAMP.size():return false
	samples=data
	return true

func apply(lab:Node,minutes:int)->void:
	if samples.is_empty():return
	var row:Array=samples[minutes%SAMPLE_COUNT]
	write_values(lab.sun,LIGHT,row[0])
	write_values(lab.env,SKY,row[1])
	if is_instance_valid(lab.showcase._player_light):
		write_values(lab.showcase._player_light,LAMP,row[2])
	lab.showcase._forest_medium_key_energy=row[11]
	for mat in lab.cover._plants:
		if not mat.get_shader_parameter("tinted_grass"):continue
		mat.set_shader_parameter("grass_blade_gain",row[3])
		mat.set_shader_parameter("study_grass_shadow_height",row[4])
		mat.set_shader_parameter("study_grass_shadow_tip_taper",row[5])
		mat.set_shader_parameter("study_grass_shadow_footprint",row[6])
		mat.set_shader_parameter("study_grass_shadow_wind",row[7])
		mat.set_shader_parameter("study_grass_sunlight_stability",row[8])
		mat.set_shader_parameter("study_grass_direct_light",row[9])
		mat.set_shader_parameter("study_grass_night_albedo",row[10])
