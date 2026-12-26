extends RefCounted
## Use WorldMap's editor-only response tracks. Hours are review positions.
const SkyRecipe=preload("res://scripts/world_map_ambient_recipe.gd")
const HOURS:=[7.,12.,16.5,22.]
const CLIMATE=preload("res://assets/graphics/biomes/evergreen.tres")
var forest:=preload("res://scripts/world_map_forest_atmosphere.gd").new()
var key:=preload("res://scripts/world_map_key_response.gd").new()
var fill:=preload("res://scripts/world_map_sky_response.gd").new()
var direction:=preload("res://scripts/world_map_light_direction.gd").new()
var palette:=preload("res://scripts/world_map_showcase_palette.gd").new()
var env:=Environment.new()
var sun:DirectionalLight3D
# Optional rural review. Keep the measured elevation and response; only
# change the bearing. The Moon tracks the same single-key light at night.
var east_west:=false
var active:=false
var phase:=1
var minutes:=720
var exposure:=1.
var lit:=true

func setup(world:WorldEnvironment,light:DirectionalLight3D)->void:
	sun=light
	world.environment=env
	active=key.available() and direction.available() and fill.available() and forest.available()
	env.sky=SkyRecipe.create_sky()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution=1.
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_white=4.4
	env.background_mode=Environment.BG_COLOR
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_curve=.8
	env.glow_hdr_threshold=.86
	env.adjustment_enabled=true
	set_phase(1)

func set_phase(index:int)->void:
	set_minutes(roundi(HOURS[index]*60.))

func next_phase()->void:
	for i in HOURS.size():
		if HOURS[i]*60.>minutes:
			set_phase(i)
			return
	set_phase(0)

func set_minutes(value:int)->void:
	# Leave the thumb at the right endpoint, but sample midnight there.
	minutes=clampi(value,0,1440)
	var h:=(minutes%1440)/60.
	phase=HOURS.find(h)
	var p:=palette.sample(h,{},true)
	var rgb:Vector3=Vector3(p.key.r,p.key.g,p.key.b)*p.energy
	var ambient:Vector3=Vector3(p.ambient.r,p.ambient.g,p.ambient.b)*p.ambient_energy
	var axis:=Basis.from_euler(Vector3(p.pitch,p.yaw,0)*PI/180.).z
	env.fog_light_color=p.fog
	env.fog_depth_begin=15.
	env.fog_depth_end=70.
	if active:
		var noon:=forest.sample(12.)
		var phase_data:=forest.sample(h)
		# Art-directed noon anchor for an open clearing. Keep the linear ratios.
		rgb=Vector3(1.13,.79,.5)*noon.key_color_scale*noon.key_scale*key.sample_evening(h,1.)
		ambient=Vector3(.66,.72,.83)*noon.ambient_tint*noon.ambient_energy_scale*fill.sample(h)
		axis=direction.sample(h,Vector3(-.79,.64,-.12).normalized())
		var night:float=CLIMATE.moon_balance_weight(h,1.)
		if night>0.:
			var moon:=Color(p.key).srgb_to_linear()
			var blue:=Vector3(moon.r,moon.g,moon.b)
			var luma:=Vector3(.2126,.7152,.0722)
			rgb=rgb.lerp(blue*(rgb.dot(luma)/blue.dot(luma)),night)
			ambient=ambient.lerp(ambient*blue*3.5,night)
		var tint:Vector3=phase_data.fog_color
		env.fog_light_color=Color(tint.x,tint.y,tint.z)
		env.fog_depth_begin=phase_data.fog_begin
		env.fog_depth_end=phase_data.fog_end
		env.fog_density=phase_data.fog_opacity
		env.glow_intensity=.34*phase_data.glow_scale
		env.glow_bloom=.009*phase_data.bloom_scale
		env.adjustment_contrast=phase_data.contrast_scale*1.06
		env.adjustment_saturation=phase_data.saturation_scale
	if axis.is_zero_approx():axis=Vector3(-.79,.64,-.12).normalized()
	if east_west:
		var azimuth:float=(12.-h)*TAU/24.
		var radial:float=Vector2(axis.x,axis.z).length()
		axis=Vector3(sin(azimuth)*radial,axis.y,cos(azimuth)*radial)
	sun.basis=Basis.looking_at(-axis,Vector3.UP)
	var peak:=maxf(rgb.x,maxf(rgb.y,rgb.z))
	sun.light_energy=peak
	sun.light_color=Color(rgb.x/peak,rgb.y/peak,rgb.z/peak).linear_to_srgb() if peak>0. else Color.WHITE
	var energy:=maxf(ambient.x,maxf(ambient.y,ambient.z))
	var sky_color:=Color(ambient.x/energy,ambient.y/energy,ambient.z/energy).linear_to_srgb() if energy>0. else Color.WHITE
	SkyRecipe.update_sky(env.sky.sky_material,sky_color,energy)
	exposure=1.15*p.exposure
	env.tonemap_exposure=exposure if lit else 1.
	var daylight:=smoothstep(5.,7.,h)*(1.-smoothstep(16.5,21.,h))
	env.background_color=Color("151c2b").lerp(Color("273334"),daylight)

func set_display(meadow:bool,lit_display:bool)->void:
	lit=lit_display
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC if lit else Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure=exposure if lit else 1.
	env.fog_enabled=meadow and lit
	env.glow_enabled=lit
	env.adjustment_enabled=lit
