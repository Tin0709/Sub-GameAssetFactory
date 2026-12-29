extends "../district.gd"

var garden_surfaces={}
var garden_trees=[]
var crops
var settlement=preload("settlement.gd").new()

func build(_index:int)->void:
	street_daylight=terrain.cover_profile!=null
	mill_block=true
	street_canopy=terrain.flora.street_tree
	east_exit=true
	rural_exit=true
	rng.seed=429
	add_child(solid)
	settlement.build(self,terrain.layout)
	settlement.paving(self,terrain.layout)
	preload("crossings.gd").build(self,terrain)
	preload("mill_road.gd").build(self,terrain)
	preload("landmarks.gd").new().build(self,terrain)
	preload("common.gd").new().build(self)
	preload("hedgerows.gd").new().build(self,terrain)
	crops=preload("crops.gd").new()
	add_child(crops)
	crops.build(self,terrain)
	finish_county(OS.get_cmdline_user_args())
	lamps=preload("../lamps.gd").new()
	add_child(lamps)
	lamps.build(self)

func update_houses(point:Vector3,eye:Vector3,follow:bool,overview:=false,warm:=false,sight:=Vector3.ZERO):
	super.update_houses(point,eye,follow,overview,warm,sight)
	var ray=eye-point
	var distance=ray.length()
	var axis=ray.normalized()
	for tree in garden_trees:
		var offset=tree[0]-point
		var along=offset.dot(axis)
		var blocked=follow and along>0. and along<distance and (offset-axis*along).length_squared()<tree[1]*tree[1]
		var mode=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if blocked else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if tree[2].cast_shadow!=mode:tree[2].cast_shadow=mode
