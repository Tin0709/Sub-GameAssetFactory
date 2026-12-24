extends RefCounted
## User reference sheet translated to sixteen original, independently inspectable meshes.
const SHA="9b18ec8ae471bb91ff1a2f74f9535b0bdfb891d2e513d6eb6b33c1a003642ed1"
const SET:={"title":"Hearth · Nhà quê","area":"Tự thiết kế","note":"16 mẫu theo ảnh","items":[
	{"title":"Sofa ba chỗ","file":"GEO-Sofa","atlas":-2,"turn":0,"pos":Vector3(-50,0,-57)/16.},
	{"title":"Ghế bành","file":"GEO-Lounge","atlas":-2,"turn":0,"pos":Vector3(-14,0,-57)/16.},
	{"title":"Bàn trà","file":"GEO-Coffee","atlas":-2,"turn":0,"pos":Vector3(17,0,-57)/16.},
	{"title":"Kệ và TV","file":"GEO-Television","atlas":-2,"turn":0,"pos":Vector3(51,0,-57)/16.},
	{"title":"Giường đôi","file":"GEO-Double","atlas":-2,"turn":0,"pos":Vector3(-50,0,-14)/16.},
	{"title":"Giường đơn","file":"GEO-Single","atlas":-2,"turn":0,"pos":Vector3(-14,0,-14)/16.},
	{"title":"Tủ và đèn","file":"GEO-Nightlight","atlas":-2,"turn":0,"pos":Vector3(17,0,-14)/16.},
	{"title":"Tủ áo","file":"GEO-Wardrobe","atlas":-2,"turn":0,"pos":Vector3(51,0,-14)/16.},
	{"title":"Bàn ăn","file":"GEO-Table","atlas":-2,"turn":0,"pos":Vector3(-50,0,31)/16.},
	{"title":"Ghế gỗ","file":"GEO-Chair","atlas":-2,"turn":0,"pos":Vector3(-14,0,31)/16.},
	{"title":"Kệ sách","file":"GEO-Shelves","atlas":-2,"turn":0,"pos":Vector3(17,0,31)/16.},
	{"title":"Chậu rửa","file":"GEO-Sink","atlas":-2,"turn":0,"pos":Vector3(51,0,31)/16.},
	{"title":"Tủ lạnh","file":"GEO-Fridge","atlas":-2,"turn":0,"pos":Vector3(-50,0,69)/16.},
	{"title":"Bếp lò","file":"GEO-Oven","atlas":-2,"turn":0,"pos":Vector3(-14,0,69)/16.},
	{"title":"Tủ kéo","file":"GEO-Dresser","atlas":-2,"turn":0,"pos":Vector3(17,0,69)/16.},
	{"title":"Đèn đứng","file":"GEO-Floorlamp","atlas":-2,"turn":0,"pos":Vector3(51,0,69)/16.},
]}
const PAIRS:={2:Vector2i(1,0),4:Vector2i(0,0),5:Vector2i(0,0),6:Vector2i(0,1),
	8:Vector2i(1,0),9:Vector2i(1,1),10:Vector2i(5,0)}

static func path()->String:
	return OS.get_environment("USERPROFILE").path_join("Desktop/Dev/Blender BackUp/Architecture Lab/Hearth/Timber/Hearth.glb")

static func valid()->bool:
	return OS.has_feature("editor") and FileAccess.file_exists(path()) and FileAccess.get_sha256(path())==SHA
