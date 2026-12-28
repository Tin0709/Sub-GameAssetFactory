extends "res://scenes/dev/architecture/street_kit.gd"
const Market=preload("res://scenes/dev/architecture/creek/alder.gd")
var market:Market
const Station=preload("res://scenes/dev/architecture/creek/station.gd")
var station:Station
const Motel=preload("res://scenes/dev/architecture/creek/pine_hollow.gd")
const Home=preload("res://scenes/dev/architecture/creek/residential.gd")
var homes:Array[Home]=[]
var oak_walk:=false
func add_home(i:int)->void:
	var b:=Home.new()
	place([54.8,70.,87.][i],41.,180.)
	reserve(1.16 if i==0 else 0.,.62,18.23 if i==0 else 16.3,20.,2.62)
	if contacts:shade(0,0,11.,9.,1.95,.89)
	add_child(b)
	b.transform=frame
	b.build(i)
	homes.append(b)
	buildings+=1
	frame=Transform3D.IDENTITY

const TITLES:=["A    Mill Crossing","B    Chapel Row","C    Sycamore Fork","D    Alder Foods + Red Finch"]
# Each route has its own street viewpoint and a playable starting point.
const FOOT:=[Vector2(-31,-2.8),Vector2(-25,-4.7),Vector2(-12,-5),Vector2(-13.36,-8.12)]
const EXTRA:=[Vector2(30,3),Vector2(-62,1),Vector2(36,64),Vector2(-16,-24)]
const EYE:=[Vector2(5,19),Vector2(5,2.6),Vector2(-32,24),Vector2(4.,-5.)]
const LOOK:=[Vector2(-17,-9),Vector2(-63,0),Vector2(4,7),Vector2(-14.,-14.)]
const CENTER:=[Vector2(-12,-9),Vector2(-11,-2),Vector2(3,18),Vector2(-13,-19)]
const ORBIT:=[.78,.77,2.68,1.14]
const SIZE:=[73.,65.,89.,28.]
const HOMES:=["d6ba89","d6d0b7","9aaba3","ba8160","e2cfa9","9b5945"]
const SHINGLES:=["635047","4d5050","654339","88453c","484a52","645346"]

const REVIEW_CENTER=Vector3(-96.,0.,44.5)
var review_pad:=false
func build(index:int)->void:
	east_exit=has_fire_plot(index==3) and not Array(OS.get_cmdline_user_args()).any(func(a):return a in ["--cp06","--cp07","--cp08"])
	rural_exit=east_exit and "--cp09" not in OS.get_cmdline_user_args()
	start(427+mini(index,2),has_fire_plot(index==3),review_pad)
	match index:
		0:crossing()
		1:row()
		2:fork()
		3:fork(true)
	street_lights=index==3
	var forest_state:=rng.state
	if index==3 and not "--cp03" in OS.get_cmdline_user_args():
		# A staggered riparian strip, outside lots and bridge approaches.
		for point in [Vector3(45,7,50),Vector3(52,6,50.86),Vector3(62,8,51),Vector3(76,7,51.21),Vector3(83,5,52.86),Vector3(94,8,51.64),Vector3(73,9,72),Vector3(80,11,74),Vector3(86,7,75)]:
			tree(point.x,point.z,point.y)
	rng.state=forest_state
	if east_exit:
		preload("creek/holloway_site.gd").new().build(self)
		if rural_exit:
			country=preload("creek/countryside.gd").new()
			add_child(country)
			country.position=Vector3(218,0,0)
			country.build()
			var mercer=preload("creek/mercer.gd").new()
			add_child(mercer)
			mercer.position=country.transform*Vector3(country.v.MERCER.x,6.,country.v.MERCER.y)
			mercer.build(homes.size())
			homes.append(mercer)
			buildings+=1
		rng.state=forest_state
	if review_pad:
		frame=Transform3D.IDENTITY
		reserve(REVIEW_CENTER.x,REVIEW_CENTER.z,35.,30.,2.)
	woodland(review_pad)

