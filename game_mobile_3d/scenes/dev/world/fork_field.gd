extends RefCounted
## Fork Field, league diamond north of Clinic. Paint is in the terrain;
## the structures use the district's existing 32 m street batches.
const PLATE=Vector2(-159.,-77.)
const CHALK="f2e8cd"
const GREEN="285448"
const CAP="e0ae4b"
const ALLOY="9daba8"
const PLANK="a77348"
var p
var county

func build(owner):
	county=owner
	p=owner.p
	p.place(PLATE.x,PLATE.y,0.)
	for sign in [-1,1]:
		p.box(sign*12.932,.056,-12.932,.38,.109,.38,CHALK,PI/4)
		p.box(sign*.314,.019,-.35,.085,.032,1.72,CHALK)
		p.box(sign*1.42,.019,-.35,.085,.032,1.72,CHALK)
		for v in [-1.177,.477]:p.box(sign*.865,.019,v,1.147,.032,.081,CHALK)
	p.box(0,.056,-25.864,.38,.109,.38,CHALK,PI/4)
	p.box(0,.026,-.153,.43,.047,.237,CHALK)
	p.box(0,.026,-.061,.299,.046,.299,CHALK,PI/4)
	p.box(0,.056,-14.1,.61,.111,.153,CHALK)
	var last
	for i in 25:
		var angle=(i-12)*PI/48.
		var at=Vector2(sin(angle),-cos(angle))*60.96
		var foul=i in [0,24]
		p.box(at.x,.946,at.y,.144,1.994,.144,DARK)
		if foul:
			p.box(at.x,3.45,at.y,.174,6.901,.174,CAP)
			for j in 6:p.box(at.x,.253+j*.43,at.y,.19,.186,.19,DARK)
		if i:
			section(last,at,.882,1.756,.132,GREEN)
			section(last,at,1.802,.121,.19,CAP,false)
		last=at
	for side in [-1,1]:
		var a=Vector2(43.1*side,-43.1)
		var b=Vector2(32.*side,-20.)
		section(a,b,.578,1.17,.141,GREEN)
		section(a,b,1.211,.1,.186,CAP,false)
		for i in 6:
			var pt=b.lerp(a,i/6.)
			p.box(pt.x,.623,pt.y,.165,1.359,.179,DARK)
		bleachers(side)
		backstop(Vector2(side*3.44,6.38),Vector2(side*9.16,2.35),3)
	backstop(Vector2(-3.44,6.38),Vector2(3.44,6.38),4)
	board()
	parking()
	gateway()
	p.frame=Transform3D.IDENTITY
	for point in [[-137,-90,9],[-140,-72,11],[-126,-86,10],[-124,-99,11],[-181,-85,9],[-189,-97,11],[-175,-70,9],[-89,-123,8]]:
		p.tree(point[0],point[1],point[2],county.land.ground(point[0],point[1]))

const DARK="374544"
func section(a,b,y,h,thick,color,solid=true):
	var v=(a+b)*.5
	var save=p.frame
	p.frame=save*Transform3D(Basis(Vector3.UP,-(b-a).angle()),Vector3(v.x,0,v.y))
	p.box(0,y,0,a.distance_to(b)+.036,h,thick,color)
	if solid:p.wall(0,y,0,a.distance_to(b),h,thick)
	p.frame=save

func backstop(a,b,n):
	section(a,b,.483,.961,.148,GREEN)
	section(a,b,4.39,.118,.123,DARK,false)
	for i in range(n+1):
		var pt=a.lerp(b,float(i)/n)
		p.box(pt.x,2.251,pt.y,.126,4.606,.126,ALLOY)
	for j in 6:section(a,b,1.237+j*.575,.026,.034,"49504c",false)
	for i in range(1,n*4):
		if i%4==0:continue
		var pt=a.lerp(b,float(i)/(4*n))
		p.box(pt.x,2.643,pt.y,.027,3.46,.027,DARK)

