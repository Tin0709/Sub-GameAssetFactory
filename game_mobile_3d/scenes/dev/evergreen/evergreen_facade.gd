extends RefCounted
## A hall outside the player. Independent of floor contact, light, audio
## and door detection. Only active for a surveyed orthographic obstruction.
const Cover := preload("res://scenes/dev/evergreen/evergreen_facade.gdshader")
var _materials: Array[ShaderMaterial]
var _shell := AABB()
var _mass := AABB()
var _eaves := AABB()
var _front := AABB()
var _surface: MeshInstance3D
var _material: ShaderMaterial
var _linger := 0.
var _blend := 0.
var _previous := Vector3.INF
var weight := 0.


func setup(view: Node3D, halls: Array, bounds: AABB, materials: Array[ShaderMaterial], path: String) -> void:
	if not bounds.has_volume() or not FileAccess.file_exists(path):
		return
	var offset := Vector2.ZERO
	for hall in halls:
		var envelope: AABB = hall.interior.merge(hall.cover)
		if envelope.encloses(bounds):
			_shell = envelope
			offset = Vector2(hall._offset)
			_mass = bounds
			break
	if not _mass.has_volume():
		return
	# The rear cornice projects two blocks past the ground wall.
	# Test the actual elevated bands, never expand the ground seal.
	_eaves = AABB(Vector3(_shell.position.x, _mass.end.y - 3., _shell.position.z),
			Vector3(_shell.size.x, 3., _mass.end.z - _shell.position.z))
	_front = AABB(Vector3(_shell.position.x, _mass.end.y, _mass.end.z - 11.),
			Vector3(_shell.size.x, 6., 13.))
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return
	var tile := Vector4.ZERO
	while not file.eof_reached():
		var row := file.get_line().split(" ", false)
		if row.size() == 5 and row[4] == "minecraft:block/stone":
			tile = Vector4(float(row[0]), float(row[1]), float(row[2]), float(row[3]))
			break
	if tile.z <= 0. or tile.w <= 0.:
		return
	_materials = materials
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
	_material.set_shader_parameter("atlas", materials[0].get_shader_parameter("atlas"))
	_material.set_shader_parameter("extent", Vector2(plane.size.x, plane.size.z))
	_material.set_shader_parameter("tile", tile)
	_surface.material_override = _material
	_surface.hide()
	view.add_child(_surface)
	for mat in materials:
		mat.set_shader_parameter("hall_tile", offset)
		mat.set_shader_parameter("hall_lower", _shell.position)
		mat.set_shader_parameter("hall_upper", _shell.end)


func _hit(origin: Vector3, toward: Vector3) -> bool:
	return _mass.intersects_ray(origin, toward) != null or (
			_eaves.intersects_ray(origin, toward) != null or _front.intersects_ray(origin, toward) != null)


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


func update(feet: Vector3, camera: Camera3D, active: bool, delta: float, velocity: Vector3) -> void:
	if not _surface:
		return
	active = active and camera.projection == Camera3D.PROJECTION_ORTHOGONAL and (
			_mass.grow(32.).has_point(feet)) and not _mass.has_point(feet + Vector3.UP * .9)
	if not active or feet.distance_squared_to(_previous) > 9.:
		_linger = 0.
		_blend = 0.
	_previous = feet
	var lead := Vector3(velocity.x, 0., velocity.z).limit_length(8.) * .18
	if active and (_blocks(feet, camera.global_basis) or (
			lead.length_squared() > .001 and _blocks(feet + lead, camera.global_basis))):
		_linger = .15
	else:
		_linger = maxf(0., _linger - delta)
	var hit := _linger > 0.
	_blend = move_toward(_blend, 1. if hit else 0., delta / (.16 if hit else .3))
	var amount := smoothstep(0., 1., _blend)
	if amount == weight:
		return
	weight = amount
	_surface.visible = weight > 0.
	_material.set_shader_parameter("coverage", weight)
	for mat in _materials:
		mat.set_shader_parameter("hall_fade", weight)
