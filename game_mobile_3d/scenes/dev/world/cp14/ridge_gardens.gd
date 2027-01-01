extends "yard_plot.gd"
## Country homes have no pavement or kerbs. Dust aprons reach the
## individual farm lanes. Leave the verge and the turning area open.
func layout():
	match address:
		"Ridge-0":_hyde()
		"Ridge-1":_finley()
		"Ridge-2":_justice()
		"Ridge-3":_tate()
		"Ridge-4":_oakes()
		"Ridge-5":_price()
		"Ridge-6":_trent()
		"Ridge-7":_bishop()

func _pad(x,a,b,w,car="",cz=0.,estate=false):
	var end=edge
	edge=b
	_parking(x,a,w,"af936d",car,cz,estate)
	edge=end
	for s in [-1,1]:p.patch(x+.79*s,(a+b)*.5,.38,b-a-.11,"a0815d",.021)

func _lane(x,a,b,w=1.1):
	p.patch(x,(a+b)*.5,w,absf(a-b),"a07c51",.018)
func _cross(z,a,b,w=1.1):
	p.patch((a+b)*.5,z,absf(a-b),w,"a57f54",.019)

func _hyde():
	# Timberworker's saw yard. Offcuts dry against the back rail.
	_front(1.84,"ae916e")
	_pad(-9.12,3.24,13.98,3.67,"85503a",7.21,true)
	_link(11.83,-7.27,-.97,.98)
	_post(1.66,18.84,"565744")
	_box(4.22,9.08,4.01,Y)
	_rail(2.64,11.64,16.23)
	_hedge(11.52,10.03,10.66,.91,"",true)
	_tree(8.53,12.27,7.91)
	_drift(5.43,14.16,W)
	_bench(8.22,9.24,2)
	_tree(-12.38,-7.77,6.57)
	_tree(-11.36,-16.24,5.1)
	_link(12.61,1.01,8.13,.91)
	_lane(-9.13,-13.81,3.21,1.44)
	_cross(-14.32,-9.86,7.16,1.14)
	_lane(6.61,-13.73,-10.56,.93)
	_bench(6.51,-9.97,2)
	_fence_x(9.28,-16.41,-4.64)
	_rail(-9.66,9.26,-16.47)
	_bush(6.58,-8.61,W,1.2)
	_tree(11.49,-11.07,6.76)
	_border(4.31,-15.64,5.88,Y)
	_pot(1.82,-9.15,C)
	_sawbucks(-4.2,-10.86)

func _sawbucks(x,z):
	for side in [-1,1]:
		var xx=x+side*1.34
		for t in [-1,1]:p.box(xx,.41,z+.443*t,.188,.82,.159,"865437")
		p.box(xx,.73,z,.211,.147,1.33,"ba7c42")
	for j in 4:
		p.box(x,.908+j*.142,z,4.42,.128,.622,"bb9057" if j%2 else "956435")
		for s in [-1,1]:p.box(x+2.214*s,.908+j*.142,z,.024,.121,.611,"d4b476")
	p.wall(x,.72,z,4.49,1.44,1.1)
	for j in 3:
		p.box(x+.22*j,.134+j*.256,z-1.26,3.11-.19*j,.247,.37,"815135")
		p.box(x+1.56+.125*j,.134+j*.256,z-1.26,.024,.217,.352,"ddb876")

func _finley():
	# A porch music circle on a raised plank platform. A little
	# weatherproof instrument case is tucked between the seats.
	_front(1.67,"b29773")
	_pad(12.08,9.56,20.92,3.64)
	_post(2.48,18.46,"384e52")
	_link(16.72,.52,10.23,1.08)
	_spire(7.43,12.,2.05)
	_box(-4.69,10.12,3.43,V)
	_bush(-2.46,12.81,W)
	_tree(8.51,9.74,6.62)
	_hedge(9.88,2.06,9.68,.8,W,true)
	_tree(-10.31,-7.31,7.92)
	_tree(12.33,-13.87,6.03)
	_tree(5.54,-14.21,5.16)
	_box(-4.94,-11.42,3.24,W)
	_box(-4.13,-13.13,4.96,V)
	_fence_x(-12.53,-15.73,5.08)
	_rail(-12.54,.67,-15.77)
	_link(8.85,-10.24,-1.24,1.06)
	_lane(-9.63,-14.06,8.31,1.17)
	_cross(-14.53,-10.21,2.74,.88)
	_lane(2.21,-14.06,-8.77,1.04)
	_bench(2.22,-8.21,2)
	_drift(9.18,-7.35,C)
	_pot(3.15,9.15,V)
	for j in 13:p.box(5.03,.064,12.64+(j-6)*.382,5.44,.13,.37,"996239" if j%4 else "ad7644")
	for side in [-1,1]:
		var save=p.frame
		p.frame=save.translated_local(Vector3(0,.111,0))
		_bench(5.13+side*2.01,12.74,-side)
		p.frame=save
	p.box(4.29,.248,14.51,1.22,.236,.493,"55362d")
	for s in [-1,1]:p.box(4.29+.38*s,.25,14.77,.103,.107,.024,"d1a04f")
	_border(5.28,15.6,4.76,V)

