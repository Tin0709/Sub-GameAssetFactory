extends RefCounted
## Street gardens belong to the terrain page. None of these plants own a
## house feedback ID or obstruct an entrance. Measurements in lot metres.
# Address, centre offset, distance from the house facade, length, sweep,
# planting style and bloom family. Blank lawns are deliberate.
const PLANS={
	"Mill-0":[-6.8,5.7,4.6,.19,"bank",3],
	"Mill-1":[2.07,6.12,3.88,1.55,"ribbon",0],
	"Mill-3":[-6.3,4.4,5.,.72,"bank",2],
	"Laurel-0":[-5.,5.5,4.,-.55,"island",0],
	"Laurel-2":[-6.7,4.7,4.5,1.36,"bank",1],
	"Laurel-3":[-2.04,5.,4.,1.57,"ribbon",2],
	"Elm-0":[-5.,5.,4.5,.14,"island",2],
	"Elm-2":[-6.76,5.69,5.2,1.03,"bank",3],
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
	"Mill-0":[-7.34,11.86,7.3],"Mill-2":[-4.18,10.69,8.45],
	"Laurel-2":[-6.3,11.79,6.12,2],"Laurel-4":[11.63,11.97,7.85],
	"Elm-1":[-5.73,12.26,8.8],"Elm-2":[-7.87,11.27,5.83,2],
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

var woodlots={}
var stems=[]
func prepare_rows(map,args):
	if map.mode!="World" or "open_fields" in args or "open_gardens" in args:return
	var plan=HEDGEROW.duplicate() if "avenue" in args or "elm_row" in args else SEAMS.duplicate()
	if "avenue" in args:plan.append_array(RETAINED)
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

func arrange(district):
	var land=district.terrain
	var previous=district.frame
	district.frame=Transform3D.IDENTITY
	for row in district.yards:
		var house=row[2]
		var address=house.address
		if address in TREES and "no_lawn_trees" not in OS.get_cmdline_user_args():
			var spec=TREES[address]
			var pt:Vector3=house.transform*Vector3(spec[0],0,spec[1])
			if land.kind(pt.x,pt.z)==13 and absf(land.ground(pt.x,pt.z))<.01:
				trees[address]=pt
				land.flora.street_tree(pt,spec[2],.97,false,spec[3] if spec.size()>3 else -1)
				district.wall(pt.x,2.,pt.z,.52,4.,.52)
		plan(house,land)
	district.frame=previous
	print("Front lawns ",trees.size()," trees, ",count," plants")

func plan(house,land):
	if not PLANS.has(house.address):return
	var recipe=PLANS[house.address]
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
	parcels[house.address]=row

func contact(house,atlas):
	if house.address in trees:
		var pt=trees[house.address]
		atlas.rect(Vector2(pt.x,pt.z),Vector2(.29,.29),0.,1.35,.82)
	for point in parcels.get(house.address,[]):
		var p=point[0]
		var radius=point[2]*(.37 if point[1]==-2 else .22)
		atlas.rect(Vector2(p.x,p.z),Vector2.ONE*radius,0.,radius+.28,.69 if point[1]==-2 else .46)

func populate(key,state,viewer):
	if not cells.has(key):return
	var groups=state[0]
	if viewer and viewer.blades:
		if state.size()==3:state.append({})
		viewer.garden(state[3],cells[key])
		return
	for point in cells[key]:
		var id=11 if point[1]==-2 else 4 if point[1]==-1 else 2 if point[1]==1 else 0
		if not groups.has(id):groups[id]=[]
		var scale=point[2]*(.75 if id==11 else .81)
		groups[id].append(Transform3D(Basis(Vector3.UP,point[3]).scaled(Vector3.ONE*scale),point[0]))
