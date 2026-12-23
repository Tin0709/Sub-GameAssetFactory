extends "res://scenes/dev/art_direction/blockwork.gd"
const Finish := preload("res://scenes/dev/art_direction/finish.gdshader")
const DARK := "26333b"
const RED := "bd443a"
const TRIM := "f0e0bb"
const GREEN := "136759"
const STEEL := "75858c"
const PAINT := "e4cfac"
const BLACK := "20252c"
const WOOD := "aa6437"
const GOLD := "ffce69"
const FONT := {
	"O":[7,5,5,5,7],"A":[2,5,7,5,5],"K":[5,5,6,5,5],"M":[17,27,21,17,17],
	"R":[6,5,6,5,5],"T":[7,2,2,2,2],"D":[6,5,5,5,6],"E":[7,4,6,4,7],
	"L":[4,4,4,4,7],"I":[7,2,2,2,7],"F":[7,4,6,4,4],"S":[7,4,7,1,7],
	"U":[5,5,5,5,7],"H":[5,5,7,5,5],"N":[9,13,11,9,9],"P":[7,5,7,4,4],
	"C":[7,4,4,4,7],"1":[2,6,2,2,7],"2":[7,1,7,4,7],"3":[7,1,7,1,7]
}
var roof: Node3D
var walls: Array[Node3D] = []
var doors: Array[Node3D] = []
var trees: Array = []
var height: float
var trim: float
var thick: float

func letters(word: String,x,y,z,unit,c) -> void:
	var cols := 0
	for ch in word:
		cols += 6 if ch == "M" else (5 if ch == "N" else 4)
	var head: float = x-(cols-2)*.5*unit
	for ch in word:
		var w := 5 if ch == "M" else (4 if ch == "N" else 3)
		if ch != " ":
			for j in 5:
				for i in w:
					if FONT[ch][j] & (1<<(w-i-1)):
						box(head+i*unit,y+(4-j)*unit,z,unit,unit,.035,c)
		head += (w+1)*unit

func start(label: String) -> Node3D:
	var g := batch(label)
	mat = mat.duplicate()
	return g

func build(k: int) -> Node3D:
	style = k
	world = Node3D.new()
	world.name = ["MD2Enhanced","BlockyRealism","StylizedDiorama"][k]
	var bodies := StaticBody3D.new()
	bodies.name = "Solids"
	world.add_child(bodies)
	mat = ShaderMaterial.new()
	mat.shader = Finish
	mat.set_shader_parameter("density",[8.,22.,42.][k])
	mat.set_shader_parameter("grain",[.24,.135,.09][k])
	height = [4.85,4.15,3.85][k]
	trim = [.24,.125,.075][k]
	thick = [.64,.28,.18][k]
	rng.seed = 9126
	batch("Street")
	street()
	batch("ShopFloor")
	# Base course stays readable around every open elevation.
	box(0,0,0,14.1,.415,9.1,"6d7377")
	hit(0,0,0,14,.42,9.)
	for x in [-6.93,6.93]:
		box(x,.42,0,thick-.018,.26,8.99,"9d9587")
	box(0,.42,-4.4,13.68,.26,thick-.018,"9d9587")
	for x in [-2.53,5.53]:
		box(x,.42,4.41,8.83 if x<0 else 2.84,.27,thick-.018,"928b7d")
	for i in 14:
		for j in 9:
			box(i-6.5,.414,j-4,.995,.008,.995,["d4c7aa","e3d7bf"][(i+j)%2])
	box(3,0,5.02,3.52,.42,1.1,DARK)
	hit(3,0,5.,3.5,.42,1.1)
	for i in 3:
		box(3,0,5.72+i*.34,3.5,.315-i*.105,.35,GREEN,.03)
		box(3,.28-i*.105,5.89+i*.34,3.51,.035,.025,"83b9a4")
	hit(3,.005,6.04,3.48,.22,1.26,.35)
	for x in [1.31,4.69]:
		for z in [4.7,5.54,6.51]:
			var base := .42 if z<6 else .06
			post(x,base,z,trim*.37,.92,"adbdc1")
		for h in [.48,.92]:
			rod(Vector3(x,.42+h,4.68),Vector3(x,.42+h,5.55),trim*.64,"c3d4d4")
			rod(Vector3(x,.42+h,5.55),Vector3(x,.06+h,6.53),trim*.64,"c3d4d4")
		hit(x,0,5.58,.1,1.23,1.94)
	interior()
	for side in [-1,1]:
		walls.append(start("SideWest" if side<0 else "SideEast"))
		side_wall(side)
	walls.append(start("Rear"))
	box(0,.42,-4.4,14,height-.42,thick,PAINT)
	for i in 3:
		box(-3.8+i*3.,3.27,-4.14+thick*.5,2.7,.4,.08,GREEN)
		letters(["FRESH","DELI","FRESH"][i],-3.8+i*3.,3.33,-4.08+thick*.5,.05,TRIM)
	hit(0,.42,-4.4,14,4.,thick)
	box(-4.8,.42,-4.55-thick*.5,1.38,2.4,.08,"5e7473")
	for i in 5:
		box(-4.8,2.25+i*.08,-4.61-thick*.5,.92,.04,.03,DARK)
	box(-4.34,1.5,-4.64-thick*.5,.18,.05,.06,TRIM)
	walls.append(start("Front"))
	front()
	for side in [-1,1]:
		doors.append(start("EntryL" if side<0 else "EntryR"))
		window_frame(3+.565*side,.43,4.51,1.12,2.45,true)
		box(3+side*.14,1.31,4.62,.055,.61,.06,TRIM)
	roof = start("Roof")
	rooftop()
	start("Pavement")
	outdoor()
	flush()
	return world

