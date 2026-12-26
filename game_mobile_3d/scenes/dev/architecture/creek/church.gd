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
var refuge:=false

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
	shots=[["Tháp chuông",10.,1.3,25.,0,6.79,3.],["Từ cửa chính",0,1.54,3.284,0,1.931,-5.],
		["Gian giảng",-3.47,1.41,-3.144,1.17,1.54,-7.],["Kính màu",-4.21,1.74,2.86,3.,1.43,-2.6],
		["Dãy ghế",4.56,1.46,-4.98,.36,1.,1.92],["Bảng tin",.094,1.628,4.488,4.68,1.44,4.81],
		["Nhà cộng đồng",-6.148,1.69,-1.078,-10.,1.079,-5.09],["Văn phòng",-6.39,1.563,.191,-9.115,1.216,2.1],
		["Bếp",-10.491,1.58,-5.902,-11.33,1.244,-8.],["Bên hông",-17.6,1.46,7.5,-6.7,3.142,1.85],
		["Lối ra vườn",6.399,1.054,6.679,12.,.367,-1.14],["Bia gia đình",9.714,.527,.253,12.34,.302,-2.54],
		["Nhìn từ nghĩa trang",17.,.848,-5.202,1.692,4.13,.213],["Mái và hậu sảnh",-2.122,2.39,-12.319,-6.79,2.46,-6.],
		["Cửa đôi",3.403,1.071,14.,0.,1.562,8.91],["Bên đàn",1.224,1.97,-5.343,3.55,1.19,-7.43],
		["Vệ sinh",-12.12,1.471,-.065,-12.251,1.008,2.416],["Hàng hiên",2.39,1.42,4.582,-3.391,1.497,4.751],
		["Bữa tối",-11.997,1.498,-1.399,-8.528,.989,-3.692],["Từ Mill Road",-15.74,1.24,19.44,-.6,5.04,3.8],
		["Cổng vườn",16.2,1.21,13.76,7.,1.996,.91],["Chiều Chủ nhật",1.864,1.187,1.611,-.611,1.574,-6.11],
		["Tháp & rừng",5.35,7.47,23.52,-1.211,6.91,2.21],["Từ bậc giảng",.11,1.953,-5.835,.519,1.462,2.715],
		["Hàng cuối",.183,1.42,3.263,2.513,.549,1.974],["Đồ quyên góp",-7.442,1.799,-2.688,-9.955,1.072,-3.984],
		["Vườn tưởng niệm",11.168,1.11,7.241,13.4,.192,.118],["Gian chuông",4.618,10.399,13.109,0,10.651,7.568]]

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
	layers.fresh.visible=interior_shown and not refuge
	layers.story.visible=interior_shown and refuge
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
	set_refuge(value)

func set_refuge(value:bool):
	refuge=value
	layers.fresh.visible=not value and interior_shown
	layers.story.visible=value and interior_shown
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
	for x in [-4.,-2.26,2.26,4.]:plain(x,.023)
	at(-9.717,0,3.155)
	base(0,1.67,0,8.294,3.34,.33,BOARD,WOOD,0)
	for x in [-.189,2.498]:plain(x)
	at(-9.712,0,-8.4,180)
	opening(8.284,3.34,1.91,2.4,BOARD,.331,-2.661)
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
		base(offset+side*((door+span)*.5+.109),clear*.5,0,span-.218,clear,t,c,WOOD,0)
		hit(offset+side*(door+.218)*.5,clear*.5,0,.218,clear,t)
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

func plain(x,inset:=0.):
	for s in [-1,1]:
		box(x,1.731,s*(.191-inset),1.27,1.83,.066,WHITE,WOOD)
		box(x,1.731,s*(.23-inset),1.089,1.623,.035,"5b8490",GLAZE,0,.26)
		box(x,1.731,s*(.25-inset),.081,1.65,.058,WHITE,WOOD)
		box(x,1.731,s*(.25-inset),1.135,.087,.058,WHITE,WOOD)
	pane(x,1.73,.272-inset,1.05,1.574)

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

