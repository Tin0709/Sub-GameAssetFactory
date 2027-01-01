extends RefCounted
## Reversible finish for public footpaths and the unprinted gravel drives.
## The survey, vehicle lanes, solid bodies and architectural kits stay put.
const Paving = preload("../main_paving.gd")
const Contact = preload("res://scripts/paving_contact.gd")
const Sidewalk = preload("sidewalk.gd")
const SLOT := &"_cp16_walkway"
const BED := .022
const TOP := .034
const GAP := .032
var _plan
var _on := false
var _boxes := []
var _paint := []
var _extra := Contact.new()
var _node: MultiMeshInstance3D

# Called just before StreetKit.finish() frees its sector arrays. The dirt
# pads in ridge_gardens._pad and park_gardens._barton are too saturated
# for StreetKit's concrete test and have no soil tag of their own.
static func capture(plan, first: int) -> void:
	if "cp16-old-walkway" in OS.get_cmdline_user_args() or not plan.has_meta("walk_first"): return
	var study := style()
	var swatches := {}
	for hex: String in ["af936d","b49373","a0815d","a07c51","a57f54"]:
		swatches[Color(hex).srgb_to_linear()] = hex
	var edits := []
	var yards:Array[Transform3D]=[]
	var slot := first
	for key: Vector3i in plan.sectors:
		if key.y==0:
			var row: Array = plan.sectors[key]
			for i in range(0,row.size(),2):
				var ink: Color = row[i+1]
				var t: Transform3D = row[i]
				if absf(t.basis.y.y-.2)>.0001: continue
				if study>=4 and minf(t.basis.x.length_squared(),t.basis.z.length_squared())>.24:yards.append(t)
				if not swatches.has(ink): continue
				var mark: String = swatches[ink]
				var wide := t.basis.x.length()
				var deep := t.basis.z.length()
				var top := t.origin.y+.1
				var lift := top-snappedf(top,.5)
				var tone: Color
				match mark:
					"af936d","b49373":
						if wide<3.5 or wide>4. or deep<4. or absf(lift-.019)>.0001: continue
						tone = Color("a58864") if mark=="af936d" else Color("a28c74")
					"a0815d":
						if absf(wide-.38)>.0001 or deep<4. or absf(lift-.021)>.0001: continue
						tone = Color("907657")
					"a07c51","a57f54":
						if minf(wide,deep)>1.5 or maxf(wide,deep)<2. or absf(lift-.0185)>.0006: continue
						tone = Color("957951")
					_: continue
				tone = tone.srgb_to_linear()
				var role:=233 if mark=="a0815d" else 234 if mark in ["a07c51","a57f54"] else 230
				tone.a = float(role if study else 235)/255.
				edits.append([slot,i/2,ink,tone,t])
		slot += 1
	if study>=4:
		_seal(edits,yards)
		if plan.settlement: _seal_carports(edits,plan.settlement.at)
	plan.set_meta(SLOT,edits)

# The Homestead carport is building geometry, absent from StreetKit.
# Its 3.58 m apron ends at local z=11.08 on the 6 cm house plinth.
# Suppress the gravel shader's worn end only where the whole driveway
# mouth meets this apron. Keep both shoulders and the street end intact.
static func _seal_carports(edits: Array, lots: Dictionary) -> void:
	const WIDTH := 3.58
	const SILL := 11.08
	for house in lots.values():
		if not ("spec" in house and "width" in house): continue
		if not house.spec is Array or house.spec.size()<8 or house.spec[7]!="car": continue
		var frame: Transform3D = house.transform
		var center := Vector3(house.width+WIDTH*.5,.005,SILL)
		for edit: Array in edits:
			var ink: Color = edit[3]
			if ink.a8!=230: continue
			var drive: Transform3D = edit[4]
			if frame.basis.z.dot(drive.basis.z.normalized())<.99999: continue
			var mouth := drive*Vector3(0.,.5,-.5)
			var delta := frame.inverse()*mouth-center
			if absf(delta.y)>.06 or delta.z<-.1 or delta.z>.001: continue
			if absf(delta.x)+absf(drive.basis.x.length()-WIDTH)*.5>.05: continue
			ink.g8 |= 1 # local -Z, same encoding as _seal
			edit[3]=ink

# Four local edge flags survive batching in the two low bits of r and g.
# Ignore paint strips and shadows. Only a paved neighbour on the same
# level can close the lip. Centreline and tyre wear stay independent.
static func _seal(edits:Array, yards:Array[Transform3D])->void:
	for e in edits:
		var ink:Color=e[3]
		if ink.a8==233:continue
		var t:Transform3D=e[4]
		var axes:=t.basis.orthonormalized().transposed()
		var half:=Vector2(t.basis.x.length(),t.basis.z.length())*.5
		var flags:=0
		for other in yards:
			if absf(t.origin.y-other.origin.y)>.033:continue
			# Skip distant blocks before projecting their footprint.
			if t.origin.distance_squared_to(other.origin)>4096.:continue
			var c:=axes*(other.origin-t.origin)
			var bounds:=((axes*other.basis.x).abs()+(axes*other.basis.z).abs())*.5
			var dx:=absf(c.x)-bounds.x-half.x
			var dz:=absf(c.z)-bounds.z-half.y
			if absf(dx)<.34 and dz<-.17 and absf(c.x)+bounds.x>half.x+.28:
				flags|=1 if c.x<0. else 2
			if absf(dz)<.34 and dx<-.17 and absf(c.z)+bounds.z>half.y+.28:
				flags|=4 if c.z<0. else 8
		ink.r8=(ink.r8&252)|(flags&3)
		ink.g8=(ink.g8&252)|(flags>>2)
		e[3]=ink


