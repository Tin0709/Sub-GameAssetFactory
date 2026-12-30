extends RefCounted
## Optional CP16 water response on the existing terrain materials.
## No replacement shader, reflection viewport or changes to light ownership.
const PARAMETERS = [&"cp16_water", &"cp16_falls", &"cp16_current", &"cp16_stream_shade", &"cp16_ripples",
		&"cp16_stream_count", &"cp16_mouth_bounds", &"cp16_mouths", &"cp16_riffles", &"cp16_sluices",
		&"cp16_span", &"cp16_axis", &"cp16_head", &"cp16_guide"]
# Endpoints and half extents of the two landings in cp14/landmarks.gd.
const LANDINGS = {Vector2(-289., 393.): Vector2(3.4, 1.305),
		Vector2(425., 282.): Vector2(2.8, 1.56)}
var _world
var _materials: Array[ShaderMaterial] = []
var _original := {}
var _crossings := []
var _last := Vector2.INF
var _nearest := -2
var _guide := Vector4.INF

# Compile equal-level joins once, independent of the camera and the
# active terrain pages. Raster order lets adjacent edges share one run.
const DIRECTIONS := [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
const RUN_LIMIT := 8
const DROP_LIMIT := 12
const WET_CHIP := 18
var _bars := {}
var _stones := {}
var _layer := -1
var _bank := false
var _bar_at := Vector2.INF
var _mouths := PackedVector4Array()
var _riffles := PackedVector4Array()
var _sluices := PackedVector4Array()
var _stream_count := Vector2i.ZERO
var _mouth_bounds := Vector4.ZERO

func _trace(v, rollers:bool, rapids:bool) -> void:
	var cells:PackedByteArray = v.land
	var water:PackedFloat32Array = v.water_height
	var size:Vector2i = v.span
	var origin:Vector2i = v.offset
	if water.size()!=size.x*size.y:return
	var offsets := [-3,3,-3*size.x,3*size.x]
	var runs := [{},{}]
	var falls := {}
	var headings := {}
	var at := cells.find(4)
	while at>=0:
		if at%3==0 and cells[at+1]>0 and cells[at+1]<128:
			var id := at/3
			var x := id%size.x
			var z := id/size.x
			var crest := cells[at+1]>=64
			for j in 4:
				var next:int = at+offsets[j]
				if next<0 or next>=cells.size() or (j==0 and x==0) or (j==1 and x==size.x-1):continue
				if cells[next]!=4:continue
				var side:Vector2i = DIRECTIONS[j]
				if not crest and cells[next+1]==0 and water[id]==water[next/3]:
					var edges:Dictionary = runs[j>>1]
					var axis := Vector2i(absi(side.y),absi(side.x))
					var end := Vector2i(x,z)+origin+side.max(Vector2i.ZERO)+axis
					edges[end]=edges.get(end-axis,end-axis)
					edges.erase(end-axis)
				elif crest and cells[next+1]>>6==2:
					var drop := water[id]-water[next/3]
					if not is_equal_approx(drop,.5) and not (rollers and is_equal_approx(drop,1.)) and not (rapids and is_equal_approx(drop,2.)):continue
					# Doubled coordinates identify edge midpoints exactly.
					var mid_edge := 2*(Vector2i(x,z)+origin)+Vector2i.ONE+side
					falls[mid_edge]=Vector2(water[id],drop)
					if rollers:
						var angle := (float(cells[at+1]&63)-1.)*(TAU/62.)-PI
						headings[mid_edge]=Vector2.from_angle(angle)
		at=cells.find(4,at+1)
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for edges:Dictionary in runs:
		for end:Vector2i in edges:
			var start:Vector2i=edges[end]
			var mid:=Vector2(start+end)*.5
			var half_span:=Vector2(end-start)*.5
			_mouths.append(Vector4(mid.x,mid.y,half_span.x,half_span.y))
			lo=lo.min(Vector2(start))
			hi=hi.max(Vector2(end))
	if not _mouths.is_empty():_mouth_bounds=Vector4(lo.x,lo.y,hi.x,hi.y)
	# Link only edges that share both levels. Average their flow vectors
	# to keep foam aligned with the stream around each corner.
	for seed:Vector2i in falls.keys():
		if not falls.has(seed):continue
		var level:Vector2=falls[seed]
		falls.erase(seed)
		var chain:Array[Vector2i]=[seed]
		var total:=Vector2.ZERO
		var heading:=Vector2.ZERO
		var i:=0
		while i<chain.size():
			var here:=chain[i]
			total+=Vector2(here)*.5
			if rollers:heading+=headings[here]
			i+=1
			for d:Vector2i in DIRECTIONS:
				for adj:Vector2i in [here+2*d,here+d+Vector2i(d.y,-d.x)]:
					if falls.get(adj)!=level:continue
					falls.erase(adj)
					chain.append(adj)
		var middle:=total/float(chain.size())
		var radius:=0.
		for q in chain:radius=maxf(radius,middle.distance_to(Vector2(q)*.5))
		_riffles.append(Vector4(middle.x,middle.y,(radius+2.)*(radius+2.),level.x))
		if rollers:
			heading=heading.normalized()
			var width:=0.
			if rapids and level.y>.75:
				width=_bar_sites(v,chain,middle,heading,level)
			_sluices.append(Vector4(heading.x,heading.y,level.y,width))
	# Leave a different survey on its original treatment if it cannot fit.
	_stream_count=Vector2i(_mouths.size() if _mouths.size()<=RUN_LIMIT else 0,
			_riffles.size() if _riffles.size()<=(DROP_LIMIT if rapids else RUN_LIMIT) else 0)
	if _stream_count.y==0:_bars.clear()
	_mouths.resize(RUN_LIMIT)
	_riffles.resize(DROP_LIMIT)
	if rollers:_sluices.resize(DROP_LIMIT)

# Grove's two chipped stones already carry the wet line and local stone
# grain. Their top and foot are +.403 and -.8494 in mesh coordinates.
# Seat one shard into the lip, the second into the bed just downstream.
func _chip(rows:Array,point:Vector2,turn:Basis,water:float,foot:float,rise:float,width:float,depth:float,tone:float) -> void:
	var scale_y:=(water+rise-foot)/1.2524
	var base:=water+rise-.403*scale_y
	var pose:=Transform3D(turn.scaled_local(Vector3(width,scale_y,depth)),Vector3(point.x,base,point.y))
	rows.append([pose,Color(water-base,.44,0.,0.),Color(tone,tone*1.02,tone*1.06)])

# Distances are measured across the current, so turning a corner does not
# restart the pattern. Keep a broad central chute between the two banks.
func _bar_sites(v,chain:Array[Vector2i],middle:Vector2,heading:Vector2,level:Vector2) -> float:
	var axis:=Vector2(-heading.y,heading.x)
	var width:=0.
	for q in chain:width=maxf(width,absf((Vector2(q)*.5-middle).dot(axis)))
	if width<6.:return 0.
	if "cp16-rapids-water" in _world.args or not v.flora.wet_stones:return width
	var broken_sill:=(_ripple_mode(_world.args)&32)!=0
	var rows:=[]
	for bank:float in [-1.,1.]:
		# Same two shoulders as the foam mask in cp16_cataract.
		for gap:float in [1.73+.41*bank,width*.68+.48*bank]:
			var wanted:=(width-gap)*bank
			var best:=.73
			var join:=Vector2.ZERO
			var down:=Vector2.ZERO
			var landing:=-1
			for q in chain:
				var at:=Vector2(q)*.5
				var error:=absf((at-middle).dot(axis)-wanted)
				if error>.72:continue
				var side:=Vector2.RIGHT if (q.x&1)==0 else Vector2.DOWN
				var a:int=v.index(at.x-side.x*.5,at.y-side.y*.5)
				var b:int=v.index(at.x+side.x*.5,at.y+side.y*.5)
				if not is_nan(v.deck[a]) or not is_nan(v.deck[b]):continue
				if v.water_height[a]<v.water_height[b]:
					side=-side
					b=a
				# Favour the outer face. Avoid a second foot where the
				# underlying channel already grew a large gravel cap.
				var cell:=Vector2i((at+side*.5).floor())
				var taken:bool=v.land[3*b+2]<=226 and (hash(cell)&255)<46
				var score:=error-.23*heading.dot(side)+(.42 if taken else 0.)
				if score>=best:continue
				best=score
				join=at
				down=side
				landing=b
			if landing<0:continue
			var bits:=hash(Vector2i(join*2.))
			var cut:=float(bits&255)/255.
			var turn:=Basis(Vector3.UP,atan2(down.x,down.y))
			var pool:=level.x-level.y
			if broken_sill:
				# Leave the fall visible behind the cap. These two fragments
				# rise from the plunge bed, not through the full water column.
				var floor_y:float=v.top[landing]-.05
				var lift:=.23+(.12+.18*cut)*level.y
				_chip(rows,join+down*.21,turn,pool,floor_y,lift,1.02,.83,.78+.13*cut)
				var shard:=join+down*.68+Vector2(down.y,-down.x)*(.21 if bits&256 else -.21)
				_chip(rows,shard,turn,pool,floor_y,.13+.16*(1.-cut),.55,.52,.83-.16*cut)
				continue
			# The upper fragment straddles the true vertical sheet. Its
			# toe ends under the plunge pool, with no floating underside.
			_chip(rows,join-down*.065,turn,level.x,pool-.14,.08+.17*cut,
					1.02,.76+.22*cut,.69+.16*cut)
			var toe:=join+down*.56+Vector2(down.y,-down.x)*(.16 if bits&256 else -.16)
			_chip(rows,toe,turn,pool,v.top[landing]-.05,.17+(.16+.16*level.y)*(1.-cut),
					.70,.75,.86-.19*cut)
	if not rows.is_empty():
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=v.flora.herbs[WET_CHIP]
		mm.use_custom_data=true
		mm.use_colors=true
		mm.instance_count=rows.size()
		for i in rows.size():
			mm.set_instance_transform(i,rows[i][0])
			mm.set_instance_custom_data(i,rows[i][1])
			mm.set_instance_color(i,rows[i][2])
		_bars[middle]=mm
	return width

# One local batch per nearby fall. Never edit the streamer's plant groups.
func _show_bars(target:Vector2,layer:int) -> void:
	_layer=layer
	for at:Vector2 in _bars:
		if layer!=0 or at.distance_squared_to(target)>60.*60.:
			if _stones.has(at):
				var old:MultiMeshInstance3D=_stones[at]
				if is_instance_valid(old):
					old.hide()
					old.queue_free()
				_stones.erase(at)
		elif not _stones.has(at):
			var node:=MultiMeshInstance3D.new()
			node.name="RiverSlate"
			node.multimesh=_bars[at]
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_world.valley.add_child(node)
			_stones[at]=node

func bind(w) -> void:
	clear()
	_world = w
	for mat in [w.valley.mat, w.valley.park]:
		if mat is ShaderMaterial and mat.shader and mat not in _materials:
			_materials.append(mat)
	if not w.compact:
		return
	for row in w.valley.survey.bridges:
		# Only narrow single-span timber crossings. Wider roads use
		# mitred joints and different columns in cp14/crossings.gd.
		if row[4] > 4.:
			continue
		var first := Vector2(row[0],row[1])
		var end := Vector2(row[2],row[3])
		var center := (first+end)*.5
		var run := first.distance_to(end)
		var axis := first.direction_to(end)
		var pitch := run / ceilf(run/7.)
		_crossings.append([Vector4(center.x,center.y,row[4]*.5,run*.5),
			Vector4(axis.x,axis.y,row[5]+.021,pitch),LANDINGS.get(end,Vector2.ZERO)])

# set_enabled is scoped to the CP16 water group in Ref and Mobile.
# Preserve the two previous visual trials and an explicit pre-trial control.
func _ripple_mode(args:PackedStringArray) -> int:
	if "cp16-rollers-off" in args:return 0
	var trial := 0
	if "cp16-ripples" in args or "cp16-ripples-falls" in args:trial |= 1
	if "cp16-ripples" in args or "cp16-ripples-shade" in args:trial |= 2
	if "cp16-rollers" in args:return 6
	if "cp16-rollers-falls" in args:return 4 | (trial & 2)
	if trial!=0:return trial
	# The earlier live bank probe does not supply baked edge distances.
	if "live_lips" in args or "old_stream" in args or "soil_flags" in args:return 2
	if "--cp16-dryfall" not in args and "no_lip" not in args:
		if "cp16-rapids-bend" in args:return 254
		if "cp16-rapids-normal" in args:return 126
		if "cp16-rapids-foam" in args:return 62
		if "cp16-rapids" in args or "cp16-rapids-water" in args:return 30
		if "cp16-classic-falls" not in args:return 254
	return 14

# The bank is environmental art. Keep its props in C and D even when
# water shading is disabled; B should only change the moving sheet.
func set_landscape(on:bool):
	if _bank==on:return
	_bank=on
	_bar_at=Vector2.INF
	if not on:
		if not _stones.is_empty():_show_bars(Vector2.ZERO,-1)
		return
	if _world.compact and _mouths.is_empty() and "--cp16-stream46" not in _world.args and "--cp16-old-current" not in _world.args:
		var bits:=_ripple_mode(_world.args)
		if (bits & 16)!=0:_trace(_world.valley,(bits & 4)!=0,true)
	frame(_world)

func set_enabled(on: bool) -> void:
	if on == (not _original.is_empty()):
		return
	if on:
		var stream:bool = _world.compact and "--cp16-stream46" not in _world.args and "--cp16-old-current" not in _world.args
		var ripples := _ripple_mode(_world.args) if stream else 0
		if stream and _mouths.is_empty():_trace(_world.valley,(ripples&4)!=0,(ripples&16)!=0)
		for mat in _materials:
			_original[mat] = {}
			for key in PARAMETERS:
				_original[mat][key] = mat.get_shader_parameter(key)
			mat.set_shader_parameter(&"cp16_water",true)
			mat.set_shader_parameter(&"cp16_falls",_world.compact and "--cp16-dryfall" not in _world.args)
			mat.set_shader_parameter(&"cp16_current",_world.compact and "--cp16-old-current" not in _world.args)
			mat.set_shader_parameter(&"cp16_stream_shade",_world.compact and "--cp16-reed44" not in _world.args)
			mat.set_shader_parameter(&"cp16_ripples",ripples)
			if stream:
				mat.set_shader_parameter(&"cp16_mouth_bounds",_mouth_bounds)
				mat.set_shader_parameter(&"cp16_mouths",_mouths)
				mat.set_shader_parameter(&"cp16_riffles",_riffles)
				if (ripples&4)!=0:mat.set_shader_parameter(&"cp16_sluices",_sluices)
			mat.set_shader_parameter(&"cp16_stream_count",_stream_count if stream else Vector2i.ZERO)
		frame(_world)
	else:
		for mat in _original:
			for key in PARAMETERS:
				mat.set_shader_parameter(key,_original[mat][key])
		_original.clear()
		_last = Vector2.INF
		_guide = Vector4.INF
		_nearest = -2

func frame(w) -> void:
	if _bank and not _bars.is_empty():
		var eye:=Vector2(w.street.target.x,w.street.target.z)
		if _bar_at.distance_squared_to(eye)>=4. or _layer!=w.valley.nature_layer:
			_bar_at=eye
			_show_bars(eye,w.valley.nature_layer)
	if _original.is_empty():
		return
	var lamp: OmniLight3D = w.street.trail_light
	var next := Vector4.ZERO
	if lamp.is_visible_in_tree() and lamp.light_energy>.001:
		var at := lamp.global_position
		# Let the reflected patch recede as the lamp fades, without
		# changing its real radius or its illumination on the deck.
		var radius := lamp.omni_range * smoothstep(0.,.21,lamp.light_energy)
		next = Vector4(at.x,at.y,at.z,radius)
	if next != _guide:
		_guide = next
		for mat in _materials:
			mat.set_shader_parameter(&"cp16_guide",next)
	var target: Vector2 = Vector2(w.street.target.x,w.street.target.z)
	if _last.distance_squared_to(target) < 4.:
		return
	_last = target
	var index := -1
	var closest := 80.*80.
	for i in _crossings.size():
		var span: Vector4 = _crossings[i][0]
		var distance := target.distance_squared_to(Vector2(span.x,span.y))
		if distance < closest:
			closest = distance
			index = i
	if index == _nearest:
		return
	_nearest = index
	for mat in _materials:
		mat.set_shader_parameter(&"cp16_span",_crossings[index][0] if index >= 0 else Vector4.ZERO)
		if index >= 0:
			mat.set_shader_parameter(&"cp16_axis",_crossings[index][1])
			mat.set_shader_parameter(&"cp16_head",_crossings[index][2])

func clear() -> void:
	set_landscape(false)
	set_enabled(false)
	_bars.clear()
	_mouths.clear()
	_riffles.clear()
	_sluices.clear()
	_stream_count=Vector2i.ZERO
	_mouth_bounds=Vector4.ZERO
	_materials.clear()
	_crossings.clear()
	_world = null
