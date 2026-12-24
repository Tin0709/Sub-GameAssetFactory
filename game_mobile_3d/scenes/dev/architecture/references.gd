extends RefCounted
## Read-only inventory for the private inspector. No imports or generated resources.
const Mill=preload("res://scenes/dev/wilderness/windmill.gd")
const CANDLE:="T_CandleMaker_Atlas.png"
const CANDLE_SHA:="6ca5b8778ad00323a79e86f1ecd38b450ac610a63fda159dafcc1013c4062dca"
const ENTRIES:=[
	{"title":"Cối xay gió"},
	{"title":"Nhà gỗ","file":"SM_Plains_Cottage.glb","front":0.,"yaw":-.46,
		"sha":"824ec051588833047142543a7bb8a7768a1bd520f1bacd5fb6dc07e8fa24de2f"},
	{"title":"Kho nhỏ","file":"SM_PlainsA1_SmallShed.glb","front":-PI*.5,"yaw":-.91,
		"sha":"13736bef88884924d9a660b0c1cb3819d837109d75d24832eb871154771dddd0"},
	{"title":"Nhà kho lớn","file":"SM_PlainsA1_SpookyBarn.glb","front":PI,"yaw":-2.46,
		"sha":"e4a824800805c25bf0d3d6cdc544c6545c9ccc9686454a4986f0715a9aff90ca"},
	{"title":"Xưởng nến","file":"SM_Candlemakers_House.glb","front":-PI*.5,"yaw":-1.22,
		"note":"Mô-đun mặt tiền",
		"sha":"c0c59ec158a3191b176575b6790a1fb96b65a92f3b8bcfcfbff234edca7ecb60","atlas":CANDLE},
	{"title":"Cối xay nước","file":"SM_Pa1_Watermill.glb","front":-PI*.5,"yaw":-2.24,
		"note":"Thân nhà và máng nước",
		"sha":"dcd7b9f2883c9a1049f95e6453515f1ab497233eda1e77b2e88ffd2074fb7fd3"},
]
var available:Array[bool]=[true]
var source:=Mill.private_source()

func verified(file:String,digest:String)->bool:
	var path:=source.root.path_join(Mill.DIRECTORY).path_join(file)
	return source.permitted(path) and FileAccess.file_exists(path) and FileAccess.get_sha256(path)==digest

func scan()->void:
	available.resize(1)
	for i in range(1,ENTRIES.size()):
		var row:Dictionary=ENTRIES[i]
		var ok:=verified(row.file,row.sha) and (not row.has("atlas") or verified(CANDLE,CANDLE_SHA))
		available.append(ok)
		if not ok:push_warning("Skipping missing or changed local reference: "+row.file)

func read(index:int,mill:Mill)->Mesh:
	var row:Dictionary=ENTRIES[index]
	if not verified(row.file,row.sha):return null
	var atlas:String=row.get("atlas",Mill.ATLAS)
	if not verified(atlas,CANDLE_SHA if atlas==CANDLE else Mill.FILES[Mill.ATLAS]):return null
	var mesh:=mill.read_mesh(source.root.path_join(Mill.DIRECTORY).path_join(row.file))
	if mesh==null or mesh.get_surface_count()!=1:return null
	var mat:=mesh.surface_get_material(0) as BaseMaterial3D
	if not mat or not mat.albedo_texture or mat.albedo_texture.get_size()!=Vector2(128,128):return null
	return mesh