static func style()->int:
	for i in range(6):
		if "cp16-drive-%d"%i in OS.get_cmdline_user_args():return i
	return 5

func bind(w) -> void:
	clear()
	if not w.compact or w.mode!="World" or "cp16-old-walkway" in w.args: return
	var p = w.street.plan
	if not p.has_meta("walk_first") or not p.get("paving_contact"): return
	_plan = p
	var cells: Dictionary = p.paving_contact.cells
	for key: Vector2i in cells:
		for slab: Array in cells[key]:
			if absf(slab[4]-BED)>.0001: continue
			var mid: Vector2 = slab[0]
			if key!=Vector2i((mid/Contact.CELL).floor()): continue
			if maxf(absf(slab[1].x),absf(slab[1].y))<.99999: continue
			_complete(cells,_rect(slab))
	if p.settlement:
		var lots: Dictionary = p.settlement.at
		if lots.has("Park-L"): _library(cells,lots["Park-L"].transform)
		if lots.has("SF-15"): _forecourt(cells,lots["SF-15"].transform)
	for edit: Array in p.get_meta(SLOT,[]):
		var child = p.get_child(edit[0])
		if not child is MultiMeshInstance3D or child.multimesh.instance_count<=edit[1]: continue
		_paint.append([child.multimesh,edit[1],edit[2],edit[3]])
		if p.street_pages:
			for group in p.street_pages.groups:
				var cursor := 0
				for member in group[3]:
					if member==child:
						_paint.append([group[2].multimesh,cursor+edit[1],edit[2],edit[3]])
						break
					cursor += member.multimesh.instance_count
		var t: Transform3D = edit[4]
		var frame := Transform3D(t.basis.orthonormalized(),t.origin)
		_extra.add(frame,Vector2.ZERO,Vector2(t.basis.x.length(),t.basis.z.length()),.1)

static func _rect(slab: Array) -> Rect2:
	var half_size: Vector2 = slab[3]
	var span: Vector2 = slab[1].abs()*half_size.x+slab[2].abs()*half_size.y
	return Rect2(slab[0]-span,span*2.)

static func _find(cells: Dictionary, at: Vector2, top: float) -> Rect2:
	var key := Vector2i((at/Contact.CELL).floor())
	for slab: Array in cells.get(key,[]):
		if absf(slab[4]-top)>.0001: continue
		var r := _rect(slab)
		if r.has_point(at): return r
	return Rect2()

# main_paving.walk called with integer endpoints can leave the last
# metres of mortar uncovered. Prove the pitch and each wearing slab
# before adding new squares. A designed break gets no new surface.
func _complete(cells: Dictionary, bed: Rect2) -> void:
	var length_m := maxf(bed.size.x,bed.size.y)
	var width := minf(bed.size.x,bed.size.y)
	if width<1.5 or width>2.4 or absf(length_m-roundf(length_m))>.001: return
	var count := ceili(length_m/2.12)
	var pitch := floorf(roundf(length_m)/count)
	var tail := roundi(length_m-pitch*count)
	if pitch<1. or tail<1: return
	var axis := Vector2.RIGHT if bed.size.x>bed.size.y else Vector2.DOWN
	var other := axis.orthogonal().abs()
	var start := bed.position+other*width*.5
	for i in count:
		var mid := start+axis*((i+.5)*pitch)
		var tile := _find(cells,mid,TOP)
		if tile.get_center().distance_to(mid)>.001: return
		if tile.size.distance_to(axis*(pitch-GAP)+other*width)>.001: return
	var end := start+axis*(pitch*count)
	var extension := Rect2(end-other*width*.5,axis*tail+other*width)
	var lo := Vector2i((extension.position/Contact.CELL).floor())
	var hi := Vector2i((extension.end/Contact.CELL).floor())
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			for slab: Array in cells.get(Vector2i(x,z),[]):
				if slab[4]>BED+.001 and _rect(slab).intersects(extension.grow(-.002)): return
	for i in tail:
		var tint: String = Paving.CONCRETE[(count+i)%Paving.CONCRETE.size()]
		_piece(end+axis*(i+.5),axis*(1.-GAP)+other*width,TOP,tint)

