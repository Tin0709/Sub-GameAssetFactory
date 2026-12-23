extends "res://scenes/dev/eastgate/structure.gd"
const BRANDS=[
	["PINE RX","OPTIC","WALK","INK","PEARL","BLOOM","CAFE","TAILOR","FOREST"],
	["RELAY","WAVE","PHOTO","TOY LAB","BYTE","RECORDS","PLAY","FIX","CLOCK"],
	["MOSS","THREAD","LINEN","LOFT","SOLE","COTTON","HIDE","LACE","COAST"],
	["NOVA","MINT","SODA","PAPER","PIXEL","LUCK","ART","CORE","SPORT"],
	["BOOKS","INK","DENIM","FORM","SHOE","CROWN","FLORA","PEAK","DRESS"],
	["CHIP","WIRE","TOOLS","LENS","TAPE","HIFI","PHONE","CITY","BEAM"],
	["HAT","SUIT","SHIRT","RUBY","TIDE","FROST","NORTH","CLOTH","KNOT"],
	["ARCADE","NEON","COSMOS","COMICS"]]
const FINISHES=["225452","843d3d","355472","9e5736","55415d","456955","974853","365265"]
const EXTRA={"Y":[5,5,2,2,2],"V":[5,5,5,5,2],"W":[17,17,21,21,10],"X":[5,5,2,5,5],"G":[7,4,5,5,7],"B":[6,5,6,5,6]}
const GOODS=["b34738","f1bb64","64764d","4a8692","c98351","d8cfb8","683848","e7e4cb"]
var catalogue:Dictionary={}

func medical_box(x:float,y:float,z:float) -> void:
	box(x,y,z,.598,.41,.323,IVORY,.027)
	box(x,y+.41,z,.285,.05,.065,FRAME)
	box(x,y+.085,z+.169,.085,.24,.016,RED)
	box(x,y+.161,z+.17,.24,.086,.016,RED)

func logo(word:String,x:float,y:float,z:float,u:float,color:String) -> void:
	var advance:=0
	for ch in word:advance+=6 if ch in ["M","W"] else (5 if ch=="N" else 4)
	var left:=x-(advance-2)*u*.5
	for ch in word:
		var w:=5 if ch in ["M","W"] else (4 if ch=="N" else 3)
		var face:Array=FONT.get(ch,EXTRA.get(ch,[]))
		for row in face.size():
			var i:=0
			while i<w:
				if not face[row] & (1<<(w-1-i)):
					i+=1
					continue
				var a:=i
				while i<w and face[row] & (1<<(w-1-i)):i+=1
				box(left+(a+i-1)*u*.5,y+(4-row)*u,z,(i-a)*u,u,.057,color)
		left+=(w+1)*u

func marquee(word:String,x:float,y:float,z:float,w:float,c:String) -> void:
	box(x,y,z,w,1.19,.4,c,.047)
	for s in [0.,1.125]:box(x,y+s,z+.202,w,.048,.038,BRONZE)
	var u:=minf(.148,w/(4.9*word.length()))
	logo(word,x,y+.59-2.5*u,z+.235,u,"fff0c6")

func scatter(x:float,z:float,n:int,spread:=2.) -> void:
	for j in n:
		var p:=Vector3(x+rng.randf_range(-spread,spread),.024+rng.randf()*.009,z+rng.randf_range(-spread,spread))
		block(p,Vector3(.25,.009,.17)*rng.randf_range(.4,1.5),Color([IVORY,"b08552","99704b","e5d0ad","847047"][j%5]),Basis(UP,rng.randf_range(-1.,1.)))

