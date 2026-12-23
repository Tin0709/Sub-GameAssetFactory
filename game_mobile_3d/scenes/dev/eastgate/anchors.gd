extends "res://scenes/dev/eastgate/court.gd"

func back_rooms() -> void:
	# Three receiving bays with accessible stock rooms and staff cross passages.
	for f in 2:
		level=f
		origin()
		for x in [32.5,327.5]:
			if x>300 and f==1:continue # auditorium B occupies the south staff strip
			for s in [-1.,1.]:
				partition(x+s*17.5,26,30,.19,"8d988e")
				partition(x+s*17.5,116,30,.19,"8d988e")
			lintel(x,26,5,.2,TEAL)
			lintel(x,116,5,.2,TEAL)
			part("stock")
			for j in 6:
				for s in [-1.,1.]:
					var px:float=x+s*(6+j*4)
					freight_box(px,15,1.32,2)
					freight_box(px+1.45,15,1.23,1,true)
					display_case(px,21,4)
					panel_light(px,19)
					cubbies(px,116.58,5,"617376")
					if j%2==0:workstation(px,127)
					else:bench_row(px,128,3.,WOOD)
					panel_light(px,124,2.,GLOW,j%3!=0)
		for z in [32,124]:
			part("stock")
			for x in range(70,293,12):
				if x<145 or x>215:panel_light(x,z,2.,GLOW,x%5!=0)
		for x in [158,202]:
			# Six rooms per level beside the main lobby.
			for z in [95,121,126]:
				for s in [-1.,1.]:partition(x+s*7.25,z,11.5,.2,"a09986")
				lintel(x,z,3,.2,DARK)
			for z in [101,113,135]:
				partition(x,z, .17,9)
			for z in [101,116,135]:
				partition(x+13*signf(180-x),z,.16,10)
			part("office")
			for dx in [-7.,7.]:
				for z in [101,114,136]:
					var px:float=x+dx
					panel_light(px,z,2.)
					if z==136:
						bathroom(px,130,true)
						bathroom(px+3.4,130,true)
						for side in [-1,1]:box(px+side*1.55,0,130,.1,2.3,3.45,TEAL)
						cubbies(px,140,7,TEAL)
					elif x==158 and f==0:
						workstation(px,z-3)
						for i in 3:medical_box(px-.8+i*.75,.91,z+2.)
						barrier(px,.02,z+2.,3.4,.89,.83,IVORY)
						facing(px-3,z,1,bedding.bind(0.,0.,1.2))
					else:
						for i in [-3.,0.,3.]:workstation(px+i,z-2)
						library_case(px,z+2.)
						cubbies(px+3,z+2.,4,TEAL)
						if f==1 and x==202:
							for i in 4:box(px-2.+i*1.3,1.64,95.18,1.21,.88,.08,"344957")
			facing(x,95,2,marquee.bind("AID" if x==158 and f==0 else "OFFICE",0.,3.1,.23,6.,TEAL))
		if f==1:
			partition(180,144,18,.21,DARK,1.)
			part("office")
			for z in [108,118,130,140]:panel_light(180,z)
			for s in [-1,1]:
				cubbies(180+s*4,140,5,FRAME)
				generator(180+s*5,134)
				bench_row(180+s*4,111,3.,PINE)
	level=0
	origin()

