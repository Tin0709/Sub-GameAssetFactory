extends "homestead.gd"
## County fire patrol, 1958 timber station with a later radio retrofit.
const WATCH_DECK=10.5
const WATCH_CEDAR="895536"
const WATCH_SPRUCE="305349"
const WATCH_IVORY="e8d5a0"
const WATCH_RUST="904430"

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	mat.set_shader_parameter("industrial_height",13.41)
	mat.set_shader_parameter("use_spill",false)
	stops=[["Chân tháp",-1.,12.5],["Sàn quan sát",-1.,3.35,WATCH_DECK],["Phòng trực",0.,1.68,WATCH_DECK],["Ban công",3.38,0.,WATCH_DECK]]
	yaw_stops=[0.,0.,0.,-90.]
	shots=[["Tháp canh",14.,7.,22.,0.,7.,1.],["Buồng trực",0.,12.14,2.29,0.,11.53,-1.9],["Bàn đo",1.45,12.07,1.34,0.,11.39,0.],["Cầu thang",-3.4,5.44,14.2,0.,4.45,6.],["Sàn gỗ",3.35,12.01,3.71,3.28,11.86,-3.6],["Máy vô tuyến",0.,11.99,-.92,-.2,11.52,-2.05],["Đỉnh tháp",0.,20.,2.,0.,10.5,0.]]

func build_plan():
	trim=WATCH_IVORY
	accent=WATCH_SPRUCE
	layer="walls"
	at(0,0,0)
	# The old timber frame carries the deck on four iron saddles.
	for x in [-3.27,3.27]:
		for z in [-3.27,3.27]:
			box(x,.184,z,.96,.573,.96,"928879",BLOCK,.042)
			box(x,.502,z,.656,.176,.656,IRON,METAL,.009)
			base(x,5.339,z,.448,9.558,.448,WATCH_CEDAR,WOOD,.025)
			hit(x,.254,z,.958,.511,.958)
			for y in [.7,3.47,6.81,9.94]:
				box(x,y,z,.502,.191,.502,"534b3a",METAL,.01)
	for i in 4:
		at(0,0,0,i*90.)
		var face=frame
		for j in 3:
			var y=1.904+j*3.271
			box(0,y+1.52,3.17 if i==0 else 3.27,6.18,.228,.207,"72462d",WOOD,.01)
			if i==0:continue
			for s in [-1,1]:
				frame=face*Transform3D(Basis(Vector3.BACK,.434*s),Vector3(0,y,3.39+s*.076))
				box(0,0,0,7.095,.208,.143,"ac7543" if s==1 else WATCH_CEDAR,WOOD,.012)
				hit(0,0,0,7.095,.208,.143)
				for end in [-1,1]:box(end*3.43,0,.092,.079,.079,.045,IRON,METAL)
				frame=face
	at(0,0,0)
	for s in [-1,1]:
		box(0,10.089,s*3.27,7.935,.327,.467,WATCH_CEDAR,WOOD,.015)
	for i in 9:box((i-4)*.931,10.267,0,.184,.222,7.93,"75432c",WOOD)
	hit(0,10.338,0,8.,.324,8.)
	for j in 32:box(0,10.431,(j-15.5)*.25,8.,.138,.248,"aa7847" if j%3 else "a36c41",WOOD,.004)
	for i in 4:
		at(0,WATCH_DECK,0,i*90.)
		for j in range(-4,5):
			if i==0 and abs(j)<2:continue
			if j!=4:box(j*.979,.568,3.916,.148,1.154,.148,WATCH_SPRUCE,WOOD,.012,0.,true)
		for s in [-1,1]:
			var span=1.956 if i==0 else 3.914
			var cx=s*(3.914-span*.5)
			hit(cx,.553,3.915,span,1.106,.138)
			for y in [.189,.614,1.103]:box(cx,y,3.915,span,.103,.151,WATCH_IVORY if y>1. else WATCH_CEDAR,WOOD,.009)
		at(0,WATCH_DECK,0,i*90.)
		box(-2.7,1.46,2.7,.211,2.925,.211,WATCH_SPRUCE,WOOD,.014,0.,true)
		box(0,2.686,2.7,5.26,.444,.232,WATCH_SPRUCE,WOOD,.01)
		for s in [-1,1]:
			var span=1.87 if i==0 else 2.62
			var cx=s*(2.61-span*.5)
			hit(cx,1.41,2.7,span,2.82,.216)
			for j in 5:box(cx,.09+j*.18,2.7,span,.179,.192,"c99354" if j%2 else "c58c50",WOOD)
			box(cx,.92,2.7,span,.114,.323,WATCH_IVORY,WOOD,.01)
			pane(cx,1.726,2.7,span,1.51)
			for j in 3:box(cx+(j-1)*span*.5,1.719,2.7,.094,1.52,.132,WATCH_IVORY,WOOD,.005)
			box(cx,2.023,2.7,span,.061,.116,WATCH_IVORY,WOOD)
			if i==0:box(.749*s,1.247,2.7,.138,2.494,.229,WATCH_SPRUCE,WOOD,.008)
	at(0,0,0)
	# The residential zone helper also installs a ground-storey fixture.
	# Here only the lookout cabin is enclosed, above three open bays.
	rooms.append([Rect2(-2.7,-2.7,5.4,5.4),0,"Trực đài"])
	lamps_at[0].append(Vector2.ZERO)

