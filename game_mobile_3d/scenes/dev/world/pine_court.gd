extends RefCounted
## Oak Lane. Pine Hollow still uses the approved motel model and court.
## Keep both entrances, six guest bays and a through aisle by the sign.
const Cars=preload("mill_cars.gd")
const Beds=preload("mill_beds.gd")
const Paving=preload("main_paving.gd")
const PAPER="f6eaca"
const NAVY="293940"
const RED="b34232"
const BLUE="42838a"

static func build(p):
	var home=p.frame
	p.frame=Transform3D.IDENTITY
	var paving=Paving.new()
	paving.p=p
	approach(paving)
	plant(p)
	var street=p.sectors
	p.sectors={}
	preload("pine_anglers.gd").build(p)
	p.place(93.57,-32.75,0.)
	p.frame.origin.y=-.01
	p.box(0,.004,0,1.61,.007,3.611,"746859")
	p.box(0,.009,0,1.315,.006,3.21,"524943")
	Cars.wagon(p,"cb9a64",false)
	p.place(78.95,-29.906,180.)
	p.frame.origin.y=.007
	derby(p)
	Cars.finish_row(p,street,Vector3i(2,2,-2))
	p.sectors=street
	p.frame=home

static func approach(path):
	var p=path.p
	# Finish the squared road end at the gate. The stock local lot formerly
	# left the NE corner uncovered and clipped its width at the centre line.
	path.slab(82.696,89.504,-52.20,-45.8,p.ROAD,-.016)
	path.slab(82.696,89.504,-45.8,-44.37,"958a7c",-.019)
	# Only the outside return is raised. The west edge is the through lane.
	p.box(89.594,.031,-48.70,.178,.176,7.0,"b6ab95")
	p.box(86.10,.033,-52.289,7.163,.175,.178,"b6ab95")
	# Oak sidewalk and a short path to the porch, not another forecourt.
	path.walk(63.,82.696,-45.8,-44.18)
	path.walk(69.105,70.775,-44.18,-38.53,true)
	path.walk(63.,64.53,-44.18,-38.56,true)
	# The painted crossing points at the office. Stop before the stoop.
	for i in 10:
		p.box(69.94,.002,-38.29+i*.852,1.51,.013,.335,"e2d4af")
	for edge in [69.03,70.85]:
		p.box(edge,.004,-32.718,.083,.01,4.631,"c99f5e")
	path.slab(63.,65.32,-38.56,-36.15,"988c7e",-.008)
	path.slab(63.,65.32,-36.15,-31.62,"a29889",-.005)
	# Low scupper on the driveway shoulder.
	p.box(82.042,-.025,-46.048,.877,.026,.423,"4e5048")
	for i in 7:p.box(81.67+i*.124,-.005,-46.048,.048,.015,.374,"908d78")

static func plant(p):
	if not p.street_canopy.is_valid() or "open_gardens" in OS.get_cmdline_user_args():return
	# Two islands frame the walk. The eastern strip sits behind the angled
	# VACANCY marker. Keep the side-street sight triangle and door clear.
	Beds.mulch(p,66.80,-40.05,3.37,2.20)
	Beds.mulch(p,68.02,-41.48,.93,.66)
	Beds.mulch(p,75.22,-40.369,4.29,.93)
	Beds.mulch(p,74.01,-39.60,2.13,.632)
	Beds.tree(p,65.83,-40.33,6.27,.78,3)
	for mark in [[65.67,-39.62,.79],[67.27,-40.67,.94],[67.78,-39.71,.61],
			[73.29,-39.63,.65],[74.1,-40.25,.75],[75.64,-40.32,.58],[76.89,-40.37,.79]]:
		Beds.plant(p,mark[0],mark[1],Beds.SHRUB,mark[2],mark[0])
	for mark in [[65.6,-40.69],[66.36,-39.39],[68.06,-41.42],[67.95,-40.38],
			[74.65,-39.53],[75.04,-40.44],[76.19,-40.56],[73.44,-40.50]]:
		Beds.tuft(p,mark[0],mark[1],mark[0],2 if mark[0]>70 else 0)

static func derby(p):
	# Guest 102 has just put down the tackle and the insulated chest.
	p.wall(0,.25,0,.87,.50,.51)
	p.box(0,.009,0,.927,.018,.578,"897257")
	p.box(0,.049,0,.821,.082,.477,"763f32")
	p.box(0,.245,0,.858,.358,.53,RED)
	p.box(0,.422,0,.88,.036,.548,NAVY)
	p.box(0,.477,0,.903,.084,.569,PAPER)
	p.box(0,.524,0,.792,.017,.467,"e9dbc3")
	for s in [-1.,1.]:
		p.box(s*.44,.287,0,.051,.143,.269,PAPER)
		p.box(s*.463,.282,0,.022,.069,.143,NAVY)
		p.box(s*.276,.423,.287,.088,.131,.038,NAVY)
		p.box(s*.276,.404,.307,.061,.065,.014,"acaa9d")
	p.box(0,.251,.268,.251,.085,.019,PAPER)
	p.box(-.023,.257,.281,.147,.033,.012,BLUE)
	p.box(.057,.258,.284,.039,.067,.012,BLUE)
	# Painted fishing box, folded bail handle, plated clasp.
	p.box(-.101,.611,-.014,.469,.158,.258,"315658")
	p.box(-.101,.71,-.014,.488,.049,.276,BLUE)
	p.box(-.101,.691,.13,.079,.076,.023,"dbaf59")
	for s in [-1.,1.]:p.box(-.101+s*.097,.774,0,.024,.082,.032,NAVY)
	p.box(-.101,.819,0,.216,.034,.035,NAVY)
	preload("street_stock.gd").season(p,"Pine ticket",29.,left_behind.bind(p),true)

static func left_behind(p):
	# A tear-off entry ticket blows up against the porch pier.
	p.box(.401,.015,-.307,.269,.017,.161,"e0bb71",-.31)
	p.box(.392,.028,-.303,.137,.012,.031,NAVY,-.31)
	p.box(-.292,.149,.271,.166,.028,.015,"7d3d32")
