extends "res://scenes/dev/architecture/creek/residential.gd"
## Mill Road, 1948–1971. Each 10 m frontage owns its left party wall.
const SIGN=["942f25","19665f","292548"]
const BAND=["e9af42","75b3a4","9971b9"]
const BROWN="784636"
const SOURCE="merchants.gd::"
var tenant:int
var label:String
var lamp_tone:String

func build(index:int)->void:
	style=index
	tenant=index-5
	name=["Miller & Sons","Hollow Creek","Moonlight"][tenant]
	label=SIGN[tenant]
	trim=BAND[tenant]
	paint=["a4513e","e4dabc","62526b"][tenant]
	paper=["e4c794","dfebd9","756484"][tenant]
	lamp_tone=["fff1c0","e1fff7","ffd4ff"][tenant]
	set_meta("retail_bulb",[Color(1.,.96,.92),Color(.81,1.14,1.45),Color(.94,.682,1.57)][tenant])
	width=4.84
	depth=7.
	joint_span=24
	joint_origin=Vector3(12,1,12)
	cover.footprint=Rect2(-4.88,-7.05,9.76,14.22)
	begin()
	add_child(glass_above)
	shop_shell()
	pavement()
	fit_out()
	events()
	batch_glass(layers.glass)
	finish()
	for node in batch_nodes.values():
		if node.multimesh.mesh==chamfer:bevel_batches.append(node.multimesh)
	plants.planting=planting
	plants.setup(self)
	field=SunMap.bake(illumination.bind(0))
	use_light(mat,field)
	mat.set_shader_parameter("tenant",tenant+1)
	cover.setup(mat,[layers.roof])
	condition(false)
	stops=[["Cửa chính",0,8.46],["Quầy bên trái",0,4.637],["Tủ bên phải",3.02,1.6],["Giữa cửa hàng",0,2.458],["Cuối lối đi",0,-1.218],["Kho hàng",-2.9,-5.22],["Nhận hàng",-2.9,-8.68],["Mặt phố",0,9.94]]
	shots=[["Mặt tiền",-2.29,1.69,16.8,0,2.37,6.5],["Qua cửa",0,1.62,6.03,0,1.25,-2.6],
		["Quầy",-.17,1.56,5.958,-3.473,1.133,4.1],["Tường bên",1.43,1.61,3.22,4.5,1.27,1.35],
		["Kệ hàng",3.099,1.52,2.571,1.39,1.042,1.326],["Gian sau",-2.909,1.56,-4.491,1.534,1.325,-5.36],
		["Hẻm giao hàng",-5.738,2.11,-14.3,-.91,1.94,-7.],
		["Trưng bày",.102,1.477,3.55,3.706,1.26,5.79],["Cuối cửa hàng",-2.89,1.59,-1.059,1.122,1.32,-2.965],
		["Dọc phố",-6.477,1.54,11.667,1.39,2.21,7.28]]
	if tenant==1:shots[2]=["Quầy thuốc",-.61,1.59,-.336,1.73,1.297,-2.64]
	if tenant==2:shots[7]=["Phim mới",.08,1.51,3.947,3.24,1.372,6.279]

func illumination(x:float,z:float,_level:int)->Color:
	var margin=minf(width-absf(x),depth-absf(z))
	var sky=.135+.54*exp(-maxf(depth-z,0.)*.316)
	var fill=.122
	for bulb in lamps_at[0]:fill+=.704/(1.+.424*bulb.distance_squared_to(Vector2(x,z)))
	var spill=.76*exp(-.235*(z-7.67)**2)*maxf(0.,1.-(x/5.05)**4)
	return Color(sky,minf(.96,fill),spill,smoothstep(-.07,.21,margin))

func planting(f,stage:int)->void:
	f.shrub(Vector3(4.364,.471,7.619),.594,tenant!=0)
	if stage:
		for j in 5:f.shrub(Vector3(-4.58+j*.38,.012,7.29),.313,j==2)

