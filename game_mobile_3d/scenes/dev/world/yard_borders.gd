extends RefCounted
## Street gardens belong to the terrain page. None of these plants own a
## house feedback ID or obstruct an entrance. Measurements in lot metres.
# Address, centre offset, distance from the house facade, length, sweep,
# planting style and bloom family. Blank lawns are deliberate.
const PLANS={
	"Mill-0":[-6.8,5.7,4.6,.19,"bank",3],
	"Mill-1":[2.17,4.81,2.06,1.55,"ribbon",0],
	"Mill-3":[-6.3,3.09,4.45,.52,"bank",2],
	"Mill-4":[-6.27,9.68,6.52,-.37,"island",1],
	"Laurel-0":[-5.,5.5,4.,-.55,"island",0],
	"Laurel-2":[-6.7,4.7,4.5,1.36,"bank",1],
	"Laurel-3":[-2.04,5.,4.,1.57,"ribbon",2],
	"Elm-0":[-5.,5.,4.5,.14,"island",2],
	"Elm-2":[-6.76,5.69,5.2,1.03,"bank",3],
	"Elm-3":[-2.98,15.96,4.67,1.51,"bank",1],
	"Elm-5":[2.11,6.5,4.3,1.57,"ribbon",0],
	"Elm-8":[-7.7,3.6,4.8,.82,"bank",2],
	"Elm-9":[-4.93,4.85,4.8,-.42,"island",1],
	"Ridge-0":[-5.66,5.5,5.72,.4,"bank",2],
	"Ridge-2":[-4.66,5.51,4.13,.24,"island",3],
	"Ridge-4":[-6.04,6.25,5.2,.72,"bank",1],
	"Ridge-7":[-6.82,4.25,4.27,1.3,"bank",3]}
# Long lawns facing the fields. Keep mature crowns away from the
# house, its utility feed and the parking side of the lot. A fourth
# value fixes the tree family when relocating it to clear a roof.
const TREES={
	"Mill-4":[-6.32,13.19,7.89,2],
	"Mill-0":[-7.34,11.86,7.3],"Mill-2":[-4.18,10.69,8.45],
	"Laurel-2":[-6.3,11.79,6.12,2],"Laurel-4":[11.63,11.97,7.85],
	"Elm-1":[-5.73,12.26,8.8],"Elm-2":[-7.87,11.27,5.83,2],
	"Elm-3":[-1.71,21.36,8.45,3],
	"Elm-6":[-5.8,10.91,7.48],"Elm-9":[9.47,9.54,6.34],
	"Ridge-1":[9.13,12.52,7.67],"Ridge-4":[-8.46,10.92,7.23,4],
	"Ridge-7":[-8.13,12.5,7.91]}
# Old field boundaries across from Elm and Laurel. These grow on
# natural soil, so share the woodland root, culling and collision path.
const HEDGEROW=[
	[-128,135,2,.84],[-132,130,4,.55],[-143,134,2,.92],
	[-164,135,2,.76],[-172,132,2,.97],[-177,135,5,.64],
	[-209,133,2,1.03],[-215,136,2,.71],[-224,131,4,.67],
	[-265,133,2,.8],[-270,135,2,1.07],[-287,136,2,.63],
	[-297,74,2,.77],[-288,76,2,.89],[-278,71,4,.55],
	[-241,75,2,.72],[-234,73,2,1.02],[-227,76,5,.51],
	[-187,75,2,.97],[-181,72,4,.61],[-127,75,2,.73]]
const RETAINED=[
	[-117,135,2,.55],[-152,131,2,.62],[-159,134,4,.63],
	[-193,135,2,.71],[-200,131,2,.96],[-240,131,2,.94],
	[-250,134,2,.79],[-295,133,2,.67],[-305,131,4,.51],
	[-307,73,2,.82],[-269,76,2,.82],[-259,72,2,.7],
	[-251,75,2,.84],[-208,75,2,.68],[-199,72,2,.94]]
