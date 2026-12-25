extends "hollow_streets.gd"
## One shared floor and lighting rig with the valley. The cutaway changes only
## visual batches, so projectiles, walkers and zombies still meet the walls.
const SIGNS:={"market":"HOLLOW MARKET","garage":"GARAGE","post":"POST","diner":"JUNE DINER","fuel":"PINE FUEL","store":"SUPPLY","motel":"MOTEL"}
const OPENING:=1.68
const CLEAR_HEIGHT:=2.48
var doors:Array[Vector3]=[]
var ready:=false

func assemble(parent:Node3D)->void:
	if not prepare():
		push_warning("Thiếu atlas kiến trúc đã xác minh. Pine Hollow chưa được dựng.")
		return
	parent.add_child(world)
	streets()
	for item in Plan.LOTS:
		build_lot(item)
	flush()
	ready=true

func build_lot(item:Array)->void:
	var site:Rect2=item[1]
	var kind:String=item[2]
	var w:=site.size.x
	var d:=site.size.y
	var half:=w*.5
	var depth:=d*.5
	var home:=kind=="home"
	var commercial:=kind in ["market","diner","fuel","post","store"]
	var h:=3.25 if home else (4.8 if kind=="chapel" else (4.16 if kind in ["market","garage"] else 3.56))
	var base:=Transform3D(Basis(UP,PI if item[5] else 0.),Vector3(site.get_center().x,0.,site.get_center().y))
	frame=base
	batch(item[0]+" Floor")
	box(0,.032,0,w,.008,d,"987054" if home or kind in ["motel","chapel"] else "b7aea0")
	if home or kind in ["motel","chapel"]:
		for i in range(1,ceili(d/.4)):box(0,.04,-depth+i*.4,w,.001,.012,DARK)
	for face in 4:
		var side:=face%2==1
		var span:=d if side else w
		var rot:=Basis(UP,face*PI*.5)
		frame=base*Transform3D(rot,rot.z*(half if side else depth))
		var openings:Array=[]
		if face==0:
			if kind=="garage":openings=[[-3.2,4.52],[3.2,4.52]]
			elif kind=="motel":openings=[[-7.6,OPENING],[0.,OPENING],[7.6,OPENING]]
			else:openings=[[0.,3.04 if kind=="market" else (2.18 if commercial else OPENING)]]
		elif face==2:
			openings=[[0.,OPENING]]
		elif face==1 and kind=="market":openings=[[0.,2.4]]
		for entry in openings:doors.append(frame*Vector3(entry[0],0,0))
		# Continuous low walls remain legible in the top-down room view.
		var at:=-span*.5
		for entry in openings+[[span*.5,0.]]:
			var until:float=entry[0]-entry[1]*.5
			if until>at+.1:
				var mid:=(at+until)*.5
				box(mid,0,0,until-at,.55,.32,item[3])
				box(mid,.055,0,until-at,.27,.38,"837e78",.014)
				box(mid,.55,0,until-at,.072,.37,DARK,.015)
				hit(mid,0,0,until-at,h,.34)
			at=entry[0]+entry[1]*.5
	frame=base
	interior(kind,w,d)
	var top:=batch(item[0]+" Exterior")
	for face in 4:
		var side:=face%2==1
		var span:=d if side else w
		var rot:=Basis(UP,face*PI*.5)
		frame=base*Transform3D(rot,rot.z*(half if side else depth))
		var portals:Array=[]
		if face==0:
			if kind=="garage":portals=[[-3.2,4.52],[3.2,4.52]]
			elif kind=="motel":portals=[[-7.6,OPENING],[0.,OPENING],[7.6,OPENING]]
			else:portals=[[0.,3.04 if kind=="market" else (2.18 if commercial else OPENING)]]
		elif face==2:portals=[[0.,OPENING]]
		elif face==1 and kind=="market":portals=[[0.,2.4]]
		var left:=-span*.5
		for gate in portals+[[span*.5,0.]]:
			var right:float=gate[0]-gate[1]*.5
			if right-left>.1:
				var mid:=(left+right)*.5
				var run:=right-left
				box(mid,.622,0,run,h-.622,.32,item[3])
				if home or kind=="motel":
					for n in range(1,9):box(mid,.65+n*.282,.164,run,.023,.019,DARK)
				if run>2.5 and (face==0 or home or kind=="chapel" or (kind=="diner" and side)):
					var bays:=maxi(1,floori(run/3.45))
					for n in bays:
						var cx:=left+(n+.5)*run/bays
						pane(cx,minf(run/bays-.79,3.2 if commercial else 1.64),commercial)
			left=gate[0]+gate[1]*.5
			if gate[1]==0.:continue
			var lintel:=3.14 if kind=="garage" and face==0 else CLEAR_HEIGHT
			box(gate[0],lintel,0,gate[1],h-lintel,.32,item[3])
			hit(gate[0],lintel,0,gate[1],h-lintel,.32)
			for s in [-1.,1.]:
				box(gate[0]+s*(gate[1]*.5+.13),0,0,.26,lintel,.5,DARK,.025)
				box(gate[0]+s*(gate[1]*.5+.13),.18,.25,.18,lintel-.23,.08,OAK,.015)
			box(gate[0],lintel,0,gate[1]+.83,.29,.58,POST,.037)
			if kind=="garage" and face==0:
				for n in 4:box(gate[0],3.43+n*.16,.18,gate[1],.142,.12,SILVER)
		box(-span*.5,.03,0,.39,h,.4,POST if not commercial else item[4],.024)
		box(0,h-.27,0,span+.36,.28,.45,DARK,.025)
		if face==0:
			if kind in SIGNS:
				var k:=minf(.185,(span-1.)/(SIGNS[kind].length()*4.+3.))
				lettering(SIGNS[kind],0,h-.69,.41,k,NAVY if kind in ["fuel","post"] else RUST)
			if kind!="garage":
				var cover:=span-.46 if commercial or kind=="motel" else 3.32
				box(0,2.68,.91,cover,.17,1.67,item[4],.024)
				box(0,2.635,1.72,cover+.07,.16,.135,CREAM,.02)
				for s in [-1.,1.]:
					var x:float=s*(cover*.5-.17)
					box(x,0,1.49,.22,2.7,.22,POST,.022)
					hit(x,0,1.49,.22,2.7,.22)
					box(x,.02,1.49,.34,.46,.34,"837e78")
				box(0,2.624,.97,.98,.057,.28,LIGHT)
	frame=base
	var flat:=kind in ["market","fuel","diner","post"]
	if flat:flat_roof(w,d,h,item[4])
	else:gabled(w,d,h,item[4],kind=="chapel")
	var roof_height:=h+(.92 if flat else d*.38)
	if kind=="chapel":
		steeple(h,depth)
		roof_height=h+7.8
	rooms.append({"rect":site,"top":top,"height":roof_height,"name":item[0]})
	frame=Transform3D.IDENTITY

