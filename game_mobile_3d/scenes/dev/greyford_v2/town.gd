extends "res://scenes/dev/greyford_v2/valley.gd"
const Plan=preload("res://scenes/dev/greyford_v2/building.gd")
const STOPS=[
	["Quick Mart",17,6],["Orchard Lane",-1,-3],["Mercer Auto",54,10],
	["Trạm kiểm lâm",-365,227],["Phố chính",118,10],["Phòng khám",148,-136],
	["Rừng nai",-354,-221],["Vườn táo",-177,-248],["Tháp nước",66,-266],
	["Xưởng cưa",374,-125],["Ga hàng",375,258],["Bến thuyền",204,307],["Phố Chợ",35.84,190.51]]
var sites:Array[Dictionary]=[]
var templates:Dictionary={}
var forest:Dictionary={}
var trees_count:=0
var furniture_lights:Array[Vector3]=[]
var fixed_lamps:Array[Vector3]=[]
var market_materials:Array[ShaderMaterial]=[]
var occluders:Array[Dictionary]=[]

func build(k:int) -> Node3D:
	style=k
	world=Node3D.new()
	world.name="Greyford"
	var solid:=StaticBody3D.new()
	solid.name="Solids"
	world.add_child(solid)
	mat=ShaderMaterial.new()
	mat.shader=Weathered
	mat.set_shader_parameter("fade",1.)
	var black:=Image.create(1,1,false,Image.FORMAT_R8)
	black.fill(Color.BLACK)
	mat.set_shader_parameter("contact",ImageTexture.create_from_image(black))
	rng.seed=39581
	landscape()
	home_interior()
	# Resume original outdoor streams so interior detailing cannot reseed the forest.
	rng.state=-9092676825515058111
	shell(false)
	rooms[0].destinations=visits
	visits=[]
	shop_inside()
	shell(true)
	rooms[1].destinations=visits
	glazing()
	forecourt()
	rng.state=-2682942970340606689
	flush()
	window_glass()
	reserve(17,3,19.1,23)
	reserve(-1,-10.5,13,10)
	reserve(-1,4,2.6,21)
	start("OrchardLane")
	for i in 20:box(-1,.001,-5.5+i,1.64,.032,.968,"c6b398",.018)
	box(17,.014,14.66,4.7,.046,1.98,"b8ac96")
	start("MartBoards")
	ivy(Vector3(10.4,4.38,.18),11)
	ivy(Vector3(23.55,4.33,.18),6)
	for j in 3:
		block(Vector3(13.3,1.15+j*.376,.155+.054*j),Vector3(3.98,.23,.061),Color(["9f643c","885634","a3714e"][j]),Basis(Vector3.BACK,.154-j*.123))
	start("OrchardLots")
	carton(19.92,.078,.81,.64,true)
	# Anchor structures occupy the same coordinates as the lighting study.
	block_plan()
	utilities()
	dress_streets()
	var before_market:=rng.state
	market_row()
	rng.state=before_market
	forest_cover()
	flush()
	print("GREYFORD_PLAN buildings=",sites.size()+2," oaks=",trees_count," prototypes=",templates.size())
	return world

