extends RefCounted
## Join two trimmed town walks only on empty, level grass beside both streets.
## Keep the street batches untouched. The review owns the small infill mesh
## and the corresponding temporary foot-contact entries.
const Paving=preload("../main_paving.gd")
const Contact=preload("res://scripts/paving_contact.gd")
const WALK:=1.65
const EDGE:=.18
const RETURN:=1.
const BED:=.026
const TOP:=.038
var _plan
var _corners:Array[Vector3]=[]
var _node:MultiMeshInstance3D
var _saved:={}

func bind(w) -> void:
	clear()
	if not w.compact or w.mode!="World" or "--cp16-open-corners" in w.args:return
	var p=w.street.plan
	if not p.paving_contact or not p.has_meta("walk_first"):return
	_plan=p
	# The index repeats a slab across cells. Read the centre cell only.
	# Both axes use main_paving.walk, with the long axis in local X.
	var horizontal:Array[Rect2]=[]
	var vertical:Array[Rect2]=[]
	var cells:Dictionary=p.paving_contact.cells
	for key in cells:
		for slab:Array in cells[key]:
			if absf(slab[4]-BED)>.0001:continue
			var half_size:Vector2=slab[3]
			if absf(half_size.y-WALK*.5)>.001 or half_size.x<1.:continue
			var mid:Vector2=slab[0]
			if key!=Vector2i((mid/Contact.CELL).floor()):continue
			var span:Vector2=slab[1].abs()*half_size.x+slab[2].abs()*half_size.y
			var rect:=Rect2(mid-span,span*2.)
			if absf(slab[1].x)>.99999:horizontal.append(rect)
			elif absf(slab[1].y)>.99999:vertical.append(rect)
	for h in horizontal:
		for v in vertical:
			# The transverse walk owns the corner. On equal-width streets
			# it already reaches the crossing and the missing span is zero.
			var side:=signf(v.get_center().x-h.get_center().x)
			var bank:=signf(v.get_center().y-h.get_center().y)
			var start:=h.end.x if side>0. else h.position.x
			var inner:=v.end.x if side>0. else v.position.x
			if absf((inner-start)*side+EDGE-RETURN)>.002:continue
			var outer:=h.end.y if bank>0. else h.position.y
			var end_z:=v.position.y if bank>0. else v.end.y
			if absf((end_z-outer)*bank-.01)>.002:continue
			var center:=Vector2(start+side*RETURN*.5,outer-bank*WALK*.5)
			if _vacant(p.terrain,cells,center,side,bank):
				_corners.append(Vector3(center.x,bank,center.y))

static func _vacant(terrain,cells:Dictionary,center:Vector2,side:float,bank:float) -> bool:
	# The two tiles below the missing return must be grass verge. Leave
	# parking pads, driveway cuts and all asphalt (including paint) intact.
	for z in [center.y-.7,center.y+.7]:
		var i:int=terrain.index(center.x,z)
		if terrain.land[3*i]!=13 or not is_zero_approx(terrain.top[i]) or not is_nan(terrain.deck[i]):return false
	if terrain.land[3*terrain.index(center.x+side*2.,center.y)]!=12:return false
	if terrain.land[3*terrain.index(center.x,center.y-bank*1.6)]!=12:return false
	# Mill Road's raised tactile crossings already furnish their own pads.
	var area:=Rect2(center-Vector2(RETURN,WALK)*.5,Vector2(RETURN,WALK)).grow(-.005)
	if bank>0.:area.position.y-=EDGE
	area.size.y+=EDGE
	var lo:=Vector2i((area.position/Contact.CELL).floor())
	var hi:=Vector2i((area.end/Contact.CELL).floor())
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			for slab:Array in cells.get(Vector2i(x,z),[]):
				if slab[4]<=0. or slab[4]>.12:continue
				var half_size:Vector2=slab[3]
				var span:Vector2=slab[1].abs()*half_size.x+slab[2].abs()*half_size.y
				if area.intersects(Rect2(slab[0]-span,span*2.)):return false
	return true

func apply(on:bool) -> void:
	if not on:
		if is_instance_valid(_node):_node.free()
		_node=null
		if is_instance_valid(_plan):
			var cells:Dictionary=_plan.paving_contact.cells
			for key in _saved:
				if _saved[key]==null:cells.erase(key)
				else:cells[key]=_saved[key]
		_saved.clear()
		return
	if _node or _corners.is_empty() or not is_instance_valid(_plan):return
	var mesh:=BoxMesh.new()
	mesh.material=_plan.clay
	var batch:=MultiMesh.new()
	batch.mesh=mesh
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.instance_count=3*_corners.size()
	var contact:=Contact.new()
	for i in _corners.size():
		var corner:=_corners[i]
		var mid:=Vector2(corner.x,corner.z)
		var edge:=mid-Vector2(0,corner.y*(WALK+EDGE)*.5)
		var tint:String=Paving.CONCRETE[i%Paving.CONCRETE.size()]
		_box(batch,3*i,mid,Vector2(RETURN,WALK),BED,.2,"817a6d")
		_box(batch,3*i+1,mid,Vector2(RETURN-.032,WALK),TOP,.2,tint)
		_box(batch,3*i+2,edge,Vector2(RETURN,EDGE),.0525,.057,"d2c6ae",false)
		contact.add(Transform3D.IDENTITY,mid,Vector2(RETURN,WALK),BED)
		contact.add(Transform3D.IDENTITY,mid,Vector2(RETURN-.032,WALK),TOP)
	var cells:Dictionary=_plan.paving_contact.cells
	for key in contact.cells:
		_saved[key]=cells.get(key)
		cells[key]=cells.get(key,[])+contact.cells[key]
	_node=MultiMeshInstance3D.new()
	_node.name="WalkReturns"
	_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_node.multimesh=batch
	_plan.add_child(_node)

static func _box(batch:MultiMesh,i:int,mid:Vector2,size:Vector2,top:float,height:float,tint:String,paving:=true) -> void:
	var frame:=Basis.IDENTITY.scaled(Vector3(size.x,height,size.y))
	batch.set_instance_transform(i,Transform3D(frame,Vector3(mid.x,top-height*.5,mid.y)))
	var color:=Color(tint).srgb_to_linear()
	if paving:color.a=232./255.
	batch.set_instance_color(i,color)

func clear() -> void:
	apply(false)
	_corners.clear()
	_plan=null