func _justice():
	# The driveway is part of the packing yard. Picked fruit waits
	# here, between two rows of pruned apples and the car shelter.
	_front(1.76,"af9372")
	_pad(9.15,11.08,15.48,3.59)
	_link(12.97,1.24,7.32,1.02)
	_post(-2.,19.33,"845542")
	_bath(-5.36,11.66,W)
	_hedge(-8.36,13.57,4.77,1.17,"",true)
	_rail(-8.92,-3.27,16.75)
	_border(-6.93,15.94,3.81,R)
	_box(3.1,9.84,2.47,R)
	_tree(-11.54,11.6,6.81)
	_lane(-9.59,-12.44,8.72,1.33)
	_cross(9.29,-10.24,-.76,1.02)
	_cross(-12.97,-10.23,9.57,1.09)
	_lane(9.01,-12.41,-11.95,1.13)
	_path(2.18,-12.42,-7.31,1.12)
	_rail(-15.71,-2.34,-17.15)
	_tree(-11.79,-14.74,5.61)
	_tree(-5.37,-14.83,4.93)
	_tree(-12.06,-8.39,5.42)
	_tree(-5.91,-8.47,5.04)
	_drift(-13.18,-5.61,W)
	_fence_x(14.94,-14.66,6.54)
	_bush(5.51,-8.12,R)
	_pavers(9.48,-9.75,6.58,4.42,"a98f6a")
	_fruit_bins(10.11,-9.12)
	_lane(12.35,-9.27,10.49,1.82)
	_cross(10.94,10.91,13.27,.79)

func _fruit_bins(x,z):
	for i in 5:
		var a=x-i%3*1.199
		var b=z-floori(i/3.)*1.379
		p.wall(a,.33,b,1.12,.66,1.14)
		p.box(a,.316,b,1.01,.576,1.01,"78502c")
		for s in [-1,1]:
			for j in 3:
				p.box(a,.13+.21*j,b+s*.53,1.12,.166,.071,"c88e4c")
				p.box(a+s*.531,.13+.21*j,b,.081,.166,1.01,"b17c48")
		for j in 16:
			p.box(a+(.24*(j%4)-.36),.617,b+.24*(floori(j/4.)-1.5),.212,.152,.21,
				["a73820","cc5130","ae3d2d","b3832c","769442"][(i*2+j*3)%5])

func _tate():
	# The triangle between two tracks is left clear. Dyed wool hangs
	# on a long rack beside the cottage laundry.
	_front(1.82,"b09269")
	_pad(10.99,3.21,14.34,3.68,"466365",8.62)
	_post(-2.71,16.33,"5e4a36")
	_link(12.57,1.07,9.12,1.12)
	_spire(-6.81,9.3,1.73)
	_border(-5.71,10.71,2.83,Y)
	_bush(-3.14,10.48,C)
	_box(3.88,9.25,3.85,Y)
	_tree(-11.86,6.27,6.77)
	_tree(7.54,10.98,5.47)
	_tree(11.61,-10.64,7.83)
	_link(13.28,-10.07,-1.07,.94)
	_rail(-7.12,-2.41,11.55)
	_path(-9.46,-12.49,12.78,1.22)
	_cross(-13.12,-10.07,6.78,1.19)
	_lane(.14,-12.49,-7.14,.97)
	_rail(-11.74,9.77,-16.28)
	_box(-5.71,-9.12,4.02,C)
	_box(-5.71,-11.27,4.02,Y)
	_hedge(-11.29,-4.37,14.32,1.02,W,true)
	_drift(8.96,-13.43,V)
	_bench(6.89,-7.81,2)
	for s in [-1,1]:p.box(3.99+2.21*s,.831,-11.31,.135,1.66,.153,"77462f")
	p.box(3.99,1.53,-11.31,4.63,.118,.099,"92562d")
	for j in 7:
		var tone=["ba7943","c29044","a44b3f","7c4540","63807e","536b78","484557"][j]
		var length=.62+.142*(j%3)
		p.box(2.25+.58*j,1.62-length*.5,-11.31,.34,length,.18,tone)
		p.box(2.25+.58*j,1.37,-11.31,.383,.062,.2,"d7b37a")
	p.wall(3.99,.789,-11.31,4.51,1.58,.22)

