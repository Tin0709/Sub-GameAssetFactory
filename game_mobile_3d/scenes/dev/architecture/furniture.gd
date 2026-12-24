extends RefCounted
## Private, read-only study sets. Offsets are display arrangements in blocks,
## not source level transforms. Keep only the active set in memory.
const Mill=preload("res://scenes/dev/wilderness/windmill.gd")
const Meadow=preload("res://scenes/dev/architecture/meadow.gd")
const Hearth=preload("res://scenes/dev/architecture/hearth.gd")
const ATLAS_LIST:=[
	["Generic/Props/Bed/T_BedsAtlas_D.png","69d75252f1a2dd5fbb68be967f92a7591218e64cceba3ccd6b2526349b339b93"],
	["Generic/Props/Table/T_FurnitureAtlas_D.png","988ca6ee936d25324da6ddac45f8d5bc679af01654841592d4ac9c17b7b2cc9f"],
	["Generic/Props/loom/T_ShepherdsHouseAtlas_D.png","061d7c97d5826b678247e2c3f91393ced3b035e618fe0b5d2f30a15bb773b67e"],
	["Town/Props/Tiles/T_WestSideProps_D.png","394d27a517b8da51787d1788cd95e91924d56158e502789b6d2e77e65143e66c"],
	["Generic/Nature/Meshes/Hedge/T_NaturePropsAtles_D.png","d24167644401d67b4899e22169efbb9492a719c6c594c1af58a55feb93b5688a"],
	["Generic/Props/Bench/T_SWT_TableAndChairs_D.png","c07ece665dc83e279fe8433e274930bfe7dc5a4fb8943930e0fff28e0b31f970"],
	["DesertA1/Props/Table/T_DA1_VillageProps_D.png","a57458f1cfcce705cb7279ba4e4b1fa6ed0450ed60ee1ec60607161aa21fd425"],
	["DeepDark/Props/Altar/T_DD_Furniture.png","c3074a7b66cdf32381065eee22a26064c78c87594673ddc61dee60c33648fc82"],
	["PlainsA1/Props/Beekeeper_props/T_Beekeeper_Props.png","4a9e7f0c21784a6b87ebe1264efa0957bdc24c57d08f6c141d4b2b42c26a42fb"],
]
const SETS:=[
	{"title":"Phòng ngủ","area":"Generic","note":"Khung giường và chăn","items":[
		{"title":"Giường đơn","file":"Generic/Props/Bed/SM_Bed_Blue.glb","atlas":0,"pos":Vector3(-1.55,0,0),"turn":0,
			"sha":"81736d259b89f601598e43e5817d4dd4efab5985325dde0bf4371136fff64039"},
		{"title":"Tủ đầu giường","file":"Generic/Props/Table/SM_BedsideTable.glb","atlas":1,"pos":Vector3(-0.18,0,-0.83),"turn":0,
			"sha":"6707557d28f19fcbe4a9214973eae169d35b907851d921eb77ff3a30e27da92e"},
		{"title":"Giường tầng","file":"Generic/Props/Bed/SM_BunkBed_Red.glb","atlas":0,"pos":Vector3(1.38,0,0),"turn":0,
			"sha":"4e7431bdabcc9aa3b831a2def397e617e0cdd3e708d69ca11d91f445643af466"},
		{"title":"Thảm vuông","file":"Generic/Props/Carpet/SM_OrangeSquareRug.glb","atlas":2,"pos":Vector3(-0.22,0,2.51),"turn":0,
			"sha":"0cfe0577eec682ea10c75df8bef0947d56a5879b6dd7115ca4e6e62edb428b32"},
	]},
	{"title":"Bàn ăn","area":"Generic","note":"Thớ gỗ và chân ghế","items":[
		{"title":"Bàn gỗ","file":"Generic/Props/Table/SM_Table.glb","atlas":1,"pos":Vector3(0,0,0),"turn":0,
			"sha":"053010ff574e0c7512cfcbe4755f698302bf8cb2bfb32870637c2f3e1183b6a0"},
		{"title":"Ghế tựa","file":"Generic/Props/Chair/SM_Chair.glb","atlas":1,"pos":Vector3(-1.49,0,0.03),"turn":1,
			"sha":"6f9687c24cfe5368284c288035b47c89286746fda6fef03b745329b375111b0a"},
		{"title":"Ghế đẩu","file":"Generic/Props/Chair/SM_Stool.glb","atlas":1,"pos":Vector3(0.48,0,1.17),"turn":0,
			"sha":"22e5e3d2300d09f55e4b3e7bf11eaa1f588560b7158e27af19ff1dfc8eb44893"},
		{"title":"Cốc gốm","file":"Generic/Props/Cup/SM_CeramicCupOrange.glb","atlas":3,"pos":Vector3(-0.5,1.25,0.12),"turn":0,
			"sha":"0aa03f4942bec70895eb8c94ef6e4c5f5eb9608556b627654e73c4e47fc8d85a"},
		{"title":"Bình gốm","file":"Generic/Props/Vase/SM_CeramicVaseSmall.glb","atlas":4,"pos":Vector3(0.47,1.25,-0.12),"turn":0,
			"sha":"3f78d7589fe872997ea5ce018bba358299de6a6cb132b1dce3bf2d0c51e04d26"},
	]},
	{"title":"Bàn tiệc","area":"Generic","note":"Bốn biến thể ghế","items":[
		{"title":"Bàn lớn","file":"Generic/Props/Table/SM_LargeTable.glb","atlas":5,"pos":Vector3(0,0,0),"turn":0,
			"sha":"2e7fdc80d80f0eeb62bf0f3d56a7b9e8685073b24e85400ae48b0f8c48484253"},
		{"title":"Ghế đẩu 01","file":"Generic/Props/Bench/SM_Stool_01.glb","atlas":5,"pos":Vector3(-1.13,0,2.05),"turn":0,
			"sha":"7922e81803ac5abc79357dc03f2cf52a7a136c577da88db85432308b5fd44346"},
		{"title":"Ghế đẩu 02","file":"Generic/Props/Bench/SM_Stool_02.glb","atlas":5,"pos":Vector3(1.13,0,2.05),"turn":0,
			"sha":"744ff3092967de79d88158792612248397ba50ac7936e1bf42a1aef793cac850"},
		{"title":"Ghế đẩu 03","file":"Generic/Props/Bench/SM_Stool_03.glb","atlas":5,"pos":Vector3(-2.63,0,-0.15),"turn":0,
			"sha":"419d1c08e4ecb802d9c0c76df58b4465b9e5bac0a2189a41be4ed6cf560f99a0"},
		{"title":"Ghế đẩu 04","file":"Generic/Props/Bench/SM_Stool_04.glb","atlas":5,"pos":Vector3(2.63,0,0.1),"turn":0,
			"sha":"17f530c88346e24663af044ea7a01a103fb47f534c3d5873655186b41034a813"},
	]},
	{"title":"Làng sa mạc","area":"DesertA1","note":"Khung ghế và hoa văn","items":[
		{"title":"Bàn sa mạc","file":"DesertA1/Props/Table/SM_DA1_Table_01.glb","atlas":6,"pos":Vector3(0,0,0),"turn":0,
			"sha":"9796030db7d6fbaadb4213d16c274078b2302b04972acdb4fd24b70380e6ba77"},
		{"title":"Ghế tựa","file":"DesertA1/Props/Chair/SM_DA1_Chair_01.glb","atlas":6,"pos":Vector3(-1.53,0,0),"turn":1,
			"sha":"ec13ad16bc9813c77bcc76bfbd1b6a54d1b0062f2c16b0e66c9c47a62634a198"},
		{"title":"Ghế dài","file":"DesertA1/Props/Bench/SM_DA1_Bench_01.glb","atlas":6,"pos":Vector3(0,0,1.25),"turn":0,
			"sha":"dff6afb7a5676f9fad2fc2af90dde770e2a0779663889b42b770b18f3aa3bbdc"},
		{"title":"Ghế đẩu","file":"DesertA1/Props/Stool/SM_DA1_Stool_01.glb","atlas":6,"pos":Vector3(1.56,0,-0.15),"turn":0,
			"sha":"6da2fc9341a9e0da7b8f64b5ba2f363bc02bf9b39433fe7ec80a62d6546b68f9"},
	]},
	{"title":"Deep Dark","area":"DeepDark","note":"Đường viền và họa tiết","items":[
		{"title":"Bàn đá","file":"DeepDark/Props/Table/SM_DD_Table.glb","atlas":7,"pos":Vector3(0,0,0),"turn":0,
			"sha":"e58d83e886a17d75c457c079f1e16293ee8924f6f5b4bcf8b60ffcef73c606df"},
		{"title":"Ngai","file":"DeepDark/Props/Throne/SM_DD_Throne.glb","atlas":7,"pos":Vector3(0,0,-1.24),"turn":0,
			"sha":"e323b611764f8d9a7d1be3a540cfef85f81445e1f1634fac8d78ed1ac368e7c8"},
		{"title":"Ghế dài","file":"DeepDark/Props/Bench/SM_DD_Bench.glb","atlas":7,"pos":Vector3(0,0,1.28),"turn":0,
			"sha":"fcc452c8c5cbd5a3637174e0b18e21f788ba2fe0b3d12936ddd3ef303ed244c4"},
		{"title":"Bệ thờ","file":"DeepDark/Props/Altar/SM_DD_Altar.glb","atlas":7,"pos":Vector3(2.47,0,-0.72),"turn":0,
			"sha":"96660f7c3373b863de5137461e2f4ad979ca06ea875f11d3c8a7dcadc7129a96"},
	]},
	{"title":"Góc nuôi ong","area":"PlainsA1","note":"Kệ, khay và bình mật","items":[
		{"title":"Kệ gỗ","file":"PlainsA1/Props/Beekeeper_props/SM_Beekeeper_Shelves.glb","atlas":8,"pos":Vector3(-0.08,0,-1.1),"turn":1,
			"sha":"cbb237609caed646f93ca35959a0790151bfda8a151d9832d48fb78ed9fb2c65"},
		{"title":"Bàn làm việc","file":"PlainsA1/Props/Beekeeper_props/SM_Beekeeper_Table.glb","atlas":8,"pos":Vector3(-0.18,0,0.74),"turn":1,
			"sha":"c325b1ae9edb52eef06d7c994ceeac70aa8bfb147ce5f79c3fe631a5b22ba1db"},
		{"title":"Chai mật","file":"PlainsA1/Props/Beekeeper_props/SM_HoneyBottle.glb","atlas":8,"pos":Vector3(0.35,1,0.78),"turn":0,
			"sha":"0e83e65ddd7a30388068aeda81035a4d10087619fc130660330e71d377f41c58"},
		{"title":"Thùng mật","file":"PlainsA1/Props/Beekeeper_props/SM_Honey_Barrel.glb","atlas":8,"pos":Vector3(1.59,0,-0.3),"turn":0,
			"sha":"1d1e918788c643ce6e2742f00686633e95d500053ae6b1f249f7b309f13c0def"},
		{"title":"Khay tổ ong","file":"PlainsA1/Props/Beekeeper_props/SM_Beehive_Tray.glb","atlas":8,"pos":Vector3(-1.92,0,0.38),"turn":0,
			"sha":"6d3fa2b81f6fd79aa705089e811285af3236fc7e2fa685fedb3a1443384041c0"},
	]},
	Meadow.SET,
	Hearth.SET,
]
const ORIGINAL:=6
const HEARTH:=7
var pair_row:Dictionary={}
var source:=Mill.private_source()
var available:Array[bool]=[]
var group:=-1
var solo:=-1
var last:=0
var pieces:Array[MeshInstance3D]=[]
var arrays:Array[Array]=[]
var pixels:Array[Image]=[]
var textures:Array[Texture2D]=[]

