extends "homestead.gd"
## Sycamore Valley, River Unit. Two trains share the central crane aisle.
## The watch office bridges the entrance; both stairs are through routes.
const Steel=preload("station_steel.gd")
const Machines=preload("turbine_kit.gd")
const Watch=preload("station_control.gd")
const CASTING="324449"
const NILE="386062"
const SAND="d8c8a1"
const STONE_GREY="939187"
const GOLD="e3a032"
const RISE=6.
const FOOT=-4.
const LANDING=7.8

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Sảnh nhận ca",0,13.7],["Gian máy số 1",-12.,6.],["Gian máy số 2",12.,-6.],
		["Hành lang lò",0.,-13.],["Chân thang tây",-24.,-5.6],["Sàn quan sát",16.,10.1,6.],
		["Phòng điều khiển",0.,11.6,6.],["Trạm ghi ca",-4.6,11.6,6.],["Đầu cầu thang đông",24.,11.,6.]]
	yaw_stops=[0.,0.,180.,0.,180.,0.,0.,0.,-45.]
	shots=[["Toàn trạm",73.,48.,86.,-1.,9.,-14.],["Biển tên",-32.,8.,45.,-1.,11.,11.],
		["Cổng giao ca",0.,1.65,23.,0.,4.,12.],["Tổ máy số 1",-17.4,1.59,7.7,-14.6,3.26,0.],
		["Dầm cầu trục",-12.,9.,6.,4.,17.,0.],["Từ sàn đông",23.,7.62,11.,1.,4.,0.],
		["Thiết bị đo",-10.69,1.51,4.7,-10.99,1.36,3.6],["Lối sang lò",.27,1.56,-8.,0.,1.7,-24.],
		["Tầng thao tác",-6.,1.56,4.8,1.,6.,12.],["Từ cầu thang",-24.,2.,-4.94,-24.,6.1,8.4],
		["Vì kèo",-23.,16.56,-10.,7.,21.,5.],["Mặt tây",-52.,9.,-8.,-19.,10.,1.]]
	shots.append_array(Watch.shots())
	_equip_mezzanine()

func light_windows()->void:
	super.light_windows()
	# Tall factory windows should transmit the consoles and crane silhouette.
	# Leave stronger spill to the staffed watch office, not the full facade.
	glass_mat.set_shader_parameter("hall",true)
	glass_mat.set_shader_parameter("room_glow",.54*dusk if window_exposed and not aged and mat.get_shader_parameter("circuit") in [null,0,1] else 0.)

func build_plan():
	joint_span=60
	joint_origin=Vector3(30.,1.,30.)
	at(0,0,0)
	layer="walls"
	box(0,-.115,0,56.63,.254,32.58,"a6a293",BLOCK)
	for sign_x in [-1.,1.]:
		at(0,0,0)
		for sign_z in [-1.,1.]:
			box(12.*sign_x,.017,4.26*sign_z,20.72,.016,.114,GOLD,ROAD)
			box(12.*sign_x,.016,4.47*sign_z,20.72,.012,.077,CASTING,ROAD)
			base(28*sign_x,12,16*sign_z,.896,24.,.896,"854734",BRICK)
		box(1.645*sign_x,.019,0,.114,.016,31.9,SAND,ROAD)
		_elevation(0,16*sign_x,0 if sign_x>0 else 180,9,56./9.,true)
		_elevation(28*sign_x,0,90*sign_x,5,6.4,sign_x>0)
	layer="walls"
	at(0,0,0)
	for sign_z in [-1.,1.]:
		for j in 8:
			var x=(j-3.5)*6.22222
			Steel.beam(self,Vector3(x,.18,15.35*sign_z),Vector3(x,23.64,15.35*sign_z),.61,.49)
			base(x,.53,15.31*sign_z,.89,1.06,.875,STONE_GREY,BLOCK)
			box(x,18.18,sign_z*14.37,.61,.66,2.09,CASTING,METAL)
	_gallery()
	rooms=[[Rect2(-2,-16,4,32),0,"Trục giao ca"],[Rect2(-28,-16,26,32),0,"Tổ máy 1"],[Rect2(2,-16,26,32),0,"Tổ máy 2"]]

func room(pos:Vector3)->String:
	if pos.y>5.62 and pos.z>7.72:
		return "Phòng điều khiển" if absf(pos.x)<7. else "Sàn quan sát"
	if absf(absf(pos.x)-24.)<1.45 and pos.z>=FOOT and pos.z<LANDING:return "Cầu thang"
	return super.room(pos)