func build_roofs():
	layer="roof"
	at(0,WATCH_DECK,0)
	box(0,2.956,0,6.62,.152,6.62,WATCH_SPRUCE,WOOD,.009)
	for j in 9:
		var size=6.92-j*.722
		box(0,3.104+j*.155,0,size,.161,size,"75342a" if j==0 else WATCH_RUST,RIB,.009)
	box(0,4.49,0,.873,.16,.873,IRON,METAL,.012)
	box(0,5.613,0,.077,2.17,.077,SILVER,METAL)
	for j in 3:box(0,6.508-.249*j,0,.799+.162*j,.044,.044,SILVER,METAL)
	tag_item("ceiling","Đèn trần trực đài","light","watch","iron","../../world/pine_lookout.gd::build_roofs","Trực đài")
	box(0,2.807,0,.468,.154,.468,IRON,METAL)
	box(0,2.697,0,.351,.106,.351,BULB,CHINA,.016,1.23)
	emitter(0,2.5,0,4.6,1.,1)
	end_item()

func build_entry():
	layer="outside"
	at(0,WATCH_DECK,0)
	box(0,2.69,2.851,2.539,.416,.093,"513d2c",WOOD,.009)
	word("FIRE WATCH",0,2.685,2.913,.034,WATCH_IVORY,0.)
	at(0,0,0)
	preload("lookout_stair.gd").build(self)

func build_wing():
	pass

func age_lot():
	layer="story"
	at(0,WATCH_DECK,0)
	box(1.702,1.311,2.841,1.459,.582,.109,WATCH_RUST,WOOD,.011)
	word("RADIO",1.703,1.443,2.908,.027,WATCH_IVORY,0.)
	word("OFFLINE",1.703,1.203,2.908,.026,WATCH_IVORY,0.)

func fit():
	fitted=true
	layer="decor"
	at(0,0,0)
	preload("lookout_watch.gd").fit(self)

func under_roof(f:Vector3)->bool:
	return absf(f.x)<3.11 and absf(f.z)<3.11

func room(p:Vector3)->String:
	if p.y>10.35:return "Trực đài" if under_roof(p) else "Ban công"
	return "Cầu thang" if p.z>4. else "Chân tháp"

func observe(loc:Vector3,follow:bool,force:bool,inspect_lower:bool,dist:float,close:bool,eye:Vector3)->void:
	super.observe(loc,follow,force,inspect_lower,dist,close,eye)
	var rise=clampf(to_local(loc).y,0.,WATCH_DECK) if follow else WATCH_DECK
	param("walk_height",rise)
	# Keep the bearing dial legible beside the operator without closing the stair cut.
	param("low_prop_radius",.32 if rise>10.35 else .822)
	glass_mat.set_shader_parameter("industrial_floor",Vector2(global_position.y+rise,1.))
	layers.glass.visible=not cut and (active or (dusk>.01 and not aged))

func walk_routes():
	var flights=[Vector2(-1,12.5),Vector2(-1,10.5),Vector2(-1,7.75),Vector2(-1,4.20),Vector2(1,4.20),Vector2(1,7.75),Vector2(1,11.35),Vector2(-1,11.35),Vector2(-1,7.75),Vector2(-1,4.35),Vector2(-1,3.35),Vector2(0,3.35)]
	var back=flights.duplicate()
	back.reverse()
	var cabin=[Vector2(0,2.05),Vector2(-1.04,1.15),Vector2(-1.04,-1.14),Vector2(0,-1.14),Vector2(1.14,-1.14),Vector2(1.14,1.35),Vector2(0,2.05)]
	return [flights+cabin+back]
