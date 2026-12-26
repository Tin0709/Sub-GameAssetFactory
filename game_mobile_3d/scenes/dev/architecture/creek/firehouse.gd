extends "res://scenes/dev/architecture/creek/residential.gd"
## Sycamore Fork Station 1. Mill Road, south-facing single storey.
const Vehicle=preload("pumper.gd")
const CLAY="ad5040"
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
	condition(false)
	stops=[["Sân xuất xe",1.47,11.],["ENGINE 1",-4.52,4.18],["Dụng cụ",-1.38,-3.49],["Phòng trực",6.56,4.225],["Phòng chung",6.64,-1.42],["Trang bị",-3.85,-4.63],["Cửa sau",-5.74,-8.49],["Lối vào",3.33,8.66]]
	shots=[["Mặt phố",14.,2.21,26.,-.75,2.42,5.],["Hai khoang",-4.37,1.7,18.62,-4.32,2.83,6.],
		["Đầu xe",-4.54,1.64,10.86,-7.52,1.41,4.38],["Bảng bơm",-3.09,1.53,2.09,-6.36,1.27,2.32],
		["Thiết bị",-1.77,1.66,-2.42,-1.12,1.33,-6.36],["Bàn nguội",-3.73,1.63,-2.09,1.52,1.26,-2.37],
		["Phòng trực",6.057,1.62,5.799,8.343,1.33,2.29],["Phòng sinh hoạt",5.57,1.623,.98,8.16,1.14,-4.12],
		["Bếp",6.282,1.66,-2.461,8.27,1.176,-6.33],["Kho",-7.74,1.69,-3.037,-9.29,1.18,-6.36],
		["Vệ sinh",3.186,1.61,-3.563,3.15,1.02,-6.27],["Phía sau",-14.,2.2,-17.,-2.37,2.3,-5.6],
		["Cửa chính",5.86,1.59,12.53,4.95,1.64,7.04],["Thang và vòi",-4.32,1.83,-4.12,-7.5,1.65,-.2],
		["Sân đỗ",17.,2.073,16.9,9.97,1.92,4.52]]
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
		spill+=.855*exp(-.069*(z-7.77)**2-.147*dx)
		if a<0:sky+=.41*exp(-.083*(z-6.9)**2-.079*dx)
	return Color(minf(.96,sky),minf(.94,fill),minf(1.,spill),smoothstep(-.18,.31,edge))

func planting(f,stage:int)->void:
	for j in 8:f.shrub(Vector3(6.2+j*.537,0.,8.36+.27*cos(j)),.41+.08*sin(j),j%3==1)
	if stage:
		for x in [-11.52,10.93]:
			for j in 7:f.shrub(Vector3(x,.01,4.-j*1.43),.59,j%2==1)

func condition(value:bool)->void:
	super.condition(value)
	layers.ready.visible=not value

func masonry(a,b,h,lo:=0.):
	var x:float=(a+b)*.5
	var y:float=(lo+h)*.5
	base(x,y,0,b-a,h-lo,.324,CLAY,BRICK,0.)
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
			base(x,h/2,side*7.,.376,h,.376,CLAY,BRICK)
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
	box(0,4.25,0,13.624,2.5,.324,CLAY,BRICK)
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
			box(x,h+.124,s*7.123,w,.249,.195,CLAY,BRICK)
			box(x,h+.275,s*7.123,w+.061,.067,.296,SAND,STONE,.012)
			if not wing or s==1:
				box(x+s*(w*.5-.096),h+.124,0,.192,.249,14.05,CLAY,BRICK)
				box(x+s*(w*.5-.096),h+.275,0,.252,.067,13.95,SAND,STONE)
		for j in 2:
			var px:=x-.64+j*2.47
			box(px,h+.236,-3.78,1.414,.472,1.152,"7b8680",ink(56,METAL))
			box(px,h+.507,-3.78,1.554,.07,1.223,SILVER,METAL)
	layer="walls"
	box(-4.425,5.41,7.216,12.921,.173,.247,SAND,STONE,.012)
	box(6.43,2.91,7.276,8.92,.18,.336,RESCUE,METAL,.012)
	box(3.337,2.938,7.92,2.928,.178,1.75,STEEL,METAL,.017)
	box(3.337,2.83,8.767,2.944,.147,.137,RESCUE,METAL)
	box(5.196,1.739,7.22,1.181,1.439,.155,STEEL,ink(60,METAL),.021)
	box(-4.425,4.951,7.19,12.23,.699,.11,STEEL,METAL)
	word("SYCAMORE",-8.734,4.96,7.252,.061,SAND,.34)
	word("FORK",-6.426,4.96,7.252,.061,SAND,.34)
	word("VOLUNTEER",-3.82,4.96,7.252,.061,SAND,.34)
	word("FIRE DEPT",-.289,4.96,7.252,.061,SAND,.34)
	box(7.76,3.646,7.142,5.565,.842,.218,RESCUE,METAL,.021)
	word("STATION 1",7.76,3.643,7.26,.089,BULB,.98)
	for x in [-10.23,1.4,10.13]:
		var h:=3.22 if x>2 else 5.72
		box(x,h*.5,-7.31,.166,h,.167,IRON,METAL)
		box(x,h-.078,-7.24,.192,.18,.342,STEEL,METAL)
		for y in [.44,2.58]:box(x,y,-7.27,.244,.096,.27,STEEL,METAL)
		box(x,.124,-7.482,.204,.226,.493,IRON,METAL)

func bay(x):
	masonry(x-2.57,x+2.57,5.5,4.54)
	for side in [-1,1]:
		base(x+side*2.435,2.12,0,.27,4.24,.464,SAND,STONE,.018)
		box(x+side*2.354,2.144,-.283,.113,4.288,.107,STEEL,METAL)
		box(x+side*2.354,4.26,-2.81,.11,.1,5.046,IRON,METAL)
		base(x+side*2.429,.437,.836,.154,.874,.159,SUN,METAL,.031)
	box(x,4.39,0,5.14,.3,.517,SAND,STONE,.014)
	box(x,4.221,-.348,4.61,.096,.184,RESCUE,METAL)
	box(x,3.965,-.295,4.595,.438,.096,RESCUE,RIB)
	for j in 6:
		box(x+(j-2.5)*.74,3.969,-.238,.646,.269,.039,BLUE,ink(64,GLAZE))
	layer="roof"
	box(x,4.192,-2.291,4.6,.09,3.74,RESCUE,RIB)
	for side in [-1,1]:box(x+side*2.16,4.902,-3.721,.083,1.223,.097,IRON,METAL)
	layer="walls"
	box(x,4.57,.438,1.297,.128,.472,STEEL,METAL)
	box(x,4.461,.495,1.143,.091,.314,BULB,CHINA,.012,.94)
	emitter(x,3.57,1.069,7.,2.24,3)