func _elevation(x,z,yaw,n,pitch,door):
	at(x,0,z,yaw)
	for i in n:
		var mid=(i-.5*(n-1))*pitch
		var w=pitch-.83
		var entry=door and i==n/2
		var offset=mid+pitch*.5
		if i<n-1:
			base(offset,11.95,0,.83,23.9,.82,"8e4734",BRICK)
			box(offset,1.29,.07,1.,2.58,.85,STONE_GREY,BLOCK)
			box(offset,22.61,.065,.87,.47,.895,SAND,BLOCK)
		var sill=6.54 if entry else 2.55
		if entry:
			box(mid,5.89,0,w,1.3,.46,paint,BRICK)
			for s in [-1.,1.]:
				box(mid+s*(w*.5-.095),2.65,.03,.19,5.29,.57,NILE,METAL,.021)
				box(mid+s*(w*.5-.095),1.18,.371,.204,1.33,.158,GOLD,print_face(20,METAL,9))
			box(mid,5.19,0,w,.42,.243,CASTING,RIB)
		else:
			base(mid,sill*.5,0,w,sill,.483,paint,BRICK)
			box(mid,.473,.041,w,.946,.54,STONE_GREY,BLOCK)
		box(mid,sill,.012,w+.043,.31,.726,SAND,BLOCK,.014)
		box(mid,17.85,0,w,1.15,.457,paint,BRICK)
		box(mid,17.42,.11,w,.227,.422,SAND,BLOCK)
		box(mid,22.863,0,w,2.081,.465,paint,BRICK)
		box(mid,22.116,.145,w,.188,.338,"754134",BRICK)
		_grid(mid,w,sill+.14,17.276,5,8 if not entry else 6)
		_grid(mid,w,18.417,21.84,5,2)
	box(0,23.894,0,n*pitch+.8,.296,.971,SAND,BLOCK,.034)
	box(0,24.183,0,n*pitch+.947,.284,1.114,NILE,METAL,.027)

func _grid(mid,w,bottom,top,n,rows):
	var h=top-bottom
	pane(mid,(bottom+top)*.5,0,w,h)
	for j in n+1:
		var wide=j==0 or j==n
		box(mid+w*(float(j)/n-.5),(top+bottom)*.5,0,.174 if wide else .087,h,.28 if wide else .151,CASTING,METAL)
	for j in rows+1:
		var strong=j%3==0
		box(mid,bottom+j*h/rows,0,w,.188 if strong else .084,.241 if strong else .126,NILE,METAL)

func _gallery():
	at(0,0,0)
	# Steel stairs stay visible from the ground. The watch floor and
	# suspended walks fade together without removing walk collisions.
	for s in [-1.,1.]:
		var x=s*24.
		var run=LANDING-FOOT
		var length=Vector2(run,RISE).length()
		var angle=-atan2(RISE,run)
		at(x,RISE*.5,FOOT+run*.5)
		frame=frame.rotated_local(Vector3.RIGHT,angle)
		hit(0,-.083,0,2.46,.166,length)
		at(0,0,0)
		for j in 34:
			var y=(j+1)*RISE/34.
			var z=FOOT+(j+.5)*run/34.
			box(x,y-.057,z,2.46,.114,run/34.+.006,CASTING,RIB)
			box(x,y-.027,z-run/68.,2.461,.059,.066,GOLD,METAL)
		for side in [-1.,1.]:
			var a=Vector3(x+side*1.24,0.,FOOT)
			var end=a+Vector3(0,RISE,run)
			Steel.beam(self,a-Vector3.UP*.087,end-Vector3.UP*.087,.263,.169)
			Steel.rail(self,a,end)
		for px in [s*21.5,s*8.53]:
			for z in [9.26,13.92]:
				Steel.beam(self,Vector3(px,.136,z),Vector3(px,5.74,z),.454,.374)
				base(px,.366,z,.632,.732,.638,STONE_GREY,BLOCK)
				hit(px,3.,z,.422,5.56,.421)
				box(px,1.09,z,.489,.322,.49,GOLD,METAL)
	layer="up"
	for s in [-1.,1.]:
		base(s*16.5,5.842,11.2,19.,.316,6.8,"66747a",RIB)
		for z in [9.26,13.92]:
			Steel.beam(self,Vector3(7*s,5.44,z),Vector3(25.95*s,5.44,z),.499,.344)
		for z in [7.85,14.55]:
			Steel.rail(self,Vector3(7*s,6.,z),Vector3((22.76 if z<10 else 26.)*s,6.,z))
		Steel.rail(self,Vector3(25.24*s,6.,7.85),Vector3(26*s,6.,7.85))
		Steel.rail(self,Vector3(26*s,6.,7.85),Vector3(26*s,6.,14.55))
		Steel.rail(self,Vector3(7*s,6.,7.85),Vector3(7*s,6.,8.42))
		for z in [9.38,13.82]:
			base(s*6.914,7.645,z,.172,3.29,2.04,SAND,BLOCK)
			box(s*6.816,6.419,z,.067,.838,2.044,NILE,METAL)
		box(s*6.912,8.924,11.6,.173,.735,2.4,NILE,METAL)
	base(0,5.842,11.60,14.,.316,6.4,"9d977e",TILE)
	base(0,7.645,14.7,13.81,3.29,.2,"cbbd9d",BLOCK)
	base(0,6.423,8.437,14.,.846,.176,NILE,METAL)
	box(0,6.86,8.42,14.18,.127,.32,SAND,BLOCK)
	hit(0,7.78,8.44,14.,1.85,.085)
	for j in 7:box(-6.91+2.303*j,7.84,8.442,.117,1.982,.133,CASTING,METAL)
	box(0,9.02,8.44,14.,.588,.171,NILE,METAL)
	box(0,5.577,8.36,14.22,.446,.274,CASTING,METAL)
	box(0,5.583,8.197,11.81,.129,.096,GOLD,METAL)
	for j in [-1,1]:
		box(j*3.41,5.579,11.376,2.,.134,.277,BULB,GLAZE,0.,1.11)
	layer="roof"
	box(0,9.396,11.6,14.38,.263,6.8,NILE,METAL)
	for j in [-1,0,1]:
		box(j*4.41,9.161,11.576,2.11,.127,.422,BULB,GLAZE,0.,1.41)

