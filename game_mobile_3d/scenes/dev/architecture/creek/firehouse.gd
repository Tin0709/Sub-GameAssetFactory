extends "res://scenes/dev/architecture/creek/residential.gd"
## Sycamore Fork Station 1. Mill Road, south-facing single storey.
const Vehicle=preload("pumper.gd")
const FIREBRICK="ad5040"
const RESCUE="bc3023"
const SAND="f3ddad"
const STEEL="38464b"
const BLUE="405d68"
const TILEW="dacdb1"
const SRC="firehouse.gd::equipment"
const SITE="firehouse.gd::apron"
const OFFICE="firehouse.gd::dispatch"
const BAYS=[-7.45,-1.35]
static var round_mesh:CylinderMesh
var provision:CollisionShape3D
var relief:CollisionShape3D
func shape(index:int)->Mesh:
	if index!=5:return super.shape(index)
	if not round_mesh:
		round_mesh=CylinderMesh.new()
		round_mesh.height=1
		round_mesh.radial_segments=12
		round_mesh.rings=0
	return round_mesh

func build(index:int):
	style=index
	name="Station 1"
	width=10.65
	depth=7.
	entrance=3.33
	joint_span=36
	joint_origin=Vector3(18,1,10)
	cover.footprint=Rect2(-10.95,-7.29,21.9,14.99)
	begin()
	add_child(glass_above)
	shell()
	apron()
	equipment()
	dispatch()
	Vehicle.new().build(self)
	aftermath()
	batch_glass(layers.glass)
	finish()
	for node in batch_nodes.values():
		if node.multimesh.mesh==chamfer:bevel_batches.append(node.multimesh)
	plants.planting=planting
	plants.setup(self)
	field=SunMap.bake(illumination.bind(0))
	use_light(mat,field)
	mat.set_shader_parameter("station_one",true)
	cover.setup(mat,[layers.roof])
	layers.story.visibility_changed.connect(sync_provisions)
	condition(false)
	stops=[["Sân xuất xe",1.47,11.],["ENGINE 1",-4.52,4.18],["Dụng cụ",-1.38,-3.49],["Phòng trực",6.56,4.225],["Phòng chung",6.64,-1.42],["Trang bị",-3.85,-4.63],["Cửa sau",-5.74,-8.49],["Lối vào",3.33,8.66]]
	shots=[["Mặt phố",-11.8,2.333,24.7,-1.17,2.302,6.32],["Hai khoang",-3.59,1.81,20.62,-1.17,2.55,6.],
		["Đầu xe",-4.54,1.64,10.86,-7.52,1.41,4.38],["Bảng bơm",-3.09,1.53,2.09,-6.36,1.27,2.32],
		["Thiết bị",-1.77,1.66,-2.42,-1.12,1.33,-6.36],["Bàn nguội",-3.73,1.63,-2.09,1.52,1.26,-2.37],
		["Phòng trực",6.057,1.62,5.799,8.343,1.33,2.29],["Phòng sinh hoạt",9.786,1.603,-2.062,7.42,1.304,1.22],
		["Bếp",6.282,1.66,-2.461,8.27,1.176,-6.33],["Kho",-8.57,1.69,-3.86,-9.29,1.18,-6.36],
		["Vệ sinh",3.186,1.61,-3.563,3.15,1.02,-6.27],["Phía sau",-9.65,2.24,-13.85,-4.43,2.54,-6.743],
		["Cửa chính",5.86,1.59,12.53,4.95,1.64,7.04],["Thang và vòi",-4.32,1.83,-4.12,-7.5,1.65,-.2],
		["Sân đỗ",14.,2.04,15.24,11.16,1.501,1.1],["Tin khu phố",4.581,1.57,2.17,2.028,1.77,4.385],
		["Tiếp tế",-.963,1.59,5.04,1.025,1.06,2.98]]
	print("STATION ",count," batches ",batch_nodes.size()," colliders ",solid.get_child_count())

