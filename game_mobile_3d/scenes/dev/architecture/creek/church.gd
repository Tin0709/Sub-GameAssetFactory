extends "res://scenes/dev/architecture/creek/residential.gd"
## The 1912 meeting house and its lower 1964 supper room. Local floor at +0.50 m.
const BOARD="e7d9bd"
const WHITE="fff0d1"
const SHADOW="918779"
const SLATE="344255"
const SEAM="536073"
const CARMINE="943530"
const MAPLE="94552e"
const FRAME="592f22"
const BRASS="d89942"
const FILE="church.gd::"
var exchange:Array=[]
var extras:Array=[]
var tint:=true

func build(index:int)->void:
	style=index
	name="Sycamore Fork Church"
	width=14.
	depth=9.18
	joint_span=24
	joint_origin=Vector3(15,1,11)
	begin()
	add_child(glass_above)
	cover.footprint=Rect2(-5.55,-8.6,11.1,14.79)
	rooms=[[Rect2(-5.41,3.52,10.82,5.75),0,"Tiền sảnh"],[Rect2(-5.41,-8.51,10.82,12.03),0,"Thánh đường"],
		[Rect2(-13.96,-.56,3.59,3.81),0,"Vệ sinh"],[Rect2(-10.37,-.56,4.96,3.81),0,"Văn phòng"],[Rect2(-14,-8.6,8.59,8.04),0,"Nhà cộng đồng"],[Rect2(7,-8,11,16),0,"Nghĩa trang"]]
	shell()
	crown()
	porch()
	grounds()
	sanctuary()
	fellowship()
	shelter()
	batch_glass(layers.glass)
	finish()
	for node in batch_nodes.values():
		if node.multimesh.mesh==chamfer:bevel_batches.append(node.multimesh)
	plants.planting=planting
	plants.setup(self)
	field=SunMap.bake(illumination.bind(0))
	use_light(mat,field)
	mat.set_shader_parameter("tenant",4)
	mat.set_shader_parameter("spill_start",5.96)
	cover.setup(mat,[layers.roof])
	tint=not "--plain-glass" in OS.get_cmdline_user_args()
	condition(false)
	stops=[["Bậc thềm",0,11.28,-.5],["Tiền sảnh",0,4.67],["Lối giữa",0,.07],["Nhà cộng đồng",-6.57,-2.4],["Văn phòng",-8.95,.16],["Bếp",-8.8,-6.19],["Vườn bia",6.8,.14,-.5],["Sân sau",-7.09,-9.97,-.5]]
	shots=[["Tháp chuông",10.,1.3,25.,0,6.79,3.],["Từ cửa chính",0,1.58,5.46,0,1.91,-5.],
		["Gian giảng",-3.47,1.41,-3.144,1.17,1.54,-7.],["Kính màu",-4.21,1.74,2.86,3.,1.43,-2.6],
		["Dãy ghế",4.56,1.46,-4.98,.36,1.,1.92],["Bảng tin",.094,1.628,4.488,4.68,1.44,4.81],
		["Nhà cộng đồng",-6.148,1.69,-1.078,-10.,1.079,-5.09],["Văn phòng",-6.39,1.563,.191,-9.115,1.216,2.1],
		["Bếp",-10.491,1.58,-5.902,-11.33,1.244,-8.],["Bên hông",-21.39,1.48,10.918,-6.7,3.142,1.85],
		["Lối ra vườn",6.399,1.054,6.679,12.,.367,-1.14],["Bia gia đình",9.714,.527,.253,12.34,.302,-2.54],
		["Nhìn từ nghĩa trang",17.,.848,-5.202,1.692,4.13,.213],["Mái và hậu sảnh",-11.,4.66,-18.7,-4.,3.137,-5.],
		["Cửa đôi",3.403,1.071,14.,0.,1.562,8.91],["Bên đàn",1.224,1.97,-5.343,3.55,1.19,-7.43],
		["Vệ sinh",-12.12,1.471,-.065,-12.251,1.008,2.416],["Hàng hiên",4.61,1.28,5.22,-3.391,1.497,4.751],
		["Bữa tối",-11.997,1.498,-1.399,-8.528,.989,-3.692],["Từ Mill Road",-15.74,1.24,19.44,-.6,5.04,3.8]]

func sunlight(dir:Vector3):
	mat.set_shader_parameter("parish_sun",global_basis.inverse()*dir)
	mat.set_shader_parameter("glass_gain",1. if tint else 0.)

