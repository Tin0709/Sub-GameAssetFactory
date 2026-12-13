extends Node3D
## Two pooled draws for Field Set visuals. No collision bodies or gameplay RNG.
const Pulse := preload("res://materials/mechanic_lab_field_pulse.gdshader")
const LIMIT := 16
const LIFE := 0.78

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

func _batch(source: Mesh, count: int, custom: bool) -> MultiMeshInstance3D:
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = MultiMesh.new()
	batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	batch.multimesh.use_custom_data = custom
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
	for i in count + 1:
		_pulse.multimesh.set_instance_custom_data(i, Color(0.0 if i == 0 else 1.0, 0, 0))
	var voxel := BoxMesh.new()
	voxel.size = Vector3(0.058, 0.13, 0.058)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("edaa47")
	brass.metallic = 0.42
	brass.roughness = 0.36
	brass.emission_enabled = true
	brass.emission = Color("ffaf36")
	brass.emission_energy_multiplier = 0.72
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
	set_process(false)
	_pulse.hide()
	_pulse.multimesh.visible_instance_count = 0
	set_physics_process(false)

func burst(mount: Transform3D, local_point: Vector3, ground: float, seed_index: int, size: float) -> void:
	_age = 0.0
	_local_point = local_point
	_ends.clear()
	_duration = clampf(0.095 * _scale, 0.045, 0.18)
	var burst_angle := fposmod(seed_index * 2.39996, TAU)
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

func trail(end: Vector3) -> void:
	if _ends.size() < _pulse.multimesh.instance_count - 1:
		_ends.append(end)

func _draw_trail(end: Vector3) -> void:
	var path := end - _flash.origin
	var length := path.length()
	var index := _pulse.multimesh.visible_instance_count
	if length < 0.001:
		return
	var along := path / length
	var side := along.cross(_camera.global_basis.z)
	if side.is_zero_approx():
		return
	side = side.normalized()
	var width := clampf(_camera.size * 0.014, 0.10, 0.26)
	var axes := Basis(side * width, path, side.cross(along))
	_pulse.multimesh.set_instance_transform(index, Transform3D(axes, _flash.origin + path * 0.5))
	_pulse.multimesh.visible_instance_count = index + 1

func _present_pulse(phase: float) -> void:
	_material.set_shader_parameter("phase", phase)
	var frame := _flash
	frame.basis = frame.basis.scaled(Vector3.ONE * (0.78 + 0.45 * phase))
	_pulse.multimesh.set_instance_transform(0, frame)

func _process(_delta: float) -> void:
	# Match the pose drawn by the interpolated character while the contact stays fixed.
	if _presenter.display_meshes.size() > _mesh_index:
		_flash.origin = _presenter.display_meshes[_mesh_index] * _local_point
	_present_pulse(_age / _duration)
	_pulse.multimesh.visible_instance_count = 1
	_material.set_shader_parameter("density", 1.0 / sqrt(maxi(1, _ends.size())))
	for end in _ends:
		_draw_trail(end)

func _physics_process(delta: float) -> void:
	if _pulse.visible:
		_age += delta
		if _age >= _duration:
			_pulse.hide()
			set_process(false)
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
	if count == 0 and not _pulse.visible:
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
