extends "res://scenes/dev/art_direction_v3/tree.gd"

const WALNUT:="78442e"
const PINE:="b97846"
const LIP:="d99a62"
const SAGE:="818749"
const IVORY:="f4e1bc"
const BRASS:="d6a65f"
const GLOW:="ffdf68"
const FRAME:="473e3a"
var divider:Node3D

func four_feet(x,z,w,d,h,c,thick_leg:=.095) -> void:
	for i in [-1,1]:
		for j in [-1,1]:
			box(x+i*(w-thick_leg)*.5,0,z+j*(d-thick_leg)*.5,thick_leg,h,thick_leg,c,.018)

func lounge(x,z,seats:int) -> void:
	var w:float=seats*.72+.36
	four_feet(x,z,w-.18,.78,.16,WALNUT)
	box(x,.13,z,w,.21,.95,"596039",.055)
	for i in seats:
		var dx:float=x+.72*(i-(seats-1)*.5)
		box(dx,.31,z+.11,.71,.225,.74,"a3a55f",.069)
		block(Vector3(dx,.68,z-.37),Vector3(.716,.816,.255),Color(SAGE),Basis(Vector3.RIGHT,-.095),.072)
	for side in [-1,1]:
		box(x+side*(w*.5-.095),.21,z,.195,.575,.97,SAGE,.058)
		if seats>1 or side==1:
			block(Vector3(x+side*(w*.5-.47),.768,z-.034),Vector3(.43,.43,.19),Color(IVORY),Basis(Vector3.BACK,-.28*side)*Basis(Vector3.RIGHT,-.29),.058)
	hit(x,0,z,w,1.,.96)

func low_table(x,z) -> void:
	four_feet(x,z,1.37,.71,.44,PINE)
	box(x,.115,z,1.31,.066,.64,WALNUT,.015)
	box(x,.424,z,1.48,.105,.78,PINE,.03)
	for i in 3:
		block(Vector3(x-.32,.557+i*.049,z),Vector3(.36,.044,.24),Color(["446656",IVORY,"b45737"][i]),Basis(UP,.11*i))
	box(x+.26,.53,z+.12,.115,.158,.115,IVORY,.018)
	box(x+.26,.69,z+.12,.084,.007,.083,"512f25")
	hit(x,0,z,1.48,.53,.78)

func dresser(x,z,w,h,n,c) -> void:
	four_feet(x,z,w-.095,.52,.16,FRAME)
	box(x,.105,z,w-.04,h-.18,.576,WALNUT)
	box(x,h-.085,z,w+.03,.085,.68,PINE,.021)
	var unit:float=(w-.092)/n
	for i in n:
		var dx:float=x+(i-(n-1)*.5)*unit
		box(dx,.15,z+.295,unit-.025,h-.277,.065,c,.017)
		box(dx,.61*h,z+.36,minf(.21,unit*.51),.058,.07,"ddbc85",.014)
	hit(x,0,z,w,h,.63)

func reading_light(x,y,z,h) -> void:
	box(x,y,z,.29,.048,.29,WALNUT,.017)
	box(x,y+.04,z,.076,h-.29,.076,PINE,.02)
	box(x,y+h-.314,z,.39,.31,.38,GLOW,.042)
	box(x,y+h-.313,z,.402,.034,.395,BRASS,.012)

func bedding(x,z,w:float) -> void:
	four_feet(x,z,w-.08,2.25,.26,WALNUT)
	box(x,.19,z,w,.205,2.37,PINE,.024)
	box(x,.389,z,w-.05,.185,2.29,IVORY,.043)
	box(x,0,z-1.15,w+.05,1.015,.131,WALNUT,.03)
	for i in [-1,1]:
		box(x+i*w*.47,0,z-1.15,.14,1.1,.163,PINE,.025)
		box(x+i*w*.225,.564,z-.784,w*.402,.132,.475,"fff1d8",.06)
	box(x,.34,z+.306,w+.038,.28,1.84,"597ba1",.049)
	box(x,.327,z+.953,w+.052,.298,.115,"b5c5c7",.017)
	box(x,.611,z-.482,w+.05,.06,.255,"8dabbf",.025)
	hit(x,0,z,w+.07,.66,2.44)

func pantry(x,z) -> void:
	box(x,0,z,.977,2.08,.793,"978874",.052)
	for j in 2:
		var y:float=[.1,1.405][j]
		box(x,y,z+.394,.96,[1.28,.66][j],.155,IVORY,.048)
		box(x-.364,y+.21+j*.012,z+.51,.064,.34,.11,FRAME,.017)
	hit(x,0,z,.98,2.08,.94)
	var mid:float=x+2.42
	dresser(mid,z,3.7,1.02,5,"899359")
	box(mid,1.015,z+.02,3.74,.077,.809,"e6d7c4",.018)
	box(mid,1.093,z+.04,.949,.021,.537,"a4a495",.017)
	box(mid,1.115,z+.04,.78,.014,.421,"57636a")
	box(mid,1.1,z-.236,.066,.345,.067,STEEL)
	box(mid,1.42,z-.13,.066,.062,.27,"c0c7bc")
	pot(mid-1.32,1.09,z,.67)
	for j in 3:
		box(mid+1.05+j*.24,1.09,z,.21,.219+j*.07,.21,["9c5435","ddab51","59755e"][j],.016)
		box(mid+1.05+j*.24,1.31+j*.07,z,.22,.045,.22,WALNUT)
		box(mid+(j-1)*1.23,1.88,z-.15,1.21,.729,.455,PINE,.026)
		box(mid+(j-1)*1.23,1.933,z+.085,1.088,.621,.028,LIP,.01)
		box(mid+(j-1)*1.23,2.01,z+.124,.232,.048,.074,FRAME)
	var unit:float=x+4.857
	barrier(unit,0,z,1.066,1.07,.775,IVORY)
	for i in [-1,1]:
		for j in [-1,1]:
			box(unit+i*.251,1.07,z+j*.175,.33,.036,.277,FRAME)
			post(unit+i*.251,1.105,z+j*.175,.087,.027,BLACK)
	box(unit,.202,z+.39,.814,.511,.04,FRAME,.02)
	box(unit,.66,z+.44,.861,.073,.096,STEEL)
	for j in 4:box(unit-.33+j*.22,.824,z+.433,.095,.11,.09,FRAME,.015)
	box(unit,1.997,z,1.21,.183,.814,STEEL,.025)
	box(unit,2.18,z-.115,.693,.77,.46,"9a9b94")

