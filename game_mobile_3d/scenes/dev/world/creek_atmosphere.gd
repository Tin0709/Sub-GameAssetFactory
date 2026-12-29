extends RefCounted
## Portable CP12 finish. Apply once to the camera-owned copy after MainStreet
## has updated the individual building circuits and stained-glass projections.
const Forest=preload("res://assets/graphics/biomes/forest_reference.tres")
const Render=preload("res://scripts/biome_render_settings.gd")
const LUMA=Vector3(.2126,.7152,.0722)

# The same Forest resources as WorldMap, sampled only on a clock change.
static func foliage(light, mat:ShaderMaterial, enabled:bool, leaf_gain:=Vector3.ONE):
	var hour:float=light.minutes/60.
	var day:=smoothstep(5.25,7.6,hour)*(1.-smoothstep(16.85,20.4,hour)) if enabled and light.lit else 0.
	var cue:=Forest.canopy_response(hour,.25*day)
	var canopy:=Forest.canopy_tint(hour,.32*day)*Vector3.ONE.lerp(Forest.canopy_day_gain,.45*day)
	var tip:=Forest.grass_blade_gain(hour,.46*day)*(1.+.53*day)
	mat.set_shader_parameter("canopy_gain",canopy*leaf_gain)
	mat.set_shader_parameter("tip_gain",tip)
	mat.set_shader_parameter("shade_lift",clampf(cue.x-1.,0.,.45))
	mat.set_shader_parameter("root_gain",pow(2.,-Forest.source_grass_root_contact_ev*day))

static func apply(light, env:Environment, subject_depth:=0.)->Color:
	var h:float=fposmod(light.minutes/60.,24.)
	var p:Dictionary=light.palette.sample(h,{},true)
	var noon:Dictionary=light.palette.sample(12.,{},true)
	var dawn:=smoothstep(4.9,6.5,h)*(1.-smoothstep(6.5,9.,h))
	var dusk:=smoothstep(16.,17.8,h)*(1.-smoothstep(18.3,20.3,h))
	var day:=smoothstep(5.25,7.6,h)*(1.-smoothstep(16.85,20.4,h))
	var horizon:=Color("28365b").lerp(Color("adc9e3"),day).lerp(p.horizon,.22)
	horizon=horizon.lerp(Color("ffc899"),dawn*.53+dusk*.72)
	if not light.lit:return horizon

	# The visible sky replaces the study's irradiance sky. Recover its measured
	# chroma without multiplying its full energy into the calibrated interior fill.
	if light.active:
		var rgb:Vector3=light.env.sky.sky_material.get_shader_parameter("center")
		var base:=env.ambient_light_color.srgb_to_linear()
		if rgb.dot(LUMA)>.00001:
			rgb*=Vector3(base.r,base.g,base.b).dot(LUMA)/rgb.dot(LUMA)
			env.ambient_light_color=base.lerp(Color(rgb.x,rgb.y,rgb.z),.38).linear_to_srgb()
		if light.fill.twilight_available():
			# Verified local PIX 07/08 diffuse ratios, same 50% review setting as WorldMap.
			Forest.apply_twilight_sky(env,h,.5,light.fill.twilight_rgb_to_green)
	env.ambient_light_color=Forest.tint_ambient(h,env.ambient_light_color,.42)
	env.ambient_light_color=Forest.evening_sky_color(h,env.ambient_light_color,.32)
	env.ambient_light_energy*=Forest.surface_sky_scale(h,0.,.28)
	light.sun.shadow_blur=Forest.shadow_blur*Forest.shadow_edge_blur_hour_scale(h)
	light.sun.shadow_opacity=lerpf(1.,Forest.shadow_opacity,.32)

	# WorldMap's 23–47 m fog interval is framed for a close orthographic
	# view. Use one depth pass over the valley, retaining clear front rooms.
	var scatter:Vector4=Forest.sample_mist_sky_scatter(h/24.,env)
	var haze:=horizon.darkened(.115).srgb_to_linear()
	if scatter.w>.0:
		haze=haze.lerp(Color(scatter.x,scatter.y,scatter.z),clampf(scatter.w*.24,0.,.25))
	var source:Color=light.env.fog_light_color
	haze=haze.lerp(source.srgb_to_linear(),.14)
	var moisture:=clampf((float(p.fog_amount)-float(noon.fog_amount))*4.+.45*dawn+.38*dusk,0.,1.)
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_curve=lerpf(1.3,1.04,moisture)
	env.fog_sky_affect=.065
	env.fog_sun_scatter=(.14+.38*(dawn+dusk))*day
	env.fog_light_energy=lerpf(Forest.fog_light_energy,1.,.58)
	Render.apply_depth_fog(env,haze.linear_to_srgb(),.91,lerpf(35.,20.,moisture),lerpf(557.,406.,moisture))
	# Rescale the Forest morning / afternoon transfer to a 3 km² valley.
	# No scene-local mist atlas or second compositing pass. Protect the
	# orthographic subject plane and suppress the bright forward lobe.
	if not "--flat-air" in OS.get_cmdline_user_args():
		var front:=Forest.sample_mist_front(h/24.,1.)
		var entry:=Forest.sample_mist_entry_scatter(h/24.)*.25
		var shade:=Forest.sunlit_mist_response_by_hour.sample_baked(h/24.)
		var veil:=clampf(front.x*.36+entry*.51,0.,1.)
		env.fog_depth_begin=maxf(subject_depth+1.,lerpf(env.fog_depth_begin,6.,veil))
		env.fog_depth_curve=lerpf(env.fog_depth_curve,.93,veil)
		env.fog_sun_scatter*=1.-.63*shade
		env.fog_light_energy*=1.+.085*front.y-.14*shade
		env.fog_light_color=haze.lerp(Color("93b7cf").srgb_to_linear(),.32*veil).linear_to_srgb()
	# Replace values in the existing Filmic pass. No second LUT, screen
	# compositor, local exposure buffer or CanvasLayer post-processing.
	var sat:float=Forest.saturation*p.saturation/noon.saturation
	Render.apply_grade(env,lerpf(1.09,Forest.contrast,.52),lerpf(.88,sat,.55))
	Render.apply_bloom(env,env.glow_enabled,lerpf(env.glow_intensity,Forest.glow_intensity,.38),
		lerpf(env.glow_bloom,Forest.glow_bloom,.22),Forest.glow_hdr_threshold)
	env.tonemap_exposure=lerpf(light.exposure*1.07,Forest.exposure*float(p.exposure)/float(noon.exposure),.21)
	return horizon

