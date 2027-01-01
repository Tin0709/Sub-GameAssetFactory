extends "yard_plot.gd"

func layout():
	match address:
		"Oak-2":_hale()
		"Oak-3":_parrish()
		"Oak-4":_tyler()
		"Oak-5":_avery()
		"Oak-6":_monroe()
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
	_hoop(4.14,10.25)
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
	_fence_x(-10.44,-11.93,-3.92)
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
func _tyler():
	# This corner house hosts cookouts. Leave the back door in line with
	# the service lane, and a separate path to the firewood by the truck.
	_front(1.76,"ba7855")
	_parking(8.08,3.22,3.81,"998775")
	p.frame=Transform3D(Basis.IDENTITY,Vector3(8.08,.023,9.4))
	preload("../mill_pickup.gd").pickup(p,"375265")
	p.frame=Transform3D.IDENTITY
	_link(13.27,1.03,6.16,1.18,"b49c7f")
	_post(5.67,14.47,"944535")
	_tree(-8.59,8.46,7.74)
	_hedge(-9.77,3.91,16.37,1.31,"",true)
	_hedge(-5.62,13.77,8.3,.71)
	_border(-4.32,14.58,5.16,W)
	_bush(-7.4,13.06,C,1.17)
	_drift(-8.15,9.89,Y)
	_link(10.42,-6.58,-.8,.9)
	_path(-7.19,-8.27,10.88,1.16)
	_link(-7.69,-6.59,-5.38,1.07)
	_spire(2.2,7.62,2.07)
	_box(4.48,6.7,2.36,C)
	_drift(3.55,10.62,W)
	_path(.0,-10.84,-5.65,1.48,"af9988")
	_pavers(-3.34,-8.08,5.13,3.74,"a87c61")
	_grill(-5.07,-7.81)
	_string_lights(-5.79,-.92,-9.81)
	_hedge(-9.61,-7.16,5.69,.82,"",true)
	_pot(-5.78,-6.47,C)
	_pot(-1.15,-6.47,W)
	_rail(1.14,10.29,-10.08)
	_tree(8.7,-7.83,6.6)
	_drift(7.16,-8.96,Y)
	# Two cedar herb boxes, with a dry gap to kneel between them.
	for x in [2.51,5.17]:_box(x,-8.82,2.16,W if x<4. else Y)
	_link(-6.69,.79,7.93,1.04)
	_path(7.97,-6.2,3.19,1.22)
	_fence_x(10.42,-9.93,2.81)
	_logs(9.39,-2.72)

func _grill(x,z):
	p.shade(x,z,.89,1.56,.52,.64)
	p.wall(x,.56,z,.74,1.12,1.54)
	for j in [-1,1]:
		for k in [-1,1]:
			p.box(x+.25*j,.44,z+.45*k,.077,.88,.084,"364041")
			p.box(x+.25*j,.099,z+.45*k,.143,.19,.18,"222424")
		p.box(x,.897,z+.76*j,.62,.066,.33,"be8349")
	p.box(x,.27,z,.535,.08,.976,"56534b")
	p.box(x,.804,z,.71,.36,1.13,"323336")
	p.box(x,1.013,z,.77,.058,1.17,"68675f")
	for i in 9:p.box(x,1.048,z-.47+i*.115,.64,.025,.055,"2d3030")
	p.box(x-.36,1.206,z,.081,.46,1.13,"3c4546")
	p.box(x-.403,1.463,z,.176,.106,1.04,"263337")
	p.box(x-.51,1.343,z,.064,.071,.429,"ab784a")

func _string_lights(a,b,z):
	for x in [a,b]:
		p.wall(x,1.42,z,.15,2.84,.15)
		p.box(x,1.42,z,.143,2.84,.143,"805239")
		p.box(x,2.862,z,.188,.055,.188,"b48a57")
	var step=(b-a)/13.
	for i in 13:
		var x=a+(i+.5)*step
		var y=2.7-.286*sin(PI*(i+.5)/13.)
		p.box(x,y,z,step,.028,.022,"403b2e")
		p.box(x-step*.5,y,z,.03,.08,.03,"403b2e")
		p.box(x,y-.068,z,.064,.133,.062,"474339")
		p.box(x,y-.186,z,.101,.133,.102,"ffe197")

func _logs(x,z):
	p.shade(x,z,1.06,2.87,.35,.53)
	p.wall(x,.59,z,1.02,1.18,2.7)
	for s in [-1,1]:
		for k in [-1,1]:p.box(x+.47*s,.618,z+1.3*k,.108,1.24,.107,"745437")
	for j in 5:
		for k in 10-j%2:
			var zz=z+(k-4.5+.5*(j%2))*.243
			var w=1.03+.051*((k+j)%3)
			p.box(x,.15+j*.218,zz,w,.213,.219,"765038" if k%2 else "543a2b")
			for s in [-1,1]:p.box(x+w*.5*s,.15+j*.218,zz,.012,.167,.178,["c18b56","aa814c","966333"][k%3])
	p.box(x,1.27,z,1.34,.075,2.94,"526455")

