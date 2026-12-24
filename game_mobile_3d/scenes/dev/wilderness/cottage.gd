extends "res://scenes/dev/wilderness/joinery_uv.gd"
## All joinery is dimensioned in metres. Face frames have local +Z facing out.
const POST="583727"
const END="93613b"
const LATH="885332"
const OAK="aa7141"
const FIR="704329"
const IRON="393235"
const SHADE="2c2524"
const LIGHT="ffdc65"
const WOOD=["a36a3c","925d37","8c5834","975e36","99623b","ab7144"]
const LIME=["e6ddd0","f0e9dc","ded5c8","e6ddd0","ece5d8"]
const STONE=["9a9287","aaa299","837e78","948d84","b7aea0"]
const SLATE=["413941","51484a","453f43","4e4546","393339","494248","54494b"]
const FLUES=[Vector3(2.26,7.78,1.53),Vector3(2.92,8.18,1.53),Vector3(-4.37,7.14,-.76)]
var frame:=Transform3D.IDENTITY
var lamps:Array[Vector3]=[]
var finish:=0
var atlas_material:ShaderMaterial
var surfaces:Array[MeshInstance3D]=[]

func set_finish(index:int)->void:
	if not atlas_material:return
	finish=index
	atlas_material.set_shader_parameter("inspect",maxi(0,index-1))
	for surface in surfaces:surface.material_override=mat if index==0 else atlas_material

func use_atlas(atlas:Texture2D)->void:
	if not atlas or atlas.get_size()!=Vector2(128,128):return
	atlas_material=ShaderMaterial.new()
	atlas_material.shader=preload("res://scenes/dev/wilderness/joinery.gdshader")
	atlas_material.set_shader_parameter("atlas",atlas)
	for surface in world.find_children("*","MeshInstance3D",true,false):
		if surface.material_override==mat:surfaces.append(surface)
	set_finish(1)

func assign_tiles()->void:
	for hue in WOOD+[POST,FIR,LATH,END,OAK,"633f33"]:tile_map[hue]=TIMBER
	for hue in LIME:tile_map[hue]=PLASTER
	for hue in STONE+SLATE+["85796b","908577","b3a493","8a7970","968e7d","c4b7a0","312932","655b59"]:tile_map[hue]=STONE_TILE
	tile_map["8e5340"]=FIRED
	tile_map["c9915b"]=RINGS
	tile_map["c98b56"]=RINGS

func pick(colors:Array)->String:
	return colors[rng.randi_range(0,colors.size()-1)]

func block(p:Vector3,s:Vector3,col:Color,rot:=Basis.IDENTITY,edge:=0.)->void:
	super.block(frame*p,s,col,frame.basis*rot,edge)

func hit(x,y,z,w,h,d,slope:=0.)->void:
	var p:=frame*Vector3(x,y,z)
	var s:Vector3=(frame.basis*Vector3(w,h,d)).abs()
	super.hit(p.x,p.y,p.z,s.x,h,s.z,slope)

