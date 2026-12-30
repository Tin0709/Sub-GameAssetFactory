extends "yard_plot.gd"
## Park and Sixth back onto one another. A break in the shared fence
## by Vaughn's sandbox leads to Cobb's picnic table.
func layout():
	match address:
		"Park-1":_vaughn()
		"Park-2":_mays()
		"Park-3":_ellison()
		"Park-4":_foster()
		"Six-1":_cobb()
		"Six-2":_dunbar()
		"Six-3":_barton()
		"Six-4":_rowe()

func _vaughn():
	# A hedge maze at a child's scale. Worn sand, swings, a toy digger.
	_front(1.8)
	_parking(8.52,-1.56,3.54,"aca08e","3e616b",3.42,true)
	_post(6.05,16.4,"525f63")
	_hedge(-4.83,15.12,6.03,.74)
	_hedge(-2.24,12.43,4.39,.74,"",true)
	_border(-5.32,14.08,3.86,V)
	_box(2.79,11.65,2.32,V)
	_spire(-6.68,7.02,1.8)
	_hedge(-7.46,12.11,5.31,.74,"",true)
	_hedge(-3.19,10.18,2.63,.76)
	_tree(-4.51,12.16,6.52)
	_bench(-5.99,12.56,1)
	_link(14.36,.76,6.74,1.24)
	_link(9.08,-8.98,-1.08,1.02)
	_path(-8.62,-9.77,8.56,1.04)
	_fence_x(-10.27,-11.83,14.67,true)
	# Meet the turning pad across the full 1.05 m width, not halfway.
	_link(-10.28,-9.13,2.89 if "--prior-park" in OS.get_cmdline_user_args() else 3.435,1.03)
	_path(2.91,-11.99,-10.82,1.05)
	picket._pickets(-10.22,1.92,-11.78)
	picket._pickets(3.98,9.65,-11.78)
	_tree(8.66,-7.47,5.44)
	_border(-5.37,-5.82,3.27,Y)
	_sandpit(3.11,-7.71)
	_bush(6.1,-6.62,W)
	_hedge(5.94,11.98,3.61,.66,V,true)

func _sandpit(x,z):
	p.patch(x,z,3.16,2.68,"dfbb79",.024)
	for s in [-1,1]:
		p.box(x+s*1.56,.132,z,.17,.264,2.8,"9d623a")
		p.box(x,.132,z+s*1.28,2.96,.264,.21,"c07e46")
		p.box(x+s*1.14,.297,z-1.12,.96,.09,.48,"ddac62")
	for i in 3:p.box(x-.63,.074+i*.098,z+.33,.92-i*.23,.098,.832-i*.23,"e4c68a")
	p.box(x+.51,.192,z,.66,.18,.35,"da8f22")
	p.box(x+.7,.361,z,.28,.17,.326,"f5cf54")
	p.box(x+.08,.157,z,.26,.24,.48,"936238")
	for s in [-1,1]:
		for t in [-1,1]:p.box(x+.51+.22*s,.12,z+t*.179,.18,.18,.07,"473834")

func _mays():
	# A second entrance off the street, edged by a cut-flower stand.
	_parking(-8.39,2.02,3.54,"978a75")
	_path(.1,11.,13.04,1.64)
	_link(13.77,-4.54,.89,1.42)
	_path(-3.84,14.49,verge,1.41)
	_link(13.77,-6.61,-4.56,1.41)
	_post(-5.79,16.49,"844735")
	_tree(7.77,13.2,7.53)
	_bush(6.15,15.07,C,1.22)
	_border(6.54,7.08,4.74,Y)
	_fence_x(9.78,-10.41,15.33)
	_path(-8.45,-9.81,2.,1.15)
	_link(-10.34,-9.,4.13,1.04)
	_path(2.18,-9.82,-7.12,1.21)
	_box(5.06,-7.87,3.,R)
	_box(5.06,-9.24,3.,Y)
	_tree(-6.24,-8.23,5.27)
	_hedge(-3.43,-11.56,12.52,.85,W)
	_drift(8.06,-9.74,C)
	_spire(3.58,9.17,1.74)
	_box(-4.13,11.38,3.44,C)
	_bench(3.13,12.12,2)
	_cut_flowers(1.54,16.22)
	_hedge(4.92,16.24,2.88,.72)

