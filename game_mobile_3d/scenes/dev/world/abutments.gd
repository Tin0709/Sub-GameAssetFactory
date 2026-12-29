extends RefCounted
## Deck local X runs along the roadway. Bed profiles are not symmetric:
## face each dry voxel separately, leaving the surveyed flow channel open.
func build(p,land,wood,y,width,length):
	var half=width*.5
	var end=length*.5
	for s in [-1,1]:
		var z=(half-.29)*s
		if wood:
			preload("deck_occluder.gd").rail(p,y+.439,z+s*.167,length,.132,.109,"744224")
			preload("deck_occluder.gd").rail(p,y+.119,z,length,.155,.186,"ad7143")
			for i in 16:p.box(-15+i*2,y+.953,z+s*.166,.215,.054,.226,"c58e56")
		else:
			# Consistent edge stripe, expansion joints and a raised kerb.
			var shoulder=3.66 if absf(p.frame.basis.x.x)>.9 else 3.18
			p.box(0,y+.012,shoulder*s,length,.014,.144,"d8d0b2")
			preload("deck_occluder.gd").rail(p,y+.063,z,length,.182,.533,"afac9d")
			preload("deck_occluder.gd").rail(p,y+.57,z+s*.165,length,.14,.112,"757973")
			for i in 14:p.box(-13+i*2,y+.665,z+s*.063,.163,.07,.042,"8e887c")
			for j in [-11.67,11.67]:
				p.box(j,y+.006,s*(shoulder+.16)*.5,.064,.006,shoulder+.16,"555451")
			for q in [-1,1]:
				var x=q*(end-.18)
				p.box(x,y+.478,z,.46,1.035,.54,"a39e91")
				p.box(x,y+1.01,z,.514,.088,.581,"ccc6af")
				p.box(x,y+1.37,z,.134,.679,.136,"5c6159")
				p.box(x+.115*q,y+1.44,z,.111,.746,.342,"39362f")
				for j in 3:
					p.box(x+.178*q,y+1.191+j*.241,z,.027,.118,.33,"ffc03d")
				p.wall(x,y+.79,z,.46,1.58,.54)
		# Stringers with flanges and bearing plates under the rim.
		for offset in [.47,half*.72]:
			var lane=(half-offset)*s
			p.box(0,y-.775,lane,length-.13,.485,.203,"633922" if wood else "545a59")
			p.box(0,y-1.023,lane,length-.09,.12,.359,"8c562e" if wood else "71726a")
		if wood:trestle(p,y,s)
		else:revetment(p,land,y,s)

func trestle(p,y,side):
	var x=4.68*side
	p.box(x,y-1.218,0,.58,.285,3.69,"71442b")
	for t in [-1,1]:
		p.box(x,y-4.,1.22*t,.395,5.61,.399,"69422b")
		p.box(x,y-1.45,1.22*t,.436,.138,.441,"464444")
		var a=Vector3(x+.246*t,y-1.52,-1.29*t)
		var b=Vector3(a.x,y-3.61,1.29*t)
		var axis=Basis.looking_at(b-a).scaled_local(Vector3(.143,.232,a.distance_to(b)))
		p.batch(p.frame*Transform3D(axis,(a+b)*.5),Color("885733"))
		p.wall(x,y-4.,1.22*t,.395,5.61,.399)
	p.wall(x,y-2.46,0,.58,2.36,2.48)

func revetment(p,land,y,side):
	for j in range(-5,5):
		var z=j+.5
		var bank=0
		for i in 12:
			var v=p.frame*Vector3((i+.5)*side,0,z)
			if land.ground(v.x,v.z)>y-.61:
				bank=i
				break
		if bank<2:continue
		var x=(bank-.054)*side
		p.box(x,y-2.85,z,.366,4.96,.998,"79766a" if j%2 else "847f72")
		p.box(x-side*.08,y-.934,z,.463,.731,1.,"aca593")
		p.box(x-side*.105,y-1.341,z,.379,.108,1.,"585b54")
		p.wall(x,y-2.85,z,.37,4.96,1.)
		if j in [-5,4]:
			# Low wing walls keep the raw road fill behind the headwall.
			for step in 3:
				var cap=y-.34-.534*step
				var q=x+side*(.63+step*1.24)
				var edge=signf(z)*4.863
				p.box(q,cap-2.21,edge,1.24,4.42,.453,"857f72")
				p.box(q,cap,edge,1.24,.17,.514,"a7a494")
				p.wall(q,cap-2.21,edge,1.24,4.42,.453)
