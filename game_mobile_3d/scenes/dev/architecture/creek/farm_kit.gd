extends "res://scenes/dev/architecture/creek/residential.gd"
const FARM="farm_kit.gd::"

const PINE="c08b51"
const STRAW="d3a04d"
const BARN="b4402b"
const SHADE="762722"
const IVORY="fff0cc"
const STEEL="54626a"
const ZINC="a4aaa1"
const ROOFING="3d4c55"
const FIELD="798834"
const yaw_stops=[0.,0.,90.,-90.,0.,0.,180.,0.]
var shafts=true
static var drum:CylinderMesh

func shape(index:int)->Mesh:
	if index!=5:return super.shape(index)
	if not drum:
		drum=CylinderMesh.new()
		drum.height=1
		drum.radial_segments=12
		drum.rings=0
	return drum

func round_piece(x,y,z,w,h,c,material:=METAL):
	var group=layer
	layer="wheels"
	box(x,y,z,w,h,w,c,material)
	layer=group

func beam(a:Vector3,b:Vector3,w,c=OAK,material:=WOOD):
	var old=frame
	var along=(b-a).normalized()
	var side=along.cross(Vector3.BACK if absf(along.z)<.95 else Vector3.RIGHT).normalized()
	frame=old*Transform3D(Basis(side,along,side.cross(along)),(a+b)*.5)
	box(0,0,0,w,a.distance_to(b)+.022,w,c,material,0.,0.,true)
	frame=old

func prepare_lot(index,w,d):
	style=index
	width=w
	depth=d
	joint_span=24
	joint_origin=Vector3(12,1,12)
	cover.footprint=Rect2(-w-.28,-d-.3,w*2+.56,d*2+.65)
	begin()
	add_child(glass_above)

func finish_lot(two_levels):
	glazing()
	if not layers.has("yard"):
		layers.yard=Node3D.new()
		add_child(layers.yard)
	finish()
	for n in batch_nodes.values():
		if n.multimesh.mesh==chamfer:bevel_batches.append(n.multimesh)
	plants.planting=planting
	plants.setup(self)
	field=SunMap.bake(illumination.bind(0))
	use_light(mat,field)
	mat.set_shader_parameter("tenant",5 if two_levels else 6)
	cover.setup(mat,[layers.roof])
	if two_levels:
		upper=mat.duplicate()
		for part in layers.up.get_children():part.material_override=upper
		storey.channel="upper_fade"
		storey.setup(upper,[layers.up])
	shafts=not "--no-barn-sun" in OS.get_cmdline_user_args()
	condition(false)

func illumination(x:float,z:float,_level:int)->Color:
	var d=absf(x)
	var light=.114+.55*exp(-absf(d-width)*.86)+.54*exp(-.29*d-.76*absf(absf(z)-depth))
	var fill=.09
	for a in lamps_at[0]:fill+=.43/(1.+a.distance_squared_to(Vector2(x,z))*.21)
	return Color(light,fill,exp(-.24*x*x),1.)

func planting(f,stage:int):
	for s in [-1,1]:
		for j in (9 if stage else 4):
			f.shrub(Vector3(s*(width+.511),0.,-depth+1.277+j*1.048),.432+.19*cos(j*2.),j%3==0)
		if stage:
			for j in 6:f.shrub(Vector3(s*(width-.41*j),0.,depth+.42),.558,true)

func pendant(x,y,z,top):
	var original:=frame
	at(x,0,z)
	lamps_at[0].append(Vector2(x,z))
	box(0,(top+y)*.5,0,.041,top-y,.041,INK,METAL)
	box(0,y+.156,0,.325,.219,.316,STEEL,METAL)
	box(0,y,0,.644,.118,.625,IRON,METAL)
	box(0,y-.153,0,.291,.216,.282,BULB,CHINA,.04,1.48)
	emitter(0,y-.27,0,6.4,1.54,1)
	frame=original

# Local feet follow actual drawn posts, including omitted shared corners.
var outdoor_posts:=PackedVector3Array()

func rails(slot,n,gated:=false,stride:=2.55,omit_start:=false,omit_end:=false):
	var old=frame
	tag_item("railrun","Rào gỗ","utility",slot,str(n,"g" if gated else "s"),FARM+"rails")
	for j in n+1:
		if not ((omit_start and j==0) or (omit_end and j==n)):
			outdoor_posts.append(frame*Vector3(j*stride,0,0))
			box(j*stride,.633,0,.198,1.494,.196,OAK,WOOD)
		if j==n:continue
		for y in [.51,1.018]:box((j+.5)*stride,y,.106,stride,.178,.09,HONEY,WOOD)
		if gated:
			beam(Vector3(j*stride,.437,.159),Vector3((j+1)*stride,1.124,.159),.116,PINE)
	hit(n*stride*.5,.64,.041,n*stride+.21,1.28,.263)
	end_item()
	frame=old

func bale(slot,roll:=false):
	tag_item("hay","Kiện cỏ khô","utility",slot,"roll" if roll else "square",FARM+"bale")
	if roll:
		hit(0,.658,0,1.37,1.33,1.246)
		var old=frame
		frame=frame.rotated_local(Vector3.RIGHT,PI*.5)
		round_piece(0,0,-.701,1.404,1.252,STRAW,360*32+CLOTH)
		for s in [-1,1]:round_piece(0,s*.412,-.701,1.428,.057,"a36c29",CLOTH)
		frame=old
	else:base(0,.32,0,1.247,.64,.759,STRAW,360*32+CLOTH,.034)
	end_item()

func feed(slot):
	tag_item("feed","Bao cám","utility",slot,"maize",FARM+"feed")
	hit(0,.38,0,.615,.76,.41)
	sculpt(Form.SACK,0,.391,0,.615,.782,.41,LINEN,print_face(96,CLOTH))
	box(0,.79,0,.521,.044,.13,LINEN,print_face(43,CLOTH,Faces.WRAP))
	end_item()

func crate(slot):
	tag_item("bushel","Thùng nông sản","utility",slot,"apple",FARM+"crate")
	hit(0,.33,0,.917,.66,.724)
	box(0,.29,0,.835,.58,.629,FRAME_WOOD,WOOD)
	for i in 3:
		for s in [-1,1]:
			box(0,.133+.193*i,.337*s,.919,.148,.067,PINE,WOOD)
			box(s*.429,.133+.193*i,0,.061,.148,.629,OAK,WOOD)
	end_item()
const FRAME_WOOD="563521"

func barrel(slot):
	tag_item("waterbutt","Thùng nước","utility",slot,"galvanized",FARM+"barrel")
	hit(0,.513,0,.813,1.026,.811)
	sculpt(Form.DRUM,0,.507,0,.828,1.014,.828,"568086",print_face(97,METAL,Faces.WRAP))
	sculpt(Form.ROLL,0,.84,0,.72,.057,.72,"33515a",GLAZE)
	end_item()

func bench(slot):
	tag_item("repair","Bàn sửa nông cụ","utility",slot,"oak",FARM+"bench")
	base(0,.881,0,2.533,.161,.897,PINE,WOOD)
	for s in [-1,1]:
		for t in [-1,1]:box(1.071*s,.423,.316*t,.161,.846,.161,OAK,WOOD)
	box(0,1.614,-.388,2.452,1.32,.101,OAK,371*32+WOOD)
	box(.742,1.158,0,.642,.4,.492,BARN,print_face(51,METAL,Faces.TILL))
	sculpt(Form.HANDLE,.742,1.416,0,.266,.116,.089,IRON,METAL)
	end_item()
