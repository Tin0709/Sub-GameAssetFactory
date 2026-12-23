extends "res://scenes/dev/eastgate/retail.gd"

func island(x:float,z:float,k:=1.) -> void:
	box(x,.01,z,2.74*k,.39,1.49*k,TEAL,.09)
	box(x,.4,z,2.86*k,.14,1.57*k,TRIM,.08)
	box(x,.54,z,2.58*k,.021,1.34*k,"594538")
	hit(x,0,z,2.8*k,.65,1.5*k)
	for j in int(20*k):
		var dx:=rng.randf_range(-1.23,1.23)*k
		var dz:=rng.randf_range(-.59,.59)*k
		var h:=rng.randf_range(.2,.73)
		block(Vector3(x+dx,.53+h*.4,z+dz),Vector3(.23,h,.22),Color(LEAF[j%4]),Basis(Vector3.BACK,dx*-.49))
	for s in [-1.,1.]:
		ivy(Vector3(x+s*.81*k,.92,z+.8*k),5,.75)

func clock_face() -> void:
	for s in [-1,1]:
		box(180+s*.84,10.04,78,.058,5.89,.058,BRONZE)
	for r in [1.48,1.34,1.22]:
		tube(Vector3(180,9.3,77.93),Vector3(180,9.3,78.58-r*.25),r,Color(DARK if r>1.4 else BRONZE if r>1.3 else TRIM),-1,24)
	for i in 12:
		var a:=TAU*i/12.
		block(Vector3(180+sin(a)*1.04,9.3+cos(a)*1.04,78.32),Vector3(.086,.22,.08),Color(TEAL),Basis(Vector3.BACK,-a))
	rod(Vector3(180,9.3,78.38),Vector3(179.34,9.76,78.38),.12,Color(DARK))
	rod(Vector3(180,9.3,78.38),Vector3(180.45,10.17,78.38),.09,Color(DARK))

func fountain() -> void:
	part("feature")
	# Mosaic compass rose and a shallow basin with mineral rings.
	for spec in [[7.8,.016,TEAL],[7.56,.019,BRONZE],[7.37,.022,IVORY],[6.3,.025,"b17b54"],[6.15,.028,TEAL],[5.82,.031,TILE]]:
		tube(Vector3(180,.01,78),Vector3(180,spec[1],78),spec[0],Color(spec[2]),-1,32)
	for j in 32:
		var a:=TAU*j/32.
		var u:=Vector3(sin(a),0,cos(a))
		var b:=Basis(UP,a)
		block(Vector3(180,.031,78)+u*6.84,Vector3(.49,.012,.49),Color(BRONZE if j%2 else TEAL),b*Basis(UP,.785))
		for spec in [[.26,.48,.46,TEAL],[.52,.14,.58,STONEWORK],[.6,.078,.6,TRIM],[.39,.045,.49,BRONZE]]:
			block(Vector3(180,spec[0],78)+u*4.14,Vector3(.84,spec[1],spec[2]),Color(spec[3]),b,.04)
		if j%4==0:post(180+u.x*3.63,.17,78+u.z*3.63,.07,.22,BRONZE)
	tube(Vector3(180,.03,78),Vector3(180,.17,78),4.,Color("427875"),-1,32)
	for i in 62:
		var p:=Vector3(180,.18,78)+Vector3.RIGHT.rotated(UP,i*2.399)*rng.randf_range(1.,3.8)
		box(p.x,p.y,p.z,.097 if i%4 else .41,.008,.082,["577968",BRONZE,"799b8d","b68b54"][i%4])
	for ring in [[1.32,.18,.27,STONEWORK,1.21],[1.04,.45,.12,BRONZE,1.],[.74,.57,.85,TEAL,.49],
		[.54,1.42,.44,STONEWORK,1.84],[1.86,1.86,.1,BRONZE,1.86],[1.81,1.96,.12,TRIM,1.81],
		[.36,2.08,.85,TEAL,.26],[.32,2.93,.25,TRIM,.96],[1.,3.18,.12,BRONZE,1.],
		[.14,3.30,.56,TEAL,.045]]:
		tube(Vector3(180,ring[1],78),Vector3(180,ring[1]+ring[2],78),ring[0],Color(ring[3]),ring[4],16)
	for i in 15:
		var x:float=(i-7)*.56
		var d:=sqrt(4.31*4.31-x*x)
		hit(180+x,0,78,.565,.7,d*2)
	for j in 5:ivy(Vector3(179.4+j*.21,2.1,79.84),6+j%3,.78)
	for j in 9:ivy(Vector3(176.76+j*.16,.87,78+sqrt(18.-pow(-3.24+.16*j,2))),5,.83)
	for s in [-1.,1.]:
		island(180+s*9,78,1.21)
		island(180+s*12,68)
		island(180+s*12,88)
		for t in [-1.,1.]:
			facing(180+s*6.5,78+t*6.7,0 if t>0 else 2,bench_row.bind(0.,0.,3.,PINE))
		bulb(180+s*2,3.,78,"a2e6d3",1.47,6.)
	scatter(178,84,19)
	# Roots have burst through two of the planter beds below the broken roof.
	var common:=mat
	for s in [-1,1]:
		part("plant")
		oak(180+s*9,78,.86 if s==1 else .94,s*1.9)
		mat=common
		part("gallery")
		for j in 70:
			var x:float=180+s*9+rng.randfn(0.,1.78)
			var z:float=78+rng.randfn(0.,1.15)
			block(Vector3(x,.047,z),Vector3(.146,.014,.087),Color(["b5803a","867448","aa6334","627340"][j%4]),Basis(UP,j*1.4))
		for t in [-1.,1.]:
			var x:float=180+11.7*s
			var z:float=78+7*t
			post(x,0,z,.16,3.18,TEAL)
			post(x,0,z,.31,.53,BRONZE)
			hit(x,0,z,.4,3.,.4)
			for d in [-1.,1.]:
				rod(Vector3(x,2.64,z),Vector3(x+d*.58,3.12,z),.08,Color(BRONZE))
				box(x+d*.58,3.11,z,.43,.58,.43,GLOW,.08)
				box(x+d*.58,3.69,z,.5,.07,.5,DARK)
			bulb(x,3.4,z,"ffb658",3.6,6.)
	part("overhead")
	clock_face()