func pane(x:float,w:float,shop:bool)->void:
	var h:=1.78 if shop else 1.39
	var y:=.76 if shop else 1.02
	box(x,y-.12,.17,w+.26,h+.24,.18,POST,.026)
	box(x,y,.277,w,h,.05,GLASS)
	box(x,y+h*.72,.31,w,.12,.03,"719799")
	box(x,y,.322,.096,h,.09,CREAM)
	box(x,y+h*.62,.321,w,.089,.08,CREAM)
	box(x,y-.155,.28,w+.46,.15,.47,"d7c6ab",.024)
	if not shop:
		for side in [-1.,1.]:box(x+side*(w*.5+.25),y,.23,.27,h,.095,"4d6b5a",.009)

func flat_roof(w:float,d:float,h:float,col:String)->void:
	box(0,h,0,w+.55,.37,d+.55,col,.039)
	box(0,h+.37,0,w+.13,.055,d+.13,"837e78")
	for side in [-1.,1.]:
		box(0,h+.37,side*d*.5,w+.45,.29,.32,col)
		box(0,h+.66,side*d*.5,w+.53,.067,.42,CREAM,.012)
		box(side*w*.5,h+.37,0,.34,.29,d,col)
		box(side*w*.5,h+.66,0,.4,.067,d,CREAM,.012)
	for n in maxi(1,floori(w/9.)):
		var x:=-w*.5+2.55+n*5.56
		box(x,h+.425,-1.,2.26,.13,1.97,CHARCOAL)
		box(x,h+.55,-1.,2.14,.84,1.79,SILVER,.035)
		for j in 4:box(x,h+.68+j*.16,-.09,1.8,.081,.08,CHARCOAL)
		for j in 2:
			post(x-.46+j*.94,h+1.39,-1.,.38,.075,CHARCOAL)
			post(x-.46+j*.94,h+1.47,-1.,.21,.046,"837e78")
	for i in range(1,floori(w/2.)):
		box(i*2.-w*.5,h+.425,0,.034,.012,d-.35,"655b59")