static func landscape(light,env:Environment,creek_light:=true,subject_depth:=0.):
	var day=smoothstep(320.,455.,light.minutes)*(1.-smoothstep(1010.,1210.,light.minutes))
	var sky=ShaderMaterial.new()
	sky.shader=preload("horizon.gdshader")
	var dusk=smoothstep(960.,1070.,light.minutes)*(1.-smoothstep(1090.,1190.,light.minutes))
	var dawn=smoothstep(310.,386.,light.minutes)*(1.-smoothstep(390.,494.,light.minutes))
	var horizon=Color("243354").lerp(Color("accaef"),day).lerp(Color("ffc085"),dusk*.85+dawn*.57)
	var zenith=Color("091333").lerp(Color("4582b8"),day)
	if creek_light:
		horizon=apply(light,env,subject_depth)
		if light.lit and not "--flat-air" in OS.get_cmdline_user_args():
			var air:Color=env.fog_light_color.srgb_to_linear()
			sky.set_shader_parameter("valley_air",Vector3(air.r,air.g,air.b)*env.fog_light_energy)
			sky.set_shader_parameter("valley_blend",1.)
		var palette=light.palette.sample(light.minutes/60.,{},true)
		zenith=zenith.lerp(palette.sky,.37)
		# The shared key turns toward sunrise from 03:45 to 04:00.
		# Fade its disk before that turn, while stars follow sky brightness.
		sky.set_shader_parameter("stars",1.-smoothstep(294.,381.,light.minutes)+smoothstep(1152.,1270.,light.minutes))
		sky.set_shader_parameter("moon",1.-smoothstep(180.,225.,light.minutes)+smoothstep(1165.,1270.,light.minutes))
		sky.set_shader_parameter("low_sun",dusk+dawn)
	sky.set_shader_parameter("zenith",zenith)
	sky.set_shader_parameter("haze",horizon)
	sky.set_shader_parameter("sun_axis",light.sun.global_basis.z)
	sky.set_shader_parameter("day",day)
	env.sky=Sky.new()
	env.sky.radiance_size=Sky.RADIANCE_SIZE_32
	env.sky.sky_material=sky
	env.background_mode=Environment.BG_SKY
	return horizon
