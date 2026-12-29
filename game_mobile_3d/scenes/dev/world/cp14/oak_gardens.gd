extends "yard_plot.gd"

func layout():
	match address:
		"Oak-2":_hale()
		"Oak-3":_parrish()
		_:assert(false,"Unknown Oak Street address")

func _hale():
	# Family court on the carport side, clear of the car's turning path.
	_front(1.77,"c4b59f")
	_parking(8.91,11.08,3.76,"a19c91","b8a581",16.4,true)
	_link(9.25,.68,7.1,1.28,"b5ab96")
	_post(6.39,21.32,"445755")
	for pair in [[-9.84,-1.76],[1.34,6.02]]:
		var a=pair[0]
		var b=pair[1]
		_hedge((a+b)*.5,20.39,b-a-.48,.86)
		for x in [a,b]:
			p.wall(x,.57,20.39,.46,1.15,.49)
			p.box(x,.545,20.39,.426,1.09,.48,"9b4b39")
			for j in 5:p.box(x,.161+j*.185,20.39,.441,.018,.496,"c78763")
			p.box(x,1.14,20.39,.57,.112,.61,"ddccb1")
			p.box(x,1.226,20.39,.441,.063,.472,"f1dfc1")
	_border(-6.98,21.27,5.16,Y)
	_border(3.37,21.28,3.41,W)
	_hedge(-10.09,12.94,13.65,1.14,"",true)
	_tree(-7.65,12.96,7.15)
	_drift(-7.58,11.76,W)
	_bush(-8.7,14.12,Y,1.28)
	for x in [-1.96,1.54]:
		_spire(x,7.43,1.75)
		_bush(x,8.46,W,.73)
	_box(-4.47,7.23,3.2,Y)
	_border(4.91,8.05,3.54,C)
	# Rust red surface, pale foul line and white enamel backboard.
	p.patch(4.16,13.93,5.7,7.55,"ac7458",.018)
	_hoop(4.14,10.01)
	for x in [2.93,5.35]:p.patch(x,12.82,.065,5.73,"e6cfa9",.029)
	p.patch(4.14,15.71,2.48,.074,"e6cfa9",.031)
	_bush(1.93,18.66,Y,.8)
	_border(4.65,18.48,2.8,Y)
	# A red pull wagon parked near the chalk hopscotch.
	p.frame=Transform3D(Basis.IDENTITY,Vector3(-3.21,0,15.31))
	picket._toy_wagon()
	p.frame=Transform3D.IDENTITY
	for j in 5:
		for k in (2 if j%2 else 1):
			var x=-3.45+(k-.5)*.61 if j%2 else -3.45
			var z=10.73+j*.61
			p.patch(x,z,.595,.595,["a37859","bc9765"][j%2],.023)
			p.patch(x,z,.511,.511,["da8565","ebcd7f","829ba1"][j%3],.03)
	# From the kitchen side around to the original double swing.
	_link(9.96,-8.7,-1.13,.91)
	_path(-8.63,-7.85,9.49,1.13)
	_link(-7.26,-8.04,-1.46,1.12)
	_fence_x(-10.58,-11.88,5.86)
	_rail(-10.47,-5.97,-12.03)
	_rail(-4.18,10.38,-12.03)
	_fence_x(10.52,-11.91,-2.16)
	_path(-5.1,-12.43,-7.91,.97)
	_tree(8.59,-7.7,6.43)
	_screen(9.91,-6.9,6.89,W)
	_drift(7.44,-10.69,C)
	_nest(-9.58,-10.68)
	_bush(-8.35,-10.21,Y,1.2)
	# Bark chips extend beyond the swing arc. Seat faces the play area.
	p.patch(1.41,-8.56,4.55,4.74,"92694a",.014)
	_pavers(-2.,-9.5,1.69,2.75)
	_bench(-2.1,-9.51,1)
	_sandpit(5.84,-7.07)
	_hedge(1.47,-11.48,5.11,.66)

func _hoop(x,z):
	p.shade(x,z,.62,.54,.42,.64)
	p.wall(x,1.5,z,.18,3.,.18)
	p.box(x,1.665,z,.144,3.33,.141,"495253")
	p.box(x,.161,z,.46,.32,.46,"8b8579")
	p.box(x,3.18,z+.28,.127,.128,.65,"485355")
	p.box(x,3.21,z+.6,1.61,1.05,.13,"ece4d2")
	for side in [-1,1]:
		p.box(x+.325*side,3.18,z+.672,.045,.47,.023,"aa3829")
		p.box(x,3.18+.233*side,z+.672,.69,.046,.023,"aa3829")
		p.box(x+.241*side,2.975,z+.929,.045,.046,.509,"be4c26")
		p.box(x,2.975,z+.929+.235*side,.458,.046,.049,"be4c26")
		for i in 3:
			p.box(x+.218*side,2.827,z+.77+i*.16,.024,.278,.024,"e2dac7")
			p.box(x+.16*(i-1),2.827,z+.929+.219*side,.024,.278,.024,"e2dac7")

