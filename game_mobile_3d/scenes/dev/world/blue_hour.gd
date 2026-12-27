extends RefCounted
## A short interval of indirect sky illumination after the direct sun
## disappears. Creek art trials, independent of the calibrated PIX data.
static func phase(minute:float)->float:
	# Fill replaces the disappearing key progressively. The peak precedes
	# the last direct light so the valley never brightens after sunset.
	return smoothstep(1068.,1143.,minute)*(1.-smoothstep(1158.,1268.,minute))

static func tint(env:Environment,minute:float,args,cast:Vector3)->Vector3:
	var wet="indigo_air" in args
	var haze="violet_air" in args
	var porch="porch_air" in args
	if not porch and not wet and not haze and not "willow_air" in args:return cast
	var t=phase(minute)
	if t<=0.:return cast
	var sky=env.sky.sky_material
	var veil=Color("3b535d" if porch else "446071" if wet else "505874" if haze else "37535a")
	var dome=Color("1d384d" if wet else "2a315d" if haze else "223d4b")
	var fill=Color("93aab9" if porch else "91b5c6" if wet else "a6a3c4" if haze else "95b7b2")
	var air=env.fog_light_color.lerp(veil,t*.92)
	var radiant=air.srgb_to_linear()
	env.fog_light_color=air
	env.fog_light_energy*=1.-(.28 if porch else .29 if wet else .11 if haze else .36)*t
	env.fog_depth_end*=1.+(.32 if porch else .18 if wet else .1 if haze else .42)*t
	env.fog_sun_scatter*=1.-t*.8
	sky.set_shader_parameter("valley_air",Vector3(radiant.r,radiant.g,radiant.b)*env.fog_light_energy)
	sky.set_shader_parameter("haze",Color(sky.get_shader_parameter("haze")).lerp(air,t*.74))
	sky.set_shader_parameter("zenith",Color(sky.get_shader_parameter("zenith")).lerp(dome,t*.71))
	env.ambient_light_color=env.ambient_light_color.lerp(fill,t*.91)
	env.ambient_light_energy*=1.+(.04 if porch else .17 if wet else .24 if haze else .21)*t
	var green=Vector3(.047,.048,.038) if porch else Vector3(.058,.102,.074) if wet else Vector3(.095,.12,.114) if haze else Vector3(.098,.146,.058)
	return cast.lerp(green,t)
