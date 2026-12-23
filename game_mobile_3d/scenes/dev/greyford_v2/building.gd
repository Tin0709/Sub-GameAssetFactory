extends "res://scenes/dev/greyford_v2/high_street.gd"
## Local origin at the middle of the finished floor. The approach is +Z.
## Reuse geometry and collision shapes per plan. Never scale furnishings or doors.
const SIDING=["bbceb2","e3bc87","96b2b8","d6c7b0","ba7862","91aa91","ccb078","9ea4ba"]
const SLATE=["49434a","6a4840","46535b","565b50"]
const ACCENTS=["226554","923e36","355876","985c30","565263","44674f"]
func make(key:String,w:float,d:float,v:int) -> Node3D:
	kind=key
	variant=v
	domestic=kind in ["HOUSE","CABIN","RANGER","MOTEL"]
	hall=kind in ["AUTO","MILL","DEPOT","FIRE","FREIGHT","POWER","CIDER","BARN"]
	half_w=w*.5
	half_d=d*.5
	eaves=3.04 if domestic else (5.8 if hall else 4.12)
	duplex=kind in SHOPS
	if duplex:eaves=LEVEL
	paint=SIDING[v%8] if domestic else ("a6a29a" if hall else ["e7cfa4","bb7761","e4d8bf"][v%3])
	accent=ACCENTS[v%6]
	rng.seed=417+v
	world=Node3D.new()
	world.name=kind
	var body:=StaticBody3D.new()
	body.name="Solids"
	world.add_child(body)
	mat=ShaderMaterial.new()
	mat.shader=Weathered
	mat.set_shader_parameter("fade",1.)
	start("Floor")
	box(0,-.012,0,w,.032,d,"936548" if domestic else "a3a09b")
	var rows:=ceili(d/(.32 if domestic else 1.15))
	for i in rows:
		box(0,.018,(i+.5)*d/rows-half_d,w-.12,.009,d/rows-.009,shade(Color("bb885a" if domestic else ("8a8580" if hall else "d5c4a9")),rng.randf_range(.91,1.07)))
	start("Interiors")
	if domestic:household()
	elif hall:workshop()
	elif kind in ["CLINIC","SCHOOL","DENTAL","HOTEL"]:wings()
	elif duplex:high_street_shop()
	else:business()
	trace_of_use()
	visit("front",0,half_d-.88)
	visit("rear",0,-half_d+.88)
	world.set_meta("destinations",visits)
	if not partitions.is_empty():
		start("Partition")
		close_walls(eaves,"e5d3b8" if domestic else "d9d6c7")
	world.set_meta("interior_solids",body.get_child_count())
	for side in [-1,1]:
		start("West" if side<0 else "East")
		var sx:float=(half_w-.1)*side
		finish=FinishType.WALL
		barrier(sx,0,0,.2,eaves,d,paint)
		finish=FinishType.PLAIN
		box(sx,0,0,.3,.26,d,"887765")
		if domestic:
			for j in 11:box(sx+side*.106,.31+.24*j,0,.025,.036,d,shade(Color(paint),.86))
		else:
			for j in range(1,int(d),4):box(sx+side*.13,0,j-half_d,.19,eaves,.27,accent)
		if not domestic:
			var side_x:float=sx+side*.29
			var meter_z:float=(half_d-2.26)*side
			# A pair of surface conduits, a meter bank and louvres near the back of the building.
			for j in 2:
				var feed_z:float=meter_z+j*.26
				box(side_x,0,feed_z,.092,eaves,.092,STEEL)
				for n in 3:box(side_x,.48+1.49*n,feed_z,.142,.079,.144,FRAME)
				box(side_x,1.04+j*.21,feed_z-.32,.27,.584,.464,"83887c",.022)
				box(side_x+side*.14,1.38+j*.21,feed_z-.32,.063,.174,.23,FRAME)
			for j in (3 if hall else 1):
				var vent_z:float=-half_d+3.26+3.6*j
				box(side_x,eaves-1.31,vent_z,.116,.88,1.63,FRAME)
				for k in 5:box(side_x+side*.091,eaves-1.199+k*.145,vent_z,.126,.078,1.49,STEEL)
		box(sx+side*.17,0,half_d-.37,.116,eaves,.125,STEEL)
	elevation(false)
	elevation(true)
	if duplex:
		loft()
		eaves=LEVEL+3.16
	start("Roof")
	roofscape()
	flush()
	Contact.bake(world,Weathered)
	return world