func crown():
	layer="roof"
	at(0,0,0)
	# Stepped roofs with solid returns and timber ties. Keep the tower recess open.
	for s in [-1,1]:
		for j in 12:
			var x=s*(5.75-.5*j)
			var y=5.32+.319*j
			var end=6.618 if j<7 else 5.82
			box(x,y+.185,(end-8.968)*.5,.5,.37,end+8.968,SLATE,METAL)
			box(x+s*.225,y+.37,(end-8.968)*.5,.052,.05,end+8.968,SEAM,METAL)
			if j>0:
				box(x,y-.163,-1.199,.5,.327,14.4,FRAME,WOOD)
				for z in [-8.4,6.]:
					if z>0 and j>=8:continue
					box(x,5.32+.1595*j,z,.5,.319*j,.332,BOARD,WOOD)
			for z in [-8.94,end-.028]:
				if z>0 and j>=8:continue
				box(x,y+.035,z,.507,.242,.128,WHITE,WOOD)
		box(s*5.91,5.206,-1.166,.182,.202,15.622,SEAM,METAL)
		for z in [-8.17,5.73]:
			box(s*5.749,2.382,z,.162,5.622,.154,SEAM,METAL)
			box(s*5.84,5.073,z,.341,.136,.157,SEAM,METAL)
			box(s*5.846,-.353,z,.367,.212,.174,SEAM,METAL)
	box(0,9.268,-1.557,.366,.269,14.831,SEAM,METAL)
	for z in [-7.45,-4.95,-2.45,.05,2.55,5.05]:
		box(0,5.135,z,10.55,.287,.288,FRAME,WOOD)
		box(0,6.735,z,.224,2.918,.21,MAPLE,WOOD)
		for s in [-1,1]:
			frame=Transform3D(Basis(Vector3.BACK,-s*.573),Vector3(s*2.426,6.762,z))
			box(0,0,0,5.835,.252,.275,MAPLE,WOOD)
			at(0,0,0)
	box(0,8.028,-1.18,.303,.338,14.41,FRAME,WOOD)
	# Lower transverse gable across fellowship room.
	at(-9.829,0,-2.625)
	for s in [-1,1]:
		for j in 11:
			var z=s*(5.985-j*.57)
			var y=3.34+j*.166
			box(-.23,y+.182,z,8.947,.364,.57,SLATE,METAL)
			if j:
				box(-4.167,3.34+.083*j,z,.272,.166*j,.57,BOARD,WOOD)
				box(-4.68,y+.073,z,.126,.201,.571,WHITE,WOOD)
		box(-.196,3.29,s*6.16,9.,.156,.187,SEAM,METAL)
	box(0,3.366,0,8.456,.13,11.56,BOARD,WOOD)
	box(-.23,5.39,0,8.98,.134,.295,SEAM,METAL)

