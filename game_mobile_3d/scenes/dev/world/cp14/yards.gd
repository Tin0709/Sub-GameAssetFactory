extends RefCounted
## CP14. Local +Z faces the street. Each address owns its composition,
## independent of lot iteration order, streaming, and the outbreak switch.
## The three Main Street pilot lots remain in oak_fronts.
const Garden=preload("garden.gd")
const W=Garden.IVORY
const V=Garden.VIOLET
const C=Garden.CORAL
const Y="ffce64"
const R="ee8399"
var p
var g
var picket=preload("oak_fronts.gd").new()
var walk_x

func build(street,layout,garden):
	p=street.p
	g=garden
	picket.p=p
	var saved=p.frame
	for lot in layout.buildings:
		if lot.cat!="house" and lot.id!="SF-10":continue
		if lot.id in ["Oak-1","Oak-2","Oak-3"] or p.settlement.garden_enabled(lot.id):continue
		street._site(lot.id)
		walk_x=street.buildings[lot.id].entrance
		_plant(lot.id)
		_side_yard(lot.id)
	p.frame=saved

func _hedge(x,z,w,h=.76,flowers="",along=false):
	g.hedge(p,x,z,w,.78,h,along,flowers)

func _bush(x,z,flowers="",size=1.):
	g.shrub(p,x,z,1.32*size,.96*size,flowers)

func _spire(x,z,h=1.8):
	g.shrub(p,x,z,h*.69,h,"",0.,true)

func _border(x,z,w,flowers):
	p.patch(x,z,w,.88,"785336",.014)
	g.bed(p,x,z,w,.8,.03,flowers)

func _box(x,z,w,flowers):
	# Cedar beds with dark end grain, corner stakes and a soil inset.
	p.wall(x,.16,z,w,.32,.99)
	p.shade(x,z,w,1.,.24,.63)
	p.box(x,.14,z,w-.12,.28,.91,"654331")
	for s in [-1,1]:
		for y in [.087,.24]:
			var wood="936340" if y<.2 else "b77d4b"
			p.box(x,y,z+.49*s,w,.14,.08,wood)
			p.box(x+(w*.5-.04)*s,y,z,.08,.14,.9,wood)
		for t in [-1,1]:
			p.box(x+(w*.5-.13)*s,.19,z+.53*t,.11,.38,.09,"7c4d30")
	g.bed(p,x,z,w-.2,.8,.29,flowers)

func _rail(a,b,z):
	var count=ceili((b-a)/2.3)
	p.wall((a+b)*.5,.48,z,b-a,.96,.16)
	for i in count+1:
		var x=lerpf(a,b,float(i)/count)
		p.box(x,.53,z,.17,1.06,.17,"795437")
		p.box(x,1.074,z,.17,.028,.17,"ac8258")
		p.shade(x,z,.2,.2,.37,.7)
	for y in [.38,.8]:
		p.box((a+b)*.5,y,z+.11,b-a,.139,.078,"ae7745" if y>.5 else "97633d")

func _seat(x,z):
	# Three worn flagstones under the bench. A lateral path stops
	# just short of the existing front walk, leaving the gate clear.
	for i in 3:
		p.patch(x+(i-1)*.8,z+.23,.78,1.47,["b2a18c","c9b99d","c1b39c"][i],.021)
	var gap=walk_x-.87-(x+1.2)
	var count=maxi(1,roundi(gap/.77))
	for i in count:
		p.patch(x+1.2+gap*(i+.5)/count,z+.5+.06*(i%2),gap/count*.84,.78,"baab92",.018)
	var saved=p.frame
	p.frame=saved.translated_local(Vector3(x,.021,z))
	preload("../mill_sidewalk.gd").bench(p)
	p.frame=saved