func build()->Node3D:
	assign_tiles()
	rng.seed=892435
	world=Node3D.new()
	world.name="Hearth"
	var solids:=StaticBody3D.new()
	solids.name="Solids"
	world.add_child(solids)
	var paint:=ShaderMaterial.new()
	paint.shader=preload("res://scenes/dev/wilderness/hearth.gdshader")
	mat=paint
	batch("Plinth")
	box(0,-.3,0,10.96,1.89,7.46,"85796b")
	box(0,1.59,0,10.94,2.75,7.44,POST)
	hit(0,-.24,0,11.18,4.65,7.68)
	for face in 4:
		batch(["South","East","North","West"][face])
		var basis:=Basis(UP,face*PI*.5)
		var gable:=face%2==1
		frame=Transform3D(basis,basis.z*(5.5 if gable else 3.75))
		wall(7.5 if gable else 11.,face)
		match face:
			0:
				window(-2.34,1.23,false)
				window(2.72,1.49,true)
				ladder(-2.1)
				logs(-4.11,.54,1.68,4)
				for s in [-1.,1.]:
					var x:float=-2.34+s*.51
					box(x,1.78,.3,.123,.44,.41,FIR)
					rod(Vector3(x,1.74,.11),Vector3(x,2.11,.53),.11,Color(POST))
				for i in 3:box(-2.34,2.02,.49+i*.167,1.91,.105,.16,pick(WOOD))
				for j in 3:
					box(-1.07+.105*j,2.97,.14,.086,.48,.1,FIR)
				for y in [2.86,3.18,3.5]:box(-.965,y,.194,.48,.084,.09,OAK)
				crate(1.92,.51,.78)
				barrel(2.94,.59)
				crate(3.82,.58,.71)
				lamp(-.51,3.51)
			1:
				entrance()
				for side in [-1.,1.]:
					var x:float=side*2.47
					box(x,2.85,.19,.61,.76,.19,POST)
					box(x,2.94,.297,.48,.57,.044,"342c2b")
					box(x,2.94,.32,.059,.57,.064,OAK)
					box(x,2.79,.24,.78,.102,.41,END)
			2:
				window(-2.54,1.59,true)
				window(2.63,1.18,false)
				woodshed()
			3:
				window(.48,1.35,true)
				box(-2.2,.02,.058,1.57,2.92,.14,SHADE)
				for i in 8:box(-2.86+i*.19,.04,.16,.182,2.83,.13,pick(WOOD))
				for y in [.43,2.44]:box(-2.2,y,.25,1.59,.12,.085,FIR)
				rod(Vector3(-2.9,.49,.26),Vector3(-1.5,2.45,.26),.116,Color(FIR))
				lamp(-1.29,3.21)
				barrel(2.6,.47)
				crate(1.72,.48,.78)
	frame=Transform3D.IDENTITY
	batch("Slate")
	roof_tiles()
	batch("Stack")
	for p in FLUES:chimney(p)
	batch("Yard")
	yard()
	flush()
	return world

func wall(w:float,face:int)->void:
	# Broken limewash along the sill and splash line. Slight relief for the joints.
	for row in 4:
		var x:float=-w*.5
		while x<w*.5-.01:
			var span:=minf(w*.5-x,rng.randi_range(2,5)*.25)
			var wear:=.49+.31*cos(1.9*x+face*1.5)-.123*row
			var stone:=rng.randf()<wear or row==0
			box(x+span*.5,row*.4-.014,0,span-.002,.401,rng.randf_range(.11,.17),pick(STONE if stone else LIME),.016)
			x+=span
	box(0,1.56,.02,w+.12,.19,.22,FIR)
	for row in 10:
		var x:float=-w*.5
		while x<w*.5-.01:
			var span:=minf(w*.5-x,rng.randi_range(3,9)*.5)
			box(x+span*.5,1.74+row*.249,.001,span-.005,.24,rng.randf_range(.128,.172),pick(WOOD),.012)
			x+=span
	for dx in [-1.,1.]:
		var x:float=dx*(w*.5-.058)
		box(x,1.52,.05,.27,2.78,.29,POST)
		for j in 5:box(x,1.79+j*.49,.19,.26,.204,.105,END,.018)
		for j in 3:box(x,.06+j*.5,.014,.31,.45,.24,pick(STONE))
		for i in 14:
			var qx:float=x-dx*rng.randf_range(.028,1.23)
			var qy:=floorf(rng.randf_range(.0,.74)*10.)*.1
			box(qx,qy,.093,.095*rng.randi_range(1,3),.101,.043,pick(["958e7d","9b9b80","b6af9e","767345"]))
	box(0,3.96,.07,w+.17,.29,.31,POST)
	if face%2==1:
		for row in 10:
			var width:=7.67-.76*row
			box(0,4.22+row*.245,.0,width,.257,.22,pick(WOOD))
		box(0,4.41,.14,.2,1.95,.18,FIR)
		for s in [-1.,1.]:
			rod(Vector3(0,5.92,.16),Vector3(s*2.58,4.29,.16),.186,Color(POST))
			for x in [0.,1.62,2.81]:
				box(x*s,4.23+floorf((3.6-x)/.46)*.245,.42,.31,.26,.96,FIR)
		box(0,4.26,.18,6.55,.22,.34,FIR)
	else:
		for x in [-.31,4.67,-4.72]:
			box(x,1.69,.088,.21,2.35,.19,FIR)
		for j in 10:
			var x:float=-5.06+j*1.125
			box(x,3.93,.48,.22,.26,1.07,POST)
			tile_override=RINGS
			box(x,3.96,1.026,.17,.16,.036,END)
			tile_override=PLAIN
			if j%3==0:rod(Vector3(x,3.39,.17),Vector3(x,4.01,.89),.151,Color(FIR))
	for x in [-w*.25,w*.25]:
		box(x,.41,.103,.72,.53,.08,POST)
		box(x,.48,.15,.64,.39,.03,"242329")
		for j in [-1,0,1]:box(x+j*.16,.48,.181,.046,.4,.04,IRON)
		box(x,.935,.117,.82,.097,.21,pick(STONE))

