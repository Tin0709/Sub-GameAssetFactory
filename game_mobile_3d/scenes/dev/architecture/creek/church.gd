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
	box(0,3.405,0,8.456,.13,11.56,BOARD,WOOD)
	box(-.23,5.39,0,8.98,.134,.295,SEAM,METAL)

func porch():
	at(0,0,0)
	layer="walls"
	for s in [-1,1]:
		base(s*2.032,1.88,7.68,.31,3.76,3.02,BOARD,WOOD,0.)
		box(s*1.964,1.886,9.277,.315,3.772,.236,WHITE,WOOD,.024)
		at(s*1.309,0,9.167,s*6.)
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
	word("WELCOME",0,3.261,.201,.048,FRAME)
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
			box(0,5.082,z+.074,3.717,1.491,.138,"29484b",WOOD,.025)
			for j in 2:word(["SYCAMORE","FORK"][j],0,5.391-.598*j,z+.151,.067,WHITE,.19)
		for k in [-1,1]:box(k*.997,11.37,z-.149,.47,.722,.232,WHITE,WOOD)
		box(0,11.676,z-.149,2.482,.327,.232,WHITE,WOOD)
	at(0,0,7.568)
	box(0,11.473,0,.132,.824,.127,IRON,METAL)
	for j in 5:box(0,11.056-j*.2,0,.755+j*.195,.201,.727+j*.193,"c78c46",METAL,.028)
	box(0,9.965,0,.216,.299,.212,FRAME,METAL)
	for j in 14:
		var w=4.913-j*.336
		box(0,12.257+j*.308,0,w,.313,w*.85,SLATE,METAL)
	box(0,16.587,0,.635,.301,.606,SEAM,METAL)
	box(0,17.554,0,.183,1.662,.179,WHITE,WOOD,.016,.165)
	box(0,17.829,0,1.145,.174,.184,WHITE,WOOD,.015,.165)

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
	tag_item("headstone","Bia tưởng niệm","decor",str(j,"-",k),str(type,"-",j),FILE+"stone")
	base(0,.086,0,1.066,.172,.558,"847f72",STONE,.039)
	box(0,.217,0,.951,.091,.389,c,STONE)
	frame=frame.rotated_local(Vector3.BACK,.059 if k+j==2 else -.047 if k==j else .0)
	hit(0,.247+h*.5,0,.846,h,.286)
	box(0,.247+h*.5,0,.846,h,.286,c,STONE,.034)
	box(0,.245+h*.5,.147,.69,.522,.016,c,print_tile(2+j,STONE))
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

func sanctuary():pass
func fellowship():pass
func shelter():
	layer="story"
	at(0,0,0)
	box(0,.03,1,.4,.03,.2,RED)
	layer="wear"
	box(-.1,.04,1,.4,.03,.2,RED)