# Shelf faces are shared across departments. Colliders remain local per fixture.
func display_case(x:float,z:float,type:int,turn:=0) -> void:
	var model:=type*3+rng.randi_range(0,2)
	var base_frame:=fixture_frame*Transform3D(Basis(UP,turn*PI*.5),Vector3(x,0,z))
	var size:=Vector3(2.34,1.81 if type!=3 else 1.06,.88)
	var old:=fixture_frame
	fixture_frame=base_frame
	hit(0,0,0,size.x,size.y,size.z)
	if not catalogue.has(model):
		part("stock")
		fixture_frame=Transform3D.IDENTITY
		var c:String=GOODS[model%8]
		box(0,.012,0,2.34,.15,.88,DARK)
		if type==1:
			for s in [-1,1]:box(s*1.08,.16,0,.058,1.57,.06,STEEL)
			box(0,1.68,0,2.24,.055,.058,BRONZE)
			for j in 12:
				if rng.randf()<.19:continue
				var dx:float=-.95+j*.17
				var fabric:String=GOODS[(model+j/3)%8]
				box(dx,1.47,0,.04,.22,.04,BRONZE)
				box(dx,1.31,0,.099,.21,.58,fabric)
				box(dx,.55+rng.randf()*.2,0,.107,.77,.43,fabric)
		elif type==3:
			box(0,.15,0,2.3,.62,.85,"8a4c33")
			box(0,.77,0,2.36,.08,.9,TRIM)
			for j in 5:
				box((j-2)*.415,.85,0,.35,.034,.49,DARK)
				for s in [-.1,.1]:box((j-2)*.415,.887,s,.13,.05,.12,BRONZE)
		else:
			var rows:=4 if type!=2 else 3
			for side in [-1.,1.]:box(side*1.14,.15,0,.07,1.65,.87,DARK)
			box(0,.14,0,2.2,1.65,.06,"58493d")
			for j in rows:
				var y:=.16+1.60*j/rows
				box(0,y,0,2.26,.06,.86,TRIM if type==0 else "936344")
				for s in [-1.,1.]:
					for i in (3 if type==2 else 9):
						if rng.randf()<.24:continue
						var dx:float=(i-1)*.704 if type==2 else (i-4)*.242
						var tint:String=GOODS[(i/3+j+model)%8]
						if type==2:
							box(dx,y+.06,.22*s,.59,.417,.21,FRAME)
							box(dx,y+.098,.33*s,.53,.342,.02,"3c5564" if j%2 else "171f2d")
						else:
							var h:=rng.randf_range(.18,.31)
							box(dx,y+.06,.225*s,.202,h,.245,tint)
							if type==0:box(dx,y+.13,.35*s,.165,.07,.013,IVORY)
			box(0,1.8,0,2.37,.081,.9,c)
		flush()
		catalogue[model]=group.get_child(0).mesh
		chunks.pop_back()
		group.get_child(0).free()
		geo=SurfaceTool.new()
		geo.begin(Mesh.PRIMITIVE_TRIANGLES)
	fixture_frame=old
	var piece:=MeshInstance3D.new()
	piece.mesh=catalogue[model]
	piece.material_override=mat
	piece.transform=base_frame
	world.add_child(piece)
	var bounds:AABB=base_frame*piece.get_aabb()
	chunks.append([piece,bounds,"stock",level,bounds.get_center()])

func game_cabinet(x:float,z:float,c:String) -> void:
	barrier(x,0,z,.88,1.88,.81,FRAME)
	box(x,1.64,z+.42,.84,.22,.057,c)
	box(x,1.02,z+.42,.68,.55,.043,"284054")
	for i in 7:box(x+(i-3)*.077,1.08+(i%3)*.091,z+.45,.061,.067,.03,c)
	box(x,.9,z+.52,.85,.11,.32,BLACK)
	post(x-.24,1.,z+.57,.025,.15,STEEL)
	box(x-.24,1.14,z+.57,.097,.088,.091,RED)
	for j in 3:post(x+.05+j*.08,1.,z+.56,.031,.03,GOODS[j])

