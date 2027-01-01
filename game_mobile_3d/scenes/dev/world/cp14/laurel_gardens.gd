extends "yard_plot.gd"
## Laurel Lane. Long front gardens, quieter than Mill. Half-hidden routes
## to the back let Jade discover the households away from the road.
func layout():
	match address:
		"Laurel-0":_lowe()
		"Laurel-1":_norton()
		"Laurel-2":_spence()
		"Laurel-3":_holt()
		"Laurel-4":_reed()
		_:assert(false,"Unknown Laurel address")

func _lowe():
	# The school librarian puts paperbacks out on a shaded cart after school.
	_front(1.68)
	_parking(-7.87,6.13,3.7,"948675")
	_post(-5.34,21.27,"3a5766")
	_link(10.19,-5.98,-.7,1.31)
	_pavers(4.91,19.94,4.97,4.43,"c1ab8b")
	_link(19.38,1.09,2.41,1.26)
	_tree(8.3,17.1,7.33)
	_bench(6.66,19.79,-1)
	_bookcart(4.21,18.64)
	_hedge(4.72,17.05,5.08,.99,V)
	_bush(8.39,18.8,W,1.43)
	_bush(-3.13,19.78,V,.91)
	_nest(-3.86,18.87)
	_spire(3.33,9.5,2.17)
	_border(3.18,10.72,2.35,W)
	_fence_x(9.55,-14.86,14.52)
	_path(7.59,-11.31,12.54,1.15)
	_link(13.19,1.12,8.17,1.25)
	_drift(5.23,9.39,Y)
	_link(-11.94,1.51,8.16,1.17)
	_path(2.18,-11.33,-8.6,1.33)
	_box(5.71,-8.69,2.78,W)
	_box(5.71,-10.55,2.78,Y)
	p.patch(-2.47,-9.45,4.54,5.47,"ad9470",.016)
	_tree(-7.51,-12.14,7.8)
	_rail(-9.43,-3.62,-15.78)
	_border(-6.24,-15.14,4.56,V)
	_bush(-6.67,-11.31,"",1.41)
	_fence_x(-9.27,-15.63,-4.39)
	_hedge(4.86,-15.68,7.72,1.1,W)
	_pot(3.84,-6.32,C)

func _bookcart(x,z):
	p.shade(x,z,2.14,.98,.65,.72)
	p.wall(x,.64,z,1.96,1.22,.88)
	for side in [-1,1]:
		for a in [-1,1]:
			p.box(x+side*.81,.164,z+a*.27,.113,.307,.26,"35403b")
		p.box(x+side*.936,.864,z,.104,1.23,.839,"346664")
	for y in [.31,.857,1.413]:p.box(x,y,z,2.06,.079,.862,"558585")
	p.box(x,.857,z-.387,1.83,1.13,.068,"254c52")
	for j in 2:
		for i in 12:
			var h=.28+.047*((7*i+j)%4)
			var xx=x+(i-5.5)*.142
			var yy=.35+j*.547
			var color=["b87242","835442","496874","d99959","763f43"][(3*i+j)%5]
			p.box(xx,yy+h*.5,z+.111,.134,h,.438,color)
			p.box(xx,yy+.071,z+.333,.096,.039,.017,"f4d7a1")

func _norton():
	# Breezeway ranch. A brick apron joins the carport to the stoop. The
	# front garden is divided by a staggered screen, not a straight chute.
	_parking(8.51,11.08,3.51,"a29788","47676a",17.42,true)
	_link(12.08,-.96,6.74,2.12,"ae7150")
	_path(3.98,13.16,verge,1.43,"ae7150")
	_post(5.87,21.16,"75503c")
	picket._pickets(-7.84,-1.58,19.82)
	_border(-4.71,20.48,5.88,C)
	_spire(-6.54,17.81,2.21)
	_bush(-5.48,18.35,W,.91)
	_seat(-5.02,11.16)
	_border(-5.01,10.13,3.4,C)
	_nest(1.85,16.78)
	_bush(2.25,15.53,W,.86)
	_hedge(.43,17.88,4.39,.93,"",true)
	_tree(-4.06,15.44,7.71)
	_fence_x(-9.48,-8.71,16.42,true)
	_link(13.86,-8.66,3.24,.93,"ba957c")
	_path(-8.11,-10.56,13.36,1.06)
	_border(-4.18,-5.59,2.75,R)
	_pavers(3.04,-8.08,4.15,4.15,"b99672")
	_link(-11.14,-8.61,5.07,1.07)
	_path(3.04,-10.58,-10.19,1.25)
	_screen(7.24,-9.23,8.92,R)
	_tree(-6.09,-7.47,5.95)
	_drift(-6.18,-6.03,W)
	_rail(-9.32,-3.71,-16.41)
	_rail(2.36,8.34,-16.41)
	_bench(5.19,-14.12,-1)
	_croquet(-1.84,-13.93)

