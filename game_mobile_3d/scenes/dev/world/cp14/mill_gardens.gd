extends "yard_plot.gd"
## Mill End, west of the public walk. The gravel lane falls between
## Raines and Dalton. Two gates share that lane without narrowing it.
func layout():
	match address:
		"Mill-0":_baker()
		"Mill-1":_pruitt()
		"Mill-2":_raines()
		"Mill-3":_dalton()
		"Mill-4":_wyatt()
		_:assert(false,"Unknown Mill End address")

func _baker():
	# Surplus garden tomatoes. A customer can step off the shoulder
	# without crossing the driveway. Back door leads to the kitchen plot.
	_front(1.71)
	_parking(7.85,5.03,3.6,"a79887","a44d39",9.75)
	_link(9.51,.62,6.03,1.06)
	_post(5.36,16.78,"4b5751")
	picket._pickets(-9.88,-6.97,14.17)
	picket._pickets(-3.46,-1.55,14.17)
	picket._pickets(1.06,4.52,14.17)
	_hedge(-9.91,8.73,10.63,.83,"",true)
	_border(-8.35,14.88,2.72,R)
	_tree(-5.28,7.69,6.84)
	_drift(-5.14,8.88,W)
	_pavers(-5.26,15.31,3.18,3.36,"b29572")
	_stall(-5.26,14.57)
	_spire(2.03,8.52)
	_border(2.81,14.87,3.44,R)
	_bush(3.39,8.49,R,.86)
	_path(-7.89,-11.88,11.89,1.27)
	_link(12.47,-8.51,-1.19,1.07)
	_path(-5.13,13.04,13.6,1.17)
	_link(-12.55,-8.53,7.78,1.24)
	_path(2.18,-11.91,-7.7,1.48)
	_box(-2.29,-9.32,3.38,Y)
	_box(-2.29,-11.2,3.38,W)
	_canes(-5.68,-8.91)
	_rail(-9.91,9.84,-16.32)
	_fence_x(-9.94,-16.23,2.68)
	_tree(6.32,-10.09,7.88)
	_bench(6.09,-11.34,2)
	_drift(6.57,-8.08,V)
	_hedge(9.17,-10.4,10.09,1.06,"",true)
	for x in [-6.31,-2.21,1.89]:
		_box(x,-14.88,3.32,C if x<0 else Y)
	_pot(3.69,-5.78,R)

func _stall(x,z):
	p.wall(x,.49,z,2.54,.98,1.1)
	p.shade(x,z,2.78,1.71,.52,.56)
	for s in [-1,1]:
		p.box(x+1.17*s,1.1,z,.12,2.2,.124,"805239")
		for k in [-1,1]:p.box(x+1.04*s,.421,z+k*.414,.098,.84,.098,"926447")
	p.box(x,.819,z,2.48,.096,1.07,"bb8655")
	for j in 9:
		var tone="b94c3c" if j%2==0 else "ffdb9f"
		p.box(x+(j-4)*.32,2.21,z,.32,.09,1.8,tone)
		p.box(x+(j-4)*.32,2.09,z+.86,.32,.16,.08,tone)
	for j in 3:
		var xx=x+(j-1)*.697
		p.box(xx,.936,z,.63,.138,.76,"805132")
		for s in [-1,1]:
			p.box(xx,.994,z+s*.353,.666,.179,.052,"dca168")
			p.box(xx+s*.308,.994,z,.05,.18,.67,"ba7b47")
		for k in 6:
			var cx=xx+(k%2-.5)*.247
			var cz=z+(floorf(k/2.)-1)*.201
			p.box(cx,1.088,cz,.211,.179,.193,["a93923","d89332","bd492e"][j])
			p.box(cx,1.187,cz,.075,.034,.081,"5b7834")

func _canes(x,z):
	p.patch(x,z,1.28,4.79,"694832",.016)
	for i in 4:
		var zz=z+(i-1.5)*1.24
		p.box(x,.976,zz,.084,1.95,.084,"895333")
		g.bed(p,x,zz,.87,.87,.026,C)
		for j in 3:
			g.fern(p,x+.11*(1-j),zz,.39*j+.34)
	for h in [.82,1.58]:p.box(x,h,z,.058,.057,3.82,"af885a")
	p.wall(x,.89,z,.84,1.78,4.44)