# Keep woodland RNG stable outside the motel plot and sight triangle.
func tree(x:float,z:float,h:float,y:=0.,street:=true)->void:
	if (review_pad and Rect2(-119.,19.,53.,50.).has_point(Vector2(x,z))) or (homes.size()>8 and Rect2(-4.,30.,36.,22.).has_point(Vector2(x,z))) or (homes.size()>7 and Rect2(-59.7,29.,31.,20.).has_point(Vector2(x,z))) or (homes.size()>3 and Rect2(49.,-65.,55.,48.).has_point(Vector2(x,z))) or (homes.size()>4 and Rect2(-105.,-17.,39.,47.).has_point(Vector2(x,z))):
		rng.randf_range(.85,1.15)
		rng.randi()
		for j in (11 if street else 3):rng.randf_range(.48,.81)
		return
	super.tree(x,z,h,y,street)

func house(x,z,angle,k:int)->void:
	place(x,z,angle)
	driveway(3.,4.5,3.5)
	if k%3==0:
		box(-6.6,1.52,-1,4,3.1,6,HOMES[k%6])
		wall(-6.6,1.52,-1,4,3.1,6)
		gable(-6.6,-1,4,6,3.,1.5,SHINGLES[k%6],true)
		reserve(-6.6,-1,4,6)
	mass(x,z,10+k%3,9+k%4,6. if k%3==1 else 3.5,angle,"house",HOMES[k%6],SHINGLES[k%6],k%3)

func shops(x,z,angle,count:int)->void:
	var axis:=Vector2.from_angle(-deg_to_rad(angle))
	var base:=Vector2(x,z)
	for i in count:
		var p:=base+axis*(i-(count-1)*.5)*10.
		mass(p.x,p.y,9.95,14.,[7.6,4.7,8.3,7.,5.][i],angle,"shop",[BRICK,"c1976f","af6d4e","936155","d5ba8c"][i],[TEAL,RUST,"62473b","ba893f",TEAL][i],i%2)

func fuel(x,z,a)->void:
	mass(x,z,17,10,4.5,a,"gas","e4d9bd","355780")
	var p:=Vector2(x,z)+Vector2.DOWN.rotated(-deg_to_rad(a))*14.
	pumps(p.x,p.y,a)

func crossing()->void:
	# Two competing corners and an open forecourt; service loop behind the grocery.
	road(-115,16,3,16)
	road(3,16,15,16,8.5,"main",false)
	road(15,16,115,16)
	road(9,-116,9,116,7.5,"side")
	road(-77,16,-77,-53,6,"side")
	road(-77,-53,9,-53,5,"lane")
	road(9,-44,73,-44,6,"side")
	road(72,-44,72,16,6,"side")
	road(9,58,99,58,6,"side")
	road(-100,71,-50,65,6,"side")
	road(-50,65,9,65,6,"side")
	crossing_paint(2,16)
	crossing_paint(9,22,90.)
	lot(-30,-12,60,48)
	mass(-27,-18,38,23,5.7,0,"market","d2b581","9d3e31",1)
	parking(-26,6,13)
	parking(-54,-13,9,90.)
	lot(-4,5,9,17)
	lot(-22,-42,26,21)
	lot(35,-8,42,43)
	fuel(33,-15,0)
	parking(52,-8,6,90.)
	lot(37,-32,42,19)
	mass(37,-32,21,12,5.,180,"garage","c1b69e",TEAL)
	lot(-29,36,63,26)
	shops(-35,34,180,4)
	mass(-5,33,12,16,5,90,"shop",BRICK,"784b40")
	lot(33,36,36,27)
	mass(35,37,19,11,4.5,180,"diner","efd4a6",RUST)
	parking(20,36,5,90.)
	road(-60,46,9,46,4,"lane")
	house(-59,-67,0,4)
	house(-66,-18,90,5)
	tree(-58.,9.,8.)
	tree(2.,2.,6.)
	tree(18.,8.,8.)
	tree(-16.,27.,7.)
	tree(47.,26.,9.)
	tree(-45.,-40.,11.)
	tree(-51.,-38.,8.)
	tree(-60.,-9.,10.)
	tree(-63.,-4.,9.)
	tree(-63.,-31.,13.)
	tree(-41.,-46.,14.)
	tree(-35.,-47.,10.)
	tree(1.,-32.,13.)
	tree(0.,-38.,10.)
	tree(49.,6.,7.)
	mass(-62,-43,12,17,6.5,90,"chapel","d1bd98",SLATE)
	for i in 4:
		if i>0:house(-56+i*18,-68-i%2*5,0,i)
		house(-69+i*20,82-i%2*3,180,i+2)
		house(23+i*19,74+i%2*4,180,i+4)
	for i in 3:
		house(85,-32+18*i,-90,i+1)
		house(27+i*20,-63+i%2*4,0,i+3)
	house(-87,34,180,4)
	house(-68,38,180,3)
	house(70,34,180,4)
	poles([Vector2(-91,10.5),Vector2(-61,10.5),Vector2(-32,10.5),Vector2(4.4,10.5),Vector2(30,10.5),Vector2(61,10.5),Vector2(92,10.5)])
	poles([Vector2(3,-74),Vector2(3,-48),Vector2(3,-19),Vector2(4.4,10.5),Vector2(4.6,34),Vector2(4.6,60),Vector2(4.6,89)])

