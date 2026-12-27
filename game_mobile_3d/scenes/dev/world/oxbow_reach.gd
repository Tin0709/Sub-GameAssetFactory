extends RefCounted
## Two uneven remnants of woods in the Oxbow pasture. The windbreak
## follows the shoulder, leaving a view up the hollow from the water.
const FIELD=Rect2(322,312,77,70)
const PINES=[
	[327,337,1,1.03],[331,342,0,1.32],[337,341,0,1.57],[334,335,2,.71],
	[336,326,1,.87],[340,329,0,1.17],[344,324,0,1.36],[345,332,5,.67],
	[354,319,0,.88],[358,324,0,1.35],[356,329,1,.86],[364,325,0,1.53],
	[369,320,1,.97],[370,328,0,1.08],[375,326,0,.72],[379,331,2,.69],
	[341,345,1,.52],[345,337,0,1.18],[354,338,0,1.16],[361,341,1,.79],
	[359,335,0,1.48],[367,338,1,.52],[372,335,0,1.02],[355,343,2,.45],
	[342,354,0,.91],[337,355,1,.51],[354,355,5,.63],
	# The second group has a single dominant pine, young maples on
	# the stony edge and a long gap toward the open eastern field.
	[364,361,2,.44],[364,366,1,.92],[369,364,0,1.05],[374,361,0,1.52],
	[379,359,1,.81],[383,355,2,.71],[386,361,0,.91],[391,367,1,.58],
	[384,370,5,.78],[376,368,1,.76],[373,371,0,1.13],[365,375,0,.65]
]
const LEDGES=[
	[356,348,.68,3],[358,349,.96,1],[363,341,1.12,1],[365,340,.56,0],
	[374,355,.64,2],[377,356,1.08,1],[381,364,.8,3],[382,365,.52,0]
]
const FLOWERS=[
	[342,357,9.3,.24,10,2],[354,352,5.8,.27,9,-2],[355,358,5.,-.74,8,2],
	[360,346,4.,-.36,5,2],[363,348,5.6,.42,8,-1],[369,343,6.,-.78,9,2],
	[373,357,5.8,.52,10,-1],[371,355,4.8,.8,8,2],[366,357,5.,-.42,7,-2],[360,364,5.,1.36,8,2],
	[367,368,9.,.45,9,2],[378,362,5.,1.12,7,-2],[390,360,7.2,.49,10,2],
	[385,354,6.,-.26,6,-1],[375,338,8.,-.75,9,2],[353,334,8.,.16,8,-2]
]

# This deposit is dry most of the year. Treating every sand cell like
# a perennial shore seeded willow trunks along the centre of the walk.
static func clear_bed(groups,trunks):
	for i in range(trunks.size()-1,-1,-1):
		var tr=trunks[i]
		var pt=Vector2(tr.origin.x,tr.origin.z)
		if not (Rect2(350,346,26,24).has_point(pt) or Rect2(366,341,9,6).has_point(pt)):continue
		for trees in groups.values():trees.erase(tr)
		trunks.remove_at(i)
	for species in groups.keys():
		if groups[species].is_empty():groups.erase(species)

# A breach in the cattails makes the water readable between Jade's
# landing and the little sedge island on the uphill side of the inlet.
static func shingle(groups):
	if not groups.has(17):return
	var reeds=groups[17]
	for i in range(reeds.size()-1,-1,-1):
		var pos=reeds[i].origin
		if pos.x>=371. and pos.x<377. and pos.z>=345. and pos.z<349.:
			reeds.remove_at(i)