func side_wall(side: int) -> void:
	var x := 6.93*side
	box(x,.42,0,thick,height-.42,9.,PAINT)
	hit(x,.42,0,thick,4.,9.)
	var out: float = x + side*thick*.51
	box(out,.12,0,.12,.68,9.02,"827873")
	box(out,.78,0,.17,trim,9.06,TRIM)
	box(out,height-.31,0,.15,trim,9.06,TRIM)
	for z in [-2.4,.5]:
		box(out,2.09,z,.105,1.18,1.85,TRIM)
		box(out+side*.06,2.2,z,.055,.96,1.63,DARK)
		for dir in [-1,1]:
			box(out+side*.1,2.25,z+dir*.4,.025,.82,.705,"587483")
			box(out+side*.12,2.8,z+dir*.4,.025,.22,.705,"89a6ab")
		box(out+side*.07,2.06,z,.27,.115,2.,TRIM,.025)
	if style:
		post(out+side*.12,.07,-4.1,.079,height,DARK)
		for y in [.6,2.2,3.3]:
			post(out+side*.12,y,-4.1,.1,.095,STEEL)
	if style == 2:
		for y in 9:
			for i in 11:
				if i<3 or y<4:
					box(out,.84+y*.31,i*.79-3.95,.016,.301,.776,shade(Color(PAINT),rng.randf_range(.92,1.05)))

func window_frame(x,y,z,w,h,door := false) -> void:
	var t := trim*(.84 if style==0 else .58)
	var frame := GREEN if door else DARK
	box(x,y,z,w,h,.064,frame)
	box(x,y+t,z+.043,w-t*2,h-t*2,.036,"537584" if not door else "284d52")
	box(x,y+h*.5,z+.066,w-t*2,h*.5-t,.016,"85a9b2" if not door else "436771")
	if style:
		for i in [0,1]:
			block(Vector3(x-.14+i*.15,y+h*.62,z+.085),Vector3(.082 if i==0 else .03,h*.5,.012),Color("afc8ca"),Basis(Vector3.BACK,-.31))
		box(x,y+.13,z+.077,w-t*2,.045,.03,"93abb1")
	box(x,y+h*.7,z+.092,w,t,.05,frame)
	if not door:
		box(x,y+.46,z+.086,w-t*2,.082,.035,"93b9ba")
		box(x,y,z+.055,w+.045,.12,.24,TRIM,.024)

