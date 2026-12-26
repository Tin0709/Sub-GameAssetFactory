extends "res://scenes/dev/architecture/main_street.gd"
var terrain
func show_layout(index:int)->void:
	plan=preload("district.gd").new()
	plan.terrain=terrain
	plan.trial=terrain.mode!="World"
	layout=index
	add_child(plan)
	plan.build(index)
	practicals=Pool.new()
	plan.add_child(practicals)
	practicals.register([plan.market,plan.station]+plan.homes)
	plan.clay.set_shader_parameter("preserve_shadows",true)
	if actor:plan.market.ambient.attach(actor)
	player.floor_snap_length=.46
	player.floor_max_angle=deg_to_rad(48.)
	lens=3
	command("fresh")
	print("JADE ",player.primary_ready," sites ",plan.homes.size()+2)
func lighting()->void:
	super.lighting()
	var env=view.environment
	var day=smoothstep(320.,455.,lab.lighting.minutes)*(1.-smoothstep(1010.,1210.,lab.lighting.minutes))
	var sky=ProceduralSkyMaterial.new()
	sky.sky_top_color=Color("081129").lerp(Color("4e8abe"),day)
	var dusk=smoothstep(960.,1070.,lab.lighting.minutes)*(1.-smoothstep(1090.,1190.,lab.lighting.minutes))
	sky.sky_horizon_color=Color("243354").lerp(Color("a6cde5"),day).lerp(Color("ffb974"),dusk)
	sky.sky_curve=.142
	sky.ground_horizon_color=sky.sky_horizon_color
	sky.sun_angle_max=3.7
	env.sky=Sky.new()
	env.sky.radiance_size=Sky.RADIANCE_SIZE_32
	env.sky.sky_material=sky
	env.background_mode=Environment.BG_SKY
	env.fog_depth_begin=42.
	env.fog_depth_end=470.
	env.fog_density=.94
	env.fog_depth_curve=1.24
	env.fog_light_color=sky.sky_horizon_color
	lab.lighting.sun.directional_shadow_max_distance=132. if lens==2 else 58.
func _process(_dt):pass
