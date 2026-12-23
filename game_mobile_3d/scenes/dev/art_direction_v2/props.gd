extends "res://scenes/dev/greyford/district.gd"
## Reusable metre-scale details. Thin strips and insets are local to each object.
const Paint = preload("res://scenes/dev/art_direction_v2/paint.gdshader")
const INK := "252035"
const OAK := "b66938"
const RIM := "e3a85d"
const CREAM := "f7d9a2"
const MINT := "56968a"
const HOT := "d23830"
const HONEY := "ffcd5d"
const LEAF := ["35613d","588032","81a734","b0cb49"]

func lights(on: bool) -> void:
	for m in world.find_children("*","MeshInstance3D",true,false):
		m.material_override.set_shader_parameter("power",float(on))

func plank(x,y,z,width,high,col) -> void:
	box(x,y,z,width,high,.105,col,.021)
	box(x,y+high-.04,z+.056,width-.04,.041,.014,shade(Color(col),1.22))
	for i in 3:
		var w: float=width*rng.randf_range(.12,.29)
		var dx: float=(width-w)*rng.randf_range(-.43,.43)
		box(x+dx,y+.055+(high-.13)*i*.45,z+.057,w,.04,.012,shade(Color(col),.75))

func ivy(p:Vector3,n:int,scale_factor:=1.) -> void:
	var step:=.205*scale_factor
	for i in n:
		var mid := p+Vector3(sin(i*1.35+p.x)*step*.44,-step*i,.025)
		box(mid.x,mid.y,mid.z,step*.37,step*1.45,.1,"48662d")
		for s in [-1,1]:
			if i>2 and rng.randf()<.2:continue
			var a: Vector3=mid+Vector3(s*step*.66,step*rng.randf_range(-.5,.47),.084)
			var b:=Basis(Vector3.BACK,float(s)*-.42)
			var k:=rng.randi_range(0,2)
			block(a,Vector3(1.55,1.12,.76)*step,Color(LEAF[k]),b,.02)
			block(a+b.y*step*.55,Vector3(1.3,.33,.8)*step,Color(LEAF[k+1]),b)

func pot(x,y,z,k:=1.) -> void:
	box(x,y,z,.34*k,.3*k,.34*k,"b35c35",.03)
	box(x,y+.25*k,z,.41*k,.09*k,.41*k,"e88c42",.02)
	box(x,y+.34*k,z,.33*k,.02*k,.33*k,"513026")
	for i in 8:
		var dir := Vector3(.31,.13+.044*i,0).rotated(UP,i*2.4)*k
		var p := Vector3(x,y+.33*k,z)
		rod(p,p+dir,.072*k,LEAF[i%3],.135*k)
		rod(p+dir,p+dir*1.43-UP*.08*k,.087*k,LEAF[i%3+1],.145*k)

func carton(x,y,z,k:float,opened:=false) -> void:
	box(x,y,z,k,.08,k*.77,"814428")
	box(x,y+.075,z,k*.96,.59*k,k*.74,"633726")
	for s in [-1,1]:
		box(x+s*k*.48,y,z,.046*k,.76*k,.8*k,"b46b42")
		box(x,y,z+s*k*.388,k,.76*k,.05*k,"ce8956")
		if opened:
			block(Vector3(x+s*k*.65,y+.844*k,z),Vector3(.4,.043,.8)*k,Color("e99d60"),Basis(Vector3.BACK,float(s)*.55))
		else:box(x+s*.245*k,y+.76*k,z,.478*k,.033*k,.82*k,"dc9156")
	if opened:
		for i in 3:
			post(x+(.25*i-.26)*k,y+.62*k,z+sin(i*3.7)*.15*k,.125*k,(.29+i*.074)*k,[HOT,MINT,STEEL][i])
			post(x+(.25*i-.26)*k,y+(.91+i*.074)*k,z+sin(i*3.7)*.15*k,.128*k,.04*k,CREAM)
	else:box(x,y+k*.791,z,k*.16,.013,.84*k,"f0bf76")
	box(x,y+.52*k,z+.42*k,.16*k,.25*k,.012,"f4c77e")
	box(x-.23*k,y+.18*k,z+.423*k,.33*k,.23*k,.016,CREAM)
	for i in 4:box(x+(-.34+i*.056)*k,y+.215*k,z+.439*k,.029*k,.128*k,.015,"51342a")
	for i in 2:box(x+.29*k,y+(.16+i*.1)*k,z+.425*k,.22*k,.048*k,.012,"905333")

func generator(x:float,z:float) -> void:
	box(x,.16,z,1.44,.73,.78,"762434",.082)
	box(x,.68,z,1.49,.31,.8,HOT,.053)
	box(x,.28,z+.421,1.28,.33,.06,"ae3336")
	for s in [-1,1]:
		for k in [-1,1]:box(x+s*.76,.03,z+k*.422,.117,1.12,.125,INK,.037)
		box(x+s*.76,1.07,z,.128,.117,.95,INK,.034)
		box(x,.1,z+s*.42,1.52,.135,.107,INK)
		box(x+s*.845,.38,z,.06,.35,.56,BLACK)
	box(x-.29,.344,z+.465,.57,.27,.055,INK)
	for j in 3:box(x-.29,.39+j*.073,z+.497,.5,.026,.016,"51404c")
	box(x+.32,.327,z+.5,.33,.266,.102,"eb962f")
	box(x+.32,.39,z+.56,.15,.11,.03,"8b422a")
	post(x+.34,1.,z,.16,.072,INK)
	box(x,1.074,z-.24,1.5,.084,.092,INK)
	hit(x,0,z,1.66,1.16,1.)

func toolcase(x,y,z) -> void:
	box(x,y,z,.95,.49,.53,"a92634",.045)
	box(x,y+.37,z,.99,.19,.56,HOT,.04)
	box(x,y+.31,z+.285,.96,.06,.039,INK)
	for s in [-1,1]:
		box(x+s*.28,y+.235,z+.312,.115,.16,.061,"db9f43")
		box(x+s*.15,y+.56,z,.055,.105,.07,INK)
	box(x,y+.64,z,.35,.052,.073,INK)

func volumes(x,y,z,n:int) -> void:
	for i in n:
		var h:=rng.randf_range(.26,.47)
		var c: String=[HOT,"305266","9a4228","406655","d6ac66"][i%5]
		box(x+i*.128,y,z,.12,h,.243,c)
		box(x+i*.128,y+h-.096,z+.126,.12,.035,.01,CREAM)
		box(x+i*.128,y+.027,z+.126,.118,.026,.01,RIM)