func front() -> void:
	box(-3.57,.42,4.41,6.81,height-.42,thick,"923e36")
	for i in 6:
		window_frame(-5.93+1.05*i,.92,4.46+thick*.5,1.04,2.35)
	box(-3.32,.4,4.5,6.97,.5,thick+.17,"686565")
	for i in 6:
		box(-5.98+1.056*i,.45,4.58+thick*.5,1.01,.34,.045,"434e52")
	box(.44,.42,4.44,1.45,height-.42,thick,GREEN)
	box(5.62,.42,4.44,2.76,height-.42,thick,GREEN)
	for x in [1.42,4.58]:
		box(x,.42,4.45,.94,2.67,thick,GREEN)
		window_frame(x,.57,4.48+thick*.51,.78,2.27)
	hit(-2.53,.42,4.41,8.83,4.,thick)
	hit(5.53,.42,4.41,2.84,4.,thick)
	box(3,2.87,4.4,3.4,height-2.87,thick,GREEN)
	for x in [-6.78,-.03,6.77]:
		box(x,.18,4.51,.46,height-.18,thick+.34,"80746c")
		for i in 7:
			box(x,.34+.45*i,4.55,.49,.434,thick+.34,"999088")
		box(x,.14,4.57,.6,.28,thick+.48,TRIM,.04)
	# Ribbed canvas and scalloped valance.
	storefront_detail()
	var n: int = [0,16,0][style]
	for i in n:
		var width := 6.74/n
		var x := -6.78+(i+.5)*width
		block(Vector3(x,3.51,5.08),Vector3(width-.005,.13,1.27),Color(["a53235","b94240"][i%2]),Basis(Vector3.RIGHT,.31))
		box(x,3.14,5.665,width,.227,.11,["832d32","9f3135"][i%2],.037)
		if style == 2:
			rod(Vector3(x-width*.47,3.77,4.5),Vector3(x-width*.47,3.39,5.66),.019,"d97767")
	box(-3.47,3.68,4.91,4.01,.99,.28,BLACK,.09)
	box(-3.47,3.76,5.06,3.84,.82,.062,"fff0c0",.025)
	letters("OAK MART",-3.47,3.91,5.11,.103,"224940")
	box(3,2.96,4.93,5.71,1.01,.72,DARK,.08)
	for i in 2:
		var x := 1.65+i*2.69
		box(x,3.08,5.31,2.55,.76,.086,"f8e2b3" if i else "257263",.03)
		letters("DELI" if i else "FRESH",x,3.22,5.37,.096,"9c3931" if i else "ffe18b")
	box(3,2.91,5.18,4.98,.05,.19,"ffde97")
	box(5.76,1.4,4.54+thick*.5,1.09,1.06,.07,BLACK)
	letters("OPEN",5.76,1.78,4.6+thick*.5,.057,GOLD)
	for i in 3:
		box(5.76,1.54+i*.065,4.6+thick*.5,.55,.02,.03,"b7d6b1")

func rooftop() -> void:
	var h := height
	extra_roof()
	box(0,h-.15,0,14.4,.24,9.34,"434447")
	for z in [-4.57,4.57]:
		box(0,h-.12,z,14.55,.95,.4,["ca3825",RED,"a93e32"][style])
		box(0,h+.83,z,14.64,trim,.46,TRIM,.037)
	for x in [-7.09,7.09]:
		box(x,h-.12,0,.38,.95,8.8,["ca3825",RED,"a93e32"][style])
		box(x,h+.83,0,.45,trim,8.72,TRIM,.037)
	if style:
		for i in 16:
			box(0,h+.091,i*.52-3.89,13.73,.011,.023,"525358")
		for x in [-5.,4.96]:
			box(x,h+.11,-.8,.11,.085,6.12,STEEL)
	for p in [Vector2(-4.55,-2.65),Vector2(-2.93,-2.65),Vector2(4.97,-1.46)]:
		var depth := 2.8 if p.x>0 else 1.42
		box(p.x,h+.09,p.y,1.38,.21,depth+.12,DARK)
		box(p.x,h+.3,p.y,1.29,1.,depth,"8e9391",.12)
		box(p.x,h+.42,p.y+depth*.5,1.12,.74,.046,"222f39")
		for i in range(4+style*3):
			box(p.x,h+.46+i*(.67/(4+style*3)),p.y+depth*.5+.045,1.07,.036,.06,STEEL)
		if style:
			post(p.x,h+1.295,p.y,.45,.033,DARK)
			for i in 7:
				box(p.x,h+1.333,p.y+(i-3)*.11,.84-abs(i-3)*.09,.018,.028,STEEL)
			post(p.x,h+1.34,p.y,.13,.025,"a9adac")