# Older oak pairs survive at the field gates, single trees stand on
# the property lines. Keep open views through the meadow on Laurel.
const SEAMS=[
	[-132,130,4,.58],[-144,135,2,.97],[-151,132,2,.58],
	[-172,132,2,.91],[-177,135,5,.56],[-182,130,2,.47],
	[-208,134,2,1.03],[-215,136,2,.7],
	[-266,133,2,.81],[-271,135,2,1.07],[-287,130,4,.62],
	[-236,152,2,.73],[-199,154,4,.69],[-158,151,2,.74],
	[-122,155,2,.63],[-81,153,2,.95],
	[-295,74,2,.96],[-288,76,2,.57],
	[-238,75,2,.72],[-234,71,2,.98],[-227,76,5,.51],
	[-187,75,2,.76],[-181,72,4,.61],
	[-275,93,2,.83],[-193,94,2,.67],[-148,93,2,.87]]
# Break the long straight walk into a few pools of shade. Leave a
# sightline to the church, the rear book drop and both road crossings.
const READING=[
	[-85.5,67.45,10.8,2],[-92.65,56.64,6.9,4],
	[-60.35,57.18,11.3,2],[-51.38,57.92,7.62,3],[-47.66,67.65,9.1,4],
	[-34.65,55.08,7.9,3],
	[-2.8,67.64,10.63,2],[16.69,55.3,9.3,3],
	[21.13,68.67,7.91,4],[51.71,67.48,11.92,2],
	[67.34,57.64,12.03,3],[86.17,55.62,10.35,2]]
var commons=[]
func reading_garden(plan):
	var land=plan.terrain
	for tree in READING:
		var x=tree[0]
		var z=tree[1]
		var point=Vector3(x,land.ground(x,z),z)
		land.flora.street_tree(point,tree[2],1.05,false,tree[3])
		plan.wall(x,2.,z,.54,4.,.54)
		plan.shade(x,z,.93,.93,tree[2]*.42,.69)
		commons.append(point)
		if x in [-85.5,-60.35,-47.66,-2.8,16.69,51.71,67.34,86.17]:
			ground_cover(plan,point,tree[3])

# Low drifts on the sheltered side of a trunk. Leave room for the mower
# beside the paths, and keep flowers clustered at the reading benches.
func ground_cover(plan,root,family):
	var start=sin(root.x*2.2)*2.9
	for j in 17:
		var angle=start+j*.59
		var length=.77+.15*sin(2.9*angle) if j<10 else 1.19+.21*cos(3.7*angle)
		var p=root+Vector3(cos(angle),0,sin(angle))*length
		if plan.terrain.kind(p.x,p.z)!=13 or absf(p.y-plan.terrain.ground(p.x,p.z))>.01:continue
		if absf(p.z-62.)<1.97:continue
		if absf(p.x-4.)<1.49 and p.z>62.:continue
		var cell=Vector2i(floori(p.x*.02),floori(p.z*.02))*50
		if not cells.has(cell):cells[cell]=[]
		var type=-2 if j<3 and family!=3 else -1
		var size=(.81 if type==-2 else .51 if j<10 else .37)+.11*sin(angle*1.7)
		cells[cell].append([p,type,size,angle])

# Riparian remnants behind Oak, and two hedges turning away from the
# former lot line south of Park. Gaps frame the hills and courthouse.
const COPSES=[
	[-37,-107,4,0.76],[-34,-102,2,1.21],[-29,-104,3,0.91],[-29,-111,2,1.18],
	[-24,-101,4,0.58],[-22,-107,2,0.97],[-20,-114,0,1.17],[-26,-118,1,0.89],
	[-27,-128,0,1.24],[-22,-124,1,1.02],[-14,-123,3,0.85],[-1,-102,2,0.92],
	[9,-119,1,0.93],[38,-114,2,0.87],[44,-112,2,1.12],[48,-107,4,0.76],
	[55,-109,5,0.69],[58,-103,3,1.13],[65,-101,2,1.22],[63,-109,3,0.88],
	[71,-105,4,0.63],[77,-100,2,0.86],[83,-103,1,1.15],[87,-106,0,1.18],
	[83,-112,0,0.92],[-65,121,3,0.74],[-61,115,2,1.18],[-52,117,2,0.97],
	[-57,110,4,0.63],[-44,115,4,0.52],[-45,122,2,0.98],[-49,127,3,0.63],
	[-20,110,2,0.97],[-11,110,4,0.65],[-8,125,4,0.54],[17,112,3,0.87],
	[22,110,2,1.06],[27,116,4,0.64],[22,118,2,0.76]]
