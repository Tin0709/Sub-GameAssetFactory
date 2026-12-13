extends Node3D
## Hybrid Field Set visuals. Pooled light, wisps and debris, independent of hit timing.
const Pulse := preload("res://materials/mechanic_lab_field_pulse.gdshader")
const LIMIT := 16
const LIFE := 0.78
const WISP_LIFE := 0.24
const WISP_GROUPS := 4
const GLINT_LIFE := 0.042

class Wisp:
	var origin: Vector3
	var angle: float
	var age := WISP_LIFE

class Fleck:
	var position: Vector3
	var velocity: Vector3
	var rotation: float
	var spin: float
	var age := LIFE
	var bounce := 0
	var floor_y: float

var _camera: Camera3D
var _presenter: Node
var _mesh_index: int
var _local_point: Vector3
var _ends := PackedVector3Array()
var _contacts := PackedByteArray()
var _origin: Vector3
var _first_frame := false
var _angle := 0.0
var _opacity := 1.0
var _smoke: MultiMeshInstance3D
var _wisps: Array[Wisp] = []
var _next_wisp := 0
var _material := ShaderMaterial.new()
var _pulse: MultiMeshInstance3D
var _debris: MultiMeshInstance3D
var _pool: Array[Fleck] = []
var _cursor := 0
var _age := 0.0
var _duration := 0.0
var _flash := Transform3D.IDENTITY
var _scale := 1.0
var _debris_mode := 0
var emitted := 0

func _batch(source: Mesh, count: int, custom: bool, colors := false) -> MultiMeshInstance3D:
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = MultiMesh.new()
	batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	batch.multimesh.use_custom_data = custom
	batch.multimesh.use_colors = colors
	batch.multimesh.mesh = source
	batch.multimesh.instance_count = count
	batch.multimesh.visible_instance_count = 0
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.hide()
	add_child(batch)
	return batch

func setup(camera: Camera3D, count: int, player: Node, mesh_index: int) -> void:
	_camera = camera
	_presenter = player.render_presenter
	_mesh_index = mesh_index
	process_priority = player.process_priority + 2
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_material.shader = Pulse
	var quad := QuadMesh.new()
	quad.material = _material
	_pulse = _batch(quad, count + 1, true)
	var mist := StandardMaterial3D.new()
	mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist.vertex_color_use_as_albedo = true
	mist.render_priority = -1
	var puff := BoxMesh.new()
	puff.material = mist
	_smoke = _batch(puff, WISP_GROUPS * 3, false, true)
	for i in WISP_GROUPS:
		_wisps.append(Wisp.new())
	var voxel := BoxMesh.new()
	voxel.size = Vector3(0.058, 0.13, 0.058)
	var brass := ShaderMaterial.new()
	brass.shader = preload("res://materials/mechanic_lab_field_fleck.gdshader")
	voxel.material = brass
	_debris = _batch(voxel, LIMIT, false)
	for i in LIMIT:
		_pool.append(Fleck.new())
	clear()

func configure(neon: bool, palette: int, opacity: float, duration: float, trail: float, debris: int) -> void:
	_material.set_shader_parameter("neon", neon)
	_material.set_shader_parameter("palette", palette)
	_material.set_shader_parameter("flash_opacity", opacity)
	_material.set_shader_parameter("trail_opacity", trail)
	_scale = duration
	_opacity = opacity
	_debris_mode = debris
	if debris == 2:
		_clear_debris()

func _clear_debris() -> void:
	for item in _pool:
		item.age = LIFE
	_debris.hide()
	_debris.multimesh.visible_instance_count = 0

func clear() -> void:
	_clear_debris()
	_ends.clear()
	_contacts.clear()
	for wisp in _wisps:
		wisp.age = WISP_LIFE
	_smoke.hide()
	_smoke.multimesh.visible_instance_count = 0
	set_process(false)
	_pulse.hide()
	_pulse.multimesh.visible_instance_count = 0
	set_physics_process(false)

func burst(mount: Transform3D, local_point: Vector3, ground: float, seed_index: int, size: float) -> void:
	_age = 0.0
	_local_point = local_point
	_ends.clear()
	_contacts.clear()
	_first_frame = true
	_duration = clampf(0.095 * _scale, 0.045, 0.18)
	var burst_angle := fposmod(seed_index * 2.39996, TAU)
	_angle = burst_angle
	var view := _camera.global_basis
	var zoom := clampf(_camera.size / 13.0, 1.0, 1.6)
	_flash = Transform3D(view.rotated(view.z, burst_angle).scaled(Vector3.ONE * size * zoom), mount * local_point)
	_pulse.multimesh.visible_instance_count = 1
	_pulse.show()
	_present_pulse(0.0)
	set_process(true)
	set_physics_process(true)
	if _debris_mode == 2:
		return
	var item := _pool[_cursor]
	_cursor = (_cursor + 1) % LIMIT
	emitted += 1
	item.position = mount.origin
	item.floor_y = ground + 0.04
	item.age = 0.0
	item.bounce = 0
	item.rotation = burst_angle
	item.spin = 18.0 + 6.0 * sin(burst_angle)
	var side := view.x.slide(Vector3.UP).normalized()
	var drift := side.cross(Vector3.UP)
	item.velocity = side * (2.5 + 0.5 * cos(burst_angle)) + drift * sin(burst_angle) + Vector3.UP * 2.8

func trail(end: Vector3, contact: bool) -> void:
	if _ends.size() < _pulse.multimesh.instance_count - 1:
		_ends.append(end)
		_contacts.append(int(contact))