func elevation(main:bool) -> void:
	start("South" if main else "North")
	var z:=half_d if main else -half_d
	var n:=1. if main else -1.
	var bay:=hall and main
	var opening:=4.4 if bay else (1.22 if domestic or not main else 2.06)
	var top:=4.35 if bay else 2.38
	finish=FinishType.WALL
	barrier(0,top,z,opening,eaves-top,.21,paint)
	finish=FinishType.PLAIN
	for side in [-1,1]:
		var sx:float=side*(opening*.5+.06)
		box(sx,0,z,.119,top,.29,accent)
		var span:=half_w-opening*.5
		var mid:float=side*(opening*.5+span*.5)
		var win:=minf(span-1.1,2.34 if domestic else 4.7)
		var sill:=.91 if domestic else (2.35 if hall else .65)
		var header:=2.47 if domestic else (4.06 if hall else 2.92)
		# Privacy glass at washrooms and clear space above cookers, cabinets and boards.
		if domestic and side>0:
			sill=1.74
		if not main and kind in ["DINER","CAFE","PIES","SCHOOL","MART","PHARMA","POST","TOOLS","BANK","CINEMA"]:
			sill=2.42
			header=3.53
		elif kind in ["HOTEL","CLINIC","DENTAL","POLICE"]:sill=1.52
		var gap:=header-sill
		hit(mid,0,z,span,eaves,.215)
		finish=FinishType.WALL
		box(mid,0,z,span,sill,.21,paint)
		box(mid,header,z,span,eaves-header,.21,paint)
		for s in [-1,1]:
			box(mid+s*(win+span)*.25,sill,z,(span-win)*.5,gap,.21,paint)
			box(mid+s*win*.5,sill,z,.1,gap,.26,accent)
		finish=FinishType.PLAIN
		var panes:=ceili(win/.86)
		for j in range(1,panes):box(mid-win*.5+win*j/panes,sill,z,.057,gap,.16,FRAME)
		for y in [sill,header,header-.42]:box(mid,y,z,win+.18,.08,.29,IVORY if domestic else FRAME)
		box(mid,sill-.08,z,win+.36,.11,.45,"bfac91",.018)
		box(mid,0,z,span,.24,.29,"837568")
		if (variant+side+(0 if main else 1))%3==0:
			for j in 2:
				block(Vector3(mid,sill+.32+j*.58,z+n*(.23+.07*j)),Vector3(win+.29,.215,.067),Color(PINE),Basis(Vector3.BACK,.12-j*.27))
		if domestic:
			for s in [-1,1]:
				box(mid+s*(win*.5+.28),sill,z+n*.14,.36,gap,.09,accent)
				for j in 5:box(mid+s*(win*.5+.28),sill+gap*(.065+j*.197),z+n*.197,.32,.048,.035,FRAME)
		if main and duplex:
			broken_panes(mid,sill+.078,z+.04,win,gap-.14,panes,variant+side)
			trailing_ivy(side*(half_w-.15),eaves-.02,z+.22,3.12 if side==1 else 2.37)
		elif main and side==1:ivy(Vector3(half_w-.3,eaves-.14,z+.18),6+variant%7)
		if main and side==-1:
			box(sx-.27,1.87,z+.2,.22,.36,.18,FRAME,.02)
			box(sx-.27,1.92,z+.29,.16,.23,.038,GLOW if variant%4==0 else CREAM)
	if main and kind in ["CLINIC","PHARMA","DENTAL"]:
		box(-half_w+.78,3.,z+.32,.34,.86,.14,RED)
		box(-half_w+.78,3.26,z+.33,.87,.34,.15,RED)
	if domestic or not main:
		box(0,top,z,opening+.22,.134,.32,accent)
		# Door leaf folded back against the wall on the outside.
		box(opening,.03,z+n*.23,opening-.12,top-.04,.09,accent,.014)
		for y in [.24,1.22]:box(opening,y,z+n*.29,opening-.37,.84,.04,shade(Color(accent),1.2))
		box(opening*1.34,1.,z+n*.34,.1,.11,.1,BRASS)
		if main:
			veranda(z)
			box(0,.028,z+.56,1.19,.019,.63,"775340")
			pot(-1.08,.02,z+.66,.93)
		return
	if hall:
		for side in [-1,1]:
			for i in 7:box(side*2.31,i*.23,z+.17,.22,.218,.08,"dec054" if i%2 else BLACK)
		for j in 4:box(0,top-.06*j,z,opening,.054,.24,STEEL)
	else:
		finish=FinishType.AWNING
		block(Vector3(0,2.99,z+.57),Vector3(half_w*1.94,.117,1.42),Color(accent),Basis(Vector3.RIGHT,.19))
		if duplex:
			for j in int(half_w*8):
				var drape:=.17+.034*sin(j*2.34)+(.22 if j%13==2 else 0.)+(.13 if j%7==4 else 0.)
				if (j+variant)%17!=3:box(-half_w+.125+.25*j,2.90-drape,z+1.245,.249,drape,.081,accent)
		else:
			for j in int(half_w*2):box(-half_w+.5+j,2.728,z+1.245,.98,.16,.081,accent if j%2 or variant%2 else IVORY)
		finish=FinishType.PLAIN
	var sign_y:=eaves-(1.02 if kind in ["BARN","CIDER","MILL","CHAPEL"] else .63)
	box(0,sign_y-.51,z+.16,minf(half_w*1.8,kind.length()*.64+1.7),1.02,.23,accent,.04)
	letters(kind,0,sign_y-.337,z+.286,.137,IVORY)