# Keep the views to the houses open from the bend and Elm Street.
const RIDGE=[
	[-35,-114,2,0.66],[-37,-119,3,1.02],[-32,-122,1,1.13],[-27,-98,3,0.47],
	[-16,-110,4,0.64],[-19,-118,2,0.86],[-8,-102,3,0.49],[-3,-110,2,0.77],
	[-1,-116,4,0.68],[8,-116,3,0.59],[-5,-98,4,0.51],[34,-126,2,1.07],
	[39,-132,1,1.12],[43,-123,0,1.31],[37,-119,4,0.56],[42,-106,3,0.73],
	[48,-117,0,1.05],[51,-111,2,0.54],[57,-98,3,0.66],[70,-114,2,0.84],
	[-64,110,3,0.59],[-54,121,3,0.86],[-42,129,2,0.61],[-39,120,4,0.7],
	[-37,113,3,0.49],[-23,115,4,0.54],[-17,117,3,0.98],[-8,123,4,0.43],
	[13,116,3,0.53],[19,122,3,0.77],[26,125,4,0.48]]
# Reproduce the denser river window trial using deep_oak.
const CLOSED_VIEW=[
	[5,-100,2,1.28],[2,-108,4,0.73],[7,-106,1,1.04],[13,-99,3,0.56],
	[13,-112,0,1.17],[16,-104,2,0.98],[21,-109,3,1.16],[25,-105,4,0.64],
	[21,-116,1,1.24],[15,-122,0,1.31],[-45,111,3,0.84],[-14,113,2,1.23],
	[-8,115,2,0.86],[-12,121,3,0.78]]
# Property corner trees on authored plots. Sizes are heights in m.
const YARDS=[
	[-36.51,-78.71,8.29,2],[-31.42,-89.6,10.38,3],[-17.37,-87.75,7.34,4],
	[-3.71,-78.5,9.18,2],[3.72,-83.74,6.38,3],[41.93,-80.31,7.6,3],
	[56.24,-86.22,9.83,2],[74.65,-74.2,6.46,3],
	[-84.72,-48.16,8.15,3],[-82.13,-55.32,7.73,2],[-77.5,-35.96,6.05,4]]
var lawn_corners=[]
func mark_corners(district):
	var land=district.terrain
	if land.mode!="World" or not district.street_canopy.is_valid():return
	for v in YARDS:
		var x=v[0]
		var z=v[1]
		if land.kind(x,z)!=13:continue
		var pt=Vector3(x,land.ground(x,z),z)
		land.flora.street_tree(pt,v[2],1.,false,v[3])
		district.wall(x,2.,z,.52,4.,.52)
		district.shade(x,z,.69,.69,v[2]*.38,.77)
		lawn_corners.append(pt)

var woodlots={}
var stems=[]
func prepare_rows(map,args):
	if map.mode!="World" or "open_fields" in args or "open_gardens" in args:return
	var plan=HEDGEROW.duplicate() if "avenue" in args or "elm_row" in args else SEAMS.duplicate()
	if "avenue" in args:plan.append_array(RETAINED)
	if "old_elm" not in args and "old_mill_block" not in args:
		# Old stream of trees surviving between residential paddocks.
		plan.append_array([[-49,167,2,.81],[-45,164,3,.64],[-41,165,2,1.03],[-43,172,4,.57],
			[-46,184,2,.85],[-39,190,4,1.07],[-32,194,3,.7],[-25,197,2,.57],
			[-4,176,2,.87],[-3,181,4,1.04],[1,185,2,.62],[9,196,2,.84],
			[1,157,3,.79],[5,154,2,.66],[1,151,2,1.03]])
	if "open_oak" not in args:
		plan.append_array(COPSES)
		plan.append_array(CLOSED_VIEW if "deep_oak" in args else RIDGE)
	for row in plan:
		var x=row[0]+.5
		var z=row[1]+.5
		if map.kind(x,z)>2:continue
		var tile=Vector2i(floori(x/50.),floori(z/50.))*50
		if not woodlots.has(tile):woodlots[tile]=[]
		woodlots[tile].append([x,z,row[2],row[3]])

var trees={}
var cells={}
var windbreak:Array[Vector3]=[]
var parcels={}
var count:=0

const OLD_MILL={"Mill-1":[2.07,6.12,3.88,1.55,"ribbon",0],"Mill-3":[-6.3,4.4,5.,.72,"bank",2]}

