extends RefCounted
## User reference sheet translated to sixteen original, independently inspectable meshes.
const SHA="ddbd713e0d82b805971b27dbcb179fb16ec41b92f453421578a246af4e2020a3"
const SET:={"title":"Hearth · Nhà quê","area":"Tự thiết kế","note":"16 mẫu theo ảnh","items":[
	{"title":"Sofa ba chỗ","file":"GEO-Sofa","atlas":-2,"turn":0,"pos":Vector3(-56,0,-61)/16.},
	{"title":"Ghế bành","file":"GEO-Lounge","atlas":-2,"turn":0,"pos":Vector3(-14,0,-61)/16.},
	{"title":"Bàn trà","file":"GEO-Coffee","atlas":-2,"turn":0,"pos":Vector3(19,0,-61)/16.},
	{"title":"Kệ và TV","file":"GEO-Television","atlas":-2,"turn":0,"pos":Vector3(57,0,-61)/16.},
	{"title":"Giường đôi","file":"GEO-Double","atlas":-2,"turn":0,"pos":Vector3(-56,0,-14)/16.},
	{"title":"Giường đơn","file":"GEO-Single","atlas":-2,"turn":0,"pos":Vector3(-14,0,-14)/16.},
	{"title":"Tủ và đèn","file":"GEO-Nightlight","atlas":-2,"turn":0,"pos":Vector3(19,0,-14)/16.},
	{"title":"Tủ áo","file":"GEO-Wardrobe","atlas":-2,"turn":0,"pos":Vector3(57,0,-14)/16.},
	{"title":"Bàn ăn","file":"GEO-Table","atlas":-2,"turn":0,"pos":Vector3(-56,0,33)/16.},
	{"title":"Ghế gỗ","file":"GEO-Chair","atlas":-2,"turn":0,"pos":Vector3(-14,0,33)/16.},
	{"title":"Kệ sách","file":"GEO-Shelves","atlas":-2,"turn":0,"pos":Vector3(19,0,33)/16.},
	{"title":"Chậu rửa","file":"GEO-Sink","atlas":-2,"turn":0,"pos":Vector3(57,0,33)/16.},
	{"title":"Tủ lạnh","file":"GEO-Fridge","atlas":-2,"turn":0,"pos":Vector3(-56,0,75)/16.},
	{"title":"Bếp lò","file":"GEO-Oven","atlas":-2,"turn":0,"pos":Vector3(-14,0,75)/16.},
	{"title":"Tủ kéo","file":"GEO-Dresser","atlas":-2,"turn":0,"pos":Vector3(19,0,75)/16.},
	{"title":"Đèn đứng","file":"GEO-Floorlamp","atlas":-2,"turn":0,"pos":Vector3(57,0,75)/16.},
]}
const PAIRS:={2:Vector2i(1,0),4:Vector2i(0,0),5:Vector2i(0,0),6:Vector2i(0,1),
	8:Vector2i(1,0),9:Vector2i(1,1),10:Vector2i(5,0)}

static func path()->String:
	return OS.get_environment("USERPROFILE").path_join("Desktop/Dev/Blender BackUp/Architecture Lab/Hearth/Roomy/Hearth.glb")

static func valid()->bool:
	return OS.has_feature("editor") and FileAccess.file_exists(path()) and FileAccess.get_sha256(path())==SHA