# library.build_entry: the stone return is 13.43 m wide with its
# inner edge at local 8.241 - 1.735/2. Leave the brick stair nosings
# untouched. Finish the parallel gap on either side of the approach.
func _library(cells: Dictionary, frame: Transform3D) -> void:
	if not frame.basis.is_equal_approx(Basis.IDENTITY): return
	var site := Vector2(frame.origin.x,frame.origin.z)
	var apron := _find(cells,site+Vector2(0.,6.),BED)
	var walk := _find(cells,site+Vector2(0.,12.),BED)
	var front := site.y+8.241-1.735*.5
	var gap := front-apron.end.y
	if gap<.04 or gap>.32 or absf(walk.position.y-apron.end.y)>.002: return
	if absf(walk.size.x-2.13)>.002 or absf(walk.size.y-8.)>.002: return
	var radius := site.x-walk.position.x
	var grow := 2.*radius-walk.size.x
	if grow<.12 or grow>.55 or radius>=6.715: return
	# The kerb approach was offset from the centre of both the stone
	# steps and the 2 m survey strip. Continue its existing four panels
	# across the exposed shoulder with matching joints and pigments.
	var flank := Rect2(Vector2(walk.end.x,walk.position.y),Vector2(grow,walk.size.y))
	if not _open(cells,flank): return
	for i in 4:
		var tile := _find(cells,Vector2(site.x,flank.position.y+1.+i*2.),TOP)
		if tile.size.distance_to(Vector2(walk.size.x,2.-GAP))>.002: return
	_piece(flank.get_center(),flank.size,BED,"817a6d")
	for i in 4:
		_piece(Vector2(flank.get_center().x,flank.position.y+1.+i*2.),Vector2(grow,2.-GAP),TOP,Paving.CONCRETE[i])
	for side: float in [-1.,1.]:
		var center := Vector2(site.x+side*(6.715+radius)*.5,front-gap*.5)
		var size := Vector2(6.715-radius,gap)
		if _open(cells,Rect2(center-size*.5,size)): _piece(center,size,.033,"b7aa91")

# Red Finch has a rear pad, an east pad and a side drive. Close only
# the narrow slot bounded by all three, below the original apron paint.
func _forecourt(cells: Dictionary, frame: Transform3D) -> void:
	if not frame.basis.is_equal_approx(Basis.IDENTITY): return
	var site := Vector2(frame.origin.x,frame.origin.z)
	var rear := _find(cells,site+Vector2(8.,-5.),.011)
	var east := _find(cells,site+Vector2(13.,0.),.012)
	var drive := _find(cells,site+Vector2(17.,0.),.018)
	if not rear.has_area() or not east.has_area() or not drive.has_area(): return
	var gap := Rect2(east.position.x,rear.end.y,drive.position.x-east.position.x,east.position.y-rear.end.y)
	if not gap.has_area() or gap.size.x>4. or gap.size.y>1.25: return
	if rear.end.x<gap.end.x or drive.position.y>gap.position.y or not _open(cells,gap): return
	_piece(gap.get_center(),gap.size,.012,"696867",231)

func _open(cells: Dictionary, r: Rect2) -> bool:
	if not Sidewalk._uncovered(cells,r.grow(-.002)): return false
	var terrain = _plan.terrain
	for z in range(floori(r.position.y),ceili(r.end.y)):
		for x in range(floori(r.position.x),ceili(r.end.x)):
			if terrain.kind(x,z) not in [11,13] or not is_zero_approx(terrain.ground(x,z)): return false
	return true

func _piece(mid: Vector2, size: Vector2, top: float, tone: String, tag:=232) -> void:
	var tint := Color(tone).srgb_to_linear()
	tint.a = tag/255.
	var basis := Basis.IDENTITY.scaled(Vector3(size.x,.2,size.y))
	_boxes.append([Transform3D(basis,Vector3(mid.x,top-.1,mid.y)),tint])
	_extra.add(Transform3D.IDENTITY,mid,size,top)

func set_enabled(on: bool) -> void:
	if _on==on or not is_instance_valid(_plan): return
	_on = on
	_plan.clay.set_shader_parameter(&"cp16_drive",style() if on else 0)
	for patch in _paint:
		patch[0].set_instance_color(patch[1],patch[3] if on else patch[2])
	# A shoulder may share a contact-index cell with sidewalk.gd. Remove
	# only our own records even if that layer was already switched off.
	var cells: Dictionary = _plan.paving_contact.cells
	for key in _extra.cells:
		if on:
			cells[key] = cells.get(key,[])+_extra.cells[key]
		elif cells.has(key):
			var row: Array = cells[key]
			for slab in _extra.cells[key]: row.erase(slab)
			if row.is_empty(): cells.erase(key)
	if not on:
		if is_instance_valid(_node): _node.free()
		_node = null
		return
	if _boxes.is_empty(): return
	var mesh := BoxMesh.new()
	mesh.material = _plan.clay
	var mm := MultiMesh.new()
	mm.mesh = mesh
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = _boxes.size()
	for i in _boxes.size():
		mm.set_instance_transform(i,_boxes[i][0])
		mm.set_instance_color(i,_boxes[i][1])
	_node = MultiMeshInstance3D.new()
	_node.name = "PathSurfaceReturns"
	_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_node.multimesh = mm
	_plan.add_child(_node)

func clear() -> void:
	set_enabled(false)
	_extra.cells.clear()
	_paint.clear()
	_boxes.clear()
	_plan = null
	_node = null
	_on = false