func north_anchor() -> void:
	for f in 2:
		level=f
		origin()
		for x in [132,228]:
			partition(x,17,7.,.23,TEAL)
			part("stock")
			for s in [-1,1]:box(x+s*.81,.02,17.19,1.59,3,.12,STEEL)
			marquee("LIFT",x,3.,17.18,4.2,DARK)
			cubbies(x,1,6,"698481")
			freight_box(x,10,1.11,2,true)
			panel_light(x,24)
		for x in [150,170,190,210]:
			part("stock")
			for i in 3:freight_box(x+i*1.21,2,1.1,2)
			panel_light(x,5)
		for x in [151,163,197,209]:
			arcade_column(x,58.8)
		for x in [162,198]:
			for z in [32,48]:arcade_column(x,z)
		if f==0:
			for x in [150,210]:
				partition(x,16,37,.23,"829892")
				part("stock")
				for i in 6:
					display_case(x-12+i*4.7,10,0)
					box(x-12+i*4.7,1.,15.93,2.9,1.72,.21,"69777a")
			part("shop")
			marquee("FRESH MARKET",180,3.98,60,23,TEAL)
			for s in [-1.,1.]:box(180+s*25.,3.95,60,29,1.1,.35,TEAL)
			for x in range(149,214,4):
				if x in [177,181]:continue
				part("shop")
				for z in [23,35,46]:panel_light(x,z,2.65,GOLD,x%3!=0)
				for i in range(10):
					display_case(x,20.25+i*2.55,0,1)
				if x%8==5:
					dispatch(x,53,2.52,TEAL)
					box(x-1.,.02,51.,.75,.82,3.6,STEEL)
					box(x-1.,.84,51.,.8,.074,3.64,BLACK)
					hit(x-1.,0,51.,.8,.94,3.6)
					trolley(x,55)
			for z in [22.,29.,36.,43.]:
				part("stock")
				barrier(179.,0,z,2.72,.69,2.53,TEAL)
				for i in 4:
					box(177.68+.88*i,.69,z,.072,.27,2.54,PINE)
				for k in 3:
					for i in 6:
						for j in 2:
							if rng.randf()>.67:continue
							box(178.12+.88*k+.36*(j-.5),.69,z-1.+i*.39,.33,rng.randf_range(.18,.46),.34,["b4492e","ca9535","7e9649"][k],.051)
				for d in [-1.,1.]:box(179.,.69,z+d*1.24,2.74,.23,.07,PINE)
				post(179.,.75,z,.048,1.73,STEEL)
				marquee("SALE",179.,2.13,z,2.52,"a4412b")
				panel_light(179.,z)
			trolley(181.88,35.)
			scatter(177.,39.,17)
			for x in [152,167,193,208]:
				scatter(x,48,22)
				trolley(x,46)
			continue
		for j in 10:
			var x:=148.5+7.*j
			var c:String=FINISHES[j%8]
			partition(x-3.5,16,.17,17,"938473")
			for s in [-1,1]:partition(x+2.1*s,7.5,2.8,.19,DARK)
			part("shop")
			basin(x-2.1,8,2.2)
			cubbies(x+1.86,8,4,STEEL)
			barrier(x,0,16,4.4,.91,1.3,STEEL)
			for i in 5:box(x-1.6+i*.8,.91,16,.63,.045,.82,DARK)
			box(x,2.1,16,4.55,.6,1.62,STEEL)
			box(x,2.69,16,1.16,2.4,.91,"665e51")
			marquee(["PIZZA","WOK","CAFE","BUN","SODA","TACO","RICE","DONUT","GRILL","CHAI"][j],x,3.2,24.7,6.96,c)
			dispatch(x-.52,24,5.4,c)
			# Order station, hot pass, patterned splashback and soda dispenser.
			box(x,1.07,24,6.84,.10,.96,IVORY)
			for side in [-1.,1.]:
				box(x+side*3.27,0,24,.44,3.21,.7,c)
				box(x+side*3.27,2.96,24,.47,.15,.8,BRONZE)
			box(x,3.08,24.8,5.88,.07,.17,GLOW)
			box(x,2.02,24.5,5.74,.08,.24,DARK)
			box(x+1.95,1.17,24,.95,.72,.52,STEEL)
			box(x+1.95,1.31,24.27,.85,.33,.04,BLACK)
			for k in 4:
				box(x+1.65+k*.2,1.61,24.31,.17,.19,.07,GOODS[(k+j)%8])
				box(x+1.65+k*.2,1.48,24.32,.06,.12,.06,DARK)
				box(x-2.27,1.17+.069*k,24,.76,.06,.52,c)
			for k in 3:
				post(x+.55+k*.223,1.17,24,.078,.32-k*.05,IVORY)
			box(x,0,20.6,6.8,.87,.72,STEEL)
			hit(x,0,20.6,6.8,.87,.72)
			for k in 6:
				box(x+(k-2.5)*1.1,.87,20.6,.98,.06,.64,DARK)
			box(x+2.77,.94,20.63,1.,1.26,.59,c)
			for k in 3:box(x+2.77,1.06+.4*k,20.946,.88,.29,.04,BLACK)
			if j%3==1:ivy(Vector3(x-3.,3.75,25.04),11,1.11)
			if j%2==0:scatter(x+.45,25.45,9,1.2)
			for k in 3:
				box(x-1.64+k*1.53,2.1,24.5,1.48,.97,.13,FRAME)
				for v in 4:box(x-1.74+k*1.53,2.25+v*.166,24.574,.96-.125*v,.063,.025,CREAM)
			panel_light(x,20,3.4)
			bulb(x,2.76,25.9,"ffb266",2.85,6.)
			part("shop")
			for i in 4:
				var z:=31.+6.7*i
				if absf(x-162)<1. or absf(x-198)<1.:continue
				dining_set(x,z)
				if (i+j)%4!=0:
					box(x-.43,.875,z,.57,.022,.38,"954232")
					mug(x-.58,.898,z-.056,IVORY)
					box(x-.34,.898,z,.23,.077,.21,GOLD)
				if (i+j)%3==1:notes(x+.46,.875,z)
				if j%2:scatter(x-.78,z+.75,6,1.)
				if i==2:scatter(x-1.,z,8)
				if i%2==0:panel_light(x,z,2.3)
		for x in [152.,166.,180.,194.,208.]:
			for z in [29.,43.,54.]:
				part("shop")
				island(x,z,.83)
				if z==29.:
					post(x,.53,z,.054,1.58,TEAL)
					box(x,1.57,z,.93,.71,.1,TEAL)
					logo("EAT",x,1.79,z+.06,.063,IVORY)
		for x in [161,199]:
			for z in [37.,52.]:
				part("shop")
				barrier(x,0,z,2.3,1.03,.92,TEAL)
				box(x,1.03,z,2.44,.055,1.,TRIM)
				for s in [-1.,1.]:
					box(x+.68*s,.62,z+.47,.46,.26,.03,BLACK)
					for i in 5:box(x+.56*s,1.1+.033*i,z,.53,.023,.4,"944637")
				post(x,1.09,z,.24,.26,IVORY)
		for x in [157,203]:
			for z in [34,46,54]:island(x,z)
		part("gallery")
		for x in [173,187]:bench_row(x,55,3.,PINE)
		for z in [30,42,54]:panel_light(180,z,3.5)
	level=0
	origin()

