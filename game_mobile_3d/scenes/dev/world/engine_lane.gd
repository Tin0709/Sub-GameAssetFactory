extends RefCounted
## West of County 6. The fire apron rises to -7.5 mm, Sheriff front
## door to +12 mm. All walking surfaces share the flat Mill collider.
const Cars=preload("mill_cars.gd")
const Beds=preload("mill_beds.gd")
const MARK="e8ddbc"
const EDGE="cac3af"
var path=preload("main_paving.gd").new()
var p

func build(plan):
	p=plan
	path.p=p
	var before=p.frame
	p.frame=Transform3D.IDENTITY
	connect_walk()
	squad_bay()
	crew()
	wash()
	yard()
	if "bare_june" not in OS.get_cmdline_user_args():preload("june_yard.gd").new().build(p)
	p.frame=before

func connect_walk():
	# Splay the back walk to both doors and keep the old maples.
	path.walk(-100.04,-98.56,-11.28,17.8,true)
	path.walk(-105.48,-100.04,-11.28,-9.72)
	path.walk(-105.48,-103.90,-9.72,-8.011,true)
	path.walk(-98.56,-95.52,-11.28,-9.72)
	path.walk(-101.33,-100.04,7.01,8.54)
	path.walk(-101.33,-95.72,17.8,19.18)
	path.channel(-101.33,-98.56,-1)
	path.cut(-98.56,-95.72,-1)
	path.inlet(-100.74,-1)
	# The front walk crosses two working garage doors. Align with
	# existing south door and the side lane crossing across the block.
	for z in [17.865,19.115]:
		p.box(-89.13,.002,z,13.17,.018,.13,MARK)
	for s in [-1.,1.]:
		p.box(-89.13+6.427*s,.004,11.67,.118,.021,12.11,"dbab4e")
	for i in 7:
		p.box(-108.76+i*.834,-.009,18.49,.336,.018,1.326,MARK)

func squad_bay():
	# Unit 17 has a separate slot south of the maple. Both public
	# spaces in front of intake still take a passenger car.
	path.slab(-98.56,-95.72,8.85,17.80,"696867",-.016)
	for x in [-98.444,-95.837]:
		p.box(x,-.004,11.717,.094,.014,5.636,MARK)
	p.box(-97.14,.056,9.379,1.748,.144,.219,EDGE)
	p.wall(-97.14,.056,9.379,1.748,.144,.219)
	p.shade(-97.14,9.379,1.746,.221,.14,.8)
	var street=p.sectors
	p.sectors={}
	p.place(-97.14,11.64,0.)
	p.frame.origin.y=-.016
	preload("county_cruiser.gd").build(p)
	Cars.finish_row(p,street,Vector3i(-4,8,0))
	p.sectors=street
	p.frame=Transform3D.IDENTITY

func crew():
	var street=p.sectors
	p.sectors={}
	p.place(-72.41,-1.89,0.)
	p.frame.origin.y=-.013
	preload("mill_pickup.gd").pickup(p,"99342d")
	Cars.finish_row(p,street,Vector3i(-3,8,-1))
	p.sectors=street
	p.frame=Transform3D.IDENTITY

func yard():
	if "open_gardens" in OS.get_cmdline_user_args():return
	# Continue the grass to the back of the two wells, varying the
	# depth to leave the lane clear. Coped noses protect the tree roots.
	for site in [[-80.,-13.78,2.64],[-72.,-12.91,2.22]]:
		var x=site[0]
		var lip=site[1]
		var span=site[2]
		var depth=lip+17.
		p.patch(x,lip-depth*.5,span,depth,"76884d",.009)
		p.box(x,.049,lip,span+.19,.174,.125,EDGE)
		for side in [-1.,1.]:
			p.box(x+side*span*.5,.049,lip-depth*.5-.061,.122,.174,depth,EDGE)
			Beds.plant(p,x+side*.48,lip-.576,-2,.74+.07*side,lip+side,.01)
			Beds.tuft(p,x+.74*side,lip-.33,side*x,1,.01)
	Beds.mulch(p,-97.05,-2.78,1.28,3.98)
	for j in 5:
		Beds.plant(p,-97.09+.123*sin(2*j),-4.31+j*.772,-2,.66+.21*cos(j),.72*j)
		Beds.tuft(p,-97.48,-4.27+j*.713,.81*j,0 if j%2 else 1)
	for pt in [Vector2(-80,-15),Vector2(-72,-14),Vector2(-98,2)]:
		Beds.mulch(p,pt.x,pt.y,1.94 if pt.x>-90. else 1.06,1.68)
		for side in [-1,1]:
			var pad=.67 if pt.x>-90. else .30
			Beds.plant(p,pt.x+side*pad,pt.y+.43*side,-2,.63,pt.y)
			Beds.tuft(p,pt.x-side*pad,pt.y+.43*side,pt.x+side,1 if side==1 else -1)

func wash():
	# The hydrant at the front stays clear. This is the low pressure
	# rinse outlet behind the spare bay, beside its draining rack.
	path.slab(-88.79,-83.79,-10.11,-8.722,"ad9f8a",-.004)
	p.place(-86.8,-9.49,180)
	p.frame.origin.y=-.004
	preload("hose_rack.gd").build(p)
	p.place(-84.33,-9.32,180)
	p.box(0,.514,-.4,.101,1.06,.103,"474e50")
	p.box(0,.98,-.275,.111,.121,.323,"be8c42")
	p.box(0,.927,-.124,.126,.179,.129,"a47732")
	p.box(0,.829,-.124,.113,.049,.113,"6b5334")
	p.box(0,1.082,-.207,.056,.101,.061,"493c2e")
	p.box(0,1.152,-.207,.245,.061,.073,"bb3b27")
	for y in [.204,.716]:p.box(0,y,-.522,.233,.059,.284,"6d7575")
	p.box(0,.004,-.114,.834,.022,.367,"363338")
	for i in 7:p.box((i-3)*.111,.018,-.114,.047,.017,.317,"666660")
	p.frame=Transform3D.IDENTITY
