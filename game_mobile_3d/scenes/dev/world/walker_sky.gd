extends RefCounted
## Only switch the instance overrides. The Creek interior controller keeps
## writing to its own StandardMaterials, even while this adapter is live.
const Walker=preload("res://scripts/biome_survivor_light.gd")
const Player=preload("res://scripts/world_map_player_material.gd")
const Evergreen=preload("res://assets/graphics/biomes/evergreen.tres")
var suit=Walker.new()
var surfaces=[]
var copies={}
var enabled=false
var tried=false
var ambient
var daylight=Vector3.ZERO
var axis=Vector3.UP
var last=Color(-1.,0.,0.)
var lamp=-1.
var lamp_scale=.15
var lamp_color=Vector3.ZERO
var height=INF
var full_pool=false

func bind(w):
	if tried or not w.street.actor:return
	tried=true
	if "no_wrap" in w.args:lamp_scale=0.
	if "lamp_strong" in w.args:lamp_scale=.35
	full_pool="pool_jade" in w.args
	var adapter=Player.new()
	if not adapter.available():return
	var target=w.street.actor
	ambient=w.street.plan.market.ambient
	suit._rows=suit._adapt(adapter,target.meshes,"Jade")
	suit._wrap=Walker.Profiles.SKY_WRAP.Jade
	suit._lamp_wrap=Walker.Profiles.LAMP_WRAP.Jade
	for item in suit._rows:
		surfaces.append(item[3])
		item[3].set_shader_parameter("actor_cloud_return",.64)
		if item[2] is StandardMaterial3D:copies[item[3]]=item[2]
	print("SKYLIGHT Jade ",surfaces.size()," with local colour ",copies.size())

func sync(w):
	if not tried:bind(w)
	if surfaces.is_empty():return
	if not enabled:
		for pair in suit._rows:pair[0].set_surface_override_material(pair[1],pair[3])
		enabled=true
	var fill=w.valley.mat.get_shader_parameter("day") if w.valley else w.day
	var gain=Evergreen.actor_shade_return
	if "shade_half" in w.args:gain*=.52
	if "shade_lift" in w.args:gain*=1.58
	if "shade_zero" in w.args:gain=0.
	axis=w.lighting.sun.global_basis.z
	# Mirror the high-sun canopy response in the actor's indirect light.
	# The material already weights this by shadow coverage and skin.
	var high_sun=smoothstep(.24,.74,axis.y)*smoothstep(.0,.18,w.lighting.sun.light_energy)
	daylight=Vector3(.18,.20,.23).lerp(Vector3(.165,.30,.41),high_sun)*gain*fill
	last=Color(-1.,0.,0.)
	tick(w)

func tick(w):
	if not enabled:return
	if last!=ambient.previous or lamp!=ambient.previous_bounce:
		last=ambient.previous
		lamp=ambient.previous_bounce
		for mat in copies:
			var src=copies[mat]
			mat.set_shader_parameter("glow_energy",src.emission_energy_multiplier)
			mat.set_shader_parameter("glow_tint",src.emission)
			mat.set_shader_parameter("albedo_tint",src.albedo_color)
	# The house atlas already accounts for lamps and sky inside.
	var open=smoothstep(.68,1.,last.r)
	var light=w.street.trail_light
	var pool=Vector3.ZERO
	if lamp_scale>0. and light.visible and light.enabled and light.light_energy>0.:
		var tint=light.light_color.srgb_to_linear()
		pool=Vector3.ONE.lerp(Vector3(tint.r,tint.g,tint.b),.72)
		pool*=lamp_scale*clampf(light.light_energy,0.,1.)*lerpf(.25,1.,open)*Evergreen.actor_shade_return
	suit.apply(axis,daylight*open,pool,w.street.player.global_position.y)
	# The belt already returns the floor colour through the interior adapter.
	# Keep the face wrap without adding a second contribution from the floor.
	if not full_pool and (lamp_color!=pool or (pool!=Vector3.ZERO and height!=w.street.player.global_position.y)):
		height=w.street.player.global_position.y
		lamp_color=pool
		for mat in surfaces:mat.set_shader_parameter("portable_night_return",Vector3.ZERO)

func restore():
	if not enabled:return
	for pair in suit._rows:
		if is_instance_valid(pair[0]) and pair[0].get_surface_override_material(pair[1])==pair[3]:
			pair[0].set_surface_override_material(pair[1],pair[2])
	enabled=false
