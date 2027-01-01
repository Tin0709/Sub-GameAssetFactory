extends RefCounted
## West Pond, the narrow shingle on the west side of the footbridge.
## Keep the submerged reed stamps, the path and the survey entirely intact.
const PAGES := [Vector2i(-350,350), Vector2i(-300,350)]
const STRIP := Rect2(-315,350,24,20)
const RUSH := 3
const COBBLE := 12
const GRIT := 15
# x, z, colony radius. Shorter offshoots follow the lip where the mud
# meets the lake. The gap by the broken ledge is the fishing approach.
const COLONIES := [
	Vector3(-313.75,354.6,1.), Vector3(-310.85,357.7,1.83),
	Vector3(-309.5,358.35,1.15), Vector3(-306.5,357.75,.94),
	Vector3(-306.,360.5,.86), Vector3(-304.3,361.05,1.54),
	Vector3(-302.05,361.75,1.04), Vector3(-299.25,362.25,1.24),
	Vector3(-298.68,364.74,.78), Vector3(-296.4,365.65,1.54),
	Vector3(-295.05,365.82,1.38), Vector3(-293.2,363.5,.91),
	Vector3(-293.7,368.36,.82)]
const GRAVEL := [
	Vector2(-311.9,356.4),Vector2(-307.68,357.3),Vector2(-304.4,361.85),
	Vector2(-302.,362.25),Vector2(-298.97,362.6),Vector2(-299.2,364.86),
	Vector2(-296.25,365.5),Vector2(-293.4,363.5),Vector2(-294.38,368.1)]
var _terrain
var _pages := {}
var _rushes: MultiMeshInstance3D
var _enabled := false
var _banks

func bind(w):
	if not w.compact or w.mode!="World" or is_instance_valid(_rushes):return
	if w.valley.flora.herbs.size()<=GRIT or not w.valley.flora.herbs[RUSH]:return
	_terrain=w.valley
	if "--cp16-old-bank" not in w.args:
		_banks=preload("riparian.gd").new()
		_banks.bind(_terrain,w.args)
	# Separate only this band of sedge so that it can cast directional
	# shadows without enabling them on two full 50 m tiles of ground cover.
	_rushes=MultiMeshInstance3D.new()
	_rushes.name="WestPondSedge"
	_rushes.multimesh=_batch(_terrain.flora.herbs[RUSH],_sedge())
	_rushes.visibility_range_end=92.
	_rushes.hide()
	_terrain.flora.add_child(_rushes)

func set_enabled(on:bool):
	if _enabled==on or not is_instance_valid(_rushes):return
	_enabled=on
	_rushes.visible=on and _terrain.nature_layer==0
	if on:
		_refresh()
		return
	if _banks:_banks.clear()
	for page in _pages.values():
		for row in page:
			if is_instance_valid(row[0]) and row[0].multimesh==row[2]:
				row[0].multimesh=row[1]
	_pages.clear()

func frame(w):
	if not _enabled:return
	_refresh()
	var show:bool=_terrain.nature_layer==0
	if _rushes.visible!=show:_rushes.visible=show
	var clock:float=w.lighting.minutes/60.
	var shade:=clock>=5.8 and clock<19.25
	var mode:=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _rushes.cast_shadow!=mode:_rushes.cast_shadow=mode
	if _banks:_banks.frame(mode,PAGES)

func clear():
	set_enabled(false)
	_banks=null
	if is_instance_valid(_rushes):_rushes.queue_free()
	_rushes=null
	_terrain=null

func _refresh():
	# A streamed tile owns the source batches. Swap only once the sowing
	# queue has finished, and discard stale references as the tile retires.
	for key in PAGES:
		if _pages.has(key):
			if is_instance_valid(_pages[key][0][0]):continue
			_pages.erase(key)
		if _terrain.near.has(key) and not _terrain.pending.has(key):_install(key)

