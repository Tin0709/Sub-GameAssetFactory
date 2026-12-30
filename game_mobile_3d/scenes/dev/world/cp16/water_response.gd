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
var _mouths := PackedVector4Array()
var _riffles := PackedVector4Array()
var _sluices := PackedVector4Array()
var _stream_count := Vector2i.ZERO
var _mouth_bounds := Vector4.ZERO

func _trace(v, rollers:bool) -> void:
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
					if not is_equal_approx(drop,.5) and not (rollers and is_equal_approx(drop,1.)):continue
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
			_sluices.append(Vector4(heading.x,heading.y,level.y,0.))
	# Leave a different survey on its original treatment if it cannot fit.
	_stream_count=Vector2i(_mouths.size() if _mouths.size()<=RUN_LIMIT else 0,
			_riffles.size() if _riffles.size()<=RUN_LIMIT else 0)
	_mouths.resize(RUN_LIMIT)
	_riffles.resize(RUN_LIMIT)
	if rollers:_sluices.resize(RUN_LIMIT)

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
	return 14

func set_enabled(on: bool) -> void:
	if on == (not _original.is_empty()):
		return
	if on:
		var stream:bool = _world.compact and "--cp16-stream46" not in _world.args and "--cp16-old-current" not in _world.args
		var ripples := _ripple_mode(_world.args) if stream else 0
		if stream and _mouths.is_empty():_trace(_world.valley,(ripples&4)!=0)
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
	set_enabled(false)
	_mouths.clear()
	_riffles.clear()
	_sluices.clear()
	_stream_count=Vector2i.ZERO
	_mouth_bounds=Vector4.ZERO
	_materials.clear()
	_crossings.clear()
	_world = null