func window(x:float,w:float,blooms:bool)->void:
	box(x,2.21,.11,w+.21,1.49,.09,POST)
	box(x,2.29,.163,w,1.33,.046,"232327")
	for s in [-1.,1.]:
		var a:float=x+s*w*.25
		box(a,2.35,.205,w*.5-.092,1.19,.035,"443a30" if s<0 else "323539")
		box(a,3.12,.23,w*.5-.095,.43,.024,"444644")
		box(x+s*w*.5,2.21,.225,.11,1.44,.24,END)
		var sx:float=x+s*(w*.5+.354)
		box(sx,2.22,.163,.5,1.42,.13,FIR)
		for j in 8:box(sx,2.28+.165*j,.243,.44,.14,.062,pick(WOOD))
		for y in [2.42,3.39]:box(sx,y,.289,.48,.064,.04,IRON)
	box(x,2.31,.24,.079,1.24,.095,LATH)
	box(x,3.11,.25,w,.075,.098,LATH)
	box(x,3.64,.202,w+.43,.154,.42,POST)
	box(x,2.13,.224,w+.43,.14,.43,OAK)
	if not blooms:return
	box(x,1.86,.506,w+.116,.32,.422,FIR)
	for j in 2:box(x,1.9+.217*j,.728,w+.19,.069,.044,OAK)
	for i in 9:
		var xx:=x+w*(i-4)*.112
		var h:=rng.randf_range(.14,.39)
		box(xx,2.17,.54,.05,h,.053,"467130")
		box(xx,2.18,.6,.156,.17,.18,pick(["627a2f","788c35","43602b"]))
		box(xx,2.16+h,.55,.115,.113,.124,pick(["be3430","dc4930","ed8861"]),.022)

func lamp(x:float,y:float)->void:
	box(x,y+.3,.32,.109,.095,.68,IRON)
	box(x,y+.12,.61,.055,.26,.06,IRON)
	box(x,y-.26,.6,.245,.29,.25,LIGHT)
	for dx in [-.115,.115]:
		for dz in [-.115,.115]:box(x+dx,y-.26,.6+dz,.034,.29,.034,IRON)
	for v in [y-.318,y+.03]:box(x,v,.6,.308,.055,.31,IRON)
	lamps.append(frame*Vector3(x,y-.14,.8))

func ladder(x:float)->void:
	for s in [-.33,.33]:
		rod(Vector3(x+s,0,1.68),Vector3(x+s,3.52,.42),.086,Color(FIR))
	for j in 12:
		var t:float=(j+.68)/12.
		box(x,3.52*t,1.71-1.26*t,.74,.072,.108,OAK)
	hit(x,0,.91,.68,2.6,1.39)

func roof_tiles()->void:
	for s in [-1.,1.]:
		for row in 10:
			var h:=4.156+row*.245
			var z:float=(4.372-row*.46)*s
			box(0,h-.1,z,12.72,.304,.519,"312932")
			var x:float=-6.4
			for tile in 18:
				if x>=6.39:break
				var width:=minf(6.4-x,.425 if tile==0 and row%2 else .85)
				var patch:=((row in [3,4] and x> -2.7 and x<.62) or (row in [7,8] and x> -1.2 and x<2.5) or (row==1 and x>4.1))
				if patch:tile_override=THATCH
				box(x+width*.5,h-.016,z,width-.009,.313+rng.randf_range(-.012,.017),.509,pick(WOOD if patch else SLATE),.023)
				tile_override=PLAIN
				if patch:box(x+width*.5,h+.098,z+s*.256,width-.014,.038,.024,FIR)
				x+=width
			for end in [-1.,1.]:
				box(end*6.41,h-.083,z,.272,.401,.51,pick(SLATE),.023)
				box(end*6.25,h-.229,z,.23,.154,.47,POST)
			hit(0,h-.119,z,13.,.43,.52)
	for j in 16:
		box(-6.+.8*j,6.58,0,.793,.248,.49,OAK if j in [1,2,3,4] else pick(SLATE),.025)
	for x in [-4.65,-1.26,2.67,5.1]:
		for s in [-1.,1.]:
			for i in 3:
				box(x+.3*i,4.185,4.635*s,.25,.16,.12,pick(SLATE),.022)
			box(x+.32,4.34,s*4.632,.91,.093,.138,"655b59")
	box(2.59,5.93,1.53,1.69,.46,1.08,"908577")
	box(2.59,6.38,1.53,1.43,.23,.86,"b3a493")
	box(2.59,6.59,1.53,1.37,.13,.75,"8a7970")

