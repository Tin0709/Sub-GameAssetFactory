extends "res://scenes/dev/greyford_v2/town.gd"
## Coordinates match the plan. +Z is south. Each store is built in its own
## frame with +Z facing the gallery. Visibility batches never own collision.
const H := 5.4
const TEAL := "296861"
const BRONZE := "c29656"
const TILE := "ded2b9"
const STONEWORK := "c2ac90"
const VOID_RECTS := [Rect2(83,73,36,10),Rect2(158,66,44,24),Rect2(241,73,36,10)]
const ESC := [69.,140.,279.]
const PAD := [Rect2(0,12,65,120),Rect2(65,30,80,96),Rect2(145,30,70,96),
	Rect2(215,30,80,96),Rect2(295,12,65,120),Rect2(126,0,108,30),Rect2(145,126,70,18)]
var chunks:Array=[]
var bulbs:Array=[]
var level:=0
var kinds:Dictionary={}
var shop_count:=0
var current_mode:="base"
var batch_level:=0
var stair_slots:Array[Rect2]=[]
var glazing_mat:StandardMaterial3D

func part(mode:String) -> void:
	batch(mode)
	current_mode=mode
	batch_level=level

func flush() -> void:
	if count==0:return
	super.flush()
	var m:MeshInstance3D=group.get_child(-1)
	if current_mode=="pane":
		m.material_override=glazing_mat
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bounds:=m.get_aabb()
	chunks.append([m,bounds,current_mode,batch_level,bounds.get_center()])

func origin(x:=0.,z:=0.,turn:=0) -> void:
	fixture_frame=Transform3D(Basis(UP,turn*PI*.5),Vector3(x,H*level,z))

func bulb(x:float,y:float,z:float,tint:="ffcc8e",energy:=3.,radius:=6.) -> void:
	bulbs.append([fixture_frame*Vector3(x,y,z),Color(tint),energy,radius,level])

func panel_light(x:float,z:float,w:=2.4,col:="ffdc75",on:=true) -> void:
	var resume:=current_mode
	part("ceiling")
	box(x,4.38,z,w+.2,.14,.55,DARK)
	box(x,4.323,z,w,.067,.39,col if on else "938c81")
	for s in [-1,1]:box(x+s*w*.37,4.52,z,.035,.59,.035,STEEL)
	if on:bulb(x,3.87,z,"ffdda7",3.75,7.)
	part(resume)

func partition(x:float,z:float,w:float,d:float,col:=STONEWORK,h:=5.12) -> void:
	part("wall")
	finish=FinishType.WALL
	box(x,0,z,w,h,d,col)
	finish=FinishType.PLAIN
	box(x,.01,z,w+.057,.22,d+.057,DARK)
	box(x,h-.29,z,w+.084,.14,d+.084,TRIM)
	hit(x,0,z,w,h,d)

func rail(x:float,z:float,w:float,d:float) -> void:
	var along:=w>d
	var span:=maxf(w,d)
	var n:=ceili(span/1.72)
	for i in n+1:
		var off:=span*(float(i)/n-.5)
		box(x+(off if along else 0.),.03,z+(0. if along else off),.084,1.07,.084,TEAL)
	for y in [.09,.49,.88,1.06]:
		box(x,y,z,w+.04,.098 if y>1. else .052,d+.04,BRONZE if y>1. else DARK)
	hit(x,0,z,w,1.16,d)

func lintel(x:float,z:float,w:float,d:float,col:String) -> void:
	part("wall")
	box(x,3.5,z,w,1.62,d,col)
	box(x,3.44,z,w+.08,.09,d+.08,BRONZE)
	hit(x,3.5,z,w,1.62,d)

