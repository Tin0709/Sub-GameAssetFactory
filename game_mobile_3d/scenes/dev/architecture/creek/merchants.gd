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
	joint_span=18
	joint_origin=Vector3(9,1,9)
	cover.footprint=Rect2(-4.88,-7.05,9.76,14.22)
	begin()
	add_child(glass_above)
	shop_shell()
	if tenant==2 and "old_mill_block" not in OS.get_cmdline_user_args():rental_mural()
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
	stops=[["Cửa chính",0,8.46],["Quầy bên trái",0,4.637],["Tủ bên phải",3.02,1.6],["Giữa cửa hàng",0,2.458],["Cuối lối đi",0,-.24 if tenant==1 else -1.218],["Kho hàng",-2.9,-5.22],["Nhận hàng",-2.9,-8.68],["Mặt phố",0,9.94]]
	shots=[["Mặt tiền",-2.29,1.69,16.8,0,2.37,6.5],["Qua cửa",0,1.621,4.399,0,1.25,-2.6],
		["Quầy",-.068,1.598,3.748,-3.473,1.119,4.325],["Tường bên",1.936,1.589,3.406,4.5,1.27,1.35],
		["Kệ hàng",3.099,1.52,2.571,1.39,1.042,1.326],["Gian sau",-2.909,1.56,-4.491,1.534,1.325,-5.36],
		["Hẻm giao hàng",-5.738,2.11,-14.3,-.91,1.94,-7.],
		["Trưng bày",.102,1.477,3.55,3.706,1.26,5.79],["Cuối cửa hàng",-1.477,1.67,-.584,1.422,1.48,-2.965],
		["Dọc phố",-6.477,1.54,11.667,1.39,2.21,7.28]]
	if tenant==1:shots[8]=["Góc chờ",-.375,1.619,4.131,-4.104,1.219,4.061]
	if tenant==1:shots[2]=["Quầy thuốc",-.46,1.59,.431,1.73,1.297,-2.64]
	if tenant==2:shots[7]=["Phim mới",.08,1.51,3.947,3.24,1.372,6.279]

# Emissive residential glass swamped the merchandise under the shop awnings.
func light_windows()->void:
	glass_mat.set_shader_parameter("room_glow",0.)
	glass_mat.set_shader_parameter("tint",Color("abbeca30"))

func illumination(x:float,z:float,_level:int)->Color:
	var margin=minf(width-absf(x),depth-absf(z))
	var sky=.135+.54*exp(-maxf(depth-z,0.)*.316)
	var fill=.122
	for bulb in lamps_at[0]:fill+=.704/(1.+.424*bulb.distance_squared_to(Vector2(x,z)))
	var spill=.76*exp(-.235*(z-7.67)**2)*maxf(0.,1.-(x/5.05)**4)
	return Color(sky,minf(.96,fill),spill,smoothstep(-.07,.21,margin))

func planting(f,stage:int)->void:
	f.shrub(Vector3(4.364,.396,7.619),.594,tenant!=0)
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
	return (288+t-84)*32+base_kind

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
	hit(-.813,1.189,5.286,.124,2.378,1.736)
	at(-.813,0,5.286,90)
	for edge in [-.801,.801]:box(edge,1.189,0,.134,2.378,.124,label,METAL,.012)
	box(0,.222,0,1.468,.444,.118,label,METAL)
	box(0,2.31,0,1.468,.136,.118,label,METAL)
	box(0,1.073,0,1.468,.098,.116,label,METAL)
	pane(0,1.343,0,1.468,1.798)
	at(0,0,0)
	box(-.724,1.09,4.501,.103,.425,.067,CREAM,METAL)
	word("OPEN",0,2.507,6.382,.026,WHITE_INK,.48)
	layer="roof"
	box(0,3.47,0,9.999,.22,14.34,"454847",TAR)
	var h=[5.28,4.764,5.019][tenant]
	box(0,(3.58+h)*.5,6.989,10.,h-3.58,.362,paint,BRICK)
	box(0,h+.073,7.,9.996,.146,.604,TRIM,STONE,.016)
	box(0,h-.143,7.204,9.997,.11,.142,trim,METAL)
	for x in ([-4.894,4.894] if tenant==2 else [-4.894]):
		box(x,3.77,-.076,.212,.38,13.768,paint,BRICK)
		box(x,4.016,-.06525,.218,.112,13.7465,IRON,METAL)
	box(0,3.769,-7.065,10.,.378,.21,paint,BRICK)
	box(0,4.017,-7.065,10.,.118,.253,SILVER,METAL)
	if "old_mill_block" in OS.get_cmdline_user_args():
		for unit in [-1.98,1.12]:
			box(unit,3.919,-3.31,1.882,.678,1.427,"92948d",ink(56,METAL))
			box(unit,4.313,-3.31,1.98,.11,1.543,SILVER,METAL)
			box(unit,4.405,-3.31,1.087,.074,.921,IRON,RIB)
		box(-.43,3.71,-3.31,1.25,.226,.293,IRON,METAL)
	else:
		preload("../main_rooftops.gd").build(self)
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
		box(x,2.955 if tenant==0 else 2.79,8.078,1.129,.125,.212,lamp_tone,CHINA,0,1.26)
		emitter(x,2.598,8.208,4.16,1.95,3)
