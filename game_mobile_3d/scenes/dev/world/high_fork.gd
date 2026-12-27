extends RefCounted
## Upper Sycamore rapids. World metre cells, with an open approach to the
## first drop on the south bank. Use the grove's existing crowns and beds.
const REACH=Rect2(-621,-328,85,61)
const GROVES=[
	# North rim. Two overlapping pine groups separated by the saddle.
	[-618,-318,0,1.39],[-614,-324,1,.94],[-611,-317,1,1.18],
	[-606,-320,0,.68],[-596,-315,1,1.31],[-592,-312,0,.79],
	[-590,-318,0,1.48],[-586,-324,1,1.06],[-584,-313,1,1.27],
	# A warm crown below each group sits in front of the darker needles.
	[-580,-308,5,.89],[-574,-305,0,1.20],[-571,-310,1,.69],
	[-568,-316,0,1.36],[-564,-322,1,1.1],[-563,-315,0,.63],
	# Leave the line from the high right bank down to the lip unobstructed.
	[-547,-307,1,1.39],[-542,-304,0,.77],[-538,-295,0,1.19],
	[-544,-292,1,1.42],[-547,-287,5,.78],[-542,-284,1,.68],
	# Back of the south meadow. Stagger the two heights behind the walk.
	[-619,-285,1,1.15],[-613,-284,0,.72],[-612,-271,0,1.41],
	[-608,-268,1,.82],[-604,-273,0,.55],[-596,-268,1,1.29],
	[-592,-272,0,.74],[-587,-269,5,.69],[-581,-271,0,1.31],
	[-576,-268,1,.63]
]

# XZ, length and tilt of each contour, number of tufts, primary bed role.
# Break the runs of daisies with low foliage, not a continuous river border.
const BEDS=[
	[-609,-316,7.,.22,11,-2],[-590,-311,6.,.47,10,-1],
	[-579,-306,7.,.69,14,2],[-573,-303,4.,.81,7,-2],
	[-568,-300,5.,.77,8,-1],[-562,-294,6.,.85,12,2],
	[-556,-288,6.,1.02,10,-2],[-547,-280,4.,1.15,6,-1],
	[-613,-289,6.,.34,10,-1],[-607,-285,5.,.58,8,2],
	[-596,-283,5.,.56,8,-2],[-590,-281,5.,.44,9,2],
	[-598,-272,8.,-.19,13,2],[-586,-272,4.,.25,7,-1],
	[-578,-271,5.,.61,9,2]
]

static func supported(map,at,reach):
	if not REACH.has_point(at) or absf(at.y+277.)<2.4:return false
	if map.kind(at.x,at.y) not in [0,1,2]:return false
	var y=map.ground(at.x,at.y)
	for side in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var q=at+side*reach
		if map.kind(q.x,q.y) not in [0,1,2] or absf(map.ground(q.x,q.y)-y)>.51:return false
	return true

static func plant(map,key,stand):
	# Grove checks its own natural trunks when it consumes stand. Inset the
	# candidates by the same clearance at seams with neighbouring cells.
	var region=Rect2(Vector2(key),Vector2(50,50)).grow(-3.17)
	if not REACH.intersects(region):return
	for tree in GROVES:
		var at=Vector2(tree[0]+.5,tree[1]+.5)
		if not region.has_point(at) or not supported(map,at,1.):continue
		if stand.any(func(t):return Vector2(t[0],t[1]).distance_squared_to(at)<10.):continue
		stand.append([at.x,at.y,tree[2],tree[3]])

static func bloom(map,key,cells,trunks):
	var region=Rect2(Vector2(key),Vector2(50,50)).grow(-1.)
	if not REACH.intersects(region):return
	var occupied={}
	var sites=cells.get(key,[])
	for row in sites:
		occupied[Vector2i(floori(row[0].x),floori(row[0].z))]=true
	var random=RandomNumberGenerator.new()
	for bed in BEDS:
		var center=Vector2(bed[0],bed[1])
		if not region.grow(.5*bed[2]+1.).has_point(center):continue
		random.seed=hash(center)
		for i in bed[4]:
			# Draw before clipping. A change of grade cannot shift other roots.
			var along=((i+random.randf())/bed[4]-.5)*bed[2]
			var at=center+Vector2(along,random.randf_range(-.96,.96)).rotated(bed[3])
			var role=-1 if i%4==1 else bed[5]
			var size=random.randf_range(.57,.86) if role<0 else random.randf_range(.47,.66)
			var yaw=random.randf()*TAU
			var slot=Vector2i(at.floor())
			if occupied.has(slot) or not region.has_point(at) or not supported(map,at,.42):continue
			if trunks.any(func(t):return Vector2(t.origin.x,t.origin.z).distance_squared_to(at)<1.):continue
			occupied[slot]=true
			sites.append([Vector3(at.x,map.ground(at.x,at.y),at.y),role,size,yaw])
	if not sites.is_empty():cells[key]=sites