func upper_tiles(rect:Rect2,holes:Array[Rect2]) -> void:
	var tiles:Array[Rect2]=[rect]
	for h in holes:
		var next:Array[Rect2]=[]
		for r in tiles:
			if not r.intersects(h):
				next.append(r)
				continue
			var o:=r.intersection(h)
			for t:Rect2 in [Rect2(r.position,Vector2(r.size.x,o.position.y-r.position.y)),
				Rect2(r.position.x,o.end.y,r.size.x,r.end.y-o.end.y),
				Rect2(r.position.x,o.position.y,o.position.x-r.position.x,o.size.y),
				Rect2(o.end.x,o.position.y,r.end.x-o.end.x,o.size.y)]:
				if t.has_area():next.append(t)
		tiles=next
	for r in tiles:
		var p:=r.get_center()
		hit(p.x,-.36,p.y,r.size.x,.36,r.size.y)
		# Short slabs let distant balconies stay visible above a cutaway.
		for x in range(int(r.position.x),int(r.end.x),16):
			for z in range(int(r.position.y),int(r.end.y),16):
				var w:=minf(16,r.end.x-x)
				var d:=minf(16,r.end.y-z)
				part("deck")
				finish=FinishType.WALK
				box(x+w*.5,-.36,z+d*.5,w,.36,d,TILE)
				finish=FinishType.PLAIN

func flight(x:float,z:float,width:float,mall:bool) -> void:
	# One smooth walk surface under the visible treads. Local +X ascends.
	part("stair")
	var angle:=atan2(H,12.)
	var ramp:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(Vector2(12,H).length(),.22,width)
	ramp.shape=shape
	ramp.rotation.z=angle
	ramp.position=Vector3(x+6,H*.5-.11,z)
	world.get_node("Solids").add_child(ramp)
	for j in 32:
		var u:=x+(j+.5)*.375
		var v:=H*(j+1)/32.
		box(u,v-.34,z,.376,.30,width,"59616a" if mall else STONEWORK)
		box(u,v-.04,z,.378,.04,width,"939383")
		box(u-.155,v,z,.049,.008,width,BRONZE)
	for s in ([-1,0,1] if mall else [-1,1]):
		part("balustrade")
		var zz:float=z+width*.5*s
		for j in 32:
			var y:=H*j/32.
			box(x+(j+.5)*.375,y-.42,zz,.38,1.36,.14,TEAL if mall else DARK)
		rod(Vector3(x,.97,zz),Vector3(x+12,H+.97,zz),.155,Color(BRONZE))
		rod(Vector3(x,.78,zz),Vector3(x+12,H+.78,zz),.045,Color(TRIM))
		var edge:=CollisionShape3D.new()
		edge.shape=BoxShape3D.new()
		edge.shape.size=Vector3(shape.size.x,1.27,.14)
		edge.rotation.z=angle
		edge.position=Vector3(x+6,H*.5+.38,zz)
		world.get_node("Solids").add_child(edge)
	stair_slots.append(Rect2(x,z-width*.5,12,width))