func arrange(district):
	var land=district.terrain
	var previous=district.frame
	district.frame=Transform3D.IDENTITY
	var args=OS.get_cmdline_user_args()
	var old_mill=not district.mill_block or "old_mill_lawns" in args
	if "open_oak" not in args and "deep_oak" not in args:mark_corners(district)
	if district.mill_block and "old_west" not in args:meadow_edges(land)
	for row in district.yards:
		var house=row[2]
		var address=house.address
		if address=="Elm-3" and (not district.mill_block or "old_west" in args):continue
		if old_mill and address=="Mill-4":continue
		if address in TREES and "no_lawn_trees" not in args:
			var spec=TREES[address]
			var pt:Vector3=house.transform*Vector3(spec[0],0,spec[1])
			if land.kind(pt.x,pt.z)==13 and absf(land.ground(pt.x,pt.z))<.01:
				trees[address]=pt
				land.flora.street_tree(pt,spec[2],.97,false,spec[3] if spec.size()>3 else -1)
				district.wall(pt.x,2.,pt.z,.52,4.,.52)
		if address in STOOPS and "box_rows" not in args:stoop(house,land)
		else:plan(house,land,old_mill)
		if not house.tray_planting.is_empty():plant_tray(house)
	district.frame=previous
	print("Front lawns ",trees.size()," trees, ",count," plants")

# Along the old lot cut the pasture grows back in lobes, leaving a
# quiet gap close to Elm and space for a mower on the worked side.
func meadow_edges(land):
	for drift in [[-52.,151.8,7,.8],[-52.,157.7,11,1.3],[-52.,163.8,6,-.71],
			[-152.,154.8,9,-1.06],[-205.,152.3,6,.3],[-205.,159.,10,1.42],
			[-90.,158.2,9,.39],[79.,155.4,8,.61]]:
		for j in drift[2]:
			var x=drift[0]+drift[3]*sin(j*.33)
			var z=drift[1]+.49*j
			for i in 3:
				var u=x+cos(j*5.26+i*.81)*.65
				var v=z+.33*sin(j*.37+i*2.)
				if land.kind(u,v) not in [0,1,2,13]:continue
				var pt=Vector3(u,land.ground(u,v),v)
				var cell=Vector2i(floori(u/50.),floori(v/50.))*50
				if not cells.has(cell):cells[cell]=[]
				var tuft=.38+.27*absf(cos(j*.45+i+drift[3]))
				var species=-2 if i==0 and j in [2,3,6] else 1 if i==2 and j%4==2 else -1
				cells[cell].append([pt,species,tuft,j*1.21+i*.4])

# Short frontages. The first column is the flower family (-1 is foliage
# only). The remaining numbers are successive crown diameters in metres.
# A zero leaves a break in the hedge. Turn a few beds around the corner.
const STOOPS={
	"Oak-1":[1,1.25,1.07,.88,.0,.64],
	"Oak-2":[3,1.1,.0,.0,.0,1.27,.91,1.08],
	"Oak-3":[-1,1.19,.85,.63],
	"Oak-4":[0,.64,.0,.91,1.18,1.23],
	"Oak-5":[1,1.25,.0,1.31],
	"Oak-6":[-1,1.19,1.05,.87],
	"Park-1":[2,.76,1.05,1.26,1.02],
	"Park-2":[-1,1.37,.0,.0,1.29],
	"Park-3":[3,1.2,1.07,.94,.87,.76],
	"Park-4":[0,1.03,1.31,.0,.0,.81],
	"Six-1":[3,1.22,.0,.0,1.06],
	"Six-2":[1,1.33,1.28,1.19,1.29,1.03,1.06],
	"Six-3":[-1,1.13,.93,.74],
	"Six-4":[2,1.35,.0,.87,1.11,.93]}