func illumination(x:float,z:float,_level:int)->Color:
	var nave=absf(x)<5.24 and z> -8.24 and z<5.84
	var wing=x< -5.55 and x> -13.79 and z> -8.24 and z<2.99
	var door=absf(x)<1.94 and z>=5.84 and z<9.18
	var fill=.13
	for q in lamps_at[0]:
		if (q.x< -5.4)==wing:fill+=.66/(1.+.34*q.distance_squared_to(Vector2(x,z)))
	var sky=.146+.36*exp(-absf(absf(x)-5.4)*.8) if nave else .239 if wing else .474
	return Color(sky,minf(.95,fill),.46*float(door),float(nave or wing or door))

func observe(loc:Vector3,follow:bool,force:bool,lower:bool,dist:float,close:bool,eye:Vector3)->void:
	var q=to_local(loc)
	var porch_zone=Rect2(-2.28,5.91,4.56,3.928)
	var wing=Rect2(-14.23,-8.58,8.91,11.91)
	var v=Vector2(q.x,q.z)
	var inside=wing.has_point(v) or porch_zone.has_point(v)
	# Fade for a high tower on the camera ray even when the feet are outside.
	var ray=to_local(eye)-q
	var blocked=follow and ray.y>0. and _tower_blocks(porch_zone,v,Vector2(ray.x,ray.z)*minf(1.,16./ray.y))
	super.observe(loc,follow,force or (follow and (inside or blocked)),lower,dist,close,eye)
	layers.fresh.visible=interior_shown and not aged
	layers.story.visible=interior_shown and aged
	layers.glass.visible=interior_shown
	floor_index=0

func _tower_blocks(rect:Rect2,start:Vector2,delta:Vector2)->bool:
	var a=start
	var b=start+delta
	for axis in 2:
		if absf(delta[axis])<.0001:
			if a[axis]<rect.position[axis] or a[axis]>rect.end[axis]:return false
			continue
		var lo=(rect.position[axis]-start[axis])/delta[axis]
		var hi=(rect.end[axis]-start[axis])/delta[axis]
		a[axis]=minf(lo,hi)
		b[axis]=maxf(lo,hi)
	return maxf(0.,maxf(a.x if absf(delta.x)>.0001 else 0.,a.y if absf(delta.y)>.0001 else 0.))<=minf(1.,minf(b.x if absf(delta.x)>.0001 else 1.,b.y if absf(delta.y)>.0001 else 1.))

func condition(value:bool)->void:
	super.condition(value)
	layers.fresh.visible=not value and interior_shown
	layers.story.visible=value and interior_shown
	for shape in exchange:shape.disabled=value
	for shape in extras:shape.disabled=not value

func print_tile(id:int,kind:=CLOTH):
	return (336+id)*32+kind