func letters(word:String,x,y,z,unit,c) -> void:
	var extra:={"Y":[5,5,2,2,2],"B":[6,5,6,5,6],"W":[5,5,5,7,5],"G":[7,4,5,5,7]}
	var cols:=0
	for ch in word:cols+=6 if ch=="M" else (5 if ch=="N" else 4)
	var cursor:float=x-(cols-2)*.5*unit
	for ch in word:
		var width:=5 if ch=="M" else (4 if ch=="N" else 3)
		var glyph:Array=FONT.get(ch,extra.get(ch,[]))
		for j in glyph.size():
			for i in width:
				if glyph[j] & (1<<(width-1-i)):box(cursor+i*unit,y+(4-j)*unit,z,unit,unit,.035,c)
		cursor+=(width+1)*unit

func roofscape() -> void:
	var h:=eaves
	if hall:
		for j in range(-int(half_d)+1,int(half_d),4):box(0,eaves-.33,j,half_w*2,.31,.22,FRAME)
	if domestic or kind in ["BARN","CIDER","CHAPEL","MILL"]:
		var pitch:=.38 if domestic else .28
		var r:=(half_d+.54)/cos(pitch)
		for s in [-1,1]:
			var rot:=Basis(Vector3.RIGHT,pitch*s)
			var center:=Vector3(0,h+(half_d-.54)*tan(pitch)*.5,s*(half_d+.54)*.5)
			block(center,Vector3(half_w*2+.94,.21,r),Color(SLATE[variant%4]),rot)
			for i in ceili(r/.43):
				block(center+rot.y*.112+rot.z*(i*.43-r*.5+.1),Vector3(half_w*2+.96,.042,.07),Color("39383a"),rot)
			var x:float=s*(half_w-.1)
			tri(Vector3(x,h,-half_d*s),Vector3(x,h+tan(pitch)*half_d,0),Vector3(x,h,half_d*s),Color(paint))
			box(0,h-.29,s*(half_d+.53),half_w*2+.95,.215,.1,IVORY)
		box(0,h+tan(pitch)*half_d,0,half_w*2+1,.216,.29,"494144")
		box(-half_w*.64,h,-1,.81,tan(pitch)*half_d+.76,.77,"955445")
		box(-half_w*.64,h+tan(pitch)*half_d+.76,-1,.96,.2,.9,FRAME)
		if kind=="HOUSE" and variant in [1,2,4,6,7]:attic(pitch)
		if kind=="CHAPEL":
			box(0,h,half_d-2,3,6.5,3,IVORY)
			for j in 12:box(0,h+6.5+j*.41,half_d-2,3.4-j*.27,.42,3.4-j*.27,SLATE[2])
			box(0,h+11,half_d-2,.15,1.8,.15,FRAME)
			box(0,h+12.1,half_d-2,1,.15,.15,FRAME)
	else:
		finish=FinishType.ROOF
		box(0,h-.13,0,2*half_w,.2,half_d*2,"77716a")
		finish=FinishType.STONE
		for s in [-1,1]:
			box(s*half_w,h,0,.27,.27,2*half_d+.22,"bdafa0")
			box(0,h,s*half_d,half_w*2,.28,.28,"bdafa0")
		finish=FinishType.PLAIN
		# Roof access hatch, raised ductwork and extractor stacks, varied by trade.
		if duplex or hall or kind in ["HOTEL","DINER","SCHOOL","CLINIC","MART","CAFE"]:
			var hx:=half_w-2.21
			var hz:=-half_d+2.81 if duplex else half_d-2.81
			box(hx,h+.066,hz,1.67,.258,1.98,FRAME)
			box(hx,h+.321,hz,1.74,.092,2.05,"9a9587",.058)
			box(hx,h+.412,hz-.76,.49,.092,.116,FRAME)
			var run:=half_d+1.42
			box(-half_w+2,h+.072,-half_d+2.+run*.5,.47,.416,run,STEEL)
			for j in ceili(run/1.16):box(-half_w+2,h+.071,-half_d+2.+1.16*j,.53,.454,.099,FRAME)
			box(-half_w+2,h+.073,-half_d+2.+run,1.128,.667,1.09,FRAME)
			post(-half_w+2,h+.74,-half_d+2.+run,.39,.57,STEEL)
			post(-half_w+2,h+1.31,-half_d+2.+run,.59,.136,"484444",.43)
			if variant%2==1:
				for j in 2:
					post(hx-j*1.14,h+.041,-half_d+2.16,.299,.854,STEEL)
					post(hx-j*1.14,h+.895,-half_d+2.16,.49,.166,FRAME,.328)
		for j in (1 if duplex and variant%3 else 2):
			box(-half_w+2+j*2.6,h,-half_d+2,2,1.2,1.42,"a99d8c",.04)
			for i in 6:box(-half_w+2+j*2.6,h+.27+i*.138,-half_d+2.72,1.57,.083,.099,FRAME)


