extends "yard_plot.gd"
## Four legacy homes. Their own walks, letterboxes, wooden fences, outdoor
## furniture and vegetable beds are part of the original architecture.
func layout():
	match address:
		"SF-01":_miller()
		"SF-02":_laurel()
		"SF-03":_hawkins()
		"SF-10":_holloway()

func _miller():
	# Under the carport a weekend canoe is laid up on two trestles.
	_front(1.82)
	_parking(7.865,11.08,4.14,"aca694")
	_link(12.74,.28,5.78,1.21)
	_plant(address)
	_tree(-8.18,11.66,6.8)
	_fence_x(-9.75,-4.74,13.78)
	_hedge(-2.69,11.44,3.59,.85,"",true)
	_bench(-4.36,11.83,2)
	_link(7.73,-6.98,-1.65,1.)
	_path(-6.76,-7.91,7.22,1.08)
	_link(-8.27,-6.22,.4,.87)
	_tree(7.79,-6.66,5.74)
	_bush(5.98,-7.79,Y)
	_pot(-5.53,-5.79,C)
	_drift(3.21,14.94,W)
	# The masonry backstop is at z=-2.4. Store the hull parallel to
	# the outer posts on the apron, clear of the bench, washer and gate.
	if "--prior-aisles" in OS.get_cmdline_user_args():_canoe(7.75,-1.48)
	else:_canoe(8.54,2.91)

func _canoe(x,z):
	for s in [-1,1]:
		for t in [-1,1]:p.box(x+.54*t,.296,z+s*1.16,.133,.592,.178,"775237")
		p.box(x,.604,z+s*1.16,1.41,.12,.23,"b48851")
	for j in range(-4,5):
		var w=[1.09,1.02,.874,.65,.361][absi(j)]
		var h=.36+.019*j*j
		p.box(x,.729,z+j*.532,w,.137,.533,"7b4329")
		for t in [-1,1]:
			p.box(x+t*(w-.084)*.5,.726+h*.5,z+j*.532,.104,h,.534,"b1422c")
			p.box(x+t*(w-.084)*.5,.739+h,z+j*.532,.13,.082,.531,"e5b06b")
		if absi(j)==2:p.box(x,1.,z+j*.532,w,.071,.33,"c99754")
	p.wall(x,.58,z,1.03,1.16,4.79)

func _laurel():
	# The shallow bungalow has a shady laundry court and a retired
	# teacher's bluebird garden. A gap through the hedge faces the porch.
	_parking(7.63,5.99,3.65,"ad947a","526955",11.18)
	_path(.12,11.06,12.46,1.87)
	_link(13.21,-3.52,1.01,1.45)
	_path(-2.81,13.95,verge,1.4)
	_link(13.21,1.03,5.76,1.19)
	_hedge(-6.59,14.89,4.96,.67,W)
	_hedge(2.34,14.92,5.68,.71)
	_tree(-8.,12.73,6.82)
	_nest(-5.97,11.67)
	_nest(-4.66,12.36)
	_bath(-3.91,9.72,V)
	_box(3.83,8.57,2.38,V)
	_fence_x(-9.62,-7.83,13.71,true)
	_path(-6.51,-5.94,8.04,1.)
	_link(8.16,-6.99,-.92,.91)
	_link(-5.17,-5.98,-3.31,.79)
	_tree(8.12,-2.57,5.08)
	_bush(6.42,-4.92,W,.9)
	_drift(2.46,-10.37,V)
	_border(-2.39,-10.68,4.2,V)

func _hawkins():
	# A small backyard stage with the swing as the first row of seats.
	_front(1.89)
	_parking(-8.07,6.43,3.71,"a09788")
	_link(14.08,-6.21,-1.01,1.17)
	picket._pickets(2.01,9.34,13.96)
	_fence_x(9.34,2.03,13.88,true)
	_border(5.54,13.12,6.77,C)
	_tree(7.22,9.18,6.43)
	_box(-3.71,10.27,2.63,R)
	_hedge(-3.71,12.32,3.78,.84,W)
	_spire(-5.39,8.25,1.82)
	_bench(5.28,11.61,2)
	_link(8.37,1.05,6.64,.97)
	_path(6.63,-7.27,8.85,.99)
	_tree(-8.76,-1.57,5.93)
	_bush(-5.27,-10.34,W,1.1)
	_stage(-.24,-7.69)
	_bush(6.39,-8.29,V,.84)