func _install(key:Vector2i):
	var page:=[]
	var viewer=_terrain.flora.viewer
	var props:Dictionary={}
	if viewer and viewer.planting_review and viewer.planting_review.pages.has(key):
		props=viewer.planting_review.pages[key].props
	for node in _terrain.near[key].get_children():
		if not node is MultiMeshInstance3D or not node.multimesh:continue
		var source:MultiMesh=node.multimesh
		var kind:int=_terrain.flora.herbs.find(source.mesh)
		if kind not in [RUSH,COBBLE,GRIT]:continue
		var rows:Array=props.get(kind,[])
		var keep:=[]
		# The art review normally retains the CPU transforms. A tile already
		# resident at first activation can predate that registration.
		for i in source.instance_count:
			var tr:Transform3D=rows[i] if rows.size()==source.instance_count else source.get_instance_transform(i)
			if not _bank(Vector2(tr.origin.x,tr.origin.z)):keep.append([tr,Color.WHITE])
		if kind!=RUSH:_stones(keep,kind,key)
		var replacement:=_batch(source.mesh,keep)
		page.append([node,source,replacement])
		node.multimesh=replacement
	if not page.is_empty():_pages[key]=page

func _batch(mesh:Mesh,rows:Array)->MultiMesh:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.use_colors=true
	mm.instance_count=rows.size()
	for i in rows.size():
		mm.set_instance_transform(i,rows[i][0])
		mm.set_instance_color(i,rows[i][1])
	return mm

func _bank(p:Vector2)->bool:
	return STRIP.has_point(p) and _terrain.kind(p.x,p.y)==3 and is_nan(_terrain.deck[_terrain.index(p.x,p.y)])

func _place(out:Array,p:Vector2,size:Vector3,tint:Color,turn:int):
	var foot:=Vector3(p.x,_terrain.ground(p.x,p.y),p.y)
	var pose:=Basis(Vector3.UP,(turn%4)*PI*.5).scaled_local(size)
	out.append([Transform3D(pose,foot),tint])

func _sedge()->Array:
	var out:=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=7306
	for bed:Vector3 in COLONIES:
		var pivot:=Vector2(bed.x,bed.y)
		var wet:bool=_terrain.kind(pivot.x-1.,pivot.y+1.)==4
		var count:=roundi(bed.z*bed.z*3.14)
		var angle:=rng.randf_range(0.,TAU)
		var cap:=rng.randf_range(.84,1.19)
		var tilt:=rng.randf_range(-.12,.74)
		for i in count:
			var fraction:=float(i)/count
			var arc:=Vector2.from_angle(angle+2.4*i)*sqrt(fraction)*bed.z*Vector2(.86,.47)
			var p:=(pivot+arc.rotated(tilt)).snapped(Vector2.ONE*.125)
			if not _bank(p):continue
			var width:=(1.45 if wet else 1.31)*(1.-.33*fraction)*rng.randf_range(.85,1.12)
			var height:=(.97-.45*fraction)*cap*rng.randf_range(.77,1.12)
			var tint:=Color(.38,.76,1.17) if wet else Color(.58,.83,.76)
			_place(out,p,Vector3(width,height,width),tint,rng.randi())
	return out

func _stones(out:Array,kind:int,key:Vector2i):
	# Pack muted flakes beside the larger cobble. One deterministic
	# sequence per size keeps each fan whole across the tile seam.
	var rng:=RandomNumberGenerator.new()
	rng.seed=7303+kind
	var tile:=Rect2(Vector2(key),Vector2(50,50))
	var coarse:=kind==COBBLE
	for center:Vector2 in GRAVEL:
		var angle:=rng.randf_range(0.,TAU)
		var count:=rng.randi_range(1,2) if coarse else rng.randi_range(2,4)
		for i in count:
			var reach:=i*.43 if coarse else rng.randf_range(.35,.65)
			var p:=center+Vector2.from_angle(angle+.97*i)*reach
			var width:=rng.randf_range(.96,1.29) if coarse and i==0 else rng.randf_range(.65,1.03)
			var turn:=rng.randi()
			if not tile.has_point(p) or not _bank(p):continue
			var tint:=Color(.69,.57,.55) if coarse else Color(.54,.49,.42)
			_place(out,p,Vector3(width,width*.64,width*.82),tint,turn)