func _sandpit(x,z):
	p.wall(x,.132,z,2.47,.26,2.32)
	p.patch(x,z,2.41,2.28,"ddba7a",.148)
	for s in [-1,1]:
		p.box(x,.143,z+1.11*s,2.53,.278,.151,"a76839")
		p.box(x+1.18*s,.146,z,.164,.281,2.06,"92572f")
		p.box(x+1.18*s,.309,z,.296,.057,2.37,"c68747")
	for j in 3:
		p.box(x-.54,.218+j*.146,z+.34,.52-j*.092,.15,.48-j*.073,"caa05f")
	p.box(x+.63,.287,z-.45,.243,.279,.252,"3e7790")
	p.box(x+.63,.427,z-.45,.292,.045,.304,"89b4bc")
	p.box(x+.63,.454,z-.45,.222,.012,.232,"20485d")
	p.box(x+.24,.19,z+.36,.051,.057,.54,"ba3927")
	p.box(x+.24,.199,z+.71,.17,.077,.22,"e95430")

func _parrish():
	# Open front and an offset porch walk. Fabric colours repeat outside
	# the bay window. A side path runs from the bench to the drying yard.
	_front(1.72,"ba815e")
	_parking(8.15,4.02,3.63,"948366")
	for x in [7.41,8.89]:_path(x,4.2,21.22,.66,"b6a889")
	_post(5.66,21.51,"37665d")
	_link(9.85,.64,6.3,1.02,"c18c60")
	_box(3.43,8.91,4.15,V)
	_spire(5.47,11.28,2.08)
	_hedge(5.47,15.22,5.66,.72,"",true)
	_tree(-8.7,16.73,7.31)
	_drift(-8.,18.33,V)
	_bush(-9.6,15.,W,1.15)
	_nest(-9.7,19.83)
	_link(14.22,-7.22,-1.14,1.02)
	_path(-7.86,-9.91,14.77,1.24)
	_pavers(-4.65,12.69,4.59,1.94,"a78c73")
	_bench(-4.72,12.52)
	_arbor(-4.72,12.34)
	_pot(-6.63,13.39,V)
	_pot(-2.8,13.39,W)
	for x in [-5.98,-4.43,-2.88]:
		_border(x,8.26,1.39,V if x==-4.43 else W)
	_hedge(-9.7,3.95,15.86,1.41,"",true)
	# Four beds separated by a narrow cross aisle, like blocks in a quilt.
	for i in 2:
		for j in 2:
			_box(-6.01+i*2.79,16.19+j*2.03,2.02,[W,R,V,W][i+j*2])
	picket._pickets(-7.01,-1.87,20.56)
	_border(-4.48,21.33,4.03,V)
	_bath(2.59,16.84,R)
	_drift(3.42,20.52,W)
	_fence_x(10.53,-11.6,18.71)
	_screen(9.31,-5.11,10.02,W)
	_tree(7.31,-8.85,5.76)
	_bush(6.11,-10.41,R)
	_box(2.14,-8.59,3.22,V)
	_link(-10.34,-8.46,4.83,.83)
	_path(4.34,-12.49,-10.78,.91)
	_rail(-10.47,3.29,-12.09)
	_rail(5.55,10.37,-12.09)
	_hedge(-7.11,-11.51,6.1,.78)
	_clothesline(-3.46,-7.63)
	_pot(.46,-6.12,W)
	_border(-3.59,-5.98,3.39,R)
	_drift(7.38,-11.27,W)

func _arbor(x,z):
	for s in [-1,1]:
		for t in [-1,1]:
			var xx=x+1.57*s
			var zz=z+.73*t
			p.wall(xx,1.18,zz,.142,2.36,.141)
			p.box(xx,1.18,zz,.142,2.36,.141,"e1cfaa")
			p.box(xx,.212,zz,.293,.424,.293,"87765c")
		p.box(x,2.32,z+.73*s,3.85,.191,.152,"c6ae89")
		for i in 5:p.box(x+1.57*s,.53+i*.38,z,.081,.075,1.45,"a18159")
	for i in 9:p.box(x-1.84+i*.46,2.51,z,.116,.19,2.12,"eddbbc")
	for j in 6:
		g.shrub(p,x-1.57,z-.32+.25*(j%2),.72,.74,V if j%2 else "",j*.4)
	g.bed(p,x-.89,z-.39,1.92,.65,2.57,V)
	g.bed(p,x+1.14,z+.32,.95,.69,2.57,W)

func _clothesline(x,z):
	for s in [-1,1]:
		p.box(x+s*2.47,1.,z,.114,2.,.118,"826343")
		p.box(x+s*2.47,1.94,z,.17,.14,.17,"c89658")
		p.wall(x+s*2.47,1.,z,.125,2.,.125)
	p.box(x,1.86,z,4.94,.026,.032,"594936")
	for j in 3:
		var xx=x+(j-1)*1.49
		p.box(xx,1.31,z,1.341,1.12,.047,["ddc497","e7dcc6","6f9c8e"][j])
		for s in [-1,1]:
			p.box(xx+s*.55,1.89,z,.068,.165,.089,"aa7237")
			p.box(xx,.85,z+s*.028,1.33,.071,.014,"9d5037" if j==0 else "507068")
			if j!=1:continue
			for i in 5:
				for k in 5:
					var shape=["01010","12221","02320","12221","01010"][i][k].to_int()
					if shape:p.box(xx+(k-2)*.168,1.352+(i-2)*.168,z+s*.027,.168,.168,.01,["","bd794d","994839","336255"][shape])