func porch():
	at(0,0,0)
	layer="walls"
	for s in [-1,1]:
		base(s*2.032,1.88,7.68,.31,3.76,3.02,BOARD,WOOD,0.)
		box(s*1.964,1.886,9.277,.315,3.772,.236,WHITE,WOOD,.024)
		at(s*1.309,0,9.167,s*174.)
		base(0,1.335,.639,.132,2.67,1.278,FRAME,WOOD)
		for k in [-1,1]:
			for y in [.721,1.903]:
				box(k*.081,y,.649,.048,.991,.987,MAPLE,WOOD)
				box(k*.116,y,.649,.052,.769,.795,FRAME,WOOD)
			box(.114*k,1.24,1.136,.096,.196,.102,BRASS,METAL,.022)
		at(0,0,0)
		box(1.407*s,1.379,9.136,.257,2.758,.377,WHITE,WOOD,.016)
	at(0,0,9.012)
	opening(3.754,3.76,2.573,2.726,BOARD,.336)
	word("WELCOME",0,3.261,.171,.048,FRAME)
	at(0,0,9.18)
	steps(3.79,5,.5)
	for s in [-1,1]:
		for j in [0,2,4]:
			box(s*1.773,.51-.1*j,.181+.362*j,.124,1.002,.131,FRAME,WOOD)
		frame=Transform3D(Basis(Vector3.RIGHT,.27),Vector3(s*1.773,.813,10.093))
		box(0,0,0,.174,.137,1.914,MAPLE,WOOD,.018)
		at(0,0,9.18)
	at(0,0,7.568)
	layer="roof"
	box(0,3.854,0,4.387,.19,3.287,MAPLE,WOOD)
	box(0,3.706,0,.609,.117,.603,BULB,CHINA,.017,1.84)
	emitter(0,2.937,1.481,5.864,2.84,3)
	box(0,6.62,0,4.352,5.44,3.565,BOARD,WOOD)
	for y in [3.963,8.922,9.368,11.89]:
		box(0,y,0,4.684,.222,3.93,WHITE,WOOD,.02)
		box(0,y+.156,0,4.753,.091,4.,SLATE,METAL)
	for s in [-1,1]:
		for k in [-1,1]:
			box(s*2.084,7.962,k*1.697,.32,7.812,.328,WHITE,WOOD,.022)
			box(s*2.084,9.69,k*1.697,.464,.424,.464,WHITE,WOOD)
			box(s*2.084,11.561,k*1.697,.449,.443,.449,WHITE,WOOD)
	for side in 4:
		at(0,0,7.568,side*90.)
		var z=1.784 if side%2==0 else 2.18
		if side!=2:
			box(0,7.161,z,1.664,1.987,.144,WHITE,WOOD)
			box(0,7.161,z+.092,1.313,1.656,.122,FRAME,WOOD)
			for j in 7:box(0,6.469+j*.217,z+.17,1.21,.122,.127,SEAM,METAL)
		if side==0:
			box(0,5.082,z+.065,3.717,1.491,.138,"29484b",WOOD,.025)
			for j in 2:word(["SYCAMORE","FORK"][j],0,5.391-.598*j,z+.137,.067,WHITE,.19)
		for k in [-1,1]:box(k*.997,11.26075,z-.149,.47,.5035,.232,WHITE,WOOD)
		box(0,11.676,z-.149,2.482,.327,.232,WHITE,WOOD)
	at(0,0,7.568)
	box(0,11.473,0,.132,.824,.127,IRON,METAL)
	for j in 5:box(0,11.056-j*.2,0,.755+j*.195,.201,.727+j*.193,"c78c46",METAL,.028)
	box(0,10.015,0,.216,.299,.212,FRAME,METAL)
	for j in 14:
		var w=4.913-j*.336
		box(0,12.2445+j*.308,0,w,.313,w*.85,SLATE,METAL)
	box(0,16.551,0,.635,.301,.606,SEAM,METAL)
	box(0,17.518,0,.183,1.662,.179,WHITE,WOOD,.016,.165)
	box(0,17.793,0,1.145,.174,.184,WHITE,WOOD,.015,.165)

