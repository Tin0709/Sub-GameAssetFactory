extends RefCounted
## Mill Road, from the diner's east drive to Finch. Survey metres from NW.
## Nothing here creates a lot. Use district cells, shared plantings and props.
const Letter=preload("../slate_gate.gd")
const Beds=preload("../mill_beds.gd")
const Walk=preload("../mill_sidewalk.gd")
const Trim="eee1bd"
const Steel="374849"
const Green="226054"
const Red="ac3c30"
var a
var p

func build(urban):
	a=urban
	p=a.p
	var saved=p.frame
	# Reserve the four curb returns and the service walks before the streamed
	# understory is resolved. Do not reseed the rest of the grass tile.
	for rect in [Rect2i(528,427,12,20),Rect2i(536,454,5,17),
			Rect2i(547,431,16,16),Rect2i(547,454,23,11),
			Rect2i(519,454,19,10),Rect2i(558,420,15,27),Rect2i(570,454,35,5)]:
		_clear(rect)
	_intersection()
	# County fair pennants on the existing Mill Road poles.
	for x in [456.,480.,506.]:
		_at(x,454.86)
		for y in [2.89,4.56]:
			p.box(.555,y,0,1.28,.064,.103,Steel)
			p.box(0,y,0,.258,.158,.25,"70685c")
		var canvas=Green if x==480. else "9e4030"
		p.box(.632,3.727,0,.897,1.63,.069,canvas)
		for y in [3.01,4.43]:p.box(.632,y,0,.891,.053,.082,"edbc6e")
		p.box(.812,4.025,0,.253,.253,.08,"f0b84e")
		for j in 4:p.box(.49,4.11-j*.16,0,.116+j*.121,.163,.084,Trim)
		p.box(.49,3.46,0,.095,.175,.084,Trim)
		p.box(.632,3.325,0,.674,.071,.084,"edbc6e")
	_diner_lot()
	_green()
	_station()
	p.frame=saved

func _clear(r):
	var slots=p.terrain.flora.street_feet
	for z in range(r.position.y-450,r.end.y-450):
		for x in range(r.position.x-600,r.end.x-600):
			var key=Vector2i(floori(x*.02),floori(z*.02))*50
			if not slots.has(key):slots[key]=PackedInt32Array()
			slots[key].append(x-key.x+50*(z-key.y))

func _at(x,z,y=0.,angle=0.):
	a._fixture(x,z,y,angle)

func _drain(x,z):
	p.box(x,.012,z,1.02,.024,.4,"44484a")
	for i in 9:p.box(x+(i-4)*.109,.031,z,.049,.015,.354,"77756c")

