extends RefCounted
## Upper Sycamore rapids. World metre cells, with an open approach to the
## first drop on the south bank. Use the grove's existing crowns and beds.
const REACH=Rect2(-621,-328,85,61)
const GROVES=[
	# North rim. Two overlapping pine groups separated by the saddle.
	[-618,-319,0,1.39],[-614,-323,1,.94],[-612,-318,1,1.18],
	[-606,-321,0,.68],[-596,-315,1,1.31],[-592,-312,0,.79],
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
	[-567,-297,5.,.77,8,-1],[-562,-294,6.,.85,12,2],
	[-556,-288,6.,1.02,10,-2],[-547,-280,4.,1.15,6,-1],
	[-613,-289,6.,.34,10,-1],[-607,-285,5.,.58,8,2],
	[-596,-283,5.,.56,8,-2],[-590,-281,5.,.44,9,2],
	[-598,-272,8.,-.19,13,2],[-586,-272,4.,.25,7,-1],
	[-578,-271,5.,.61,9,2]
]

static func supported(map,at,reach,bounds=REACH):
	if not bounds.has_point(at) or (bounds==REACH and absf(at.y+277.)<2.4):return false
	if map.kind(at.x,at.y) not in [0,1,2]:return false
	var y=map.ground(at.x,at.y)
	for side in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var q=at+side*reach
		if map.kind(q.x,q.y) not in [0,1,2] or absf(map.ground(q.x,q.y)-y)>.51:return false
	return true

static func plant(map,key,stand,bounds=REACH,sites=GROVES):
	# Grove checks its own natural trunks when it consumes stand. Inset the
	# candidates by the same clearance at seams with neighbouring cells.
	var region=Rect2(Vector2(key),Vector2(50,50)).grow(-3.17)
	if not bounds.intersects(region):return
	for tree in sites:
		var at=Vector2(tree[0]+.5,tree[1]+.5)
		if not region.has_point(at) or not supported(map,at,1.,bounds):continue
		if stand.any(func(t):return Vector2(t[0],t[1]).distance_squared_to(at)<10.):continue
		stand.append([at.x,at.y,tree[2],tree[3]])

static func bloom(map,key,cells,trunks,bounds=REACH,beds=BEDS):
	var region=Rect2(Vector2(key),Vector2(50,50)).grow(-1.)
	if not bounds.intersects(region):return
	var occupied={}
	var sites=cells.get(key,[])
	for row in sites:
		occupied[Vector2i(floori(row[0].x),floori(row[0].z))]=true
	var random=RandomNumberGenerator.new()
	for bed in beds:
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
			if occupied.has(slot) or not region.has_point(at) or not supported(map,at,.42,bounds):continue
			if trunks.any(func(t):return Vector2(t.origin.x,t.origin.z).distance_squared_to(at)<1.):continue
			occupied[slot]=true
			sites.append([Vector3(at.x,map.ground(at.x,at.y),at.y),role,size,yaw])
	if not sites.is_empty():cells[key]=sites

# Shift the young trees off the narrow ridge walk and the gravel
# lookout. Reuse their existing rotation and scale without rerolling
# the stand or changing another cell. Run before recording trunk masks.
static func open_walk(land,groups,trunks):
	for i in trunks.size():
		var tree=trunks[i]
		var at=Vector2(tree.origin.x,tree.origin.z)
		var ledge=at.distance_squared_to(Vector2(-553.,-292.1))<1.
		var ridge=at.distance_squared_to(Vector2(-584.1,-313.3))<1.69
		var bar=at.distance_squared_to(Vector2(-577.6,-278.1))<5.3
		if not ledge and not ridge and not bar:continue
		var options=[Vector2(-553.5,-296.5),Vector2(-554.5,-297.5),Vector2(-552.5,-295.5)] if ledge else [
			Vector2(-580.5,-273.5),Vector2(-584.5,-276.5),Vector2(-574.5,-270.5)]
		if ridge:
			options=[Vector2(-582.5,-316.5),Vector2(-581.5,-318.5),Vector2(-586.5,-310.5)]
			for radius in [3.8,5.6,8.1]:
				for j in 10:
					var spot=(at+Vector2.from_angle(j*.63)*radius).floor()+Vector2(.5,.5)
					if spot.y> -315. or spot.x< -596.:continue
					options.append(spot)
		for to in options:
			if land.kind(to.x,to.y) not in [0,1,2]:continue
			if trunks.any(func(t):return Vector2(t.origin.x,t.origin.z).distance_squared_to(to)<9.):continue
			var move=Transform3D(tree.basis,Vector3(to.x,land.ground(to.x,to.y)-.08,to.y))
			for id in groups:
				var j=groups[id].find(tree)
				if j<0:continue
				groups[id][j]=move
				trunks[i]=move
				break
			break

# One broken seam tilted across the flow and a smaller apron beneath
# the plunge. Keep these low enough to wade over. Share the same stone
# mesh and water contact data as the ordinary streambed.
const SHOALS=[
	[-585,-292,1.11,.2,2],[-584,-291,1.96,.42,0],[-583,-291,.85,.16,1],
	[-581,-288,1.39,.32,1],[-579,-289,.95,.13,2],
	[-575,-288,1.84,.38,0],[-574,-288,2.4,.46,0],[-573,-287,1.48,.26,3],
	[-571,-288,1.05,.15,1],[-572,-287,.99,.17,1],
	[-578,-284,1.23,.27,2],[-577,-283,2.09,.42,3],[-577,-282,1.42,.34,1],
	[-576,-281,1.72,.23,3],[-575,-282,.82,.11,2],
	[-571,-278,1.35,.24,1],[-570,-277,1.86,.39,1],[-568,-276,.93,.14,0],
	[-564,-284,1.32,.22,0],[-563,-284,2.13,.35,3]]
static func shingle(grove,groups,sites=SHOALS):
	var map=grove.map
	var stones=groups.get(18,[])
	for site in sites:
		var idx=map.index(site[0],site[1])
		if map.land[idx*3]!=4 or not map.land[idx*3+1]:continue
		var depth=roundf((map.land[idx*3+2]-128.)/34.)*.5-.05
		var bed=map.top[idx]
		var up=(depth+.06+site[3])/1.243
		var pos=Vector3(site[0]+.5,bed-.06+.84*up,site[1]+.5)
		var basis=Basis(Vector3.UP,site[4]*PI*.5).scaled_local(Vector3(site[2],up,.79*site[2]))
		var slab=grove.fit_riffle(Transform3D(basis,pos),bed+depth)
		for id in [17,18]:
			if groups.has(id):
				var rows=groups[id]
				for i in range(rows.size()-1,-1,-1):
					var pt=rows[i].origin
					if absf(pt.x-pos.x)<.53 and absf(pt.z-pos.z)<.53:rows.remove_at(i)
		stones.append(slab)
	if not stones.is_empty():groups[18]=stones