func _pruitt():
	# A front stoop for spectators, with a hopscotch court alongside.
	_parking(-8.39,2.11,3.51,"988975")
	_post(-6.12,16.67,"854a3e")
	_front(1.58,"bfb19c")
	_link(9.55,-6.59,-.67,1.26)
	_pavers(3.94,11.76,4.43,6.64,"b5ab98")
	_link(9.61,1.17,1.69,1.17)
	_chalk(3.07,11.74)
	_bench(5.42,11.03,-1)
	_tree(8.37,11.37,7.23)
	_bush(7.7,12.68,V,1.29)
	_hedge(5.54,15.78,7.89,.78,W)
	_fence_x(9.43,-6.37,8.43,true)
	_box(-3.55,11.06,3.07,V)
	_spire(-4.68,14.91,1.72)
	_drift(-2.86,15.72,W)
	_link(8.12,1.16,6.54,.58)
	_path(7.11,-12.69,8.4,1.08)
	_link(-13.35,-6.03,7.64,1.21)
	_pavers(-1.32,-9.15,4.24,4.47,"b39669")
	_fence_x(-9.54,-16.12,-3.28)
	_rail(-9.45,2.06,-16.24)
	_tree(-7.62,-8.44,8.32)
	_playhouse(-5.96,-11.13)
	_hedge(6.1,-15.26,6.7,1.23,V)
	_bush(8.74,-9.92,W,1.26)
	_pot(4.25,-5.89,Y)
	_bench(4.15,-8.94,-1)

func _chalk(x,z):
	# The hopscotch outline stays on the paving, not across the steps.
	for j in 7:
		for s in ([-.341,.341] if j in [2,4,6] else [0.]):
			var xx=x+s
			var zz=z+(j-3)*.68
			var tone=["f9e7be","8dd6d9","efa593"][j%3]
			for a in [-1,1]:
				p.patch(xx+.302*a,zz,.038,.592,tone,.032)
				p.patch(xx,zz+.302*a,.576,.036,tone,.032)
			p.patch(xx,zz,.125,.123,tone,.032)
	p.box(x-.17,.062,z+.74,.118,.061,.115,"746555")

func _playhouse(x,z):
	p.shade(x,z,2.65,2.71,.6,.69)
	p.wall(x,.875,z,2.15,1.75,2.04)
	for i in 8:
		var tint="a95039" if i%2 else "c36245"
		var h=.81 if i in [3,4] else 1.58
		var xx=x+(i-3.5)*.257
		for s in [-1,1]:p.box(x+s*.999,h*.5,z+(i-3.5)*.252,.113,h,.25,tint)
		p.box(xx,.79,z-1.,.254,1.58,.092,tint)
		if i not in [3,4,5]:p.box(xx,.79,z+1.,.254,1.58,.109,tint)
	for s in [-1,1]:
		p.box(x+s,1.472,z,.167,.164,2.18,"fddeb0")
		p.box(x,1.491,z+s,2.11,.169,.154,"fddeb0")
	for i in 5:
		p.box(x,1.6+i*.139,z,2.53-i*.438,.15,2.5,"395c5b" if i%2 else "446d6b")
	p.box(x,.082,z+1.16,.99,.16,.55,"a9784d")

func _raines():
	# Formal approach to the Cape. The rear dog run opens onto the lane.
	_front(1.76,"af7552")
	_parking(7.89,11.08,3.78,"988e7e")
	_post(5.36,16.93,"495457")
	_link(15.48,.91,5.98,1.21,"b6896a")
	for s in [-1,1]:
		_hedge(s*1.84,12.02,4.7,.61,"",true)
		_spire(s*1.84,8.39,1.56)
		_pot(1.78*s,16.76,C)
	_bath(-5.28,12.46,W)
	_tree(4.51,9.46,5.78)
	_drift(4.37,11.57,C)
	_hedge(-9.12,8.08,14.21,1.08,"",true)
	_link(9.17,-7.95,-1.02,.83)
	_path(-7.47,-6.79,8.72,1.06)
	_link(-7.38,-9.98,-3.49,1.04)
	_pavers(-1.69,-8.39,3.53,3.04,"ae9072")
	_rail(-9.22,-7.96,-5.65)
	_rail(-9.22,-7.96,-8.9)
	picket._pickets(.76,8.85,-10.02)
	_fence_x(8.91,-16.36,-5.96)
	_fence_x(.78,-9.91,-6.46,true)
	_bowl(2.38,-7.04)
	_tree(6.55,-7.16,6.2)
	_drift(6.37,-8.61,Y)
	_link(-11.21,-7.9,1.81,.94)
	_bench(-6.68,-12.56)
	_hedge(-4.64,-15.36,8.74,.83,W)
	# Two low training hurdles on a long patch of worn turf.
	for x in [2.03,5.83]:
		p.patch(x,-13.5,1.52,1.63,"968154",.016)
		for s in [-1,1]:
			p.box(x,.39,-13.5+s*.807,.112,.78,.11,"d9d4b6")
			p.box(x,.093,-13.5+s*.807,.64,.163,.18,"436271")
		for j in 7:p.box(x,.479,-13.5+(j-3)*.22,.086,.078,.22,"e0cbac" if j%2 else "a44834")
	_rail(1.29,8.83,-16.35)

func _bowl(x,z):
	p.box(x,.077,z,.44,.148,.41,"8f3931")
	p.box(x,.164,z,.37,.051,.35,"d86143")
	p.box(x,.193,z,.29,.012,.25,"74b2b9")