func shop_unit(w:float,word:String,idx:int,style_id:int) -> void:
	shop_count+=1
	var c:String=FINISHES[(idx+3*style_id)%8]
	var half:=w*.5
	var opening:=minf(4.,w*.41)
	partition(-half,-13,.15,26,"d2bea0")
	for s in [-1.,1.]:
		var span:float=(w-opening)*.5
		var x:float=s*(w+opening)*.25
		part("wall")
		box(x,.01,0,span,.48,.33,c)
		box(x,.49,0,span,.065,.4,TRIM)
		hit(x,.01,0,span,3.18,.27)
		for a in [-1,0,1]:box(x+a*(span*.5-.048),.53,0,.079,2.81,.17,DARK)
		part("pane")
		box(x,.54,0,span,2.76,.04,IVORY)
		var back:float=(w-1.7)*.5
		partition(s*(w+1.7)*.25,-20,back,.16,"ae9f86",4.8)
		partition(s*(w+1.7)*.25,-26,back,.16,"bbaa8f")
	lintel(0,-20,1.7,.16,TEAL)
	lintel(0,-26,1.7,.16,DARK)
	part("wall")
	marquee(word,0,3.28,.08,w-.04,c)
	box(0,4.47,0,w,.66,.29,"ead3aa")
	box(0,3.19,0,w,.105,.65,DARK)
	if idx%4==2:
		for i in 8:box(0,3.16-i*.102,0,opening,.09,.095,"746f62")
		ivy(Vector3(-half+.34,4.4,.37),9)
	if word=="PINE RX":
		for a in [0,1]:box(-half+.75,3.68,.33,.18 if a else .64,.64 if a else .18,.07,GOLD)
	part("shop")
	box(0,.01,-10,w-.1,.009,19.94,["bf956d","adaaa0","d1b792","968077"][style_id%4])
	box(0,.022,-1.1,opening,.009,1.32,c)
	dispatch(half-1.74,-4.7,2.29,c)
	for i in 2:
		freight_box(-half+1.04+i*.96,-24,.86,i+1,i==1)
	cubbies(half-1.56,-25.55,4,"697e71")
	for z in [-3.,-10.,-17.]:panel_light(0,z,2.,GOLD,idx%5!=2 or z==-10.)
	if idx%3==0:pot(-half+.72,.025,-1.51,.86)
	scatter(-.5,-5.,idx%7+3)
	var type:=idx%4
	if word in ["PINE RX","BLOOM","SODA","CAFE","FLORA"]:type=0
	if word in ["HIDE","TAILOR","MOSS","COTTON","DRESS","DENIM","CLOTH","SUIT","HAT"]:type=1
	if word in ["PHONE","RELAY","HIFI","WAVE","BYTE","TOOLS","CHIP","WIRE","FIX"]:type=2
	if word in ["RUBY","PEARL","OPTIC","CLOCK","LENS"]:type=3
	if word in ["BOOKS","INK","PAPER","COMICS"]:type=4
	part("shop")
	# Recessed displays leave the full opening clear for the character.
	for s in [-1,1]:
		var px:float=s*(w+opening)*.25
		var span:float=(w-opening)*.5-.24
		if word=="PINE RX":
			dresser(px,-.7,span,.66,3,IVORY)
			medical_box(px,.66,-.76)
			for v in range(3):
				post(px+(span*.5-.22)*s,.67,-.84+.162*v,.072,.19,GOODS[v])
		elif word in ["ARCADE","NEON","COSMOS"]:
			for u in 4:game_cabinet(px+(u-1.5)*1.31,-.98,GOODS[(u+idx)%8])
		elif type==1:
			post(px,0,-.97,.45,.14,BRONZE)
			post(px,.14,-.97,.045,1.12,STEEL)
			box(px,.9,-.97,.52,.69,.33,c,.064)
			box(px,1.59,-.97,.18,.16,.15,TRIM)
			for d in [-1.,1.]:box(px+.32*d,1.22,-.97,.16,.33,.27,c,.035)
			hit(px,0,-.97,.79,1.64,.75)
		else:
			dresser(px,-.7,span,.83,3,WALNUT)
			if type==2:desktop(px,.84,-.7)
			elif type==3:
				for i in 3:box(px+(i-1)*.31,.84,-.7,.23,.09+i*.068,.36,BRONZE)
			else:pot(px,.84,-.7,.75)
		if idx%3==0 and s==1:
			for j in range(2):
				block(Vector3(px,1.23+j*.82,.18),Vector3(span+.24,.21,.09),Color(PINE),Basis(Vector3.BACK,.22-.44*j))
			scatter(px,1.15,11,1.2)
		bulb(px,2.81,-.55,"ffd39b",2.24 if idx%3==0 else 1.4,4.6)
	if word in ["ARCADE","NEON","COSMOS"]:
		for side in [-1,1]:
			for j in 8:facing(side*(half-1.),-3.-j*2, -side,game_cabinet.bind(0.,0.,GOODS[j]))
		for j in 6:game_cabinet(j*1.18-3,-12,GOODS[j])
		soda(-half+3,-18.8)
		bench_row(half-4,-18,3.,TEAL)
		return
	if word in ["BLOOM","FLORA","CAFE","SODA"]:
		for j in 3:
			if word in ["CAFE","SODA"]:dining_set(-1,-7-j*4)
			else:
				dresser(-1,-7-j*4,3,.83,4,PINE)
				for k in 4:pot(-2.+.65*k,.83,-7-j*4,.6)
		basin(1.85,-19.5,1.75)
		soda(-half+1,-19.3)
		return
	for j in 4:
		if j==3 and type==1:continue
		for sign_x in [-1,1]:
			display_case(sign_x*(half-.77),-7.3-3.41*j,type,1)
	if type==1:
		for i in range(2):
			var x:=(-1. if i==0 else 1.)*(half-1.36)
			box(x-.92,0,-18.66,.095,2.25,2.,c)
			box(x,1.94,-17.62,1.8,.16,.092,BRONZE)
			box(x+.51,.17,-17.62,.8,1.77,.085,c)
			hit(x-.92,0,-18.66,.095,2.25,2.)
	if w>=8.7:
		for j in 2:display_case(0,-8.2-j*5.,type,idx%2)
	if word=="PINE RX":
		partition(0,-15.,w-3.,.72,TEAL,1.08)
		medical_box(0,1.08,-15.)
		medical_box(1.15,1.08,-15.)
		chair_at(-1.,-16.,TEAL)

func shops_along_gallery() -> void:
	for f in 2:
		level=f
		for wing in 2:
			for rear in 2:
				var row:=f*2+wing+rear*4
				var names:Array=BRANDS[row]
				var x:=65. if wing==0 else 215.
				for j in names.size():
					var w:float=[8.,9.,10.,9.,8.,8.,10.,9.,9.][j] if names.size()==9 else 20.
					origin(x+.5*w,61. if rear==0 else 95.,rear*2)
					shop_unit(w,names[j],j+row,row)
					x+=w
				origin()
				partition(145. if wing==0 else 295.,48. if rear==0 else 108.,.15,26.)
	level=0
	origin()