func shelf(x: float,z: float,wide: float,rows: int,cold := false) -> void:
	var h := .2+rows*.42
	var frame := DARK if cold else WOOD
	box(x,.42,z,wide,.21,.86,frame)
	box(x,.5,z-.36,wide,h,.1,frame)
	for side in [-1,1]:
		box(x+side*(wide*.5-.045),.42,z,.09,h,.83,frame)
	for j in rows:
		var y := .62+j*.42
		box(x,y,z,wide,.068,.86,"c3c4b6" if cold else "dfa061")
		var n := int(wide*(3+style))
		for i in range(1,n):
			var px := x-wide*.5+wide*i/n
			var c: String = ["ba4136","dfa548","e7d098","4d8882","6d8942","8a4844"][(j*3+floori(i/3.))%6]
			var w := wide/n*.79
			var sh := rng.randf_range(.157,.311)
			if style and (cold or j==2):
				post(px,y+.07,z+.17,w*.49,sh*.8,c)
				post(px,y+.07+sh*.8,z+.17,w*.24,sh*.2,TRIM)
			else:
				box(px,y+.07,z+.15,w,sh,.242,c,.02)
			if style:
				box(px,y+.16,z+.277 if not cold and j!=2 else z+.17+w*.5,w*.8,.064,.016,TRIM)
			if i%3==1:
				box(px,y+.01,z+.442,.163,.055,.013,GOLD)
	box(x,.42+h,z,wide,.12,.92,frame,.031)
	if cold:
		box(x,.52+h,z,wide,.29,.87,GREEN)
		letters("FRESH",x,.57+h,z+.46,.036,TRIM)
		for i in [-1,0,1]:
			box(x+i*wide*.49,.48,z+.43,.048,h,.05,STEEL)
	hit(x,.42,z,wide,h,.85)

func interior() -> void:
	for x in [-4.85,-2.1,.65,3.4]:
		shelf(x,-3.57,2.66,5,true)
	for x in [-4.45,-.97]:
		for z in [-.94,1.51]:
			shelf(x,z,2.35,3)
	# Checkout desk and card terminal.
	box(5.19,.42,1.36,1.22,1.02,3.3,GREEN,.09)
	box(5.19,1.44,1.36,1.34,.11,3.38,"d09958",.05)
	hit(5.19,.42,1.36,1.29,1.13,3.38)
	box(5.32,1.55,1.6,.53,.17,.58,DARK)
	box(5.32,1.71,1.6,.12,.2,.11,STEEL)
	box(5.32,1.85,1.6,.12,.44,.69,BLACK,.037)
	box(5.252,1.88,1.6,.02,.36,.62,"5ebbc3")
	for i in 3:
		box(5.17,1.55,2.38+i*.175,.57,.32,.15,["bd583e","d69848","c28537"][i])
	box(3,.43,3.72,2.1,.022,1.06,GREEN)
	letters("DELI",5.21,.84,3.02,.067,TRIM)
	for i in 4:
		box(-6.47,.42,i*1.42-2,.42,1.45,1.35,"704533")
	hit(-6.47,.42,.13,.43,1.45,5.73)
	for z in [-2.1,.1,2.3]:
		box(6.44,.42,z,.38,.86,2.12,"c69a64")
		for i in 6:
			post(6.4,1.28,z-.8+i*.306,.122,.21,["943327","d78224","87a539"][i%3])
			post(6.4,1.49,z-.8+i*.306,.08,.04,TRIM)
	hit(6.44,.42,.1,.38,.86,6.38)