func _bath(x,z,flowers):
	p.shade(x,z,.65,.65,.45,.8)
	p.wall(x,.51,z,.68,1.,.68)
	p.box(x,.1,z,.64,.2,.64,"938b7c")
	p.box(x,.49,z,.28,.58,.28,"c1b7a4")
	p.box(x,.8,z,.58,.13,.58,"a29a8b")
	p.box(x,.93,z,.85,.14,.85,"dfd1b8")
	p.box(x,1.01,z,.68,.02,.68,"699699")
	for i in 8:
		var a=TAU*i/8
		_bush(x+1.19*cos(a),z+1.13*sin(a),flowers if i%2 else "",.59+.08*cos(3*a))

func _nest(x,z):
	# Small bluebird box on a cedar post.
	p.shade(x,z,.22,.22,.36,.86)
	p.box(x,.7,z,.115,1.4,.115,"90603d")
	p.box(x,1.54,z,.36,.46,.34,"d7ad69")
	p.box(x,1.59,z+.18,.119,.12,.026,"322820")
	p.box(x,1.46,z+.223,.049,.048,.117,"714e35")
	for i in 3:p.box(x,1.79+i*.07,z,.57-.15*i,.071,.49,"914733")
	g.fern(p,x+.39,z+.17)

func _bank(cx,cz,tone,angle=0.):
	var saved=p.frame
	p.frame=saved.translated_local(Vector3(cx,0.,cz)).rotated_local(Vector3.UP,angle)
	p.patch(-.12,-.22,2.28,1.24,"796049",.015)
	# Irregular shade garden. Ferns soften the feet of the rock shelf.
	p.box(-.12,.19,-.18,1.03,.38,.86,"8a8572",.14)
	if angle>=0.:p.box(.4,.12,.23,.68,.24,.62,"a69a81",-.29)
	g.fern(p,-.69,.41)
	g.fern(p,.81,-.45)
	_bush(-.75,-.8,tone,1.08)
	_bush(.18,-.87,"",.7)
	p.frame=saved

