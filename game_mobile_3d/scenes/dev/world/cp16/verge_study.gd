extends RefCounted
## The land survey has the same grass ID below and beyond a footway.
## Use the continuous mortar bed recorded by main_paving.walk so an
## opening in the actual walk never acquires a painted concrete lip.
const Contact = preload("res://scripts/paving_contact.gd")
const LIMIT := 24
const RADIUS := 6
const LINK_LIMIT := 8
const UNKNOWN := Vector2i(10000,10000)
var mode := 4
var _active := 0
var _cell := UNKNOWN
var _materials := []
var _mouths := PackedVector4Array()
var _open := PackedVector4Array()
var _sealed := PackedVector4Array()
var _world

func bind(w) -> void:
	clear()
	if not w.compact or w.mode!="World":return
	_world=w
	_materials=[w.valley.mat,w.valley.park]
	for i in 5:
		if "cp16-verge-%d"%i in w.args:mode=i

func set_enabled(on:bool) -> void:
	var next:=mode if on else 0
	if next==_active or not _world:return
	_active=next
	_cell=UNKNOWN
	if _active>=3 and _mouths.is_empty():_trace(_world.valley)
	if _active==4:_fit_walks(_world)
	frame(_world)
	for mat in _materials:mat.set_shader_parameter(&"cp16_verge",_active)

func frame(w) -> void:
	if _active==0:return
	# The town walks are all at the same datum. Intersect the centre ray
	# there to keep a free camera on the same set of walks as a held view.
	var point:Vector3=w.street.target
	var ray:Vector3=w.camera.global_basis.z
	if ray.y>.16:
		point=w.camera.global_position
		point-=ray*(point.y/ray.y)
	var key:=Vector2i((Vector2(point.x,point.z)/Contact.CELL).floor())
	if key==_cell:return
	_cell=key
	var center:=(Vector2(key)+Vector2(.5,.5))*Contact.CELL
	var contact=w.street.plan.paving_contact
	var slabs:=_nearby(contact.cells,center) if contact else PackedVector4Array()
	var count:=slabs.size()
	slabs.resize(LIMIT)
	var links:=PackedVector4Array()
	if _active>=3:
		for link in (_open if _active==4 else _mouths):
			var delta:=(Vector2(link.x,link.y)-center).abs()
			if maxf(delta.x,delta.y)<48.:links.append(link)
			if links.size()==LINK_LIMIT:break
	var n:=links.size()
	if n:links.resize(LINK_LIMIT)
	var pads:=PackedVector4Array()
	if _active==4:
		for pad in _sealed:
			var delta:=(Vector2(pad.x,pad.y)-center).abs()
			if maxf(delta.x,delta.y)<48.:pads.append(pad)
			if pads.size()==LINK_LIMIT:break
	var pad_count:=pads.size()
	if pad_count:pads.resize(LINK_LIMIT)
	for mat in _materials:
		mat.set_shader_parameter(&"cp16_verge_pad_count",pad_count)
		if pad_count:mat.set_shader_parameter(&"cp16_verge_pads",pads)
		mat.set_shader_parameter(&"cp16_verge_links",n)
		if n:mat.set_shader_parameter(&"cp16_verge_mouths",links)
		mat.set_shader_parameter(&"cp16_verge_count",count)
		if count:
			mat.set_shader_parameter(&"cp16_verge_walks",slabs)
			mat.set_shader_parameter(&"cp16_verge_center",center)

# Intersect the source centrelines with the actual metre grid. Keep the
# tangent pointing into asphalt and encode half-width in its length.
# A diagonal gravel lane can meet a single corner on both cardinal faces.
func _trace(v) -> void:
	var roads:Dictionary=v.layout.roads
	for item in roads.gravel+roads.trail+v.layout.fieldEntrances:
		var points:Array=item.get("points",item.get("coordinates",[]))
		var half_width:=float(item.get("width",2.8))*.5
		for j in range(1,points.size()):
			var a:=Vector2(points[j-1][0],points[j-1][1])+Vector2(v.offset)
			var b:=Vector2(points[j][0],points[j][1])+Vector2(v.offset)
			var count:=ceili(a.distance_to(b)*2.)
			var prev:=a
			var old:int=v.kind(a.x,a.y)
			for k in range(1,count+1):
				var p:=a.lerp(b,float(k)/count)
				var kind:int=v.kind(p.x,p.y)
				if old==12 and (kind==9 or kind==10):_mouth(v,p,prev,half_width)
				elif kind==12 and (old==9 or old==10):_mouth(v,prev,p,half_width)
				old=kind
				prev=p

