extends RefCounted
## Mill east of the market. The western walkway follows the back of
## Town Hall and shares its delivery paving on the way to Oak Street.
const Cars=preload("mill_cars.gd")
const Beds=preload("mill_beds.gd")
const Paving=preload("main_paving.gd")
const BAYS=[
	[66.72,14.20,180.,-.065,"b6bdaf",2],
	[74.46,14.16,0.,-.065,"883c32",0],
	[39.24,.04,180.,-.018,"b99d75",0],
	[49.28,8.25,180.,.014,"3b697a",1],
	[45.25,-33.25,-90.,.002,"627a54",1],
	[45.25,-38.59,90.,.002,"983d2a",0]
]

static func build(p):
	var saved=p.frame
	p.frame=Transform3D.IDENTITY
	preload("east_walk.gd").build(p)
	postal(p)
	if p.oak_walk:preload("oak_link.gd").build(p)
	if "bare_pine" not in OS.get_cmdline_user_args() and p.get_node_or_null("Pine Hollow"):
		preload("pine_court.gd").build(p)
	pike(p)
	if "bare_tow" not in OS.get_cmdline_user_args():
		preload("pike_lane.gd").build(p)
	p.place(73.,-11.65,180.)
	p.frame.origin.y=-.065
	preload("pike_reclaim.gd").build(p)
	p.place(32.98,-23.84,0.)
	p.frame.origin.y=.003
	preload("carrier.gd").build(p)
	p.place(34.63,-26.95,5.)
	p.frame.origin.y=.003
	preload("post_cart.gd").build(p)
	p.place(70.01,5.31,3.)
	p.frame.origin.y=.011
	preload("pike_rack.gd").build(p)
	var street=p.sectors
	p.sectors={}
	for i in BAYS.size():
		var bay=BAYS[i]
		p.place(bay[0],bay[1],bay[2])
		p.frame.origin.y=bay[3]
		if i in [2,3]:
			# Finch uses a separate shader, keep the short contact entirely
			# between the axles and add only a narrow pad under each tyre.
			p.box(0,.004,0,1.49,.008,2.85,"817c70")
			p.box(0,.011,0,1.23,.008,2.51,"635f53")
			for x in [-.77,.77]:
				for z in [-1.361,1.361]:p.box(x,.004,z,.262,.008,.52,"574f45")
		if bay[5]==2:preload("mill_pickup.gd").pickup(p,bay[4])
		else:Cars.wagon(p,bay[4],bay[5]==1)
		if i%2==1:Cars.finish_row(p,street,Vector3i(2-i/4,2,0 if i==1 else 1 if i==3 else -2))
	p.sectors=street
	p.frame=saved

static func postal(p):
	var path=Paving.new()
	path.p=p
	# The west landing is offset from the main door to avoid the postal
	# bench. Reuse the through apron behind Town Hall, not the dispatch lane.
	path.walk(24.1,25.65,-42.55,-40.67,true)
	path.walk(24.1,25.65,-40.67,-21.505,true)
	# Town Hall's apron runs from x18.125 to 33.955. The private lane
	# runs all the way to the side street, with its north edge staggered
	# to meet the sorting office dock and the visitor lot.
	path.slab(17.4,18.125,-21.505,-17.375,"9a9383",-.02)
	path.slab(33.955,57.,-21.505,-17.375,"817974",-.027)
	path.slab(32.215,45.425,-22.35,-21.505,"8b8076",.003)
	path.slab(45.425,54.24,-25.2,-21.505,"87807a",-.014)
	path.slab(54.24,56.65,-23.34,-21.505,"807973",-.024)
	path.slab(37.25,42.95,-17.375,-16.29,"afa18f",-.011)
	path.slab(31.134,32.215,-26.35,-23.07,"aea38e",.003)
	path.slab(31.134,32.215,-23.07,-21.505,"aea38e",.003)
	path.slab(42.95,43.4,-17.375,-16.29,"847d72",-.011)
	path.slab(43.4,46.5,-17.375,-16.29,"aba496",-.009)
	path.slab(31.843,33.553,-17.375,-16.98,"b5a88e",.013)
	# Turn a van south, leaving its roll door facing the hand cart.
	# Transfer slots stay off the staff door and clear of passing trucks.
	for x in [31.56,35.64]:
		p.box(x,.015,-24.005,.103,.016,4.93,"d1a64e")
	p.box(33.60,.015,-26.32,3.96,.016,.1,"d1a64e")
	for x in [35.97,36.4,36.83]:
		p.box(x,.014,-25.4,.12,.015,1.42,"cead65",-.29)
	for x in [18.9,31.4,42.8,53.8]:
		p.box(x,-.02,-19.43,.042,.014,4.114,"686459")
	p.patch(48.49,-19.99,2.68,1.29,"726d68",-.013)
	p.patch(49.55,-19.12,.77,.45,"736d6a",-.013)
	p.box(53.19,-.012,-17.86,1.12,.037,.41,"49494a")
	for j in 8:p.box(52.7+j*.14,.017,-17.86,.068,.023,.377,"83827b")
	# Last bags move by hand between the civic walk and dispatch apron.
	path.walk(25.65,31.134,-23.07,-21.505)
	for x in [27.4,30.8]:
		p.patch(x,-23.62,2.49,.936,"7f6548",.049)
		if p.street_canopy.is_valid() and "open_gardens" not in OS.get_cmdline_user_args():
			for i in 3: Beds.plant(p,x-.72+i*.71,-23.57,Beds.SHRUB,.65+.09*cos(x+i),x+i)
			Beds.tuft(p,x+1.,-23.59,x,2)