func _cut_flowers(x,z):
	for s in [-1,1]:
		p.box(x+s*1.18,1.03,z,.121,2.06,.121,"724932")
		p.box(x+s*1.18,1.89,z,.126,.116,1.24,"966041")
	for i in 9:p.box(x+(i-4)*.32,2.09,z,.321,.12,1.39,"ad473d" if i%2==0 else "ebd9b1")
	p.box(x,1.935,z+.66,2.87,.27,.08,"315b52")
	p.box(x,.74,z,2.42,.121,.77,"bc8256")
	p.wall(x,.43,z,2.48,.86,.78)
	for i in 3:
		var a=x+(i-1)*.69
		p.box(a,.96,z,.34,.32,.34,"77888a")
		p.box(a,1.126,z,.381,.062,.377,"a4b4ab")
		g.bed(p,a,z,.47,.35,1.15,[W,Y,R][i])

func _ellison():
	# A weaver hangs a quilt behind the porch to air out, framed by
	# white flowering shrubs. Keep the side bay's window unobstructed.
	_front(1.67,"c6b79f")
	_parking(8.09,7.94,3.43,"b2a488","9f5442",12.53)
	_post(5.33,16.22,"355761")
	_plant(address)
	_tree(-8.47,12.53,6.1)
	_link(14.35,.93,6.38,1.24)
	_path(-8.29,-9.37,8.02,1.04)
	_link(8.07,-8.8,-1.04,.92)
	_link(-9.9,-8.81,3.69,.97)
	_tree(8.91,-6.36,6.37)
	_hedge(9.93,-.12,13.96,1.13,W,true)
	_drift(-5.86,-7.41,R)
	_box(4.74,-6.14,2.83,W)
	_bench(6.51,-9.38,-1)
	_rail(-8.28,-1.61,-11.54)
	_quilt(3.48,-8.1)

func _quilt(x,z):
	for s in [-1,1]:p.box(x+s*1.41,1.03,z,.102,2.06,.11,"80543b")
	p.box(x,1.92,z,3.11,.09,.08,"663d2b")
	p.box(x,1.172,z,2.46,1.524,.061,"385862")
	for i in 5:
		for j in 3:
			var tone=["ecb15e","e5d7b5","a64737"][(i+j)%3]
			p.box(x+(i-2)*.462,1.17+(j-1)*.46,z,.403,.398,.072,tone)
			p.box(x+(i-2)*.462,1.17+(j-1)*.46,z,.18,.184,.093,"446775")
	p.wall(x,.95,z,2.87,1.9,.123)

func _foster():
	# Grill and prep board by the ranch's dining room.
	_front(1.93)
	_parking(8.92,6.69,3.41,"9e9383")
	_post(6.49,16.13,"584b42")
	_plant(address)
	_link(15.18,.91,7.17,1.14)
	_tree(4.35,9.85,6.95)
	_bush(6.06,7.72,W)
	_fence_x(-10.37,-10.75,14.94)
	_path(-8.85,-8.62,9.33,1.08)
	_link(9.89,-9.42,-1.04,1.09)
	_link(-9.21,-9.39,-1.16,1.09)
	_pavers(1.96,-8.26,6.17,4.21,"ae7655")
	_hedge(6.52,-9.22,3.54,1.11,"",true)
	_tree(8.83,-7.15,6.59)
	_bush(-5.36,-6.64,C,1.06)
	_grill(4.03,-9.54)
	_rail(-2.31,8.43,-11.58)

func _grill(x,z):
	for s in [-1,1]:
		p.box(x+s*.52,.41,z,.09,.82,.57,"3e3b34")
		p.box(x+s*.91,.854,z,.54,.082,.611,"ac7045")
	p.box(x,.784,z,1.29,.408,.64,"384341")
	p.box(x,1.136,z-.308,1.34,.53,.115,"364445")
	p.box(x,1.399,z-.4,.65,.074,.14,"7f8381")
	for i in 8:p.box(x+(i-3.5)*.15,1.,z,.065,.034,.52,"949188")
	p.wall(x,.53,z,1.985,1.06,.69)

