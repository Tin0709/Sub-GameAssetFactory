extends "hollow_kit.gd"
const ASPHALT="67666a"
const SIDEWALK="b3aba0"
const CARS=[[141.,-8.,RUST],[163.,-8.,NAVY],[152.,-16.,"69958a"],[154.,10.,OAK],[193.,-8.,NAVY],[133.,15.,RUST],[115.,-8.,SILVER],[215.,6.,RUST]]

func streets()->void:
	batch("Yards")
	for lot:Rect2 in Plan.YARDS:
		box(lot.get_center().x,.006,lot.get_center().y,lot.size.x,.005,lot.size.y,"97908a")
	for item in Plan.LOTS:
		if item[2]!="home":continue
		var p:Rect2=item[1]
		var front:float=p.position.y if item[5] else p.end.y
		var end:float=3. if item[5] else (-39. if p.position.x<200. else -34.)
		box(p.get_center().x,.009,(front+end)*.5,1.8,.005,absf(front-end),SIDEWALK)
		for side in [-1.,1.]:
			var x:float=p.get_center().x+side*7.
			var mid:float=p.get_center().y+(-.5 if item[5] else -1.)
			for y in [.3,.76]:box(x,y,mid,.09,.12,10.,OAK)
			for i in 6:box(x,0,mid-5.+2.*i,.17,1.04,.17,POST,.018)
			hit(x,0,mid,.16,1.04,10.)
	for i in Plan.ROADS.size():
		batch("Road"+str(i))
		var route:Array=Plan.ROADS[i]
		for j in range([2,4,0,0,0,0][i],route.size()-1):
			var a:Vector2=route[j]
			var b:Vector2=route[j+1]
			var span:=a.distance_to(b)
			var c:=(a+b)*.5
			var w:float=Plan.WIDTHS[i]
			var y:=.018+(6-i)*.002
			frame=Transform3D(Basis(UP,-(b-a).angle()),Vector3(c.x,0,c.y))
			var extra:=.65+float(j%3)*.1
			# Mitered overlaps stay on different planes at bends.
			var lift:=.00045*(j%2)
			box(0,.013+lift,0,span+extra*2.,.001+i*.00063,w+2.9,SIDEWALK)
			box(0,y+lift,0,span+extra,.001,w,ASPHALT)
			if i in [0,2]:
				for side in [-1.,1.]:
					box(0,y+.002+lift,side*(w*.5-.24),span-.1,.002,.084,"d8d3b7")
				for k in range(ceili(span/4.)):
					var x:=-span*.5+2.+k*4.
					if x>span*.5-.9:continue
					var here:=frame*Vector3(x,0,0)
					if absf(here.x-180.)<5. and absf(here.z)<5.:continue
					for side in [-1.,1.]:box(x,y+.003,side*.104,1.92,.002,.099,STRIPE)
	frame=Transform3D.IDENTITY
	batch("RoadPaint")
	for k in 7:
		box(175,.036,-2.45+k*.8,1.54,.002,.42,CREAM)
		box(185,.036,-2.45+k*.8,1.54,.002,.42,CREAM)
	for row in [[139.6,-8.,12],[139.6,-16.,12],[150.,10.,6],[188.8,-8.,6]]:
		for k in row[2]:
			box(row[0]+k*2.86,.012,row[1],.106,.003,4.48,STRIPE)
	for i in 14:
		if i in [6,7]:continue
		box(143.+i*1.92,.014,-19.,1.87,.11,.38,"b3a493",.016)
	for x in [146.,149.,152.,159.,165.,168.]:
		box(x,0,-18.65,.2,.94,.2,AMBER,.025)
		box(x,.7,-18.65,.209,.1,.209,CHARCOAL)
		hit(x,0,-18.65,.2,.94,.2)
	for i in CARS.size():
		var row:Array=CARS[i]
		batch("Parked"+str(i))
		frame=Transform3D(Basis(UP,PI*(i%2)),Vector3(row[0],0,row[1]))
		sedan(row[2],i%3==0)
	frame=Transform3D.IDENTITY
	batch("PowerLines")
	for i in 10:
		var x:=98.+float(i)*15.
		var z:float=5.35 if i else .58
		if i==1:z=4.98
		if i==3:x+=3.
		if i==6:x-=3.
		box(x,0,z,.26,6.45,.26,FIR,.024)
		hit(x,0,z,.26,6.45,.26)
		box(x,5.97,z,.2,.18,1.83,OAK,.016)
		box(x,4.7,z-.83,.13,.12,1.67,CHARCOAL)
		box(x,4.51,z-1.65,.53,.2,.91,CHARCOAL,.022)
		box(x,4.47,z-1.65,.44,.045,.69,LIGHT)
		for side in [-.73,.73]:
			box(x,6.15,z+side,.14,.22,.14,SILVER)
			if i==0:continue
			var prev:float=98.+float(i-1)*15.+(3. if i==4 else (-3. if i==7 else 0.))
			var start:=Vector3(prev,6.35,(.58 if i==1 else (4.98 if i==2 else 5.35))+side)
			var end:=Vector3(x,6.35,z+side)
			var last:=start
			for j in range(1,7):
				var next:=start.lerp(end,j/6.)-UP*sin(j*PI/6.)*.48
				rod(last,next,.038,Color(CHARCOAL))
				last=next
	frame=Transform3D(Basis(UP,-PI*.5),Vector3(111,0,8.))
	box(0,0,0,.25,3.,.25,POST)
	hit(0,0,0,.28,3.,.28)
	lettering("PINE HOLLOW",0,2.14,.18,.14,"35624c")
	frame=Transform3D.IDENTITY
	fuel_island()