const GOLDEN="ffcd65"

func rental_mural():
	# Street-facing graphic on the exposed end wall, high enough for a
	# wagon parked below. The art stays on the wall during roof cutaways.
	layer="walls"
	at(5.16,2.297,1.061,90.)
	box(0,0,.022,7.52,1.449,.044,"b29278",WOOD)
	box(0,0,.054,7.36,1.299,.024,"39304e",METAL)
	box(-2.941,.013,.093,1.127,1.106,.054,label,plate(86))
	word("RENTALS",1.222,.025,.085,.093,"efd791",0.)
	word("VHS",-1.508,.104,.083,.076,"efe1c1",0.)
	for j in 3:box(-1.507,-.284-j*.085,.078,1.531-.223*j,.062,.024,["b87874","cf985e","f2ca77"][j])
	at(0,0,0)

func pavement():
	at(0,0,0)
	layer="yard"
	box(0,-.078,8.604,10.,.151,2.871,"cbbfa9",STONE)
	for i in range(-2,3):box(i*2.,-.002,8.604,.024,.003,2.831,"887f70",STONE)
	box(0,-.068,10.112,10.,.127,.136,"ede0b5",STONE)
	at(4.364,0,7.619)
	tag_item("trough","Bồn hoa phố","decor","entry",tenant,SOURCE+"pavement")
	hit(0,.222,0,.673,.444,.708)
	surround(0,.217,0,.673,.434,.708,paint,BRICK,0,0,.531,.573)
	surround(0,.474,0,.725,.08,.756,CREAM,STONE,0,0,.531,.573)
	box(0,.201,0,.531,.402,.573,"51382a",print_face(20,TAR,Faces.TOP))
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
	hit(0,.647,0,2.231,1.131,1.263)
	bin_body(2.231,1.196,1.263,false)
	end_item()

func fit_out():
	layer="decor"
	rooms=[[Rect2(-5,-7,10,3.53),0,"Kho"],[Rect2(-5,-3.47,10,10.47),0,"Gian hàng"]]
	at(0,0,5.42)
	box(0,.009,0,1.543,.018,1.13,label,CLOTH)
	box(0,.019,.36,1.47,.005,.049,trim,CLOTH)
	for i in 2:
		var side=2*i-1
		at(side*1.435,0,2.034 if tenant==1 else 1.421,side*90)
		sales_rack("aisle"+str(i),3.166,true,i)
		at(4.487,0,.091+2.387*i,-90)
		sales_rack("wall"+str(i),2.315,false,i+2)
	at(-4.483,0,-.431,90)
	sales_rack("west",2.739,false,4)
	at(-4.483,0,1.951,90)
	sales_rack("west2",1.88,false,5)
	delivery()
	if tenant==1:pharmacy()
	else:
		at(-2.905,0,4.141,90)
		till(2.21)
		if tenant==0:hardware()
		else:video_shop()
	at(-2.98,0,6.538)
	tag_item("window_display","Tủ kính mặt phố","shop","front",tenant,SOURCE+"fit_out")
	base(0,.349,0,2.529,.698,.608,label,WOOD)
	box(0,.743,0,2.61,.09,.62,trim,WOOD)
	for j in 3:
		box((j-1)*.797,1.114,0,.728,.652,.269,label,plate([90+j,94+j,101+j][tenant]))
	end_item()
	at(-2.862,1.911,6.809)
	box(0,0,0,1.025,.493,.075,label,METAL)
	word(["REPAIR","RX","RENTALS"][tenant],0,0,.045,.022,CREAM,.922)
	for x in [-.349,.349]:box(x,.843,0,.034,1.234,.038,IRON,METAL)

