extends RefCounted
## School route 6 · bus, staff lot and traces of the September fair.
## Local coordinates match the Park Street gate, not the world axes.
const Cars=preload("mill_cars.gd")
const Stock=preload("street_stock.gd")
const BAY=-16.100
const PITCH=2.617

static func mark(p,start,slot):
	for i in range(start,p.solid.get_child_count()):
		p.solid.get_child(i).set_meta("school_slot",slot)

static func build(county):
	var p=county.p
	var home=p.frame
	var street=p.sectors
	p.sectors={}
	var start=p.solid.get_child_count()
	p.frame=home.translated_local(Vector3(20.68,.008,7.72))
	preload("hawks_bus.gd").build(p)
	mark(p,start,-1)
	for s in [-1,1]:
		var badge=county.road_label("SYCAMORE FORK",Vector3(s*1.16,1.229,-1.55),.0069)
		badge.rotate_object_local(Vector3.UP,s*PI*.5)
		badge.modulate=Color("271e1d")
		badge.visibility_range_end=28.
	Cars.finish_row(p,street,Vector3i(1,12,3))
	for j in [1,3]:
		start=p.solid.get_child_count()
		p.frame=home.translated_local(Vector3(BAY-PITCH*j,.011,-3.094)).rotated_local(Vector3.UP,PI-.018 if j==1 else .027)
		Cars.wagon(p,"754039" if j==1 else "386064",j==3)
		mark(p,start,j)
	Cars.finish_row(p,street,Vector3i(3,12,3))
	p.sectors=street
	p.frame=home
	signage(county)
	bench(p)

static func signage(county):
	var p=county.p
	# A stencilled route number on the lintel at the boarding end.
	p.box(16.8,2.32,8.654,.09,.461,1.359,"203e47")
	p.box(16.857,2.32,8.654,.035,.389,1.263,"e2b03d")
	var route=county.road_label("BUS  06",Vector3(16.883,2.32,8.654),.0066)
	route.rotate_object_local(Vector3.UP,PI*.5)
	route.modulate=Color("292938")
	for z in [8.164,9.123]:p.box(16.755,2.53,z,.072,.271,.067,"333638")
	# A second pedestrian approach from Farm Lane, behind the wheel stops.
	p.patch(-20.309,-7.037,15.774,1.286,"c0b193",.017)
	p.patch(-13.121,2.443,1.398,17.674,"c0b193",.017)
	for j in 5:p.patch(-14.9-PITCH*j,-7.037,.044,1.274,"8c816b",.022)
	p.box(-26.817,1.02,-6.29,.081,2.086,.088,"737572")
	p.box(-26.817,1.898,-6.219,1.235,.664,.087,"d3ceb3")
	p.box(-26.817,1.898,-6.156,1.144,.576,.042,"375053")
	county.road_label("STAFF\nONLY",Vector3(-26.817,1.898,-6.116),.0048)
	for i in 4:
		p.box(-15.128,.032,7.474+i*1.346,1.861,.012,.037,"a28d72")
	for i in 6:
		p.box(17.932,.03,6.432+i*1.185,1.463,.009,.037,"978669")
	# Keep the throat of each drive clear and the curb ramp legible.
	p.box(21.339,.026,18.296,3.69,.011,.305,"ded4b4")
	for i in 6:
		p.box(22.994,.019,6.39+1.51*i,.684,.012,.132,"d7b65a",-.852)
	p.box(22.632,.02,10.143,.105,.011,9.29,"e5c372")
	# Flush drain near the stop line, out of the tyre tracks.
	p.box(23.423,.021,16.887,.533,.019,.863,"504e48")
	for j in 6:p.box(23.423,.035,16.563+j*.128,.428,.013,.071,"2f3334")

static func bench(p):
	# Painted tin lunch pail with rolled lid and folding bail on the waiting seat.
	Stock.fresh(p,"FairDay",31.,func():
		p.box(15.412,.649,7.781,.16,.181,.269,"b0342b")
		p.box(15.414,.683,7.781,.172,.078,.278,"deb968")
		p.box(15.411,.747,7.781,.18,.035,.292,"823321")
		for s in [-1,1]:p.box(15.412,.788,7.781+.06*s,.026,.061,.019,"383232")
		p.box(15.412,.815,7.781,.032,.024,.132,"483a36")
		p.box(15.391,.689,7.491,.089,.263,.09,"376376")
		p.box(15.391,.825,7.491,.095,.054,.095,"eee4ce"))
	Stock.season(p,"ParkLostAndFound",36.,func():
		p.box(15.412,.58,7.781,.272,.043,.323,"6a563b")
		p.box(15.412,.607,7.781,.237,.014,.291,"c3b08a")
		for i in 4:
			p.box(15.47+.527*i,.035,8.484+.284*sin(i*4.),.227,.01,.291,"dfcda7",.53*i)
		p.box(15.83,.103,7.11,.269,.15,.194,"a0402d",.31)
		p.box(15.942,.05,7.341,.186,.035,.272,"833525",.62),true)