func gabled(w:float,d:float,h:float,col:String,chapel:bool)->void:
	var span:=w if chapel else d
	var length:=d if chapel else w
	var save:=frame
	if chapel:frame=frame*Transform3D(Basis(UP,PI*.5),Vector3.ZERO)
	var rows:=ceili(span*.5/.64)
	for n in rows:
		var reach:=span+.96-n*(span/rows)
		var y:=h+n*.39
		box(0,y,0,length+.93,.394,reach,col)
		for s in [-1.,1.]:
			box(0,y,s*(reach*.5-.075),length+1.,.08,.19,CHARCOAL)
			box(0,y+.34,s*(reach*.5-.17),length+.95,.06,.38,pick(SLATE),.016)
			box(s*(length*.5+.48),y,0,.09,.38,reach-.18,FIR)
	box(0,h+.39*rows,0,length+1.13,.22,.56,CHARCOAL,.026)
	box(length*.28,h+.39*rows*.55,-span*.18,.8,1.94,.84,"8e5340")
	box(length*.28,h+.39*rows*.55+1.94,-span*.18,1.02,.22,1.06,CHARCOAL,.018)
	frame=save

func steeple(h:float,depth:float)->void:
	var z:=depth-1.15
	box(0,h,z,3.24,4.1,3.24,"ded5c8")
	for n in 4:
		var basis:=Basis(UP,n*PI*.5)
		block(Vector3(0,h+3.,z)+basis.z*1.63,Vector3(1.48,1.64,.1),Color(CHARCOAL),basis)
		for j in 4:block(Vector3(0,h+2.45+j*.34,z)+basis.z*1.71,Vector3(1.59,.11,.18),Color(OAK),basis)
	for i in 8:box(0,h+4.1+i*.44,z,3.92-i*.49,.45,3.92-i*.49,"454349")
	box(0,h+7.5,z,.17,1.62,.17,CREAM)
	box(0,h+8.45,z,1.06,.17,.17,CREAM)