func dining_set(x,z) -> void:
	four_feet(x,z,1.46,.796,.788,WALNUT)
	barrier(x,.78,z,1.58,.092,.915,PINE)
	pot(x,.875,z,.48)
	for side in [-1,1]:
		var dx:float=x+side*1.013
		four_feet(dx,z,.483,.515,.495,PINE,.065)
		box(dx,.473,z,.548,.066,.567,LIP,.018)
		for i in [-1,0,1]:box(dx+.22*side,.5,z+.212*i,.079,.613,.069,PINE)
		box(dx+.22*side,1.042,z,.099,.114,.565,PINE,.02)
		hit(dx,0,z,.49,1.09,.519)

func library_case(x,z) -> void:
	for side in [-1,1]:box(x+.691*side,0,z,.103,2.168,.47,WALNUT)
	box(x,.082,z-.201,1.33,2.022,.079,"573934")
	for j in 5:box(x,.053+j*.512,z,1.415,.08,.474,PINE,.017)
	for j in 4:
		volumes(x-.576,.135+j*.512,z+.032,[5,8,3,6][j])
		if j%2==0:pot(x+.394,.135+j*.512,z,.431)
	hit(x,0,z,1.45,2.2,.476)

func tv_unit(x,z) -> void:
	dresser(x,z,1.9,.626,3,PINE)
	box(x,.63,z,1.17,.788,.511,FRAME,.037)
	box(x-.093,.715,z+.271,.854,.594,.048,"1f242e",.027)
	box(x-.099,.765,z+.303,.77,.493,.027,"445158",.021)
	for j in 3:box(x+.439,.768+j*.192,z+.278,.099,.093,.055,STEEL)
	for side in [-1,1]:rod(Vector3(x,1.4,z),Vector3(x+.288*side,1.704,z),.038,Color(FRAME))

# Rotate a furnishing and its solid together about the footprint centre.
func furnish(anchor:Vector3,yaw:float,draw:Callable) -> void:
	var solids:=world.get_node("Solids")
	var first:=solids.get_child_count()
	var node:=start("Furniture")
	draw.call()
	flush()
	node.transform=Transform3D(Basis(UP,yaw),anchor)
	for i in range(first,solids.get_child_count()):
		var part:CollisionShape3D=solids.get_child(i)
		part.transform=node.transform*part.transform
	start("Interior")

func home_interior() -> void:
	start("HoneyOak")
	for i in 29:
		for j in 7:
			var left:float=maxf(-7.,-7.+j*2.-i%2)
			var right:float=minf(5.,-5.+j*2.-i%2)
			if right>left:box((left+right)/2,-.025,-15.+(i+.5)*9./29.,right-left-.008,.031,.304,shade(Color("c18b59"),rng.randf_range(.89,1.08)),.009)
	box(-3.7,.007,-8.969,4.81,.012,3.48,"8e4735")
	box(-3.7,.019,-8.969,4.66,.006,3.33,"e3b977")
	box(-3.7,.025,-8.969,4.489,.006,3.164,"ad6243")
	for i in 9:box(-5.514+.454*i,.031,-7.58,.24,.004,.074,"dd9c70")
	pantry(-6.218,-14.405)
	dining_set(-3.77,-12.43)
	lounge(-4.07,-10.338,3)
	furnish(Vector3(-6.11,0,-8.691),1.27,lounge.bind(0.,0.,1))
	low_table(-4.07,-8.886)
	reading_light(-5.88,0,-10.55,1.865)
	furnish(Vector3(-3.828,0,-6.533),PI,tv_unit.bind(0.,0.))
	furnish(Vector3(-6.439,0,-12.178),PI*.5,library_case.bind(0.,0.))
	pot(-6.353,0,-6.665,1.59)
	bedding(2.702,-13.51,2.064)
	box(2.702,.009,-11.523,2.794,.028,.865,"799885",.013)
	for x in [1.151,4.236]:
		dresser(x,-14.337,.783,.719,1,PINE)
		reading_light(x,.719,-14.337,.602)
	furnish(Vector3(.99,0,-9.104),PI*.5,dresser.bind(0.,0.,1.898,2.08,3,PINE))
	furnish(Vector3(4.395,0,-9.429),-PI*.5,dresser.bind(0.,0.,1.464,.942,2,PINE))
	pot(4.39,.945,-9.776,.81)
	furnish(Vector3(4.468,0,-7.582),-PI*.5,library_case.bind(0.,0.))
	pot(1.329,0,-6.738,1.73)
	for z in [-13.6,-8.154]:
		box(.516,0,z,.188,.394,2.8 if z< -10. else 4.31,"ebc99a")
		box(.516,.394,z,.201,.034,2.81 if z< -10. else 4.31,WALNUT)
	divider=start("BedroomPartition")
	for z in [-13.6,-8.154]:
		barrier(.516,.42,z,.16,2.562,2.8 if z< -10. else 4.31,"ebc99a")
	barrier(.516,2.475,-11.25,.17,.513,1.91,PINE)