func bleachers(side):
	var save=p.frame
	p.frame=save*Transform3D(Basis(Vector3.UP,-PI*.75*side),Vector3(side*15.8,0,1.))
	for j in 4:
		p.box(0,.466+j*.328,-.75*j,9.24,.116,.451,PLANK)
		p.box(0,.137+j*.328,.364-.75*j,9.19,.117,.28,"76553b")
		for i in range(-2,3):
			p.box(i*2.11,.215+j*.164,-.75*j,.128,.474+j*.328,.18,DARK)
		p.wall(0,.252+j*.164,-.75*j,9.21,.492+j*.328,.689)
	for i in range(-2,3):p.box(i*2.11,1.128,-2.561,.114,2.348,.099,DARK)
	for y in [1.786,2.24]:p.box(0,y,-2.56,9.254,.122,.123,ALLOY)
	p.frame=save

func board():
	var save=p.frame
	p.frame=save*Transform3D(Basis(Vector3.UP,.363),Vector3(-23,0,-57.6))
	for side in [-1,1]:
		p.box(side*2.68,3.,0,.21,6.11,.239,DARK)
		p.wall(side*2.68,3.,0,.21,6.11,.239)
	p.box(0,4.56,.158,7.52,3.13,.274,GREEN)
	p.box(0,6.181,.143,7.76,.145,.486,CHALK)
	p.box(0,5.567,.302,7.5,.83,.103,"963e30")
	label("FORK   FIELD",Vector3(0,5.571,.37),.016)
	for side in [-1,1]:
		p.box(side*1.85,3.831,.302,1.354,1.123,.12,"192927")
		label("HOME" if side<0 else "GUEST",Vector3(side*1.85,4.747,.347),.011)
		label("0",Vector3(side*1.85,3.843,.379),.022).modulate=Color(CAP)
	p.frame=save

func parking():
	p.place(-95.,-109.,0.)
	for side in [-1,1]:
		for j in 9:p.box(6.22*side,.021,-11.+j*2.75,5.28,.024,.113,CHALK)
		for j in 8:
			p.box(8.22*side,.093,-9.625+j*2.75,.189,.179,1.77,"bfb6a2")
			p.wall(8.22*side,.093,-9.625+j*2.75,.189,.179,1.77)

func label(words,at,scale_m):
	var node=county.road_label(words,at,scale_m)
	node.visibility_range_end=96.
	return node

func gateway():
	p.place(-55,-132,90)
	for s in [-1,1]:
		p.box(s*1.57,1.22,0,.217,2.56,.218,PLANK)
		p.wall(s*1.57,1.22,0,.217,2.56,.218)
		p.box(s*1.57,2.52,0,.256,.128,.241,CHALK)
	p.box(0,1.684,.139,3.62,1.313,.117,GREEN)
	p.box(0,1.343,.211,3.64,.437,.057,"913d30")
	for h in [1.037,2.32]:p.box(0,h,.184,3.773,.108,.183,CHALK)
	label("FORK  FIELD",Vector3(0,1.936,.238),.011)
	label("COUNTY   BALL   PARK",Vector3(0,1.346,.257),.0059)
	for s in [-1,1]:
		p.place(-159+21.8*s,-90.38,-121 if s>0 else 121)
		for j in range(-2,3):
			p.box(j*1.94,.939,0,.103,1.936,.103,ALLOY)
			p.box(j*1.94,.271,.64,.139,.548,.36,GREEN)
		for h in [.5,1.892]:p.box(0,h,0,8.,.097,.108,ALLOY)
		for h in [.83,1.14,1.48]:p.box(0,h,0,8.,.033,.032,DARK)
		for j in 3:p.box(0,.543,.529+j*.145,8.147,.106,.138,PLANK)
		p.wall(0,.286,.64,8.147,.557,.501)
		p.wall(0,.934,0,8.,1.936,.117)
		p.box(0,1.386,.11,2.02,.451,.083,GREEN)
		county.road_label("HOME" if s>0 else "VISITORS",Vector3(0,1.386,.167),.0078)