func condition(value:bool):
	super.condition(value)
	layers.reserve.visible=not value and interior_shown

func observe(loc:Vector3,follow:bool,force:bool,lower:bool,dist:float,close:bool,eye:Vector3)->void:
	super.observe(loc,follow,force,lower,dist,close,eye)
	layers.goods.visible=interior_shown
	layers.reserve.visible=interior_shown and not aged
	layers.glass.visible=interior_shown or follow

func plate(t:int,base_kind:=CLOTH)->int:
	return (256+t-84)*32+base_kind

func shop_shell():
	at(0,0,0)
	layer="floor"
	box(0,-.086,0,10.,.172,14.36,["a47750","e2ded2","574458"][tenant],[WOOD,TILE,CLOTH][tenant])
	layer="walls"
	for x in ([-5.,5.] if tenant==2 else [-5.]):
		base(x,1.68,0,.32,3.36,14.334,paint,BRICK,0.)
	for d in [-1,1]:
		box(d*4.819,1.68,0,.042,3.36,13.66,paper,BLOCK)
		box(d*4.762,.138,0,.075,.276,13.658,label,WOOD)
		box(d*4.774,2.876,0,.05,.208,13.657,trim,WOOD)
		box(d*4.774,2.703,0,.051,.084,13.657,label,WOOD)
	# One opening through the back partition, one through the delivery wall.
	for z in [-3.48,-7.]:
		var back=z< -5.
		var c=paint if back else paper
		var thick=.332 if back else .191
		var hi=3.36
		for part in [[-4.84,-4.],[-1.8,4.84]]:
			base((part[0]+part[1])/2.,hi/2.,z,part[1]-part[0],hi,thick,c,BRICK if back else BLOCK,0.)
		box(-2.9,2.85,z,2.2,1.02,thick,c,BLOCK)
		for side in [-1,1]:
			base(-2.9+side*.969,1.17,z,.262,2.34,thick+.069,label,METAL,.017)
		box(-2.9,2.44,z,2.205,.2,thick+.077,label,METAL)
		word("EXIT" if back else "STAFF",-2.9,2.444,z+thick*.5+.047,.026,CREAM)
		if back:
			base(-3.661,1.159,z+.993,.115,2.318,1.646,IRON,METAL)
			box(-3.56,1.01,z+1.641,.102,.09,.174,SILVER,METAL)
	# Recessed shopfront. Four lights above masonry stall risers.
	for side in [-1,1]:
		var x=side*2.994
		base(side*4.636,1.68,7.,.408,3.36,.334,paint,BRICK,0.)
		base(side*1.34,1.68,6.594,.432,3.36,1.146,paint,BRICK,0.)
		box(side*1.34,.228,7.183,.475,.456,.111,TRIM,STONE,.014)
		base(x,.27,7.,2.876,.54,.331,paint,BRICK)
		box(x,.559,7.04,2.959,.129,.469,TRIM,STONE,.016)
		box(x,3.049,7.,2.876,.622,.33,paint,BRICK)
		for xx in [-1.367,0.,1.367]:box(x+xx,1.68,7.,.134,2.114,.213,label,METAL,.012)
		for y in [.681,2.266,2.688]:box(x,y,7.,2.876,.109,.22,label,METAL)
		pane(x,1.682,7.,2.86,2.11)
		hit(x,1.68,7.,2.876,2.12,.16)
		base(side*1.008,1.204,6.203,.232,2.408,.296,label,METAL)
	box(0,2.884,6.59,2.248,.952,1.146,paint,BRICK)
	box(0,2.495,6.211,2.257,.189,.322,trim,METAL)
	base(-.813,1.189,5.286,.124,2.378,1.736,label,METAL)
	box(-.743,1.42,5.283,.034,1.544,1.439,"527078",GLAZE)
	box(-.681,1.09,4.65,.091,.425,.067,CREAM,METAL)
	word("OPEN",0,2.507,6.382,.026,WHITE_INK,.48)
	layer="roof"
	box(0,3.47,0,9.999,.22,14.34,"454847",TAR)
	var h=[5.28,4.764,5.019][tenant]
	box(0,(3.58+h)*.5,6.989,10.,h-3.58,.362,paint,BRICK)
	box(0,h+.073,7.,9.996,.146,.604,TRIM,STONE,.016)
	box(0,h-.143,7.204,9.997,.11,.142,trim,METAL)
	for x in ([-4.894,4.894] if tenant==2 else [-4.894]):
		box(x,3.77,-.185,.212,.38,13.61,paint,BRICK)
		box(x,4.016,-.185,.218,.112,13.59,IRON,METAL)
	box(0,3.769,-7.065,10.,.378,.21,paint,BRICK)
	box(0,4.017,-7.065,10.,.118,.253,SILVER,METAL)
	for unit in [-1.98,1.12]:
		box(unit,3.919,-3.31,1.882,.678,1.427,"92948d",ink(56,METAL))
		box(unit,4.313,-3.31,1.98,.11,1.543,SILVER,METAL)
		box(unit,4.405,-3.31,1.087,.074,.921,IRON,RIB)
	box(.04,3.71,-3.31,1.31,.226,.293,IRON,METAL)
	front_sign()
	for q in [Vector2(-2.46,4.13),Vector2(2.46,4.13),Vector2(-2.45,.024),Vector2(2.45,.024),Vector2(0,-2.217),Vector2(.58,-5.21)]:
		at(q.x,0,q.y)
		lamps_at[0].append(q)
		tag_item("row_light","Đèn dài cửa hiệu","light",str(q),tenant,SOURCE+"shop_shell","Kho" if q.y< -3 else "Gian hàng")
		box(0,3.276,0,1.936,.168,.44,IRON,METAL)
		box(0,3.132,0,1.827,.12,.359,lamp_tone,CHINA,.02,1.21)
		emitter(0,2.861,0,4.83,1.56 if tenant!=2 else 1.29,1)
		end_item()