func sales_rack(slot,w,island,j):
	var rows=3 if island else 5
	var h=.212+rows*.405
	var d=.948 if island else .598
	var steel=[BROWN,"c4d4c8","3c354b"][tenant]
	var title=[["PAINT","SUPPLIES","TOOLS","TOOLS","REPAIR","SUPPLIES"],["CARE","FIRST AID","CARE","FIRST AID","CARE","RX"],["ACTION","FAMILY","HORROR","SCI-FI","ACTION","FAMILY"]][tenant][j]
	tag_item(["hardware_run","otc","rental"][tenant],["Kệ kim khí","Kệ dược phẩm","Kệ cho thuê VHS"][tenant],"shop",slot,str(slot,"-",title),SOURCE+"sales_rack")
	part_name="Khung kệ"
	hit(0,h*.5,0,w,h,d)
	box(0,.07,0,w,.14,d,steel,METAL)
	var root=frame
	var z=0. if island else -.246
	box(0,h*.5+.079,z,w-.156,h-.158,.085,steel,METAL)
	for s in [-1,1]:
		box(s*(w*.5-.049),h*.5+.079,0,.098,h-.158,d,label,METAL,.012)
	for i in rows+1:
		if not island and tenant==0 and j in [2,3] and i in [3,4]:continue
		box(0,.179+i*.405,0,w-.196,.078,d,steel if i!=rows else trim,METAL)
	for side in ([1,-1] if island else [1]):
		frame=root.rotated_local(Vector3.UP,PI if side<0 else 0.)
		layer="decor"
		part_name="Đầu kệ"
		var head_z:=0. if island else .242
		if side==1:box(0,h+.138,head_z,1.748,.278,.103,label,METAL)
		word(title,0,h+.153,head_z+.055,.023,WHITE_INK,.09)
		part_name="Hàng hóa"
		for i in rows:
			var count_run=3 if w>2.8 else 2
			var span=(w-.244)/count_run
			for col in count_run:
				var k=(i*3+j*11+col*7+side*5+10)
				var art=[90+k%4,94+k%6,108+k%6][tenant]
				if tenant==2 and (i==1 or i==4):art=117
				layer="reserve" if k%5<([2,3,1][tenant]) else "goods"
				var x=(col-(count_run-1)*.5)*span
				var y=.218+i*.405
				var size=.306-.024*(k%3)
				var front=.266 if island else .061
				if not island and tenant==0 and j in [2,3] and i>1:continue
				box(x,y+size*.5,front,span-.037,size,.351,MIXED[k%6],plate(art,PACK))
				if tenant==1 and k%3==0:box(x,y+size+.012,front,span-.083,.024,.322,MILK,PLASTIC)
		if not island and tenant==0 and j in [2,3]:
			layer="decor"
			box(0,1.5965,.181,w-.234,1.139,.127,HONEY,plate(89))
			layer="reserve"
			box(0,1.5965,.254,w-.234,1.139,.017,HONEY,plate(87+j-2))
	layer="decor"
	frame=root
	end_item()

const MIXED=["9e4e37","729599","c8a359","8a9765","987683","795646"]
func till(w):
	var c=HONEY if tenant==0 else label
	tag_item("shop_till","Quầy thanh toán","shop","sales",tenant,SOURCE+"till")
	part_name="Quầy"
	base(0,.455,0,w-.113,.91,.914,c,WOOD)
	box(0,.952,0,w,.084,1.064,CREAM if tenant==1 else BROWN,WOOD,.034)
	box(0,.702,.471,w-.107,.115,.068,trim,METAL)
	box(0,.334,.471,.596,.549,.064,label,plate(84+tenant))
	if tenant!=2:
		part_name="Máy tính tiền"
		point_of_sale(-.573,.994,0,.704,true)
	end_item()
	if tenant>=1:
		furnishing_slot="service"
		var desk:=frame
		frame=frame.translated_local(Vector3(.81 if tenant==1 else .60,0,0)).rotated_local(Vector3.UP,PI)
		computer(0,.994,0.)
		frame=desk
	if tenant==2:
		tag_item("snacks","Kẹo và đồ ăn vặt","shop","till","gum",SOURCE+"till")
		for j in 2:
			box(-.668,1.046+j*.236,.195-j*.348,.674,.104,.356,trim,METAL)
			box(-.668,1.168+j*.236,.195-j*.348,.635,.14,.297,RED,plate(114))
		box(-.668,1.112,-.166,.631,.236,.327,label,WOOD)
		end_item()

