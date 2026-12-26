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
	rooms=[[Rect2(-5,-7,10,3.53),0,"Kho"],[Rect2(-5,-3.47,10,10.47),0,"Gian hàng"]]
	at(0,0,5.42)
	box(0,.009,0,1.543,.018,1.13,label,CLOTH)
	box(0,.019,.36,1.47,.005,.049,trim,CLOTH)
	for i in 2:
		var side=2*i-1
		at(side*1.435,0,1.421,side*90)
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
	for x in [-.349,.349]:box(x,.69,0,.034,.928,.038,IRON,METAL)

func sales_rack(slot,w,island,j):
	var rows=3 if island else 5
	var h=.212+rows*.405
	var d=.948 if island else .598
	var steel=[BROWN,"c4d4c8","3c354b"][tenant]
	var title=[["PAINT","SUPPLIES","TOOLS","TOOLS","REPAIR","SUPPLIES"],["CARE","FIRST AID","CARE","FIRST AID","CARE","RX"],["ACTION","FAMILY","HORROR","SCI-FI","ACTION","FAMILY"]][tenant][j]
	tag_item(["hardware_run","otc","rental"][tenant],["Kệ kim khí","Kệ dược phẩm","Kệ cho thuê VHS"][tenant],"shop",slot,str(slot,"-",title),SOURCE+"sales_rack")
	part_name="Khung kệ"
	hit(0,h*.5,0,w,h,d)
	box(0,.079,0,w,.158,d,steel,METAL)
	var root=frame
	var z=0. if island else -.246
	box(0,h*.5+.079,z,w-.156,h-.158,.085,steel,METAL)
	for s in [-1,1]:
		box(s*(w*.5-.049),h*.5+.079,0,.098,h-.158,d,label,METAL,.012)
	for i in rows+1:
		box(0,.179+i*.405,0,w-.196,.078,d,steel if i!=rows else trim,METAL)
	for side in ([1,-1] if island else [1]):
		frame=root.rotated_local(Vector3.UP,PI if side<0 else 0.)
		layer="decor"
		part_name="Đầu kệ"
		box(0,h-.002,side*z,1.748,.278,.103,label,METAL)
		word(title,0,h-.002,side*z+.055,.023,WHITE_INK,.09)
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
			box(0,1.604,.181,w-.234,1.116,.127,HONEY,plate(89))
			layer="reserve"
			box(0,1.604,.254,w-.234,1.116,.017,HONEY,plate(87+j-2))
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
		box(-.542,1.081,0,.778,.174,.59,IRON,METAL)
		box(-.542,1.353,-.061,.691,.37,.413,INK,plate(116),.031)
	end_item()
	if tenant>=1:
		furnishing_slot="service"
		computer(.29,.994,0.)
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
		box(0,1.694,-.535,2.282,1.127,.115,HONEY,plate(88))
		box(-.55,1.126,0,1.07,.476,.516,RED,ink(63,METAL))
	else:
		computer(-.206,.888,0.)
	at(-.32,0,-4.333,180)
	furnishing_slot="staff"
	chair(0,0)
	at(-4.724,1.716,-5.231,90)
	framed("local_poster","Thông báo địa phương",[48,70,67][tenant],1.428,1.076)

