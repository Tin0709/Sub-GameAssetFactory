extends RefCounted
## Photo-independent sky and sunlight controls. All clock samples are read
## fresh from the parent rig; the pack never mutates the clock or a LUT.
## The optional host supplies linear sky lobes and the fog publisher.
var direct := true
var shadows := true
var atmosphere := true
var fog := true
var night_light := true
var contact := true
var lantern := 2
var exposure := true
var bloom := true
var grade := true
var vegetation := true
var idea := 3
var shadow_edge := 1.
var balance:=0
# Linear multipliers on the host sky lobes, before fog and grading.
# Keep the clock's daylight curve identical across all night choices.
const NIGHT_FILL := [Vector3(.86,.97,1.28),Vector3(1.47,1.08,.83),Vector3(1.18,.99,.69)]
const NIGHT_COOL := 3
const NIGHT_SILVER := 4
var night_fill:=0
# Attenuation, relative energy, amber mix, shadow opacity. Leave range
# to the host, which also derives water reflection extent from it.
const LAMP_PROFILES := [Vector4(.2,1.,0.,.36),Vector4(.88,1.22,.33,.56),Vector4(1.46,1.74,.21,.54)]
# Meadow shares the focused source, changing only the green receivers.
const MEADOW_LAMP:=3
const PATH_LAMP:=4
# Softer falloff for reading edges beyond the foot of stairs.
const PATH_PROFILE:=Vector4(1.28,1.7922,.21,.54)
var lamp_profile:=0
var plane:=0
var perspective:=false
var daylight := 0.
var night := 0.
var hour := 0.
var focus_depth := 36.
var _restore := []
var _sky: ShaderMaterial
var _sky_base := {}

func remember(obj,field,value):
	_restore.append([obj,field,obj.get(field)])
	obj.set(field,value)

func release():
	for row in _restore:
		if is_instance_valid(row[0]):row[0].set(row[1],row[2])
	_restore.clear()
	if _sky:
		for key in _sky_base:_sky.set_shader_parameter(key,_sky_base[key])
	_sky=null
	_sky_base.clear()

# First-order reflected skylight. Work in the same linear basis as the
# receiving map. Base the lift on the existing radiance, not a map zone.
func _bounce(sky:ShaderMaterial, sun:DirectionalLight3D):
	var raw=sky.get_shader_parameter("center")
	if not raw is Vector3 or daylight<=0.:return
	var center:Vector3=raw
	var clear:=1.-smoothstep(.045,.156,center.y)
	var blend:=daylight
	if balance>=2:blend*=.28+.72*clear
	var field:=center*Vector3(1.14,1.19,1.16+.54*clear)
	var up:=center*Vector3(-.085,.03,.39)
	var vertical:Vector3=sky.get_shader_parameter("vertical")
	var horizontal:Vector3=sky.get_shader_parameter("horizontal")
	# Separate the ratio of sun to sky from the contrast within the
	# sky hemisphere. Both experiments use the clock, never a location.
	if balance>=3:
		var steep:=balance in [4,6]
		var warm:=Color("ffdfb0") if steep else Color("ffe0ba")
		var ratio:=Vector3(.63,.70,.94) if steep else Vector3(.81,.86,1.04)
		var key:=daylight*(.78+.22*clear)
		if balance==6:
			# Keep directional warmth on the light side. Carry some of
			# the sky through the deep shade of the tree line.
			ratio=Vector3(.86,.92,1.06)
		if balance==5:
			# Bounce off the meadow warms low surfaces, while sky-facing
			# slopes and foliage keep a blue fill.
			ratio=Vector3(.93,.97,.97)
			up=field*Vector3(-.48,-.24,.46)
			blend=maxf(blend,.66*key)
		if balance>=7:
			# Open ground gets light from the whole sky. Compare a
			# cooler reduced key with a darker angular sky lobe.
			if balance==9:
				# Keep the warmth on roofs and timbers. Open the
				# green-blue flank of the sky most at solar noon.
				ratio=Vector3(.74,.88,1.015)
				warm=Color("ffedcd")
				up=up.lerp(field*Vector3(-.39,-.31,-.14),.53)
				blend=maxf(blend,.65*key)
			elif balance==7:
				ratio=Vector3(.67,.86,1.01)
				warm=Color("fff4dc")
				up*=Vector3(.72,.80,.85)
			else:
				ratio=Vector3(.78,.89,1.02)
				warm=Color("ffedcd")
				up=field*Vector3(-.39,-.31,-.14)
				blend=maxf(blend,.80*key)
		center*=Vector3.ONE.lerp(ratio,key)
		field*=Vector3.ONE.lerp(ratio,key)
		sun.light_color=sun.light_color.lerp(warm,(.54 if steep else .32)*key)
		if balance==9:
			# The strongest change belongs under a high sun. Do not
			# sap all the warmth from the longer late-day shadows.
			var noon:=smoothstep(7.6,11.7,hour)*(1.-smoothstep(12.5,15.66,hour))
			sun.light_energy*=1.+lerpf(.20,-.051,noon)*key
		elif balance>=7:
			sun.light_energy*=1.+(-.12 if balance==7 else .035)*key
		else:sun.light_energy*=1.+(.29 if steep else .17)*key
	sky.set_shader_parameter("center",center.lerp(field,blend))
	sky.set_shader_parameter("vertical",vertical.lerp(up,blend))
	sky.set_shader_parameter("horizontal",horizontal*(1.-.27*blend))
	sun.light_color=sun.light_color.lerp(Color("fff0cb"),.11*blend)
	sun.light_energy*=1.-.136*blend