func place_lot(key:String,x:float,z:float,w:float,d:float,street_z:float,v:int) -> void:
	var reversed:=street_z<z
	var s:float=-1. if reversed else 1.
	var id:=[key,w,d,v]
	var instance:Node3D
	if not templates.has(id):
		instance=Plan.new().make(key,w,d,v)
		templates[id]=instance
	# Only pristine lot instances can be used as the source for duplicates.
	else:instance=templates[id].duplicate()
	instance.position=Vector3(x,0,z)
	instance.rotation.y=PI if reversed else 0.
	world.add_child(instance)
	# Opposite plans share geometry. Rotate the occupied rooms only, leaving the
	# porch on the street and aligning the two central entrances as before.
	var swap:bool=key=="HOUSE" and instance!=templates[id] and posmod(roundi(x*13+z*23),7)<3
	var targets:Array=instance.get_meta("destinations").duplicate(true)
	if swap:
		for part in ["Interiors","Partition"]:instance.get_node(part).rotation.y=PI
		var solids:=instance.get_node("Solids")
		for index in instance.get_meta("interior_solids"):
			var shape:CollisionShape3D=solids.get_child(index)
			shape.position=Vector3(-shape.position.x,shape.position.y,-shape.position.z)
		for goal in targets:goal[1]=-goal[1]
	var local:=[]
	for label in ["West","East","North","South","Roof","Partition"]:
		var part:=instance.get_node_or_null(label)
		if part:
			local.append(part.get_child(0))
	for mesh:MeshInstance3D in instance.find_children("*","MeshInstance3D",true,false):
		var material:ShaderMaterial=mesh.material_override.duplicate()
		var direction:float=-s if swap else s
		material.set_shader_parameter("contact_field",Vector3(x,z-4*direction,direction/64.))
		mesh.material_override=material
	var top:=6. if key in ["AUTO","MILL","DEPOT","FIRE","FREIGHT","POWER","CIDER","BARN"] else 4.25
	if key in ["HOUSE","RANGER","MOTEL","CABIN"]:top=5.7
	if key=="CHAPEL":top=16.
	if key in Plan.SHOPS:top=Plan.LEVEL+3.49
	var bounds:=AABB(Vector3(x-w*.5,0,z-d*.5),Vector3(w,top,d))
	sites.append({"kind":key,"bounds":bounds,"node":instance,"parts":local,"sign":s,"destinations":targets})
	if key in Plan.SHOPS:
		var upper:=[]
		for label in ["Upper","UpperPartition","LoftWest","LoftEast","LoftNorth","LoftSouth"]:
			upper.append(instance.get_node(label).get_child(0))
		sites.back()["upper_parts"]=upper
		sites.back()["upstairs"]=instance.get_meta("upper_targets")
	if key=="HOUSE":
		var saved:=rng.state
		facing(x,z,2 if reversed!=swap else 0,address_details.bind(w*.5,d*.5,v,absi(int(83*x+137*z))))
		rng.state=saved
	reserve(x,z,w+1.36,d+1.17)
	if key=="HOUSE":reserve(x,z+s*(.5*d+1.18),w,2.52)
	var door_z:=z+d*.5*s
	var depth:=absf(street_z-door_z)-(7. if street_z==AVENUE else 5.2)
	var home:=key in ["HOUSE","RANGER","CABIN","MOTEL"]
	var drive:=1.72 if home else (w+.62 if top>=6. else w-.37)
	if depth>0:
		var mid:=door_z+s*depth*.5
		reserve(x,mid,drive+.41,depth+.26)
		finish=FinishType.WALK
		box(x,.003,mid,drive,.016,depth+.13,"ada694" if home else ("837f7a" if top>=6 else "b7aa93"))
		finish=FinishType.PLAIN
		if not home and depth>7 and key not in ["FREIGHT","MILL","BARN","CIDER","DEPOT"]:
			for side in [-1,1]:
				for j in int((drive*.5-2.6)/2.68)+1:
					box(x+side*(2.6+j*2.68),.024,door_z+s*4, .1,.007,5.32,"eadcb7")
	if not home and depth>6.:
		for side in [-1,1]:
			var px:float=x+side*(w*.5-1.14)
			var pz:=door_z+1.14*s
			barrier(px,0,pz,1.73,.51,1.03,"a7927c")
			box(px,.51,pz,1.56,.057,.91,"574138")
			for j in 11:
				box(px+rand_dir()*2.9,.55,pz+rand_dir(),.41,rng.randf_range(.23,1.12),.43,LEAF[j%3],.054)
			if top>5.8:
				for a in [3.3,4.5]:
					post(x+side*a,.02,door_z+s*.91,.107,1.12,"e2ad44")
					post(x+side*a,.83,door_z+s*.91,.116,.11,FRAME)
			elif depth>10.:
				for n in int((drive*.5-2.6)/2.68):
					box(x+side*(3.94+n*2.68),.022,door_z+s*1.82,1.64,.14,.25,"c8bdac",.034)
	if home:
		var fence_x:=x+w*.5+1.4
		var length:=d+4.
		reserve(fence_x,z,1.,length)
		for i in int(length/1.8):
			var at:=z-length*.5+i*1.8
			box(fence_x,0,at,.134,1.18,.134,"795340")
			for h in [.41,.92]:box(fence_x,h,at+.9,.085,.118,1.81,"ab7c52")
		hit(fence_x,0,z-length*.5+int(length/1.8)*.9,.15,1.1,int(length/1.8)*1.8)
		var post_z:=street_z-s*(8. if street_z==AVENUE else 6.)
		box(x+1.33,0,post_z,.116,1.03,.11,PINE)
		box(x+1.33,.97,post_z,.36,.31,.49,["884235",STEEL,GREEN][v%3],.026)
		box(x+1.54,1.12,post_z,.043,.24,.09,RED)
		for j in 9:
			var offset:=w*.41-j*.42
			var deep:=key=="HOUSE" and (v in [2,4,7] or (s<0 and v in [1,5,6]))
			box(x-offset,0,door_z+s*(2.77 if deep else .59),.51,rng.randf_range(.38,.76),.58,LEAF[j%3],.047)
	if v%4==0:furniture_lights.append(Vector3(x,2.49,z))
	if key=="AUTO":
		ivy(Vector3(x-w*.5+.4,5.6,door_z+.16),12)
		for i in 3:
			post(x+5,i*.224,door_z+1.54,.42,.213,BLACK)
			post(x+5,i*.224+.2,door_z+1.54,.24,.016,STEEL)

func block_plan() -> void:
	# Six residential faces, with gaps for the school, playground and clinic.
	var plots:=[-227,-206,-184,-162,-141,-109,-87,-65,-43,-28,4,26,48,67,99,120,141,163]
	for row in [[-176,-193],[-137,-119],[-100,-119],[-67,-49],[-31,-49],[72,92],[111,92],[145,164]]:
		for j in plots.size():
			var x:int=plots[j]
			if x==-28:continue
			if row[0] in [-176,-137] and x>=99:continue
			if row[0] in [-100,-67] and x>=-109 and x<=-43:continue
			if row[0] in [-31,72] and x>=4:continue
			if row[0] in [111,145] and x>=99:continue
			var v:=posmod(j*5+int(row[0]/3.),8)
			place_lot("HOUSE",x,row[0]+(v%3-1)*1.21,14.8+float(v%3)*.69,11.+v%2,row[1],v)
	for x in [-226,-204,-181,-158,-106,-83,-61,-39]:
		place_lot("HOUSE",x,2,15.,11.,21,posmod(x,8))
		place_lot("HOUSE",x,41,15.,11.,21,posmod(x+3,8))
	for item in [
		["AUTO",54,-2,19,15,21,2],["DINER",14,43,18,12,21,1],["CAFE",40,43,15,11,21,0],["POST",63,42,15,12,21,2],
		["RADIO",94,2,14,11,21,4],["CINEMA",118,-2,24,23,21,1],["PHARMA",143,1,17,15,21,0],["BANK",166,0,18,16,21,2],
		["MART",97,45,16,17,21,3],["PIES",164,43,15,12,21,1],
		["HOTEL",118,73,26,16,92,4],["DENTAL",149,73,16,11,92,0],["TOOLS",56,73,23,12,92,2],
		["POLICE",115,-156,25,21,-119,2],["CLINIC",148,-155,31,24,-119,0],["FIRE",127,-32,25,16,-49,1],
		["HALL",101,-31,17,14,-49,3],["OFFICE",157,-31,21,14,-49,5],
		["SCHOOL",-79,-91,48,27,-119,1],["HALL",-41,-90,19,24,-119,0],
		["CHAPEL",126,124,18,26,92,2],["RANGER",-365,215,15,11,236,4],
		["CABIN",-345,-239,15,11,-221,2],["CIDER",-181,-278,23,17,-304,3],["BARN",-223,-276,21,20,-304,1],
		["HOUSE",-93,-282,15,11,-304,6],["POWER",105,-278,17,12,-304,2],
		["MILL",374,-151,43,32,-113,1],["DEPOT",375,-202,32,17,-226,0],["BARN",375,-85,37,21,-113,3],
		["OFFICE",355,-3,19,13,21,0],["POWER",395,-12,23,18,21,5],["AUTO",356,46,19,14,21,0],
		["DEPOT",397,52,28,23,21,2],["FREIGHT",375,202,46,27,236,4],["MILL",377,165,37,19,132,3],
		["CIDER",363,105,22,15,132,0],["POST",398,110,18,14,132,1]]:
		place_lot(item[0],item[1],item[2],item[3],item[4],item[5],item[6])