func _cobb():
	# A retired track worker has saved a pair of signal lanterns. Picnic
	# guests can come straight through the break in the Vaughns' fence.
	_front(1.67,"b9a180")
	_parking(8.32,1.09,3.61,"978c78","91604b",6.14)
	_post(5.56,13.94,"544a41")
	_plant(address)
	_tree(-9.37,12.06,6.37)
	_link(12.39,1.11,6.49,1.01)
	_path(8.32,-8.27,1.09,1.02)
	_link(-8.78,1.17,8.83,1.05)
	_pavers(-.66,-8.85,3.53,4.34,"ae976e")
	_link(-9.17,-6.47,-2.45,1.07)
	_path(-5.91,-12.,-9.72,1.08)
	_tree(6.49,-7.17,5.3)
	_hedge(9.71,-5.27,9.31,1.2,"",true)
	_box(-4.57,-7.08,3.37,W)
	_box(4.96,-10.42,3.16,Y)
	_rail(-9.36,-7.19,-10.64)
	# The two cut fence posts from the railway keep bird boxes above the bed.
	# Old cream stripes and red/green ends match Cobb's two signal lamps.
	if "--prior-park" not in OS.get_cmdline_user_args():
		_border(-8.275,-9.98,2.54,V)
		_bush(-9.75,-10.19,W,.76)
		_spire(-7.344,-11.29,1.26)
		_birdhouse(-9.36,-10.64,"9f4035")
		_birdhouse(-7.19,-10.64,"356e5c")
	for i in 2:
		var x=-4.93+i*1.22
		p.box(x,.54,11.1,.318,1.08,.318,"61412c")
		p.box(x,1.19,11.1,.42,.48,.348,"313f3e")
		p.box(x,1.19,11.316,.279,.28,.091,"c84629" if i==0 else "539777")
		p.box(x,1.447,11.21,.47,.082,.621,"364444")

func _birdhouse(x,z,paint):
	p.box(x,1.122,z,.414,.068,.383,"8f623f")
	p.box(x,1.327,z,.313,.35,.317,paint)
	p.box(x,1.483,z,.339,.045,.326,"ffd797")
	for i in 3:p.box(x,1.527+i*.067,z,.482-.125*i,.072,.457,"4c433b")
	p.box(x,1.361,z+.165,.093,.102,.022,"251e19")
	p.box(x,1.244,z+.201,.052,.045,.11,"e3bc79")

func _dunbar():
	# Chalk hopscotch and the handcart. The low fence protects the
	# game from passing cars. The rear door opens next to the wagon.
	_parking(8.68,2.,3.35,"998b76")
	_post(6.12,14.23,"454f63")
	_path(0.,11.,11.72,1.76)
	_link(12.59,-.87,4.77,1.67)
	_path(3.93,13.45,verge,1.64)
	_link(12.61,4.79,6.99,1.04)
	_bath(-5.46,10.82,C)
	_spire(-7.36,12.85,2.12)
	_border(3.14,9.57,2.59,C)
	_tree(-9.53,6.4,6.25)
	picket._pickets(-9.72,2.37,14.05)
	_link(8.89,-8.88,-1.13,.91)
	_path(-8.91,-10.04,9.36,1.11)
	_link(-10.56,-9.46,2.82,1.01)
	_path(2.28,-10.02,-7.31,1.1)
	_pavers(5.94,-8.25,5.98,3.91,"8c8a7c")
	_hop(5.87,-8.32)
	_tree(-5.14,-7.91,5.14)
	_bench(5.58,-5.78,2)
	_drift(-6.56,-6.09,W)
	_fence_x(9.92,-10.32,1.03,true)
	_rail(3.94,9.91,-11.24)