func illumination(x:float,z:float,_level:int)->Color:
	var edge:=minf(width-absf(x),depth-absf(z))
	var sky:=.133+.42*exp(-absf(z-depth)*.55)
	var fill:=.157
	var spill:=0.
	for p:Vector2 in lamps_at[0]:
		fill+=.725/(1.+.35*p.distance_squared_to(Vector2(x,z)))
	for a:float in [-7.45,-1.35,3.33,8.03]:
		var dx:float=(x-a)**2
		spill+=.845*exp(-.042*(z-8.12)**2-.113*dx)
		if a<0:sky+=.41*exp(-.083*(z-6.9)**2-.079*dx)
	return Color(minf(.96,sky),minf(.94,fill),minf(1.,spill),smoothstep(-.18,.31,edge))

func planting(f,stage:int)->void:
	for j in 6:f.shrub(Vector3(5.43+j*.854,0.,17.33+.156*sin(j)),.35+.09*cos(j),j%2==1)
	for j in 8:f.shrub(Vector3(6.2+j*.537,0.,8.36+.27*cos(j)),.41+.08*sin(j),j%3==1)
	if stage:
		for x in [-11.52,10.93]:
			for j in 7:f.shrub(Vector3(x,.01,4.-j*1.43),.59,j%2==1)

func condition(value:bool)->void:
	super.condition(value)
	sync_provisions()

func sync_provisions():
	var stocked:bool=layers.story.visible
	layers.ready.visible=not stocked
	provision.set_deferred("disabled",stocked)
	relief.set_deferred("disabled",not stocked)

func masonry(a,b,h,lo:=0.):
	var x:float=(a+b)*.5
	var y:float=(lo+h)*.5
	base(x,y,0,b-a,h-lo,.324,FIREBRICK,BRICK,0.)
	box(x,y,-.175,b-a,h-lo,.026,"e6d5b4",BLOCK)
	if lo==0.:
		box(x,.229,.171,b-a,.458,.072,"c4b9a2",BLOCK)
		box(x,.517,.185,b-a,.116,.088,SAND,STONE)
		box(x,.148,-.204,b-a,.296,.032,STEEL,METAL)

func window(x,w,h):
	masonry(x-w/2,x+w/2,.93)
	masonry(x-w/2,x+w/2,h,2.54)
	for s in [-1,1]:
		box(x+s*(w/2-.092),1.735,0,.184,1.61,.39,SAND,STONE,.014)
		box(x,1.735+s*.719,0,w-.368,.172,.39,SAND,STONE,.012)
		box(x+s*w*.17,1.735,0,.069,1.266,.164,STEEL,METAL)
	box(x,1.947,0,w-.368,.073,.129,STEEL,METAL)
	box(x,.903,.16,w+.177,.146,.293,SAND,STONE,.012)
	pane(x,1.735,0,w-.368,1.266)
	hit(x,1.735,0,w,1.61,.15)

func passage(x,h,outside:=false):
	if outside:masonry(x-1.,x+1.,h,2.51)
	else:box(x,(h+2.51)/2,0,2.,h-2.51,.186,TILEW,BLOCK)
	for side in [-1,1]:
		base(x+side*.87,1.13,0,.26,2.26,.416 if outside else .256,SAND if outside else STEEL,METAL,.013)
	box(x,2.385,0,2.,.25,.424 if outside else .257,SAND if outside else STEEL,METAL,.015)
	if outside:
		base(x-.683,1.122,-.94,.112,2.244,1.476,RESCUE,METAL)
		box(x-.591,1.05,-1.51,.081,.073,.268,SILVER,METAL)
		box(x-.62,1.624,-.932,.021,.669,.934,BLUE,GLAZE)
		box(x,2.722,.24,.783,.094,.404,STEEL,METAL)
		box(x,2.635,.262,.698,.082,.31,BULB,CHINA,.016,1.)
		emitter(x,2.42,.79,4.78,1.25,3)

