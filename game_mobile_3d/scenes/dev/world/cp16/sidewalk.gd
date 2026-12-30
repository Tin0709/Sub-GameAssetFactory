extends RefCounted
## Join trimmed town walks on level ground beside the surveyed streets.
## Keep the street batches untouched. The review owns the small infill mesh
## and the corresponding temporary foot-contact entries.
const Paving=preload("../main_paving.gd")
const Contact=preload("res://scripts/paving_contact.gd")
const MillRoad=preload("../cp14/mill_road.gd")
const WALK:=1.65
const EDGE:=.18
const RETURN:=1.
const BED:=.026
const TOP:=.038
const PATH_BED:=.022
const PATH_TOP:=.034
var _plan
var _corners:Array[Vector3]=[]
var _returns:Array[Vector4]=[]
var _noses:Array[Vector3]=[]
var _links:Array[Array]=[]
var _node:MultiMeshInstance3D
var _saved:={}

func bind(w) -> void:
	clear()
	if not w.compact or w.mode!="World" or "--cp16-open-corners" in w.args:return
	var p=w.street.plan
	if not p.has_meta("walk_first") or not p.get("paving_contact"):return
	_plan=p
	var fill:bool="cp16-no-curb-fill" not in w.args
	var links:bool=fill and "cp16-no-walk-links" not in w.args
	var route_ends:bool=links and "cp16-no-path-return" not in w.args
	# The index repeats a slab across cells. Read the centre cell only.
	# Both axes use main_paving.walk, with the long axis in local X.
	var horizontal:Array[Rect2]=[]
	var vertical:Array[Rect2]=[]
	var approaches:Array[Rect2]=[]
	var cells:Dictionary=p.paving_contact.cells
	for key in cells:
		for slab:Array in cells[key]:
			var path:bool=route_ends and absf(slab[4]-PATH_BED)<.0001
			if not path and absf(slab[4]-BED)>.0001:continue
			var half_size:Vector2=slab[3]
			if not path and (absf(half_size.y-WALK*.5)>.001 or half_size.x<1.):continue
			var mid:Vector2=slab[0]
			if key!=Vector2i((mid/Contact.CELL).floor()):continue
			var span:Vector2=slab[1].abs()*half_size.x+slab[2].abs()*half_size.y
			var rect:=Rect2(mid-span,span*2.)
			if path:
				# Public walks have a 34 mm surface and a continuous 22 mm
				# bed. Garden paths, private drives and raised pads differ.
				var width:=minf(rect.size.x,rect.size.y)
				if width>=1.5 and width<=2.4 and maxf(rect.size.x,rect.size.y)>=4.:
					if maxf(absf(slab[1].x),absf(slab[1].y))>.99999:approaches.append(rect)
				continue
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
			elif fill and (_old_trail(p.terrain,center,side,bank) or (links and _shoulder_corner(p.terrain,center,side,bank))):
				# Retain the original corner list and its slab colour order.
				# A through path can be buried under the two town walks.
				var box:=Rect2(center-Vector2(RETURN,WALK)*.5,Vector2(RETURN,WALK))
				if bank>0.:box.position.y-=EDGE
				box.size.y+=EDGE
				if _uncovered(cells,box.grow(-.001)):
					_returns.append(Vector4(center.x,center.y,side,bank))
				else:_landing_nose(cells,box,bank)
	if links:
		_outer_walks(p.terrain,cells,vertical)
		if "cp16-no-alley-ends" not in w.args:
			_alley_ends(p.terrain,cells,horizontal,false)
			_alley_ends(p.terrain,cells,vertical,true)
		for approach in approaches:
			_path_returns(cells,approach,horizontal,vertical)

# A public path can stop short of a transverse walk, or run parallel
# to it along a parking bay. Prefer a straight extension. For a turn,
# start at the side of the final square, leaving the original bed intact.
func _path_returns(cells:Dictionary,path:Rect2,horizontal:Array[Rect2],vertical:Array[Rect2]) -> void:
	var axis:=Vector2.DOWN if path.size.y>path.size.x else Vector2.RIGHT
	var across:=axis.orthogonal().abs()
	var width:=across.dot(path.size)
	for side:float in [-1.,1.]:
		var run:=axis*side
		var tip:=path.get_center()+run*(axis.dot(path.size)*.5)
		var probe:=Rect2(tip-across*(width*.5),across*width+run*.18).abs()
		if not _uncovered(cells,probe.grow(-.002)):continue
		for direction:Vector2 in [run,across,-across]:
			var start:=tip+(direction-run)*(width*.5)
			var beds:Array[Rect2]=vertical if direction.x!=0. else horizontal
			if _path_extension(cells,start,direction,width,beds):break

