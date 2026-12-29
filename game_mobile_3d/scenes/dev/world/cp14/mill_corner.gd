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
			Rect2i(529,454,9,4),Rect2i(560,437,12,9),Rect2i(570,454,35,5)]:
		_clear(rect)
	_intersection()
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