func automobile(x:float,z:float,col:String) -> void:
	reserve(x,z,2.33,4.85)
	barrier(x,.28,z,1.94,.57,4.38,col)
	box(x,.827,z-.17,1.69,.67,2.48,"3f5053",.11)
	box(x,1.469,z-.17,1.77,.129,2.54,col,.041)
	for side in [-1,1]:
		box(x+side*.831,.806,z-.17,.075,.72,.14,col)
		for axle in [-1,1]:
			box(x+side*.829,.818,z-.17+axle*1.22,.108,.68,.106,col)
			var hub:=Vector3(x+side*.918,.376,z+1.39*axle)
			tube(hub-Vector3.RIGHT*.14,hub+Vector3.RIGHT*.14,.339,Color(BLACK))
			tube(hub-Vector3.RIGHT*.16,hub+Vector3.RIGHT*.16,.185,Color(STEEL))
			box(x+side*.68,.585,z+2.202*axle,.42,.172,.072,RED if axle<0 else IVORY)
		box(x,.355,z+2.206*side,1.92,.141,.14,STEEL)
		box(x,.56,z+2.211*side,.74,.19,.037,FRAME)

func utilities() -> void:
	start("StreetFurniture")
	for item in [[23.66,5.58,"a44f37"],[47.87,9.83,"62797a"],[19,34,"c2ae86"],[109.5,12.8,"98734c"],[154,-139,"d9d6c6"],[-76,-111,"877048"],[358,-129,"645e54"],[-356,228,"687355"]]:
		automobile(item[0],item[1],item[2])
	for x in range(-376,425,25):
		if absf(x-river(21))<32:continue
		var z:=15.5 if x%2 else 26.5
		if x==24:continue
		var s:=signf(21-z)
		post(x,0,z,.115,6.38,"52453b")
		hit(x,0,z,.23,6.4,.23)
		rod(Vector3(x,5.6,z),Vector3(x,6.36,z+1.56*s),.085,Color(STEEL))
		box(x,6.31,z+s*1.1,.124,.098,2.39,STEEL)
		box(x,6.17,z+2.21*s,.47,.173,.79,FRAME,.04)
		box(x,6.12,z+2.21*s,.39,.07,.64,GLOW if x%3==0 else TRIM)
		if x%3==0:fixed_lamps.append(Vector3(x,5.96,z+2.21*s))
	# Pocket park, play lot, arcaded square, cemetery.
	for p in [Vector2(-28,-21),Vector2(18,70),Vector2(131,47),Vector2(-67,-65)]:
		for side in [-1,1]:
			var x:float=p.x+side*5
			for j in 4:box(x,.458,p.y+j*.151,2.11,.071,.137,PINE)
			for j in 3:box(x,.669+j*.17,p.y-.087,2.11,.14,.074,WALNUT)
			for s in [-1,1]:box(x+s*.87,0,p.y+.17,.092,1.14,.47,FRAME)
			hit(x,0,p.y+.15,2.07,1.,.57)
		if p.x==131:
			box(p.x,.001,p.y,34,.017,27,"bfaa91")
			reserve(p.x,p.y,34,27)
			for j in 3:post(p.x,.03+j*.337,p.y,3.-1.26*j,.35,"918679")
			post(p.x,.69,p.y,.41,1.67,"857266")
			hit(p.x,0,p.y,5.9,.83,5.9)
		else:
			reserve(p.x,p.y-4,6,4)
			for side in [-1,1]:
				for s in [-1,1]:rod(Vector3(p.x+side*2,0,p.y-4+s),Vector3(p.x+side*2,2.8,p.y-4),.11,Color(RED))
				for s in [-1,1]:box(p.x+side+s*.317,.57,p.y-4,.026,2.23,.027,STEEL)
				box(p.x+side,.53,p.y-4,.74,.085,.37,FRAME)
			box(p.x,2.8,p.y-4,4.42,.12,.13,RED)
	for i in 28:
		barrier(146+(i%7)*3,0,113+floori(i/7.)*5,.95,.83,.27,"929086")
	reserve(155,121,25,21)
	# Sawmill stacks and sidings.
	for x in [351,401]:
		for j in 6:
			for i in 3:
				var p:=Vector3(x+(j%3)*.57,.31+i*.56,-48+floori(j/3.)*9)
				tube(p,p+Vector3.BACK*6,.293,Color(WALNUT))
				tube(p-Vector3.BACK*.02,p,.268,Color(LIP))
		for z in [-45,-36]:hit(x+.57,0,z,1.73,1.62,6)
	for i in 6:
		var x:=321+i*15
		barrier(x,.69,270,14,3.57,3.14,["86422f","41575a","766b54"][i%3])
		box(x,4.24,270,14.27,.146,3.29,"645c55")
		for j in 13:box(x-6+j,.78,270,.097,3.43,3.19,FRAME)
		for s in [-1,1]:box(x+s*4.9,.14,270,2.8,.59,2.55,BLACK)
	box(375,0,254,27,.026,26,"858079")
	reserve(375,254,28,27)
	for i in 9:
		box(363+i*3,.03,265.37,2.69,.026,.22,"d3ac51")
		if i in [1,3,7]:
			barrier(363+i*3,0,263.98,2.69,.36,1.34,PINE)
			for j in 2:carton(362.39+i*3+j*1.24,.38,263.98,1.1,j==0)
	for x in [362,388]:
		post(x,0,256,.14,5.17,STEEL)
		box(x,5.11,256,1.79,.13,.51,FRAME)
		box(x,5.01,256,1.54,.1,.42,IVORY)
	# Water tower and jetty.
	start("WaterTower")
	for s in [-1,1]:
		for t in [-1,1]:
			barrier(62+s*3.2,0,-279+t*3.2,.32,14,.32,STEEL)
			rod(Vector3(62+s*3.2,2,-279+t*3.2),Vector3(62-s*3.2,13,-279+t*3.2),.173,Color(STEEL))
	post(62,13,-279,4.58,6.75,"a5543b")
	post(62,15.11,-279,4.65,1.39,IVORY)
	post(62,19.75,-279,4.88,1.64,"6c7473",.66)
	reserve(62,-279,16,16)
	flush()
	occluders.append({"mesh":group.get_child(0),"bounds":AABB(Vector3(57,0,-284),Vector3(10,22,10))})
	start("Jetty")
	box(62,0,-279,9.4,.04,9.4,"958e80")
	var near:=river(307)-21
	for i in 42:box(near+i*.44,-.19,307,.427,.23,3.1,PINE)
	hit(near+9,-.19,307,18.48,.23,3.1)
	for i in range(0,42,6):
		for side in [-1,1]:post(near+i*.44,-1.51,307+side*1.43,.17,2.17,WALNUT)
	reserve(near+9,307,19,4)
	for j in 130:
		var x:=rng.randf_range(-103,155)
		var z:=rng.randf_range(14.5,27.4)
		block(Vector3(x,.084 if absf(z-21)>5. else .038,z),Vector3(.21,.009,.31),Color(["b7ae9c","97866b","c5bfab"][j%3]),Basis(UP,rng.randf()*PI))