# Preserve the host's mean brightness as the reference for the new
# chromaticity. Scale each signed lobe by the same per-channel gain,
# so horizontal occlusion and the clock's orientation survive the shift.
func _moon_gain(center:Vector3) -> Vector3:
	var luminance:=center.dot(Vector3(.2126,.7152,.0722))
	var tint:=Vector3(.91,.98,1.31) if night_fill==NIGHT_SILVER else Vector3(.83,1.,1.68)
	if minf(center.x,minf(center.y,center.z))<=.00001:
		return Vector3.ONE
	return tint*luminance/center

func apply(minutes: float, sun: DirectionalLight3D, sky: ShaderMaterial, guide: OmniLight3D, volume: bool):
	release()
	hour=fposmod(minutes/60.,24.)
	daylight=smoothstep(5.9,8.,hour)*(1.-smoothstep(16.2,19.25,hour))
	night=1.-smoothstep(4.7,6.3,hour)+smoothstep(18.65,20.,hour)
	var evening:=smoothstep(15.,17.5,hour)*(1.-smoothstep(17.5,19.5,hour))
	var soft:=idea==2
	if direct:
		var warmth:=Color(1.,.966,.886) if soft else Color(1.,.984,.945)
		remember(sun,"light_color",sun.light_color.lerp(warmth,daylight*.83))
		remember(sun,"light_energy",sun.light_energy*(1.+(.025 if soft else .135)*daylight+.09*evening))
		if sky and volume:
			_sky=sky
			var cooler:=Vector3(.81,.92,1.16) if soft else Vector3(.692,.824,1.16)
			var shaped:=night_fill in [NIGHT_COOL,NIGHT_SILVER] and night>0.
			var multiplier:=Vector3.ONE.lerp(cooler,daylight).lerp(NIGHT_FILL[night_fill if night_fill<NIGHT_COOL else 0],night)
			var gain:=Vector3.ONE
			if shaped:
				var field=sky.get_shader_parameter("center")
				if field is Vector3:
					gain=Vector3.ONE.lerp(_moon_gain(field*multiplier),night)
				if night_fill==NIGHT_SILVER:
					# The host reuses this light for sunrise before the sky
					# has finished fading. Do not recolour a warm solar key.
					var moon:=night*smoothstep(.025,.20,sun.light_color.b-sun.light_color.r)
					sun.light_color=sun.light_color.lerp(Color("d4e3ff"),moon)
					sun.light_energy*=1.+.18*moon
			for key in ["center","horizontal","vertical"]:
				var raw=sky.get_shader_parameter(key)
				if raw is Vector3:
					_sky_base[key]=raw
					var lobe:Vector3=raw*multiplier
					if shaped:
						lobe*=gain
						if key=="vertical":lobe*=1.-.2*night
					sky.set_shader_parameter(key,lobe)
			if balance>0:_bounce(sky,sun)
	if shadows:
		remember(sun,"shadow_opacity",lerpf(sun.shadow_opacity,(.895 if soft else (.924 if idea==3 else .954)),daylight))
		if direct and balance>0 and volume and sky:
			var center=sky.get_shader_parameter("center")
			if center is Vector3:
				var mix_weight:=daylight*(1. if balance==1 else 1.-.72*smoothstep(.053,.186,center.y))
				sun.shadow_opacity=lerpf(sun.shadow_opacity,.945,mix_weight)
				if balance>=3:sun.shadow_opacity=lerpf(sun.shadow_opacity,.978 if balance==4 else .943 if balance>=6 else .914,daylight)
		remember(sun,"shadow_normal_bias",sun.shadow_normal_bias*.82)
		if shadow_edge!=1. and daylight>0.:
			remember(sun,"shadow_blur",sun.shadow_blur*lerpf(1.,shadow_edge,daylight))
	if night_light and guide and guide.visible:
		var profile:Vector4=PATH_PROFILE if lamp_profile==PATH_LAMP else LAMP_PROFILES[2 if lamp_profile==MEADOW_LAMP else lamp_profile]
		var opacity:=minf(.36,guide.shadow_opacity)
		var falloff:=maxf(.2,guide.omni_attenuation)
		var tint:=guide.light_color.lerp(Color("ffc887"),.32*night)
		var blend:=night if lamp_profile>0 else 0.
		remember(guide,"shadow_opacity",lerpf(opacity,profile.w,blend))
		remember(guide,"omni_attenuation",lerpf(falloff,profile.x,blend))
		var color:=tint.lerp(Color("ffa985"),profile.z*blend)
		if lamp_profile==PATH_LAMP:
			color=color.lerp(Color("fff2da"),.18*blend)
		remember(guide,"light_color",color)
		remember(guide,"light_energy",guide.light_energy*.85*lerpf(1.,profile.y,blend))

