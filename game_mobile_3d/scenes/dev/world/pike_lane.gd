extends RefCounted
## County tow contract, spring 1996. The returning driver can wash down
## the lift by the oil drain without blocking either through service bay.
const Paving=preload("main_paving.gd")
const Beds=preload("mill_beds.gd")
const PITCH=96.18
const FLOOR=-.065
const BED=-.089
const OXIDE="a64633"
const IRON="454b4b"
const STRAW="dcb264"

static func build(p):
	var saved=p.frame
	p.frame=Transform3D.IDENTITY
	var path=Paving.new()
	path.p=p
	service_lane(p,path)
	edge(p)
	preload("pike_keys.gd").build(p)
	p.place(89.757,-1.1875,90.)
	p.frame.origin.y=FLOOR
	preload("pike_air.gd").build(p)
	p.place(PITCH,-5.18,0.)
	p.frame.origin.y=FLOOR
	# The cast shadow follows time of day. These narrow contact bands
	# hold the wheel patches down even under overcast sky and at night.
	p.box(0,.004,.116,1.792,.007,5.182,"80796e")
	p.box(0,.009,.142,1.53,.007,4.674,"645f59")
	for side in [-.85536,.85536]:
		for axle in preload("pike_wrecker.gd").AXLES:
			p.box(side,.011,axle,.411,.009,.726,"635f58")
			p.box(side,.016,axle,.349,.008,.477,"474647")
	preload("pike_wrecker.gd").build(p)
	p.frame=saved

static func service_lane(p,path):
	# x94 is the cast edge of the original lot. Follow the tow track to
	# Mill, releasing a planting pocket beyond the wheel lift at the back.
	path.slab(94.,98.52,-10.26,-.84,"ada697",FLOOR)
	path.slab(94.,98.52,-.84,9.3,"989389",FLOOR)
	path.slab(94.,98.52,9.3,17.8,"aba595",FLOOR)
	path.slab(94.,97.36,-11.87,-10.26,"a39787",FLOOR)
	path.slab(94.,95.24,-13.48,-11.87,"a39787",FLOOR)
	p.reserve(96.25,3.27,4.52,29.1,.16)
	path.walk(93.86,98.52,17.80,19.18)
	path.cut(93.86,98.52,-1)
	path.walk(98.52,101.,17.8,19.18)
	path.channel(98.52,101.,-1)
	path.inlet(99.39,-1)
	for z in [-10.26,-7.06,-3.93,-.84,2.58,5.95,9.30,12.27,15.03]:
		p.box(96.255,-.058,z,4.5,.019,.036,"726e66")
	p.box(94.,-.057,3.75,.048,.02,28.02,"81796d")
	for x in [94.61,97.75]:
		p.box(x,-.045,-5.13,.117,.021,7.44,STRAW)
		p.box(x,-.044,-1.42,.48,.019,.127,STRAW)
		p.box(x,-.042,-8.81,.481,.021,.127,STRAW)
	# At the air stand leave only a painted outline. Cars pull away after
	# filling, the lane must remain open to the reclamation pad.
	for z in [-4.21,-3.63,.91,1.56]:
		p.box(90.67,-.045,z,.12,.024,.334,"e7d8ad")
	for z in [-4.37,1.69]:
		p.box(91.1,-.046,z,.81,.016,.094,"e7d8ad")
	# A shallow cross drain and two old marks from the rear duals.
	p.patch(96.13,-9.505,3.59,.61,"8d8373",-.045)
	p.box(PITCH,-.034,-9.49,2.944,.028,.274,"3e4040")
	for i in 15:p.box(PITCH+(i-7)*.196,-.017,-9.49,.117,.025,.268,"737575")
	for side in [-1.,1.]:
		var x=PITCH+side*.855
		for mark in [[-.42,.67,.177,"8b8579"],[.39,.58,.194,"827d73"],[1.48+side*.33,.918,.164,"898376"],
				[3.58+side*.262,.974,.147,"8c867c"],[4.33+side*.262,.37,.121,"918a80"]]:
			p.box(x+side*.036*mark[0],FLOOR+.0005,mark[0],mark[2],.008,mark[1],mark[3],side*.036)
		p.box(x,.018,-8.66,.818,.166,.254,"c9bca1")
		p.wall(x,.02,-8.66,.818,.17,.254)
		p.box(x,.108,-8.66,.195,.014,.185,STRAW)
	# Keep joints out of the entrance slab and the used oil containment.
	for x in [76.05,79.51,84.71,88.39,91.95]:
		p.box(x,-.057,-13.20,.03,.021,6.57,"8c8378")
	p.box(83.735,-.056,-12.86,20.49,.016,.032,"8a8378")
	for z in [-9.91,-6.63,-3.06,.38,3.91]:
		p.box(91.88,-.058,z,4.21,.021,.034,"827d73")

static func edge(p):
	# A low timber rail and interrupted hedgerow stop the yard short of
	# the garden parcel. Keep a clear sight triangle at the driveway.
	for i in 7:
		var z=-10.19+i*2.21
		p.box(98.63,.428,z,.172,1.099,.172,"77614a")
		p.box(98.63,.976,z,.175,.024,.176,"b79467")
		for y in [.33,.754]:
			if i<6:p.box(98.541,y,z+1.105,.098,.149,2.205,"997753")
			p.box(98.483,y,z,.027,.046,.047,IRON)
	p.wall(98.596,.433,-3.56,.228,1.082,13.42)
	if not p.street_canopy.is_valid() or "open_gardens" in OS.get_cmdline_user_args():return
	# Grade the mulch just over the turf. The bed narrows away from
	# each trunk and runs under the rail, like a worn mower edge.
	for band in [[-11.89,-11.06,1.28],[-11.06,-9.13,2.056],[-9.13,-7.22,1.39],
			[-7.22,-6.87,.74],[-4.12,-2.72,1.116],[-2.72,-1.72,1.79],
			[-1.72,-.67,1.13],[1.95,2.73,1.38],[2.73,3.71,2.057],[3.71,4.92,1.69]]:
		p.patch(98.56+band[2]*.5,(band[0]+band[1])*.5,band[2],band[1]-band[0],"866b4c",BED)
	Beds.tree(p,99.65,-10.29,7.42,.78,3,BED)
	Beds.tree(p,99.88,3.13,6.13,.79,4,BED)
	for row in [[99.61,-8.53,.89],[99.26,-7.62,.69],[99.54,-3.28,.71],[99.84,-2.36,1.04],[99.38,-1.18,.8],[99.67,4.42,.82]]:
		Beds.plant(p,row[0],row[1],Beds.SHRUB,row[2],row[1]*.57,BED)
	Beds.tuft(p,99.32,-11.49,.35,2,BED)
	Beds.tuft(p,99.12,2.37,1.3,-1,BED)
