extends RefCounted
## Original Greyford residents. Batch all details for each moving joint into
## one mesh, with a shared matte material and low-contrast pixel colour.
var brush := SurfaceTool.new()
var rng := RandomNumberGenerator.new()
var paint := StandardMaterial3D.new()
var kind: int
var skin: String
var shadow: String
var hair: String
var shirt: String
var pants: String
var boots: String
const INK := "302433"
const ROT := "914449"

func _init(variant:int) -> void:
	kind = variant
	skin = ["a1b77e","84ad99","a4b280"][kind]
	shadow = ["687953","4d7263","71845c"][kind]
	hair = ["582e30","403332","2a2333"][kind]
	shirt = ["1c817e","384657","814366"][kind]
	pants = ["454259","35404b","39334d"][kind]
	boots = ["55363a","7d4c32","483047"][kind]
	rng.seed = 8382+kind
	paint.vertex_color_use_as_albedo = true
	paint.roughness = .94
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)

func joint(parent:Node3D, label:String, pos:Vector3) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = brush.commit()
	mesh.material_override = paint
	parent.add_child(mesh)
	mesh.position = pos
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	return mesh

func box(x:float,y:float,z:float,w:float,h:float,d:float,hex:String,grain:=false,angle:=0.) -> void:
	var tint := Color(hex).srgb_to_linear()
	var center := Vector3(x,y,z)
	var size := Vector3(w,h,d)
	var spin := Basis(Vector3.BACK,angle)
	for axis in 3:
		var u := Vector3.ZERO
		var v := Vector3.ZERO
		u[(axis+1)%3] = 1.
		v[(axis+2)%3] = 1.
		var normal := u.cross(v)
		var a := roundi(u.dot(size)/.05) if grain else 1
		var b := roundi(v.dot(size)/.05) if grain else 1
		a = maxi(1,a)
		b = maxi(1,b)
		var du := spin*(u*size)/a
		var dv := spin*(v*size)/b
		for side in [-1.,1.]:
			brush.set_normal(spin*normal*side)
			var step:Vector3 = du*side
			var corner:Vector3 = center + (spin*(normal*size)*side-step*a-dv*b)*.5
			for i in a:
				for j in b:
					var p := corner+step*i+dv*j
					var shade := rng.randf_range(.81,1.13) if grain else 1.
					brush.set_color(Color(tint.r*shade,tint.g*shade,tint.b*shade))
					for point in [p,p+dv,p+dv+step,p,p+dv+step,p+step]:
						brush.add_vertex(point)

func torso(root:Node3D) -> MeshInstance3D:
	box(0,.212,0,.37,.43,.235,shirt,true)
	box(0,.032,0,.38,.069,.247,"493035")
	box(0,.032,.13,.071,.049,.018,"c09b69")
	box(0,.445,0,.212,.082,.19,shadow)
	box(0,.406,.105,.17,.055,.035,skin)
	for i in 4:
		box(.138-i*.093,.122+i*.028,.12,.048,.069,.012,ROT if i%2 else "542f3a")
	for side in [-1,1]:
		box(.157*side,.119,0,.084,.155,.256,shirt,true)
		box(.169*side,.056,.04,.048,.101,.13,shirt)
	if kind == 0: # Quick Mart apron, pencil and crooked name tag.
		for s in [-1,1]:
			box(.111*s,.362,0,.046,.164,.253,"663e32")
		box(0,.207,.137,.292,.238,.03,"934632",true)
		box(-.033,.163,.159,.158,.094,.023,"663838")
		box(-.082,.226,.16,.019,.071,.018,"f7b44a")
		box(.099,.344,.139,.112,.054,.018,"ffe3ae",false,-.12)
		box(.094,.344,.15,.06,.014,.01,"454451")
		box(0,.247,-.124,.379,.054,.023,"754334")
	elif kind == 1: # Fluorescent work vest with reflective tape.
		for s in [-1,1]:
			box(.114*s,.253,0,.163,.38,.264,"cf5926",true)
			box(.12*s,.285,0,.048,.331,.271,"ffc049")
			box(.114*s,.155,0,.166,.048,.278,"f1dd9a")
		box(.17,.049,.089,.119,.123,.138,"594032")
		box(.17,.075,.163,.124,.049,.021,"875438")
	else:
		box(0,.358,-.117,.413,.193,.168,"613553",true)
		box(0,.428,0,.392,.089,.318,"a25161")
		box(0,.236,.121,.014,.337,.017,"efb577")
		for s in [-1,1]:
			box(.058*s,.345,.142,.019,.145+s*.03,.024,"f9d690")
			box(.077*s,.173,.14,.124,.082,.041,"633550")
		box(-.037,.258,-.158,.237,.292,.117,"364866",true)
		box(-.037,.19,-.23,.193,.116,.056,"4d6680")
		box(-.037,.218,-.261,.15,.015,.012,"ffc56b")
	return joint(root,"Spine",Vector3.ZERO)