func _croquet(x,z):
	# Wickets on the grass. Keep the return route via the back steps open.
	for side in [-1,1]:
		p.box(x+4.89*side,.35,z,.103,.7,.105,"ce9f5d")
		for i in 3:p.box(x+4.89*side,.478+i*.084,z,.118,.059,.118,["9e3734","396677","e6be71"][i])
	for a in [[-4.,0.],[-1.9,-1.31],[-1.9,1.31],[0.,0.],[1.9,-1.31],[1.9,1.31],[4.,0.]]:
		for s in [-1,1]:p.box(x+a[0],.167,z+a[1]+s*.17,.036,.334,.037,"f8e9d1")
		p.box(x+a[0],.338,z+a[1],.043,.05,.373,"f8e9d1")
	for a in [[2.6,1.1,"b4352b"],[-3.3,.36,"efb846"],[-1.,-.76,"346772"]]:
		p.box(x+a[0],.102,z+a[1],.188,.189,.191,a[2])
	p.box(x+3.61,.065,z-.96,.063,.074,.92,"db9a54")
	p.box(x+3.61,.077,z-1.42,.346,.154,.147,"ab4931")

func _spence():
	# Open pergola at right angles to the long Craftsman porch. A pair of
	# fabric runners and a worktable face the three rows of dye flowers.
	_front(1.74,"b6a389")
	_parking(7.71,4.71,3.56,"aa9779")
	_post(5.17,21.34,"834a36")
	_link(17.31,.51,5.86,1.07)
	for i in 3:_box(-5.69,9.58+i*1.89,3.22,[V,Y,W][i])
	_rail(-7.47,-3.95,15.16)
	_hedge(-2.41,17.55,4.75,.84,W,true)
	_hedge(2.21,12.91,7.04,.59,"",true)
	_path(-8.48,-12.4,13.92,1.03)
	_link(8.69,-7.94,-1.42,.69)
	_tree(4.56,10.17,6.57)
	_spire(4.19,12.04,1.97)
	_drift(2.06,19.87,W)
	_pavers(-5.66,19.41,4.5,4.12,"b18764")
	_link(20.64,-3.37,-1.31,.91)
	_pergola(-5.66,19.41)
	_link(-13.03,-8.99,4.71,1.17)
	_hedge(-4.38,-11.73,4.94,.72,Y)
	_tree(-6.76,-8.29,7.2)
	_nest(-7.09,-11.66)
	_bush(6.74,-10.14,V,1.38)
	_fence_x(9.33,-15.63,-1.25)
	_rail(-8.86,1.18,-15.71)
	_box(5.72,-14.27,3.89,R)
	_box(-2.27,-7.55,3.69,V)
	_pot(5.75,-6.7,W)

func _pergola(x,z):
	for side in [-1,1]:
		for end in [-1,1]:
			var xx=x+side*1.87
			var zz=z+end*1.67
			p.wall(xx,1.32,zz,.192,2.64,.192)
			p.box(xx,1.32,zz,.183,2.64,.183,"8d5d38")
			p.box(xx,.31,zz,.298,.611,.298,"c8b299")
		p.box(x+side*1.87,2.61,z,.222,.216,4.29,"73472c")
	for j in 9:p.box(x,2.78,z+(j-4)*.48,4.61,.179,.174,"bb8558")
	for a in [[-1.86,-1.61],[1.82,-1.65],[-1.85,1.27]]:
		g.bed(p,x+a[0],z+a[1],1.19,1.16,2.81,V)
		_pot(x+a[0]*.71,z+a[1]*.81,V)
	_bench(x,z-1.07)
	p.wall(x,.42,z+.15,2.34,.83,.93)
	for i in [-1,1]:
		p.box(x+i*.88,.404,z+.15,.18,.81,.75,"784737")
		p.box(x+i*.6,.874,z+.15,.33,.047,1.13,"b14d41")
		p.box(x+i*.6,.68,z+.691,.33,.38,.054,"e6bb76")
	p.box(x,.806,z+.15,2.34,.1,.99,"b47e54")

func _holt():
	# Two gardeners bring compost through the side passage. The herb beds
	# frame the walk to a long seed bench, with a tap below the eaves.
	_parking(-7.73,4.86,3.43,"a49279")
	_post(-5.47,21.31,"426064")
	_link(11.83,-5.96,1.11,1.61,"b28b62")
	_path(-3.48,12.67,verge,1.44,"b28b62")
	_hedge(-1.75,16.48,6.87,.67,C,true)
	_border(-5.41,16.46,.88,Y)
	_bush(-4.17,8.12,W,1.16)
	_nest(-3.19,9.63)
	_tree(7.82,17.92,6.43)
	_drift(6.25,19.49,C)
	_bench(4.45,17.87,-1)
	_pavers(4.02,17.81,1.86,2.62,"ae9675")
	_path(3.68,9.81,16.47,1.01)
	_link(9.24,1.27,7.73,1.06)
	_box(6.35,11.29,3.51,Y)
	_box(6.35,13.28,3.51,W)
	_box(6.35,15.27,3.51,C)
	_fence_x(9.59,-8.53,20.81)
	_rail(3.37,9.49,20.98)
	_path(-7.87,-14.78,4.81,1.26)
	_link(-11.18,-7.19,3.33,1.12)
	_path(2.8,-10.57,-7.03,1.02)
	_box(-3.31,-12.72,3.71,C)
	_box(-3.31,-14.63,3.71,Y)
	_tree(-5.63,-8.09,5.69)
	_bath(5.71,-12.46,Y)
	_rail(-8.92,4.11,-16.46)
	_compost(7.81,-7.79)
	_waterbutt(4.98,-5.43)
	_bush(8.17,-13.76,W,1.37)

