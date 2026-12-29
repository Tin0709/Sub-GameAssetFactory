extends "../district.gd"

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
	if settlement.has_method("paving"):settlement.paving(self,terrain.layout)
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
