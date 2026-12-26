extends RefCounted
## East of the 100 m town boundary. All lots face their approach in local +Z.
func build(p,county_surface:=false):
	p.frame=Transform3D.IDENTITY
	for spec in [[preload("farmhouse.gd"),144.,5.,0.],[preload("red_barn.gd"),176.,-18.,0.],[preload("tool_shed.gd"),200.,5.,-90.]]:
		var lot=spec[0].new()
		p.add_child(lot)
		lot.position=Vector3(spec[1],0.,spec[2])
		lot.rotation.y=deg_to_rad(spec[3])
		if spec[0]==preload("tool_shed.gd"):lot.county_access=county_surface
		lot.build(p.homes.size())
		p.homes.append(lot)
		p.buildings+=1
	p.patch(159,-2,118,120,"869449",-.097)
	if not county_surface:
		p.patch(167,24,102,8.56,"817d70",-.039)
		p.patch(167,24,102,6.961,"645f55",-.017)
		for j in 17:p.patch(119+j*6,24,2.8,.132,"c79d54",-.004)
	p.poles([Vector2(92,29.25),Vector2(116,29.25),Vector2(142,29.25),Vector2(164,29.25),Vector2(191,29.25),Vector2(217,29.25)])
	p.poles([Vector2(164,29.25),Vector2(164,13),Vector2(164,-6)])
	path(p,Vector2(155.,21.),Vector2(157.,7.),5.73,.0)
	path(p,Vector2(157.,7.),Vector2(176.,2.),6.54,.006)
	path(p,Vector2(144.,16.),Vector2(156.,16.),1.626,.012)
	path(p,Vector2(144.,16.),Vector2(144.,12.),1.846,.019)
	path(p,Vector2(176.,2.),Vector2(176.,-11.),7.477,.011)
	path(p,Vector2(176.,2.),Vector2(198.,5.),7.166,.016)
	p.patch(179.,2.7,21.,12.66,"a38458",-.066)
	path(p,Vector2(187.,5.),Vector2(187.,-34.),4.256,.013)
	path(p,Vector2(187.,-34.),Vector2(176.,-34.),4.578,.021)
	path(p,Vector2(176.,-34.),Vector2(176.,-27.),4.89,.027)
	path(p,Vector2(144.,-4.),Vector2(158.,-6.),1.416,.003)
	# Low verge, set back from the entrance and the feed truck loop.
	for a in [[121,20,14],[150,20,4],[173,20,24],[200,20,25],[175,-44,37],[139,-33,18]]:
		for j in a[2]:
			var h=.171+.251*(.5+.5*cos(j*7.72))
			p.box(a[0]+j-a[2]*.5,h*.5-.093,a[1]-.314*sin(j*.8)-.662,1.035,h,.404+.233*cos(j*9.),["727f36","687937","95a643"][j%3])
	# Round over the valley behind the yard. Leave the back fields open.
	for j in (0 if p.rural_exit else 5):
		for k in 16:
			var z=-80.+k*10
			var y=roundf((j+1.)*(4.+1.54*cos(.1*z)))
			p.box(223.+10*j,y*.5-1.,z,10.,y+2.,10.,"556536")
			for i in (2 if j<2 else 1):p.tree(223.+10*j+p.rng.randf_range(-5.,5.),z+p.rng.randf_range(-4.,4.),p.rng.randf_range(9.,16.),y,false)
	for j in (0 if p.rural_exit else 2):
		for k in 10:
			var x=198.+10*j
			var z=(66+k*10)
			for s in [-1,1]:
				p.box(x,k*2-1,z*s,10,4*k+2,10,"677340")
				p.tree(x,z*s,13.,4.*k,false)
	for j in (22 if p.rural_exit else 85):
		var x=p.rng.randf_range(107.,216.)
		var z=p.rng.randf_range(-58.,-48.) if j%2 else p.rng.randf_range(37.,56.)
		if p.rural_exit and x>178. and z<0.:continue
		p.tree(x,z,p.rng.randf_range(6.,14.),0.,false)
	for a in [[114,9,11],[157,-34,12],[163,-38,11],[191,-41,10],[118,-6,12],[113,-17,10],[133,12,11],[132,-11,10],[127,18,8],[136,17,6],[163,-18,9],[207,14,9],[211,-11,11],[214,-23,8],[212,2,12],[121,34,10]]:
		p.tree(a[0],a[1],a[2])

func path(p,a,b,w,h):
	var c=a.lerp(b,.5)
	p.place(c.x,c.y,-rad_to_deg((b-a).angle()))
	var length=a.distance_to(b)
	p.patch(0,0,length+.829,w,"ac9268",-.056+h)
	for side in [-1,1]:
		p.patch(0,.193*w*side,length,.387,"937a54",-.055+h)
		for i in int(length):
			p.patch(i-length*.5,side*(w*.5+.018),1.035,.236+.396*sin(i*.71)*sin(i*.71),"998657",-.072+h)
	p.frame=Transform3D.IDENTITY