func dress_streets() -> void:
	start("AfterEvacuation")
	# Empty emergency checkpoint with two bypasses on the clinic apron.
	start("TriageFly")
	for s in [-1,1]:
		var x:float=148+s*3.1
		for z in [-137.6,-141.9]:barrier(x,.021,z,.115,3.,.115,STEEL)
		for j in 4:
			block(Vector3(x+s*(j-3)*.88,3.07+(3-j)*.188,-139.75),Vector3(.96,.133,5.11),Color("d2c7a5"),Basis(Vector3.BACK,-s*.212))
		box(x,2.71,-139.75,.082,.38,5.11,"bb4539")
		box(148+s*1.61,2.86,-137.21,3.17,.31,.098,RED)
	flush()
	occluders.append({"mesh":group.get_child(0),"bounds":AABB(Vector3(144,0,-142.6),Vector3(8,3.88,5.7))})
	start("Triage")
	for x in [145.97,150.18]:
		barrier(x,.055,-139.82,1.1,.77,2.23,STEEL)
		box(x,.83,-139.82,1.17,.152,2.33,"7baca9",.06)
		box(x,.984,-140.61,.89,.105,.55,IVORY,.04)
	for x in [140.1,155.8]:
		for j in 3:carton(x+j*.83,.021,-142.13,.76,j==1)
	for center in [Vector2(374,-134),Vector2(375,219),Vector2(375,-73),Vector2(374,149)]:
		for s in [-1,1]:
			var x:float=center.x+s*11
			for k in 2:
				var z:float=center.y+k*3.31
				if center.y==149:z-=3
				barrier(x,.029,z,5.9,2.49,2.49,["8e4831","3b6565","435c78"][posmod(int(center.y)+k+s,3)])
				for j in 15:box(x-2.8+j*.4,.114,z,.072,2.36,2.55,FRAME)
				box(x,2.51,z,6,.128,2.57,STEEL)
	# Ropes, cleats, tackle and two tied bundles along the landing.
	var end:=river(307)-4.
	for x in [end-10.,end-5.,end-.6]:
		box(x,.04,308.08,.1,.148,.12,STEEL)
		box(x,.188,308.08,.33,.08,.124,STEEL)
		for j in 3:post(x-.37,.042+.072*j,308,.26,.068,"bd9963")
	carton(end,.042,306.18,.86,true)
	# Raised service islands, boarded kiosks and a broken line of barricades.
	for x in [66.,91.,139.,178.]:
		for j in 3:
			var a:float=x+j*1.94
			box(a,.022,23.44,1.79,.22,.56,"968678")
			barrier(a,.23,23.44,1.66,.58,.31,"bba68d")
			for n in 3:block(Vector3(a-.66+n*.53,.53,23.61),Vector3(.201,.581,.047),Color("bd5335"),Basis(Vector3.BACK,-.48))
	for x in [-208,-105,-39,39,93,154,351]:
		var z:=13.45
		box(x,0,z,.93,1.13,.74,"39554c",.076)
		box(x,1.11,z,1.02,.135,.78,FRAME,.028)
		carton(x+.91,.026,z,.66,true)
		for j in 12:
			box(x+rand_dir()*5,.064,z+rand_dir()*2,.215,.015,.16,"cdb997")
	for j in 29:
		var x:=rng.randf_range(-225,178)
		var z:=rng.randf_range(17,25)
		for i in 8:
			box(x+rand_dir()*3,.025+i*.0005,z+rand_dir()*1.6,rng.randf_range(.35,1.27),.009,rng.randf_range(.26,.73),"464951")
	for x in [-245,-127,-13,82,183,334]:
		for s in [-1,1]:
			var pole:=Vector3(x+s*5.1,0,21-s*6.3)
			post(pole.x,0,pole.z,.069,3.25,STEEL)
			box(pole.x,2.85,pole.z,1.68,.38,.119,JADE_GREEN)
			letters("MAIN",pole.x,2.91,pole.z+.081,.049,IVORY)
			box(pole.x,2.27,pole.z,.59,.56,.126,RED,.074)
			box(pole.x,2.49,pole.z,.44,.095,.159,IVORY)
	for j in 72:
		var x:=rng.randf_range(-389,422)
		var z:=21+rng.randf_range(4.02,4.79)*(-1 if j%2 else 1)
		if absf(x-river(z))<25:continue
		for i in 4:grass_patch(x+rand_dir(),z+rand_dir(),rng.randf_range(.39,.73),false)