func framed(id,title,art,w,h):
	tag_item(id,title,"decor",str(art),str(art),SOURCE+"framed")
	box(0,0,0,w,h,.078,BROWN if tenant==0 else INK,WOOD)
	box(0,0,.044,w-.094,h-.094,.014,paper,plate(art) if art>=84 else ink(art,CLOTH))
	if id=="benefit":
		box(0,.698,0,w,.317,.078,CREAM,WOOD)
		word("SFVFD",0,.698,.041,.041,RED)
	end_item()

func delivery():
	at(3.99,0,-5.26,-90)
	tag_item("stock_bay","Kệ dự trữ","shop","stock",tenant,SOURCE+"delivery","Kho")
	hit(0,1.157,0,2.596,2.314,.83)
	for x in [-1.231,1.231]:
		for z in [-.346,.346]:box(x,1.149,z,.127,2.298,.127,IRON,METAL)
	for j in 4:
		box(0,.156+j*.676,0,2.34,.102,.815,IRON,METAL)
		if j<3:
			for side in [-1,1]:
				box(side*.572,.467+j*.676,0,1.045,.52,.634,"bd9064",ink(75,WOOD))
				word(["TOOLS","RX","VIDEO"][tenant],side*.572,.471+j*.676,.323,.026,INK,0)
	end_item()
	at(1.67,0,-6.369)
	furnishing_slot="records"
	cabinet(0,0)
	at(-.431,0,-6.172)
	furnishing_slot="back"
	table(2.398,1.094,.888)
	mug(.847,.888,0,trim)
	if tenant==0:
		box(0,1.694,-.606,2.282,1.127,.115,HONEY,plate(88))
		box(-.55,1.126,0,1.07,.476,.516,RED,ink(63,METAL))
	else:
		computer(-.206,.888,0.)
	at(-.56,0,-4.548)
	furnishing_slot="staff"
	chair(0,0)
	at(-4.759,1.716,-5.231,90)
	framed("local_poster","Thông báo địa phương",[48,70,67][tenant],1.428,1.076)


func hardware():
	at(1.289,0,-2.96)
	tag_item("repair_bench","Bàn sửa của nhà Miller","utility","saw","mustard",SOURCE+"hardware")
	base(0,.512,0,4.087,1.024,.837,BROWN,WOOD)
	box(0,1.081,0,4.194,.114,.961,HONEY,WOOD,.028)
	for i in 3:box((i-1)*1.318,.513,.448,1.279,.924,.091,RED,ink(63,METAL))
	box(0,1.953,-.343,4.035,1.422,.106,HONEY,ink(72,WOOD))
	for x in [-.77,.77]:box(x,2.228,-.410,.084,1.43,.03,BROWN,WOOD)
	box(0,2.866,-.343,1.94,.404,.106,CREAM,WOOD)
	word("REPAIR",0,2.866,-.287,.046,BROWN,0)
	end_item()
	for j in 5:
		var big=j in [1,3]
		at(.026+j*.649,2.03,-3.193)
		tag_item(["claw","axe","saw","spade","spanner"][j],["Búa nhổ đinh","Rìu trại","Cưa tay","Xẻng","Cờ lê"][j],"utility","hook","mill",SOURCE+"hardware")
		box(0,.174 if j==4 else .235,-.073,.112,.055,.112,IRON,METAL)
		if j==2:
			sculpt(Form.SAW,0,-.119,0,.231,.721,.04,SILVER,print_face(78,METAL,Faces.PAIR))
			sculpt(Form.HANDLE,0,.308,0,.35,.176,.092,RED,print_face(79,WOOD,Faces.PAIR))
		elif j==4:
			sculpt(Form.WRENCH,0,-.084,0,.237,.907,.072,SILVER,print_face(80,METAL,Faces.PAIR))
		else:
			box(0,-.164 if j==3 else -.084,0,.074,.862 if j==3 else (1.022 if big else .681),.074,WALNUT,print_face(61,WOOD,Faces.WRAP))
			if j==0:
				box(.081,.238,0,.276,.119,.142,IRON,print_face(81,METAL,Faces.PAIR))
				for dz in [-.038,.038]:sculpt(Form.HOOK,-.129,.206,dz,.187,.172,.048,IRON,print_face(81,METAL,Faces.PAIR))
			if j==1:sculpt(Form.AXE,.094,.355,0,.409,.308,.137,RED,print_face(82,METAL,Faces.PAIR))
			if j==3:
				box(0,.27,0,.236,.048,.095,HONEY,WOOD)
				sculpt(Form.HANDLE,0,.36,0,.243,.192,.108,HONEY,print_face(79,WOOD,Faces.PAIR))
				sculpt(Form.SPADE,0,-.516,0,.298,.37,.097,IRON,print_face(83,METAL,Faces.PAIR))
		end_item()
	at(-1.328,2.01,-3.3455)
	framed("millers","Ảnh gia đình Miller",67,.82,.735)
	at(2.991,0,5.969,180)
	tag_item("timber","Giá gỗ sửa nhà","utility","front","oak",SOURCE+"hardware")
	base(0,.214,0,2.862,.428,.789,CORD,WOOD)
	for j in 7:
		var h=1.028+(.215*((j*4)%3))
		box((j-3)*.36,.428+h*.5,0,.317,h,.291,HONEY if j%2 else OAK,WOOD,0.,0.,true)
	box(0,.852,.184,2.791,.11,.15,IRON,METAL)
	end_item()
	at(4.759,1.843,4.782,-90)
	framed("derby_ad","Giải câu cá",48,1.059,.967)
	at(-2.905,.994,4.141,90)
	for j in 3:
		tag_item("torch","Đèn pin dã ngoại","utility",str(j),"safety",SOURCE+"hardware")
		box(.323+j*.218,.137,0,.135,.274,.135,trim,print_face(84,METAL,Faces.WRAP))
		box(.323+j*.218,.323,0,.186,.098,.186,INK,print_face(85,GLAZE,Faces.TOP))
		end_item()