func _stage(x,z):
	for j in 8:p.box(x,.136,z+(j-3.5)*.264,2.41,.274,.252,"ae7244" if j%3 else "976239")
	for s in [-1,1]:
		p.box(x+1.154*s,1.16,z-.88,.12,2.32,.139,"70452e")
		for j in 3:p.box(x+(.615+j*.175)*s,1.32,z-.81,.176,1.96,.08+j*.04,"ab4938" if j!=1 else "843a32")
	p.box(x,2.27,z-.86,2.56,.18,.21,"31595c")
	for j in 7:p.box(x+.332*(j-3),2.108,z-.86,.18,.147,.143,"f6bc5f")
	p.wall(x,1.15,z-.89,2.39,2.3,.14)

func _holloway():
	# Align to the existing farm track. The laundry and kitchen beds
	# stay inside the service loop, the farm gate opens toward the barn.
	_path(0.,8.64,15.12,1.8,"bea57a")
	p.patch(7.82,11.43,3.97,11.81,"a49a86",.018)
	_link(13.36,.91,5.82,1.26)
	_tree(-10.38,8.41,7.36)
	_tree(12.11,-6.32,7.87)
	_tree(-13.87,-11.44,6.69)
	_tree(8.33,-16.84,5.93)
	_rail(-10.95,-8.43,11.87)
	_rail(-6.23,-2.14,11.87)
	_box(-4.12,9.67,3.39,Y)
	_hedge(3.14,11.41,3.56,.78,W)
	_border(3.41,10.44,3.14,R)
	_fence_x(-15.25,-16.,6.11)
	_rail(-15.26,-2.73,-16.68)
	_rail(.62,12.18,-16.68)
	_drift(10.29,-14.88,W)
	_link(10.94,-8.61,-.97,1.28)
	_path(-7.59,.77,10.29,1.18)
	_link(.14,-13.37,-6.95,1.22)
	_path(-12.78,-10.72,-.48,1.12)
	_link(-11.32,-13.34,7.88,1.22)
	_path(.02,-10.68,-8.34,1.09)
	_path(7.31,-10.66,5.49,1.15)
	_box(-8.21,-6.55,5.14,C)
	_bench(-11.64,6.27,1)
	_bush(-9.76,6.38,W)
	_spire(-13.98,2.46,2.36)
	_pot(5.16,9.32,V)
	_bench(10.73,-9.63,-1)
	_rinse(-10.37,-8.67)
	for j in 3:
		var x=10.73+j*1.52
		_box(x,5.17,1.36,[W,Y,C][j])
		_box(x,3.69,1.36,[V,C,Y][j])
	_rail(10.21,14.94,6.9)

func _rinse(x,z):
	# Produce washing station between the vegetable rows and back steps.
	for s in [-1,1]:
		for t in [-1,1]:p.box(x+.96*s,.432,z+.497*t,.098,.866,.12,"82573d")
		p.box(x+1.08*s,.918,z,.09,.315,1.14,"98a8a3")
		p.box(x,.918,z+.54*s,2.1,.315,.087,"8a9a95")
	p.box(x,.83,z,2.17,.164,1.04,"607777")
	p.box(x,.963,z,2.06,.019,.978,"76a9a4")
	p.box(x+1.06,.762,z-.53,.097,1.53,.098,"485b60")
	p.box(x+.82,1.52,z-.53,.55,.083,.098,"617779")
	p.box(x+.56,1.46,z-.53,.087,.15,.098,"566762")
	p.wall(x,.48,z,2.21,.96,1.13)