const WHITE_INK="fff4da"
func front_sign():
	var h=[4.167,3.949,4.064][tenant]
	var face=[CREAM,label,label][tenant]
	var tone=[BROWN,WHITE_INK,GOLDEN][tenant]
	box(0,h,7.249,9.44,1.331,.257,label,METAL,.021)
	box(0,h,7.403,9.227,1.156,.088,face,WOOD)
	box(-3.961,h,7.46,1.155,1.089,.071,label,plate(84+tenant),0,.476)
	if tenant==0:
		word("MILLER & SONS",.476,h+.189,7.456,.081,tone,.37)
		word("HARDWARE",.476,h-.316,7.456,.047,RED,.41)
	elif tenant==1:
		word("HOLLOW CREEK",.53,h+.178,7.456,.079,tone,.36)
		word("PHARMACY",.53,h-.317,7.456,.046,"ddffbd",.53)
	else:
		word("MOONLIGHT",-.658,h,7.456,.089,tone,.992)
		word("VIDEO",3.183,h,7.456,.08,"ffc9fc",.929)
	if tenant==0:
		for i in 16:
			var x=(i-7.5)*.582
			var c=trim if i%2==0 else CREAM
			frame=Transform3D(Basis(Vector3.RIGHT,.286),Vector3(x,3.138,7.897))
			box(0,0,0,.582,.145,1.622,c,CLOTH)
			at(0,0,0)
			box(x,2.793,8.636,.582,.228,.116,c,CLOTH)
		for x in [-4.31,4.31]:box(x,2.848,7.827,.071,.083,1.535,IRON,METAL)
	else:
		var w=9.391 if tenant==1 else 8.57
		box(0,3.014,7.884,w,.358,1.586,label,METAL,.031)
		box(0,3.061,8.694,w+.036,.089,.094,trim,METAL,0,.55)
		box(0,2.902,8.697,w+.027,.067,.096,WHITE_INK if tenant==1 else "ffabcc",METAL,0,.839)
	for x in [-2.91,0.,2.91]:
		box(x,2.819,8.078,1.129,.125,.212,lamp_tone,CHINA,0,1.26)
		emitter(x,2.598,8.208,4.16,1.95,3)