func _equip_mezzanine():
	if not upper:
		# Keep the uniform's mat4 type during Godot material duplication.
		# Otherwise both copies may revert to identity at a raised site.
		mat.set_shader_parameter("to_store",Projection(global_transform.affine_inverse()))
		upper=mat.duplicate()
		upper.set_shader_parameter("loft",true)
		storey.channel="upper_fade"
	upper.set_shader_parameter("joints",shared_batches.contacts)
	upper.set_shader_parameter("contact_origin",mat.get_shader_parameter("contact_origin"))
	upper.set_shader_parameter("contact_scale",mat.get_shader_parameter("contact_scale"))
	var groups=[layers.up]
	if layers.has("decor_up"):groups.append(layers.decor_up)
	for holder in groups:
		for part in holder.get_children():part.material_override=upper
	storey.setup(upper,groups)

func finish_furniture():
	super.finish_furniture()
	_equip_mezzanine()

func stream(nearby:bool):
	super.stream(nearby)
	if layers.has("up"):layers.up.visible=nearby
	if layers.has("decor_up"):layers.decor_up.visible=nearby
	if layers.has("story_shift"):layers.story_shift.visible=nearby and aged and not low

func illumination(x:float,z:float,_level:int)->Color:
	var side=depth-absf(z)
	var sky=.24+.47*exp(-.217*maxf(0.,side))+.24*smoothstep(16.,25.,absf(x))
	var lane=.5+.5*cos((x-3.15)*.995)
	var lamp=.19+.38*lane+.105*cos(z*.57)
	if absf(x)<7. and z>8.4:
		lamp=.62
		sky*=.54
	return Color(sky,lamp,.34*exp(-.22*absf(side)-.122*x*x),smoothstep(-.1,.2,side))

func build_roofs():
	at(0,0,0)
	layer="roof"
	for s in [-1.,1.]:
		var z=13.8*s
		Steel.beam(self,Vector3(-27.5,18.717,z),Vector3(27.5,18.717,z),.57,.54)
		box(0,19.,z,55.5,.121,.108,"b8afa4",METAL)
		box(0,24.263,s*9.74,56.26,.235,12.69,"575a55",RIB)
		for j in 9:
			var x=(j-4)*6.22222
			Steel.beam(self,Vector3(x,23.74,15.66*s),Vector3(x,23.74,0.))
			Steel.beam(self,Vector3(x,22.44,15.66*s),Vector3(x,22.44,0.),.227,.243)
			for f in 5:
				var a=Vector3(x,22.55+1.085*(f%2),s*3.131*f)
				var b=Vector3(x,22.55+1.085*(1-f%2),s*3.131*(f+1))
				box_beam(a,b)
			box(x,21.58,8.14*s,.078,1.87,.091,CASTING,METAL)
			box(x,20.68,8.14*s,1.07,.242,1.07,NILE,METAL)
			box(x,20.55,8.14*s,.84,.18,.84,BULB,GLAZE,0.,1.42)
		box(0,25.278,3.42*s,54.4,1.904,.234,"849996",RIB)
		for j in 19:box(2.96*(j-9),25.287,3.56*s,.19,1.99,.16,CASTING,METAL)
		box(s*27.,25.278,0,.443,1.904,7.01,"636666",RIB)
	box(0,26.282,0,54.99,.37,7.572,NILE,METAL,.039)
	for j in 5:
		var x=(j-2)*10.8
		box(x,26.929,0,2.34,1.1,2.33,"78827e",RIB)
		box(x,27.522,0,2.768,.263,2.75,"444e51",METAL,.047)
	Machines.crane(self)