func _intersection():
	_at(544,450)
	# Six paved tiles between the shoulders. Continue both edges to the
	# gutter below the paint, including the full landing of every stripe.
	for side in [-1,1]:
		for zside in [-1,1]:
			p.box(side*3.5,.0015,zside*17.,1.,.003,26.,"676a69")
			p.box(side*3.901,.004,zside*17.,.198,.004,26.,"928779")
			p.patch(side*4.3,zside*5.68,.57,1.45,"b58c60",.051)
			for j in 3:p.box(side*(4.132+.17*j),.057,zside*5.68,.041,.011,1.32,"d4a464")
	# The alley opposite the rest stop doesn't continue onto the south lawn.
	p.patch(12.,4.914,8.05,1.832,"c1b59e",.044)
	for j in 4:p.box(9.+2.*j,.046,4.914,.022,.008,1.8,"93836c")
	for dx in [8.5,15.5]:p.patch(dx,-4.914,1.,1.832,"b8ad9b",.044)
	for s in [-1,1]:
		# The side road is 7 m, the main road is 7.6. Landing pads
		# join the ends of both sidewalks without extending into traffic.
		for t in [-1,1]:
			p.patch(s*4.84,t*4.93,1.7,1.83,"c2b49f",.045)
			p.patch(s*5.69,t*4.41,1.61,.74,"b88757",.052)
			for j in 3:p.box(s*5.69,.057,t*(4.21+.19*j),1.48,.012,.044,"d4a464")
			_drain(s*8.86,t*3.68)
		for i in 9:p.box((i-4)*.79,.011,s*5.64,.337,.012,2.11,"e8ddbf")
		p.box(s*1.83,.013,s*7.41,3.25,.012,.246,"e4dcbe")
	# The narrow lane is a separate tee. Continue the walk past its mouth.
	for i in 7:p.box(12.+(i-3)*.808,.011,-4.92,.337,.012,1.713,"e8ddbf")
	p.box(10.62,.011,-6.59,2.59,.012,.241,"e8ddbf")
	_at(552.34,442.96,0.,180.)
	_stop(false)
	_at(544,450)
	# Manhole with a chipped, octagonal metal ring.
	for tier in 3:
		var d=[1.06,.87,.73][tier]
		for k in 2:p.box(.74,.012+.006*tier+.002*k,-1.38,d,.009,d,["686765","49494a","626360"][tier],k*PI*.25)
	for i in 4:p.box(.74,.031,-1.59+.14*i,.525,.009,.049,"4c4b45")
	for s in [-1,1]:
		_at(544+s*4.42,450+s*7.67,.038,0. if s==1 else 180.)
		_stop(s==1)
	# Cross-street name blades sit clear of the high wires.
	_at(537.64,456.31)
	p.wall(0,1.46,0,.16,2.92,.16)
	p.box(0,1.52,0,.115,3.04,.115,Steel)
	p.box(0,.21,0,.234,.42,.234,"63706b")
	for i in 2:
		var y=2.48+i*.37
		p.box(0,y,0,1.84,.349,.09,"d6dac5")
		p.box(0,y,0,1.786,.296,.106,Green)
		Letter.letter(p,["MILL RD","CHURCH ST"][i],Vector3(0,y,.062),.0057,Trim)
		p.frame=p.frame.rotated_local(Vector3.UP,PI*.5)

func _stop(primary):
	p.wall(0,.94,0,.155,1.9,.155)
	p.box(0,1.,0,.108,2.,.108,"6b7872")
	p.box(0,.078,0,.269,.156,.269,"988c7b")
	var base=p.frame
	# A regular octagon made from two rectangular runs, plus the diagonals.
	for i in 3:
		var size=[.952,.923,.844][i]
		p.frame=base.translated_local(Vector3(0,1.92,.072+i*.021))
		for j in 4:
			p.box(0,0,j*.002,size,.4142*size,.02,["555b54","f7edcf","bf3323"][i])
			p.frame=p.frame.rotated_local(Vector3.BACK,PI*.25)
	p.frame=base
	Letter.letter(p,"STOP",Vector3(0,1.92,.14),.0063,"fff6d7")
	if primary:
		p.box(0,1.246,.079,.638,.197,.06,"f9e4b9")
		Letter.letter(p,"2 WAY",Vector3(0,1.246,.116),.0043,Steel)

func _planter(x,z,w,d,seed):
	_at(x,z)
	p.box(0,.097,0,w,.194,d,"9f9680")
	p.box(0,.213,0,w+.035,.075,d+.035,"d0c09d")
	p.box(0,.257,0,w-.198,.037,d-.198,"704e35")
	p.shade(0,0,w,d,.35,.62)
	p.wall(0,.265,0,w,.53,d)
	var n=maxi(2,roundi(w/.47))
	for i in n:
		var dx=(i+.5)*w/n-w*.5
		var h=.32+.07*cos(5.*i+seed)
		p.box(dx,.279+h*.45,0,w/n+.018,h,d*.76,"425832" if i%3 else "536b31")
		p.box(dx,.283+h,.021,w/n*.91,h*.449,d*.58,"768e38" if i%2 else "637d3b")
		for j in 2:
			var u=dx+(j-.5)*.236
			var v=(.21 if (j+i)%2 else -.22)*d
			p.box(u,h+.361,v,.153,.102,.155,["e8b640","e5774b","fff0bc","d45035"][(i+seed+j)%4])
			p.box(u,h+.422,v,.077,.034,.072,"ffce68")

