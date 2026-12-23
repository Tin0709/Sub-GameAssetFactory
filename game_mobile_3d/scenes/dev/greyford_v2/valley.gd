extends "res://scenes/dev/greyford_v2/fixtures.gd"
## Metre coordinates, north is -Z. Masks index pavement, paths and foundations.
var exclusion:Dictionary={}
var highways:Array[Rect2]=[]
var trails:Array[PackedVector2Array]=[]
const RAIL:=270.
const AVENUE:=21.

func reserve(x:float,z:float,w:float,d:float) -> void:
	var rect:=Rect2(x-w*.5,z-d*.5,w,d)
	for i in range(floori((rect.position.x-4.)/16.),floori((rect.end.x+4.)/16.)+1):
		for j in range(floori((rect.position.y-4.)/16.),floori((rect.end.y+4.)/16.)+1):
			var cell:=Vector2i(i,j)
			if not exclusion.has(cell):exclusion[cell]=[]
			exclusion[cell].append(rect)

func vacant(p:Vector2,margin:=.0) -> bool:
	if absf(p.x-river(p.y))<19.+margin:return false
	for rect:Rect2 in exclusion.get(Vector2i(floori(p.x/16.),floori(p.y/16.)),[]):
		if rect.grow(margin).has_point(p):return false
	return true

static func river(z:float) -> float:
	return 248.+32.*sin(z*.013)+9.*sin(z*.029)

static func rise(x:float,z:float) -> float:
	var rim:=maxf(smoothstep(426.,600.,absf(x)),smoothstep(314.,450.,absf(z)))
	var mass:=.53+.25*sin(x*.023+z*.011)+.16*cos(z*.047-x*.02)
	return rim*mass*30.*smoothstep(70.,125.,absf(x-250.))