func arcade_column(x:float,z:float) -> void:
	part("wall")
	box(x,.01,z,1.24,.52,1.24,TEAL,.07)
	box(x,.53,z,1.12,.12,1.12,BRONZE)
	box(x,.65,z,.92,4.04,.92,"d4b894",.08)
	box(x,4.69,z,1.13,.12,1.13,BRONZE)
	box(x,4.81,z,1.42,.55,1.42,TEAL)
	for s in [-1,1]:
		box(x,2.29,z+s*.51,.32,.96,.19,DARK)
		box(x,2.39,z+s*.612,.18,.75,.062,GLOW)
	hit(x,.01,z,1.16,5.39,1.16)
	bulb(x,2.45,z+.8,"ffc17b",2.55,5.5)

func gallery() -> void:
	level=0
	origin()
	fountain()
	for f in 2:
		level=f
		origin()
		for x in [66,82,100,119,136,224,241,260,277,294]:
			for z in [63,93]:
				if x==66 and z==63:continue
				arcade_column(x,z)
				if (x+z)%3==0:ivy(Vector3(x-.32,4.98,z+.68),12)
		for s in [-1.,1.]:
			var z:float=78+s*13.5
			for x in [103,257]:
				part("gallery")
				for off in [-1.6,-1.4,1.4,1.6]:
					box(x,.018,z+off,74,.013,.116,BRONZE if absf(off)>1.45 else TEAL)
				for j in 6:
					var px:float=x-30+j*12
					panel_light(px,z,3.,GLOW,j%4!=1)
					if j%2:island(px,z-s*4.55)
					else:facing(px,z-s*4.55,0 if s<0 else 2,bench_row.bind(0.,0.,2.75,WALNUT))
					scatter(px,z,6,2.55)
		for x in [156,204]:
			for z in [63,93]:arcade_column(x,z)
		part("gallery")
		for x in [168,192]:
			for z in [63,93]:panel_light(x,z,3.)
		# Glass elevator and bronze door frames on both landings.
		part("wall")
		for dx in [-1.55,1.55]:
			for dz in [-1.55,1.55]:box(208+dx,0,78+dz,.17,H,.17,TEAL)
		hit(208,0,78,3.2,H,3.2)
		for s in [-1,1]:box(208+.63*s,0,79.56,1.23,2.75,.14,STEEL)
		marquee("LIFT",208,2.75,79.53,3.2,DARK)
		box(208,4.96,78,3.22,.44,3.22,TEAL)
		part("pane")
		box(208,.08,78,3.1,4.86,3.1,IVORY)
		if f==1:
			part("rim")
			for x in [164.,172.,188.,196.]:
				var c:String=TEAL if x in [172.,188.] else "923f2f"
				box(x,.84,65.94,3.86,.1,.13,BRONZE)
				for k in 12:
					var h:=3.48-.084*absf(5.5-k)
					if x==188 and k>7:h-=.36*(k-7)
					box(x+(k-5.5)*.282,.87-h,66.05,.285,h,.053,BRONZE if k in [0,11] else c)
				logo("SALE",x,-.53,66.095,.14,IVORY)
				for i in 2:box(x,-.92-i*.15,66.1,1.5-i*.29,.05,.028,BRONZE)
			for x in [161,166,169,187,191,193,197]:
				ivy(Vector3(x,.94,65.84),rng.randi_range(8,16),1.14)
			continue
		for x in [98,111,248,262]:
			part("gallery")
			box(x,.02,78,4.3,.041,3.7,WOOD)
			dispatch(x,79.,3.85,FINISHES[x%8])
			display_case(x,76.84,(x%3))
			for s in [-1,1]:box(x+1.85*s,0,78,.09,2.79,.09,BRONZE)
			box(x,2.74,78,4.35,.21,3.6,TEAL)
			logo("GIFTS",x,2.67,79.84,.077,IVORY)
			scatter(x+1,80,7)
	level=0
	origin()
	part("feature")
	dispatch(185,99,5.,TEAL)
	marquee("INFO",185,2.27,98.,4.,TEAL)
	for s in [-1,1]:box(185+s*1.8,0,98,.097,2.36,.097,BRONZE)
	for x in [172,188]:
		for z in [105,121,138]:
			island(x,z,.84)
			bench_row(x, z-2.,2.24,PINE)
	for z in [104,113,122,130,136]:
		panel_light(180,z,4.)
		scatter(179,z,10,3.)
	for x in [174,186]:box(x,.018,120, .16,.011,41.,TEAL)
	box(180,.024,142,10,.018,3.4,TEAL)
	part("wall")
	logo("EASTGATE",180,3.23,140,.205,TRIM)
	box(180,3.14,139.74,9,1.39,.44,TEAL)
	for x in [176.,184.]:box(x,4.5,139.74,.05,.57,.05,BRONZE)
	part("gallery")
	soda(185,132)
	trolley(176,137)
	# One improvised triage station, spilling into the lobby beside first aid.
	part("gallery")
	for z in [99.,101.]:
		freight_box(172.27,z,.83,2,true)
	medical_box(172.31,1.44,101.)
	for i in 3:
		box(175.1+i*.83,.03,102,.78,.44,.54,TEAL)
		box(175.1+i*.83,.45,102,.76,.05,.51,TRIM)
		box(175.1+i*.83,.48,101.78,.78,.51,.096,TEAL)
	hit(175.93,0,102,2.44,.97,.54)
	medical_box(176.77,.51,102.07)
	notes(175.22,.51,102.02,3)
	scatter(176,100,20,2.8)
	for x in [172.,188.]:
		var z:=112. if x==172 else 126.
		part("gallery")
		post(x,0,z,.61,.12,TEAL)
		post(x,.12,z,.104,.94,BRONZE)
		box(x,.94,z,2.25,1.37,.26,TEAL)
		box(x,1.04,z+.14,2.09,1.17,.045,TRIM)
		logo("MALL",x,1.85,z+.18,.059,TEAL)
		for dx in [-.73,0.,.73]:box(x+dx,1.23,z+.18,.39,.48,.032,"a55739" if dx==0 else TEAL)
		for dx in [-.39,.39]:box(x+dx,1.4,z+.18,.37,.19,.032,BRONZE)
		hit(x,0,z,2.25,2.31,.65)
		bulb(x,2.39,z+.8,"ffe4a5",1.8,4.)
