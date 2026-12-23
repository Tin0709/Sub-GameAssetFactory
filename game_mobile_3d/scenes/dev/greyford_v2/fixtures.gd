extends "res://scenes/dev/art_direction_v3/district.gd"
## All dimensions in metres. Local +Z is the working side of a fixture.
## Turning a set transforms its entire mesh, its solids and its walk targets together.
# In this opaque batch, vertex alpha holds the surface type (see weathered.gdshader).
# Using one channel keeps windows, trim and cloth on the same cutaway mesh.
const Weathered=preload("res://scenes/dev/greyford_v2/weathered.gdshader")
const Contact=preload("res://scenes/dev/art_direction_v3/ground_contact.gd")
enum FinishType { PLAIN, WALL, ROOF, GLASS, CLOTH, WOOD, METAL, STONE, ARCADE, WALK, ASPHALT, PAINT, KERB, LEAF, AWNING }
var finish:=FinishType.PLAIN
var fixture_frame:=Transform3D.IDENTITY
var visits:Array=[]
var partitions:Array=[]
var lintels:Array=[]

func facing(x:float,z:float,turns:int,draw:Callable) -> void:
	var old:=fixture_frame
	fixture_frame=old*Transform3D(Basis(UP,turns*PI*.5),Vector3(x,0,z))
	draw.call()
	fixture_frame=old

func block(p:Vector3,s:Vector3,col:Color,rot:=Basis.IDENTITY,edge:=0.) -> void:
	col.a=1.-float(finish)/15.
	super.block(fixture_frame*p,s,col,fixture_frame.basis*rot,edge)

func shade(col:Color,k:float) -> Color:
	return Color(col.r*k,col.g*k,col.b*k,col.a)

func tube(a:Vector3,b:Vector3,r:float,c:Color,r2:=-1.,sides:=0) -> void:
	super.tube(fixture_frame*a,fixture_frame*b,r,c,r2,sides)

func hit(x,y,z,w,h,d,slope:=0.) -> void:
	var p:=fixture_frame*Vector3(x,y,z)
	var s:=(fixture_frame.basis*Vector3(w,h,d)).abs()
	super.hit(p.x,p.y,p.z,s.x,h,s.z,slope)

func visit(label:String,x:float,z:float) -> void:
	var p:=fixture_frame*Vector3(x,0,z)
	visits.append([label,Vector2(p.x,p.z)])

# Keep a capped sill in the cutaway. A single full-height collision survives fading.
func divide(x:float,z:float,w:float,d:float) -> void:
	if minf(w,d)<.015:return
	box(x,.02,z,w,.43,d,"dfcdb1")
	box(x,.45,z,w+.012,.048,d+.012,"796452")
	partitions.append([x,z,w,d])

func divide_door(sideways:bool,line:float,lo:float,hi:float,at:float,gap:=1.24) -> void:
	var a:=at-gap*.5
	var b:=at+gap*.5
	assert(lo<=a and b<=hi)
	for span in [[lo,a],[b,hi]]:
		var length:float=span[1]-span[0]
		var mid:float=(span[0]+span[1])*.5
		if sideways:divide(line,mid,.15,length)
		else:divide(mid,line,length,.15)
	for post_at in [a,b]:
		box(line if sideways else post_at,.026,post_at if sideways else line,.195,.49,.195,WALNUT)
	lintels.append([line if sideways else at,at if sideways else line,.16 if sideways else gap,gap if sideways else .16])
	visits.append(["threshold",Vector2(line,at) if sideways else Vector2(at,line)])

func close_walls(h:float,finish:String) -> void:
	for p in partitions:
		hit(p[0],0,p[1],p[2],h,p[3])
		box(p[0],.496,p[1],p[2],h-.496,p[3],finish)
	for p in lintels:
		box(p[0],2.37,p[1],p[2],h-2.37,p[3],finish)
		box(p[0],2.31,p[1],p[2]+.033,.089,p[3]+.033,WALNUT)
		hit(p[0],2.32,p[1],p[2],h-2.32,p[3])

func woven(x:float,z:float,w:float,d:float,c:String) -> void:
	box(x,.036,z,w,.012,d,c)
	box(x,.048,z,w-.18,.003,d-.18,"e1c499")
	box(x,.051,z,w-.24,.003,d-.24,c)
	for i in 2:
		for j in 6:box(x+(j-2.5)*w*.132,.054,z+(-.5+i)*(d-.48),w*.079,.004,.062,"cbad80")

func notes(x:float,y:float,z:float,n:=2) -> void:
	for i in n:
		block(Vector3(x+.014*i,y+.006+i*.012,z+.023*i),Vector3(.24,.012,.31),Color("efe4c9"),Basis(UP,.13*i-.09))
	for j in 4:box(x,y+n*.012,z-.036+j*.042,.158,.005,.012,"777168")

func mug(x:float,y:float,z:float,c:=IVORY) -> void:
	post(x,y,z,.07,.157,c)
	post(x,y+.157,z,.055,.004,"614032")
	box(x+.085,y+.053,z,.058,.076,.03,c)

func desktop(x:float,y:float,z:float) -> void:
	box(x,y,z,.32,.031,.24,FRAME)
	box(x,y,z,.066,.22,.053,STEEL)
	box(x,y+.151,z,.656,.42,.096,FRAME,.018)
	box(x,y+.186,z+.051,.59,.35,.01,"335460")
	box(x,y,z+.254,.47,.029,.164,"524e49")
	for i in 3:box(x,y+.029,z+.21+i*.042,.406,.004,.02,"97938a")

