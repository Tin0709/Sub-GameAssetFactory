extends RefCounted
## Authored First Morning times, in minutes. The profile samples are responses,
## not wall-clock timestamps from the reference game.
const SkyRecipe=preload("res://scripts/world_map_ambient_recipe.gd")
const Valley=preload("valley.gd")
const DAWN:=435
# Hour, elevation, bearing, key, power, sky fill, strength, forest mist, horizon, zenith, shafts.
const KEYS:=[
	[0.,40.,158.,"85baff",.35,"779fe6",.128,"193758","254470","0b163b",0.],
	[4.4,13.,227.,"99bafa",.19,"739ee2",.115,"213857","364e79","152044",0.],
	[5.45,5.,264.,"ef9f8d",.035,"95adee",.18,"485473","dc8c79","434377",0.],
	[5.8,6.,94.,"ff9653",.42,"87b6ea",.20,"455e79","ffaf72","525a8d",.15],
	[6.35,12.,102.,"ffb252",2.15,"7eb9e7",.24,"2c5874","ffbd70","5c88ac",.79],
	[7.25,24.,114.,"ffd77d",4.35,"6cbce8",.31,"306989","ffd38a","619dc6",1.],
	[9.5,48.,148.,"ffe2a4",3.04,"8bc5f4",.39,"43769a","f4deb2","579ed3",.51],
	[12.,68.,180.,"fff0d0",2.54,"a0ccff",.45,"6597b4","e1eeeb","468ece",.15],
	[15.,45.,218.,"ffe1a2",3.06,"98c1f9",.39,"517e9c","ffe0ae","6ba8d9",.44],
	[17.25,19.,252.,"ffad58",3.53,"92abee",.31,"4a587e","ffa362","716d9f",.94],
	[18.35,6.,269.,"ff7954",1.27,"9e9de0",.22,"614c70","ff8250","513e74",.39],
	[18.95,4.,280.,"ff8664",.028,"8a87db",.156,"453e6a","bc6278","322858",0.],
	[19.4,6.,89.,"a0bcff",.095,"839dde",.118,"293960","664770","161e40",0.],
	[21.,22.,115.,"80baff",.31,"759fe1",.12,"1b3857","274570","0c1736",0.],
	[24.,40.,158.,"85baff",.35,"779fe6",.128,"193758","254470","0b163b",0.],
]
var minutes:=DAWN
var forest:=preload("res://scripts/world_map_forest_atmosphere.gd").new()
var fill:=preload("res://scripts/world_map_sky_response.gd").new()
var meadow:=-1.
var fog:=Color.BLACK
var day:=0.
var gold:=0.
var night:=0.
var base_energy:=0.

func _mix(a:Array,b:Array,i:int,w:float)->Color:
	return Color(a[i]).lerp(Color(b[i]),w)

func apply(lab,value:int)->void:
	minutes=clampi(value,0,1440)
	var h:=(minutes%1440)/60.
	var i:=1
	while KEYS[i][0]<h:i+=1
	var a:Array=KEYS[i-1]
	var b:Array=KEYS[i]
	var w:=smoothstep(a[0],b[0],h)
	day=smoothstep(5.4,7.12,h)*(1.-smoothstep(17.5,19.25,h))
	night=1.-smoothstep(4.95,5.74,h)*(1.-smoothstep(18.8,19.65,h))
	gold=lerpf(a[10],b[10],w)
	var sun:DirectionalLight3D=lab.sun
	var env:Environment=lab.env
	sun.rotation=Vector3(-deg_to_rad(lerpf(a[1],b[1],w)),lerp_angle(deg_to_rad(a[2]),deg_to_rad(b[2]),w),0.)
	sun.light_color=_mix(a,b,3,w)
	base_energy=lerpf(a[4],b[4],w)
	var sky_color:=_mix(a,b,5,w)
	var radiance:=lerpf(a[6],b[6],w)*(1.+.49*night+.18*(1.-day))
	var profile:=forest.sample(h) if forest.available() else {}
	# Retain the measured relative forest fill and glow in a small range.
	# The horizon and orange key are art-directed for the glade.
	if not profile.is_empty():
		radiance*=lerpf(1.,profile.ambient_energy_scale/.60,.25)
		env.glow_intensity=.84+.10*float(profile.glow_scale)
		env.glow_bloom=.009*float(profile.bloom_scale)
	if fill.available():
		var ratio:=fill.sample(h)
		sky_color=sky_color.lerp(Color(sky_color.r*ratio.x,sky_color.g*ratio.y,sky_color.b*ratio.z),.09)
	SkyRecipe.update_sky(env.sky.sky_material,sky_color,radiance)
	fog=_mix(a,b,7,w)
	env.fog_depth_begin=3.+1.5*day
	env.fog_sun_scatter=.072*day
	env.glow_hdr_threshold=.75
	env.tonemap_exposure=1.12+.07*night
	env.tonemap_white=5.8
	env.adjustment_enabled=true
	env.adjustment_contrast=lerpf(.995,1.04,day)
	env.adjustment_saturation=1.025
	var dome:ShaderMaterial=lab.sky_dome.material_override
	dome.set_shader_parameter("sun_ray",sun.global_basis.z)
	dome.set_shader_parameter("solar",sun.light_color)
	dome.set_shader_parameter("horizon",_mix(a,b,8,w))
	dome.set_shader_parameter("zenith",_mix(a,b,9,w))
	dome.set_shader_parameter("night",night)
	dome.set_shader_parameter("disc",clampf(base_energy*.92,0.,1.))
	lab.camp.shafts.set_shader_parameter("sunlight",sun.global_basis.z)
	lab.camp.shafts.set_shader_parameter("glow_color",sun.light_color)
	lab.camp.shafts.set_shader_parameter("strength",gold)
	lab.camp.beams.visible=gold>.001
	lab.camp.heat=1.18-.46*night
	lab.camp.smoke_opacity=.067-.036*night
	lab.glow.light_color=Color("89adf6").lerp(Color("ffe8c2"),day)
	lab.glow.light_energy=.25+.19*day
	lab.forest.lighting("gold",gold)
	adapt(lab,lab.player.position,true)

func adapt(lab,pos:Vector3,force:=false)->void:
	# Average a short cross rather than switching on one block at the biome edge.
	var total:=0.
	for tap in [Vector2.ZERO,Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var k:=Valley.offset(pos.x/Valley.B+tap.x*6.,pos.z/Valley.B+tap.y*6.)
		total+=lab.land.field[k+2]
	var openness:=total/1275.
	if not force and absf(openness-meadow)<.013:return
	meadow=openness
	var env:Environment=lab.env
	env.fog_depth_end=lerpf(146.,191.,meadow)-18.*night
	env.fog_light_color=fog.lerp(Color("ffe3a7"),smoothstep(.0,.44,meadow)*day*(.19+.35*gold))
	env.fog_depth_curve=lerpf(1.22,.86,meadow)-.34*night
	lab.sky_dome.material_override.set_shader_parameter("haze",env.fog_light_color)
	lab.sun.light_energy=base_energy*lerpf(1.-.09*gold,.94,meadow)
	lab.land.surface.set_shader_parameter("gold",gold)
	lab.land.surface.set_shader_parameter("night",night)
	lab.cover.set_light(meadow,gold,night)