func _mouth(v,dirt:Vector2,tar:Vector2,half_width:float) -> void:
	var inward:=dirt.direction_to(tar)*half_width
	for i in 4:
		var mid:=(dirt+tar)*.5
		if v.kind(mid.x,mid.y)==12:tar=mid
		else:dirt=mid
	var center:=(dirt+tar)*.5
	for other in _mouths:
		if center.distance_squared_to(Vector2(other.x,other.y))<1.44:return
	_mouths.append(Vector4(center.x,center.y,inward.x,inward.y))

# Keep _mouths in survey order. A later town walk can cover a mapped
# footpath completely, including the one-metre turf strip at the curb.
func _fit_walks(w) -> void:
	_open.clear()
	_sealed.clear()
	var contact=w.street.plan.paving_contact
	var cells:Dictionary=contact.cells if contact else {}
	for link in _mouths:
		var at:=Vector2(link.x,link.y)
		var tangent:=Vector2(link.z,link.w)
		var aim:=tangent.normalized()
		var grid:=(at-at.round()).abs()
		var across_x:=grid.x<grid.y if absf(grid.x-grid.y)>.025 else absf(aim.x)>absf(aim.y)
		var normal:=Vector2(signf(aim.x),0.) if across_x else Vector2(0.,signf(aim.y))
		var hit:=_walk_intersection(cells,at,aim)
		if hit!=Vector2.ZERO:
			# A track parallel to the slab runs under a corner return.
			# A transverse trail stops behind the outer edge of the walk.
			var corner:=absf(hit.dot(normal))>.86
			var length:=3. if corner else 1.3
			var mid:=at-normal*length*.5
			var ext:=normal.abs()*(length*.5+.05)+normal.orthogonal().abs()*(1.48 if corner else 6.)
			_sealed.append(Vector4(mid.x,mid.y,-ext.x if corner else ext.x,ext.y))
			continue
		# At a glancing approach the swept width is measured along the
		# asphalt edge. Projecting the full ruts sideways creates a spur.
		var incidence:=aim.dot(normal)
		if incidence<.50 and tangent.length()>1.5:
			var spread:=minf(3.8,tangent.length()/maxf(.1,incidence))
			tangent=normal*spread
		_open.append(Vector4(at.x,at.y,tangent.x,tangent.y))

static func _walk_intersection(cells:Dictionary,at:Vector2,aim:Vector2) -> Vector2:
	# Sample the incoming centreline at a fraction of the 1.65 m slab.
	# Each probe looks only in its indexed cell, including CP16 infills.
	for i in 24:
		var p:=at-aim*(.08+.28*i)
		var key:=Vector2i((p/Contact.CELL).floor())
		for slab:Array in cells.get(key,[]):
			var ext:Vector2=slab[3]
			if absf(slab[4]-.026)>.0001 or absf(ext.y-.825)>.001:continue
			var delta:Vector2=p-slab[0]
			if absf(delta.dot(slab[1]))<ext.x and absf(delta.dot(slab[2]))<ext.y:return slab[1]
	return Vector2.ZERO

func _nearby(cells:Dictionary,center:Vector2) -> PackedVector4Array:
	# Cross-references in 8 m cells can point at the same 100 m strip.
	# Keep the complete rectangle, including any infill from sidewalk.gd.
	var seen:={}
	for z in range(_cell.y-RADIUS,_cell.y+RADIUS+1):
		for x in range(_cell.x-RADIUS,_cell.x+RADIUS+1):
			for slab:Array in cells.get(Vector2i(x,z),[]):
				if absf(slab[4]-.026)>.0001:continue
				var half_size:Vector2=slab[3]
				if absf(half_size.y-.825)>.001:continue
				var mid:Vector2=slab[0]
				if seen.has(mid):continue
				var ext:Vector2=slab[1].abs()*half_size.x+slab[2].abs()*half_size.y
				var delta:=(center-mid).abs()-ext
				var distance:=maxf(delta.x,delta.y)
				if distance<47.:seen[mid]=[distance,Vector4(mid.x,mid.y,ext.x,ext.y)]
	var list:=seen.values()
	if list.size()>LIMIT:list.sort_custom(func(a,b):return a[0]<b[0])
	var result:=PackedVector4Array()
	for i in mini(LIMIT,list.size()):result.append(list[i][1])
	return result

func clear() -> void:
	set_enabled(false)
	_materials.clear()
	_mouths.clear()
	_open.clear()
	_sealed.clear()
	_world=null