func row()->void:
	# A short enclosed shopping street terminating on the chapel. Offset side streets.
	road(-60,1,-20,1)
	road(-20,1,-10,1,8.5,"main",false)
	road(-10,1,18,1)
	road(18,1,28,1,8.5,"main",false)
	road(28,1,65,1)
	road(65,1,115,-11)
	road(-60,-76,-60,63,7.,"side")
	road(-60,62,-85,108,7.,"side")
	road(-15,1,-15,107,7.,"side")
	road(23,-108,23,1,7.,"side")
	road(-60,-29,23,-29,4.6,"lane")
	road(-60,28,-15,28,4.5,"lane")
	road(-15,46,105,46,6.,"side")
	road(-60,-63,87,-63,6.,"side")
	crossing_paint(-19,1)
	crossing_paint(17,1)
	lot(-19,-16,76,24)
	shops(-40,-14.,0,3)
	mass(-17,-14.,15.5,14.,7.6,0,"shop","a67958","b08249")
	road(-7,-29,-7,-4,3.6,"lane")
	mass(0,-14,10,14,4.8,0,"shop",BRICK,TEAL)
	mass(11,-15,11.8,15.5,6.95,0,"shop","d1b88b","773a2a")
	lot(-36,16,37,22)
	shops(-37,16.,180,3)
	mass(-76,1,13,21,6.,90,"chapel","ede1b9",SLATE)
	lot(-73,2,23,34)
	lot(-18,-45,70,34)
	mass(-31,-44,34,21,5.4,0,"market","d1af74",TEAL)
	tree(-54,-38,11)
	tree(-12,-32,9)
	tree(12,-30,10)
	tree(-54,12,9)
	tree(-19,17,7)
	tree(18,11,8)
	tree(-8,16,6)
	tree(33,-13,10)
	tree(-52,-29,9)
	tree(-42,-24,6)
	tree(13,38,10)
	tree(29,36,9)
	tree(33,33,10)
	parking(5,-40,7,90.)
	parking(-23,-58,11)
	lot(53,-29,53,48)
	fuel(48,-26,0)
	mass(53,-44,22,13,5.,0,"garage","b9af98",RUST)
	parking(71,-24,8,90.)
	lot(12,23,45,33)
	mass(6,16,18,10,4.3,180,"diner",TRIM,"ab392b")
	parking(24,19,6,90.)
	parking(6,34,9)
	for i in 4:
		house(-79,-21-i*17,90,i)
		house(-47+i*19,-81+i%2*4,0,i+2)
		house(44+i*16,16+i%2*3,180,i+4)
		house(6+i*21,65-i%2*4,180,i+1)
	for i in 3:
		house(-76,25+16*i,90,i+3)
		house(-34,42+21*i,90,i+1)
	house(54,-79,0,0)
	house(76,-80,0,1)
	poles([Vector2(-56,6.1),Vector2(-22,6.1),Vector2(10,6.1),Vector2(37,6.1),Vector2(65,6.1),Vector2(96,-1.5)])
	poles([Vector2(18,-90),Vector2(18,-58),Vector2(18,-24),Vector2(18,6)])

func create_firehouse():
	return preload("creek/firehouse.gd").new()

func has_fire_plot(upgrade:bool)->bool:
	var args:=OS.get_cmdline_user_args()
	return upgrade and not args.has("--cp05") and not args.has("--cp048b") and not args.has("--cp03") and not args.has("--meter-homes")