func _plant(id):
	match id:
		"Mill-0":
			picket._pickets(-8.,-1.73,15.6)
			picket._pickets(1.15,4.04,15.6)
			_border(-4.88,16.28,5.86,R)
			_hedge(-7.62,10.91,7.85,1.1,"",true)
			_bush(-2.57,14.43,W)
			_spire(2.42,8.23)
			_bush(3.5,8.63,R,.76)
		"Mill-1":
			_seat(-5.37,10.35)
			_hedge(-5.5,9.25,3.66,1.24,W)
			_spire(-7.32,10.7,2.04)
			_bank(-4.62,15.55,V)
			_box(2.82,12.34,2.03,V)
		"Mill-2":
			# Two paths of cut privet with an open cross aisle.
			for s in [-1,1]:
				_hedge(s*1.82,12.02,4.7,.61,"",true)
				_spire(s*1.82,8.39,1.56)
				_bush(s*1.82,15.73,C,.86)
			_bath(-5.28,12.46,W)
		"Mill-3":
			_rail(-8.3,-2.09,15.43)
			_border(-6.5,14.61,3.64,Y)
			_nest(-3.09,14.54)
			_bush(-6.31,8.82,C,1.3)
			g.fern(p,-5.06,9.27)
			_hedge(2.99,10.27,3.84,.86,C,true)
		"Mill-4":
			_hedge(-4.83,15.8,6.36,1.04,W)
			_hedge(-7.59,12.44,5.78,1.04,"",true)
			_box(-5.16,8.13,3.55,R)
			_box(-4.6,9.8,2.43,W)
			_bank(3.12,11.93,R)
		"Laurel-0":
			_bath(-4.04,15.24,V)
			_hedge(-7.31,12.15,9.15,1.16,"",true)
			_hedge(-4.07,19.46,4.31,.65,V)
			_hedge(2.83,19.46,2.33,.65)
			_spire(3.33,9.5,2.17)
			_border(3.18,10.72,2.35,W)
		"Laurel-1":
			picket._pickets(-7.84,-1.58,19.82)
			_border(-4.71,20.48,5.88,C)
			_spire(-6.54,17.81,2.21)
			_bush(-5.48,18.35,W,.91)
			_seat(-5.02,11.16)
			_border(-5.01,10.13,3.4,C)
			_nest(2.65,15.13)
			_bush(3.55,14.37,W)
		"Laurel-2":
			_box(-5.69,9.44,3.22,V)
			_box(-5.69,11.35,3.22,Y)
			_box(-5.69,13.26,3.22,W)
			_rail(-7.47,-3.95,15.16)
			_hedge(-2.41,17.55,4.75,.84,W,true)
			_hedge(2.21,13.65,9.59,.59,"",true)
			_bush(2.25,19.68,V)
		"Laurel-3":
			_bank(-5.42,9.5,C)
			_hedge(-5.47,15.85,4.4,1.16)
			_seat(-5.81,17.04)
			_bush(-3.91,16.93,C,.91)
			_nest(-6.87,18.26)
			_border(3.04,9.25,1.95,Y)
			_bush(2.54,19.7,"",1.24)
		"Laurel-4":
			_spire(-5.45,9.16,2.44)
			_spire(-6.76,10.39,1.71)
			_bush(-4.34,9.75,V)
			_hedge(-6.74,16.1,7.1,.84,W,true)
			_hedge(-4.25,20.07,5.74,.84,W)
			picket._pickets(1.36,4.1,19.91)
			_drift(3.11,15.24,V,1.52)
		"Oak-4":
			_hedge(-4.95,13.33,5.8,.71,C)
			_border(-4.85,12.33,4.23,W)
			_bush(-2.5,8.61,C,1.2)
			_spire(2.59,9.4)
			g.fern(p,3.4,9.92)
		"Oak-5":
			_bank(-6.08,9.18,W)
			_rail(-7.71,-3.1,13.44)
			_nest(-4.44,12.34)
			_drift(2.98,11.1,Y,-1.3)
		"Oak-6":
			picket._pickets(-7.75,-1.37,13.41)
			picket._pickets(1.64,3.92,13.41)
			_border(-4.57,12.74,5.87,V)
			_box(3.05,9.06,2.29,R)
			_hedge(-6.88,8.26,6.49,1.24,"",true)
		"Elm-0":
			_box(-4.71,9.78,4.99,R)
			_bush(-7.75,9.03,W)
			_spire(2.31,8.23,1.65)
		"Elm-1":
			_hedge(-6.81,8.35,4.51,1.02,W,true)
			_hedge(-4.21,10.22,4.06,.62)
			_border(2.92,8.31,2.24,C)
		"Elm-2":
			_bank(-5.27,9.68,V)
			_nest(-3.03,9.03)
			_bush(2.15,8.82,W,.89)
		"Elm-3":
			picket._pickets(-7.83,-1.42,10.91)
			_border(-4.6,10.23,5.86,Y)
			_hedge(2.88,8.9,2.07,.77,W)
			_spire(-6.38,7.75)
		"Elm-4":
			_bush(-6.55,8.01,C,1.17)
			_bush(-5.38,8.75,W,.81)
			_bush(-4.39,8.43,C,.66)
			g.fern(p,-7.36,9.03)
			_box(2.51,8.54,1.74,C)
		"Elm-5":
			_rail(-7.95,-3.57,9.72)
			_border(-6.21,8.95,3.37,V)
			_spire(-2.51,8.06,1.57)
			_spire(2.85,8.06,1.57)
		"Elm-6":
			_hedge(-5.99,9.21,3.67,.91,R)
			_box(-2.88,8.53,1.65,W)
			_bush(2.54,8.99,R,1.07)
		"Elm-7":
			_seat(-5.26,8.57)
			_spire(-7.02,8.79,2.04)
			_bush(-3.77,7.72,V,.86)
			_hedge(2.89,7.73,2.61,.52)
		"Elm-8":
			# Long side garden, with a sheltered seat by the street.
			_hedge(-7.81,12.25,13.53,1.05,"",true)
			_box(-5.58,9.21,2.34,C)
			_box(-5.58,11.16,2.34,Y)
			_seat(-5.4,15.57)
			_bush(-3.74,14.81,W,1.25)
			_border(-4.89,18.88,5.38,C)
			_spire(2.65,17.44,1.81)
			_spire(2.65,12.29,1.45)
		"Elm-9":
			_bath(-4.86,11.61,R)
			_nest(-7.13,12.41)
			picket._pickets(-8.07,-1.46,17.79)
			picket._pickets(1.63,4.15,17.79)
			_border(2.95,17.12,2.27,R)
			_hedge(-5.82,16.73,4.2,.72,W)
			_bank(3.18,10.42,W,-1.21)
		"Park-1":
			_hedge(-4.83,15.12,6.03,.74)
			_hedge(-2.24,12.37,4.39,.74,"",true)
			_border(-5.32,14.08,3.86,V)
			_spire(-6.74,8.4,2.16)
			_box(2.79,11.65,2.32,V)
		"Park-2":
			_bank(-5.23,9.67,Y)
			_drift(-6.4,14.24,C,.52)
			_nest(-4.84,13.04)
			_bush(2.74,12.02,C,1.31)
			g.fern(p,2.26,13.19)
		"Park-3":
			picket._pickets(-8.24,-2.11,15.38)
			_border(-5.16,14.68,5.84,W)
			_seat(-4.61,9.44)
			_bush(-6.44,9.72,R)
			_hedge(2.64,10.71,5.12,.82,R,true)
		"Park-4":
			_spire(-7.21,11.13,2.21)
			_spire(-6.47,12.52,1.73)
			_spire(-7.15,13.86,1.37)
			_rail(-7.68,-2.31,15.41)
			_box(-3.84,14.43,2.72,C)
			_box(3.12,8.33,2.54,Y)
			_bush(3.45,13.44,W)
		"Six-1":
			_border(-5.54,8.83,4.59,Y)
			_bush(-7.37,10.49,W,1.19)
			g.fern(p,-6.24,10.87)
			_hedge(-4.49,13.12,4.65,.66,W)
			_nest(2.34,10.28)
		"Six-2":
			_bath(-5.46,10.82,C)
			_spire(-7.36,8.81,2.12)
			_spire(-7.36,12.85,2.12)
			_border(3.14,9.57,2.59,C)
		"Six-3":
			_rail(-8.28,-1.73,13.22)
			_rail(1.76,3.88,13.22)
			_hedge(-7.45,8.68,7.46,1.14,"",true)
			_box(-5.23,8.84,2.86,V)
			_bush(-2.47,12.13,W)
			_bush(2.54,12.13,V)
		"Six-4":
			_bank(-6.63,12.04,R)
			_border(-4.35,8.76,4.22,R)
			_hedge(2.82,10.34,3.7,.78,W,true)
		"SF-01":
			_hedge(-5.46,13.37,5.26,.85,W)
			_box(-5.62,9.85,3.41,Y)
			_spire(2.68,9.69,1.91)
			_bush(3.35,10.47,Y,.85)
		"SF-02":
			_nest(-6.91,10.97)
			_bank(-4.98,12.58,V)
			_bush(-2.29,9.16,W)
			_border(2.87,11.93,1.77,V)
		"SF-03":
			picket._pickets(-7.58,-1.87,12.74)
			_border(-4.75,12.,5.33,C)
			_spire(-6.58,9.64,1.87)
			_hedge(3.14,11.6,2.98,.64,"",true)
		"Ridge-6":
			_rail(-10.5,-4.74,13.68)
			_bank(-7.14,12.61,W)
			_nest(-4.03,9.34)
			_bush(2.45,9.13,C,1.23)
			g.fern(p,3.6,9.51)
		"Ridge-7":
			_hedge(-8.82,11.89,9.11,1.06,W,true)
			_seat(-6.55,12.8)
			_spire(-6.35,11.31,2.3)
			_bank(-5.32,19.55,V,-.54)
			_rail(-10.35,-3.37,21.53)
			_nest(-8.85,20.54)
			_border(3.26,10.36,2.44,V)
		"Ridge-0":
			_box(-4.58,9.28,3.88,Y)
			_bush(-2.51,11.21,W,1.21)
			_rail(2.14,9.42,16.12)
			_bank(4.55,14.92,Y)
			_spire(7.15,14.67,2.54)
		"Ridge-1":
			_drift(-5.27,9.51,V,-.9)
			_bank(6.81,12.21,W,2.19)
			_nest(5.04,13.24)
			_spire(8.47,11.31,2.4)
			_bush(2.76,9.22,V)
		"Ridge-2":
			_bath(-5.36,11.32,W)
			_hedge(-8.36,11.63,7.86,1.17,"",true)
			_rail(-8.92,-3.27,16.75)
			_border(-6.93,15.94,3.81,R)
			_box(3.1,9.84,2.47,R)
		"Ridge-3":
			_rail(-8.93,-2.41,11.55)
			_border(-6.65,10.71,4.22,Y)
			_bush(-3.14,10.48,C)
			_box(3.88,9.25,3.85,Y)
			_drift(6.84,10.32,C,1.62)
		"Ridge-4":
			_seat(-5.46,10.75)
			_spire(-7.74,9.05,2.26)
			_nest(-6.18,9.13)
			_bank(-4.64,14.42,C,2.91)
			_bush(2.14,8.17,W)
		"Ridge-5":
			_rail(2.18,9.82,17.89)
			_box(4.86,16.94,3.85,V)
			_bank(8.5,16.29,W,1.38)
			_bank(-5.88,9.92,V)
			_hedge(-6.48,15.55,5.78,.82,W)
			_nest(-4.07,14.4)
		"SF-10":
			# Leave the equipment lane east of the steps and the dirt
			# approach to the west wide open for the farm truck.
			_rail(-8.28,-3.28,12.58)
			_box(-6.54,11.53,2.74,Y)
			_box(-3.69,9.93,2.37,C)
			_nest(-3.97,11.65)
			_hedge(4.65,11.33,5.46,.69,"",true)
			_border(2.93,13.72,2.14,W)
			_bush(2.82,9.62,C,1.21)
		_:
			push_warning("CP14 garden plan missing for "+id)

