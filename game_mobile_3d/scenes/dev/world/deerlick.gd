extends RefCounted
## Pine Knob. Leave a sight corridor from the saddle to the pond.
const RIDGE=Rect2(-417,-533,124,64)
const PINES=[
	# Three canopy heights at the old spring, then a gap at the fork.
	[-313,-516,0,1.06],[-307,-513,1,.84],
	[-323,-511,5,.79],[-327,-516,0,1.2],[-331,-512,1,.67],
	# Red maple and a nursing pine at the shoulder above the seep.
	[-344,-511,3,1.14],[-340,-508,1,.59],[-346,-507,5,.43],
	[-351,-520,0,1.34],[-346,-522,1,.81],[-354,-514,1,.71],
	# The downstream pool has a shaded point and a sunny landing.
	[-379,-523,0,1.33],[-374,-522,1,.78],[-387,-523,1,.72],
	[-403,-492,1,1.21],[-398,-494,0,.68],[-397,-489,3,.84],
	[-387,-491,4,.71],[-383,-487,0,1.28],[-378,-488,1,.57],
	# Sheltered pockets on the path. Don't obscure the ford or the pond.
	[-357,-478,1,1.29],[-352,-481,1,.68],[-348,-477,0,.89],
	[-325,-482,3,.83],[-331,-478,1,.72],[-334,-476,0,1.13]]
const LEDGES=[
	[-407,-503,1.14,1],[-411,-501,.68,0],[-392,-498,.87,2],
	[-387,-528,1.31,0],[-382,-526,.72,0],
	[-345,-517,1.49,3],[-341,-515,.78,2],[-338,-512,.91,2],
	[-321,-477,1.12,1],[-317,-480,.72,0],
	[-315,-502,.91,3],[-312,-505,.69,2]]
# Flares of white along the grass contours. Leave deep grass between.
const GLADE=[
	[-368,-495,5.,-.29,10,2],[-364,-509,6.,.48,11,2],
	[-353,-502,8.,-.51,16,2],[-345,-509,4.,.63,6,-2],
	[-340,-505,7.,-.38,13,2],[-337,-508,3.,-.71,6,2],
	[-328,-508,6.,1.1,8,-1],[-317,-508,4.,-.07,6,-2],
	[-377,-496,4.,.39,8,2],[-385,-491,7.,.23,10,2],
	[-397,-494,6.,.69,9,-2],[-402,-498,7.,.84,12,2],
	[-359,-487,5.,-.51,7,2],[-350,-489,4.,.21,9,2],
	[-332,-491,5.,-.28,9,2],[-328,-484,6.,.33,11,2],
	[-323,-487,8.,-.46,16,2],[-313,-495,5.,-.83,9,2]]
static func reeds(x:int,z:int)->bool:
	if x< -370:
		return (z<=-515 and x>=-395) or x<=-401 or (z>=-504 and x<=-387)
	# The seep is at most three cells across. Keep the centre open.
	return (x<=-367 and z<=-504) or (x>=-355 and x<=-353 and z>=-495) or (x>=-336 and x<=-333 and z<=-497) or (x>=-324 and x<=-322 and z>=-503)

# Keep camera and crossing clear. Cull only after generating the stand so
# the same seed continues to locate the rest of the neighbouring wood.
static func clear_banks(groups,trunks):
	for i in range(trunks.size()-1,-1,-1):
		var stem=trunks[i]
		var root=Vector2(stem.origin.x,stem.origin.z)
		if not (Rect2(-320,-510,8,10).has_point(root) or Rect2(-365,-508,5,12).has_point(root)):continue
		for trees in groups.values():trees.erase(stem)
		trunks.remove_at(i)
	for type in groups.keys():
		if groups[type].is_empty():groups.erase(type)

# Stands spanning an opening include many crowns well outside Jade's view.
# Keep the source cell, species and changeover distance for both banks.
static func banks(points,key):
	var near=[]
	var far=[]
	for t:Transform3D in points:
		var root=t.origin
		var rim=root.z< -525. if key.y==-550 else root.z> -477.
		if key.x==-350:rim=root.x> -334.
		if rim:far.append(t)
		else:near.append(t)
	return [points] if near.is_empty() or far.is_empty() else [near,far]
