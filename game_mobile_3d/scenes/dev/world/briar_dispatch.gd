extends RefCounted
## Briar Run, north dispatch. One low lift of graded boards, ready for
## the next truck. The Mill-Y frame faces the road, the ticket faces away.
const TEAL="2e5552"
const IRON="313c3f"
const OXIDE="96432f"
const YELLOW="edb43e"
const STEEL="939c99"
const TYRE="29282a"
const PAPER="f2deb6"

static func build(p):
	var home=p.frame
	p.frame=home.translated_local(Vector3(6.85,0,-8.67)).rotated_local(Vector3.UP,PI)
	# Leave the centre aisle, the return loop and both fork pockets clear.
	p.wall(0,.419,0,4.328,.838,1.185)
	p.wall(0,.482,1.016,.564,.964,.882)
	lift(p)
	ticket(p)
	pallet_jack(p)
	preload("street_stock.gd").season(p,"Briar Run weathering",39.,weathering.bind(p),true)
	p.frame=home

static func lift(p):
	# Outside town contact coverage. Short bearers lift the bundle above
	# the gravel and leave daylight under the fork entrances.
	p.box(0,.004,0,4.198,.008,1.041,"776049")
	for x in [-1.54,1.54]:
		p.box(x,.008,0,.274,.01,1.166,"544533")
		p.box(x,.082,0,.201,.164,1.192,"835334")
		p.box(x,.085,.598,.17,.124,.022,"b57847")
	p.box(0,.196,0,4.224,.064,1.146,"a46b43")
	# Separate courses on the broad face. Expose individual end grain
	# and stagger the crown planks rather than repeating the yard stacks.
	for i in 4:
		var y=.288+i*.12
		p.box(0,y,0,4.294,.12,1.127,["ba804e","c79055","af7041","d49c62"][i])
		for s in [-1.,1.]:
			p.box(s*2.149,y,0,.022,.101,1.119,"dca567" if i%2==0 else "e0b97a")
	for i in 6:
		var shift=.047*cos(i*2.3)
		var z=(i-2.5)*.19
		p.box(shift,.768,z,4.286,.12,.187,"e0ad6b" if i%2==0 else "cb8c53")
		for s in [-1.,1.]:
			p.box(shift+s*2.147,.768,z,.019,.105,.179,"eabe81")
	for x in [-1.54,1.54]:
		for s in [-1.,1.]:
			p.box(x,.531,s*.57,.064,.621,.025,IRON)
		p.box(x,.835,0,.065,.022,1.163,IRON)
		p.box(x,.761,.587,.095,.087,.025,STEEL)
		p.box(x,.776,.602,.068,.023,.013,IRON)

static func ticket(p):
	# Carbon tally in a steel spring clip. A red tab marks the outgoing lot.
	p.box(.871,.555,.578,.538,.384,.034,TEAL)
	p.box(.871,.555,.603,.485,.334,.021,PAPER)
	p.box(.871,.721,.62,.152,.068,.025,STEEL)
	p.box(.667,.65,.617,.047,.108,.013,OXIDE)
	p.box(.846,.452,.617,.325,.022,.013,"917150")
	p.box(1.061,.45,.617,.053,.043,.013,OXIDE)
	# 1996. Each stroke is one or more whole pixels.
	for stroke in [[0,1,1,1],[1,0,1,4],[0,4,3,1],
			[4,0,3,1],[4,1,1,1],[6,1,1,3],[4,2,2,1],[4,4,3,1],
			[8,0,3,1],[8,1,1,1],[10,1,1,3],[8,2,2,1],[8,4,3,1],
			[12,0,3,1],[12,1,1,3],[13,2,2,1],[14,3,1,1],[12,4,3,1]]:
		var x=.899+(stroke[0]+stroke[2]*.5-7.5)*.024
		var y=.571+(2.5-stroke[1]-stroke[3]*.5)*.03
		p.box(x,y,.619,stroke[2]*.024,stroke[3]*.03,.015,IRON)

static func pallet_jack(p):
	p.box(0,.005,.886,.564,.01,.677,"705b45")
	for s in [-1.,1.]:
		# Two low steel forks with load rollers tucked beneath the bundle.
		p.box(s*.208,.105,.201,.153,.075,1.304,YELLOW)
		p.box(s*.208,.047,-.345,.132,.094,.113,TYRE)
		p.box(s*.206,.185,.797,.106,.241,.129,OXIDE)
		p.box(s*.084,.102,1.033,.097,.204,.208,TYRE)
		p.box(s*.139,.102,1.033,.025,.091,.096,STEEL)
	p.box(0,.25,.816,.538,.154,.189,YELLOW)
	p.box(0,.26,.994,.224,.135,.262,IRON)
	p.box(0,.367,1.019,.147,.198,.155,STEEL)
	p.box(0,.442,.928,.323,.096,.29,YELLOW)
	p.box(0,.311,1.139,.164,.117,.126,IRON)
	var home=p.frame
	p.frame=home.translated_local(Vector3(0,.308,1.139)).rotated_local(Vector3.RIGHT,.295)
	p.box(0,.378,0,.069,.805,.071,IRON)
	p.box(0,.762,0,.327,.055,.062,IRON)
	for s in [-1.,1.]:p.box(s*.144,.848,0,.039,.149,.054,IRON)
	p.box(0,.926,0,.342,.054,.067,TYRE)
	p.box(.067,.871,0,.112,.027,.032,OXIDE)
	p.frame=home

static func weathering(p):
	# Only a few stains, a windblown slip and volunteer grass appear after
	# closure. The two fixed collision shapes remain useful in both states.
	p.box(-1.539,.642,.586,.048,.149,.015,OXIDE)
	p.box(-1.494,.612,.571,.039,.105,.018,"a5653e")
	p.box(.146,.253,.918,.094,.067,.02,"b4672e")
	p.box(-.922,.012,1.113,.271,.017,.189,"d2bc8d",.46)
	p.box(-.941,.023,1.148,.166,.009,.028,TEAL,.46)
	for i in 4:
		var h=.153+.11*sin(i*1.83)
		p.box(1.49+.069*i,h*.5,.703+.06*cos(i),.061,h,.065,"807942" if i%2 else "606a39")