func divider(a,b,door):
	base((a+door-1.)/2,1.5,0,door-1.-a,3.,.186,TILEW,BLOCK,0.)
	passage(door,3.)
	base((door+1.+b)/2,1.5,0,b-1.-door,3.,.186,TILEW,BLOCK,0.)

func shell():
	layer="floor"
	at(0,0,0)
	box(0,-.091,0,21.644,.182,14.324,"aba89b",STONE)
	box(6.178,.003,0.,8.57,.006,13.624,TILEW,TILE)
	layer="walls"
	for side in [-1,1]:
		for x in [-10.65,1.8,10.65]:
			var h:=3. if x>2 else 5.5
			base(x,h/2,side*7.,.376,h,.376,FIREBRICK,BRICK)
			box(x,.283,side*7.,.438,.566,.438,"cabea4",STONE,.015)
	at(-10.65,0,0,-90)
	masonry(-6.812,6.812,5.5)
	at(10.65,0,0,90)
	masonry(-6.812,-5.945,3.)
	window(-4.41,3.07,3.)
	masonry(-2.875,.125,3.)
	window(1.9,3.55,3.)
	masonry(3.675,6.812,3.)
	at(0,0,-7.,180)
	masonry(-10.462,-1.988,3.)
	# Continue the interior finish across the deeper corner post and plinth.
	box(-1.9405,1.78,-.201,.095,2.44,.026,"e6d5b4",BLOCK)
	box(-1.956,.431,-.232,.126,.27,.026,"e6d5b4",BLOCK)
	box(-1.956,.148,-.235,.126,.296,.032,STEEL,METAL)
	masonry(-1.612,4.74,5.5)
	passage(5.74,5.5,true)
	masonry(6.74,10.462,5.5)
	at(0,0,7.)
	masonry(1.988,2.33,3.)
	passage(3.33,3.,true)
	masonry(4.33,6.06,3.)
	window(7.98,3.84,3.)
	masonry(9.90,10.462,3.)
	masonry(-10.462,-10.02,5.5)
	masonry(-4.88,-3.92,5.5)
	masonry(1.22,1.612,5.5)
	for x in BAYS:bay(x)
	at(1.8,0,0,90)
	divider(-6.812,6.812,-.53)
	box(0,4.25,0,13.624,2.5,.324,FIREBRICK,BRICK)
	at(5.,0,0,90)
	divider(-6.812,-2.,-3.66)
	divider(-2.,6.812,.413)
	at(7.777,0,2.)
	base(0,1.5,0,5.368,3.,.186,TILEW,BLOCK)
	at(3.4,0,-3.2)
	divider(-1.507,1.507,0.)
	at(-7.,0,-5.266)
	base(0,1.5,0,.186,3.,3.092,BLUE,BLOCK)
	at(-8.777,0,-3.627)
	divider(-1.685,1.87,.132)
	at(0,0,0)
	layer="roof"
	box(-4.425,5.619,0,12.922,.238,14.39,STEEL,TAR)
	box(6.42,3.12,0,8.946,.24,14.394,STEEL,TAR)
	box(-8.77,3.085,-5.209,3.61,.17,3.437,STEEL,TAR)
	for wing in [false,true]:
		var h:=3.24 if wing else 5.738
		var x:=6.42 if wing else -4.425
		var w:=9.01 if wing else 13.02
		for s in [-1,1]:
			box(x,h+.124,s*7.123,w,.249,.195,FIREBRICK,BRICK)
			box(x,h+.275,s*7.123,w+.061,.067,.296,SAND,STONE,.012)
			if not wing or s==1:
				box(x+s*(w*.5-.096),h+.124,0,.192,.249,14.05,FIREBRICK,BRICK)
				box(x+s*(w*.5-.096),h+.275,0,.252,.067,13.95,SAND,STONE)
		for j in 2:
			var px:=x-.64+j*2.47
			box(px,h+.236,-3.78,1.414,.472,1.152,"7b8680",ink(56,METAL))
			box(px,h+.507,-3.78,1.554,.07,1.223,SILVER,METAL)
	# Siren mast and screened whistle on the high parapet.
	box(.42,5.824,4.89,.672,.172,.652,IRON,METAL)
	box(.42,6.364,4.89,.211,1.083,.211,SILVER,METAL)
	box(.42,6.99,4.89,.784,.404,.784,STEEL,RIB)
	for i in 3:box(.42,6.811+.182*i,4.89,.867,.043,.867,RESCUE,METAL)
	box(.42,7.25,4.89,.936,.108,.936,RESCUE,METAL,.022)
	for i in 2:
		var x:float=-8.61+i*8.312
		box(x,4.18,-7.209,1.399,.962,.152,STEEL,METAL,.027)
		for j in 5:box(x,3.862+j*.158,-7.312,1.26,.071,.077,IRON,METAL)
	box(-4.425,5.41,7.216,12.921,.173,.247,SAND,STONE,.012)
	layer="walls"
	box(6.43,2.91,7.276,8.92,.18,.336,RESCUE,METAL,.012)
	box(3.337,2.938,7.92,2.928,.178,1.75,STEEL,METAL,.017)
	box(3.337,2.83,8.767,2.944,.147,.137,RESCUE,METAL)
	box(5.196,1.739,7.22,1.181,1.439,.155,STEEL,ink(60,METAL),.021)
	layer="roof"
	box(-4.425,4.951,7.19,12.23,.699,.11,STEEL,METAL)
	word("SYCAMORE",-8.734,4.96,7.252,.061,SAND,.34)
	word("FORK",-6.426,4.96,7.252,.061,SAND,.34)
	word("VOLUNTEER",-3.82,4.96,7.252,.061,SAND,.34)
	word("FIRE DEPT",-.289,4.96,7.252,.061,SAND,.34)
	for x in [5.64,9.822]:box(x,3.437,7.112,.116,.857,.16,STEEL,METAL)
	box(7.76,3.87,7.258,5.565,.842,.218,RESCUE,METAL,.021)
	word("STATION 1",7.76,3.87,7.378,.089,BULB,.98)
	layer="walls"
	for x in [-10.23,1.4,10.13]:
		var h:=3.22 if x>2 else 5.72
		box(x,h*.5,-7.31,.166,h,.167,IRON,METAL)
		box(x,h-.078,-7.24,.192,.18,.342,STEEL,METAL)
		for y in [.44,2.58]:box(x,y,-7.27,.244,.096,.27,STEEL,METAL)
		box(x,.124,-7.482,.204,.226,.493,IRON,METAL)