const GOLDEN="ffcd65"

func pavement():
	at(0,0,0)
	layer="yard"
	box(0,-.078,8.604,10.,.151,2.871,"cbbfa9",STONE)
	for i in range(-2,3):box(i*2.,-.002,8.604,.024,.003,2.831,"887f70",STONE)
	box(0,-.068,10.112,10.,.127,.136,"ede0b5",STONE)
	at(4.364,0,7.619)
	tag_item("trough","Bồn hoa phố","decor","entry",tenant,SOURCE+"pavement")
	base(0,.222,0,.673,.444,.708,paint,BRICK,.025)
	box(0,.473,0,.728,.081,.756,CREAM,STONE)
	box(0,.522,0,.617,.03,.645,"51382a",TAR)
	end_item()
	at(-4.07,0,7.53)
	if tenant==2:
		tag_item("return_slot","Thùng trả băng","shop","sidewalk","night",SOURCE+"pavement")
		base(0,.528,0,.88,1.056,.658,label,METAL,.036)
		box(0,1.084,0,.959,.114,.764,trim,METAL,.017)
		box(0,.765,.343,.75,.484,.043,label,plate(115))
		box(0,.291,.344,.679,.348,.053,trim,ink(63,METAL))
		end_item()
	else:
		tag_item("easel","Bảng quảng cáo","shop","sidewalk",tenant,SOURCE+"pavement")
		hit(0,.587,0,.864,1.174,.57)
		for side in [-1,1]:
			for x in [-.36,.36]:box(x,.59,.216*side,.101,1.18,.104,HONEY,WOOD)
			box(0,.716,side*.235,.877,.886,.078,CORD,WOOD)
		box(0,.716,.284,.787,.78,.037,label,plate(118+tenant))
		end_item()
	at(0,0,-7.,180)
	box(0,-.086,.81,10.,.134,1.317,"aa9784",STONE)
	for x in [-4.543,4.483]:
		box(x,1.938,.252,.149,3.861,.145,SILVER,METAL)
		for y in [.344,2.81,3.812]:box(x,y,.19,.206,.099,.348,IRON,METAL)
		box(x,.081,.382,.17,.16,.396,IRON,METAL)
	box(.39,1.52,.279,.684,1.098,.235,IRON,ink(71,METAL))
	box(.39,.487,.24,.095,.969,.077,SILVER,METAL)
	box(2.9,2.693,.364,.821,.166,.431,IRON,METAL)
	box(2.9,2.572,.38,.729,.084,.321,BULB,CHINA,0,.96)
	word("STAFF",2.9,2.385,.227,.025,CREAM)
	at(2.641,0,-7.968,180)
	tag_item("skip","Thùng rác công nghiệp","utility","alley",tenant,SOURCE+"pavement")
	base(0,.647,0,2.231,1.131,1.263,"476157",METAL,.054)
	for i in [-1,1]:
		box(.582*i,1.247,0,1.148,.102,1.341,INK,RIB,.013)
		for d in [-1,1]:box(.897*i,.069,.46*d,.177,.138,.181,IRON,METAL)
		box(.903*i,.64,.638,.108,.945,.093,IRON,METAL)
	box(0,.777,.649,.717,.43,.037,SUN,ink(71,METAL))
	end_item()

func fit_out():
	layer="decor"
	at(0,0,0)
	box(0,.01,4,2,.02,.9,label,CLOTH)
func events():
	for group in ["goods","wear","reserve","story"]:
		layer=group
		box(1,.32,1,.1,.6,.1,label,WOOD)