func _oakes():
	# A sunroom looking into a small apiary. Carry the honey supers
	# out through the gap on the west side, away from the creek path.
	_front(1.66,"ad9779")
	_pad(-12.31,4.12,16.06,3.92)
	_post(-3.14,17.63,"556461")
	_seat(-5.46,10.75)
	_spire(-7.74,9.05,2.26)
	_nest(-6.18,9.13)
	_tree(-8.26,12.57,6.22)
	_bush(2.14,8.17,W)
	_link(13.39,-10.31,-1.07,1.17)
	_lane(-10.08,-12.39,12.79,1.22)
	_cross(-12.94,-10.65,7.06,1.02)
	_tree(11.18,-7.25,7.44)
	_tree(-14.48,-5.86,5.83)
	_bath(5.24,-10.51,C)
	_nest(-7.8,-9.74)
	_drift(-4.61,15.07,C)
	_fence_x(-15.13,-14.72,1.38)
	_rail(-12.16,5.68,-16.81)
	_border(-5.77,-11.21,5.16,Y)
	_hedge(-2.01,-9.14,5.13,1.14,"",true)
	for j in 3:_hive(-7.43+j*1.69,-8.11,j)
	_bush(7.58,-14.67,W)
	_pot(4.82,-7.32,Y)

func _hive(x,z,j):
	for s in [-1,1]:p.box(x+s*.265,.164,z,.109,.328,.73,"835f41")
	p.box(x,.305,z,.92,.087,.92,"a38861")
	for i in 3:
		p.box(x,.474+i*.262,z,.813,.247,.742,["cd9746","e3d7b1","739992"][(j+i)%3])
		p.box(x,.48+i*.262,z+.38,.21,.042,.045,"755638")
	p.box(x,1.178,z,.962,.132,.873,"c8cec0")
	p.box(x,.388,z+.41,.581,.055,.082,"403126")
	p.wall(x,.61,z,.92,1.22,.87)

func _price():
	# Workbench and a three-sided cold frame. Gaps between stepping
	# stones cross the cottage's long flower border to the lane.
	_front(1.79,"b09b79")
	_pad(-12.84,1.13,20.41,3.58,"798a89",4.53)
	_link(17.52,-11.02,-.91,1.15)
	_post(-9.87,18.98,"4c585f")
	_tree(11.24,13.91,7.49)
	_tree(-8.98,6.28,5.33)
	_tree(10.32,-13.17,5.14)
	_rail(2.18,13.82,17.89)
	_box(4.86,16.94,3.85,V)
	_drift(8.52,16.29,W)
	_hedge(-6.48,15.55,5.78,.82,W)
	_nest(-4.07,14.4)
	_drift(-6.18,10.71,V)
	_bench(5.91,11.58,1)
	_pavers(5.81,11.68,2.21,3.72,"b68d68")
	_link(11.36,.93,4.67,1.)
	_fence_x(-15.28,-15.39,6.17)
	_rail(-15.23,-1.73,-15.44)
	_border(-6.36,-14.55,4.39,V)
	_drift(5.18,-9.21,C)
	_lane(-12.84,-12.04,1.12,1.16)
	_cross(-12.58,-13.42,8.83,1.02)
	_lane(1.24,-12.04,-7.55,.87)
	_cold_frame(-8.17,-9.93)

func _cold_frame(x,z):
	p.box(x,.18,z,3.04,.361,2.86,"624326")
	for i in 3:
		var a=x+(i-1)*.99
		for j in 4:
			var b=z-1.05+j*.692
			var y=.531-.042*j
			if i==1:
				g.bed(p,a,b,.86,.54,.366,W)
			else:
				p.box(a,y,b,.958,.084,.713,"93b9ac" if j%2 else "a5c5b8")
				p.box(a,y+.06,b-.34,.97,.082,.064,"926332")
		for s in [-1,1]:p.box(a+s*.462,.43,z,.063,.312,2.83,"b28452")
	p.wall(x,.27,z,3.08,.54,2.87)