func forest_cover() -> void:
	# Four hand-branched crowns, each mesh shared across the whole valley.
	for i in 4:oak(-49-i*7,10,1.,rng.randf()*TAU)
	for tree_data in groves:
		var p:Vector3=tree_data.p
		reserve(p.x,p.z,4,4)
	for p in [Vector3(-6,.95,3),Vector3(5.3,.81,-3),Vector3(30,1.1,-2),Vector3(38,.88,11),Vector3(-21,.94,9),Vector3(1,.87,11),Vector3(29,.66,11)]:
		plant(p.x,p.z,p.y)
	start("Holloway")
	for i in 14:
		for j in 6:
			var x:float=-204+i*6.
			var z:float=-252+j*7.
			plant(x,z,.49+rng.randf()*.14)
			for a in 4:
				box(x+rand_dir()*7,.023,z+rand_dir()*6,.14,.127,.14,"c35731")
	for x in [-181.7,-159.2]:
		for j in 3:carton(x+j*.95,.02,-247.8,.91,true)
	for stop in STOPS:reserve(stop[1],stop[2],2.,2.)
	for i in 13400:
		var x:=rng.randf_range(-609.,610.)
		var z:=rng.randf_range(-463.,469.)
		var outlying:=x< -252 or z< -200 or x>318 or z>169
		if x>323 and x<435 and z> -235 and z<264:outlying=false
		var cover:=.53+.26*cos(x*.053+sin(z*.026)*2.)+.21*sin(z*.065+x*.013)
		if not outlying and rng.randf()>.18:continue
		if rng.randf()>cover+.11:continue
		if not vacant(Vector2(x,z),3.5):continue
		if x> -209 and x< -120 and z>-256 and z< -209:continue
		plant(x,z,rng.randf_range(.64,1.42))
	for g in groves:
		for branch in [g.wood,g.leaves]:
			var mesh:MeshInstance3D=branch.get_child(0)
			mesh.material_override=mesh.material_override.duplicate()
	start("Wildflowers")
	for i in 1700:
		var x:=rng.randf_range(-260,189)
		var z:=rng.randf_range(-201,170)
		if vacant(Vector2(x,z)):grass_patch(x,z,rng.randf_range(.6,1.21),true)

func plant(x:float,z:float,k:float) -> void:
	var proto:=groves[rng.randi_range(0,3)]
	var basis:=Basis(UP,rng.randf()*TAU).scaled(Vector3.ONE*k)
	var p:=Vector3(x,rise(x,z),z)
	var at:=Transform3D(basis,p)*Transform3D(Basis.IDENTITY,-proto.p)
	var pieces:=[]
	for part in [proto.wood,proto.leaves]:
		var m:=MeshInstance3D.new()
		m.mesh=part.get_child(0).mesh
		m.material_override=part.get_child(0).material_override
		m.transform=at
		m.visibility_range_end=93
		world.add_child(m)
		pieces.append(m)
	var cell:=Vector2i(floori(x/24),floori(z/24))
	if not forest.has(cell):forest[cell]=[]
	forest[cell].append({"meshes":pieces,"point":p,"size":k})
	hit(x,p.y-.5,z,.94*k,5*k,.94*k)
	reserve(x,z,3.4*k,3.4*k)
	trees_count+=1

# Keep repeated floor plans instanced. Dress each address without duplicating the house mesh.
func address_details(w:float,d:float,v:int,id:int) -> void:
	var cx:=-3.26 if v%3 else -2.82
	var z:=-d+2.19
	facing(cx,z,v%2,table_setting.bind(id))
	var tone:String=["ae553d","607573","b78a50","56708d","997771","879b71"][id%6]
	var bz:=(-d+(-1.03 if v%2 else -1.36))*.5
	box(w-2.11,.627,bz,.417,.031,1.951,tone)
	for i in 3:box(w-2.274+.067*i,.658,bz,.023,.005,1.927,IVORY)
	match id%4:
		0:notes(.73,.902,d-1.99)
		1:pot(.72,.901,d-1.99,.6)
		2:volumes(.5,.902,d-.91,4)
		3:mug(.703,.904,d-.87,tone)