func department_store() -> void:
	for f in 2:
		level=f
		for side in 2:
			if f==1 and side==1:cinema();continue
			var x0:=295.*side
			origin()
			part("shop")
			facing(x0+(65 if side==0 else 0),78,1 if side==0 else -1,marquee.bind("OUTDOOR" if side else ("HOME" if f else "HUDSON"),0.,3.65,.22,14.,FINISHES[side+2]))
			for i in range(7):
				var x:=x0+6.+i*8.6
				for j in range(10):
					var z:=31.9+8.55*j
					if j in [4,5,6]:continue
					if j%3==0 and i%2==1:arcade_column(x+3.2,z)
					part("shop")
					panel_light(x,z,3.2,GLOW,(j+i)%5!=0)
					if f:
						woven(x,z,5.8,5.1,"ac7b57" if i%2 else "638583")
						match (j+i)%3:
							0:
								bedding(x,z,1.91)
								dresser(x-1.89,z-.81,1.22,.62,2,PINE)
								reading_light(x-1.9,.64,z-.81,.66)
							1:
								lounge(x,z-1.6,3)
								low_table(x,z)
								facing(x,z+2.,2,tv_unit.bind(0.,0.))
							2:
								dining_set(x,z)
								notes(x+.47,.875,z)
								library_case(x,z-2)
					elif side and (j+i)%4==0:
						# Canvas ridge tent, timber deck and a stack of supplies.
						box(x,.012,z,4.,.1,3.4,WOOD)
						for s in [-1.,1.]:
							block(Vector3(x+s*.88,1.01,z),Vector3(2.56,.09,3.),Color("ad682c"),Basis(Vector3.BACK,-s*.79))
						hit(x,0,z,3.56,1.82,3.)
						freight_box(x+2.6,z,.97)
					else:
						for k in [-1,1]:display_case(x+k*1.9,z,(j+i)%3 if side else (1 if j%3 else 3),1)
						display_case(x,z-2.4,3 if not side else 2)
			for i in 4:
				var x:=x0+10.+i*14
				part("shop")
				dispatch(x,61,3.87,FINISHES[(i+2)%8])
				island(x,84)
				bench_row(x,82,3.,WOOD)
				panel_light(x,72,3.1)
				scatter(x,72,9)
				for z in [66,79]:arcade_column(x+4,z)
			for i in 5:
				var x:=x0+9.+i*11.5
				part("shop")
				if side:workstation(x,112)
				else:
					cubbies(x,115,4,TEAL)
					for s in [-1,1]:partition(x+s*1.85,114,.13,3.8,STONEWORK,2.4)
					part("shop")
					box(x-.77,.14,112.2,2.02,2.16,.18,"793f45")
					hit(x-.77,0,112.2,2.,2.26,.18)
	level=0
	origin()

