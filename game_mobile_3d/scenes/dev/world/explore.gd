extends "res://scenes/dev/architecture/main_street.gd"
var terrain
var creek_light:=not "--cp11-light" in OS.get_cmdline_user_args()
const Atmosphere=preload("creek_atmosphere.gd")
func show_layout(index:int,_review_pad:=false)->void:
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
	var sky=ShaderMaterial.new()
	sky.shader=preload("horizon.gdshader")
	var dusk=smoothstep(960.,1070.,lab.lighting.minutes)*(1.-smoothstep(1090.,1190.,lab.lighting.minutes))
	var dawn=smoothstep(310.,386.,lab.lighting.minutes)*(1.-smoothstep(390.,494.,lab.lighting.minutes))
	var horizon=Color("243354").lerp(Color("accaef"),day).lerp(Color("ffc085"),dusk*.85+dawn*.57)
	var zenith=Color("091333").lerp(Color("4582b8"),day)
	if creek_light:
		horizon=Atmosphere.apply(lab.lighting,env)
		var palette=lab.lighting.palette.sample(lab.lighting.minutes/60.,{},true)
		zenith=zenith.lerp(palette.sky,.37)
		sky.set_shader_parameter("moon",1.-smoothstep(294.,381.,lab.lighting.minutes)+smoothstep(1152.,1270.,lab.lighting.minutes))
		sky.set_shader_parameter("low_sun",dusk+dawn)
	sky.set_shader_parameter("zenith",zenith)
	sky.set_shader_parameter("haze",horizon)
	sky.set_shader_parameter("sun_axis",lab.lighting.sun.global_basis.z)
	sky.set_shader_parameter("day",day)
	env.sky=Sky.new()
	env.sky.radiance_size=Sky.RADIANCE_SIZE_32
	env.sky.sky_material=sky
	env.background_mode=Environment.BG_SKY
	if not creek_light:
		lab.lighting.sun.shadow_blur=1.45
		lab.lighting.sun.shadow_opacity=1.
		env.fog_depth_begin=42.
		env.fog_depth_end=470.
		env.fog_density=.96
		env.fog_sky_affect=.26
		env.fog_depth_curve=1.24
		env.fog_light_color=horizon.darkened(.139)
	lab.lighting.sun.directional_shadow_max_distance=132. if lens==2 else 58.
func _process(_dt):pass