func pharmacy():
	at(1.159,0,-1.28)
	till(4.736)
	at(-.572,.994,-1.274)
	tag_item("desk_phone","Điện thoại hiệu thuốc","office","rx","linen",SOURCE+"pharmacy")
	land_set(.435,CREAM,IRON)
	end_item()
	at(.943,0,-3.189)
	tag_item("dispensary","Tủ cấp thuốc","shop","rx","mint",SOURCE+"pharmacy")
	base(0,.433,0,4.976,.866,.376,TEAL_RX,WOOD)
	box(0,1.69,-.135,4.974,1.648,.095,label,WOOD)
	for j in 4:
		# Medicines can disappear in the outbreak layer. Never strip the shelf with them.
		layer="decor"
		box(0,.897+j*.498,0,4.996,.071,.457,MILK,WOOD)
		if j==3:continue
		for i in 4:
			layer="reserve" if (i+j)%2==0 else "goods"
			box((i-1.5)*1.235,1.114+j*.498,.047,1.176,.363,.247,MILK,plate(94+(i+j)%6))
	layer="decor"
	box(0,2.694,0,4.989,.438,.286,label,WOOD)
	word("PRESCRIPTIONS",0,2.694,.151,.047,CREAM,.437)
	end_item()
	at(4.163,0,-2.837)
	tag_item("rx_fridge","Tủ lạnh y tế","shop","rx","white",SOURCE+"pharmacy")
	base(0,.982,0,1.,1.964,.938,MILK,print_face(86,METAL),0.)
	box(0,1.023,.503,.885,1.424,.081,"709496",print_face(87,GLAZE))
	box(-.21,1.846,.484,.47,.191,.054,IRON,print_face(101,METAL))
	box(-.368,1.14,.582,.067,.586,.081,IRON,METAL)
	end_item()
	for i in 2:
		at(-4.26,0,3.662+i*1.039,-90)
		furnishing_slot="wait"+str(i)
		chair(0,0)
	at(-4.759,1.72,4.061,90)
	framed("benefit","Quỹ tình nguyện SFVFD",70,1.255,1.081)
	at(2.935,0,6.193,180)
	tag_item("aid_kits","Bộ sơ cứu Creek Clinic","shop","front","red",SOURCE+"pharmacy")
	base(0,.451,0,2.493,.902,.756,TEAL_RX,print_face(88,WOOD))
	box(0,.96,0,2.594,.116,.803,MILK,STONE)
	for j in 3:
		var x=(j-1)*.774
		box(x,1.31,0,.692,.584,.328,"f7f4dd",print_face(89,PLASTIC,Faces.PAIR))
		sculpt(Form.HANDLE,x,1.662,0,.317,.122,.093,RED,METAL)
	end_item()
