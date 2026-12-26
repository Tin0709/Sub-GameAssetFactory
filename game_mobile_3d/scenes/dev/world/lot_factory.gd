extends RefCounted
## One construction path for Lab previews, streamed plots and collision audits.
const TYPES={
	"Main-W":preload("bluebird.gd"),
	"Mill-G":preload("garage.gd"),
	"Oak-PO":preload("post_office.gd"),
	"Mill-D":preload("diner.gd")
}
static func create(id:String):
	return TYPES.get(id,preload("homestead.gd")).new()