func grounds():
	layer="yard"
	at(0,0,0)
	box(0,-.497,11.507,3.83,.047,1.045,"b1a292",STONE)
	box(-11.883,-.494,7.625,12.576,.043,8.533,"807d72",TAR)
	for j in 5:box(-16.999+j*2.672,-.464,6.377,.096,.019,5.47,"e5d4a6",ROAD)
	box(-15.77,-.493,-2.3,3.19,.038,11.289,"af9880",STONE)
	box(-8.425,-.49,-9.953,16.687,.018,2.673,"a6967c",STONE)
	box(6.42,-.488,9.536,8.893,.022,1.573,"b9a684",STONE)
	box(10.21,-.481,4.831,1.365,.028,8.107,"b9a684",STONE)
	box(12.383,-.489,.123,9.136,.031,1.353,"b9a684",STONE)
	at(-4.52,-.5,9.816,-9)
	tag_item("parish_sign","Bảng lễ Chủ nhật","decor","road","teal",FILE+"grounds")
	for s in [-1,1]:base(s*1.594,1.,0,.199,2.,.227,WHITE,WOOD)
	box(0,1.282,0,3.047,1.395,.23,"244548",WOOD)
	box(0,2.011,0,3.718,.172,.479,SLATE,METAL)
	for j in 3:word(["COMMUNITY","CHURCH","10 AM"][j],0,1.742-.45*j,.124,.048,WHITE)
	end_item()
	for j in 2:
		at(6.9,-.5,2.916-j*6.,90)
		tag_item("oak_bench","Ghế vườn","decor",j,"oak",FILE+"grounds")
		hit(0,.456,0,1.96,.912,.628)
		for s in [-1,1]:
			box(s*.737,.201,0,.163,.402,.511,IRON,METAL)
			box(s*.737,.642,-.234,.121,.583,.137,IRON,METAL)
			box(0,.454,s*.134,1.965,.104,.249,MAPLE,WOOD,.011)
			box(0,.731+.11*s,-.237,1.965,.171,.104,HONEY,WOOD)
		end_item()
	for j in 4:
		for k in 4:
			var x=[8.677,11.69,13.918,16.238][k]
			var z=[-5.874,-2.879,2.441,5.391][j]+.193*cos(k*7+j)
			at(x,-.5,z,-6.+(j*7+k*13)%12)
			stone(j,k)
	for j in 6:
		at(7.863+1.788*j,-.5,-7.661)
		box(0,.257,0,1.786,.514,.453,"897f70",STONE)
		box(0,.548,0,1.783,.102,.541,"bab4a4",STONE)
	hit(-4.47,.292,0,10.71,.584,.481)

func stone(j,k):
	var type=(j+2*k)%4
	var c=["afa996","b7b7a8","828889","bda885"][type]
	var h=[.78,.68,.897,.639][type]
	tag_item("headstone","Bia tưởng niệm","decor",str(j,"-",k),str(type,"-",j,"-",k),FILE+"stone")
	base(0,.086,0,1.066,.172,.558,"847f72",STONE,.039)
	box(0,.217,0,.951,.091,.389,c,STONE)
	frame=frame.rotated_local(Vector3.BACK,.059 if k+j==2 else -.047 if k==j else .0)
	hit(0,.247+h*.5,0,.846,h,.286)
	box(0,.247+h*.5,0,.846,h,.286,c,STONE,.034)
	box(0,.245+h*.5,.147,.69,.522,.016,c,print_tile(2+j if k==0 else 8+4*k+j,STONE))
	for n in [2,1,3,0][type]:box(0,.29+h+n*.09,0,.724-n*.213,.092,.277,c,STONE)
	if type==1:
		box(0,1.179,0,.123,.536,.182,c,STONE)
		box(0,1.259,0,.453,.121,.162,c,STONE)
	end_item()

func planting(f,stage:int)->void:
	for side in [-1,1]:
		for j in 5:f.shrub(Vector3(side*(2.871+j*.567),-.494,6.68+.322*sin(j*3.1)),.542+j*.069,j%2==1)
	for j in 4:
		for k in 4:
			if (j+k)%3==0 or stage:
				f.shrub(Vector3([8.677,11.69,13.918,16.238][k]+.266,-.49,[-5.874,-2.879,2.441,5.391][j]+.472),.437 if not stage else .693,j!=1)
	for j in 12:f.shrub(Vector3(7.86+.792*j,-.486,-7.03),.84,j%4==0)
	for j in 6:f.shrub(Vector3(-3.838-.343*j,-.484,9.26),.39,true)