func _tree(x,z,height,kind):
	_at(x,z)
	p.patch(0,0,2.06,2.06,"79573d",.041)
	for side in [-1,1]:
		p.box(side,.079,0,.11,.158,2.12,"c3b697")
		p.box(0,.079,side,1.891,.158,.11,"c3b697")
	p.frame=Transform3D.IDENTITY
	Beds.tree(p,x-600.,z-450.,height,.86,kind,.028)
	for side in [-1,1]:
		Beds.tuft(p,x-600.+.53*side,z-450.+.51,.46,1,.047)

func _diner_lot():
	_at(0,0)
	# Original 5.65 m driveway serves the four spaces at the rear. One
	# extra pair at right angles, a striped access aisle and a sidewalk.
	a._car(522.74,425.4,.012,0.,"8e4237")
	a._car(528.29,425.28,.012,178.,"b49c74",2)
	a._slab(526.72,533.,429.,438.12,"77736e",.032)
	for z in [430.15,433.02,435.89,437.99]:
		p.box(529.92,.039,z,5.82,.008,.105,Trim)
	for i in 7:p.box(527.87+i*.71,.042,436.91,.094,.008,2.14,"e3b44e",-.52)
	for z in [431.59,434.48]:
		p.box(532.11,.116,z,.223,.171,1.92,"c0b89e")
	a._car(529.7,434.46,.033,90.,"815437",2)
	a._slab(526.8,533.,440.03,444.17,"b2a891",.03)
	a._walk(519.28,520.31,428.,443.,true)
	# Keep the west bay's entry clear, with a break between the two rows.
	for i in 4:p.box(523.56,.026,441.14+.59*i,4.06,.01,.178,"cfc6a9")
	a._walk(533.,534.81,428.,444.17,true)
	a._walk(527.,533.,438.16,440.03)
	_at(530.4,441.9,.026)
	Walk.bench(p)
	_at(532.1,441.87,.026)
	Walk.newsrack(p,true)
	_planter(530.45,440.65,3.25,.81,1)
	_planter(535.64,442.47,1.42,1.17,0)
	_tree(536.35,437.35,7.5,3)
	# A two-sided sign marks the turn before the corner.
	_at(535.75,430.77)
	p.wall(0,1.05,0,.2,2.11,.2)
	p.box(0,1.11,0,.097,2.22,.097,"747d75")
	p.box(0,1.89,0,.933,.966,.111,Trim)
	p.box(0,1.89,0,.826,.879,.127,Green)
	Letter.letter(p,"P",Vector3(0,1.91,.079),.018,Trim)

func _green():
	# Former left-over triangle at the southwest of the crossroads.
	# The pocket garden is visible at shoe height from either approach.
	_at(0,0)
	a._walk(520.,536.9,455.83,458.12)
	a._walk(536.9,538.17,455.83,463.12,true)
	a._slab(525.2,536.9,458.12,462.86,"a87958",.024)
	for j in 6:p.box(531.05,.026,458.49+j*.791,11.62,.007,.023,"815c47")
	_tree(523.5,459.61,8.1,2)
	_at(526.83,459.13,.024,180.)
	Walk.bench(p)
	_at(535.91,460.48,.024,-90.)
	Walk.bench(p)
	# Stone plinth and painted town name. Orient the principal face to
	# the south-east play camera, with a second face towards the road.
	_at(531.14,460.96,.024)
	p.wall(0,.987,0,5.06,1.976,.748)
	p.shade(0,0,5.15,.89,.64,.7)
	p.box(0,.155,0,5.36,.31,1.024,"766552")
	p.box(0,.394,0,5.16,.216,.904,"c3aa84")
	for x in [-2.28,2.28]:
		for i in 6:
			p.box(x,.643+.258*i,0,.59,.253,.777,"9f694f" if i%2 else "995b42")
			p.box(x,.642+.258*i,.393,.017,.234,.019,"c8926b")
		p.box(x,2.115,0,.747,.14,.873,"d3bc96")
	p.box(0,1.289,0,4.11,1.493,.338,"214940")
	for y in [.594,1.989]:p.box(0,y,0,4.12,.091,.392,"c69957")
	for i in 2:
		Letter.letter(p,"SYCAMORE",Vector3(0,1.567,.182),.0146,Trim)
		Letter.letter(p,"F O R K",Vector3(0,.961,.182),.0123,"ebba66")
		p.frame=p.frame.rotated_local(Vector3.UP,PI)
	_planter(531.14,460.05,4.88,.793,1)
	_planter(531.14,461.85,5.05,.855,0)
	_planter(523.4,457.34,2.71,.93,3)
	_planter(552.04,457.3,3.12,.94,3)
	_at(555.9,457.27)
	a._walk(-2.18,3.52,-1.44,1.42)
	_at(556.52,457.89,.034,180.)
	Walk.bench(p)
	_tree(561.1,458.81,7.4,4)
	# Low split rail on the motel's west lawn. The hydrant remains clear.
	for i in 5:
		var x=564.12+i*2.17
		_at(x,457.2)
		p.box(0,.58,0,.158,1.16,.158,"88613d")
		p.box(0,1.16,0,.171,.044,.171,"b89060")
		if i<4:
			for y in [.421,.842]:p.box(1.085,y,0,2.16,.128,.079,"a87948")
	_at(568.46,457.2)
	p.wall(0,.48,0,8.8,.96,.163)
	for i in 9:
		Beds.tuft(p,-35.66+i*.96,6.61,.64*i,i%3,.012)