func chimney(p:Vector3)->void:
	var h:=5.52
	while h<p.y-.22:
		var d:=minf(p.y-.22-h,.32)
		box(p.x,h,p.z,.54,d,.54,pick(LIME if rng.randf()>.37 else STONE),.014)
		h+=d
	box(p.x,p.y-.24,p.z,.61,.15,.62,"8e5340")
	box(p.x,p.y-.09,p.z,.49,.09,.49,"633f33")
	box(p.x,p.y,p.z,.32,.01,.32,IRON)

func entrance()->void:
	box(0,1.61,.159,1.42,2.39,.17,POST)
	hit(0,1.67,.196,1.46,2.38,.359)
	for j in 6:box(-.47+j*.188,1.67,.26,.181,2.15,.1,pick(WOOD))
	for y in [1.91,3.49]:
		box(-.37,y,.327,.39,.087,.055,IRON)
	box(.4,2.56,.35,.102,.213,.11,IRON)
	for s in [-1.,1.]:
		box(s*.69,1.63,.25,.151,2.22,.26,OAK)
		box(s*1.43,1.62,1.42,.189,2.56,.19,POST)
		rod(Vector3(s*1.43,3.44,1.42),Vector3(s*.806,4.12,1.42),.119,Color(OAK))
		box(s*1.43,2.54,.8,.15,.12,1.32,END)
		hit(s*1.43,1.61,.82,.18,1.15,1.41)
		for i in 4:box(s*1.43,1.68,.41+i*.249,.095,.89,.095,FIR)
	for row in 4:box(0,4.01+.14*row,1.76-.5*row,3.41,.17,.55,pick(SLATE))
	box(0,1.45,.86,3.08,.227,1.76,FIR)
	box(0,0,.81,2.83,1.45,1.64,"968e7d")
	hit(0,0,.863,2.99,1.67,1.73)
	for j in 10:
		var y:float=1.67-.167*j
		var z:=1.916+j*.36
		box(0,0,z,2.46,y-.09,.36,pick(STONE))
		box(0,y-.099,z,2.52,.099,.363,"c4b7a0",.019)
	# Continuous contact under the individual treads keeps the stride smooth.
	var ramp:=CollisionShape3D.new()
	ramp.shape=BoxShape3D.new()
	ramp.shape.size=Vector3(Vector2(3.6,1.67).length(),.17,2.46)
	ramp.rotation.z=-atan2(1.67,3.6)
	ramp.position=Vector3(9.036,.765,0.)
	world.get_node("Solids").add_child(ramp)
	for side in [-1.,1.]:
		var dx:float=1.186*side
		for j in [0,4,9]:
			var y:float=1.67-.167*j
			box(dx,y-.072,1.916+j*.36,.128,1.034,.13,POST)
			box(dx,y+.93,1.916+j*.36,.16,.06,.16,OAK)
			hit(dx,y-.161,1.916+j*.36,.12,1.12,.133)
		rod(Vector3(dx,2.55,1.42),Vector3(dx,1.025,5.21),.131,Color(END))
		rod(Vector3(dx,2.116,1.73),Vector3(dx,.606,5.21),.073,Color(FIR))
	lamp(-.994,3.48)
	crate(2.13,.69,.94)
	barrel(-2.49,.68)

func crate(x:float,z:float,k:float)->void:
	box(x,0,z,k,.89*k,k,OAK)
	for j in 6:box(x+(j-2.5)*k/6.,.07,z+k*.5,.15*k,.73*k,.04,pick(WOOD))
	for y in [.06,.79]:box(x,y*k,z,k*1.06,.097*k,k*1.09,FIR)
	rod(Vector3(x-.43*k,.13*k,z+.56*k),Vector3(x+.43*k,.81*k,z+.56*k),.087,Color(FIR))
	hit(x,0,z,k,.89*k,k)