func path(file:String)->String:
	return source.root.path_join(Mill.DIRECTORY.get_base_dir().get_base_dir()).path_join(file)

func verified(file:String,sha:String)->bool:
	var target:=path(file)
	return source.permitted(target) and FileAccess.file_exists(target) and FileAccess.get_sha256(target)==sha

func valid(index:int)->bool:
	if index==ORIGINAL:return Meadow.valid()
	if index==HEARTH:return Hearth.valid()
	for item:Dictionary in SETS[index].items:
		var tex:Array=ATLAS_LIST[item.atlas]
		if not verified(item.file,item.sha) or not verified(tex[0],tex[1]):return false
	return true

func scan()->void:
	available.clear()
	for i in SETS.size():
		available.append(valid(i))

func clear()->void:
	pair_row={}
	for piece in pieces:piece.free()
	pieces.clear()
	arrays.clear()
	textures.clear()
	pixels.clear()
	group=-1
	solo=-1

func usable(mesh:Mesh)->bool:
	if not mesh or mesh.get_surface_count()!=1:return false
	var mat:=mesh.surface_get_material(0) as BaseMaterial3D
	return mat!=null and mat.albedo_texture!=null and mat.albedo_texture.get_size()==Vector2(128,128)

func collection_name()->String:
	return "Hearth" if group==HEARTH else "Meadow"