func brook_reserve()->void:
	# Low banks and two bridge decks. Massing proxy, no water simulation.
	for i in range(-120,120,4):
		if rural_exit and i>=100:continue
		var z:=62.+roundf(3*sin(i*.084))
		if review_pad and i< -80:z+=minf(10.,(-80.-i)*1.25)
		patch(i+2,z,4,15,"a19b75",-.095)
		patch(i+2,z,4,11,"497475",-.082)
		reserve(i+2,z,4,16,0.)
		if absf(i+2-37)>6 and absf(i+2+75)>6:wall(i+2,1,z,4,3,10.)
	for x in [-75,37]:
		for s in [-1,1]:
			box(x+4*s,.48,62,.4,1,23,PAVING)
			wall(x+4*s,.5,62,.4,1,23)

func north_streets()->void:
	road(-38,24,98,-58,7.5,"side")
	road(-46,-92,-46,24,6.5,"side")
	road(-46,-49,38,-49,5,"lane")
	road(38,-49,39,-22,5,"lane")
	road(60,-35,60,24,6,"side")

func market_delivery()->void:
	road(-46,-27.45,-10.2,-49.,5.5,"lane")
	lot(-39,-6,8,24)
	parking(-40,-6,7,90.)
	road(-38,-6,-25.3,-6,4.7,"lane")
	road(-40,1,-22,11,5,"lane")

func market_grove()->void:
	tree(-32,6,9)
	tree(14,-17,7)
	tree(-30,-1,6)
	tree(5,-39,6)
	tree(8,-38,5)
	tree(-29,-46,6)

func south_grove()->void:
	tree(31,13,8)
	tree(26,15,7)
	tree(-5,14,9)
	tree(5,11,8)
	tree(22,4,10)

func mill_pole_x()->float:
	return -27.

func market_line()->void:
	poles([Vector2(-40,20),Vector2(-14,5),Vector2(11,-10),Vector2(29,-21),Vector2(57,-38),Vector2(81,-52)])

func market_site()->void:
	place(-16,-24,31)

func ridge_house(i:int)->void:
	house([13,27,53][i],[-29,-38,-53][i],31,i+2)

