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
var active:=false
var phase:=1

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
	phase=index
	var h:float=HOURS[index]
	var p:=palette.sample(h)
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
	sun.basis=Basis.looking_at(-axis,Vector3.UP)
	var peak:=maxf(rgb.x,maxf(rgb.y,rgb.z))
	sun.light_energy=peak
	sun.light_color=Color(rgb.x/peak,rgb.y/peak,rgb.z/peak).linear_to_srgb()
	var energy:=maxf(ambient.x,maxf(ambient.y,ambient.z))
	SkyRecipe.update_sky(env.sky.sky_material,Color(ambient.x/energy,ambient.y/energy,ambient.z/energy).linear_to_srgb(),energy)
	env.tonemap_exposure=1.15*p.exposure
	env.background_color=Color("273334") if index!=3 else Color("151c2b")

func set_display(meadow:bool,lit:bool)->void:
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC if lit else Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure=1.15*palette.sample(HOURS[phase]).exposure if lit else 1.
	env.fog_enabled=meadow and lit
	env.glow_enabled=lit
	env.adjustment_enabled=lit