func face(chest:Node3D) -> MeshInstance3D:
	box(0,.198,0,.441,.383,.387,skin,true)
	box(0,.284,-.073,.458,.23,.296,hair,true)
	box(0,.386,0,.463,.096,.41,hair,true)
	for s in [-1,1]:
		box(.22*s,.151,.008,.061,.094,.09,shadow)
		box(.222*s,.238,.041,.032,.12,.064,hair)
		var y:float = .195+s*.009
		box(.115*s,y,.2,.132,.095,.028,shadow)
		box(.116*s,y,.217,.108,.073,.018,INK)
		box(.114*s,y-.004,.229,.071,.044 if s<0 else .055,.016,"ffe49a")
		box(.107*s,y+.054,.218,.143,.032,.033,hair,false,s*.175)
		box(.14*s,.335,.193,.107,.13 if s<0 else .073,.052,hair)
	box(0,.128,.209,.072,.051,.044,shadow)
	box(-.013,.071,.201,.206,.082,.025,INK)
	box(-.062,.096,.217,.046,.037,.016,"efe6c7")
	box(.027,.096,.217,.034,.027,.013,"efe6c7")
	box(.162,.097,.197,.05,.046,.021,ROT)
	box(.191,.063,.195,.025,.059,.018,"693339")
	if kind==0:
		box(0,.423,0,.491,.127,.459,"24747a",true)
		box(0,.371,.228,.485,.041,.221,"184551")
		box(0,.371,.33,.487,.023,.024,"e7ab52")
		box(0,.432,.234,.092,.052,.013,"ffe4a6")
		box(-.095,.172,-.215,.185,.202,.17,hair,true)
	elif kind==1:
		box(0,.422,0,.498,.13,.46,"ed9124",true)
		box(0,.488,0,.396,.085,.38,"ffc048")
		box(0,.516,.005,.099,.063,.416,"ffcd57")
		box(0,.37,.034,.563,.045,.569,"ffaf23")
		box(0,.438,.24,.13,.084,.044,"5b4543")
		box(0,.44,.267,.088,.058,.021,"fff3bb")
		for s in [-1,1]:box(s*.24,.22,-.04,.074,.17,.133,"654039")
	else:
		box(0,.237,-.174,.55,.444,.227,"683451",true)
		box(0,.429,-.021,.528,.121,.498,"924566",true)
		for s in [-1,1]:
			box(s*.237,.235,.055,.068,.362,.322,"914666",true)
			box(s*.235,.227,.216,.058,.28,.043,"c36165")
		box(-.084,.323,.206,.112,.095,.063,hair)
		box(.018,.365,.221,.092,.11,.042,hair)
	var head := joint(chest,"Head",Vector3(0,.437,.076))
	box(0,.009,0,.287,.082,.154,skin,true)
	box(.051,.056,.052,.05,.028,.034,"f5e1b4")
	box(-.074,.054,.047,.035,.021,.034,"d9c6a1")
	joint(head,"Jaw",Vector3(0,.016,.129))
	return head

func arm(chest:Node3D,s:int) -> Array:
	var cloth := shirt if kind!=1 else "455565"
	box(0,-.13,0,.129,.263,.143,skin,true)
	box(0,-.064,0,.166,.17,.186,cloth,true)
	box(.033*s,-.17,-.029,.081,.083,.109,cloth)
	box(-.026*s,-.141,.048,.073,.073,.084,cloth)
	if kind==2:box(0,-.18,0,.158,.113,.16,"b65a67")
	var upper := joint(chest,"Sleeve",Vector3(.254*s,.34,.012))
	box(0,-.113,0,.126,.249,.134,skin,true)
	if s==1:
		box(0,-.123,0,.139,.101,.146,"b8a184")
		box(0,-.084,0,.145,.033,.151,"e7c99b")
	else:
		box(0,-.058,.064,.045,.082,.013,ROT)
		box(0,-.187,0,.135,.042,.145,"583e41")
	box(0,-.268,.012,.133,.114,.139,shadow)
	for k in 3:box((k-1)*.044,-.337+k*.008,.035,.038,.054,.082,skin)
	box(-.066*s,-.278,.06,.052,.067,.067,skin)
	return [upper,joint(upper,"Forearm",Vector3(0,-.245,0))]

func leg(root:Node3D,s:int) -> Array:
	box(0,-.125,0,.169,.354,.19,pants,true)
	if s<0:box(-.083,-.136,.01,.047,.14,.158,"514559",true)
	var thigh := joint(root,"Thigh",Vector3(.103*s,0,0))
	box(0,-.123,0,.156,.298,.168,pants,true)
	if s>0:
		box(.022,-.04,.088,.102,.082,.019,shadow)
		box(.012,-.034,.102,.074,.037,.016,ROT)
	box(0,-.226,0,.168,.141,.176,boots,true)
	box(0,-.172,0,.179,.042,.187,"a57247" if kind==1 else "60403a")
	var shin := joint(thigh,"Shin",Vector3(0,-.322,0))
	box(0,-.019,.049,.175,.108,.269,boots,true)
	box(0,-.076,.051,.187,.038,.28,INK)
	box(0,.012,.104,.142,.027,.045,"c59161" if kind==1 else "956f60")
	return [thigh,shin,joint(shin,"Boot",Vector3(0,-.314,0))]
