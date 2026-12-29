extends RefCounted
## Mixed stands in the two east-bank fingers. Preserve every original
## trunk position, rotation and random draw. The tall cohorts are set
## back from the ford and the low meadow remains an open sightline.
static func species(x:float,z:float,original:int)->int:
	if original<2 or original==6:return original
	var mix=.61+.14*sin(.14*x-.033*z)+.15*cos(.17*z+.04*x)
	var bits=hash(Vector2i(floori(x),floori(z)))
	if (bits&255)>=mix*256.:return original
	return 1 if (bits&1023)<124 else 0

static func shape(tree:Transform3D)->Transform3D:
	var p=tree.origin
	var bits=hash(Vector2i(floori(p.z),floori(p.x)))
	var age=(bits&255)/255.
	var hollow=sin(.13*p.x-.076*p.z)+.62*cos(.21*p.z+.08*p.x)
	var high=smoothstep(-.89,1.11,hollow)
	var tall=clampf(.45+.39*age+.57*high+.17*tree.basis.y.y,.44,1.54)
	# Leave the two ledge faces and the line to the second ridge clear.
	if p.z>380. and p.x<736.:
		tall*=.42 if p.x<726. else .63
	var wide=tall*(.73+.19*float((bits>>8)&255)/255.)
	tree.basis=tree.basis.orthonormalized().scaled(Vector3(wide,tall,wide))
	return tree

# Fill the sheltered notch below the rock seam, whose cooler, north-facing
# shoulder contrasts with the open stand on the dry side of the track.
const EAST=Rect2(701,300,129,194)
const GROVE=[
	[714,345,0,.67],[720,341,1,.86],[723,346,0,1.05],
	[718,353,1,.82],[724,355,0,1.21],[732,354,2,.69],[744,355,0,.74],
	[712,357,0,.77],[719,360,0,1.38],[726,361,1,.87],[731,363,0,1.21],
	[735,359,0,1.33],[712,365,1,1.08],[716,367,2,.47],[720,366,0,.85],
	[725,365,0,1.34],[734,369,1,.61],[709,371,0,.57],[714,373,1,.78],
	[719,376,0,.64],[727,378,0,.73],[731,381,1,.55],[734,376,0,.91],
	[739,371,0,.48],[742,380,2,.51],[736,385,1,.61],[714,381,2,.53],
	[709,377,2,.43],[739,386,0,.42],[733,391,0,.69],
	[727,429,2,.62],[731,433,0,.72],[736,438,2,.53],[742,442,1,.59],
	[745,438,0,.89],[756,440,0,.58],[766,436,2,.44],[788,442,1,.71],
	[791,438,0,.55],[807,445,2,.67],[812,449,1,1.02],[815,456,0,.72]
]
const SEAM=Rect2(744,439,13,6)
const STONES=[
	[747,442,1.13,2],[745,441,.61,0],[750,443,.89,1],[754,441,.54,2]
]
const HEM=[
	[712,375,8.8,.46,15,-2],[714,377,6.8,.51,9,2],
	[719,382,7.9,.6,12,-1],[716,384,7.4,.18,11,2],
	[728,374,8.5,-.3,14,-2],[731,376,6.2,-.25,9,2],
	[735,372,7.2,1.11,12,-2],[736,378,5.1,.7,8,2],[739,382,7.6,.24,11,-1],
	[738,386,5.6,-.33,7,2],[729,389,7.4,.63,10,2],[724,386,8.4,.73,11,-2],
	[747,374,7.1,1.22,9,2],[744,369,5.7,1.18,8,-1],
	[728,434,6.2,.66,9,-2],[723,431,9.,.75,14,2],[738,439,6.,.72,9,2],
	[741,443,6.2,-.18,12,-2],[745,439,7.6,-.42,11,2],[757,444,7.4,.19,10,-1],
	[776,441,6.1,.7,11,2],[782,441,5.6,.51,9,-2],[790,440,9.,.23,14,2]
]

# Preserve the cut from the east trail and the long SW meadow view from
# the fire ring. A loose arc of evergreens backs the seating to the east.
const CAMP=Rect2(804,420,74,115)
const SHADE=[
	[835,439,0,1.07],[837,444,1,1.25],[839,447,0,.56],
	[853,436,0,.82],[856,442,1,1.26],[849,445,2,.62],
	[833,464,0,.84],[835,461,1,.5],[844,477,0,1.21],
	[838,483,1,.87],[820,487,0,1.04],[822,491,2,.78],
	[825,496,1,.56],[831,504,0,1.32],[827,506,1,.89],
	[805,520,0,1.26],[811,523,1,.92],[823,518,1,.71],
	[856,504,2,.79],[860,507,0,.81],[857,510,0,.94],
	[853,512,1,.82],[854,517,0,1.12],[845,520,1,1.25],
	[842,523,0,1.09],[837,522,1,.69],[846,527,1,.48]]
const BANKS=[
	[840,440,3.,1.27,7,-2],[854,444,5.,.73,9,2],
	[833,463,4.,.26,9,2],[835,483,4.,-.68,8,-1],
	[830,506,5.,1.22,9,2],[843,517,6.,-.06,12,-2],
	[821.7,505.8,3.6,1.39,8,-2],[822.,515.,4.,1.39,7,2],
	[855,507,6.,.89,10,2],[854,514,6.,1.6,8,-1]]