func stoop(house,land):
	var name=house.address
	var recipe=STOOPS[name]
	var random=RandomNumberGenerator.new()
	random.seed=hash(name)
	var points=[]
	var edge=-house.width-.95
	var drift=random.randf_range(-.16,.13)
	for i in range(1,recipe.size()):
		var width=recipe[i]
		var z=house.depth+.21+.82*i
		var base=edge+drift*(i-1)
		if name in ["Oak-3","Six-4","Park-1"]:base+=.13*(i-1)*(i-1)
		if name=="Six-1":
			# The Cobb house has a 1.65 m wraparound porch. Turn the
			# bed parallel to the front balustrade, not through it.
			z=house.depth+house.spec[6][2]+.96+.17*sin(i*2.)
			base=edge+.93*(i-1)
		if width>0.:
			seed_stoop(house,land,points,base,z,-2,width,random.randi_range(0,3)*PI*.5)
		for j in 2:
			var x=base+.22+random.randf_range(.11,.43)
			var depth=z+.44*j+random.randf_range(-.19,.13)
			var h=random.randf_range(.38,.61)
			seed_stoop(house,land,points,x,depth,-1,h,random.randf()*TAU)
			var bloom=recipe[0]>=0 and (width==0. or random.randf()<.61)
			if bloom:
				var turn=random.randf()*TAU
				if (i+recipe[0])%3!=0:
					seed_stoop(house,land,points,x+.14,depth+.15,recipe[0],h+.071,turn)
					seed_stoop(house,land,points,x+.28,depth-.062,recipe[0],h*.91,turn+.77)
					seed_stoop(house,land,points,x+.23,depth+.07,-1,.53,turn-.32)
	parcels[name]=points

func plant_tray(house):
	for item in house.tray_planting:
		var chip=item.duplicate()
		chip[0]=house.transform*item[0]
		chip[3]+=house.rotation.y
		add_bed(chip)

# The centre of a metre can fall outside a narrow border. Keep the
# original root on its soil, but allocate a single owner in that metre.
var bed_sites:Dictionary={}
var pending_beds:Array=[]
var resolved:=false

static func slot(p:Vector3,key:Vector2i)->int:
	return floori(p.x)-key.x+50*(floori(p.z)-key.y)

static func rank(point:Array)->float:
	var p:Vector3=point[0]
	var centre=Vector2(floorf(p.x)+.5,floorf(p.z)+.5)
	var tier=2 if point[1]>=0 else 1 if point[1]==-2 else 0
	return tier-Vector2(p.x,p.z).distance_squared_to(centre)

static func soil_texel(p:Vector3)->Vector3:
	return Vector3((floorf(p.x*16.)+.5)/16.,p.y,(floorf(p.z*16.)+.5)/16.)

func add_bed(point:Array):
	var p:Vector3=point[0]
	var key=Vector2i(floori(p.x/50.),floori(p.z/50.))*50
	if not cells.has(key):cells[key]=[]
	cells[key].append(point)
	# Use the centre of the same 1/16 contact texel as the soil print.
	# Exact integer positions can otherwise change slots after the rotated
	# pivot is subtracted and added back through a float32 instance buffer.
	var seed=point.duplicate()
	seed[0]=soil_texel(p)
	pending_beds.append(seed)
	resolved=false

# A petal group can straddle a page or the corner of two metres. Settle
# the small authored list once, independently of terrain streaming order.
func resolve_beds():
	if resolved:return
	resolved=true
	bed_sites.clear()
	var accepted:Dictionary={}
	pending_beds.sort_custom(func(a,b):return rank(a)>rank(b))
	for point in pending_beds:
		var p:Vector3=point[0]
		var root:=Vector2i(floori(p.x),floori(p.z))
		var key:=Vector2i(floori(p.x/50.),floori(p.z/50.))*50
		if not bed_sites.has(key):bed_sites[key]={}
		var sites:Dictionary=bed_sites[key]
		var at=slot(p,key)
		if accepted.has(root):continue
		# An unfilled slot still belongs to the bed, not the meadow below.
		sites[at]=[]
		var clear=true
		for dx in range(-1,2):
			for dz in range(-1,2):
				var other=accepted.get(root+Vector2i(dx,dz))
				if not other:continue
				var gap=.74 if point[1]==-2 and other[1]==-2 else .56
				if Vector2(p.x,p.z).distance_squared_to(Vector2(other[0].x,other[0].z))<gap*gap:clear=false
		if clear:
			accepted[root]=point
			sites[at]=point