func structure() -> void:
	level=0
	origin()
	for rect:Rect2 in PAD:
		part("base")
		finish=FinishType.WALK
		box(rect.get_center().x,-.12,rect.get_center().y,rect.size.x,.128,rect.size.y,TILE)
	finish=FinishType.PLAIN
	for x in ESC:flight(x,78,4.,true)
	for x in [90.,258.]:
		for z in [32.,124.]:flight(x,z,2.,false)
	level=1
	origin()
	var holes:=stair_slots.duplicate()
	holes.append_array(VOID_RECTS)
	for rect:Rect2 in PAD:upper_tiles(rect,holes)
	for r:Rect2 in holes:
		part("rim")
		for s in [-.5,.5]:
			part("rim")
			var p:=r.get_center()
			rail(p.x,p.y+s*r.size.y,r.size.x,.12)

			box(p.x,-.42,p.y+s*r.size.y,r.size.x,.42,.21,TEAL)
			box(p.x,-.32,p.y+s*r.size.y,r.size.x,.073,.25,BRONZE)
			if r in VOID_RECTS or s<0:
				part("rim")
				rail(p.x+s*r.size.x,p.y,.12,r.size.y)
	# Open clerestory above the court. Opaque roof pieces continue to cast
	# shadows when hidden so indoor lighting is independent of camera angle.
	level=0
	origin()
	for r:Rect2 in PAD:
		if r.position.x==145 and r.position.y==30:continue
		part("roof")
		var y:=14. if r.position.x==295 else 10.8
		box(r.get_center().x,y,r.get_center().y,r.size.x,.38,r.size.y,"7e8480")
	part("roof")
	for z in [45,111]:box(180,10.8,z,70,.38,30,"7e8480")
	for x in [148,212]:box(x,10.8,78,6,.38,36,TEAL)
	for x in [151,209]:box(x,10.8,78,.42,2.,36,TEAL)
	for z in [60,96]:box(180,10.8,z,58,2.,.4,TEAL)
	for x in range(151,210,4):
		var u:=mini(209,x)
		box(u,12.8,78,.28,.34,36,TRIM)
		for s in [-1.,1.]:
			rod(Vector3(u,12.9,78+s*18),Vector3(u,16,78),.33,Color(TEAL))
			rod(Vector3(u,13,78+s*9),Vector3(u,14.48,78+s*9),.14,Color(BRONZE))
	for z in range(60,97,3):
		box(180,15.94-absf(z-78)*.17,z,58,.16,.16,STEEL)
	part("pane")
	for i in 15:
		for j in 12:
			if i in [4,5,8] and j in [4,5,6]:continue
			var z:=61.5+j*3
			var w:=2. if i==14 else 4.
			block(Vector3(151+i*4+w*.5,16-absf(z-78)*.17,z),Vector3(w,.05,3.04),Color.WHITE,Basis(Vector3.RIGHT,signf(z-78)*.17))

func outer_shell() -> void:
	for floor_index in 2:
		level=floor_index
		origin()
		for x in [0,360]:
			for z in [40,104]:partition(x,z,.42,56,"a57054")
			if level==0:lintel(x,72,.42,8,TEAL)
			else:partition(x,72,.42,8,"a57054")
		for x in [32.5,327.5]:
			for z in [12,132]:
				if level==0 and z==12:
					for s in [-1,1]:partition(x+18*s,z,29,.4,"946449")
					lintel(x,z,7,.4,TEAL)
				else:partition(x,z,65,.4,"946449")
			for z in [21,129]:partition(x+32.5*signf(180-x),z,.35,18 if z==21 else 6,STONEWORK)
		for x in [95.5,264.5]:partition(x,30,61,.32,STONEWORK)
		for x in [105,255]:partition(x,126,80,.35,"ae7859")
		for x in [126,234]:partition(x,15,.32,30,STONEWORK)
		for x in [145,215]:partition(x,135,.32,18,"ac7355")
		for x in [151,209]:partition(x,0,50,.32,STONEWORK)
		if level==0:lintel(180,0,8,.32,TEAL)
		else:partition(180,0,8,.32,STONEWORK)
		for x in [158,202]:partition(x,144,26,.36,"ad7456")
		if level==0:
			for x in [172.5,180,187.5]:partition(x,144,.52,.52,TEAL)
			lintel(180,144,18,.58,TEAL)
		else:
			part("wall")
			for x in range(171,190,3):box(x,0,144,.21,H,.25,DARK)
			box(180,4.3,144,18,1.1,.4,TEAL)
			hit(180,0,144,18,5.4,.2)
			part("pane")
			box(180,0,144,18,4.35,.09,IVORY)
		# Backstage passages enter the anchors beside the north and south walls.
		for x in [65,295]:
			for z in [48,108]:partition(x,z,.25,26)
			for z in [64,92]:partition(x,z,.41,6,TEAL)
			lintel(x,78,.36,22,TEAL)
		for x in [145,215]:
			partition(x,47.5,.3,25)
			partition(x,108,.3,26)
	level=0
	origin()
	part("roof")
	for x in [295,360]:box(x,10.48,72,.42,3.55,120,"946449")
	for z in [12,132]:box(327.5,10.48,z,65,3.55,.42,"946449")
