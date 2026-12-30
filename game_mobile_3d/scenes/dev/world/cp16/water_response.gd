extends RefCounted
## Optional CP16 water response on the existing terrain materials.
## No replacement shader, reflection viewport or changes to light ownership.
const PARAMETERS = [&"cp16_water", &"cp16_falls", &"cp16_current", &"cp16_stream_shade",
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

func set_enabled(on: bool) -> void:
	if on == (not _original.is_empty()):
		return
	if on:
		for mat in _materials:
			_original[mat] = {}
			for key in PARAMETERS:
				_original[mat][key] = mat.get_shader_parameter(key)
			mat.set_shader_parameter(&"cp16_water",true)
			mat.set_shader_parameter(&"cp16_falls",_world.compact and "--cp16-dryfall" not in _world.args)
			mat.set_shader_parameter(&"cp16_current",_world.compact and "--cp16-old-current" not in _world.args)
			mat.set_shader_parameter(&"cp16_stream_shade",_world.compact and "--cp16-reed44" not in _world.args)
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
	_materials.clear()
	_crossings.clear()
	_world = null
