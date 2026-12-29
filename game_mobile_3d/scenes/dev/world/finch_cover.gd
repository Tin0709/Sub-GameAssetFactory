extends "res://scenes/dev/architecture/creek/cover.gd"
## World only. The parking stalls lie outside the shop, but a reverse
## orbit can still put the sign or the sloping roof in front of Jade.
var eye:Camera3D
var screened:=false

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
	if absf(foot.x)>36. or absf(foot.z)>36. or eye.projection!=Camera3D.PROJECTION_ORTHOGONAL:
		screened=false
		return false
	# Finch faces south (+Z). Project the full silhouette from shoes to
	# crown along the actual orthographic rays. Separate hysteresis keeps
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