func bay(x):
	layer="roof"
	masonry(x-2.57,x+2.57,5.5,4.54)
	layer="walls"
	for side in [-1,1]:
		base(x+side*2.435,2.12,0,.27,4.24,.464,SAND,STONE,.018)
		box(x+side*2.354,2.144,-.283,.113,4.288,.107,STEEL,METAL)
		base(x+side*2.429,.437,.836,.154,.874,.159,SUN,METAL,.031)
	layer="roof"
	for side in [-1,1]:box(x+side*2.354,4.26,-2.81,.11,.1,5.046,IRON,METAL)
	box(x,4.39,0,5.14,.3,.517,SAND,STONE,.014)
	box(x,4.221,-.348,4.61,.096,.184,RESCUE,METAL)
	box(x,3.965,-.295,4.595,.438,.096,RESCUE,RIB)
	for j in 6:
		box(x+(j-2.5)*.74,3.969,-.238,.646,.269,.039,BLUE,ink(64,GLAZE))
	layer="roof"
	box(x,4.192,-2.291,4.6,.09,3.74,RESCUE,RIB)
	for side in [-1,1]:box(x+side*2.354,4.902,-3.721,.083,1.223,.097,IRON,METAL)
	box(x,4.57,.438,1.297,.128,.472,STEEL,METAL)
	box(x,4.461,.495,1.143,.091,.314,BULB,CHINA,.012,.94)
	emitter(x,3.57,1.069,7.,2.24,3)
	layer="walls"