func _dalton():
	# No second driveway off the highway. The side turnout ties into
	# the lane in front of the woodshed, leaving room to carry firewood.
	drive_w=0.
	_link(11.57,-5.1,.41,1.09)
	_path(-4.53,12.14,edge,1.18,"a89983")
	_rail(-9.94,-5.49,15.43)
	_border(-7.64,14.61,3.64,Y)
	_nest(-6.09,13.45)
	_tree(-8.51,10.72,6.62)
	_bush(-6.31,8.82,C,1.3)
	g.fern(p,-5.06,9.27)
	_post(-3.58,16.61,"6c4134")
	_hedge(1.54,15.72,6.41,.86,C)
	_link(8.9,.46,3.94,1.18)
	_pavers(6.97,9.86,6.03,4.01,"99856b")
	var save=p.frame
	p.frame=Transform3D(Basis(Vector3.UP,PI*.5),Vector3(6.94,.024,10.19))
	p.shade(0,0,1.67,4.18,.55,.71)
	Fleet.wagon(p,"bd995d",true)
	p.frame=save
	_path(7.05,-1.85,7.83,1.33,"92795f")
	_rail(8.14,9.84,6.55)
	_path(-7.29,-12.65,7.89,.99)
	_link(8.39,-7.77,-5.58,.96)
	_path(-6.12,8.89,10.61,.99)
	_link(10.17,-5.58,-1.39,.85)
	_hedge(-9.21,-2.16,11.7,.69,"",true)
	_link(-13.2,-7.76,2.83,1.03)
	_path(2.18,-12.65,-9.02,1.33)
	_tree(-7.62,-15.75,8.02)
	_drift(-5.79,-15.47,V)
	_box(5.07,-10.21,3.54,Y)
	_bench(5.93,-13.29,2)
	_rail(3.14,8.85,-16.41)
	_fence_x(9.16,-16.41,-10.58)
	_bush(8.61,-9.59,"",1.42)
	_washstand(-5.03,-6.59)

func _washstand(x,z):
	p.wall(x,.48,z,1.31,.96,.79)
	for s in [-1,1]:
		p.box(x+s*.47,.39,z,.129,.78,.61,"825736")
		p.box(x,.907,z+s*.307,1.34,.219,.095,"95a3a7")
		p.box(x+s*.632,.907,z,.092,.221,.61,"71848a")
	p.box(x,.786,z,1.39,.099,.73,"bcb8a5")
	p.box(x,.924,z,1.23,.043,.54,"597984")
	p.box(x-.34,1.13,z-.35,.067,.494,.068,"53595b")
	p.box(x-.34,1.35,z-.214,.077,.082,.32,"707b7b")
	p.box(x+.29,1.028,z+.27,.317,.056,.425,"cc9f62")
	p.box(x+.29,.886,z+.452,.317,.275,.059,"a26745")

func _wyatt():
	# Cut-flower grower. Open hayfield side and connected pairs of beds
	# frame the large window. Cold frames face the back meadow.
	_parking(-8.61,5.64,3.57,"9e8e73")
	_front(1.59,"ad9e84")
	_link(11.94,-6.8,-.61,1.24)
	_post(-6.18,16.85,"435945")
	_tree(7.92,13.57,7.51)
	_hedge(4.94,15.93,6.78,1.06,W)
	_fence_x(10.48,-14.92,15.98)
	_box(-3.97,8.13,3.55,R)
	_box(-3.48,9.8,2.43,W)
	_box(4.28,9.8,4.41,V)
	_box(3.47,8.13,2.82,C)
	_link(11.98,1.13,7.96,1.)
	_pavers(4.53,13.62,3.13,2.17,"ad8064")
	_bench(4.55,14.17,2)
	_drift(-3.79,14.56,R)
	_path(-9.03,-13.91,5.61,1.21)
	_link(-6.99,-8.38,-3.71,.91)
	_box(-3.56,-8.01,3.7,V)
	_nest(-6.47,-8.6)
	_screen(8.57,-9.95,8.79,W)
	_tree(4.91,-11.19,6.67)
	_bush(5.26,-9.41,C,1.04)
	_link(-14.48,-9.65,1.99,1.03)
	_path(1.42,-13.91,-5.23,1.12)
	for j in 3:_frame(-6.38+2.43*j,-11.65)
	_rail(-9.58,-2.49,-16.26)
	_drift(5.69,-15.37,W)

func _frame(x,z):
	p.shade(x,z,1.97,3.23,.51,.7)
	p.wall(x,.27,z,1.92,.54,3.16)
	p.box(x,.174,z,1.84,.348,3.11,"60412e")
	for s in [-1.,1.]:
		p.box(x+.925*s,.214,z,.108,.428,3.19,"946441")
		p.box(x,.214,z+1.57*s,1.92,.428,.109,"bc8652")
	for i in 3:
		g.bed(p,x,z+(i-1)*.92,1.61,.81,.36,[V,R,W][i])
		p.box(x,.516,z+(i-1)*.92+.46,1.98,.082,.082,"e1d2ac")
	for s in [-1.,1.]:
		p.box(x+s*.91,.511,z,.092,.084,3.12,"dfc195")