func street() -> void:
	box(0,-.47,0,102,.29,96,"505561")
	hit(0,-1.,0,56,.82,52.)
	box(0,-.22,-2,23.98,.2,24.,"898785")
	hit(0,-.2,-2,24,.2,24)
	for side in [-1,1]:
		hit(0,-.205,side*12.22-2,24.,.123,.6,side*.32)
		hit(side*12.22,-.205,-2,.6,.123,24.)
		world.get_node("Solids").get_child(-1).rotation.z = -side*.32
	var tile: float = [1.5,1.2,1.][style]
	var count_tiles := int(round(24./tile))
	for x in count_tiles:
		for j in count_tiles:
			var px := -12+tile*(x+.5)
			var pz := -14+tile*(j+.5)
			if absf(px)<6.35 and absf(pz)<3.8:continue
			box(px,-.021,pz,tile-.016,.021,tile-.016,shade(Color("bcb4a7"),rng.randf_range(.92,1.055)))
	for s in [-1,1]:
		for i in 24:
			box(i-11.5,-.19,s*11.88-2,.987,.198,.246,"ddd4bf",.027)
			box(s*11.88,-.19,i-13.5,.246,.198,.991,"d4ccbc",.027)
		for i in range(-8,9):
			box(i*3.,-.175,s*15.-2,1.5,.008,.13,"e5ca86")
			box(s*15.,-.175,i*3.-2,.13,.008,1.52,"e5ca86")
		box(0,-.176,s*12.7-2,23.6,.01,.09,"e9dfc6")
		box(s*12.7,-.176,-2,.09,.01,23.6,"e9dfc6")
		box(0,-.18,s*32.95-2,98.,.18,30.,"6d884c")
		box(s*33.,-.18,-2,30.,.18,36.,"749454")
		hit(0,-.18,s*21.2-2,56.,.18,6.5)
		hit(s*22.,-.18,-2,8.,.18,36.)
		hit(s*22.,-1,0,.5,8.,48.)
		hit(0,-1,s*21.-2,45.,8.,.5)
	for i in 10:
		box(-8.5,-.173,10.7+i*.73,2.82,.01,.36,"ddd6c4")
	box(9.25,.003,9.43,.44,.015,.7,DARK)
	for i in 4:
		box(9.25,.018,9.16+i*.165,.45,.02,.066,STEEL)

func cycle(x: float,z: float,paint: String) -> void:
	var a := Vector3(x-.58,.42,z)
	var b := Vector3(x+.58,.42,z)
	var crank := Vector3(x-.14,.39,z)
	var seat := Vector3(x-.29,.91,z)
	var pivot := Vector3(x+.42,.95,z)
	var n: int = [4,12,24][style]
	for p in [a,b]:
		for i in n:
			var u: Vector3 = p+UP.rotated(Vector3.BACK,(i+.5)*TAU/n)*(.49 if not style else .37)
			var v: Vector3 = p+UP.rotated(Vector3.BACK,(i+1.5)*TAU/n)*(.49 if not style else .37)
			rod(u,v,.075 if not style else .053,BLACK,.081)
			if i%2==0:
				rod(p,u,.015 if style else .032,"bfc4bd")
	for pair in [[a,seat],[seat,crank],[a,crank],[pivot,seat],[pivot,crank],[pivot,b]]:
		rod(pair[0],pair[1],.088 if not style else .052,paint)
	rod(pivot,pivot+Vector3(-.04,.21,0),.053,STEEL)
	rod(pivot+Vector3(-.04,.21,-.24),pivot+Vector3(-.04,.21,.24),.066,DARK)
	box(x-.29,.91,z,.32,.096,.21,BLACK,.046)
	if style:
		tube(crank,crank+Vector3(0,0,.109),.115,DARK)
		rod(crank+Vector3(0,0,.11),crank+Vector3(.15,.15,.11),.029,STEEL)

func shrub(x,y,z,s,c) -> void:
	if style==0:
		box(x,y,z,s*.86,s*.64,s*.86,c)
		return
	for j in range(3+style*2):
		var p: Vector3 = Vector3(x,y,z)+Vector3(rng.randf_range(-.4,.4),rng.randf_range(.09,.32),rng.randf_range(-.38,.38))*s
		block(p,Vector3(.56,.44,.55)*s,shade(Color(c),rng.randf_range(.69,1.19)),Basis(UP,rng.randf_range(-.75,.75)*style),.15)

