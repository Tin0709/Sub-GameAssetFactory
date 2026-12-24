extends RefCounted
## Original design. Kept separate from the verified research catalog.
const SHA="8ba7b35fad419ec83f758d5eaa36f6f8976b3c0bca224f0f55f1ff0562f707d5"
const SET:={"title":"Meadow · Nhà gỗ","area":"Tự thiết kế","note":"Gỗ mật ong và chăn dệt","items":[
	{"title":"Giường chăn rêu","file":"GEO-Bed","atlas":-1,"turn":0,"pos":Vector3(-25,0,5)/16.},
	{"title":"Tủ đầu giường","file":"GEO-Nightstand","atlas":-1,"turn":0,"pos":Vector3(-4,0,-7)/16.},
	{"title":"Bàn viết","file":"GEO-Desk","atlas":-1,"turn":0,"pos":Vector3(20,0,-6)/16.},
	{"title":"Ghế đệm","file":"GEO-Chair","atlas":-1,"turn":2,"pos":Vector3(16,0,9)/16.},
	{"title":"Kệ sách","file":"GEO-Books","atlas":-1,"turn":0,"pos":Vector3(49,0,-8)/16.},
	{"title":"Đèn bàn","file":"GEO-Lamp","atlas":-1,"turn":0,"pos":Vector3(-4,12,-7)/16.},
]}
# Reference group and prop. No lamp equivalent in the study.
const PAIRS:=[Vector2i(0,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1),Vector2i(5,0)]

static func path()->String:
	return OS.get_environment("USERPROFILE").path_join("Desktop/Dev/Blender BackUp/Architecture Lab/Meadow Bedroom/Meadow.glb")

static func valid()->bool:
	return OS.has_feature("editor") and FileAccess.file_exists(path()) and FileAccess.get_sha256(path())==SHA

static func read(file:String,items:Array)->Array[Mesh]:
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	if doc.append_from_file(file,state)!=OK:return []
	var root:=doc.generate_scene(state)
	if not root:return []
	var models:Array[Mesh]=[]
	for row:Dictionary in items:
		var node:=root.find_child(row.file,true,false) as MeshInstance3D
		if not node or not node.mesh:break
		models.append(node.mesh)
	root.free()
	return models
