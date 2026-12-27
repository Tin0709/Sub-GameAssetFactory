extends RefCounted
## Walk the service street from Mill to Oak without cutting between
## the fill ports at Red Finch or the reversing cars at the post office.
const Paving=preload("main_paving.gd")
const Beds=preload("mill_beds.gd")
const SOIL="796449"
const DARK="4d5350"
const BED=.014

static func build(p):
	var path=Paving.new()
	path.p=p
	# East return. The old inn has its own concrete at -14 mm. Use the
	# survey asphalt below for joints on the newer part of this walk.
	# Frame the west laundry opening instead of stopping short on turf.
	path.walk(64.53,65.56,-31.62,-18.76,true)
	path.slab(65.32,65.56,-33.558,-31.62,"a29889",-.005)
	path.walk(63.19,64.53,-31.62,-16.61,true)
	path.walk(63.19,64.53,-16.61,17.80,true)
	# Post office. Pour the north end flush beside the pole, keep the
	# whole 4.13 m of the service drive open for the morning van.
	path.walk(55.37,56.81,-44.045,-23.34,true)
	path.mortar=-.008
	path.walk(55.37,56.81,-23.34,-21.505,true)
	for line in [[63.,-31.62,-25.69],[63.,-23.93,-16.61],[63.,-12.30,17.8],
			[56.81,-44.045,-25.69],[56.81,-23.93,-21.505]]:
		path.slab(line[0],line[0]+.19,line[1],line[2],Paving.CURB,.046)
	for x in [56.81,63.]:
		path.slab(x,x+.19,-25.69,-23.93,"b8b2a1",-.001)
	path.slab(63.,63.19,-16.61,-12.30,"b8b2a1",-.003)
	# Delivery cuts read as a through walk even when both vans are gone.
	for z in [-21.41,-17.46]:
		path.slab(55.37,56.99,z-.055,z+.055,Paving.PAINT,-.012)
	for z in [-38.41,-31.77]:
		path.slab(63.09,64.49,z-.055,z+.055,Paving.PAINT,.007)
	for i in 7:
		p.box(57.425+.858*i,-.005,-24.81,.342,.018,1.53,Paving.PAINT)
	path.slab(54.24,55.37,-25.3,-23.34,"b6ac97",.003)
	# The service-door cart lane ends north of this pedestrian connector.
	for z in [-25.16,-23.71]:
		path.slab(42.17,54.24,z-.054,z+.054,Paving.PAINT,.006)
	for i in 6:
		path.slab(55.52,56.71,-21.068+i*.656,-20.858+i*.656,"b8b09f",-.009)
	# Drain the lower exit at the level of the existing kerb return.
	drain(p,62.82,-9.53)
	drain(p,57.18,-28.42)
	pockets(p,path)

static func drain(p,x,z):
	p.box(x,-.025,z,.34,.031,.976,DARK)
	for j in 8:p.box(x,-.006,z+(j-3.5)*.12,.306,.017,.05,"87867c")

static func pockets(p,path):
	# Narrow the long lawn into two planting pockets. The lantern sits
	# on the shaded end of the post-office crossing, away from traffic.
	path.slab(54.24,55.37,-25.98,-25.3,"a49a87",.018)
	path.slab(52.91,55.37,-28.13,-25.98,SOIL,BED)
	path.slab(52.91,53.07,-28.13,-25.98,Paving.CURB,.092)
	path.slab(52.91,54.24,-28.29,-28.13,Paving.CURB,.094)
	path.slab(52.91,54.24,-25.98,-25.82,Paving.CURB,.094)
	path.slab(54.24,55.37,-39.68,-37.62,SOIL,BED)
	path.slab(64.53,67.39,-17.93,-16.51,SOIL,BED)
	path.slab(64.53,65.51,-18.76,-17.93,SOIL,BED)
	path.slab(64.53,67.39,-16.51,-16.35,Paving.CURB,.109)
	path.slab(64.53,66.63,-6.71,-2.48,SOIL,BED)
	path.slab(66.63,66.8,-6.71,-2.48,Paving.CURB,.087)
	for z in [-6.79,-2.4]:
		path.slab(64.53,66.8,z-.08,z+.08,Paving.CURB,.085)
	if not p.street_canopy.is_valid() or "open_gardens" in OS.get_cmdline_user_args():return
	Beds.tree(p,54.02,-27.22,6.47,.82,4,BED)
	Beds.tree(p,65.48,-4.72,5.61,.74,3,BED)
	for r in [[53.47,-26.42,.72],[54.83,-26.65,.67],[54.7,-38.05,.68],
			[54.71,-38.94,.91],[65.18,-17.45,.69],[66.84,-17.15,.92],
			[66.03,-5.92,.82],[65.27,-3.48,.75]]:
		Beds.plant(p,r[0],r[1],Beds.SHRUB,r[2],r[1],BED)
	for r in [[54.66,-27.77,1],[54.68,-39.47,0],[65.18,-16.83,-1],
			[65.29,-6.17,2],[66.08,-4.84,2],[66.19,-2.99,-1]]:
		Beds.tuft(p,r[0],r[1],r[1],r[2],BED)