func _avery():
	# A porch birder. The sightline to the feeding station is deliberately
	# free of tall planting. The denser shelter belt wraps the east lawn.
	_front(1.68,"a89b84")
	_parking(-8.13,8.91,3.76,"928875")
	_link(8.34,-6.25,-1.18,.97)
	_post(-5.83,14.44,"405a53")
	_rail(5.71,10.03,14.47)
	_tree(8.68,10.03,7.38)
	_rail(-9.71,-7.1,-9.99)
	_bush(8.15,13.06,W,1.28)
	_nest(-4.59,13.04)
	_drift(-3.55,12.36,W)
	_drift(7.06,10.53,V)
	_border(8.76,13.92,2.37,W)
	_bush(-2.34,9.33,Y,.95)
	_drift(3.06,12.88,Y)
	_feeder(4.12,11.59)
	_hedge(5.8,11.2,3.47,.61,"",true)
	_path(-7.23,-8.41,8.89,.99)
	_screen(-9.68,-4.61,9.19,W)
	_bush(-9.22,2.48,"",1.31)
	_box(-5.29,-7.41,3.24,Y)
	# Short fieldstone terrace under the reading table.
	_pavers(-1.52,-7.92,3.67,3.3,"b5a584")
	_link(-9.96,-7.73,2.22,.76)
	_path(-7.24,-9.57,-8.44,.98)
	_tree(6.18,-7.83,6.32)
	_bath(3.09,-7.47,W)
	_fence_x(10.3,-9.78,4.99,true)
	_hedge(6.52,-9.76,6.23,.86)
	_drift(8.66,-7.8,V)
	_bench(8.67,-3.57,-1)
	_pavers(8.54,-3.45,1.58,2.69)
	_path(8.54,-2.07,7.29,1.05)
	_link(7.84,6.87,9.07,1.04)
	g.fern(p,9.67,9.18)
	_nest(9.75,-5.23)
	_border(5.14,-6.16,2.48,W)
	g.fern(p,4.92,-8.07)

func _feeder(x,z):
	p.shade(x,z,.41,.49,.61,.76)
	p.wall(x,.86,z,.216,1.72,.218)
	p.box(x,.863,z,.122,1.72,.126,"67472c")
	p.box(x,1.623,z,.93,.092,.67,"9c6e3f")
	p.box(x,1.682,z,.74,.048,.492,"cfac66")
	for i in [-1,1]:
		for j in [-1,1]:p.box(x+i*.343,1.89,z+j*.194,.052,.476,.049,"c29460")
	for i in 4:p.box(x,2.14+i*.068,z,.996,.078,.82-i*.19,"39544e")
	p.box(x+.3,1.781,z+.27,.236,.134,.126,"9b3529")
	p.box(x+.39,1.863,z+.27,.112,.101,.119,"b5402c")
	p.box(x+.461,1.86,z+.27,.051,.042,.055,"d9852f")
	p.box(x+.142,1.77,z+.27,.124,.059,.081,"823228")

func _monroe():
	# A little-league family. The long clear strip behind the house is
	# kept for catch, with a plank target and practice balls.
	_front(1.74,"b5a892")
	_parking(8.35,11.08,3.64,"a09684")
	_post(5.88,14.27,"8d3726")
	_link(11.91,1.13,6.51,1.14,"b8aa93")
	picket._pickets(-9.89,-1.16,13.49)
	picket._pickets(1.69,4.95,13.49)
	_border(-5.32,14.19,8.22,V)
	_box(3.27,9.42,2.8,R)
	_hedge(-6.96,7.74,4.87,1.03,"",true)
	_spire(-6.82,11.11,1.67)
	_tree(-4.83,10.18,6.42)
	_drift(-4.27,11.84,W)
	_fence_x(-10.18,-9.71,13.46)
	_path(-8.49,-8.98,12.86,1.09)
	_link(12.46,-7.91,-.66,.77)
	_rail(-10.07,-7.46,-9.95)
	_rail(-5.3,9.91,-9.95)
	_hedge(1.2,-9.26,7.11,.58)
	_tree(8.55,-5.24,6.13)
	_drift(7.39,-6.54,C)
	_border(6.82,-9.41,3.63,Y)
	_bush(-6.42,-6.89,W,1.13)
	_path(-6.4,-10.65,-7.57,.95)
	_link(-8.32,-7.91,-6.92,.91)
	_target(5.29,-7.93)
	p.patch(-4.36,-7.98,1.42,1.45,"a78458",.014)
	p.patch(-4.24,-7.98,.177,.612,"ebd8ac",.031)
	p.patch(4.35,-7.93,1.29,1.35,"ae8b5d",.014)
	p.patch(4.22,-7.93,.43,.436,"e4d6bc",.031)
	_bench(-9.41,4.46,1)
	_nest(-9.61,.41)

func _target(x,z):
	p.wall(x,1.04,z,.19,2.08,2.13)
	for j in 11:
		p.box(x,1.,z+(j-5)*.179,.091,2.,.171,"987048" if j%2 else "a3784c")
	for s in [-1,1]:
		p.box(x+.085,1.01,z+s*.88,.141,2.02,.147,"644736")
		p.box(x-.05,1.,z+s*.405,.022,1.03,.072,"f0e1bb")
		p.box(x-.052,1.+s*.483,z,.027,.067,.747,"f0e1bb")
		p.box(x+.068,1.+s*.72,z,.062,.116,1.69,"65412d")
	p.box(x-.066,.98,z,.043,.218,.211,"aa3d2b")
	for i in 3:
		p.box(x-.51+i*.113,.093,z-.86+.053*i,.092,.091,.089,"dfcfaf")