func _draw_trail(end: Vector3, contact: bool) -> bool:
	var path := end - _origin
	var length := path.length()
	var index := _pulse.multimesh.visible_instance_count
	# Visual travel only. A tiny lead keeps the head distinct from the first flash.
	var flight := minf(0.15, 0.025 + length * 0.0055)
	var elapsed := _age + 0.011
	if elapsed >= flight or length < 0.15:
		var fade := maxf(0.0, elapsed - flight) / GLINT_LIFE
		if not contact or fade >= 1.0:
			return false
		var span := clampf(_camera.size * 0.06, 0.46, 0.92) * (1.0 + fade * 0.45)
		var basis_hit := _camera.global_basis.rotated(_camera.global_basis.z, _angle)
		_pulse.multimesh.set_instance_custom_data(index, Color(2.0, fade, 0))
		_pulse.multimesh.set_instance_transform(index, Transform3D(basis_hit.scaled(Vector3.ONE * span), end))
		_pulse.multimesh.visible_instance_count = index + 1
		return true
	var along := path / length
	var side := along.cross(_camera.global_basis.z)
	if side.is_zero_approx():
		return false
	side = side.normalized()
	var progress := elapsed / flight
	var width := clampf(_camera.size * 0.016, 0.14, 0.30)
	var tail := minf(length * minf(progress, 0.27), clampf(_camera.size * 0.078, 0.54, 0.96))
	var center := _origin + along * (length * progress - tail * 0.5)
	var axes := Basis(side * width, along * tail, side.cross(along))
	_pulse.multimesh.set_instance_custom_data(index, Color(1.0, progress, 0))
	_pulse.multimesh.set_instance_transform(index, Transform3D(axes, center))
	_pulse.multimesh.visible_instance_count = index + 1
	return true

func _present_pulse(phase: float) -> void:
	_material.set_shader_parameter("phase", phase)
	var frame := _flash
	frame.basis = frame.basis.scaled(Vector3.ONE * (0.78 + 0.45 * phase))
	_pulse.multimesh.set_instance_transform(0, frame)

func _process(delta: float) -> void:
	if _pulse.visible:
		_update_light(delta)
	_draw_wisps(delta)
	if not _pulse.visible and not _smoke.visible:
		set_process(false)

func _update_light(delta: float) -> void:
	# Only the flash follows the interpolated pose. Wisps and dashes stay in world space.
	if _presenter.display_meshes.size() > _mesh_index:
		_flash.origin = _presenter.display_meshes[_mesh_index] * _local_point
	if _first_frame:
		_first_frame = false
		_origin = _flash.origin
		_material.set_shader_parameter("density", 1.0 / sqrt(maxi(1, _ends.size())))
		if _opacity > 0.0:
			var wisp := _wisps[_next_wisp]
			_next_wisp = (_next_wisp + 1) % WISP_GROUPS
			wisp.origin = _origin
			wisp.age = 0.0
			wisp.angle = _angle
	else:
		_age += delta
	_present_pulse(minf(_age / _duration, 1.0))
	_pulse.multimesh.visible_instance_count = 1
	var active := _age < _duration
	for i in _ends.size():
		if _draw_trail(_ends[i], _contacts[i] != 0):
			active = true
	_pulse.visible = active
	if not active:
		_ends.clear()
		_contacts.clear()

func _draw_wisps(delta: float) -> void:
	var count := 0
	for wisp in _wisps:
		if wisp.age >= WISP_LIFE:
			continue
		wisp.age += delta
		var t := minf(wisp.age / WISP_LIFE, 1.0)
		var alpha := _opacity * 0.23 * smoothstep(0.0, 0.24, t) * (1.0 - smoothstep(0.28, 1.0, t))
		for i in 3:
			var angle := wisp.angle + i * 2.4
			var drift := Vector3(cos(angle), 1.1 + 0.58 * i, sin(angle))
			var center := wisp.origin + drift * (0.04 + t * 0.18)
			var size := (0.09 + 0.15 * t) * (1.0 - 0.12 * i)
			var axes := Basis(Vector3.UP, angle + 0.3 * t).scaled(Vector3.ONE * size)
			_smoke.multimesh.set_instance_transform(count, Transform3D(axes, center))
			_smoke.multimesh.set_instance_color(count, Color(0.71, 0.66, 0.59, alpha))
			count += 1
	_smoke.multimesh.visible_instance_count = count
	_smoke.visible = count > 0

func _physics_process(delta: float) -> void:
	var count := 0
	for item in _pool:
		if item.age >= LIFE:
			continue
		item.age += delta
		if item.age >= LIFE:
			continue
		if item.bounce < 2:
			_advance(item, delta)
		var fade := 1.0 - smoothstep(0.54, LIFE, item.age)
		var axes := Basis(Vector3(0.55, 0.0, 0.835).normalized(), item.rotation)
		_debris.multimesh.set_instance_transform(count, Transform3D(axes.scaled(Vector3.ONE * fade), item.position))
		count += 1
	_debris.multimesh.visible_instance_count = count
	_debris.visible = count > 0
	if count == 0:
		set_physics_process(false)

func _advance(item: Fleck, delta: float) -> void:
	item.velocity.y -= 23.0 * delta
	item.rotation += item.spin * delta
	var next := item.position + item.velocity * delta
	if _debris_mode == 1:
		var ray := PhysicsRayQueryParameters3D.create(item.position, next, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			next = hit.position + hit.normal * 0.035
			item.velocity = item.velocity.bounce(hit.normal) * 0.26
			item.bounce += 1
	elif next.y <= item.floor_y and item.velocity.y < 0.0:
		next.y = item.floor_y
		item.velocity = item.velocity.bounce(Vector3.UP) * 0.26
		item.bounce += 1
	item.position = next
	if item.bounce >= 2:
		item.rotation = PI * 0.5