func sanctuary():
	layer="decor"
	at(0,0,0)
	box(0,.008,-1.13,1.96,.016,9.04,"82222b",CLOTH)
	for s in [-1,1]:
		# Both borders are in nave coordinates, independent of the previous pew.
		at(0,0,0)
		layer="decor"
		box(.886*s,.018,-1.13,.035,.006,9.,BRASS,CLOTH)
		box(.947*s,.018,-1.13,.017,.006,9.,BOARD,CLOTH)
		for i in 5:
			layer="fresh" if i==4 else "decor"
			at(2.53*s,0,-2.96+1.39*i)
			pew(str(i,"-",s))
			if i==4:exchange.append(solid.get_child(-1))
	layer="decor"
	at(0,0,0)
	base(0,.155,-6.94,4.526,.31,2.56,MAPLE,WOOD)
	box(0,.318,-6.94,4.56,.042,2.59,HONEY,WOOD,.012)
	box(0,.347,-6.94,1.832,.025,2.56,CARMINE,CLOTH)
	at(0,.31,-5.66)
	steps(2.,2,.31)
	at(0,.352,-6.68)
	tag_item("pulpit","Bục giảng","living","chancel","walnut",FILE+"sanctuary")
	hit(0,.604,0,1.28,1.21,.752)
	box(0,.068,0,1.18,.136,.726,FRAME,WOOD,.024)
	box(0,.597,0,1.001,1.,.562,MAPLE,WOOD)
	box(0,.62,.286,.79,.817,.034,FRAME,WOOD)
	box(0,.63,.311,.708,.741,.034,MAPLE,WOOD)
	for s in [-1,1]:box(s*.479,.614,.266,.12,1.,.127,HONEY,WOOD,.014)
	box(0,.651,.34,.072,.518,.039,BRASS,METAL)
	box(0,.724,.34,.326,.072,.038,BRASS,METAL)
	frame=frame.translated_local(Vector3(0,1.136,0)).rotated_local(Vector3.RIGHT,-.18)
	box(0,0,0,1.285,.129,.741,MAPLE,WOOD,.028)
	for s in [-1,1]:box(s*.163,.097,-.051,.313,.067,.414,LINEN,CLOTH,.011)
	end_item()
	at(0,0,-8.15)
	box(0,3.483,0,.252,2.77,.201,FRAME,WOOD,.017)
	box(0,4.116,0,1.743,.24,.194,FRAME,WOOD,.013)
	for s in [-1,1]:
		at(s*1.67,.339,-6.303)
		furnishing_slot=str("altar",s)
		box(0,.232,0,.331,.464,.33,MAPLE,WOOD)
		box(0,.464,0,.555,.083,.555,HONEY,WOOD,.018)
		planter(0,.5055,0)
	at(3.649,0,-7.524)
	tag_item("upright","Piano đứng","living","choir","walnut",FILE+"sanctuary")
	base(0,.658,-.084,1.924,1.312,.569,FRAME,WOOD)
	box(0,1.339,-.083,2.011,.105,.644,MAPLE,WOOD,.022)
	box(0,1.066,.219,1.734,.41,.082,MAPLE,WOOD,.019)
	box(0,.72,.414,1.965,.166,.492,FRAME,WOOD,.021)
	for s in [-1,1]:
		box(.865*s,.353,.472,.102,.695,.122,MAPLE,WOOD,.011)
		box(.126*s,.055,.332,.087,.067,.35,BRASS,METAL)
		box(.918*s,.839,.428,.101,.083,.477,MAPLE,WOOD)
		box(.145*s,1.053,.292,.28,.347,.043,BOARD,CLOTH)
	box(0,.834,.42,1.742,.068,.438,WHITE,CHINA)
	box(0,.258,1.174,.809,.114,.44,CARMINE,CLOTH,.04)
	for s in [-1,1]:box(s*.321,.104,1.174,.094,.214,.368,FRAME,WOOD)
	hit(0,.221,1.174,.823,.44,.46)
	frame=frame.rotated_local(Vector3.RIGHT,-PI*.5)
	box(0,-.42,.873,1.742,.406,.012,WHITE,print_tile(6))
	end_item()
	at(-1.76,.737,-8.169)
	tag_item("hymnboard","Bảng thánh ca","decor","104","oak",FILE+"sanctuary")
	box(0,1.643,0,1.152,.908,.122,MAPLE,WOOD,.027)
	box(0,1.643,.072,1.009,.772,.034,WHITE,print_tile(9))
	end_item()
	layer="roof"
	for z in [-4.95,.05,2.55]:
		for s in [-1,1]:pendant(2.44*s,z,5.13,3.71)
	pendant(0,-2.45,5.13,3.71)
	pendant(0,5.05,5.13,2.563)
	foyer()