func staff_bays():
	for j in 5:
		box(13.996,-.004,-3.+j*3.,5.354,.018,.092,CREAM,STONE)
		if j<4:box(11.49,.075,-1.5+j*3.,.166,.172,1.802,SAND,STONE,.016)

func apron():
	layer="court"
	at(0,0,0)
	box(-4.43,-.094,14.22,13.18,.173,14.106,"cfbf9e",STONE)
	for x in BAYS:
		for s in [-1,1]:
			box(x+s*1.85,.003,.776,.09,.006,12.041,SUN,METAL)
			box(x+s*2.198,-.003,14.2,.074,.012,13.912,"ebd296",STONE)
		box(x,.004,8.186,4.892,.008,.269,STEEL,RIB)
		box(x,.004,-1.11,.203,.008,10.177,IRON,RIB)
	for z in [9.65,13.55,17.45]:box(-4.43,-.002,z,13.178,.01,.032,"827668",STONE)
	box(3.594,-.09,14.22,2.868,.174,14.106,"c0b69c",STONE)
	box(8.922,-.079,10.534,7.79,.141,1.699,"c0b69c",STONE)
	box(14.087,-.083,4.59,6.536,.14,33.31,"8b8375",ROAD)
	box(0,-.085,-9.61,21.64,.129,4.856,"a09783",ROAD)
	staff_bays()
	box(7.85,-.069,8.43,5.65,.181,2.337,"73674a",TAR)
	box(7.85,.059,9.519,5.69,.188,.159,SAND,STONE)
	box(7.925,-.069,14.79,5.79,.1,6.781,"83934f",CLOTH)
	layer="yard"
	at(6.337,0,15.359)
	tag_item("muster","Cột cờ","decor","lawn","stars",SITE,"Sân trước")
	base(0,.132,0,.61,.412,.61,STEEL,STONE)
	base(0,3.615,0,.112,6.675,.112,SILVER,METAL)
	box(0,7.019,0,.153,.146,.153,SUN,METAL,.019)
	for j in 13:box(1.05,6.813-j*.089,0,2.033,.089,.041,RED if j%2==0 else MILK,CLOTH)
	box(.476,6.55,0,.844,.626,.057,"294865",ink(76,CLOTH))
	end_item()
	at(10.117,-.019,16.618)
	tag_item("hydrant","Trụ nước","utility","curb","red",SITE,"Sân trước")
	hit(0,.386,0,.336,.772,.336)
	box(0,.078,0,.438,.156,.438,IRON,print_face(18,METAL,Faces.WRAP))
	sculpt(Form.ROLL,0,.478,0,.368,.667,.368,RESCUE,print_face(90,METAL,Faces.WRAP))
	box(0,.798,0,.427,.083,.427,RESCUE,print_face(18,METAL,Faces.WRAP))
	sculpt(Form.CAP,0,.922,0,.38,.177,.38,SUN,METAL)
	box(0,1.037,0,.123,.077,.123,STEEL,METAL)
	box(0,.59,0,.656,.182,.186,RESCUE,METAL)
	var root_post=frame
	for si in [-1,0,1]:
		frame=root_post.rotated_local(Vector3.UP,PI*.5*si)
		box(0,.576 if si else .471,.351 if si else .219,.231 if si else .279,.231 if si else .279,.117,SUN if si else IRON,print_face(91,METAL))
	frame=root_post
	end_item()
	at(0,0,-7.,180.)
	tag_item("mains","Tủ điện ngoài trời","utility","supply","gray",SITE,"Cửa sau")
	box(7.33,1.336,.324,.69,.927,.339,IRON,ink(71,METAL))
	box(7.33,.418,.313,.09,.908,.081,SILVER,METAL)
	end_item()