func _path_extension(cells:Dictionary,start:Vector2,dir:Vector2,width:float,beds:Array[Rect2]) -> bool:
	var cross_axis:=dir.orthogonal().abs()
	for bed in beds:
		var delta:=bed.get_center()-start
		var gap:=dir.dot(delta)-WALK*.5
		if gap<.4 or gap>4.:continue
		if absf(cross_axis.dot(delta))+width*.5>cross_axis.dot(bed.size)*.5-.03:continue
		var area:=Rect2(start-cross_axis*(width*.5),dir*gap+cross_axis*width).abs()
		if not _path_clear(cells,area.grow(-.002)):continue
		_pave(area.get_center(),gap,dir.y!=0.,width,PATH_BED,PATH_TOP)
		return true
	return false

func _path_clear(cells:Dictionary,area:Rect2) -> bool:
	if not _uncovered(cells,area):return false
	for piece in _links:
		var size:Vector2=piece[1]
		if area.intersects(Rect2(piece[0]-size*.5,size)):return false
	var v=_plan.terrain
	for z in range(floori(area.position.y),ceili(area.end.y)):
		for x in range(floori(area.position.x),ceili(area.end.x)):
			var i:int=v.index(x,z)
			if not is_zero_approx(v.top[i]) or not is_nan(v.deck[i]):return false
			if v.land[3*i]==13:continue
			# Only cross meadow cells reserved by the original builder.
			# block_planting keeps these free of grass and flower cards.
			if v.land[3*i]!=0:return false
			var key:=Vector2i(floori(x*.02),floori(z*.02))*50
			var slot:int=x-key.x+50*(z-key.y)
			if slot not in v.flora.street_feet.get(key,[]):return false
	# Keep a shoulder either side of the crossing at signposts and planters.
	var margin:=area.grow(.3)
	var clear_box:=AABB(Vector3(margin.position.x,-.02,margin.position.y),Vector3(margin.size.x,2.22,margin.size.y))
	for body in _plan.solid.get_children():
		if not body is CollisionShape3D or not body.shape is BoxShape3D:continue
		var dims:Vector3=body.shape.size
		if clear_box.intersects(body.transform*AABB(-dims*.5,dims)):return false
	return true

# The street builder reserves room for a perpendicular walk at each
# crossing. A four-metre service lane has no such walk. Require a pair
# of cut ends on the same bed line and verify the mouth on the land grid.
func _alley_ends(v,cells:Dictionary,beds:Array[Rect2],along_z:bool) -> void:
	var run:=Vector2.DOWN if along_z else Vector2.RIGHT
	var normal:=Vector2.RIGHT if along_z else Vector2.DOWN
	for first in beds:
		for last in beds:
			if absf(normal.dot(first.position-last.position))>.002:continue
			var cut:=run.dot(last.position-first.end)*.5
			# Allow one full paving unit or less on each bank.
			if cut<3.01 or cut>4.002:continue
			var mid:=run*(run.dot(first.end)+cut)+normal*normal.dot(first.get_center())
			for side:float in [-1.,1.]:
				var outward:=normal*side
				var edge:=mid-outward*(EDGE+WALK*.5)
				if edge.distance_squared_to(edge.round())>.000004:continue
				edge=edge.round()
				if not _level_alley(v,edge,run,outward):continue
				var area:=Rect2(edge-run*cut,run*(cut*2.)+outward*(WALK+EDGE)).abs()
				if not _uncovered(cells,area.grow(-.002)):continue
				# Continue the existing mortar and curb, then set a lower
				# header on the last 18 cm. Nothing projects over asphalt.
				var length:=cut-2.-EDGE
				for end:float in [-1.,1.]:
					var tile:=mid+run*end*(cut-length*.5)
					_pave(tile,length,along_z)
					var curb:=tile-outward*((EDGE+WALK)*.5)
					_links.append([curb,run*length+normal*EDGE,.0525,"d2c6ae",false])
					var header:=edge+run*end*(2.+EDGE*.5)+outward*((EDGE+WALK)*.5)
					_links.append([header,run*EDGE+normal*(WALK+EDGE),.03,"c2b49f",false])