func shell():
	layer="walls"
	for a in [[0.,-1.2,11.14,14.74],[-9.853,-2.625,8.566,11.89],[0.,7.675,4.374,3.01]]:
		at(a[0],0,a[1])
		base(0,-.331,0,a[2],.39,a[3],"88786b",STONE,0)
		base(0,-.068,0,a[2],.136,a[3],HONEY,WOOD,0)
	for side in [-1,1]:
		at(5.4*side,0,-1.2,side*90)
		for i in 5:
			var x=(i-2)*2.5
			if side==-1 and i==1:
				box(x,3.87,0,2.5,2.9,.34,BOARD,WOOD)
				for s in [-1,1]:base(x+s*1.112,1.21,0,.276,2.42,.43,FRAME,WOOD)
				box(x,2.532,0,2.502,.226,.435,MAPLE,WOOD,.012)
			elif side==-1:
				base(x,2.66,0,2.5,5.32,.34,BOARD,WOOD,0.)
				light_panel(x,4.322,1.207,1.193,i,false)
			else:
				base(x,2.66,0,2.5,5.32,.34,BOARD,WOOD,0.)
				light_panel(x,2.68,1.32,3.28,i,true)
			if side>0 or i!=1:box(x,.478,-.184,2.5,.956,.039,MAPLE,WOOD)
		for s in [-1,1]:
			base(6.725*s,2.66,0,.95,5.32,.34,BOARD,WOOD,0.)
			box(7.04*s,2.66,.158,.316,5.32,.164,WHITE,WOOD,.014)
		for j in 6:box((j-2.5)*2.5,2.666,-.203,.18,5.308,.173,MAPLE,WOOD)
		box(0,5.014,0,14.434,.309,.583,WHITE,WOOD,.018)
	at(0,0,-8.4,180)
	base(0,2.66,0,10.46,5.32,.34,BOARD,WOOD,0.)
	for s in [-1,1]:light_panel(s*3.31,2.92,1.234,3.145,int(s+1),true)
	at(0,0,6.)
	opening(10.46,5.32,2.71,2.842,BOARD,.34)
	for s in [-1,1]:light_panel(s*3.573,2.71,1.21,3.13,1,true)
	at(0,0,3.54)
	opening(10.45,3.065,2.676,2.496,BOARD,.198)
	box(0,4.192,0,10.45,2.254,.19,BOARD,WOOD)
	at(-14,0,-2.625,-90)
	opening(11.55,3.34,1.879,2.396,BOARD,.272)
	for x in [-4.,-2.26,2.26,4.]:plain(x)
	at(-9.717,0,3.155)
	base(0,1.67,0,8.294,3.34,.33,BOARD,WOOD,0)
	for x in [-.189,2.498]:plain(x)
	at(-9.712,0,-8.4,180)
	opening(8.284,3.34,1.91,2.4,BOARD,.331,2.661)
	at(-10.457,0,1.263)
	base(0,1.75,0,.218,3.5,3.44,BOARD,WOOD)
	at(-12.212,0,-.558)
	opening(3.295,3.34,1.59,2.36,BOARD,.199)
	at(-7.953,0,-.558)
	opening(4.786,3.34,1.675,2.36,BOARD,.199,1.047)
	at(-14.127,0,-2.625,-90)
	steps(2.19,4,.5)
	at(-7.051,0,-8.568,180)
	steps(2.31,4,.5)

func opening(w,h,door,clear,c,t,offset:=0.):
	for side in [-1.,1.]:
		var span=w*.5-side*offset-door*.5
		base(offset+side*(door+span)*.5,clear*.5,0,span,clear,t,c,WOOD,0)
		box(offset+side*(door+.218)*.5,clear*.5,0,.218,clear,t+.139,MAPLE,WOOD,.017)
	box(0,(clear+h)*.5,0,w,h-clear,t,c,WOOD)
	box(offset,clear+.134,0,door+.627,.268,t+.169,FRAME,WOOD,.022)

func light_panel(x,y,w,h,i,both):
	for side in ([-1,1] if both else [-1]):
		var z=side*.198
		box(x,y,z,w+.248,h+.259,.055,FRAME,WOOD)
		frame=frame.rotated_local(Vector3.UP,PI) if side<0 else frame
		box(x*side,y,.232,w,h,.025,WHITE,print_tile(i%2,GLAZE))
		if side<0:frame=frame.rotated_local(Vector3.UP,PI)
		for k in [-1,1]:
			box(x+k*(w+.113)*.5,y,z*1.31,.139,h+.2,.148,WHITE,WOOD,.012)
			box(x,y+k*(h+.116)*.5,z*1.32,w+.457,.152,.242,WHITE,WOOD,.013)
		box(x,y,z*1.29,.048,h,.057,FRAME,METAL)
		for k in [-1,1]:box(x,y+k*h*.173,z*1.29,w,.055,.061,FRAME,METAL)

func plain(x):
	for s in [-1,1]:
		box(x,1.731,s*.191,1.27,1.83,.066,WHITE,WOOD)
		box(x,1.731,s*.23,1.089,1.623,.035,"5b8490",GLAZE,0,.26)
		box(x,1.731,s*.25,.081,1.65,.058,WHITE,WOOD)
		box(x,1.731,s*.25,1.135,.087,.058,WHITE,WOOD)
	pane(x,1.73,.272,1.05,1.574)

func steps(w,n,h):
	var run=.362
	var stair=n*run
	for j in n:
		var y=-h*j/n
		box(0,(y-h)*.5,(j+.5)*run,w,y+h,run,SHADOW,STONE)
		box(0,y+.006,(j+.5)*run,w+.038,.036,run+.017,BOARD,STONE,.012)
	var old=frame
	frame=old.translated_local(Vector3(0,-h*.5,stair*.5)).rotated_local(Vector3.RIGHT,atan2(h,stair))
	hit(0,-.046,0,w,.092,Vector2(h,stair).length())
	frame=old