func equipment():
	layer="decor"
	rooms.append([Rect2(-10.65,-7.,12.45,14.),0,"Nhà xe"])
	for x in BAYS:
		for z in [-1.77,3.093]:
			at(x,0,z)
			layer="roof"
			lamps_at[0].append(Vector2(x,z))
			tag_item("strip_lamp","Đèn tuýp công nghiệp","light",str(x,"-",z),"pair",SRC,"Nhà xe")
			box(0,5.403,0,2.522,.198,.422,IRON,METAL)
			for side in [-1,1]:box(0,5.252,side*.094,2.393,.11,.116,BULB,CHINA,.019,1.36)
			emitter(0,3.807,0,6.81,1.86,1)
			end_item()
	layer="decor"
	zone(-8.79,-5.252,3.471,3.25,"Kho")
	at(-8.79,0,-6.425)
	rack("store")
	at(-3.627,0,-6.432)
	rack("gear")
	for i in 4:
		at(-1.947+i*.869,0,-6.388)
		locker(i)
	at(-.62,0,-4.48)
	tag_item("bench","Ghế thay đồ","living","kits","ash",SRC,"Thay đồ")
	hit(0,.248,0,2.857,.496,.474)
	box(0,.438,0,2.857,.116,.474,HONEY,WOOD,.021)
	for foot in [-1.17,1.17]:box(foot,.19,0,.134,.38,.428,STEEL,METAL,.01)
	box(0,.213,0,2.32,.083,.084,IRON,METAL)
	end_item()
	at(1.109,0,-2.093,-90)
	tag_item("tools","Bàn nguội","utility","shop","red",SRC)
	base(0,.479,0,2.806,.958,.895,RESCUE,METAL,.014)
	box(0,1.018,0,2.924,.12,.961,HONEY,WOOD,.022)
	for side in [-1,1]:box(side*.692,.539,.462,1.323,.739,.066,RESCUE,ink(63,METAL))
	box(0,1.983,-.546,2.187,1.217,.108,CORD,ink(72,WOOD))
	box(.888,1.279,0,.554,.402,.368,BLUE,ink(61,METAL))
	end_item()
	at(-10.295,1.981,1.842,90)
	tag_item("ladder","Thang treo tường","utility","wall","silver",SRC)
	for s in [-1,1]:
		box(0,s*.258,0,6.866,.089,.098,SILVER,print_face(18,METAL))
		box(s*2.442,0,-.061,.114,.732,.212,STEEL,print_face(90,METAL))
	for j in 19:box(-3.14+j*.349,0,0,.06,.43,.07,IRON,print_face(81,METAL))
	end_item()
	for x in [-4.4,1.441]:
		at(x,1.25,6.654,180)
		tag_item("extinguisher","Bình chữa cháy","utility",str(x),"red",SRC)
		box(0,0,-.117,.266,.542,.11,STEEL,METAL)
		box(0,0,0,.226,.62,.229,RESCUE,print_face(92,METAL))
		box(0,.343,0,.104,.07,.106,IRON,METAL)
		box(-.014,.407,0,.242,.06,.097,INK,METAL)
		box(.079,.329,0,.168,.047,.05,INK,PLASTIC)
		box(.144,.103,0,.043,.439,.048,INK,PLASTIC)
		end_item()

func rack(slot):
	tag_item("hose","Giá vòi chữa cháy","utility",slot,"canvas",SRC,"Kho" if slot=="store" else "Nhà xe")
	hit(0,1.042,0,2.328,2.084,.763)
	for side in [-1,1]:box(side*1.108,1.051,0,.111,2.102,.752,STEEL,METAL)
	for j in 4:
		box(0,.179+j*.607,0,2.118,.092,.74,SILVER,METAL)
		if j==3:continue
		for side in [-1,1]:box(side*.515,.445+j*.607,0,.949,.44,.701,"c1ad85",ink(75,CLOTH),.035)
	end_item()