static func pike(p):
	var path=Paving.new()
	path.p=p
	# Continue the customer walk across the bay approaches. The middle
	# panels line up with the doors. Keep the tow turning fan flush.
	path.service_drive(72.924,76.03,81.86)
	path.service_drive(81.86,87.79,90.08)
	path.walk(90.08,93.86,17.50,19.18)
	path.channel(90.08,93.86,-1)
	path.inlet(91.62,-1)
	# Worn amber bars flank the lifts. No markings over the tyre tracks.
	for x in [76.82,86.90]:
		for j in 2:
			p.box(x-.14+j*.28,-.021,18.49,.117,.008,.78,Paving.GOLD,.21)
	# Cross-fall joints and a drain pick up the ends of the tyre marks.
	for x in [76.03,80.98,82.76,87.79]:
		p.box(x,-.065,11.85,.031,.009,10.99,"837e74")
	for x in [78.47,85.25]:
		# The drain landing ends at garage local 7.951 + 2.586/2.
		# Grade down 69 mm to the lot, then start the flat paint.
		var axes=Basis(Vector3.RIGHT*4.241,Vector3.UP*.12,Vector3(0.,-.069,1.))
		var tint=Color("b6ad98")
		tint.a=232./255.
		p.batch(Transform3D(axes,Vector3(x,-.0905,6.744)),tint)
		for z in [7.284,11.38,15.12]:
			p.box(x,-.065,z,4.931,.011,.038,"7b7970")
		for xoff in [-1.67,1.67]:
			p.box(x+xoff,-.062,8.24,.107,.011,1.87,"d4ab58")
	# Repaired concrete around the grease trap.
	p.patch(88.76,11.38,1.84,1.16,"8f8c86",-.053)
	p.box(88.86,-.039,11.38,.81,.028,.57,"474949")
	for j in 6:p.box(88.54+j*.126,-.014,11.38,.051,.022,.51,"807f7a")
	p.patch(82.11,7.74,1.12,.86,"918b82",-.054)
	for x in [65.55,68.11,70.82,73.22,75.76]:
		p.box(x,.005,11.69,.184,.14,.28,"b9ad99")
	for x in [66.72,69.46,74.46]:
		p.box(x,.014,11.69,1.73,.158,.28,"bcaf9c")
		for s in [-1.,1.]:p.box(x+s*.504,.098,11.69,.18,.01,.26,"d6ab54")
	# Planted verge at the eastern corner of the dispatch apron.
	p.patch(91.62,16.46,2.62,2.08,"7a7367",.017)
	for side in [-1.,1.]:
		p.box(91.62+side*1.228,.059,16.46,.164,.244,2.08,Paving.CURB)
		p.box(91.62,.059,16.46+side*.958,2.292,.244,.164,Paving.CURB)
	Beds.mulch(p,91.62,16.46,2.292,1.752)
	if p.street_canopy.is_valid() and "open_gardens" not in OS.get_cmdline_user_args():
		Beds.tree(p,91.91,16.31,6.65,.82,3)
		Beds.plant(p,90.98,16.04,Beds.SHRUB,.79,.3)
		Beds.plant(p,91.3,16.74,Beds.SHRUB,.58,1.2)
		Beds.tuft(p,92.34,16.88,.02,2)
		Beds.tuft(p,92.12,16.21,1.36)