func veranda(z:float) -> void:
	var west:=-half_w+.64 if variant in [2,4,7] else -1.52
	var east:=half_w-.64 if variant in [1,4,5,6,7] else 1.52
	var span:=east-west
	var mid:=(east+west)*.5
	var depth:=2.38 if span>4. else 1.46
	var col:String=SLATE[variant%4]
	var rail:=z+depth-.22
	block(Vector3(mid,2.659,z+depth*.5),Vector3(span+.51,.163,depth+.19),Color(col),Basis(Vector3.RIGHT,.123))
	box(mid,2.423,z+depth+.072,span+.53,.177,.116,IVORY)
	for j in ceili(span/.593)+1:
		var x:=west+j*span/ceili(span/.593)
		block(Vector3(x,2.749,z+depth*.5),Vector3(.043,.034,depth+.23),Color(FRAME),Basis(Vector3.RIGHT,.123))
	for x in [west,east]:
		barrier(x,0,rail,.166,2.53,.166,IVORY)
		box(x,.018,rail,.31,.58,.31,"90715c")
		box(x,.595,rail,.347,.088,.347,"dac7af")
		var side:=signf(x)
		rod(Vector3(x,1.88,rail),Vector3(x-side*.58,2.46,rail),.092,Color(IVORY))
		if absf(x)<3:continue
		var width:=absf(x)-1.42
		var centre:float=x-side*width*.5
		for j in 10:
			box(centre,.008,z+.157+j*.229,width,.046,.223,shade(Color("9e7050"),.95+.047*(j%3)))
		barrier(centre,.81,rail,width,.093,.132,accent)
		hit(centre,.03,rail,width,.78,.083)
		for j in int(width/.287):box(x-side*(j+1)*.28,.062,rail,.065,.755,.069,IVORY)
		if variant in [1,4,6]:
			facing(centre,.62+z,2,bench_row.bind(0.,0.,2.31,PINE))
			pot(centre+side*1.77,.06,z+.76,.94)
		else:
			freight_box(centre+side*1.53,z+.9,.79,2)
			freight_box(centre+side*.67,z+.88,.77,1,true)
			chair_at(centre-side*.78,z+.74,accent)
		box(centre,.52,rail+.207,2.01,.28,.344,PINE)
		for j in 8:
			box(centre-.81+j*.23,.8,rail+.193,.258,.19+.072*(j%3),.31,LEAF[j%3])
			if j%2:box(centre-.81+j*.23,1.06,rail+.19,.141,.152,.134,["f9c459",IVORY,RED][j%3])

func attic(pitch:float) -> void:
	var centers:=[-half_w*.51,half_w*.51] if variant in [1,4] else [half_w*.32]
	for x in centers:
		var face:=half_d*.65
		var sill:=eaves+(half_d-face)*tan(pitch)
		var cap:=sill+1.51
		box(x,sill,face-1.76,2.61,1.51,3.53,paint)
		box(x,sill+.296,face+.01,1.73,1.004,.066,"35434b")
		for dx in [-.87,0.,.87]:box(x+dx,sill+.26,face+.069,.074,1.08,.097,IVORY)
		for y in [.25,.78,1.29]:box(x,sill+y,face+.072,1.85,.072,.097,IVORY)
		box(x,sill+.174,face+.113,2.01,.12,.286,accent)
		for side in [-1.,1.]:
			block(Vector3(x+.748*side,cap+.25,face-1.83),Vector3(1.62,.156,4.12),Color(SLATE[variant%4]),Basis(Vector3.BACK,-side*.33))
			rod(Vector3(x+side*1.52,cap,face+.241),Vector3(x,cap+.53,face+.241),.125,Color(IVORY))
		tri(Vector3(x-1.34,cap,face),Vector3(x,cap+.49,face),Vector3(x+1.34,cap,face),Color(paint))