func _station():
	# The through lane to the west of the pumps stays clear. Provide a
	# staffed service pocket for travellers beyond the existing dispenser.
	_at(0,0)
	a._slab(560.82,570.51,422.,439.1,"7a7771",.013)
	a._slab(559.8,570.2,438.98,444.19,"aca289",.021)
	a._slab(575.82,580.52,442.,444.19,"afa490",.024)
	# Keep the centre bay open as the shop crossing. Link the walk on the
	# west side to the storefront across the delivery drive.
	a._car(597.75,430.29,.042,178.,"964737",1)
	for i in 7:
		p.box(592.,.055,427.46+.731*i,2.26,.013,.311,"e8d5a2")
	for i in 16:
		p.box(570.09+.796*i,.029,427.32,.348,.012,1.92,"ded0af")
	a._walk(582.55,583.96,426.89,432.29,true,.077)
	a._slab(580.4,583.96,425.83,426.87,"b8ab98",.081)
	for side in [-1,1]:
		p.box(592.+side*1.09,.084,433.06,.145,.012,1.74,"deae54")
	for x in [584.18,599.83]:
		_at(x,426.73,.132)
		Walk.newsrack(p,x<592.)
	_at(0,0)
	a._walk(559.05,560.82,422.,444.18,true)
	a._walk(560.82,569.7,439.14,441.)
	for j in 5:
		p.box(564.42,.021,423.08+2.84*j,5.45,.01,.095,Trim)
		if j<4:p.box(562.08,.084,424.5+2.84*j,.196,.14,1.92,"bcae93")
	a._car(564.47,424.52,.013,-90.,"a8aa8e",1)
	a._car(564.55,430.24,.013,89.,"764440",2)
	# Connected apron, concrete joints and slim rubber tyre tracks.
	for x in [573.,609.86]:
		a._slab(x-2.82,x+2.82,443.8,446.03,"a59d8c",.046)
		for i in 4:p.box(x+(i-1.5)*1.23,.049,444.98,.022,.009,1.91,"766f61")
		for dx in [-.89,.89]:
			p.box(x+dx,.051,444.99,.35,.008,1.85,"988f7d")
		for dx in [-2.55,2.55]:
			_at(x+dx,443.3,.023)
			_bollard()
		_at(0,0)
	a._slab(580.4,603.6,445.17,446.03,"a69d8b",.026)
	for i in 11:p.box(581.55+2.09*i,.032,445.68,.031,.012,.63,"867c6f")
	# Side stop for motorists, facing Mill Road.
	a._slab(561.,568.96,441.,444.17,"a9a293",.028)
	_at(566.1,441.73,.028)
	_phone()
	_at(567.41,441.74,.028)
	Walk.newsrack(p,false)
	_at(563.71,441.74,.028)
	Walk.bench(p)
	_tree(563.34,437.41,6.75,3)
	_planter(569.15,442.88,1.33,1.76,0)
	_planter(562.11,442.2,1.13,1.94,1)
	_planter(578.32,443.17,3.11,1.06,3)
	_planter(605.24,443.17,2.27,1.12,0)
	_at(576.85,442.03)
	_service_sign()
	_at(0,0)
	_drain(568.,446.34)
	_drain(604.93,446.34)
	# Across from the pumps, the motel's low roadside boundary ends before
	# the actual driveway, with a small wayfinding sign at the verge.
	_at(587.4,457.64,0.,-8.)
	for x in [-1.44,1.44]:
		p.box(x,.88,0,.19,1.76,.192,"764938")
		p.box(x,1.83,0,.235,.14,.237,Trim)
	p.box(0,1.1,0,3.39,1.13,.159,"e3b269")
	p.box(0,1.1,0,3.265,1.007,.183,Green)
	p.wall(0,.85,0,3.39,1.7,.188)
	for i in 2:
		Letter.letter(p,"PINE HOLLOW",Vector3(0,1.295,.104),.0092,Trim)
		Letter.letter(p,"MOTEL",Vector3(0,.878,.104),.012,"f4c46c")
		p.frame=p.frame.rotated_local(Vector3.UP,PI)
	_planter(587.36,456.79,3.64,.744,2)
	_tree(581.1,458.85,8.1,3)
	_tree(596.72,459.28,7.7,2)
	_planter(577.68,457.28,3.69,.883,1)
	_planter(599.28,457.16,2.74,.901,0)
	for x in [583.,591.,594.]:
		_at(x,458.)
		p.box(0,.31,0,2.43,.62,.952,"395932")
		p.box(0,.656,0,2.28,.155,.897,"678137")
		p.wall(0,.363,0,2.35,.726,.9)