func interior(kind:String,w:float,d:float)->void:
	var x:=w*.5
	var z:=d*.5
	match kind:
		"market","store","fuel","post":
			var rows:=4 if kind=="market" else (1 if kind=="post" else 2)
			for side in [-1.,1.]:
				for j in rows/2:
					rack(side*(3.2+j*4.1),-.28,d*.42)
				furnish_item(10,side*(x-1.7),-z+.67)
			counter(-x+.95,z-2.1,minf(4.,x-.8))
			if kind=="market":
				counter(3.23,z-2.05,3.3)
				for i in 4:furnish_item(12,4.+i*1.4,-z+.78)
		"home":
			for side in [-1.,1.]:
				divider(side*(x+1.1)*.5,-.45,x-1.1,.21)
			furnish_item(4,-x+1.8,-z+1.63)
			furnish_item(6,-x+3.52,-z+.64)
			furnish_item(7,x-1.32,-z+.8)
			furnish_item(11,x-1.9,-1.05,2)
			furnish_item(0,-x+1.1,1.85,1)
			furnish_item(2,-x+2.63,1.98,1)
			furnish_item(8,x-2.,1.8)
			for j in [-1.,1.]:furnish_item(9,x-2.,1.8+j*1.05,0 if j<0 else 2)
		"chapel":
			for side in [-1.,1.]:
				for row in 6:
					var zz:float=-4.+row*2.
					box(2.83*side,.39,zz,2.84,.14,.6,OAK,.018)
					box(2.83*side,.43,zz+.29,2.85,.64,.136,FIR,.024)
					for leg in [-1.,1.]:box(2.83*side+leg,.03,zz,.2,.38,.48,POST)
					hit(2.83*side,0,zz,2.85,1.07,.69)
			counter(-4.,-z+1.33,2.68)
		"motel":
			for side in [-1.,1.]:
				divider(3.8*side,.98,.22,d-2.)
				furnish_item(4,side*9.42,-z+1.8)
				furnish_item(6,side*7.62,-z+.78)
				furnish_item(3,side*9.64,z-.79,2)
				furnish_item(1,side*5.37,1.,-int(side))
			counter(-3.45,-.6,2.16)
		"garage":
			for i in 2:
				for signum in [-1.,1.]:
					var pos:float=-3.2+6.4*i+signum*1.64
					box(pos,0,-.3,.29,2.52,.42,NAVY,.027)
					hit(pos,0,-.3,.29,2.52,.42)
					box(pos,.2,-.3,.41,.28,.55,AMBER)
				furnish_item(14,-4.8+9.6*i,-z+.77)
		"diner":
			for i in [-5.,-2.62,2.62,5.]:
				furnish_item(8,i,.12,1)
				furnish_item(9,i,1.45,2)
				furnish_item(9,i,-1.24)
			furnish_item(13,-x+1.,-z+.75)
			furnish_item(11,-x+3.,-z+.75)
			counter(2.,-z+1.,4.)

func counter(x:float,z:float,width:float)->void:
	box(x+width*.5,.04,z,width,.96,.84,FIR,.028)
	box(x+width*.5,.98,z,width+.08,.13,.98,CREAM,.027)
	box(x+.52,1.11,z,.6,.32,.44,CHARCOAL,.018)
	hit(x+width*.5,0,z,width,1.11,.92)

func divider(x:float,z:float,w:float,d:float)->void:
	box(x,0,z,w,.8,d,"e6ddd0")
	box(x,.8,z,w+.05,.09,d+.05,POST,.016)
	hit(x,0,z,w,3.,d)

func rack(x:float,z:float,length:float)->void:
	box(x,.03,z,.12,1.48,length,"9a9287")
	for i in 4:
		box(x,.11+.46*i,z,1.03,.085,length,"b7aea0",.014)
		box(x,.115+.46*i,z,1.04,.045,length+.03,RUST)
		if i==3:continue
		for side in [-1.,1.]:
			for j in floori(length/.41):
				if rng.randf()>.46:continue
				box(x+.28*side,.2+.46*i,z-length*.5+.24+j*.41,.29,rng.randf_range(.17,.34),.3,pick([NAVY,AMBER,RUST,"648c6c",CREAM]))
	hit(x,0,z,1.04,1.56,length)

func reveal(p:Vector3,arm:Vector3,wide:bool)->void:
	if not ready:return
	for room in rooms:
		var r:Rect2=room.rect
		var top:Node3D=room.top
		var hidden:=false
		if not wide and p.x>86.:
			var b:=AABB(Vector3(r.position.x,0,r.position.y),Vector3(r.size.x,room.height,r.size.y)).grow(.61)
			hidden=b.intersects_segment(p+UP*.29,p+arm)!=null
		top.visible=not hidden