const TEAL_RX="538b7c"

func video_shop():
	at(1.239,0,-2.936)
	crt()
	at(2.663,0,-2.96)
	tag_item("vcr","Đầu đọc VHS","living","tv","stereo",SOURCE+"video_shop")
	base(0,.331,0,1.117,.662,.732,trim,WOOD)
	box(0,.768,0,.932,.212,.574,INK,PLASTIC,.026)
	box(-.119,.78,.292,.499,.061,.039,IRON,METAL)
	box(.287,.78,.303,.125,.049,.035,"70d4b1",GLAZE,0,.621)
	end_item()
	for j in 4:
		at(-.985+j*1.504,2.147,-3.3455)
		framed("film","Áp phích · "+FILMS[j],100+j,1.268,1.178)
	at(3.01,0,6.187,180)
	tag_item("premieres","Phim mới trong tuần","shop","front","gold",SOURCE+"video_shop")
	base(0,.948,0,2.805,1.896,.433,label,WOOD)
	at(3.01,0,6.187)
	for i in 2:box((i-.5)*1.34,1.231,.231,1.184,1.195,.038,NAVY_CASE,plate(102+i*3))
	at(3.01,0,6.187,180)
	for j in 2:
		box(0,.452+j*.683,.314,2.863,.094,.297,trim,WOOD)
		for i in 4:box((i-1.5)*.67,.792+j*.683,.281,.598,.583,.129,NAVY_CASE,plate(100+j*4+i))
	box(0,1.965,0,2.87,.331,.448,trim,METAL)
	word("NEW RELEASES",0,1.964,.237,.034,GOLDEN,.619)
	end_item()
	for i in 2:
		at(4.759,1.871,4.509+i*1.267,-90)
		framed("film","Áp phích · "+FILMS[i+4],104+i,1.119,1.438)
	at(-4.759,1.941,4.152,90)
	framed("film","Áp phích · "+FILMS[6],106,1.292,1.535)
	at(-4.759,1.836,5.477,90)
	framed("film","Áp phích · "+FILMS[7],107,1.139,1.346)
	at(-2.912,0,4.152,90)
	word("MEMBERS",0,.728,.515,.029,GOLDEN,.38)
	at(.586,.888,-5.87)
	land_set(.255,CREAM,INK)
	at(-.10,2.36,-6.787)
	box(0,0,-.029,3.23,.818,.079,CREAM,WOOD)
	word("PINE HOLLOW",0,.17,.013,.042,BROWN)
	word("MOTEL",0,-.17,.013,.045,BROWN)
const NAVY_CASE="302536"
const FILMS=["Nightfall '86","Highway Zero","Beyond Orion","The Last Ranger","Camp Blackwater","Summer at Willow Lake","Midnight Signal","Steel Patrol"]

func events():
	layer="wear"
	for i in 8:
		at(-4.36+i*.973,.007,7.496+sin(i*.915)*.707,i*57.)
		box(0,0,0,.216,.009,.172,"a97852",CLOTH)
	layer="story"
	if tenant==0:
		for i in 2:
			frame=Transform3D(Basis(Vector3.BACK,.143-.282*i),Vector3(2.992,1.28+i*.654,7.153))
			box(0,0,0,3.226,.178,.093,HONEY,WOOD)
		at(-3.886,0,-2.251,24)
		box(0,.338,0,.755,.676,.923,RED,ink(63,METAL))
	elif tenant==1:
		at(.149,1.596,-3.052)
		box(0,0,.1245,1.28,.767,.069,CREAM,ink(74,CLOTH))
		box(0,.504,.1245,1.28,.265,.069,CREAM,WOOD)
		word("CLINIC",0,.504,.161,.037,RED)
		for j in 4:
			at(2.33+j*.33,1.093,-.893)
			box(0,0,0,.31,.198,.131,MILK,plate(96))
	else:
		for i in 9:
			at(-1.694+.371*cos(i*2.39),.029,3.51+.29*i,i*53)
			frame=frame.rotated_local(Vector3.RIGHT,-PI*.5)
			box(0,0,0,.235,.143,.058,NAVY_CASE,plate(121))
		at(1.239,1.052,-2.578)
		box(0,0,0,.938,.535,.019,INK,GLAZE)