func pendant(x,z,h,y):
	at(x,0,z)
	lamps_at[0].append(Vector2(x,z))
	box(0,(h+y)*.5,0,.042,h-y,.042,IRON,METAL)
	box(0,y+.167,0,.393,.083,.393,FRAME,METAL,.017)
	box(0,y,0,.467,.29,.467,BULB,GLAZE,.059,.896)
	box(0,y-.152,0,.333,.071,.333,BRASS,METAL,.017)
	emitter(0,y-.206,0,5.63,1.27,1)

func pew(slot):
	tag_item("pew","Ghế băng thánh đường","living",slot,"maple",FILE+"pew")
	hit(0,.441,0,2.824,.88,.714)
	box(0,.422,0,2.744,.124,.606,MAPLE,WOOD,.023)
	box(0,.488,-.06,2.562,.081,.437,"852c31",CLOTH,.024)
	box(0,.682,.228,2.756,.435,.106,MAPLE,WOOD)
	box(0,.902,.228,2.785,.094,.146,HONEY,WOOD,.02)
	for s in [-1,1]:
		box(1.345*s,.359,0,.132,.717,.625,MAPLE,WOOD,.019)
		box(1.345*s,.726,0,.15,.091,.686,HONEY,WOOD,.02)
		box(1.345*s,.059,0,.167,.118,.686,FRAME,WOOD)
	box(0,.536,.343,1.952,.085,.157,FRAME,WOOD)
	for i in 3:
		box((i-1)*.61,.683,.331,.193,.244,.078,SLATE if i!=1 else CARMINE,CLOTH)
	box(0,.631,.396,1.938,.062,.056,HONEY,WOOD)
	end_item()

func foyer():
	layer="decor"
	at(4.948,0,4.737,-90)
	tag_item("parishboard","Bảng sinh hoạt","decor","foyer","supper",FILE+"foyer")
	box(.313,1.55,-.117,.211,1.16,.113,FRAME,WOOD)
	box(0,1.55,0,1.897,1.287,.14,FRAME,WOOD,.024)
	box(0,1.552,.083,1.798,1.199,.04,MAPLE,WOOD)
	box(-.437,1.598,.12,.784,.899,.041,WHITE,print_tile(7))
	box(.418,1.613,.12,.77,.887,.038,LINEN,CLOTH)
	word("STATION 1",.418,1.884,.144,.012,CARMINE,0.)
	box(.434,1.531,.154,.616,.423,.032,WHITE,print_tile(10))
	end_item()
	at(-4.731,0,4.751,90)
	furnishing_slot="leaflets"
	table(1.78,.777,.857)
	for j in 3:box((j-1)*.466,.903,0,.332,.089,.453,[LINEN,BRASS,WINE][j],CLOTH,.008)
	box(0,1.695,-.3415,1.89,.45,.076,SLATE,WOOD,.021)
	word("WELCOME",0,1.697,-.3005,.034)
	at(-2.121,0,5.517,180)
	tag_item("offering","Hòm quyên góp","decor","altar","maple",FILE+"foyer")
	base(0,.487,0,.541,.974,.544,MAPLE,WOOD)
	box(0,1.011,0,.616,.106,.612,HONEY,WOOD,.017)
	box(0,1.067,0,.322,.012,.045,INK)
	box(0,.826,.283,.097,.14,.062,BRASS,METAL)
	end_item()
	at(2.717,0,5.696,180)
	box(0,1.824,0,2.227,.172,.165,FRAME,WOOD,.013)
	for j in 5:
		var x=(j-2)*.415
		box(x,1.83,.158,.046,.091,.204,BRASS,METAL)
		if j%2:
			box(x,1.338,.17,.401,.98,.172,SLATE if j==1 else WINE,CLOTH,.052)
			box(x,1.725,.216,.225,.183,.157,SHADOW,CLOTH,.033)


