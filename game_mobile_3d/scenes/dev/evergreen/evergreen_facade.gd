extends RefCounted
## A hall outside the player. Independent of floor contact, light, audio
## and door detection. Only active for a surveyed orthographic obstruction.
const Cover := preload("res://scenes/dev/evergreen/evergreen_facade.gdshader")
const Plan := preload("res://scenes/dev/evergreen/evergreen_roof.gd")
var lip := 0.
var offset := Vector2(-1,-1)
var nearby := AABB()
var _volumes: Array[AABB] = []
var _shell := AABB()
var _mass := AABB()
var _surface: MeshInstance3D
var _caps: MeshInstance3D
var _open := false
var _material: ShaderMaterial
var _linger := 0.
var _blend := 0.
var _previous := Vector3.INF
var weight := 0.


func overhead(bounds: AABB, open_lane := true) -> void:
	_open = open_lane
	_shell = bounds
	_mass = bounds
	nearby = bounds.grow(32.)
	_volumes.append(bounds)


func add_cover_faces(view: Node3D, mesh: ArrayMesh, material: ShaderMaterial) -> void:
	_caps = MeshInstance3D.new()
	_caps.mesh = mesh
	_caps.material_override = material
	_caps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_caps.hide()
	view.add_child(_caps)


func setup(view: Node3D, hall: Resource, bounds: AABB, atlas: Texture2D, tile: Vector4) -> void:
	_shell = hall.interior.merge(hall.cover)
	offset = Vector2(hall._offset)
	_mass = bounds
	nearby = _shell.grow(32.)
	_volumes.append(bounds)
	match hall.profile:
		Plan.Profile.HOUSE:
			_volumes.append(AABB(Vector3(_shell.position.x, _mass.end.y - 3., _shell.position.z),
					Vector3(_shell.size.x, 3., _mass.end.z - _shell.position.z)))
			_volumes.append(AABB(Vector3(_shell.position.x, _mass.end.y, _mass.end.z - 11.),
					Vector3(_shell.size.x, 6., 13.)))
		Plan.Profile.GABLE:
			# The ridge is higher than the eaves. Step the sight volumes
			# inwards with the two-block rise pattern in the source.
			var depth := _shell.size.z - 3.
			for course in range(0, int(_shell.size.y) - 6):
				var inset := float(course * 2)
				if depth <= inset * 2.:
					break
				_volumes.append(AABB(_shell.position + Vector3(0,6 + course,inset),
						Vector3(_shell.size.x, 1., depth - inset * 2.)))
		Plan.Profile.FREIGHT:
			_volumes.append(AABB(_shell.position + Vector3.UP * 14.,
					Vector3(_shell.size.x, 2., _shell.size.z - 3.)))
			# Four raised ventilation banks on the landward roof edge.
			for k in 4:
				_volumes.append(AABB(_shell.position + Vector3(7 + 23*k,16,6), Vector3(8,3,7)))
	_surface = MeshInstance3D.new()
	# An actor standing just behind the masonry projects beyond the
	# ground outline. A low, closed rim seals that strip as well.
	var plane := BoxMesh.new()
	plane.size = Vector3(bounds.size.x, 1.08, bounds.size.z)
	_surface.mesh = plane
	_surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_surface.position = bounds.get_center()
	_surface.position.y = bounds.position.y + .54
	_surface.extra_cull_margin = 7.
	_material = ShaderMaterial.new()
	_material.shader = Cover
	_material.set_shader_parameter("atlas", atlas)
	_material.set_shader_parameter("extent", Vector2(plane.size.x, plane.size.z))
	_material.set_shader_parameter("tile", tile)
	_surface.material_override = _material
	_surface.hide()
	view.add_child(_surface)


func _hit(origin: Vector3, toward: Vector3) -> bool:
	for volume in _volumes:
		if volume.intersects_ray(origin, toward) != null:
			return true
	return false


func _blocks(feet: Vector3, basis: Basis) -> bool:
	var toward := basis.z
	var face := feet + Vector3.UP * 1.6
	var chest := feet + Vector3.UP * .9
	if _mass.has_point(chest) or feet.y >= _mass.end.y:
		return false
	# Centred rays decide. A grazing corner needs both a shoulder and a
	# lower-body sample to avoid hiding the building on a near miss.
	if _hit(face, toward) or _hit(chest, toward):
		return true
	var shoulder := basis.x * .29
	return _hit(feet + Vector3.UP * .42, toward) and (
			_hit(chest + shoulder, toward) or
			_hit(chest - shoulder, toward))


func _coverage(amount: float) -> float:
	return amount


func update(feet: Vector3, camera: Camera3D, active: bool, delta: float, velocity: Vector3) -> void:
	active = active and camera.projection == Camera3D.PROJECTION_ORTHOGONAL and (
			nearby.has_point(feet)) and not _mass.has_point(feet + Vector3.UP * .9)
	if not active or feet.distance_squared_to(_previous) > 9.:
		_linger = 0.
		_blend = 0.
	_previous = feet
	var lead := Vector3(velocity.x, 0., velocity.z).limit_length(8.) * .18
	var under := _open and feet.y < _mass.position.y and _mass.has_point(
			Vector3(feet.x, _mass.position.y + .01, feet.z))
	if active and (under or _blocks(feet, camera.global_basis) or (
			lead.length_squared() > .001 and _blocks(feet + lead, camera.global_basis))):
		_linger = .15
	else:
		_linger = maxf(0., _linger - delta)
	var hit := _linger > 0.
	_blend = move_toward(_blend, 1. if hit else 0., delta / (.16 if hit else .3))
	var amount := _coverage(smoothstep(0., 1., _blend))
	if amount == weight:
		return
	weight = amount
	if _caps:
		_caps.visible = weight > 0.
		_caps.set_instance_shader_parameter("cut_coverage", weight)
	if _surface:
		_surface.visible = weight > 0.
		_material.set_shader_parameter("coverage", weight)