func locker(i):
	tag_item("turnout","Tủ bảo hộ","utility",str(i),"scba" if i==3 else "coat",SRC,"Thay đồ")
	hit(0,1.107,0,.846,2.214,.764)
	box(0,1.122,-.328,.839,2.22,.091,STEEL,print_face(93,METAL))
	for side in [-1,1]:box(side*.392,1.117,0,.067,2.234,.735,BLUE,METAL)
	for y in [.111,.48,1.784,2.204]:box(0,y,0,.719,.064,.739,BLUE,print_face(93,METAL) if y==1.784 else METAL)
	box(0,1.432,-.122,.156,.526,.407,IRON,METAL)
	if i!=3:
		part_name="Áo phản quang"
		sculpt(Form.COAT,0,1.153,.026,.69,1.102,.324,STEEL,print_face(94,CLOTH,Faces.PAIR))
	else:
		part_name="Bình thở"
		sculpt(Form.ROLL,0,1.073,.027,.472,1.02,.373,"c2c2ac",print_face(90,METAL))
		box(0,1.073,.024,.492,.147,.415,INK,PLASTIC)
		box(0,1.628,0,.139,.094,.143,IRON,METAL)
	part_name="Mũ và ủng"
	box(0,1.85,.061,.533,.068,.5,SUN,METAL,.015)
	sculpt(Form.HEAD,0,1.995,.061,.377,.226,.392,SUN,ink(60,PLASTIC))
	for side in [-1,1]:
		boot(.144*side,.143,.023,.19,.302,.348,INK)
		box(side*.099,.563,.19,.147,.102,.299,HONEY,CLOTH)
	end_item()


func dispatch():
	layer="decor"
	zone(7.791,4.49,5.563,5.,"Phòng trực")
	zone(3.39,2.,3.1,10.,"Sảnh")
	zone(3.39,-5.1,3.1,3.8,"Vệ sinh")
	zone(7.79,-2.5,5.56,9.,"Phòng chung")
	at(7.996,0,2.676)
	furnishing_slot="radio"
	table(3.675,1.13,.821)
	computer(-.18,.821,0.)
	at(7.825,0,3.829)
	chair(0,0)
	at(6.651,.821,2.647)
	tag_item("radio","Máy bộ đàm trực ban","office","desk","VHF",OFFICE)
	box(0,.254,0,.956,.508,.523,IRON,print_face(54,METAL,Faces.TILL))
	box(-.311,.937,-.165,.037,.864,.038,STEEL,METAL)
	box(.272,.572,0,.31,.128,.155,INK,PLASTIC)
	end_item()
	at(9.275,.821,2.742)
	tag_item("landline","Điện thoại trực ban","office","desk","black",OFFICE)
	land_set(.431,INK,INK,true)
	end_item()
	at(9.42,.821,2.335)
	books(0,0,0,4)
	at(5.57,0,6.36,180)
	cabinet(0,0)
	at(8.378,2.143,2.138)
	print_at("district_map","Bản đồ Sycamore Fork",66,1.528,1.515)
	at(6.559,2.093,2.139)
	print_at("duty","Bảng trực",73,1.55,1.293)
	at(9.829,2.241,2.135)
	print_at("calendar","Lịch 1996",68,.77,.665)
	at(1.94,1.738,4.036,90)
	print_at("bbq","Tiệc gây quỹ",70,1.154,.931)
	at(1.94,1.738,2.731,90)
	print_at("derby","Áp phích giải câu cá",48,1.154,.931)
	at(3.37,1.868,-3.075)
	box(0,.507,0,.424,.279,.073,SAND,METAL)
	word("WC",0,.507,.041,.026,INK,0.)
	at(2.559,0,-5.975)
	tag_item("wc","Bồn cầu","bath","wash","base","fixtures.gd::wc_parts")
	hit(0,.35,0,.636,.708,1.185)
	tagged.recipe=["wc_parts"]
	wc_parts(1)
	end_item()
	at(4.151,0,-6.501)
	tag_item("vanity","Chậu rửa","bath","wash","blue",OFFICE)
	hit(0,.396,0,.951,.792,.613)
	box(0,.356,0,.951,.712,.613,BLUE,ink(23,WOOD))
	basin_top(0,0,1.026,.714,.925,.213,0,.044,.674,.404)
	tap(0,.925,-.239)
	box(0,1.877,-.292,.917,1.07,.085,STEEL,METAL)
	box(0,1.877,-.231,.791,.911,.042,"97b6b9",GLAZE)
	end_item()
	at(8.023,0,-6.396)
	furnishing_slot="kitchen"
	kitchen(BLUE)
	at(8.991,.944,-6.327)
	tag_item("brewer","Máy pha cà phê","kitchen","crew","steel",OFFICE)
	box(0,.301,-.115,.476,.558,.178,STEEL,METAL)
	box(0,.559,.09,.492,.148,.422,IRON,print_face(73,METAL))
	box(0,.04,.093,.483,.08,.456,INK,METAL)
	box(0,.222,.141,.289,.284,.263,CORD,print_face(74,GLAZE))
	box(0,.42,.15,.252,.112,.228,INK,print_face(18,METAL))
	box(.183,.23,.141,.081,.19,.076,INK,PLASTIC)
	end_item()
	at(7.765,0,-3.921)
	furnishing_slot="dinner"
	table(1.78,1.,.793)
	for side in [-1,1]:
		furnishing_slot=str("seat",side)
		at(7.765+side*1.32,0,-3.921,side*90)
		chair(0,0)
		at(7.765+side*.541,.793,-3.839)
		mug(0,0,0,BLUE if side==1 else RED)
	at(8.196,0,1.319,180)
	furnishing_slot="crew"
	sofa("7f875e",3)
	at(8.183,1.945,1.865,180)
	print_at("crew","Đội tình nguyện 1978",67,1.739,1.125)
	at(8.196,0,-.971)
	crt()

