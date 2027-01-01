extends "res://scenes/dev/architecture/creek/cover.gd"
## World only. The parking stalls lie outside the shop, but a reverse
## orbit can still put the sign or the sloping roof in front of Jade.
var eye:Camera3D
var screened:=false
var project_roof:=true
var fixed_follow:=false

func bind(shop,view):
	eye=view
	var prior=shop.cover
	footprint=prior.footprint
	batches=prior.batches
	mat=prior.mat
	channel=prior.channel
	amount=prior.amount
	hidden=prior.hidden
	mode=prior.mode
	inside=prior.inside
	shop.cover=self

func crosses(foot:Vector3)->bool:
	if super.crosses(foot):
		screened=false
		return true
	if not project_roof or absf(foot.x)>36. or absf(foot.z)>36. or (not fixed_follow and eye.projection!=Camera3D.PROJECTION_ORTHOGONAL):
		screened=false
		return false
	# Finch faces south (+Z). Project the full silhouette from shoes to
	# crown along the central view ray. Separate hysteresis keeps
	# the physical footprint (used by the atlas) unchanged.
	var ray=eye.global_basis.z
	if ray.y<=.01:
		screened=false
		return false
	var margin=.93 if screened else .54
	var start=foot
	var reach=ray*minf(35.,(5.9-foot.y)/ray.y)
	var low=Vector3(-8.67-margin,3.25-1.8,-4.66-margin)
	var roof=AABB(low,Vector3(17.34+2.*margin,3.4,11.23+2.*margin))
	screened=roof.intersects_segment(start,start+reach)!=null
	return screened

# Avoid submitting opaque geometry whose pixels are all discarded by
# creek_finish and sightline. Keep the shadow pass and reversible timing.
var early_out:="finch_full_pass" not in OS.get_cmdline_user_args()

func outside_color_pass(reveal:float)->bool:
	if not early_out or mode==0 or reveal<.69 or eye.projection!=Camera3D.PROJECTION_ORTHOGONAL:
		return false
	# Signs finish fading at .69. For the other groups bound the farthest
	# viewport corner in the shader's elliptical metric, including dither.
	var size=eye.get_viewport().get_visible_rect().size
	if size.x<=0. or size.y<=0.:return false
	var scale=eye.size/(size.y if eye.keep_aspect==Camera3D.KEEP_HEIGHT else size.x)
	var corner=Vector2(.76*size.x,size.y)*(.5*scale)
	return corner.length()+.20<lerpf(-.4,26.,reveal)

func advance(open:bool,dt:float)->void:
	var next=move_toward(amount,float(open),dt/.46)
	if next==amount and (amount==0. or amount==1.):return
	amount=next
	var reveal=smoothstep(0.,1.,amount)
	mat.set_shader_parameter(channel,reveal)
	var shadows_only=amount==1. or outside_color_pass(reveal)
	if hidden==shadows_only:return
	hidden=shadows_only
	for batch in batches:
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if hidden else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
