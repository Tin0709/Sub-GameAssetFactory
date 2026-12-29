extends RefCounted
## One construction path for Lab previews, streamed plots and collision audits.
const TYPES={
	"Camp-H":preload("hickory_hall.gd"),
	"Camp-L":preload("laurel_lodge.gd"),
	"Slate-P":preload("slate_parts.gd"),
	"Slate-Q":preload("slate_office.gd"),
	"SV-W":preload("station_workshop.gd"),
	"SV-A":preload("station_house.gd"),
	"SV-B":preload("station_boiler.gd"),
	"SV-T":preload("station_hall.gd"),
	"Mill-M":preload("community_clinic.gd"),
	"Farm-C":preload("henhouse.gd"),
	"Mill-L":preload("sheriff.gd"),
	"Main-B":preload("bell.gd"),
	"Mill-Y":preload("hardwoods.gd"),
	"Pond-F":preload("fishing_club.gd"),
	"Maple-H":preload("town_hall.gd"),
	"Park-S":preload("school.gd"),
	"Farm-G":preload("glasshouse.gd"),
	"Six-P":preload("clubhouse.gd"),
	"Farm-S":preload("feed_mill.gd"),
	"Park-L":preload("library.gd"),
	"Mill-B":preload("reed.gd"),
	"Six-W":preload("waterworks.gd"),
	"Pine-R":preload("ranger.gd"),
	"Farm-H":preload("outbuilding.gd"),
	"Farm-F":preload("outbuilding.gd"),
	"Farm-P":preload("outbuilding.gd"),
	"Oak-4":preload("hall_house.gd"),
	"Six-4":preload("hall_house.gd"),
	"Ridge-7":preload("hall_house.gd"),
	"Main-W":preload("bluebird.gd"),
	"Mill-G":preload("garage.gd"),
	"Oak-PO":preload("post_office.gd"),
	"Mill-D":preload("diner.gd")
}
static func create(id:String):
	return TYPES.get(id,preload("homestead.gd")).new()