func tree(x: float,z: float,h: float,pine: bool) -> void:
	var root := start("Pine" if pine else "Maple")
	trees.append([root,Vector3(x,0,z),h])
	hit(x,0,z,.57,h,.57)
	if style == 0:
		box(x,0,z,.65,h*.86,.65,"64402c")
		for i in 4:
			var w: float = (4.-.72*i) if pine else [3.4,4.45,3.7,2.3][i]
			box(x,h*.39+i*h*.148,z,w,h*.16,w,["345334","416b39","598341","7c9a42"][i])
		return
	post(x,-.06,z,.32,h*.96,"654737",.099)
	if style==2 and pine:
		for i in 10:
			var y := h*(.27+i*.072)
			var r := h*(.277-i*.025)
			for j in 12:
				var axis := Vector3.RIGHT.rotated(UP,j*TAU/12.+i*2.)
				var side := axis.cross(UP)
				var base := Vector3(x,y,z)
				var tip := base+axis*r*rng.randf_range(.76,1.17)-UP*.28
				rod(base,tip,.07,"594434")
				for k in 5:
					var mid := base.lerp(tip,.16+k*.19)
					var span := (.51-k*.071)*r*.72
					var c := shade(Color("356640"),rng.randf_range(.65,1.24)+i*.038)
					rod(mid-UP*.055,mid+axis*.54+UP*.12,.22,c,span*1.65)
					for dir in [-1,1]:
						rod(mid,mid+side*dir*span+axis*.23+UP*.115,.186,shade(c,1.07),.26)
		post(x,h*.88,z,.43,.89,"427e43",.034)
		return
	for i in range(7 if pine else 4):
		var y := h*(.32+i*.092) if pine else h*(.48+i*.117)
		var r: float = (2.18-i*.255 if pine else [1.7,2.32,1.95,1.24][i])*h/7.
		var n := 8+style*2
		for j in n:
			var axis := Vector3.RIGHT.rotated(UP,TAU*(j+.33*i)/n)
			var center := Vector3(x,y,z)+axis*r*rng.randf_range(.5,.73)
			center.y += rng.randf_range(-.23,.23)
			var c := Color(["234b35","2b5a3e","366042","3f713c","487e43","629044","7d9b49"][i] if pine else ["365c31","518036","729a3b","96ae47"][i])
			rod(Vector3(x,y-.26,z),center,.116,"5a4734")
			var size := r*.62+.26
			block(center,Vector3(size,.69 if pine else 1.29,size),shade(c,rng.randf_range(.79,1.13)),Basis(UP,.0 if style==1 else j*.46),.28)
			for k in range(3 if style==1 else 9):
				var p := center+Vector3(rng.randf_range(-.55,.55),rng.randf_range(-.4,.52),rng.randf_range(-.55,.55))*size
				block(p,Vector3(.51,.24,.48),shade(c,rng.randf_range(.85,1.3)),Basis(UP,j*.23*int(style==2)),.11)

