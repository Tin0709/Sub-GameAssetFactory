extends RefCounted
## Park the old GLB off-scene. This is a new apron in survey coordinates,
## using the same arrival slots, garden elevations and lamp circuits.
const Pools=preload("clinic_pools.gd")
const YELLOW="e5b340"
const PAINT="e1ddc6"
const BLUE="38749b"
const JADE="235155"
var p
var lay=preload("main_paving.gd").new()

func build(plan):
	p=plan
	p.frame=Transform3D.IDENTITY
	# Survey material 14 is six centimetres below grade. A single
	# continuous collider includes the patient, supply and ambulance
	# ways so shoes do not dip into the new floor between thresholds.
	p.wall(-150.,-.071,-16.,73.96,.166,71.96)
	lay.p=p
	lay.mortar=.014
	lay.wearing=.021
	# The existing survey is 60 mm below datum here. Keep an unbroken
	# surface around all four facades without bleeding into the rooms.
	lay.slab(-187.,-113.,-52.,19.,"758146",-.015)
	lay.slab(-181.9,-117.,-5.,14.57,"696867",.015)
	lay.slab(-181.9,-177.5,14.57,19.,"696867",.015)
	lay.slab(-125.,-117.,14.57,19.,"696867",.015)
	lay.slab(-181.9,-172.83,-49.,-5.,"716f6b",.009)
	lay.slab(-172.83,-127.24,-50.13,-43.46,"817b70",.008)
	lay.slab(-127.24,-117.,-49.,-5.,"696867",.015)
	lay.walk(-172.83,-170.8,-43.46,-12.5,true)
	lay.walk(-129.2,-127.24,-43.46,-12.5,true)
	lay.walk(-172.83,-127.24,-12.5,-9.28)
	lay.walk(-172.83,-127.24,-9.28,-5.01)
	lay.walk(-152.,-148.,-46.88,-43.46,true)
	lay.slab(-161.4,-156.9,-46.94,-43.49,"aaa397",.016)
	lay.slab(-129.2,-123.61,-26.78,-18.64,"b3ab98",.022)
	lay.slab(-121.14,-117.25,-32.94,-13.11,"756c60",.019)
	for j in 14:
		p.box(-119.41,.029,-31.63+1.337*j,2.65,.011,.142,YELLOW,-.42)
	for x in [-120.83,-118.]:
		p.box(x,.027,-23.3,.105,.013,18.67,YELLOW)
	for x in [-129.2,-123.84]:
		for z in [-26.62,-18.88]:
			p.box(x+.15,.031,z,.154,.016,1.28,YELLOW)
	# The new roof does not supply a GLB ground plane or a light rig.
	for h in Pools.COMMUNITY:
		var x=h[0]
		var z=h[1]
		p.box(x,.213,z,.397,.414,.397,"ac9f86")
		p.wall(x,2.1,z,.292,4.27,.292)
		p.box(x,2.27,z,.121,3.81,.121,"394343")
		p.box(x,4.293,z,.073,.592,.077,"465151")
		p.box(x,4.477,z,.36,.166,.619,JADE)
		p.box(x,4.532,z,.379,.073,.651,"566665")
	for i in 2:
		var z=-1.19 if i==0 else 11.06
		var s=-1. if i==0 else 1.
		for x in [-174.,-170.,-166.,-162.,-158.,-154.78,-145.,-141.,-137.,-133.,-129.,-125.]:
			var accessible=x in [-154.78,-145.] and i==0
			if accessible:
				p.patch(x,z,2.71,5.39,BLUE,.021)
				p.box(x,.035,z-1.34,1.36,.019,.127,PAINT)
				for j in 4:p.box(x-.58+.22*j,.036,z-1.123+.221*j,.134,.021,.311,PAINT,-.59)
				for j in 6:
					var a=.628+j*.823
					p.box(x+.437*cos(a),.034,z+.447*sin(a),.404,.018,.112,PAINT,PI*.5-a)
				p.box(x-.272,.034,z-.47,.136,.017,.819,PAINT)
				p.box(x+.034,.034,z-.37,.67,.018,.106,PAINT)
				p.box(x+.566,.034,z-.158,.628,.018,.127,PAINT,-1.04)
			var sx=x-1.523 if x> -154. else x-1.508
			p.box(sx,.028,z,.104,.014,5.27,PAINT)
			p.box(x,.101,z+s*2.425,1.962,.163,.203,"beb39c")
			for side in [-1.,1.]:p.box(x+.714*side,.184,z+s*2.425,.092,.009,.118,"655f51")
		for edge in [-153.22,-123.39]:p.box(edge,.028,z,.109,.014,5.269,PAINT)
	lay.walk(-151.69,-148.31,8.18,19.,true)
	lay.walk(-151.69,-148.31,-5.,1.91,true)
	for side in [-1.,1.]:
		var x=-150.+side*2.286
		for z in [11.32]:
			p.box(x,.049,z,.117,.047,5.961,YELLOW)
	for i in 9:p.patch(-150.,2.242+i*.69,4.356,.337,PAINT,.028)
	for z in [1.81,8.191]:
		p.box(-150.,.045,z,4.64,.046,.142,YELLOW)
	for x in [-152.41,-147.56]:
		planter(x,11.214,1.063,5.866)
		for z in [-3.09,.901]:planter(x,z,1.063,1.866)
		lay.walk(x-.68,x+.68,-2.14,-.06,true)
	# One-way arrival loop. Paint follows the direction of travel.
	for row in [[-179.7,-1.],[-121.17,1.]]:
		var cx=row[0]
		var sign_z=row[1]
		p.box(cx,.031,15.47,.224,.018,2.25,PAINT)
		for side in [-1.,1.]:
			p.box(cx+.349*side,.033,15.47+.696*sign_z,.212,.021,1.08,PAINT,-.726*side*sign_z)
	for x in [-166.5,-134.5]:planter(x,-8.09,7.58,2.522)
	planter(-183.,-13.85,2.11,43.25)
	planter(-118.62,-39.02,2.673,4.168)
	for x in [-160.,-140.]:
		for z in [-5.08,14.57]:drain(x,z)
	for x in [-153.32,-146.68]:
		p.box(x,.452,-6.25,.159,.875,.159,JADE)
		p.box(x,.77,-6.25,.175,.121,.175,YELLOW)
		p.wall(x,.45,-6.25,.183,.9,.183)
	p.frame=Transform3D.IDENTITY

func planter(x,z,w,d):
	p.box(x,.134,z,w,.253,d,"a89b7f")
	p.box(x,.229,z,w+.043,.093,d+.043,"d4c6a4")
	p.box(x,.244,z,w-.236,.07,d-.255,"704932")
	p.wall(x,.14,z,w,.265,d)

func drain(x,z):
	p.box(x,.037,z,1.061,.034,.377,"6a6560")
	for i in 9:p.box(x-.427+.107*i,.059,z,.067,.019,.291,"373633")
