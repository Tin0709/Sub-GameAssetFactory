extends RefCounted
## Mill crossing, looking upstream from the fishing path. Keep the view
## across the bridge, the gravel bar and the wide field east of the store.
const BEND=Rect2(606,32,82,53)
const PINES=[
	# Pairs on the outside bend. Break the skyline with one tall stand,
	# leave a gap between the western shoulder and the low sycamores.
	[625,35,0,1.14],[620,34,1,.76],[614,42,0,1.44],[620,44,0,1.21],
	[627,44,5,.78],[623,54,1,.85],[618,55,0,1.02],[614,58,0,1.58],
	[610,65,1,.89],[615,74,0,1.25],[609,77,0,1.07],
	# Set back from the last steps on the near bank. A smaller second
	# generation around the knoll rather than a second row of tall trunks.
	[665,55,5,.65],[671,58,0,1.23],[678,56,1,.83],[676,62,0,1.39],
	[668,64,0,.73],[662,68,1,.96],[660,73,0,1.11],[655,76,0,.69],
	[653,82,5,.77],[665,80,1,1.28],[684,44,2,.79]
]
const LEDGES=[
	[663,35,.66,1],[635,39,.82,2],[632,42,1.23,1],[634,44,.57,3],
	[628,52,.91,0],[619,68,.65,2],[616,69,1.06,3],
	[660,57,.73,2],[659,60,.53,1],[657,65,1.02,0],[655,69,.78,1]
]
const FLOWERS=[
	[667,36,4.,1.66,6,2],[663,43,6.3,1.9,7,-1],
	[665,54,5.5,.18,8,2],[662,60,5.7,2.2,8,-2],[664,64,6.,1.78,7,2],
	[660,71,7.,1.6,9,-1],[658,76,4.5,2.4,6,2],[651,78,8.3,2.05,11,-2],
	[627,39,7.,2.09,10,-2],[632,46,4.7,2.21,6,2],[624,55,6.3,1.91,8,-1],
	[618,63,7.8,2.53,9,2],[614,72,6.,1.36,8,-2],[684.4,40,5.2,1.4,7,2]
]

# Two openings among the cattails. Filter the final batch rather than
# skipping random draws and rearranging the rest of the bank at each cut.
const CAST=Rect2(651,49,5,3)
const RECESS=Rect2(638,42,6,4)
const SHOAL=[[642,44,1.44,.22,2],[643,43,1.94,.38,1],[644,45,.83,.076,3]]
static func landing(grove,key,groups):
	var gap=CAST if key.x==650 else RECESS
	if groups.has(17):
		var stalks=groups[17]
		for i in range(stalks.size()-1,-1,-1):
			var pt=stalks[i].origin
			if gap.has_point(Vector2(pt.x,pt.z)):stalks.remove_at(i)
	if key==Vector2i(600,0):
		preload("high_fork.gd").shingle(grove,groups,SHOAL)
