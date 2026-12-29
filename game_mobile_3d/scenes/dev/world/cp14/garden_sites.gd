extends RefCounted
## Single registry for the ArchitectureLab picker and CP14 lots.
const Bowen=preload("../../architecture/bowen_grounds.gd")
const Oak=preload("oak_gardens.gd")
const SITES={"Oak-1":Bowen,"Oak-2":Oak,"Oak-3":Oak}

static func create_home(id):
	return preload("yard_home.gd").new()

static func furnish(kit,trees,house,curb,in_world):
	var id=house.address
	var yard=SITES[id].new()
	if id=="Oak-1":
		yard.plant(kit,trees,in_world)
		return Vector2(8.01,3.92)
	yard.install(kit,trees,house,curb,in_world)
	return Vector2(yard.drive_x,yard.drive_w)