func print_at(id,title,art,w,h):
	tag_item(id,title,"decor","framed",str(art),OFFICE)
	box(0,0,0,w,h,.099,CORD,WOOD,.012)
	box(0,0,.053,w-.092,h-.089,.016,CREAM,ink(art,CLOTH))
	end_item()

func aftermath():
	layer="ready"
	at(1.234,0,3.28,90)
	hit(0,.276,0,.559,.552,.389)
	box(0,.276,0,.559,.552,.389,HONEY,ink(75,WOOD))
	provision=solid.get_child(-1)
	layer="story"
	at(1.9405,1.808,5.34,90)
	box(0,0,0,.97,.711,.095,CREAM,ink(74,CLOTH))
	box(0,.522,0,1.034,.352,.07,CREAM,CLOTH)
	word("CLINIC",0,.522,.042,.046,RED,0.)
	at(7.98,0,7.239)
	for j in 2:
		frame=Transform3D(Basis(Vector3.BACK,.13 if j==0 else -.071),Vector3(7.98,1.46+j*.569,7.239))
		box(0,0,0,4.02,.217,.093,CEDAR,WOOD)
	at(1.035,0,2.886,-83)
	hit(0,.729,0,1.024,1.458,.686)
	relief=solid.get_child(-1)
	for j in 3:
		box(0,.243+j*.486,0,1.024,.486,.686,HONEY,ink(75,WOOD))
		box(0,.243+j*.486,.35,.673,.235,.025,RESCUE,CLOTH)
		word("ALDER",0,.243+j*.486,.368,.026,CREAM,0.)
	layer="wear"
	for i in 17:
		at(-10.+fmod(i*4.72,11.5),.004,7.49+fmod(i*3.48,12.),i*66.)
		box(0,0,0,.166,.009,.278,"a68052",CLOTH)