func outdoor() -> void:
	rng.seed = 422
	details()
	for p in [Vector2(-10.12,-1.),Vector2(-9.,-8.),Vector2(9.,-8.),Vector2(8.7,7.8),Vector2(-6.,8.5)]:
		var x: float = p.x
		var z: float = p.y
		box(x,0,z,3.27,.19,2.01,"91877a",.078)
		box(x,.19,z,3.02,.027,1.76,"644835")
		if style==2:
			for i in 56:
				var sprout := Vector3(x+rng.randf_range(-1.47,1.47),.22,z+rng.randf_range(-.86,.86))
				for j in 4:
					var off := Vector3(.38,.48,.02).rotated(UP,TAU*j*.25+i)*rng.randf_range(.61,1.26)
					rod(sprout,sprout+off,.03,["689439","769d46","acba4c"][i%3],.104)
		hit(x,.0,z,3.27,.31,2.01)
		for i in 8:
			shrub(x+rng.randf_range(-1.15,1.15),.26,z+rng.randf_range(-.55,.55),rng.randf_range(.57,.94),"689042")
		for i in 32:
			var base := Vector3(x+rng.randf_range(-1.42,1.42),.22,z+rng.randf_range(-.78,.78))
			for j in 3:
				rod(base,base+Vector3(rng.randf_range(-.16,.16),rng.randf_range(.24,.61),rng.randf_range(-.13,.13)),.049,"97b94c",.082)
			if i%3==0:
				post(base.x,.64,base.z,.085,.075,GOLD if i%2 else "f3e6cc")
	# Bikes, rack, streetlights, hydrant and recycling.
	for i in 2:
		cycle(-4.87+i*1.94,5.36+i*.57,"ebaa31" if not i else "379f9b")
		for side in [-1,1]:
			post(-4.91+i*1.94+side*.44,0,5.71,.049,.81,STEEL)
		box(-4.91+i*1.94,.78,5.71,.95,.08,.08,STEEL)
	hit(-3.88,0,5.65,4.,1.07,1.31)
	for x in [-8.95,10.57]:
		var z := 5.86 if x<0 else -4.32
		post(x,0,z,.247,.49,DARK)
		post(x,.42,z,.112,5.23,"42555b",.073)
		for i in [-1,1]:
			rod(Vector3(x,5,z),Vector3(x+i*.69,5.74,z),.096,"536671")
			box(x+i*1.02,5.67,z,.85,.16,.34,STEEL,.075)
			box(x+i*1.02,5.62,z,.59,.055,.29,"ffdf98")
		hit(x,0,z,.44,5.4,.44)
	for i in 3:
		var z := 3.64-i*.96
		var c: String = ["295570","893c33","36574a"][i]
		box(7.81,.08,z,.81,1.06,.81,c,.08)
		box(7.81,1.14,z,.91,.16,.89,DARK,.07)
		box(8.223,.62,z,.022,.31,.37,TRIM)
		for j in [-1,1]:post(7.65,0,z+.27*j,.106,.13,BLACK)
	hit(7.8,0,2.69,.96,1.24,2.91)
	post(5.89,0,6.27,.24,.87,"bb3424",.18)
	for y in [.06,.7,.86]:post(5.89,y,6.27,.245,.08,"8c2922")
	tube(Vector3(5.52,.58,6.27),Vector3(6.26,.58,6.27),.117,DARK)
	post(5.89,.94,6.27,.187,.14,"e55633",.055)
	hit(5.89,0,6.27,.48,1.06,.48)
	for i in 3:
		box(-5.2+i*1.12,0,-5.45,1.,1.12,1.04,WOOD,.05)
		for y in [.1,.91]:box(-5.2+i*1.12,y,-5.45,1.04,.12,1.07,"76442a")
	hit(-4.08,0,-5.45,3.27,1.12,1.09)
	for i in 24:
		shrub(-19+i*1.63,0,-21.13,2.06,"6a8f42")
	tree(-10.12,-1,8.15,true)
	tree(-9,-8,6.26,false)
	tree(9,-8,7.95,true)
	for i in 7:tree(i*6.-18,-21.7,7.+cos(i*2.4),i%2==0)
	for s in [-1,1]:
		for i in 5:tree(s*20.,i*7.-14,6.2+sin(i),i%2==1)

# Each variant changes the construction language as well as texel size.
func storefront_detail() -> void:
	if style == 0:
		for i in 7:
			var x := -6.25+i*.97
			for j in 3:
				box(x,3.57-j*.165,4.79+j*.41,.968,.24,.43,"ba3633" if i%2 else "dc5542")
			box(x,3.07,5.62,.962,.21,.26,RED)
		for i in 14:
			box(-6.5+i,4.03,4.79,.96,.63,.17,["a03c30","ba4534","cb5036"][i%3])
		return
	# Slate kick plate, perforated display vents and twin sign spotlights.
	for i in 6:
		var x := -5.94+i*1.05
		for j in 3:
			box(x,.53+j*.077,4.617+thick*.5,.79,.026,.036,"26343b")
		if style == 2:
			box(x,.97,4.555+thick*.5,.035,2.21,.055,DARK)
			for j in 3:
				box(x,1.29+j*.44,4.55+thick*.5,.93,.026,.035,"adc8c4")
	for x in [-4.56,-2.39]:
		rod(Vector3(x,4.65,4.89),Vector3(x,5.08,5.34),.057,DARK)
		post(x,4.89,5.34,.164,.21,DARK,.074)
		post(x,4.87,5.34,.136,.036,GOLD)
	for x in [.54,5.41]:
		box(x,2.35,4.61+thick*.5,.26,.47,.18,BLACK,.04)
		box(x,2.44,4.71+thick*.5,.18,.29,.075,"ffda89")
	if style == 2:
		# Rolled canvas with a curved leading edge.
		for i in 28:
			var x := -6.66+i*.24
			var c := "a23934" if i%7!=0 else "ebc9a2"
			var last := Vector3(x,3.79,4.52)
			for j in range(1,7):
				var t := j*PI/12.
				var next := Vector3(x,3.26+.53*cos(t),4.52+1.17*sin(t))
				rod(last,next,.241,c,.054)
				last = next
			box(x,3.135,5.69,.24,.153,.064,c,.025)
			tube(Vector3(x,3.136,5.656),Vector3(x,3.136,5.723),.117,c)
		for i in 4:
			var x := -6.6+i*2.14
			rod(Vector3(x,2.95,4.61),Vector3(x,3.25,5.64),.046,DARK)
		for j in 5:
			box(5.79,2.01+.06*j,4.62+thick*.5,.63-j*.086,.019,.025,"8ca392")
		for side in [-1,1]:
			for j in 7:
				post(3+side*1.31,.4-maxf(0,j-3)*.105,4.76+j*.27,.019,.89,STEEL)

