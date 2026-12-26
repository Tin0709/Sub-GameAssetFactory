extends OmniLight3D
## Local guide light for Jade. Independent of the town grid and study fixtures.
## Keep the world clock, shadow atlas and daylight grade as the sole owners.
const Forest=preload("res://assets/graphics/biomes/forest_reference.tres")
var enabled:=true
var strength:=0.
var bounce:=0.

var skin_masks:Dictionary={}

func bind_skin(skin):
	for mesh in skin.meshes:skin_masks[mesh]=mesh.layers

func _init():
	name="TrailLight"
	hide()
	light_specular=.17
	shadow_enabled=true
	omni_attenuation=.38
	shadow_caster_mask=1
	omni_shadow_mode=OmniLight3D.SHADOW_DUAL_PARABOLOID
	shadow_bias=.034
	shadow_normal_bias=.21
	shadow_blur=1.55
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF

func sync(study,walking:bool):
	var h:=Forest.lantern_sample_hour(fposmod(study.minutes/60.,24.),1.)
	var phase:Dictionary=study.forest.sample(h) if study.active else {}
	var tint:Vector3=phase.get("player_light_color",Vector3(1.,.79,.54))
	var radius:float=study.forest.player_range if study.active else 8.
	var night:=smoothstep(17.76,19.7,h)+1.-smoothstep(4.87,6.85,h)
	strength=night*lerpf(.63,1.,clampf(phase.get("player_light_weight",night),0.,1.))
	var on:=enabled and walking and bool(study.lit) and strength>.001
	if on!=visible:
		# Receive and cast sun and ceiling light as usual. Exclude Jade
		# only from her own emitter. Restore the original mask on exit.
		for mesh in skin_masks:mesh.layers=2 if on else skin_masks[mesh]
		visible=on
	light_color=Color(tint.x,tint.y,tint.z)
	omni_range=clampf(radius*.73,4.,6.)
	light_energy=.61*strength if visible else 0.
	var handoff:=Forest.lantern_handoff_weight(h,Forest.moon_balance_weight(h,1.))
	bounce=light_energy*(.116+.04*handoff)

func follow(foot:Vector3):
	if not visible:return
	var next:=foot+Vector3(.11,1.39,.14)
	# Avoid invalidating both cached shadow hemispheres on a still frame.
	if global_position.distance_squared_to(next)>.000004:global_position=next