static func _level_alley(v,edge:Vector2,run:Vector2,outward:Vector2) -> bool:
	# The through street can have a metre-wide shoulder before the curb.
	# Check both rows below the new slabs, excluding drives and decks.
	for side:float in [-1.,1.]:
		var corner:=edge+run*(2.5*side)
		var near:=corner-outward*.5
		var far:=corner-outward*1.5
		if v.kind(near.x,near.y)!=12 and v.kind(far.x,far.y)!=12:return false
		for j in 4:
			var expected:=12 if j<2 else 13
			for depth:float in [.5,1.5]:
				var at:=edge+run*((j+.5)*side)+outward*depth
				var i:int=v.index(at.x,at.y)
				if v.land[3*i]!=expected or not is_zero_approx(v.top[i]) or not is_nan(v.deck[i]):return false
	return true

static func _shoulder_corner(v,center:Vector2,side:float,bank:float) -> bool:
	# Outside the green survey the one-cell road shoulder is also the
	# material of parking lots. Require asphalt on both inner faces
	# and a grass cell in the elbow, under the adjoining walk.
	if v.kind(center.x+side,center.y)!=12 or v.kind(center.x,center.y-bank*1.6)!=12:return false
	if v.kind(center.x-side,center.y+bank*.6)!=13:return false
	for z in [center.y-.7,center.y+.7]:
		var i:int=v.index(center.x,z)
		if v.land[3*i]!=11 or not is_zero_approx(v.top[i]) or not is_nan(v.deck[i]):return false
	return true

func _outer_walks(v,cells:Dictionary,vertical:Array[Rect2]) -> void:
	# The original CP15 plan has no audited landing list. Never graft
	# present-day crossings onto historical street geometry.
	var road_source:Script=MillRoad
	var junctions:Array=road_source.get_script_constant_map().get("MILL_JUNCTIONS",[])
	# CP14 clips both banks at the edge of the town. Match the original
	# cut to actual mortar ends before interpreting the road topology.
	var roads:Array=v.layout.roads.asphalt
	var offset:=Vector2(v.offset)
	for street in roads:
		var line:Array=street.points
		if line.size()!=2 or line[0][0]!=line[1][0]:continue
		var x:float=line[0][0]+offset.x
		var lo:float=minf(line[0][1],line[1][1])+offset.y
		var hi:float=maxf(line[0][1],line[1][1])+offset.y
		for side:float in [-1.,1.]:
			var edge:=x+side*roundf(street.width*.5)
			var mid:=edge+side*(EDGE+WALK*.5)
			var ends:Array[float]=[]
			for bed in vertical:
				if absf(bed.get_center().x-mid)<.002:
					ends.append(bed.position.y)
					ends.append(bed.end.y)
			if ends.is_empty():continue
			for arm in roads:
				var points:Array=arm.points
				if points.size()!=2 or points[0][1]!=points[1][1]:continue
				var z:float=points[0][1]+offset.y
				if z<lo or z>hi:continue
				var a:float=points[0][0]+offset.x
				var b:float=points[1][0]+offset.x
				if x<minf(a,b) or x>maxf(a,b):continue
				var radius:=roundf(arm.width*.5)
				var trim:=radius+WALK+EDGE+.01
				var north:=false
				var south:=false
				for tip in ends:
					if absf(tip-(z-trim))<.002:north=true
					if absf(tip-(z+trim))<.002:south=true
				if not north and not south:continue
				if arm==roads[0] and x in junctions:
					if north:_landing(v,cells,x,edge,side,z-radius,-1.)
					if south:_landing(v,cells,x,edge,side,z+radius,1.)
				elif (a-x)*side<=0. and (b-x)*side<=0.:
					if north and south:
						_connect(v,cells,edge,side,z-trim,z+trim)
					elif (z==lo and south) or (z==hi and north):
						# At a square turn the asphalt loses its last corner
						# cell. Stop there, leaving the trail entrance open.
						var bank:=1. if south else -1.
						var end:=z-bank*(radius-1.)
						if v.kind(edge-side*.5,end-bank*.5)==11:
							_connect(v,cells,edge,side,end,z+bank*trim,true)