func extra_roof() -> void:
	if style == 0:
		for i in 15:
			box(-7.+i,height+.12,4.76,.98,.68,.16,["b93826","c64330","d04b38"][i%3])
		for x in [-5.,4.91]:
			box(x,height+.09,-1.71,.25,.28,4.13,"837870")
		return
	for i in 2:
		var y := height+.16
		var x := -3.34+i*.19
		rod(Vector3(x,y,-1.86),Vector3(x,y,-.36),.101,DARK)
		rod(Vector3(x,y,-.36),Vector3(-5.,y,-.36),.101,DARK)
		for j in 3: box(x,y-.06,-1.61+j*.54,.135,.12,.055,STEEL)
	if style == 2:
		box(2.34,height+.103,-1.26,3.76,.38,.8,"878c8c",.06)
		for j in 7:
			box(.55+j*.55,height+.106,-1.26,.047,.41,.845,"c5c6ba",.016)
		box(.63,height+.101,-2.23,.66,.77,2.11,"858684",.08)
		for i in 2:
			post(-1.93+i*.62,height+.1,2.82,.112,.55,STEEL)
			post(-1.93+i*.62,height+.65,2.82,.19,.094,DARK)
		for i in 3:
			box(-3.5+i*3.6,height+.52,4.801,.48,.11,.08,"ece0cd")

func details() -> void:
	# Entry bin, chalkboard and crates.
	post(.74,.01,5.32,.31,.79,"435053",.34)
	post(.74,.78,5.32,.37,.1,STEEL)
	post(.74,.881,5.32,.26,.01,"20272c")
	hit(.74,0,5.32,.58,.84,.58)
	if not style:return
	for j in 12:
		var angle := j*TAU/12.
		post(.74+.32*cos(angle),.1,5.32+.32*sin(angle),.026,.63,"697371")
	for x in [-1.42,-.71]:
		box(x,.05,5.28,.65,.79,.69,"955633",.052)
		for j in 5:box(x,.125+j*.14,5.627,.62,.1,.037,"ca8751")
		for j in 9:
			post(x+(j%3-1)*.18,.84,5.27+(floori(j/3.)-1)*.19,.114,.16,"d84f2c" if x<-1 else "84ab43")
	hit(-1.04,0,5.28,1.37,.92,.71)
	if style == 2:
		for x in [-1.8,-.33]:
			post(x,.0,5.75,.039,1.29,DARK)
		box(-1.061,.99,5.75,1.55,.37,.07,"365b4b",.02)
		letters("FRESH",-1.061,1.06,5.806,.046,TRIM)
		for j in 3:
			box(7.94,.055,-.03-j*.63,.79,.61,.58,"ab845b",.03)
			box(7.94,.647,-.03-j*.63,.17,.031,.59,"d2b78e")
			box(8.342,.26,-.03-j*.63,.023,.18,.28,TRIM)
		hit(7.94,0,-.65,.82,.66,1.95)
		for i in 15:
			var p := Vector3(rng.randf_range(7.76,8.61),.016,rng.randf_range(-3.5,-2.1))
			block(p,Vector3(.2,.012,.1),Color(["f3e4cc","b5753b","a0926b"][i%3]),Basis(UP,i))
		for i in 9:
			box(-6.6+i*1.1,.04,4.88,.68,.015,.08,"726656")