func peer(index:int)->Vector2i:
	if group==HEARTH:return Hearth.PAIRS.get(index,Vector2i(-1,-1))
	if group==ORIGINAL and index>=0 and index<Meadow.PAIRS.size():return Meadow.PAIRS[index]
	return Vector2i(-1,-1)

func can_pair(index:int)->bool:
	var ref:=peer(index)
	return ref.x>=0 and available[ref.x]

func pair(index:int,mill:Mill,parent:Node3D,shader:Shader)->bool:
	if not can_pair(index):return false
	var ref:=peer(index)
	if not valid(ref.x):
		available[ref.x]=false
		return false
	var row:Dictionary=SETS[ref.x].items[ref.y]
	var mesh:=mill.read_mesh(path(row.file))
	if not usable(mesh):return false
	unpair()
	pair_row=row
	attach([mesh],mill,parent,shader)
	return true

func unpair()->void:
	if pair_row.is_empty():return
	pair_row={}
	pieces.pop_back().free()
	arrays.pop_back()
	textures.pop_back()
	pixels.pop_back()

func open(index:int,mill:Mill,parent:Node3D,shader:Shader)->bool:
	if not valid(index):
		available[index]=false
		return false
	var models:Array[Mesh]=[]
	if index==ORIGINAL or index==HEARTH:
		models=Meadow.read(Hearth.path() if index==HEARTH else Meadow.path(),SETS[index].items)
	else:
		for row:Dictionary in SETS[index].items:
			models.append(mill.read_mesh(path(row.file)))
	if models.size()!=SETS[index].items.size() or not models.all(usable):
		available[index]=false
		return false
	clear()
	group=index
	last=group
	attach(models,mill,parent,shader)
	return true