func _connect(v,cells:Dictionary,edge:float,side:float,a:float,b:float,shoulder:=false) -> void:
	var area:=Rect2(Vector2(edge,a),Vector2(side*(EDGE+WALK),b-a)).abs()
	if not _uncovered(cells,area.grow(-.002)):return
	for z in range(floori(area.position.y),ceili(area.end.y)):
		if v.kind(edge-side*.5,z+.5)!=12:return
		for d in [.5,1.5]:
			var i:int=v.index(edge+side*d,z+.5)
			if not is_zero_approx(v.top[i]) or not is_nan(v.deck[i]):return
			if v.land[3*i]!=13 and not (shoulder and d==.5 and v.land[3*i]==11):return
	var mid:=Vector2(edge+side*(EDGE+WALK*.5),(a+b)*.5)
	_pave(mid,area.size.y,true)
	_links.append([Vector2(edge+side*EDGE*.5,mid.y),Vector2(EDGE,area.size.y),.0525,"d2c6ae",false])

func _landing(v,cells:Dictionary,x:float,edge:float,side:float,road:float,bank:float) -> void:
	# Match the actual Mill Road stripes (centre 5.62, width 2.26).
	# Allow a small lip beyond the paint and drop the curb at the zebra.
	var far:=x+side*(5.62+1.13+.15)
	var area:=Rect2(Vector2(edge,road),Vector2(far-edge,bank*(EDGE+WALK))).abs()
	if not _uncovered(cells,area.grow(-.002)):return
	for u in range(floori(area.position.x),ceili(area.end.x)):
		if v.kind(u+.5,road-bank*.5)!=12:return
		for d in [.5,1.5]:
			var i:int=v.index(u+.5,road+bank*d)
			if v.land[3*i]!=13 or not is_zero_approx(v.top[i]) or not is_nan(v.deck[i]):return
	var start:=edge+side*EDGE
	var drop:=x+side*(5.62-1.13)
	var front:=road+bank*EDGE*.5
	var mid:=Vector2((start+far)*.5,road+bank*(EDGE+WALK*.5))
	_pave(mid,absf(far-start),false)
	_links.append([Vector2(edge+side*EDGE*.5,area.get_center().y),Vector2(EDGE,EDGE+WALK),.0525,"d2c6ae",false])
	_links.append([Vector2((start+drop)*.5,front),Vector2(absf(start-drop),EDGE),.0525,"d2c6ae",false])
	_links.append([Vector2((drop+far)*.5,front),Vector2(absf(drop-far),EDGE),.03,"c2b49f",false])

func _pave(mid:Vector2,length:float,vertical:bool,width:=WALK,bed:=BED,top:=TOP) -> void:
	# Same bed, colour sequence and expansion joints as main_paving.walk.
	var axis:=Vector2.DOWN if vertical else Vector2.RIGHT
	var across:=Vector2.RIGHT if vertical else Vector2.DOWN
	_links.append([mid,axis*length+across*width,bed,"817a6d",vertical])
	var count:=ceili(length/2.12)
	var step:=length/count
	for i in count:
		var tile:=mid+axis*((i+.5)*step-length*.5)
		_links.append([tile,axis*(step-.032)+across*width,top,Paving.CONCRETE[i%Paving.CONCRETE.size()],vertical])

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
	return _uncovered(cells,area)

static func _old_trail(terrain,center:Vector2,side:float,bank:float) -> bool:
	# Both metres of the return and its continuation under the long
	# walk must be untracked footpath. Exclude gravel wheel lanes,
	# concrete driveways, graded shoulders and the asphalt itself.
	for z in [center.y-.7,center.y+.7]:
		for x in [center.x,center.x-side*RETURN]:
			var i:int=terrain.index(x,z)
			if terrain.land[3*i]!=9 or terrain.land[3*i+1]!=0:return false
			if not is_zero_approx(terrain.top[i]) or not is_nan(terrain.deck[i]):return false
	return terrain.kind(center.x+side*2.,center.y)==12 and terrain.kind(center.x,center.y-bank*1.6)==12

