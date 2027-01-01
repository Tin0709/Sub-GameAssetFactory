extends RefCounted
## Single registry for the ArchitectureLab picker and CP14 lots.
const Bowen=preload("../../architecture/bowen_grounds.gd")
const Oak=preload("oak_gardens.gd")
const Mill=preload("mill_gardens.gd")
const Laurel=preload("laurel_gardens.gd")
const Elm=preload("elm_gardens.gd")
const Park=preload("park_gardens.gd")
const Heritage=preload("heritage_gardens.gd")
const LegacyHouse=preload("../../architecture/creek/residential.gd")
const Fit=preload("heritage_fit.gd")
const Ridge=preload("ridge_gardens.gd")
const SITES={"Oak-1":Bowen,"Oak-2":Oak,"Oak-3":Oak,
	"Oak-4":Oak,"Oak-5":Oak,"Oak-6":Oak,
	"Mill-0":Mill,"Mill-1":Mill,"Mill-2":Mill,"Mill-3":Mill,"Mill-4":Mill,
	"Laurel-0":Laurel,"Laurel-1":Laurel,"Laurel-2":Laurel,"Laurel-3":Laurel,"Laurel-4":Laurel,
	"Elm-0":Elm,"Elm-1":Elm,"Elm-2":Elm,"Elm-3":Elm,"Elm-4":Elm,
	"Elm-5":Elm,"Elm-6":Elm,"Elm-7":Elm,"Elm-8":Elm,"Elm-9":Elm,
	"Park-1":Park,"Park-2":Park,"Park-3":Park,"Park-4":Park,
	"Six-1":Park,"Six-2":Park,"Six-3":Park,"Six-4":Park,
	"SF-01":Heritage,"SF-02":Heritage,"SF-03":Heritage,"SF-10":Heritage,
	"Ridge-0":Ridge,"Ridge-1":Ridge,"Ridge-2":Ridge,"Ridge-3":Ridge,
	"Ridge-4":Ridge,"Ridge-5":Ridge,"Ridge-6":Ridge,"Ridge-7":Ridge}

static func family(id):
	if id=="SF-10":return "Holloway"
	if id.begins_with("SF-"):return LegacyHouse.NAMES[id.right(2).to_int()-1]
	return preload("../homestead.gd").recipe(id)[0]

static func build_preview(b,id):
	if id.begins_with("SF-"):b.build(id.right(2).to_int()-1)
	else:b.build_lot(id)

static func curb_for(id):
	if id.begins_with("Ridge-"):return 28. if id=="Ridge-7" else 18. if id=="Ridge-6" else 22.
	if id=="SF-10":return 24.
	if id=="SF-03":return 17.
	if id in ["SF-01","SF-02"]:return 18.
	if id.begins_with("Park-"):return 19.
	if id.begins_with("Six-"):return 17.
	if id.begins_with("Elm-"):return [14.,14.,14.,14.,13.,13.,13.,13.,23.,22.][id.get_slice("-",1).to_int()]
	if id.begins_with("Mill-"):return 18.
	if id in ["Oak-4","Oak-5","Oak-6"]:return 17.
	return 24.

static func create_home(id):
	if id=="SF-10":return Fit.FarmHouse.new()
	if id.begins_with("SF-"):return Fit.TownHouse.new()
	if id in ["Oak-4","Six-4","Ridge-7"]:return preload("yard_hall.gd").new()
	return preload("yard_home.gd").new()

static func furnish(kit,trees,house,curb,in_world,id):
	var yard=SITES[id].new()
	if id=="Oak-1":
		yard.plant(kit,trees,in_world,Vector2(house.width,house.depth))
		return Vector2(8.01,3.92)
	yard.install(kit,trees,house,curb,in_world,id)
	return Vector2(yard.drive_x,yard.drive_w)