func fork(upgrade:=false)->void:
	# Mill road bends up the valley. The old alignment follows the creek.
	road(-114,24,-41,24)
	road(-41,24,-25,24,8.5,"main",false)
	road(-25,24,116,24)
	north_streets()
	road(-75,24,-75,84,6,"side")
	road(37,24,37,104,7.,"side")
	road(-75,84,103,84,6,"side")
	road(-67,50,-7,50,3.7,"lane")
	road(-7,50,-7,24,3.7,"lane")
	crossing_paint(-23,24)
	crossing_paint(31,24)
	brook_reserve()
	if upgrade:
		market_site()
		reserve(0,4,43,45)
		shade(0,0,34,20,2.,1.)
		market=Market.new()
		add_child(market)
		market.transform=frame
		market.build()
		frame=Transform3D.IDENTITY
		buildings+=1
		market_delivery()
	else:
		lot(-13,-18,44,43,31.)
		mass(-14,-20,34,20,5.6,31,"market","ddc391",RUST)
		parking(-5,-5,8,31.)
	if upgrade:
		place(45.,-9.,0.)
		reserve(0,10.,23.,38.,.5)
		station=Station.new()
		add_child(station)
		station.transform=frame
		station.build()
		frame=Transform3D.IDENTITY
		buildings+=1
	else:
		lot(47,1,24,38)
		fuel(46,-7,0)
	lot(79,2,30,37)
	mass(79,-3,23,15,5.,0,"garage","c5b292",TEAL)
	var fire_plot:=has_fire_plot(upgrade)
	lot(-68,1,35,36)
	mass(-58.25 if fire_plot else -65,5,16.5 if fire_plot else 18,11,4.4,180,"diner",TRIM,RUST)
	parking(-58.5 if fire_plot else -63,15,5 if fire_plot else 7)
	lot(-37,41,60,24)
	if upgrade:
		if not fire_plot or "--cp06" in OS.get_cmdline_user_args():shops(-44,39,180,3)
		road(-27,50,-27,24,3.6,"lane")
		mass(-18,39,13.8,14.,7.2,180,"shop","c3956a",TEAL,1)
	else:shops(-34,39,180,5)
	parking(-63,42,5,90.)
	var parish:=fire_plot and not "--cp06" in OS.get_cmdline_user_args() and not "--cp07" in OS.get_cmdline_user_args()
	if not parish:mass(12,40,11,17,6.,196 if upgrade else 180,"chapel","dec798",SLATE)
	for i in 4:
		house(-31+i*19,-66-i%2*4,0,i)
		house(-60+i*22,96,180,i+4)
		house(-63-i%2*4,-28-17*i,90,i+3)
	for i in 3:
		if upgrade and "--meter-homes" in OS.get_cmdline_user_args():
			place([54.8,70.,87.][i],41.,180.)
			reserve(1.16 if i==0 else 0.,.62,18.23 if i==0 else 16.3,20.,2.62)
			frame=Transform3D.IDENTITY
		elif upgrade and not "--cp03" in OS.get_cmdline_user_args():add_home(i)
		else:house(53+17*i,41,180,i+1)
		if i>0 or not upgrade:ridge_house(i)
	if upgrade and homes.size()==3 and not "--cp048b" in OS.get_cmdline_user_args():
		place(81.,-23.4,180.)
		var prior_state:=rng.state
		var lodge:=Motel.new()
		add_child(lodge)
		lodge.transform=frame
		lodge.county_walk=oak_walk
		lodge.build(3)
		homes.append(lodge)
		buildings+=1
		frame=Transform3D.IDENTITY
		# Approach off the old highway. Leave the main road markings exposed.
		var old_bounds:=exclusions.size()
		road(60.,-34.,64.,-34.,5.1,"lane")
		exclusions.resize(old_bounds)
		var motel_corner:=Vector3(65.88,5.,-16.88) if oak_walk else Vector3(64,5,-19)
		for t in [motel_corner,Vector3(100,6,-26),Vector3(100,6,-37),Vector3(70,6,-16),Vector3(74,9,-16),Vector3(84,8,-16),Vector3(89,6,-16)]:
			super.tree(t.x,t.z,t.y)
		rng.state=prior_state
		if fire_plot:
			var dept=create_firehouse()
			add_child(dept)
			dept.position=Vector3(-84.7,0.,-1.5)
			dept.build(4)
			homes.append(dept)
			buildings+=1
			shade(-84.7,-1.5,21.45,14.25,1.6,.95)
			for t in [Vector3(-98,7,-12),Vector3(-98,6,2),Vector3(-90,9,-15),Vector3(-72,7,-14),Vector3(-80,5,-15)]:
				super.tree(t.x,t.z,t.y)
			rng.state=prior_state
		if fire_plot and not "--cp06" in OS.get_cmdline_user_args():
			var before_row:=rng.state
			for j in 3:
				var store=preload("creek/merchants.gd").new()
				add_child(store)
				store.position=Vector3(-34.-10.*j,0,39.)
				store.rotation.y=PI
				store.build(j+5)
				homes.append(store)
				buildings+=1
			shade(-44,39,29.9,13.9,1.07,.95)
			reserve(-44,39,30,17,1.)
			if parish:
				var church=preload("creek/church.gd").new()
				add_child(church)
				church.position=Vector3(14,.5,41)
				church.rotation.y=PI
				church.build(8)
				homes.append(church)
				buildings+=1
				shade(14,42,11.,15.,1.44,.86)
				reserve(10,42,37,24,1.)
				for t in [Vector3(1.01,8.5,32.79),Vector3(-2.,8.,38.),Vector3(32.48,7.,50.31),Vector3(26.,7.,54.65),Vector3(3.,8.,50.25),Vector3(32.,7.,31.7)]:
					super.tree(t.x,t.z,t.y)
			rng.state=before_row
	for p in [Vector2(-61,53),Vector2(-44,54),Vector2(-12,53),Vector2(-3,49),Vector2(21,52),Vector2(26,53),Vector2(-53,71),Vector2(-21,70),Vector2(16,74),Vector2(60,69),Vector2(64,70)]:
		tree(p.x,p.y,rng.randf_range(5,10))
	if upgrade:
		market_grove()
	else:
		tree(-29,-3,8)
		tree(4,-11,7)
	south_grove()
	var mill_line=[Vector2(-58,29.25),Vector2(mill_pole_x(),29.25),Vector2(4,29.25),Vector2(31,29.25),Vector2(63,29.25),Vector2(92,29.25)]
	if not review_pad:mill_line.push_front(Vector2(-87,29.25))
	poles(mill_line)
	if upgrade:
		market_line()
	else:poles([Vector2(-41,19),Vector2(-17,5),Vector2(6,-9),Vector2(29,-23),Vector2(57,-40),Vector2(81,-54)])