func table_setting(id:int) -> void:
	var state:=rng.state
	match id%5:
		0:notes(.47,.875,.04,2)
		1:volumes(.23,.873,-.22,4)
		2:carton(.47,.872,.01,.38,true)
		_:
			post(.47,.873,.081,.193,.025,IVORY)
			post(.47,.898,.081,.133,.021,"c4833e" if id%2 else "879752")
	rng.state=state

func home_interior() -> void:
	start("HoneyOak")
	for i in 29:
		for j in 7:
			var left:=maxf(-7.,-7.+j*2.-i%2)
			var right:=minf(5.,-5.+j*2.-i%2)
			if right>left:box((left+right)/2,-.025,-15.+(i+.5)*9./29.,right-left-.008,.031,.304,shade(Color("c18b59"),rng.randf_range(.89,1.08)),.009)
	woven(-3.81,-8.94,4.67,3.43,"ad6243")
	pantry(-6.218,-14.405)
	dining_set(-3.77,-12.43)
	facing(-3.77,-12.43,0,table_setting.bind(5))
	mug(-4.26,.872,-12.42)
	lounge(-4.07,-10.338,3)
	facing(-6.11,-8.691,1,lounge.bind(0.,0.,1))
	low_table(-4.07,-8.886)
	reading_light(-5.88,0,-10.55,1.865)
	facing(-3.828,-6.533,2,tv_unit.bind(0.,0.))
	facing(-6.439,-12.178,1,library_case.bind(0.,0.))
	pot(-6.353,0,-6.665,1.59)
	bedding(2.702,-13.51,2.064)
	woven(2.72,-11.47,2.79,.86,"799885")
	for x in [1.151,4.236]:
		dresser(x,-14.337,.783,.719,1,PINE)
		reading_light(x,.719,-14.337,.602)
	facing(3.42,-10.08,2,dresser.bind(0.,0.,2.25,1.96,3,PINE))
	divide_door(true,.516,-15.,-9.59,-11.31,1.33)
	divide_door(true,.516,-9.59,-6.,-7.67,1.29)
	divide(2.76,-9.59,4.49,.159)
	bathroom(2.21,-7.86)
	facing(4.34,-8.49,-1,dresser.bind(0.,0.,1.63,.84,2,"88a690"))
	box(4.35,.84,-8.49,.47,.23,.74,IVORY,.027)
	facing(4.36,-6.92,-1,cubbies.bind(0.,0.,2,"578177"))
	visit("lounge",-2.49,-8.53)
	visit("pantry",-1.45,-13.38)
	visit("bed",2.52,-11.39)
	divider=start("BedroomPartition")
	close_walls(2.79,"ebc99a")

# Reuse the Orchard checkout, fridges and labels. Stagger the first gondola to
# allow customers to reach the register without clipping through the shelf.
func products(x:float,z:float,n:int,levels:int) -> void:
	if x<15.:
		super.products(x+.62,-3.07 if z> -3. else -5.04,n,levels)
	else:super.products(x,z,n,levels)

func shop_inside() -> void:
	super.shop_inside()
	facing(23.19,-6.18,-1,soda.bind(0.,0.))
	hit(11.04,0,-7.21,.897,1.32,.74)
	hit(12.09,0,-7.347,.742,.61,.62)
	notes(13.47,1.132,-1.09)
	mug(11.49,1.132,-1.17,"b35d4a")
	for j in 4:
		box(22.36,.02+j*.096,-1.21,.66,.286,.487,"9e4234")
		box(22.36,.31+j*.096,-1.21,.69,.04,.508,FRAME)
	box(22.36,.639,-1.21,.575,.018,.398,"573832")
	hit(22.36,0,-1.21,.691,.65,.505)
	visit("checkout",13.17,-2.03)
	visit("stock",11.21,-5.49)
	visit("dairy",17.22,-6.06)
	visit("soda",22.03,-6.21)
	visit("groceries",20.66,-3.56)