func cinema() -> void:
	origin()
	part("shop")
	facing(295.,78,-1,marquee.bind("CINEMA",0.,3.7,.3,14.,"873633"))
	for j in 3:
		var x:=310.+17*j
		for s in [-1,1]:
			var face:=65. if s==-1 else 89.
			var z0:float=face+18*s
			for dx in [-8.48,8.48]:partition(x+dx,z0,.23,36,"52363b",8.6)
			partition(x,z0+s*18,17,.24,"452c33",8.6)
			partition(x,face,12,.24,"773c41",8.6)
			part("shop")
			box(x,0,z0,16.7,.041,35.8,"452837")
			for side in [-1,1]:
				box(x+side*7.36,.042,z0,1.77,.018,35.46,"783242")
				for dz in [-13,-6,1,8,15]:
					box(x+side*8.28,.08,z0+dz,.29,6.,1.65,"612940")
					for col in [-1,1]:box(x+side*8.125,.2,z0+dz+col*.8,.055,5.71,.08,BRONZE)
			box(x,1.1,z0+s*17.6,14.45,6.1,.27,DARK)
			box(x,1.29,z0+s*17.4,13.98,5.7,.23,"c7c3ae")
			for sign_x in [-1.,1.]:
				for i in 8:
					box(x+sign_x*(7.12+.133*i),.18,z0+s*(17.-i*.24),.27,7.03,.42,"763042" if i%2 else "9e4047")
				box(x+sign_x*6.7,.05,z0+s*16,1.1,1.,.9,DARK)
				bulb(x+sign_x*4.,2.78,z0+s*15.8,"91bada",2.62,8.)
			for k in [1,4,7,10]:
				bulb(x,3.6,face+s*(4+k*1.7),"ffb576",3.,6.5)
			for row in 11:
				var z:float=face+s*(4+row*1.7)
				var y:=1.65-.15*row
				box(x,0,z,12.8,y,1.7,"342637")
				hit(x,0,z,12.8,y,1.7)
				for seat in 13:
					if seat==6:continue
					var px:=x+(seat-6)*.92
					box(px,y,z,.76,.42,.76,"762f3b",.03)
					box(px,y+.22,z-s*.34,.78,.86,.18,"a14243")
					box(px+.4,y+.38,z,.108,.23,.75,BLACK)
					box(px,y+.88,z-s*.34,.69,.19,.205,"b4574a",.036)
					if (row*13+seat)%17==0:
						post(px+.4,y+.61,z+.19,.069,.21,IVORY)
						post(px+.4,y+.82,z+.19,.073,.024,RED)
				for side in [-1,1]:
					hit(x+3.17*side,y,z,5.59,1.,.82)
					box(x+6.43*side,y-.13,z,.08,.062,.44,GLOW)
			for k in 4:
				for t in [-1,1]:
					box(x+t*8.04,1.8,z0+7*k-9,.27,.75,.27,GLOW)
					bulb(x+t*7.5,2.1,z0+7*k-9,"ff9553",1.55,5.)
			facing(x,face,0 if s<0 else 2,marquee.bind(("A" if s<0 else "B")+str(j+1),0.,2.64,.25,4.,DARK))
			bulb(x,3.,face-s*1.7,"ff8749",3.5,6.)
		part("shop")
		dispatch(x,83,6.2,"963d33")
		soda(x+4,84)
		panel_light(x,78)
		scatter(x,81,10)
		for k in 3:game_cabinet(x+k,69,"b76847")
