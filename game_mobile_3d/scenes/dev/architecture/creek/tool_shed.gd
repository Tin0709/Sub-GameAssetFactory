extends "res://scenes/dev/architecture/creek/farm_kit.gd"

var county_access:=false

func build(index:int):
	name="Holloway Implements"
	prepare_lot(index,7.,4.)
	layer="walls"
	at(0,0,0)
	box(0,-.077,0,14.184,.162,8.279,"968672",STONE)
	base(0,1.912,-4.,14.21,3.824,.222,"755442",WOOD)
	for s in [-1.,1.]:
		base(s*7.,1.924,0,.241,3.848,8.057,"996044",WOOD)
		for j in 7:box(s*7.14,2.009,-3.832+j*1.299,.111,4.015,.143,PINE,WOOD)
	for j in 4:
		var x=-6.936+j*4.624
		for z in [-3.837,3.91]:
			base(x,1.94,z,.322,3.88,.318,OAK,WOOD)
			box(x,.258,z,.441,.516,.44,"898376",STONE)
		box(x,3.944,0,.287,.271,8.504,PINE,WOOD)
		for d in [-1,1]:
			if j+d<0 or j+d>3:continue
			beam(Vector3(x,3.,3.911),Vector3(x+d*.741,3.921,3.911),.19,PINE)
	layer="roof"
	for s in [-1,1]:
		box(0,3.904,3.931*s,14.497,.311,.239,OAK,WOOD)
		for i in 8:
			var z=s*(4.275-.57*i)
			box(0,4.167+.183*i,z,15.341,.209,.57,"536465",METAL)
			for side in [-1,1]:box(side*7.,3.923+.0915*i,z,.243,.35+.183*i,.57,BARN,WOOD)
	box(0,5.578,0,15.46,.114,.296,STEEL,METAL)
	for x in [-4.624,0.,4.624]:
		box(x,4.097,0,.223,.194,8.12,OAK,WOOD)
		pendant(x,3.621,0,4.04)
	layer="yard"
	at(0,-.033,5.401,8.)
	preload("fieldmaster.gd").new().build(self)
	layer="kit"
	at(-4.986,0,-3.221)
	bench("shed")
	at(-6.302,0,2.5)
	barrel("bay")
	at(5.,0,2.474)
	barrel("right")
	at(-5.418,0,.43,13.)
	barrow()
	at(0,0,-2.772)
	pallet()
	for j in 3:
		at(3.744+j*.962,0,-2.744)
		crate(str(j))
		at(-.64+j*.701,.218,-2.771)
		feed(str(j))
	yard()
	finish_lot(false)
	rooms=[[Rect2(-7,-4,14,8),0,"Kho máy"]]
	stops=[["Máy kéo",0,9.64],["Nhà kho",0,.84],["Công cụ",-4.3,-1.],["Kiện hàng",3.228,.41],["Hộp thư",13.,44.],["Cổng phía đông",7.,14.],["Vườn",-23.,44.],["Luống thử",-29.,7.]]
	shots=[["Máy kéo",4.46,1.528,10.746,.12,1.216,5.574],["Hông máy",-5.73,1.469,5.9,0,1.386,5.43],
		["Tay lái",-2.034,2.168,3.181,.157,1.627,5.21],["Ba gian",9.43,2.438,17.33,0,1.992,1.944],
		["Xe cút kít",-2.546,1.613,2.618,-4.366,.716,.264],["Bao cám",1.46,1.289,-.389,0,.729,-2.758],
		["Trước cổng",19.153,1.658,46.571,12.311,1.196,49.727],["Đồng cỏ",-38.462,1.726,-5.921,-26.,.77,7.643],
		["Máng nước",-15.478,1.51,52.547,-18.1,.71,49.45],["Kho phụ",-2.,1.67,11.273,0,1.65,-2.412]]

func barrow():
	tag_item("barrow","Xe cút kít","utility","bay","oxide","tool_shed.gd::barrow")
	hit(0,.516,0,.856,1.03,1.958)
	var start=frame
	frame=frame.translated_local(Vector3(0,.252,.692)).rotated_local(Vector3.BACK,PI*.5)
	round_piece(0,0,0,.5,.19,INK)
	round_piece(0,0,0,.25,.223,ZINC)
	frame=start
	box(0,.547,0,.694,.082,1.114,BARN,METAL)
	for s in [-1,1]:
		box(.365*s,.742,0,.069,.47,1.183,BARN,METAL)
		box(0,.742,.56*s,.667,.47,.074,SHADE,METAL)
		# Drop the handle behind the tray, support its underside, then rise from the axle.
		var knee=Vector3(.271*s,.471,-.66)
		var heel=Vector3(.241*s,.471,0.)
		beam(Vector3(.304*s,.779,-1.132),knee,.071,PINE)
		beam(knee,heel,.071,PINE)
		beam(heel,Vector3(.19*s,.247,.702),.071,PINE)
		box(s*.267,.265,-.42,.065,.535,.083,IRON,METAL)
		box(.115*s,.251,.691,.182,.087,.093,IRON,METAL)
	end_item()