func box_beam(a,b):
	var old=frame
	frame=Steel._span(a,b)
	box(0,0,0,a.distance_to(b),.167,.138,"596364",METAL)
	frame=old

func build_entry():
	layer="outside"
	at(0,0,16.)
	box(0,6.103,1.801,13.12,.48,4.388,CASTING,METAL,.069)
	box(0,6.219,4.063,13.41,.367,.192,GOLD,METAL)
	box(0,5.837,1.66,2.77,.19,.59,BULB,GLAZE,0.,1.35)
	for s in [-1.,1.]:
		base(5.83*s,2.954,3.331,.48,5.911,.48,NILE,METAL,.053)
		box(5.83*s,.62,3.331,.73,1.24,.73,"8e8673",BLOCK,.044)
		Steel.beam(self,Vector3(5.83*s,5.,3.331),Vector3(5.83*s,5.83,2.347),.24,.253)
	box(0,19.42,.611,32.46,3.81,.628,CASTING,METAL,.043)
	box(0,19.46,.96,31.75,3.309,.242,NILE,METAL)
	word("SYCAMORE VALLEY",0,19.95,1.11,.229,SAND,0.)
	word("POWER STATION",0,18.44,1.11,.115,GOLD,0.)
	for s in [-1.,1.]:
		box(14.024*s,19.516,1.093,2.08,2.284,.179,SAND,print_face(12,METAL,9))
		box(8.03*s,18.45,1.089,6.77,.111,.097,GOLD,METAL)
	at(0,0,0)

func build_wing():
	layer="outside"
	box(0,4.73,-18.5,6.68,.236,5.13,NILE,RIB)
	for s in [-1.,1.]:
		Steel.beam(self,Vector3(3.*s,4.37,-20.95),Vector3(3.*s,4.37,-16.),.43,.33)
		base(s*3.,2.201,-18.5,.273,4.39,.279,CASTING,METAL)
		box(3.*s,.741,-18.5,.361,1.44,.368,GOLD,METAL)
	box(0,4.539,-18.5,1.68,.17,.258,BULB,GLAZE,0.,1.18)

func age_lot():
	layer="wear"
	at(0,0,0)
	for x in [-21.8,-8.52,18.65]:
		for i in 3:
			box(x+i*.339,.625,16.313,.302,.37+cos(x+i)*.32,.072,"6e6847",STONE)
	layer="story"
	for i in 3:
		at(-10.+i*.89,0,12.+.42*sin(i),12.*i)
		box(0,.193,0,.631,.382,.527,"ad8355",PACK,.012)
		box(0,.392,0,.111,.021,.511,SAND,CLOTH)
	at(0,0,0)

func fit():
	fitted=true
	at(0,0,0)
	layer="decor"
	Machines.train(self,-12.,0.,1)
	Machines.train(self,12.,0.,2)
	layer="decor_up"
	Watch.fit(self)
	layer="story_shift"
	Watch.story(self)
	at(0,0,0)

func condition(value:bool)->void:
	super.condition(value)
	if layers.has("story_shift"):layers.story_shift.visible=value and active and not low

func _process(delta:float)->void:
	super._process(delta)
	if layers.has("story_shift"):layers.story_shift.visible=aged and active and not low

static func walk_routes():
	return [[Vector2(0.,21.),Vector2(0,13),Vector2(0,5),Vector2(0,-6),Vector2(0,-17.45)],
		[Vector2(29.7,0),Vector2(26.15,0),Vector2(26.15,-6.),Vector2(0,-6.),Vector2(-24.,-6.)],
		[Vector2(-21.,6.),Vector2(0,6),Vector2(21.,6.)],
		[Vector2(-24.,-5.8),Vector2(-24.,11.6),Vector2(0.,11.6),Vector2(0,9.1),Vector2(0,11.6),Vector2(24.,11.6),Vector2(24.,-6.)]]