func landscape() -> void:
	start("Valley")
	# A regular highland grid and a separate, continuously winding river channel.
	for span in [[-680,180],[320,680]]:
		for x in range(span[0],span[1],10):
			for z in range(-540,540,10):
				var a:=Vector3(x,rise(x,z),z)
				var b:=Vector3(x,rise(x,z+10),z+10)
				var c:=Vector3(x+10,rise(x+10,z+10),z+10)
				var d:=Vector3(x+10,rise(x+10,z),z)
				var k:=.975+.042*sin(x*.052+cos(z*.028)*3.)+.023*sin(z*.077)
				quad(a,b,c,d,shade(Color("8da34e"),k))
	for z in range(-540,540,4):
		var a:=river(z)
		var b:=river(z+4)
		for s in [-1,1]:
			var edge:float=180. if s==-1 else 320.
			var prev:=[Vector3(edge,0,z),Vector3(edge,0,z+4)]
			for band in [[18.,0.,"8da34e"],[14.,-.72,"b6a475"],[11.,-1.42,"908068"],[0.,-1.42,"847d64"]]:
				var next:=[Vector3(a+band[0]*s,band[1],z),Vector3(b+band[0]*s,band[1],z+4)]
				var j:int=1 if s>0 else 0
				quad(prev[j],prev[1-j],next[1-j],next[j],Color(band[2]))
				prev=next
	# Reuse the exact render triangles so Jade can walk on the slopes.
	flush()
	var terrain:=CollisionShape3D.new()
	terrain.name="Terrain"
	terrain.shape=group.get_child(0).mesh.create_trimesh_shape()
	world.get_node("Solids").add_child(terrain)
	start("River")
	for z in range(-540,540,4):
		var a:=river(z)
		var b:=river(z+4)
		quad(Vector3(a-15.5,-.54,z),Vector3(b-15.5,-.54,z+4),Vector3(b+15.5,-.54,z+4),Vector3(a+15.5,-.54,z),Color("35727a"))
		for i in 6:
			var x:=a+rng.randf_range(-12.,12.)
			box(x,-.541,z+rng.randf()*4,.28+rng.randf()*1.1,.005,.092,"649a97")
		for s in [-1,1]:
			if absf(z-AVENUE)<10 or absf(z-RAIL)<8 or absf(z-307)<5:continue
			if rng.randf()>.63:continue
			var x:float=a+s*rng.randf_range(14.1,17.1)
			for j in rng.randi_range(1,4):
				var rock:=Vector3(x+rand_dir()*4,-.42,z+rand_dir()*6)
				block(rock,Vector3(rng.randf_range(.49,1.58),rng.randf_range(.44,.99),rng.randf_range(.45,1.55)),Color(["716f5c","968671","918777"][j%3]),Basis(UP,rng.randf()*PI),.17)
			for j in rng.randi_range(7,21):
				var t:=Vector3(x+rng.randf_range(-1.,1.),-.46,z+rng.randf_range(-1.,1.))
				rod(t,t+Vector3(rand_dir(),rng.randf_range(.72,1.52),rand_dir()),.083,Color(LEAF[j%3]))
		# Unswimmable deep channel. Keep the full deck clear at both crossings.
		if absf(z+2.-AVENUE)>10 and absf(z+2.-RAIL)>7:
			if absf(z+2.-307)<4:hit(a+6,-1,z+2,13,4,4.1)
			else:hit(a,-1,z+2,27,4,4.1)
	for s in [-1,1]:
		hit(600*s,-5,0,1,55,900)
		hit(0,-5,450*s,1200,55,1)
	start("MainStreet")
	road(-425,425,AVENUE,10.,false)
	for z in [-193,-119,-49,92,164]:road(-245,183,z,6.6,false)
	for x in [-245,-127,-13,82,183]:road(-193,164,x,6.6,true)
	road(-304,-193,82,6.6,true)
	road(-304,85.3,-304,6.6,false)
	road(-304,-193,-245,6.6,true)
	road(-226,236,334,8.,true)
	road(-226,236,424,8.,true)
	for z in [-226,-113,132,236]:road(334,424,z,8.,false)
	road(164,236,-245,6.6,true)
	road(-392,-245,236,6.6,false)
	road(21,236,-392,6.6,true)
	start("Rail")
	for i in range(-425,426,5):
		box(i,.001,RAIL,5,.026,4.2,"70675c")
		for j in 6:box(i-2.2+j*.831,.027,RAIL,.205,.061,2.52,"674533")
		for s in [-1,1]:box(i,.082,RAIL+.76*s,5,.067,.096,"9e9081")
	for z in [AVENUE,RAIL]:
		var a:=river(z)
		var span:=14. if z==AVENUE else 5.
		box(a,-.48,z,54,.48,span,"908b81")
		hit(a,-.48,z,54,.48,span)
		for s in [-1,1]:
			var side:float=z+s*(span*.5-.11)
			barrier(a,0,side,52,.38,.32,"a59a87")
			for y in [.64,1.12]:box(a,y,side,52,.105,.16,STEEL)
			for i in range(-26,27,2):box(a+i,.23,side,.14,.95,.15,FRAME)
			box(a+s*8,-1.6,z,2,1.15,span-.34,"898075")
	reserve(0,RAIL,860,6)
	start("Footpaths")
	trail([Vector2(-392,236),Vector2(-349,156),Vector2(-369,76),Vector2(-328,-37),Vector2(-369,-121),Vector2(-354,-221),Vector2(-304,-304)])
	trail([Vector2(-245,-193),Vector2(-294,-129),Vector2(-300,-54),Vector2(-245,-49)])
	trail([Vector2(-245,164),Vector2(-170,207),Vector2(-78,214),Vector2(21,238),Vector2(139,235),Vector2(river(270)-26,270)])
	trail([Vector2(139,235),Vector2(158,282),Vector2(204,307),Vector2(river(307)-16,307)])
	trail([Vector2(183,164),Vector2(199,116),Vector2(214,47),Vector2(183,21)])
	trail([Vector2(82,-304),Vector2(152,-279),Vector2(193,-228),Vector2(183,-193)])

func rand_dir() -> float:
	return rng.randf_range(-.24,.24)