func pallet():
	tag_item("skid","Pallet","utility","skid","pine","tool_shed.gd::pallet")
	hit(0,.106,0,2.33,.212,1.104)
	for j in 3:box((j-1)*1.076,.074,0,.145,.148,1.101,OAK,WOOD)
	for j in 5:box(0,.183,(j-2)*.222,2.322,.07,.164,PINE,WOOD)
	end_item()

func yard():
	layer="yard"
	# Cabin gate and road sign face south, local +X.
	at(12.994,-.098,49.,90)
	tag_item("holloway","Biển trang trại","decor","road","1926","tool_shed.gd::yard")
	for s in [-1.,1.]:
		outdoor_posts.append(frame*Vector3(1.169*s,0,0))
		base(1.169*s,1.056,0,.178,2.112,.199,OAK,WOOD)
		box(s*.729,1.402,.166,1.458,1.092,.053,IVORY,(364+int(s>0))*32+WOOD)
	box(0,1.401,.098,3.061,1.229,.123,PINE,WOOD)
	box(0,2.053,.083,3.247,.149,.407,ROOFING,METAL)
	end_item()
	at(13.783,-.098,40.87,90)
	tag_item("ruralmail","Hộp thư đường làng","decor","road","blue","tool_shed.gd::yard")
	outdoor_posts.append(frame.origin)
	base(0,.57,0,.162,1.14,.15,HONEY,WOOD)
	box(0,1.262,0,.396,.323,.687,"3d5563",METAL,.058)
	box(0,1.249,.346,.353,.26,.043,ZINC,print_face(98,METAL))
	box(.209,1.448,.073,.043,.473,.053,BARN,METAL)
	box(.21,1.673,.136,.058,.113,.167,BARN,METAL)
	end_item()
	for a in [[12.,52.,90,10],[12.,15.,90,9],[12.,-5.,90,5],[-13.,66.,90,7],[-13.,43.,-90,1],[-31.,43.,0,7],[-31.,66.,0,7],[-31.,66.,90,9]]:
		at(a[0],0,a[1],a[2])
		if county_access and a[1]==52.:
			# Same frontage ID and end posts, two clear runs flanking the
			# signed driveway. Local +X points east after the site rotation.
			rails(str(a[0],"_",a[1],"_",a[2]),2,false,2.19)
			at(12.,0,41.42,90.)
			rails("mill_east",6,false,(25.5-10.58)/6.)
			continue
		# Close each surveyed interval, with one owner for a shared corner post.
		var across:bool=a[2]==0
		var stride:=18./7. if across else (23./9. if a[0]==-31. else (20./9. if a[1]==15. else 2.55))
		rails(str(a[0],"_",a[1],"_",a[2]),a[3],false,stride,across or a[1]==-5.,across)
	at(-13.,0,45.55,-40.)
	rails("gate",1,true,2.55,true)
	at(-17.51,-.098,49.41)
	tag_item("stocktank","Máng nước","utility","pen","zinc","tool_shed.gd::yard")
	hit(0,.349,0,2.624,.698,1.114)
	surround(0,.366,0,2.624,.732,1.114,ZINC,print_face(97,METAL,Faces.WRAP),0,0,2.431,.949)
	box(0,.071,0,2.431,.142,.949,ZINC,METAL)
	box(0,.541,0,2.431,.033,.949,"527b78",GLAZE)
	end_item()
	at(-22.,-.098,67.)
	for s in [-1,1]:base(.677*s,1.053,0,.146,2.116,.136,OAK,WOOD)
	round_piece(0,2.532,0,1.757,1.781,ZINC)
	for y in [1.871,3.106,3.44]:round_piece(0,y,0,1.866,.116,STEEL)
	layer="crop"
	at(-30.,0,.937)
	box(0,-.064,0,19.606,.126,15.622,"846541",STONE)
	for j in 11:
		for k in 12:
			var h=.688+.176*sin(j*19+k)
			var x=-9.+1.623*k
			box(x,h*.5,-6.636+j*1.316,1.463,h,.798,FIELD,370*32+CLOTH)
			box(x+.118,h+.085,-6.629+j*1.316,1.126,.203,.492,STRAW,370*32+CLOTH)
	layer="wear"
	at(12.,0,10.)
	box(0,.712,0,.228,1.426,.239,OAK,WOOD)
	beam(Vector3(0,1.,0),Vector3(.629,0,2.43),.168,PINE)
	layer="story"
	at(0,0,8.211)
	# Rolled fabric lies on the last service lane at −.056 + .016, below the slab.
	for j in 4:box(.273*j,-.04+.044*.5,j*.183,.197,.044,.163,LINEN,CLOTH)