func sedan(paint:String,pickup:bool)->void:
	box(0,.19,0,1.78,.36,4.24,CHARCOAL,.055)
	box(0,.42,0,1.87,.44,4.46,paint,.083)
	var offset:=.41 if pickup else -.15
	var deep:=1.67 if pickup else 2.37
	box(0,.85,offset,1.65,.69,deep,GLASS,.09)
	box(0,1.5,offset,1.71,.091,deep+.05,paint,.055)
	if pickup:box(0,.854,-1.27,1.54,.027,1.5,CHARCOAL)
	for side in [-1.,1.]:
		for n in [-1.,1.]:
			var z:float=n*1.42
			box(.872*side,0,z,.29,.66,.67,CHARCOAL,.13)
			box(1.02*side,.14,z,.037,.37,.38,SILVER,.056)
			box(.76*side,.85,offset+n*(deep*.5-.03),.15,.7,.14,paint)
		box(.83*side,.85,offset,.065,.7,.096,paint)
		box(.65*side,.56,2.23,.42,.21,.07,CREAM)
		box(.67*side,.56,-2.23,.37,.21,.07,"8e291c")
		box(0,.27,side*2.23,1.85,.14,.14,SILVER,.02)
	box(0,.5,2.24,.78,.23,.052,CHARCOAL)
	hit(0,0,0,1.88,1.54,4.49)

func fuel_island()->void:
	batch("Pumps")
	for x in [121.,127.,133.]:
		box(x,.016,9.7,1.28,.16,3.28,"9a9287",.045)
		box(x,0,9.2,.33,3.97,.34,CHARCOAL)
		box(x,.18,10.18,1.,1.16,.66,NAVY,.055)
		box(x,1.03,10.18,1.03,.85,.73,CREAM,.045)
		box(x,1.32,10.565,.72,.3,.048,CHARCOAL)
		box(x,1.43,10.599,.4,.089,.03,"94ba95")
		for dx in [-.6,.6]:
			box(x+dx,.64,10.12,.085,.98,.11,CHARCOAL)
			box(x+dx*.91,.59,10.12,.19,.11,.11,CHARCOAL)
		hit(x,0,9.7,1.1,1.9,1.87)
	var canopy:=batch("FuelCanopy")
	box(127,3.86,9.7,17.,.47,5.5,NAVY,.038)
	box(127,4.07,9.7,17.05,.16,5.56,CREAM)
	box(127,4.34,9.7,16.75,.09,5.28,"ded5c8")
	for x in [121.,127.,133.]:box(x,3.81,10.,1.6,.06,.49,LIGHT)
	rooms.append({"rect":Rect2(118.5,6.95,17,5.5),"top":canopy,"height":4.5})