func _landing_nose(cells:Dictionary,area:Rect2,bank:float) -> void:
	# Mill Corner owns the tactile landing. Close only a measured slit
	# between its front face and the road, never tile over the pad.
	var key:=Vector2i((area.get_center()/Contact.CELL).floor())
	for slab:Array in cells.get(key,[]):
		if absf(slab[4]-.045)>.0001:continue
		var ext:Vector2=slab[3]
		if absf(ext.x-.85)>.001 or absf(ext.y-.915)>.001:continue
		var mid:Vector2=slab[0]
		if absf(mid.x-area.get_center().x)+RETURN*.5>ext.x:continue
		var edge:=area.position.y if bank>0. else area.end.y
		var gap:=(mid.y-bank*ext.y-edge)*bank
		if gap<.01 or gap>.03:continue
		var size:=Vector2(RETURN,gap)
		var at:=Vector2(area.get_center().x,edge+bank*gap*.5)
		if _uncovered(cells,Rect2(at-size*.5,size).grow(-.001)):
			_noses.append(Vector3(at.x,gap,at.y))
		return

static func _uncovered(cells:Dictionary,area:Rect2) -> bool:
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
	var total:=3*_corners.size()+4*_returns.size()+_noses.size()+_links.size()
	if _node or total==0 or not is_instance_valid(_plan):return
	var mesh:=BoxMesh.new()
	mesh.material=_plan.clay
	var batch:=MultiMesh.new()
	batch.mesh=mesh
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.instance_count=total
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
	var slot:=3*_corners.size()
	for corner in _returns:
		# Stop the slab short of the perpendicular road. Two separate
		# cast edges meet at the turn without overlapping one another.
		var center:=Vector2(corner.x,corner.y)
		var tile:=center-Vector2(corner.z*EDGE*.5,0.)
		var side:=center+Vector2(corner.z*(RETURN-EDGE)*.5,0.)
		var front:=center-Vector2(0.,corner.w*(WALK+EDGE)*.5)
		var bed:=Vector2(RETURN-EDGE,WALK)
		var top:=bed-Vector2(.032,0.)
		_box(batch,slot,tile,bed,BED,.2,"817a6d")
		_box(batch,slot+1,tile,top,TOP,.2,Paving.CONCRETE[1])
		_box(batch,slot+2,side,Vector2(EDGE,WALK),.0525,.057,"d2c6ae",false)
		_box(batch,slot+3,front,Vector2(RETURN,EDGE),.0525,.057,"d2c6ae",false)
		contact.add(Transform3D.IDENTITY,tile,bed,BED)
		contact.add(Transform3D.IDENTITY,tile,top,TOP)
		contact.add(Transform3D.IDENTITY,side,Vector2(EDGE,WALK),.0525)
		contact.add(Transform3D.IDENTITY,front,Vector2(RETURN,EDGE),.0525)
		slot+=4
	for nose in _noses:
		var mid:=Vector2(nose.x,nose.z)
		var size:=Vector2(RETURN,nose.y)
		_box(batch,slot,mid,size,.043,.045,"c2b49f",false)
		contact.add(Transform3D.IDENTITY,mid,size,.043)
		slot+=1
	for piece in _links:
		var mid:Vector2=piece[0]
		var size:Vector2=piece[1]
		var top:float=piece[2]
		var paving:=top==BED or top==TOP or top==PATH_BED or top==PATH_TOP
		_box(batch,slot,mid,size,top,.2 if paving else .057,piece[3],paving)
		# Verge tracing expects the long axis of a bed in local X.
		if piece[4]:
			var frame:=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(mid.x,0.,mid.y))
			contact.add(frame,Vector2.ZERO,Vector2(size.y,size.x),top)
		else:contact.add(Transform3D.IDENTITY,mid,size,top)
		slot+=1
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
	_returns.clear()
	_noses.clear()
	_links.clear()
	_plan=null