func attach(models:Array[Mesh],mill:Mill,parent:Node3D,shader:Shader,inspect_uv:=true)->void:
	for mesh in models:
		var piece:=MeshInstance3D.new()
		piece.name="StudyProp"+str(pieces.size())
		piece.mesh=mesh
		piece.scale=mill.scale
		var mat:=ShaderMaterial.new()
		mat.shader=shader
		var texture:Texture2D=mesh.surface_get_material(0).albedo_texture
		mat.set_shader_parameter("atlas",texture)
		mat.set_shader_parameter("indexed_reference",true)
		if group in [HEARTH,ORIGINAL] and pair_row.is_empty():
			var finish:Texture2D=mesh.surface_get_material(0).ao_texture
			if finish:
				mat.set_shader_parameter("joinery_map",finish)
				mat.set_shader_parameter("has_joinery",true)
		mat.set_shader_parameter("lit_shade",group==HEARTH and pieces.size() in [6,15])
		piece.material_override=mat
		parent.add_child(piece)
		pieces.append(piece)
		# The cottage uses the materials directly. Only the UV inspector
		# needs a CPU copy of every mesh and a texture readback.
		if not inspect_uv:continue
		arrays.append(mesh.surface_get_arrays(0))
		textures.append(texture)
		var image:=texture.get_image()
		if image.is_compressed():image.decompress()
		pixels.append(image)

func item(index:int)->Dictionary:
	if not pair_row.is_empty() and index==pieces.size()-1:return pair_row
	return SETS[group].items[index]

func arrange(index:int,anchor:Vector3,yaw:=0.)->AABB:
	solo=index
	var right:=Basis(Vector3.UP,yaw).x
	var result:=AABB()
	var first:=true
	for i in pieces.size():
		var piece:=pieces[i]
		var reference:=not pair_row.is_empty() and i==pieces.size()-1
		piece.visible=solo<0 or solo==i or reference
		if not piece.visible:continue
		var row:=item(i)
		var box:=piece.mesh.get_aabb()
		var base:=box.get_center()
		base.y=box.position.y
		piece.rotation.y=PI*.5*row.turn if solo<0 or (reference and peer(solo).x==5) else 0.
		if solo<0 and group==HEARTH:piece.rotation.y=.28
		piece.position=anchor-piece.basis*base
		if solo<0:
			var offset:=Vector3(row.pos)
			# Leave enough sightline past the lamp, wardrobe and headboards.
			if group==HEARTH:offset.z*=1.36
			piece.position+=offset*piece.scale
		if not pair_row.is_empty():
			# Align the two footprints with screen right even in the side view.
			var width:=box.size.dot((piece.basis.transposed()*right).abs())
			piece.position+=right*(1. if reference else -1.)*(width*.5+.16*piece.scale.x)
		var world:=piece.global_transform*box
		result=world if first else result.merge(world)
		first=false
	return result

func shade(mode:int,highlight:bool,sample:Dictionary)->void:
	for i in pieces.size():
		var mat:=pieces[i].material_override as ShaderMaterial
		mat.set_shader_parameter("mode",mode)
		# The same UV coordinate on a different texture is unrelated.
		var same:bool=highlight and not sample.is_empty() and item(i).atlas==item(sample.index).atlas
		mat.set_shader_parameter("highlight",same)
		if same:mat.set_shader_parameter("tile_index",(sample.pixel/16.).floor())