func fellowship():
	layer="roof"
	for p in [Vector2(-12.2,1.47),Vector2(-8.03,1.47),Vector2(-9.847,-3.369),Vector2(-9.847,-6.202)]:
		pendant(p.x,p.y,3.359,2.717)
	layer="decor"
	at(-10.75,0,-7.734)
	furnishing_slot="supper"
	kitchen(MOSS,1.,.503)
	at(-8.656,0,-7.734)
	tag_item("percolator","Bình cà phê cộng đồng","kitchen","urn","steel",FILE+"fellowship")
	base(0,.445,0,.963,.89,.761,MOSS,WOOD)
	box(0,.914,0,1.,.089,.769,LINEN,STONE,.014)
	box(0,1.042,0,.388,.167,.383,INK,METAL)
	sculpt(Form.ROLL,0,1.343,0,.441,.459,.444,SILVER,print_face(77,METAL))
	box(0,1.602,0,.459,.062,.454,IRON,METAL)
	box(0,1.67,0,.089,.075,.093,INK,METAL)
	box(0,1.195,.264,.068,.061,.155,INK,METAL)
	box(0,1.172,.321,.062,.15,.061,IRON,METAL)
	box(0,1.268,.321,.118,.042,.051,RED,PLASTIC)
	for s in [-1,1]:
		box(.242*s,1.491,0,.115,.081,.212,INK,METAL)
		sculpt(Form.CUP,.316*s,1.046,.209,.125,.175,.129,LINEN,CHINA)
	end_item()
	at(-9.885,0,-3.92,90)
	for i in 2:
		at(-9.885,0,-3.061-1.731*i,90)
		furnishing_slot="supper"+str(i)
		table(1.711,.941,.78)
		box(0,.79,0,1.703,.023,.343,CARMINE,CLOTH)
		box(.60 if i else -.60,.9065,0,.243,.21,.237,BOARD,CHINA,.042)
	for i in 4:
		for s in [-1,1]:
			at(-9.885+s*.989,0,-2.636-i*.85,-90*s)
			tag_item("foldseat","Ghế gấp","living",str(i,"-",s),"sage",FILE+"fellowship")
			hit(0,.419,0,.547,.84,.516)
			box(0,.463,0,.555,.093,.485,MOSS,METAL,.018)
			box(0,.829,-.23,.557,.21,.076,MOSS,METAL,.013)
			var start=frame
			for side in [-1,1]:
				box(side*.232,.623,-.226,.038,.443,.041,IRON,METAL)
				for d in [-1,1]:
					frame=start.translated_local(Vector3((.214+.023*d)*side,.229,0)).rotated_local(Vector3.RIGHT,.655*d)
					box(0,0,0,.042,.574,.041,IRON,METAL)
				frame=start
			end_item()
	at(-9.38,0,-.6865,180)
	box(0,1.618,0,1.519,1.014,.058,MAPLE,WOOD)
	box(-.344,1.64,.046,.657,.812,.04,WHITE,print_tile(7))
	box(.348,1.627,.046,.64,.49,.04,WHITE,print_tile(10))
	for p in [[-12.212,"RESTROOM"],[-6.906,"OFFICE"]]:
		at(p[0],0,-.699,180)
		box(0,2.648,0,1.337,.317,.081,SLATE,WOOD)
		word(p[1],0,2.65,.044,.031)
	at(-12.21,0,1.87,180)
	washroom(false,-.136)
	at(-6.047,0,-5.989,-90)
	furnishing_slot="utility"
	cabinet(0,0)
	at(-7.85,0,2.35,180)
	furnishing_slot="pastor"
	table(2.172,1.014,.82)
	box(0,.8325,.015,.886,.025,.562,FRAME,CLOTH)
	box(.053,.8705,.071,.324,.053,.438,WHITE,CLOTH)
	at(-8.589,.821,2.35,180)
	tag_item("deskphone","Điện thoại bàn","office","study","cream",FILE+"fellowship")
	land_set(.398,BOARD,INK)
	end_item()
	at(-7.132,0,2.355)
	lamp(.82)
	at(-7.928,0,1.307,180)
	chair(0,0)
	at(-9.827,0,.151,90)
	cabinet(0,0)
	at(-10.071,0,1.869,90)
	tag_item("archive","Kệ sách giáo xứ","office","study","oak",FILE+"fellowship")
	hit(0,1.,0,1.697,2.,.454)
	for side in [-1,1]:box(.807*side,1.,0,.095,2.,.451,MAPLE,WOOD)
	for i in 6:box(0,.108+i*.372,0,1.538,.072,.452,HONEY,WOOD,.01)
	end_item()
	for i in 4:
		furnishing_slot="archive"+str(i)
		books(-.627,.144+.372*i,0,6+i)
	at(-5.588,0,1.56,-90)
	box(0,1.62,0,.678,.836,.037,WHITE,print_tile(11))
	at(-8.578,0,2.945,180)
	box(0,1.675,0,1.037,.764,.092,FRAME,WOOD,.019)
	box(0,1.682,.054,.912,.634,.019,WHITE,print_tile(10))