func chair_at(x:float,z:float,c:String) -> void:
	for i in [-1.,1.]:
		for j in [-1.,1.]:box(x+i*.205,.03,z+j*.194,.047,.44,.047,FRAME)
		box(x+i*.207,.46,z+.212,.041,.42,.043,FRAME)
	box(x,.458,z,.495,.081,.48,c,.021)
	box(x,.789,z+.213,.505,.268,.066,c,.021)
	hit(x,0,z,.49,1.04,.49)

func workstation(x:float,z:float,computer:=true) -> void:
	four_feet(x,z,1.65,.716,.76,FRAME,.07)
	box(x,.75,z,1.76,.087,.81,PINE,.027)
	hit(x,0,z,1.74,.83,.8)
	chair_at(x+.09,z+.759,"536466")
	if computer:desktop(x+.16,.837,z-.152)
	else:volumes(x-.73,.837,z-.21,4)
	notes(x-.54 if computer else x+.17,.838,z+.091)
	mug(x+.67,.838,z-.14,MINT)

func dispatch(x:float,z:float,w:float,c:String) -> void:
	dresser(x,z,w,1.01,ceili(w/.77),c)
	box(x,1.009,z,w+.07,.061,.815,"d4bf9c")
	facing(x,z,2,desktop.bind(.22,1.07,-.11))
	notes(x-.68,1.07,z)
	chair_at(x+.23,z-.91,FRAME)

func cubbies(x:float,z:float,n:int,c:String) -> void:
	var w:=n*.53
	barrier(x,.04,z,w,1.94,.55,"59616a")
	box(x,1.972,z,w+.019,.051,.576,c)
	for j in n:
		var px:=x-w*.5+.265+j*.53
		box(px,.12,z+.28,.51,1.815,.039,c)
		for row in 3:box(px,1.58+row*.066,z+.303,.28,.026,.01,FRAME)
		box(px-.161,.91,z+.314,.044,.19,.059,TRIM)
		box(px,1.41,z+.306,.15,.073,.015,IVORY)

func basin(x:float,z:float,w:float) -> void:
	dresser(x,z,w,.83,2,"92a398")
	box(x,.83,z,w,.09,.661,IVORY,.035)
	box(x,.92,z+.04,.54,.012,.35,"78969b")
	box(x,.932,z+.04,.422,.012,.26,"b5cccc")
	box(x,.916,z-.218,.048,.265,.049,STEEL)
	box(x,1.153,z-.132,.048,.043,.205,STEEL)
	box(x+w*.37,.92,z-.09,.11,.18,.12,MINT)
	box(x+w*.37,1.1,z-.09,.068,.044,.07,IVORY)

# 2.9 x 3.25 clear. Wet appliances on the back wall, dry approach from +Z.
func bathroom(x:float,z:float,public_wc:=false) -> void:
	box(x,.03,z,2.86,.014,3.18,"749596")
	for i in 6:
		for j in 6:box(x+(i-2.5)*.47,.044,z+(j-2.5)*.525,.458,.006,.511,"b9ccc4" if (i+j)%2 else "adc4ba")
	basin(x-.68,z-1.215,1.16)
	if public_wc:
		box(x+.93,.05,z-1.17,.56,.767,.56,"576666",.03)
		box(x+.93,.817,z-1.17,.5,.015,.452,"29373b")
		# Anchor the cistern against the side wall, away from the public doorway.
		facing(x+.067,z+.48,2,porcelain.bind(0.,0.))
		visit("wc",x,z+.64)
		return
	box(x+.77,.05,z-.96,1.12,.105,1.14,"e9e5d9",.028)
	box(x+.77,.155,z-.96,.943,.013,.968,"93b4b6")
	box(x+.77,.17,z-1.46,.045,2.03,.045,STEEL)
	box(x+.77,2.17,z-1.289,.045,.059,.385,STEEL)
	box(x+.77,2.114,z-1.09,.21,.062,.21,FRAME)
	box(x+.2,.16,z-1.015,.047,1.72,.925,"89aaa9")
	hit(x+.2,0,z-1.015,.054,1.88,.93)
	porcelain(x,z)
	visit("bath",x,z+.26)

func porcelain(x:float,z:float) -> void:
	box(x-1.221,.05,z+.558,.258,.824,.564,IVORY,.036)
	box(x-.919,.058,z+.558,.56,.394,.512,"d9d7c8",.042)
	box(x-.919,.452,z+.558,.66,.07,.548,IVORY,.05)
	box(x-.919,.522,z+.558,.431,.014,.357,"98b1b0",.028)
	hit(x-1.01,0,z+.558,.821,.66,.552)

func freight_box(x:float,z:float,k:float,n:=1,opened:=false) -> void:
	for i in n:carton(x,.032+i*(.792*k+.011),z,k,opened and i==n-1)
	hit(x,0,z,k,n*(.792*k+.011),k*.829)

func bench_row(x:float,z:float,w:float,c:String) -> void:
	var prior:=finish
	finish=FinishType.WOOD
	for i in [-1.,1.]:
		box(x+i*(w*.5-.21),.03,z,.115,.412,.51,FRAME)
		box(x+i*(w*.5-.21),.44,z+.23,.091,.605,.087,FRAME)
	for j in 3:
		box(x,.441,z-.18+j*.186,w,.082,.155,c,.016)
		box(x,.548+.168*j,z+.24,w,.141,.085,c,.016)
	hit(x,0,z,w,1.,.57)
	finish=prior

