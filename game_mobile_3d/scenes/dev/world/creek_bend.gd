extends RefCounted
## Upper fork, southern bank. Keep the washed middle low and open.
## Separate plant stream so edits do not move the natural stand.
const PINE = [
	[-670,-255,1,.83],[-668,-261,0,1.34],[-667,-248,1,.51],[-661,-256,0,1.1],
	[-665,-235,1,1.3],[-659,-231,0,.86],[-663,-228,1,.56],[-650,-226,3,.55],
	[-654,-220,1,1.04],[-658,-217,0,1.34],[-649,-215,0,.55],[-667,-222,1,.8],
	[-635,-265,1,1.21],[-640,-259,0,.75],[-633,-258,0,1.06],[-628,-260,1,.45],
	[-638,-252,0,.57],[-628,-251,1,.44],[-631,-249,2,.61],
	[-613,-267,1,1.17],[-608,-265,1,.72],[-610,-261,0,1.28],[-615,-258,0,.57],
	[-573,-261,1,1.36],[-578,-254,0,.8],[-566,-255,1,1.25],[-570,-249,0,.64],
	[-567,-241,3,.67],[-604,-259,1,1.39],[-607,-255,0,.43],
	[-577,-224,1,1.18],[-581,-226,1,.66],[-573,-220,0,1.1],[-570,-213,1,.7],
	[-592,-222,4,.58],[-588,-218,2,.82],[-594,-215,3,.42],[-643,-207,4,.67]
]
# XZ, count, major / minor radius, orientation. Daisies spread along
# terrace contours, with an occasional smaller drift below a sandstone lip.
const DRIFTS = [
	[-645,-235,29,6.,1.4,.35],[-653,-239,9,2.,1.,.6],[-633,-230,16,4.,1.1,.74],
	[-641,-223,23,5.4,1.4,.35],[-638,-215,9,2.,1.,-.32],[-630,-222,13,3.,1.,.6],
	[-618,-234,34,6.,2.,.24],[-621,-236,10,2.,1.,-.35],[-610,-238,13,3.5,1.,.46],
	[-600,-244,15,3.5,1.5,-.24],[-593,-249,19,4.,1.5,-1.3],[-589,-257,12,3.,1.,.76],
	[-586,-231,18,4.,1.,-.6],[-581,-234,10,2.,1.,-.6],[-571,-239,16,4.,1.3,-.27],
	[-600,-221,26,4.5,1.2,-.48],[-596,-227,11,2.,1.,-.18],[-611,-209,15,3.,1.,-.28],
	[-629,-216,22,4.5,1.,.14],[-632,-207,13,3.,1.5,-.5],[-646,-248,24,6.,1.4,.7]
]

# Height and quarter turns are selected per outcrop. Let the valley
# enforce the same support and collision constraints as the uplands.
const ROCKS=[
	[-645,-232,1.38,0],[-641,-231,.78,1],[-638,-229,.56,1],
	[-599,-250,1.28,3],[-574,-233,1.57,2],[-577,-231,.51,1],
	[-623,-218,.87,3],[-664,-248,1.36,2]
]

static func stones(grove,key,rows,trunks,sites=ROCKS):
	var cell=Rect2(Vector2(key),Vector2(50,50))
	for row in sites:
		var pt=Vector2(row[0]+.5,row[1]+.5)
		if not cell.has_point(pt) or grove.map.kind(pt.x,pt.y)!=15:continue
		var good=true
		for d in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			var q=pt+d*2.
			if grove.map.kind(q.x,q.y) not in [0,1,2,15]:good=false
		var pos=Vector3(pt.x,grove.map.ground(pt.x,pt.y)-.15,pt.y)
		if not good or trunks.any(func(t):return t.origin.distance_squared_to(pos)<7.):continue
		var rot=Basis(Vector3.UP,row[3]*PI*.5).scaled(Vector3.ONE*row[2])
		rows.append(grove.ledge_site(Transform3D(rot,pos),key,rows,trunks))

# Low grass on the stony inside bends. Only paint the taper in the
# existing cut atlas; moving camera or Jade does not change these sites.
static func scour(grove):
	for z in range(-257,-202):
		for x in range(-657,-579):
			var k=grove.map.kind(x,z)
			if k not in [4,5,9,15]:continue
			var width=1.81+.63*sin(.35*x-.26*z)+.46*cos(.61*z)
			if k==4:width=2.4
			for j in range(-3,4):
				for i in range(-3,4):
					var amount=1.-smoothstep(width-.87,width+1.,sqrt(i*i+j*j))
					if amount>.06:grove.clip_grass(x+i,z+j,amount)

static func reeds(x:int,z:int)->bool:
	return (z< -220 and x>=-609) or (x< -620 and z<=-214) or (z>=-213 and x<=-625) or (x> -616 and z>=-213)

static func plant(map,key,stand):
	for tree in PINE:
		var x=tree[0]+.5
		var z=tree[1]+.5
		if x>=key.x and x<key.x+50 and z>=key.y and z<key.y+50 and map.kind(x,z) in [0,2]:
			stand.append([x,z,tree[2],tree[3]])

static func bloom(map,key,cells,trunks):
	var random=RandomNumberGenerator.new()
	var region=Rect2(Vector2(key),Vector2(50,50))
	var sites=[]
	var occupied={}
	for row in DRIFTS:
		var at=Vector2(row[0],row[1])
		if not region.grow(row[3]+.5).has_point(at):continue
		random.seed=hash(at)
		for i in row[2]:
			var delta=Vector2.from_angle(random.randf()*TAU)*sqrt(random.randf())
			var site=at+(delta*Vector2(row[3],row[4])).rotated(row[5])
			var size=random.randf_range(.51,.77)
			var yaw=random.randf()*TAU
			if not region.has_point(site) or map.kind(site.x,site.y) not in [0,2]:continue
			var slot=(site*2.).floor()
			if occupied.has(slot):continue
			var pos=Vector3(site.x,map.ground(site.x,site.y),site.y)
			if trunks.any(func(t):return t.origin.distance_squared_to(pos)<.92):continue
			occupied[slot]=true
			sites.append([pos,2,size,yaw])
	if not sites.is_empty():
		if not cells.has(key):cells[key]=[]
		cells[key].append_array(sites)