func shelter():
	layer="story"
	for s in [-1,1]:
		at(2.53*s,0,2.502)
		tag_item("reliefcot","Giường cứu trợ","bedroom",str(s),"station",FILE+"shelter")
		hit(0,.254,0,2.207,.508,.876)
		extras.append(solid.get_child(-1))
		for t in [-1,1]:
			box(.902*t,.158,0,.074,.316,.831,IRON,METAL)
		box(0,.351,0,2.21,.189,.899,LINEN,CLOTH,.047)
		box(.817*s,.51,0,.427,.162,.682,WHITE,CLOTH,.067)
		box(-.33*s,.426,0,1.561,.144,.926,DENIM,CLOTH,.025)
		box(-.887*s,.427,0,.082,.152,.931,BOARD,CLOTH)
		box(-.391*s,.233,.443,.854,.299,.1,DENIM,CLOTH,.016)
		end_item()
		at(2.827*s,0,3.201)
		box(0,.256,0,.753,.512,.363,FRAME,WOOD,.044)
		box(0,.514,0,.208,.098,.09,IRON,METAL)
	at(4.948,0,4.737,-90)
	box(-.439,1.56,.1515,.823,1.063,.022,WHITE,print_tile(8))
	at(-9.885,0,-3.897,90)
	for j in 3:
		var x=(j-1)*.824
		box(x,1.032,0,.718,.47,.583,[MAPLE,BOARD,SLATE][j],CLOTH,.025)
		box(x,1.031,.296,.673,.235,.022,INK,CLOTH)
		word(["ALDER","HOLLOW RX","STATION 1"][j],x,1.047,.315,.0116)
		box(x,1.276,0,.109,.022,.564,BRASS,CLOTH)
	layer="wear"
	at(0,0,9.216)
	box(0,3.234,0,2.052,.449,.078,CARMINE,WOOD)
	word("SHELTER",0,3.23,.042,.043)
	at(5.714,0,1.294,90)
	for i in [-1,1]:
		frame=Transform3D(Basis(Vector3.UP,PI*.5)*Basis(Vector3.BACK,.134*i),Vector3(5.721,1.729+.35*i,1.294))
		box(0,0,0,1.936,.24,.071,MAPLE,WOOD,.012)