func air(settings:Dictionary, inside:float):
	if not fog:
		for key in ["volume_density","fog_opacity","depth_optical","scatter_energy","morning_optical"]:
			if settings.has(key):settings[key]=0.
		if settings.has("near_layer"):settings.near_layer.y=0.
		return
	if not atmosphere or not settings.has("volume_density"):return
	var weight:=1.-smoothstep(.04,.97,inside)
	# Keep the mist around the path while letting hair and arms break the halo.
	if night_light and settings.has("player_light_weight"):
		var gain:=.25 if lantern==1 else .48
		settings.player_light_weight*=lerpf(1.,gain,night*weight)
	var low_sun:=smoothstep(14.,17.4,hour)*(1.-smoothstep(17.4,19.1,hour))
	var soft:=idea==2
	var distance_gain:=clampf(focus_depth/36.,.65,1.4)
	if settings.has("near_layer"):
		settings.near_layer.x=lerpf(settings.near_layer.x,maxf(2.,focus_depth-9.3),.62*weight)
		settings.near_layer.y*=lerpf(1.,1.+.34*night-.56*low_sun,weight)
	# Concentrate scattering beyond the player, not at the camera.
	settings.volume_density*=lerpf(1.,(1.+(.50 if soft else .21)*daylight-.40*low_sun+.14*night)*(1.-.65*low_sun)/distance_gain,weight)
	if settings.has("linear_scatter_rgb"):
		var hue:=Vector3(.28,.486,.846) if soft else Vector3(.24,.384,.68)
		hue=hue.lerp(Vector3(.56,.426,.654),low_sun)
		settings.linear_scatter_rgb=settings.linear_scatter_rgb.lerp(hue,daylight*.56*weight)
	if settings.has("scatter_energy"):
		settings.scatter_energy*=1.-.44*low_sun*weight
	# The CP14 follow lens is perspective. The near ortho volume is
	# intentionally inactive there. Move the main depth onset behind
	# the walker's sight line and concentrate scatter in the distance.
	if plane>0 and perspective and settings.has("fog_begin") and settings.has("fog_end"):
		var cursor:=clampf(focus_depth,2.,float(settings.fog_end)-4.)
		var onset:=cursor+(2.15 if plane==1 else .32)
		var gain2:=weight*(.75+.25*daylight)
		settings.fog_begin=lerpf(settings.fog_begin,maxf(settings.fog_begin,onset),gain2)
		settings.volume_density*=1.+(.19 if plane==1 else -.39)*daylight*weight
		if settings.has("scatter_energy"):
			settings.scatter_energy*=1.-(.16 if plane==1 else .40)*daylight*weight
		if settings.has("player_light_weight") and night_light:
			settings.player_light_weight*=1.-(.60 if plane==1 else .29)*night*weight