func _bollard():
	p.box(0,.078,0,.294,.156,.294,"757066")
	p.box(0,.565,0,.143,.98,.143,"e5a436")
	p.box(0,.912,0,.155,.121,.155,"fff0c3")
	p.box(0,1.078,0,.12,.045,.12,"ad722b")
	p.wall(0,.525,0,.168,1.05,.168)

func _service_sign():
	p.box(0,.982,0,.115,1.964,.11,Steel)
	p.box(0,.085,0,.55,.17,.51,"766e63")
	p.box(0,1.81,0,1.74,1.254,.112,Trim)
	p.box(0,2.08,0,1.645,.621,.137,Red)
	p.box(0,1.494,0,1.645,.495,.137,"264865")
	Letter.letter(p,"BAIT",Vector3(0,2.08,.078),.0127,Trim)
	Letter.letter(p,"& ICE",Vector3(0,1.494,.078),.0106,Trim)
	p.wall(0,1.08,0,.22,2.16,.22)

func _phone():
	p.wall(0,1.09,0,1.,2.18,.67)
	p.box(0,.089,0,.773,.178,.612,"828476")
	p.box(0,1.04,-.18,.27,1.96,.238,Steel)
	p.box(0,1.414,-.108,.843,1.32,.089,"295379")
	for s in [-1,1]:
		p.box(s*.421,1.391,.14,.057,1.276,.593,"315a7f")
		p.box(s*.421,1.391,.445,.067,1.28,.031,"c1bfb3")
	p.box(0,2.14,.126,.953,.286,.717,"23528a")
	Letter.letter(p,"Phone",Vector3(0,2.143,.493),.007,Trim)
	p.box(0,1.389,.036,.537,.946,.228,"a1a39a")
	p.box(0,1.35,.162,.42,.436,.041,Steel)
	for i in 3:
		for j in 4:p.box(.089*i-.037,1.482-.089*j,.192,.06,.059,.024,"c7c6af")
	p.box(-.233,1.428,.233,.065,.427,.104,"222729")
	for y in [1.23,1.63]:p.box(-.232,y,.286,.116,.124,.139,"222729")