func barrel(x:float,z:float)->void:
	for i in 4:
		block(Vector3(x,.51,z),Vector3(.316,.99,.765),Color(pick(WOOD)),Basis(UP,PI*i/4.))
		for y in [.14,.75,.96]:block(Vector3(x,y,z),Vector3(.333,.074,.804),Color(IRON),Basis(UP,PI*i/4.))
	hit(x,0,z,.77,1.,.77)

func logs(x:float,z:float,width:float,rows:int)->void:
	for j in rows:
		for i in floori(width/.265)-j%2:
			var xx:=x-width*.5+.14+i*.268+.125*(j%2)
			var y:=.024+j*.225
			var d:=rng.randf_range(.73,.89)
			box(xx,y,z,.26,.216,d,pick([POST,FIR,LATH]),.068)
			tile_override=RINGS
			box(xx,y+.027,z+d*.5,.2,.165,.022,pick([OAK,"c9915b",END]),.054)
			box(xx,y+.075,z+d*.5+.013,.089,.068,.016,LATH)
			tile_override=PLAIN
	hit(x,0,z,width,.22*rows,.87)

func woodshed()->void:
	for x in [-1.85,1.85]:
		box(x,0,1.71,.204,2.78,.21,FIR)
		hit(x,0,1.71,.2,2.74,.2)
	for j in 5:
		box(0,2.64+j*.183,2.04-j*.445,4.25,.23,.49,pick(SLATE))
	logs(.03,.74,3.12,9)
	logs(.42,1.62,2.36,4)
	barrel(-3.21,.76)

func yard()->void:
	# Split rails, sawing block, axe and a rest beside the house.
	# Washing line between the west fence and the woodshed.
	for x in [-9.7,-4.6]:
		box(x,-.04,-6.63,.127,2.37,.127,END)
		hit(x,0,-6.63,.137,2.33,.137)
	for i in 9:
		var x:float=-9.7+i*.5667
		var y:=2.187-.19*sin(i*PI/9.)
		rod(Vector3(x,y,-6.63),Vector3(x+.5667,2.187-.19*sin((i+1)*PI/9.),-6.63),.029,Color(FIR))
		if i not in [1,2,4,6,7]:continue
		var h:=.748 if i<4 else 1.14
		var hue:String="8ca3af" if i<4 else "c18055" if i==4 else "eddfba"
		box(x+.281,y-h,-6.63,.493,h,.038,hue)
		box(x+.281,y-h+.076,-6.63,.493,.059,.048,FIR if i==4 else "dbd2bf")
		for offset in [.084,.44]:box(x+offset,y-.06,-6.63,.05,.13,.069,END)
	for x in [-5.65,-4.1]:
		for z in [5.53,5.91]:box(x,0,z,.13,.49,.13,FIR)
		box(x,.46,5.56,.109,.53,.11,FIR)
	for j in 3:box(-4.87,.465,5.56+j*.18,1.91,.083,.173,pick(WOOD))
	for y in [.68,.88]:box(-4.87,y,5.56,1.89,.15,.076,END)
	hit(-4.87,0,5.75,1.92,.84,.56)
	post(6.88,0,5.42,.426,.59,FIR)
	post(6.88,.59,5.42,.357,.025,"c98b56")
	hit(6.88,0,5.42,.79,.63,.8)
	rod(Vector3(6.81,.62,5.41),Vector3(7.45,1.13,5.41),.062,Color(OAK))
	block(Vector3(6.84,.716,5.41),Vector3(.15,.32,.102),Color(IRON),Basis(Vector3.BACK,.61))
	for s in [-1.,1.]:
		for i in 5:
			var x:float=s*11.4
			var z:float=-10.4+i*3.5-(1.8 if s>0 else 0.)
			box(x,-.12,z,.206,1.38,.22,FIR)
			box(x,1.23,z,.226,.07,.245,OAK)
			if i==4 or (s>0 and i==3):continue
			for y in [.45,.91]:box(x,y,z+1.75,.114,.147,3.52,END)
			hit(x,0,z+1.75,.23,1.26,3.5)
		hit(s*11.4,0,1.8 if s>0 else 3.6,.26,1.37,.25)