func _trent():
	# Packed-earth pullout to the hunting lodge. A field dressing
	# bench, spare boots and a game pole flank the kennel.
	_path(walk_x,11.,16.66,1.62,"a18c6b")
	_pad(-12.77,5.62,17.47,3.93,"586246",9.93,true)
	_post(-2.16,15.34,"544e38")
	_rail(-10.38,-4.74,13.68)
	_drift(-7.14,12.2,W)
	_nest(-4.03,9.34)
	_bush(2.45,9.13,C,1.23)
	g.fern(p,3.6,9.51)
	_link(14.9,-10.76,-.63,1.01)
	_tree(-9.73,7.35,7.41)
	_tree(9.46,-8.7,6.24)
	_tree(-14.93,-8.44,7.22)
	_drift(7.78,-9.78,C)
	_rail(-9.32,-1.92,-12.26)
	_bush(-7.6,-10.57,W,1.28)
	_fence_x(-9.29,-12.25,-4.71)
	_hedge(4.23,-15.25,6.37,.78)
	_rail(7.98,13.19,-14.86)
	_lane(-12.74,-13.64,5.61,1.31)
	_cross(-14.29,-13.36,5.13,1.22)
	_lane(-.42,-13.64,-7.24,1.09)
	for s in [-1,1]:
		p.box(3.39+s*1.89,1.44,-10.89,.184,2.88,.199,"684531")
		p.wall(3.39+s*1.89,1.41,-10.89,.19,2.82,.2)
		p.box(3.39+s*1.21,.44,-10.21,.19,.88,.756,"906344")
		p.box(3.39+s*.187,.29,-9.11,.288,.58,.345,"493636")
		p.box(3.39+s*.187,.106,-8.96,.294,.216,.625,"623d29")
	p.box(3.39,2.91,-10.89,4.19,.199,.236,"815735")
	p.box(3.39,.946,-10.21,3.01,.172,.851,"ad7f4f")
	p.wall(3.39,.492,-10.21,3.01,.984,.851)
	for i in 4:
		p.box(2.11+i*.58,2.63,-10.89,.046,.41,.083,"515150")
		p.box(2.18+i*.58,2.462,-10.89,.17,.047,.084,"656561")

func _bishop():
	# A long approach along the ridge. A timber fort is built beside
	# the existing swing, with a pass-through to the meadow.
	_front(1.71,"b1a181")
	_pad(8.39,11.05,16.88,3.61)
	_link(12.81,.69,6.56,1.03)
	_post(-2.14,24.22,"545a35")
	_hedge(-8.82,11.89,9.11,1.06,W,true)
	_seat(-6.55,12.8)
	_spire(-6.35,11.31,2.3)
	_drift(-5.32,19.55,V)
	_rail(-10.35,-3.37,21.53)
	_nest(-8.85,20.54)
	_border(3.26,10.36,2.44,V)
	_tree(-10.86,17.52,8.52)
	_tree(8.86,21.71,6.62)
	_tree(-8.44,-6.87,6.84)
	_spire(-5.36,-8.93,2.51)
	_drift(-6.94,-10.12,Y)
	_hedge(4.58,-12.82,4.66,.86)
	_cross(18.15,-12.32,-1.16,1.14)
	_lane(-11.77,-11.79,17.57,1.21)
	_cross(-12.34,-12.36,-.34,1.07)
	_path(-.83,-11.77,-8.29,1.04)
	_fence_x(-15.,-9.71,14.94)
	_fort(8.62,-9.07)

func _fort(x,z):
	for s in [-1,1]:
		for t in [-1,1]:p.box(x+s*1.14,1.15,z+t*1.04,.118,2.3,.12,"745339")
		for j in 5:
			var zz=z+(j-2)*.411
			p.box(x+s*1.14,.613,zz,.091,1.226,.38,"ad804b" if j%2 else "9c643c")
			if j%2==0:p.box(x+s*1.14,1.384,zz,.099,.322,.37,"b98044")
		p.box(x+s*.863,.556,z+1.06,.636,1.11,.109,"855739")
	p.box(x,.62,z-1.05,2.23,1.24,.137,"98623e")
	p.box(x-1.13,2.38,z-1.04,.076,1.52,.078,"695034")
	p.box(x-.6,2.909,z-1.04,1.06,.463,.053,"c84c39")
	p.box(x-.73,2.91,z-1.04,.235,.224,.068,"f4ce6b")
	for s in [-1,1]:p.wall(x+s*1.14,.74,z,.124,1.48,2.19)
	p.wall(x,.63,z-1.05,2.29,1.26,.12)