func _compost(x,z):
	p.wall(x,.51,z,2.76,1.02,1.67)
	for i in [-1,0,1]:
		for s in [-1,1]:p.box(x+1.32*i,.48,z+s*.83,.125,.96,.123,"795639")
	for i in 5:
		for s in [-1,1]:
			p.box(x,.133+i*.16,z+s*.81,2.71,.13,.106,"99704a")
			p.box(x+s*1.32,.133+i*.16,z,.113,.13,1.55,"825c3c")
	p.box(x,.22,z,2.59,.44,1.51,"674932")
	p.box(x-.67,.633,z,1.26,.421,1.51,"493628")
	g.fern(p,x-.44,z,.83)
	p.box(x+.49,.49,z-.19,.82,.16,.78,"805339")

func _waterbutt(x,z):
	p.wall(x,.63,z,.93,1.26,.93)
	p.box(x,.644,z,.85,1.27,.851,"5b7869")
	for y in [.13,.72,1.24]:
		p.box(x,y,z,.93,.092,.93,"354a44")
	p.box(x,1.33,z,.971,.079,.971,"536359")
	p.box(x,.353,z-.51,.117,.114,.22,"a79358")
	p.box(x,.284,z-.619,.114,.126,.094,"b4a36d")
	p.box(x,.452,z-.544,.176,.071,.086,"964135")

func _reed():
	# A hand-me-down wooden goal and bare patches in front of the net.
	# The family needs a turning bay for a pickup with tools.
	_front(1.76,"b98860")
	_parking(7.84,11.08,3.56,"938274")
	_pavers(3.51,16.57,5.05,5.21,"978373")
	var save=p.frame
	p.frame=Transform3D(Basis.IDENTITY,Vector3(7.84,.023,16.43))
	preload("../mill_pickup.gd").pickup(p,"744336")
	p.frame=save
	_link(12.64,.92,6.,1.29,"b98860")
	_post(5.41,21.49,"86473a")
	picket._pickets(1.28,4.31,20.52)
	_border(2.8,21.29,3.07,V)
	_spire(-5.45,9.16,2.44)
	_spire(-6.76,10.39,1.71)
	_bush(-4.34,9.75,V)
	_link(12.12,-8.69,-.93,1.05)
	_path(-8.12,-13.16,11.56,1.14)
	_fence_x(-9.53,-15.49,8.86)
	_hedge(-7.99,17.63,7.23,.81,W,true)
	_hedge(-4.27,20.84,6.56,.81,W)
	_goal(-4.53,14.57)
	_tree(-6.02,-8.46,7.46)
	_tree(6.08,-13.53,6.88)
	_drift(-4.93,-13.74,W)
	_rail(-8.56,7.86,-16.39)
	_link(-11.83,-7.52,3.07,1.15)
	_path(2.18,-11.24,-9.37,1.56)
	_bench(3.75,-14.93)
	_box(6.13,-8.03,3.82,Y)
	_pot(4.11,-7.92,W)
	_hedge(8.51,-10.89,7.11,.97,"",true)

func _goal(x,z):
	p.wall(x,.82,z,3.38,1.64,.15)
	p.patch(x,z+1.34,2.44,1.45,"967348",.017)
	p.patch(x-.51,z+2.34,1.62,.56,"a78656",.016)
	for s in [-1,1]:
		p.box(x+s*1.62,.84,z,.125,1.68,.128,"f1e1ba")
		p.box(x+s*1.62,.084,z-.59,.126,.152,1.24,"baaa8c")
		p.box(x+s*1.62,.79,z-1.16,.059,1.58,.062,"81745e")
	p.box(x,1.66,z,3.38,.131,.139,"f3e6c3")
	p.box(x,1.57,z-1.16,3.29,.065,.067,"978969")
	for i in 13:
		p.box(x+(i-6)*.253,.81,z-1.16,.026,1.54,.024,"b9ae95")
		p.box(x+(i-6)*.253,1.57,z-.58,.024,.022,1.16,"b9ae95")
	for i in 7:p.box(x,i*.24+.086,z-1.16,3.24,.022,.021,"b9ae95")
	p.box(x+.52,.153,z+2.09,.291,.29,.29,"ede1c8")
	p.box(x+.52,.301,z+2.09,.131,.012,.121,"333535")
	p.box(x+.52,.146,z+2.236,.114,.107,.013,"333535")