func market_row() -> void:
	var first_group:=world.get_child_count()
	var solids:=world.get_node("Solids")
	var first_shape:=solids.get_child_count()
	var outside:=mat
	start("MarketRow")
	road(164,199,-13,6.6,true)
	road(164,199,92,6.6,true)
	road(-16.3,95.3,199,6.6,false)
	for j in Plan.SHOPS.size():
		place_lot(Plan.SHOPS[j],[1,21,51,71][j%4],182 if j<4 else 216,16,16,199,j)
	reserve(36,199,89,59)
	# Bypass the shops on foot. The two service lanes meet the central arcade.
	for s in [-1.,1.]:
		var back:float=199+s*27.48
		box(36,.002,back,87.92,.014,4.63,"968879")
		for x in [11.,61.]:
			box(x,.003,199+15.11*s,3.35,.014,19.89,"ae9980")
			for j in 14:
				box(x,.017,199+(5.67+1.43*j)*s,3.3,.004,.021,"7d7068")
			for k in [-1.,1.]:
				var bin_x:float=x+k*1.28
				barrier(bin_x,.09,199+s*(12+k*3.7),.79,1.09,1.48,"365758")
				box(bin_x,1.18,199+s*(12+k*3.7),.85,.086,1.54,FRAME,.042)
				for j in [-.46,.46]:post(bin_x,.01,199+s*(12+k*3.7)+j,.094,.091,BLACK)
		for x in [1.,21.,51.,71.]:
			for k in [-1.,1.]:
				var bx:float=x+k*5.35
				if k*s<0:
					for j in 2:freight_box(bx+j*.937,199+s*25.66,.89,1+j,j==0)
				else:
					barrier(bx,.045,199+s*25.71,1.92,.76,.94,STEEL)
					for j in 7:box(bx,.14+j*.083,199+s*26.19,1.78,.041,.042,FRAME)
			# Subtle concrete joints, queues of planters and a display beside each entry.
			var front:float=199+s*7.
			facing(x,front,2 if s>0 else 0,stoop.bind(int(x/10)+int(s)))
		for j in 2:
			var x:=36.+(j*2-1)*5.85
			for i in 3:
				var z:float=199+s*(7.+i*7.4)
				market_lamp(x,z,i!=2)
				if i!=2:fixed_lamps.append(Vector3(x,3.38,z))
		for side in [-1.,1.]:
			var edge:float=36+side*6.72
			box(edge,.003,199+15.81*s,.695,.028,25.03,"94765b")
			for j in 7:grass_patch(edge,199+(7.4+j*2.91)*s,.64,false)
		finish=FinishType.ARCADE
		for i in 8:
			var sx:=30.4+1.6*i
			box(sx,.005,199+15.85*s,1.587,.027,25.07,"bf9976" if i in [0,7] else "c9b194")
		finish=FinishType.PLAIN
		for i in 3:
			for k in [-1.,1.]:
				var x:float=36.+k*3.99
				var z:float=199+s*(10.52+5.91*i)
				if i==1 and k*s<0:
					facing(x,z,int(k),bench_row.bind(0.,0.,2.49,"764537"))
					continue
				market_stall(x,z,int(-k),posmod(i*5+int(k)+int(s*2),6))
		finish=FinishType.STONE
		for x in [33.73,38.27]:
			barrier(x,.03,199+5.24*s,.32,.91,.32,"987858")
			box(x,.93,199+5.24*s,.354,.072,.354,BRASS)
	finish=FinishType.PAINT
	for j in 7:box(36,.022,196.38+j*.87,3.57,.009,.48,"e3d8bf")
	for i in 25:
		var x:float=-9.+i*3.82
		if absf(x-36.)>4.:
			finish=FinishType.PAINT
			box(x,.021,199,2.25,.005,.136,"d7ab50")
			finish=FinishType.PLAIN
			for j in 4:
				block(Vector3(x+rand_dir()*7,.061,199+(-1 if i%2 else 1)*(3.23+rand_dir())),Vector3(.132,.011,.22),Color(["b0874b","bf753e","baaf98"][j%3]),Basis(UP,rand_dir()*6.))
	market_debris()
	# The arcade opens onto the wooded trail towards the railway approach.
	trail([Vector2(36,227),Vector2(36.6,231.4),Vector2(40,235),Vector2(46,239)])
	for x in [-13.,92.]:
		box(x+1.64,.021,170.1,2.79,.011,.21,IVORY)
		for j in 5:box(x,.021,179+j*3.5,.12,.01,1.86,"cec0a2")
	for x in [83.,86.]:
		for j in 11:grass_patch(x+rand_dir()*4.,174+j*1.7,rng.randf_range(.52,.89),j%3==0)
	for z in [175.,183.,191.]:reserve(84.5,z,4,4)

	# Use actual fixture footprints for contact and damp joints on both sides.
	flush()
	var center:=Vector2(36.,199.)
	var contact:=Contact.field(solids.get_children().slice(first_shape),center)
	for batch_node in world.get_children().slice(first_group):
		for mesh in batch_node.get_children():
			if not mesh is MeshInstance3D:continue
			var paint:ShaderMaterial=mesh.material_override
			market_materials.append(paint)
			paint.set_shader_parameter("contact",contact)
			paint.set_shader_parameter("contact_field",Vector3(center.x,center.y,Contact.DENSITY/Contact.SIDE))
			paint.set_shader_parameter("paving_origin",Vector2(29.6,center.y))
	mat=outside

func market_lamp(x:float,z:float,working:bool) -> void:
	finish=FinishType.METAL
	hit(x,0,z,.21,3.7,.21)
	box(x,.03,z,.38,.36,.38,FRAME,.04)
	box(x,.39,z,.23,.13,.23,STEEL)
	box(x,.52,z,.142,3.02,.142,"534237")
	for h in [.54,1.13,3.32]:box(x,h,z,.194,.063,.194,"886248")
	box(x,3.50,z,.51,.11,.51,FRAME,.03)
	box(x,3.61,z,.38,.46,.38,GLOW if working else "998469")
	for dx in [-.202,.202]:
		for dz in [-.202,.202]:box(x+dx,3.61,z+dz,.052,.46,.052,FRAME)
	box(x,4.07,z,.56,.105,.56,FRAME,.03)
	box(x,4.175,z,.36,.086,.36,"624737")
	finish=FinishType.PLAIN

func market_debris() -> void:
	var state:=rng.state
	# Independent decoration stream keeps roads, collision and trees deterministic.
	rng.seed=1779
	for s in [-1.,1.]:
		for i in 62:
			var px:=29.6+1.6*rng.randi_range(0,8)
			var pz:float=199.+s*rng.randf_range(4.1,21.)
			if absf(px-36.)<1.95 and absf(pz-199.)<12.:continue
			if i%4==0:
				px=rng.randf_range(23.,49.)
				pz=199.+s*rng.randf_range(3.52,3.73)
			grass_patch(px,pz,rng.randf_range(.24,.49),false)
		for pt in [Vector2(34.4,5.64),Vector2(36.95,4.29),Vector2(33.65,5.19),Vector2(35.11,6.06),Vector2(38.46,5.11),Vector2(30.39,6.87),Vector2(31.91,8.73)]:
			grass_patch(pt.x,199.+s*pt.y,.43,false)
		for i in 5:notes(rng.randf_range(30.,42.),.021,199.+s*rng.randf_range(5.3,19.))
		finish=FinishType.WOOD
		for pt in [Vector2(39.8,6.84),Vector2(32.18,5.79),Vector2(37.63,15.72)]:
			block(Vector3(pt.x,.019,199.+s*pt.y),Vector3(1.22,.051,.179),Color("835537"),Basis(UP,rand_dir()*2.))
		finish=FinishType.PLAIN
		for pos in [Vector2(31.21,8.05),Vector2(38.69,9.08),Vector2(30.57,13.98)]:
			freight_box(pos.x,199.+s*pos.y,.71,1)
	rng.state=state