func _tree(x,z,h,kind):
	# In the grove's world frame, not the building's local frame.
	var root=p.frame*Vector3(x,0.,z)
	root.y=p.terrain.ground(root.x,root.z)-.055
	p.terrain.flora.street_tree(root,h,.86,kind==0,kind)
	p.wall(x,1.82,z,.38,3.64,.38)
	p.shade(x,z,.51,.51,1.23,.86)

func _drift(x,z,tone,angle=0.):
	# A layered, asymmetric planted edge, viewed from either side.
	var saved=p.frame
	p.frame=saved.translated_local(Vector3(x,0.,z)).rotated_local(Vector3.UP,angle)
	p.patch(-.32,0.,2.58,1.04,"705035",.015)
	p.patch(.48,.44,1.56,.71,"806045",.019)
	_bush(-.71,-.05,tone,1.12)
	_bush(.37,.26,"",.86)
	g.fern(p,1.2,.52)
	g.fern(p,-1.39,.63)
	g.bed(p,.88,-.33,1.3,.58,.025,tone)
	p.frame=saved

func _screen(x,z,length,tone):
	_hedge(x,z,length,1.21,tone,true)
	_spire(x,z-length*.5-.84,1.96)

func _side_yard(id):
	# Rear setback on Oak, Park and Elm is only 12 metres. Keep the
	# centre line to the rear door and the existing play/utility bays free.
	match id:
		"Mill-0":
			_tree(5.7,-11.7,4.3,0)
			_drift(4.5,-10.81,W,.42)
			_screen(-7.83,-8.82,8.43,"")
			_box(-2.21,-10.22,3.09,R)
		"Mill-1":
			_hedge(5.,-13.15,7.3,.79,V)
			_drift(6.46,-6.83,V)
			_rail(-8.42,-3.84,-14.33)
		"Mill-2":
			_tree(-6.85,-10.92,6.45,3)
			_rail(1.82,7.32,-11.72)
			_border(4.42,-12.42,4.74,Y)
			_bank(-4.7,-12.25,W,.96)
			_drift(-6.69,8.88,C)
		"Mill-3":
			_box(4.82,-10.21,3.54,Y)
			_drift(-6.72,-11.45,C,.87)
			_hedge(-6.12,-14.51,5.41,.76)
		"Mill-4":
			_box(-3.56,-8.01,3.7,V)
			_nest(-6.47,-8.6)
			_screen(7.93,-9.92,7.12,W)
			_tree(4.91,-11.19,4.48,0)
		"Laurel-0":
			_rail(-7.74,-2.69,-13.58)
			_drift(-6.23,-12.61,V)
			_box(5.71,-8.69,3.54,W)
			_box(5.71,-10.55,3.54,Y)
		"Laurel-1":
			_tree(-5.93,-10.99,4.91,0)
			_tree(-2.2,-13.93,4.1,0)
			_screen(7.24,-9.23,8.92,R)
			_bush(-5.21,-9.42,R)
		"Laurel-2":
			_hedge(-4.81,-12.81,5.02,.67,Y)
			_nest(-7.09,-11.66)
			_drift(5.56,-9.84,V,1.3)
		"Laurel-3":
			_bath(4.36,-11.76,Y)
			_rail(-7.46,-2.35,-11.42)
			_box(-5.13,-12.5,3.67,C)
		"Laurel-4":
			_screen(-7.32,-8.22,9.61,V)
			_drift(-4.66,-13.64,W)
			_tree(4.82,-10.09,6.2,4)
		"Oak-4":
			_screen(7.96,-4.43,8.77,"")
			_drift(4.53,-8.14,C,.4)
			_border(2.93,12.49,2.15,Y)
		"Oak-5":
			_box(-5.26,-7.53,3.25,W)
			_hedge(-7.64,-4.3,9.13,.88,"",true)
			_spire(-7.47,6.36)
		"Oak-6":
			_rail(2.92,7.4,-10.45)
			_border(5.03,-9.68,4.02,R)
			_bush(-5.94,-8.6,W)
		"Elm-0":
			_drift(-6.04,-8.65,R)
			_hedge(-7.95,-2.54,7.8,.92,"",true)
		"Elm-1":
			_box(4.01,-7.52,2.93,Y)
			_spire(6.49,-8.22,1.88)
			_bush(-2.53,7.61,W)
		"Elm-2":
			_screen(7.19,-4.41,8.91,W)
			_border(-6.32,-8.64,2.77,V)
			_spire(-6.91,7.29,1.62)
		"Elm-3":
			_nest(-5.9,-7.78)
			_hedge(-3.94,-9.32,4.61,.81,Y)
			_bush(5.96,-7.39,W)
		"Elm-4":
			_drift(5.45,-8.15,C,2.5)
			_rail(-6.78,-2.34,-9.86)
		"Elm-5":
			_box(3.79,-7.85,3.55,V)
			_hedge(8.1,-4.74,8.22,.86,V,true)
		"Elm-6":
			_rail(3.86,7.51,-10.83)
			_nest(5.83,-9.29)
			_bush(-6.31,-7.86,R,1.26)
		"Elm-7":
			_hedge(-4.63,-8.61,6.38,.91,W)
			_bank(-5.84,-6.64,V,2.9)
		"Elm-8":
			_drift(5.28,-8.26,Y)
			_spire(7.21,-7.63)
			_hedge(4.05,15.45,6.41,.61,"",true)
		"Elm-9":
			_hedge(7.63,-3.78,10.06,1.18,"",true)
			_box(4.31,-8.4,3.24,R)
			_box(3.39,-10.17,2.19,W)
		"Park-1":
			_drift(4.93,-9.05,W)
			_rail(2.21,7.41,-10.63)
			_spire(3.86,8.13,1.57)
		"Park-2":
			_box(4.3,-7.92,3.24,Y)
			_screen(-7.44,-3.03,10.2,"")
			_border(2.75,8.28,2.35,Y)
		"Park-3":
			_tree(5.2,-8.18,4.65,0)
			_hedge(5.31,-10.51,5.49,.86,R)
			_nest(-6.8,-7.91)
		"Park-4":
			_drift(-5.74,-8.01,C,.81)
			_border(3.45,-9.56,4.46,Y)
		"Six-1":
			_rail(1.93,7.36,-10.58)
			_bush(5.74,-9.21,Y,1.24)
			_box(-4.5,-8.58,3.24,W)
		"Six-2":
			_drift(4.75,-7.46,C,2.45)
			_hedge(-4.75,-9.41,5.03,.74,W)
		"Six-3":
			_box(3.98,-8.17,3.61,V)
			_screen(-7.55,-2.11,11.59,V)
		"Six-4":
			_tree(-7.12,-7.65,4.17,0)
			_bank(4.27,-8.53,W,.47)
			_bush(-2.33,12.23,R,1.06)
		"SF-01":
			_bush(-6.32,-7.12,W,.84)
			_hedge(-7.44,6.06,7.63,1.12,"",true)
		"SF-02":
			_spire(-6.52,-6.62,1.76)
			_bush(-5.63,-7.18,V,.76)
			_hedge(-5.15,14.02,5.47,.67)
		"SF-03":
			_border(-3.73,-7.46,3.21,C)
			_spire(-6.3,-6.83)
			_drift(-4.7,8.64,W)
		"Ridge-6":
			_tree(-10.64,8.09,7.62,2)
			_tree(9.46,-8.7,6.24,4)
			_drift(7.78,-9.78,C)
			_rail(-9.32,-1.92,-12.26)
			_bank(-7.6,-10.57,W,2.8)
		"Ridge-7":
			_tree(-10.86,17.52,8.52,3)
			_tree(8.86,21.71,6.62,4)
			_spire(-5.36,-8.93,2.51)
			_drift(-6.94,-10.12,Y,1.1)
			_hedge(6.26,-12.82,6.51,.86)
		"Ridge-0":
			_tree(10.88,11.09,7.58,4)
			_tree(-9.15,-11.08,5.04,0)
			_tree(-5.22,-13.83,4.35,0)
			_border(-6.35,-10.48,3.72,Y)
			_rail(2.14,10.,-13.76)
			_drift(5.39,9.33,W)
		"Ridge-1":
			_tree(11.48,8.36,8.85,2)
			_tree(-10.67,-8.58,7.6,5)
			_box(-5.35,-11.34,3.67,W)
			_hedge(8.21,-12.56,6.36,1.13,V)
			_drift(7.32,-9.37,V)
		"Ridge-2":
			_tree(-11.86,12.05,8.59,3)
			_tree(8.51,-9.66,4.29,0)
			_screen(-9.93,-6.71,11.62,"")
			_drift(-6.4,-8.96,R,2.89)
			_box(-4.64,-12.05,3.15,W)
		"Ridge-3":
			_tree(-9.27,7.67,5.08,0)
			_tree(10.46,8.73,4.47,0)
			_rail(-10.22,-2.25,-13.72)
			_box(-5.71,-9.12,4.82,C)
			_box(-5.71,-11.27,4.82,Y)
			_bank(7.09,-11.14,Y,-.6)
		"Ridge-4":
			_tree(-9.65,9.47,6.4,2)
			_tree(11.14,-7.25,7.49,4)
			_hedge(-4.92,-11.36,6.82,.82)
			_bath(5.24,-10.51,C)
			_nest(-7.8,-9.74)
		"Ridge-5":
			_tree(10.26,13.25,8.44,2)
			_tree(-10.87,7.73,5.45,0)
			_tree(8.62,-13.06,4.65,0)
			_rail(-9.2,-1.73,-13.3)
			_border(-6.36,-12.55,4.39,V)
			_drift(5.18,-9.21,C)
		"SF-10":
			_drift(-7.26,-7.56,Y,1.91)
			_bush(4.61,-8.42,W)
			_bush(4.52,-10.03,C,1.18)