func seed_stoop(house,land,points,x,z,role,size,yaw):
	# Hold the porch envelope clear even on the narrow turning beds.
	if z<house.depth+house.spec[6][2]+.64*size:
		x=minf(x,-house.width-.64*size-.04)
	var pos:Vector3=house.transform*Vector3(x,0.,z)
	if land.kind(pos.x,pos.z)!=13:return
	pos.y=land.ground(pos.x,pos.z)
	var key=Vector2i(floori(pos.x*.02),floori(pos.z*.02))*50
	if not cells.has(key):cells[key]=[]
	var patch=[pos,role,size,yaw]
	points.append(patch)
	cells[key].append(patch)
	count+=1

func plan(house,land,old_mill):
	if not PLANS.has(house.address):return
	var recipe=OLD_MILL[house.address] if old_mill and house.address in OLD_MILL else PLANS[house.address]
	var center=Vector2(recipe[0],house.depth+recipe[1])
	var tangent=Vector2.from_angle(recipe[3])
	var depth=Vector2(-tangent.y,tangent.x)
	var length:float=recipe[2]
	var random=RandomNumberGenerator.new()
	random.seed=hash(house.address)
	var mode=recipe[4]
	var row=[]
	for i in range(ceili(length/.31)):
		var t=(i+.5)/ceilf(length/.31)-.5
		var arc=0. if mode=="ribbon" else .67-3.2*t*t if mode=="bank" else -.51+2.57*t*t
		var mid=center+tangent*t*length+depth*arc
		for line in [0,1,2]:
			if line==0 and (mode=="ribbon" or i%3 or absf(t)>.41):continue
			if line==2 and (i%2==0 or (mode=="bank" and random.randf()<.44)):continue
			var local=mid+depth*([-.47,.0,.267][line]+random.randf_range(-.076,.076))
			var size= (1.16-.84*absf(t) if mode=="island" else .85)+random.randf_range(-.1,.14)
			if line==1:size=random.randf_range(.34,.57) if mode=="ribbon" else random.randf_range(.46,.75)
			if line==2:size=random.randf_range(.44,.63)
			if absf(local.x-house.entrance)<1.23+size*.62:continue
			var pos:Vector3=house.transform*Vector3(local.x,0,local.y)
			if land.kind(pos.x,pos.z)!=13 or absf(land.ground(pos.x,pos.z))>.01:continue
			var cell=Vector2i(floori(pos.x*.02),floori(pos.z*.02))*50
			if house.address in trees and trees[house.address].distance_to(pos)<.32+size*.46:continue
			if not cells.has(cell):cells[cell]=[]
			var type=-2 if line==0 else -1 if line==1 else recipe[5]
			var point=[pos,type,size,random.randf()*TAU]
			cells[cell].append(point)
			row.append(point)
			count+=1
	# The path doglegs around the old hydrangeas at the foot of the maple.
	if house.address=="Elm-3":
		for sprig in [[-.49,20.21,1.18],[.44,20.36,.94],[.91,21.17,.68]]:
			var x=sprig[0]
			var z=sprig[1]
			seed_stoop(house,land,row,x,z,-2,sprig[2],x)
			for i in 4:
				var angle=.57+i*1.71
				seed_stoop(house,land,row,x+.44*cos(angle),z+.44*sin(angle),1 if i%2 else -1,.57,angle)
	parcels[house.address]=row

func contact(house,atlas):
	if house.address in trees:
		var pt=trees[house.address]
		atlas.rect(Vector2(pt.x,pt.z),Vector2(.29,.29),0.,1.35,.82)
	for point in parcels.get(house.address,[]):
		var p=point[0]
		var radius=point[2]*(.37 if point[1]==-2 else .22)
		atlas.rect(Vector2(p.x,p.z),Vector2.ONE*radius,0.,radius+.28,.69 if point[1]==-2 else .46)

func populate(key,state,viewer,sites:Dictionary={}):
	if not cells.has(key):return
	var groups=state[0]
	var row:Array=cells[key]
	if not sites.is_empty():
		row=row.filter(func(point):return not sites.has(slot(point[0],key)))
	if viewer and viewer.blades:
		if state.size()==3:state.append({})
		viewer.garden(state[3],row)
		return
	for point in row:
		var id=11 if point[1]==-2 else 4 if point[1]==-1 else 2 if point[1]==1 else 0
		if not groups.has(id):groups[id]=[]
		var scale=point[2]*(.75 if id==11 else .81)
		groups[id].append(Transform3D(Basis(Vector3.UP,point[3]).scaled(Vector3.ONE*scale),point[0]))