func _hop(x,z):
	for i in 7:
		var zz=z+(i-3)*.499
		var split=i in [1,4,6]
		for s in ([-1,1] if split else [0]):
			var a=x+s*.246
			for t in [-1,1]:
				p.patch(a+t*.22,zz,.036,.46,"e9debf",.03)
				p.patch(a,zz+t*.21,.4,.04,"f0cf97",.03)
			if i in [1,5]:p.patch(a,zz,.346,.35,"90b8b8" if i==1 else "c57767",.03)

func _barton():
	# A shade nursery behind the potting bench. Narrow stripe of
	# lavender runs out from the shade house to the side gate.
	_front(1.52)
	_parking(7.16,7.84,3.67,"b49373")
	_post(4.55,14.28,"586956")
	_plant(address)
	_tree(-4.72,11.04,6.04)
	_link(10.56,.94,5.29,.95)
	_path(-9.13,-10.01,14.88,1.1)
	_link(-10.41,-9.69,6.51,.97)
	_border(-7.45,1.41,1.27,V)
	_hedge(-7.43,-1.18,3.48,.77,V,true)
	_tree(-7.46,-6.82,5.1)
	_drift(-3.36,-11.49,V)
	_fence_x(9.64,-10.74,5.91)
	_box(1.14,-8.12,2.19,W)
	_box(-1.54,-8.12,2.39,V)
	_box(-4.33,-8.12,2.42,R)
	_path(3.41,-9.87,-6.56,1.06)
	_lath_house(6.82,-7.57)
	_spire(8.78,6.6,1.68)

func _lath_house(x,z):
	for s in [-1,1]:
		for t in [-1,1]:
			p.box(x+s*1.68,1.24,z+t*1.38,.148,2.48,.148,"906437")
			p.wall(x+s*1.68,1.2,z+t*1.38,.17,2.4,.17)
		p.box(x+s*1.68,2.46,z,.16,.18,3.17,"98683d")
		_box(x+s*.96,z,1.48,Y if s==1 else V)
	for i in 11:p.box(x,2.61,z+(i-5)*.309,3.89,.13,.18,"b98652" if i%3 else "b57a48")

func _rowe():
	# A long outdoor writing terrace, privet reading nook and a
	# weather station, opposite the Foster family cookout.
	_front(1.79)
	_parking(-8.4,3.18,3.57,"aea188","485661",10.79,true)
	_link(14.26,-6.61,-1.06,1.19)
	_post(-5.42,13.36,"415464")
	_border(-3.95,8.76,3.79,R)
	_hedge(2.82,10.34,3.7,.78,W,true)
	_link(13.45,.82,8.91,1.21)
	_pavers(6.77,10.19,4.19,5.26,"bb956e")
	_tree(8.52,6.34,6.7)
	_bench(7.74,10.82,-1)
	_hedge(9.38,10.34,6.74,1.01,"",true)
	_pot(5.39,8.47,W)
	_pot(5.99,8.67,R)
	_pot(8.19,12.26,V)
	_hedge(6.08,14.51,5.43,.71)
	_path(-8.41,-10.2,3.16,1.2)
	_link(-10.78,-8.98,5.34,1.12)
	_tree(-6.16,-8.64,6.03)
	_path(.27,-10.19,-6.72,1.03)
	_drift(7.71,-8.19,R)
	_bush(-7.58,-11.47,W,1.13)
	_fence_x(9.77,-10.36,2.64)
	_weather(3.59,-8.41)

func _weather(x,z):
	for s in [-1,1]:
		for t in [-1,1]:p.box(x+s*.43,.66,z+t*.31,.075,1.32,.082,"bfb497")
	p.box(x,1.61,z,.91,.73,.68,"7b8681")
	for i in 5:p.box(x,1.32+i*.141,z,1.01,.092,.755,"e8e2c8")
	p.box(x,2.02,z,1.24,.109,.916,"dbd8be")
	p.box(x+.29,2.42,z,.046,.82,.046,"4c4e45")
	for s in [-1,1]:
		p.box(x+.29+s*.24,2.8,z,.49,.05,.06,"6a6957")
		p.box(x+.29+s*.48,2.8,z,.17,.14,.136,"b85031")
	p.wall(x,.99,z,.96,1.98,.72)