func stoop(seed_id:int) -> void:
	var x:float=5.52 if seed_id%3==0 else -5.52
	finish=FinishType.STONE
	barrier(x,.029,.14,2.96,.476,1.01,"705546")
	for j in 9:box(x-1.32+j*.33,.067,.65,.319,.42,.062,"9e8062")
	for j in 12:
		var k:=float(j)
		box(x-1.37+k*.25,.023,.682,.16,.075+.17*absf(sin(k*7.)),.07,"675e2a")
	finish=FinishType.PLAIN
	box(x,.505,.14,3.06,.106,1.123,"beab8c",.034)
	box(x,.611,.14,2.82,.037,.91,"614339")
	for i in 15:
		var px:float=x-1.24+i*.178
		var dz:=rand_dir()*.72
		var h:=rng.randf_range(.27,.79)
		for n in 4:
			var angle:=i*1.36+n*2.
			var length:=h*(.64+.31*cos(angle))
			var col:=Color(["817c2c","69701a","485520","a9a444"][(n+i)%4])
			block(Vector3(px+.115*sin(i*12.+n),.639+length*.47,.14+dz+.235*cos(n*3.7+i)),Vector3(.068,length,.088),col,Basis(Vector3.BACK,sin(angle)*.44))
	if seed_id%2==0:
		for k in [-1.,1.]:
			facing(-x+.91*k,-.51,int(k),chair_at.bind(0.,0.,accent_for(seed_id)))
		post(-x,0,-.51,.091,.751,FRAME)
		post(-x,.751,-.51,.531,.085,PINE)
		hit(-x,0,-.51,.936,.831,.936)
		mug(-x,.836,-.51)
	else:
		facing(-x,-.85,2,bench_row.bind(0.,0.,2.55,"916140"))
		notes(-x+.56,.55,-.85)
	var sign_x:=2.48 if x<0 else -2.48
	for k in [-1.,1.]:
		block(Vector3(sign_x,.56,.46+k*.18),Vector3(.71,1.12,.098),Color(PINE),Basis(Vector3.RIGHT,-k*.31))
	box(sign_x,.971,.51,.59,.074,.105,"d6ad68")
	for j in 3:box(sign_x,.766-j*.154,.616+j*.048,.421-.062*j,.044,.042,IVORY)
	hit(sign_x,0,.46,.72,1.09,.72)

func accent_for(index:int) -> String:
	return Plan.ACCENTS[posmod(index,Plan.ACCENTS.size())]

func market_stall(x:float,z:float,turn:int,index:int) -> void:
	finish=FinishType.WOOD
	facing(x,z,turn,stall_frame)
	start("Canvas")
	finish=FinishType.CLOTH
	# Adjacent strips share their edge heights. Sag and damage follow the stall,
	# including the mirrored row, without deforming other geometry in the shader.
	var fabric:=accent_for(index)
	if index==0:fabric="66704a"
	for i in 9:
		var at:=z+(i-4)*.406
		var col:=fabric if i%2==0 else "e4cda6"
		for j in 8:
			if (i==3+index%3 and j==5) or (i==7 and j==7 and index%2==0):continue
			var d:float=-1.25+(j+.5)*.3125
			var lift:=.184*(d*d/1.5625-1.)
			var slope:=.368*d/1.5625-.18
			block(Vector3(x+turn*d,2.56+lift,at)-UP*.18*d,Vector3(.314*sqrt(1.+slope*slope),.052,.406),Color(col),Basis(Vector3.BACK,turn*atan(slope)))
		if i==7 and index%2==0:continue
		for j in 4:
			var hem:=.21+.111*sin(i*8.32+j)+(.28 if (j+i*3+index)%9==1 else 0.)
			box(x+turn*1.21,2.34-hem,at+(j-1.5)*.1015,.059,hem,.1015,col)
	flush()
	finish=FinishType.PLAIN
	occluders.append({"mesh":group.get_child(0),"bounds":AABB(Vector3(x-1.25,0,z-1.85),Vector3(2.5,2.87,3.7))})
	start("Produce")

func stall_frame() -> void:
	for s in [-1.,1.]:
		barrier(1.55*s,.03,-.93,.107,2.58,.107,WALNUT)
		barrier(1.55*s,.03,.9,.107,2.22,.107,WALNUT)
		# The ridge dips with the fabric so it cannot protrude through the canopy.
		rod(Vector3(1.55*s,2.57,-.93),Vector3(1.55*s,2.28,0),.06,Color(PINE))
		rod(Vector3(1.55*s,2.28,0),Vector3(1.55*s,2.21,.9),.06,Color(PINE))
	hit(0,.04,.42,3.,.86,1.04)
	box(0,.04,.42,3.,.15,1.04,"503521")
	box(0,.18,-.064,3.,.67,.089,WALNUT)
	for s in [-1.,1.]:
		box(1.46*s,.18,.42,.085,.71,1.04,PINE)
		box(0,.814,.42+.49*s,3.11,.082,.13,PINE)
	for j in 3:box(0,.18+.216*j,.91,2.95,.205,.06,"936443")