func trail(knots:Array) -> void:
	var line:=PackedVector2Array()
	for i in knots.size()-1:
		var p:Vector2=knots[i]
		var b:Vector2=knots[i+1]
		var length:=ceili(p.distance_to(b))
		for j in length:
			var t:=p.cubic_interpolate(b,knots[maxi(i-1,0)],knots[mini(i+2,knots.size()-1)],j/float(length))
			if j%4==0:line.append(t)
			reserve(t.x,t.y,2.6,2.6)
			box(t.x,.001,t.y,2.25+rand_dir(),.003+.0005*(j%4),2.21+rand_dir(),["b1905d","bb9a66","bd9d67"][j%3])
			box(t.x+rand_dir()*5,.005,t.y,.42,.003,.39,"a48656")
	trails.append(line)

func road(lo:float,hi:float,center:float,width:float,vertical:bool) -> void:
	var across:=Vector3.RIGHT if vertical else Vector3.BACK
	var along:=Vector3.BACK if vertical else Vector3.RIGHT
	var middle:=across*center+along*(lo+hi)*.5
	var extent:=along*(hi-lo)+across*width
	var cross_size:=extent+across*4.
	reserve(middle.x,middle.z,cross_size.x,cross_size.z)
	highways.append(Rect2(middle.x-extent.x*.5,middle.z-extent.z*.5,extent.x,extent.z))
	finish=FinishType.ASPHALT
	block(middle+UP*(.012 if vertical else .014),extent+UP*.012,Color("55545a"))
	finish=FinishType.PLAIN
	var main:=width==10.
	for i in range(int(lo),int(hi),2):
		var junction:=false
		var roads:Array
		if vertical:
			if lo==164 and hi==199:roads=[164,199]
			elif center>300:roads=[-226,-113,21,132,236]
			elif center==-392:roads=[21,236]
			else:roads=[-304,-193,-119,-49,21,92,164,236]
		elif main:roads=[-392,-245,-127,-13,82,183,334,424]
		elif center==199:roads=[-13,92]
		elif center==-304:roads=[-245,82]
		elif lo>300:roads=[334,424]
		else:roads=[-245,-127,-13,82,183]
		for side in roads:
			if absf(i+1-side)<(8 if vertical and side==21 else 6):junction=true
		if junction:continue
		var p:=across*center+along*(i+1)
		if main and posmod(i,6)==1:
			finish=FinishType.PAINT
			for s in [-1,1]:block(p+UP*.024+across*.131*s,along*3.3+across*.087+UP*.006,Color("dfb463"))
		for s in [-1,1]:
			if center==164 and not vertical and s>0 and absf(p.x-92)<5.:continue
			var kerb:Vector3=across*s*(width*.5+.91)+p
			finish=FinishType.WALK
			block(kerb+UP*.024,along*1.989+across*1.82+UP*.052,shade(Color("b7aa94"),rng.randf_range(.95,1.03)))
			finish=FinishType.KERB
			block(kerb-across*s*.831+UP*.055,along*1.994+across*.164+UP*.116,Color("c2b197"))
			finish=FinishType.PLAIN
			if rng.randf()<.28:
				for j in 5:
					var q:Vector3=kerb-across*s*rng.randf_range(1.,1.55)+along*rng.randf_range(-.88,.88)
					block(q+UP*.026,Vector3(.127,.008,.083),Color(["bf8646","9c6138","a89346"][j%3]),Basis(UP,rng.randf()*PI))
			if main:
				finish=FinishType.PAINT
				block(p+across*s*4.62+UP*.025,along*1.995+across*.108+UP*.006,Color("ded3b8"))
		finish=FinishType.PLAIN
		if rng.randf()<.09:
			var a:=p+across*rng.randf_range(-2.2,2.2)+UP*.025
			for j in 6:
				var b:=a+along*.336+across*rand_dir()
				rod(a,b,.035,Color("403e42"),.009)
				a=b
	if main:
		finish=FinishType.PAINT
		for x in [-245,-127,-13,82,183,334]:
			for s in [-1,1]:
				for j in 10:box(x+s*6.6,.022,center-4.1+j*.91,2.18,.008,.4,"e2d8c2")
	finish=FinishType.PLAIN
