extends "res://scenes/dev/wilderness/cottage.gd"
## All positions in metres. A batch is one visibility unit, not one draw per board.
const Plan=preload("hollow_layout.gd")
const Mill=preload("res://scenes/dev/wilderness/windmill.gd")
const Visit=preload("res://scenes/dev/architecture/cottage_visit.gd")
const CREAM="efe2ba"
const GLASS="34525a"
const CHARCOAL="302e32"
const RUST="a43b2b"
const AMBER="e9b752"
const NAVY="30539b"
const DARK="433128"
const SILVER="9f9d96"
const STRIPE="e5ce8c"
var furniture:Dictionary={}
var bounds:Array[AABB]=[]
var rooms:Array[Dictionary]=[]
var pieces:=0

func prepare()->bool:
	var ref:=Mill.private_source()
	var path:=ref.root.path_join(Mill.DIRECTORY).path_join(Mill.ATLAS)
	if not ref.permitted(path) or not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=Mill.FILES[Mill.ATLAS]:return false
	var ink:=ShaderMaterial.new()
	ink.shader=preload("hollow.gdshader")
	ink.set_shader_parameter("atlas",ImageTexture.create_from_image(Image.load_from_file(path)))
	mat=ink
	world=Node3D.new()
	world.name="PineHollow"
	var solid:=StaticBody3D.new()
	solid.name="Solids"
	world.add_child(solid)
	var visit:=Visit.new()
	visit.mill=Mill.new()
	visit.mill.scale=Vector3.ONE*BLOCK
	visit.surface=preload("res://scenes/dev/architecture/surface.gdshader")
	visit.add_child(visit.mill)
	for node in [visit.actors,visit.presentation,visit.view]:visit.add_child(node)
	var set:=visit.load_models(1)
	for key in set:
		var obj:MeshInstance3D=set[key]
		furniture[key]=[obj.mesh,obj.material_override,obj.scale]
	visit.free()
	if furniture.is_empty():
		push_warning("Pine Hollow: thiếu bộ nội thất B đã xác minh.")
	assign_tiles()
	for lot in Plan.LOTS:
		tile_map[lot[3]]=FIRED if lot[2] in ["chapel","store"] else PLASTER
		tile_map[lot[4]]=STONE_TILE
	for hue in [CREAM,"d7c6ab","9b887c"]:tile_map[hue]=PLASTER
	for hue in ["84634e","987054","714631"]:tile_map[hue]=TIMBER
	rng.seed=21439
	return true

func pt(p:Vector3,n:Vector3,c:Color)->void:
	var local:=(_axes.transposed()*n).abs()
	c.a=0. if local[local.max_axis_index()]>.999 else .78
	super.pt(p,n,c)

func hit(x,y,z,w,h,d,slope:=0.)->void:
	super.hit(x,y,z,w,h,d,slope)
	var node:=world.get_node("Solids").get_child(-1) as CollisionShape3D
	var span:Vector3=node.shape.size
	bounds.append(AABB(node.position-span*.5,span))

func furnish_item(idx:int,x:float,z:float,turn:int=0)->void:
	var key:="H"+str(idx)
	if not furniture.has(key):return
	var data:Array=furniture[key]
	var obj:=MeshInstance3D.new()
	obj.mesh=data[0]
	obj.material_override=data[1]
	obj.basis=frame.basis*Basis(UP,turn*PI*.5).scaled(data[2])
	var bb:=obj.mesh.get_aabb()
	var foot:=bb.get_center()
	foot.y=bb.position.y
	obj.position=frame*Vector3(x,.047,z)-obj.basis*foot
	group.add_child(obj)
	var dim:Vector3=bb.size*data[2]
	if turn%2!=0:dim=Vector3(dim.z,dim.y,dim.x)
	hit(x,0.,z,dim.x,dim.y,dim.z)
	box(x,.041,z,dim.x+.12,.005,dim.z+.12,"513d33")
	pieces+=1

# Hand-lettered fascia. Merge contiguous horizontal pixels into a strip.
const GLYPH={
	"A":[2,5,7,5,5],"B":[6,5,6,5,6],"C":[7,4,4,4,7],"D":[6,5,5,5,6],
	"E":[7,4,6,4,7],"F":[7,4,6,4,4],"G":[7,4,5,5,7],"H":[5,5,7,5,5],
	"I":[7,2,2,2,7],"J":[7,1,1,5,2],"K":[5,5,6,5,5],"L":[4,4,4,4,7],
	"M":[5,7,7,5,5],"N":[5,7,7,7,5],"O":[7,5,5,5,7],"P":[7,5,7,4,4],
	"R":[6,5,6,5,5],"S":[7,4,7,1,7],"T":[7,2,2,2,2],"U":[5,5,5,5,7],
	"V":[5,5,5,5,2],"W":[5,5,7,7,5],"Y":[5,5,2,2,2]," ":[0,0,0,0,0]}
func lettering(t:String,x:float,y:float,z:float,k:float,paint:String)->void:
	var span:=(t.length()*4+2)*k
	box(x,y-k,z,span,7*k,.14,DARK,.02)
	box(x,y-.72*k,z+.073,span-.5*k,6.44*k,.05,paint)
	for i in t.length():
		for j in 5:
			var bits:int=GLYPH[t[i]][j]
			for b in 3:
				if bits&(4>>b):
					box(x+(i*4+b+1.-t.length()*2.)*k,y+(4-j)*k,z+.115,k*1.015,k*1.015,.044,CREAM)
