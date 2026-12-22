extends Node3D
## Hybrid Field Set visuals. Pooled light, wisps and debris, independent of hit timing.
const Pulse := preload("res://materials/mechanic_lab_field_pulse.gdshader")
const Brass := preload("res://materials/mechanic_lab_field_fleck.gdshader")
const Polaris := preload("res://scripts/mechanic_lab_cross_pollinator.gd")
const TRAIL_WIDTH := Polaris.TRAIL_WIDTH * 0.70
const TRAIL_LENGTH := Polaris.BOLT_SPEED * Polaris.TRAIL_FADE_END_AGE * 0.24
# A full Slate magazine can be airborne during the 7 m drop.
# Keep the render batch bounded independently of the audio voice pool.
const LIMIT := 20
const LIFE := 0.78
const FADE_START := 0.54
# Cap the extension even if a trajectory leaves the collision map.
const EXTRA_FLIGHT := 0.95
const CASING_GRAVITY := 23.0
const WISP_LIFE := 0.24
const GROUPS := 4
const FLASH_FADE_END := 0.86
const GLINT_LIFE := 0.042
const STONE_FANS := 2
const FAN_RAYS := 4
const FAN_LIFE := 0.088

class PulseGroup:
	var origin: Vector3
	var angle: float
	var age := WISP_LIFE
	var ends := PackedVector3Array()
	var paths := PackedVector3Array()
	var cover := Plane()
	var point_blank := 0
	var contacts := PackedByteArray()
	var stone_normals := PackedVector3Array()
	var fans := 0
	var stone_generation := -1
	var hit_actor := false
	var shown_contacts := 0
	var glint_gain := PackedFloat32Array()

signal casing_landed(point: Vector3, on_fixture: bool, hull: bool, generation: int)
signal stone_struck(point: Vector3, generation: int)

class Fleck:
	var generation := -1
	var hull := false
	var previous_position: Vector3
	var previous_rotation: float
	var position: Vector3
	var velocity: Vector3
	var rotation: float
	var spin: float
	var age := LIFE
	var flight_left := 0.0
	var bounce := 0
	var floor_y: float
	var launch_plane := Plane()

var _camera: Camera3D
var _presenter: Node
var _mesh_index: int
var _local_point: Vector3
var _opacity := 1.0
var _smoke: MultiMeshInstance3D
var _groups: Array[PulseGroup] = []
var _light_active := false
var _pending_contact := false
var _current := 0
var _capacity: int
var _material := ShaderMaterial.new()
var _pulse: MultiMeshInstance3D
var _ribbons: MultiMeshInstance3D
var _ribbon_material := ShaderMaterial.new()
var _ribbon_width := TRAIL_WIDTH
var _display_width := TRAIL_WIDTH
var _show_ribbons := true
var _debris: MultiMeshInstance3D
var _pool: Array[Fleck] = []
var _cursor := 0
var _launch: Fleck
var _duration := 0.0
var _flash := Transform3D.IDENTITY
var _scale := 1.0
var _debris_mode := 0
var _arena_bounds: Array[AABB] = []
var _debris_active := false
var _collision_ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 1)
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

static func _ribbon_mesh() -> ArrayMesh:
	# Bake the crossbow's width and opacity curve once. The small bright leading
	# section travels with the ribbon, even when its tail is clipped at close range.
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var ages := [0.0, 0.0, 0.0, Polaris.TRAIL_ALPHA_BLEND_START, Polaris.TRAIL_ALPHA_BLEND_END, Polaris.TRAIL_ALPHA_END]
	for i in ages.size():
		var age: float = ages[i]
		var y := 0.5 if i == 0 else 0.40 - 0.90 * age / Polaris.TRAIL_ALPHA_END
		var half_width := 0.5 * (1.0 - 0.5 * age)
		for edge in [0.0, 1.0]:
			# Sample the bright center of the ribbon on the short, square-ended tip.
			var across := lerpf(0.36, 0.64, edge) if i < 2 else float(edge)
			vertices.append(Vector3(lerpf(-half_width, half_width, edge), y, 0.0))
			uvs.append(Vector2(across, 0.0))
			colors.append(Color(1.0, 1.0, 1.0, Polaris._trail_opacity(age)))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	return mesh

static func smoke_material() -> StandardMaterial3D:
	var mist := StandardMaterial3D.new()
	mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist.vertex_color_use_as_albedo = true
	mist.render_priority = -1
	return mist

func setup(camera: Camera3D, count: int, player: Node, mesh_index: int, mist: StandardMaterial3D = null) -> void:
	_camera = camera
	_presenter = player.render_presenter
	_mesh_index = mesh_index
	process_priority = player.process_priority + 2
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_material.shader = Pulse
	_material.set_shader_parameter("flash_fade_end", FLASH_FADE_END)
	var quad := QuadMesh.new()
	quad.material = _material
	_capacity = count
	_pulse = _batch(quad, GROUPS * (count + STONE_FANS * FAN_RAYS) + 1, true)
	_ribbon_material.shader = Polaris.TRAIL_SHADER
	# Grass batches and the pooled trails have unrelated sorting origins.
	# Composite after foliage while retaining the normal depth test for solid cover.
	_ribbon_material.render_priority = 1
	_ribbons = _batch(_ribbon_mesh(), GROUPS * count, false)
	_ribbons.material_override = _ribbon_material
	var puff := BoxMesh.new()
	puff.material = mist if mist != null else smoke_material()
	_smoke = _batch(puff, GROUPS * 3, false, true)
	for i in GROUPS:
		_groups.append(PulseGroup.new())
	var voxel := BoxMesh.new()
	voxel.size = Vector3(0.058, 0.13, 0.058)
	var brass := ShaderMaterial.new()
	brass.shader = Brass
	voxel.material = brass
	_debris = _batch(voxel, LIMIT, false)
	for i in LIMIT:
		_pool.append(Fleck.new())
	clear()

func configure(neon: bool, palette: int, opacity: float, duration: float, trail: float, debris: int) -> void:
	_material.set_shader_parameter("neon", neon)
	_material.set_shader_parameter("palette", palette)
	_material.set_shader_parameter("flash_opacity", opacity)
	_ribbon_material.set_shader_parameter("neon", neon)
	_ribbon_material.set_shader_parameter("opacity_scale", trail)
	_ribbon_width = TRAIL_WIDTH * (Polaris.NEON_TRAIL_SCALE if neon else 1.0)
	_show_ribbons = trail > 0.0
	_scale = duration
	_opacity = opacity
	_debris_mode = debris
	if debris == 2:
		_clear_debris()

func _clear_debris() -> void:
	_launch = null
	_debris_active = false
	set_physics_process(false)
	for item in _pool:
		item.age = LIFE
	_debris.hide()
	_debris.multimesh.visible_instance_count = 0

func clear() -> void:
	_clear_debris()
	for group in _groups:
		group.age = WISP_LIFE
		group.ends.clear()
		group.contacts.clear()
	_smoke.hide()
	_smoke.multimesh.visible_instance_count = 0
	set_process(false)
	_light_active = false
	_pulse.hide()
	_pulse.multimesh.visible_instance_count = 0
	_ribbons.hide()
	_ribbons.multimesh.visible_instance_count = 0
	set_physics_process(false)

static func _clear_cover(point: Vector3, plane: Plane) -> Vector3:
	if plane.normal == Vector3.ZERO:
		return point
	return point + plane.normal * maxf(0.0, 0.085 - plane.distance_to(point))

func burst(mount: Transform3D, local_point: Vector3, ground: float, seed_index: int, size: float,
		generation := -1, hull := false, stone_audio := false, cover := Plane()) -> void:
	_launch = null
	_local_point = local_point
	_current = (_current + 1) % GROUPS
	var group := _groups[_current]
	group.ends.clear()
	group.paths.clear()
	group.cover = cover
	group.point_blank = 0
	group.contacts.clear()
	group.stone_normals.clear()
	group.fans = 0
	group.stone_generation = generation if stone_audio else -1
	group.hit_actor = false
	group.shown_contacts = 0
	group.glint_gain.clear()
	group.age = -1.0 # Wait for the first interpolated display pose.
	_duration = clampf(0.095 * _scale, 0.045, 0.18)
	var burst_angle := fposmod(seed_index * 2.39996, TAU)
	group.angle = burst_angle
	var view := _camera.global_basis
	var zoom := clampf(_camera.size / 13.0, 1.0, 1.6)
	_flash = Transform3D(view.rotated(view.z, burst_angle).scaled(Vector3.ONE * size * zoom), mount * local_point)
	_flash.origin = _clear_cover(_flash.origin, cover)
	group.origin = _flash.origin
	_pulse.multimesh.visible_instance_count = 1
	_light_active = true
	_pulse.visible = _opacity > 0.0
	_present_pulse(0.0)
	set_process(true)
	set_physics_process(true)
	if _debris_mode == 2:
		return
	var item := _pool[_cursor]
	_launch = item
	_debris_active = true
	_cursor = (_cursor + 1) % LIMIT
	emitted += 1
	item.position = _clear_cover(mount.origin, cover)
	item.launch_plane = cover
	item.floor_y = ground + 0.04
	item.age = 0.0
	item.flight_left = EXTRA_FLIGHT
	item.bounce = 0
	item.generation = generation
	item.hull = hull
	item.rotation = burst_angle
	item.previous_position = item.position
	item.previous_rotation = item.rotation
	item.spin = 18.0 + 6.0 * sin(burst_angle)
	var side := view.x.slide(Vector3.UP).normalized()
	var drift := side.cross(Vector3.UP)
	item.velocity = side * (2.5 + 0.5 * cos(burst_angle)) + drift * sin(burst_angle) + Vector3.UP * 2.8

func trail(end: Vector3, contact: bool, stone_normal := Vector3.ZERO, path := Vector3.ZERO) -> void:
	var group := _groups[_current]
	if group.ends.size() < _capacity:
		group.ends.append(end)
		group.paths.append(path)
		group.contacts.append(int(contact))
		group.glint_gain.append(1.0)
		if contact and group.fans < STONE_FANS and stone_normal.is_normalized():
			group.stone_normals.append(stone_normal)
			group.fans += 1
		else:
			group.stone_normals.append(Vector3.ZERO)

func _stone_fan(point: Vector3, normal: Vector3, angle: float, age: float) -> void:
	var t := age / FAN_LIFE
	var view := _camera.global_basis
	var tangent := normal.cross(Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT).normalized()
	var across := normal.cross(tangent)
	var zoom := clampf(_camera.size / 10.0, 1.0, 1.6)
	var batch := _pulse.multimesh
	for ray in FAN_RAYS:
		var spin := angle + ray * 2.4
		var direction := normal * (0.55 + 0.12 * ray) + tangent * cos(spin) + across * sin(spin)
		var travel := direction * zoom * (0.34 + 0.065 * ray)
		var tip := point + normal * 0.035 + travel * (0.24 + t * (1.25 - 0.49 * t))
		var axis := travel * minf(0.24 + t * 1.1, 0.15 + 0.31 * (1.0 - t))
		var width := axis.cross(view.z)
		if width.length_squared() < 0.000001:
			continue
		width = width.normalized() * (0.064 * zoom)
		var slot := batch.visible_instance_count
		batch.set_instance_custom_data(slot, Color(3.0, t, 0.0))
		batch.set_instance_transform(slot, Transform3D(Basis(width, axis, width.cross(axis)), tip - axis * 0.5))
		batch.visible_instance_count = slot + 1

func confirm_actor_hit() -> void:
	_groups[_current].hit_actor = true

func _flight_time(group: PulseGroup, distance: float) -> float:
	# Damage is immediate. Keep the whole shell together within one 30 Hz frame.
	if group.hit_actor:
		return 0.011 + minf(0.032, distance * 0.0014)
	return 0.011 if distance < 0.15 else minf(0.15, 0.025 + distance * 0.0055)

# Orthographic overlap at arrival. Ignore misses and distant pellets in the same shell.
func _glint_gain(group: PulseGroup, pellet: int, flight: float) -> float:
	if group.ends.size() == 1:
		return 1.0
	var normal := _camera.global_basis.z
	var radius := clampf(_camera.size * 0.06, 0.46, 0.92) * 0.5
	var density := 1.0
	for j in group.ends.size():
		if j == pellet or group.contacts[j] == 0:
			continue
		var offset := group.ends[j] - group.ends[pellet]
		var separation := offset.slide(normal).length_squared() / (radius * radius)
		if separation >= 1.0:
			continue
		var distance := 0.0 if group.point_blank & (1 << j) else group.origin.distance_to(group.ends[j])
		var gap := absf(_flight_time(group, distance) - flight)
		density += (1.0 - smoothstep(0.0, 1.0, separation)) * (1.0 - smoothstep(0.002, GLINT_LIFE, gap))
	return 1.0 / sqrt(density)

func _draw_trail(group: PulseGroup, end: Vector3, contact: bool, stone_normal: Vector3, pellet: int) -> void:
	var path := end - group.origin
	var length := 0.0 if group.point_blank & (1 << pellet) else path.length()
	var index := _pulse.multimesh.visible_instance_count
	# Visual travel only. A tiny lead keeps the head distinct from the first flash.
	var flight := _flight_time(group, length)
	var elapsed := group.age + 0.011
	if elapsed >= flight or length < 0.15:
		if not contact:
			return
		var age := group.age if length < 0.15 else elapsed - flight
		# Sample the peak once even if a slow display frame skipped the glint.
		# Subsequent frames stay on the shot clock. Never replay stale impacts.
		var bit := 1 << pellet
		if (group.shown_contacts & bit) == 0:
			group.shown_contacts |= bit
			group.glint_gain[pellet] = _glint_gain(group, pellet, flight)
			if age < FAN_LIFE:
				age = minf(age, 0.008)
				# Follow the first visible chip, never the earlier hitscan. Actor
				# confirmation takes priority across the entire pellet group.
				if stone_normal != Vector3.ZERO and not group.hit_actor and group.stone_generation >= 0:
					var generation := group.stone_generation
					group.stone_generation = -1
					stone_struck.emit(end, generation)
		if stone_normal != Vector3.ZERO and age < FAN_LIFE:
			_stone_fan(end, stone_normal, group.angle + pellet * 2.39996, age)
			index = _pulse.multimesh.visible_instance_count
		var fade := age / GLINT_LIFE
		if fade >= 1.0:
			return
		var span := clampf(_camera.size * 0.06, 0.46, 0.92) * (1.0 + fade * 0.45)
		var basis_hit := _camera.global_basis.rotated(_camera.global_basis.z, group.angle)
		_pulse.multimesh.set_instance_custom_data(index, Color(2.0, fade, group.glint_gain[pellet]))
		_pulse.multimesh.set_instance_transform(index, Transform3D(basis_hit.scaled(Vector3.ONE * span), end))
		_pulse.multimesh.visible_instance_count = index + 1
		# Let the last short segment catch the impact even at 30 FPS.
		if group.hit_actor and length > 0.45 and age < 0.026:
			_draw_segment(group, path / length, length, 1.0, 0.57 * (1.0 - age / 0.03))
		return
	_draw_segment(group, path / length, length, elapsed / flight, 1.0, contact)

func _draw_segment(group: PulseGroup, along: Vector3, length: float, progress: float, scale_tail: float, pending := false) -> void:
	var side := along.cross(_camera.global_basis.z)
	if side.is_zero_approx():
		_pending_contact = _pending_contact or pending
		return
	side = side.normalized()
	var tail := minf(length * minf(progress * 0.72, 0.46), TRAIL_LENGTH) * scale_tail
	var center := group.origin + along * (length * progress - tail * 0.5)
	var width := _display_width * (0.65 if group.ends.size() > 1 else 1.0)
	var axes := Basis(side * width, along * tail, side.cross(along))
	var slot := _ribbons.multimesh.visible_instance_count
	_ribbons.multimesh.set_instance_transform(slot, Transform3D(axes, center))
	_ribbons.multimesh.visible_instance_count = slot + 1

func _present_pulse(phase: float) -> void:
	_material.set_shader_parameter("phase", phase)
	var frame := _flash
	frame.basis = frame.basis.scaled(Vector3.ONE * (0.78 + 0.45 * phase))
	_pulse.multimesh.set_instance_transform(0, frame)

func _process(delta: float) -> void:
	for group in _groups:
		if group.age < 0.0:
			group.age = 0.0
		elif group.age < WISP_LIFE:
			group.age += delta
	if _light_active:
		_update_light()
	if _smoke.visible or _groups[_current].age < WISP_LIFE:
		_draw_wisps()
	if _debris_active:
		_present_debris(Engine.get_physics_interpolation_fraction())
	elif not _light_active and not _smoke.visible and _groups[_current].age >= WISP_LIFE:
		set_process(false)

# Rebase only the newly ejected casing. Keep its velocity and interpolation
# history, then let the world simulation own it even if the player turns.
func _align_launch(center: Vector3) -> void:
	var item := _launch
	_launch = null
	if item == null or item.bounce != 0 or item.age > 0.05:
		return
	var offset := center - item.previous_position.lerp(item.position, Engine.get_physics_interpolation_fraction())
	var next := item.position + offset
	if offset.length_squared() > 0.36 or minf(center.y, next.y) <= item.floor_y:
		return
	if not _arena_bounds.is_empty() and (_crosses_fixture(item.position, next) or _crosses_fixture(item.previous_position + offset, next)):
		return
	item.previous_position += offset
	item.position = next

func _update_light() -> void:
	var latest := _groups[_current]
	# Only the flash follows the interpolated pose. Wisps and dashes stay in world space.
	if _presenter.display_meshes.size() > _mesh_index:
		var displayed: Transform3D = _presenter.display_meshes[_mesh_index]
		_flash.origin = _clear_cover(displayed * _local_point, latest.cover)
		if _launch != null:
			_align_launch(_clear_cover(displayed.origin, latest.cover))
	if latest.age == 0.0:
		latest.origin = _flash.origin
		# Decide once per pellet. Never send a ribbon backwards through a
		# close target, even if the recoil pose changes on the next frame.
		for i in latest.ends.size():
			var ray := latest.paths[i]
			if latest.contacts[i] and ray != Vector3.ZERO and (latest.ends[i] - latest.origin).dot(ray) < 0.15:
				latest.point_blank |= 1 << i
	if latest.point_blank != 0 and latest.point_blank == (1 << latest.ends.size()) - 1:
		# The muzzle would flash and smoke on the far side of the target.
		latest.origin = _clear_cover(latest.ends[0], latest.cover)
		_flash.origin = latest.origin
	_pending_contact = false
	# Keep the bright tip legible when zoomed out. Limit expansion on small targets.
	var viewport := _camera.get_viewport()
	var pixels := viewport.get_texture().get_size()
	var span := pixels.y if _camera.keep_aspect == Camera3D.KEEP_HEIGHT else pixels.x
	var units_per_pixel := _camera.size / maxf(1.0, span * viewport.scaling_3d_scale)
	_display_width = clampf(1.7 * units_per_pixel, _ribbon_width, _ribbon_width * 2.1)
	_present_pulse(minf(latest.age / _duration, 1.0))
	_pulse.multimesh.visible_instance_count = 1
	_ribbons.multimesh.visible_instance_count = 0
	for group in _groups:
		if group.age >= WISP_LIFE:
			continue
		for i in group.ends.size():
			_draw_trail(group, group.ends[i], group.contacts[i] != 0, group.stone_normals[i], i)
	var in_flight := _ribbons.multimesh.visible_instance_count > 0
	_ribbons.visible = _show_ribbons and in_flight
	# A distant hit may arrive after the flash has faded. Keep the flight
	# clock alive without submitting an invisible additive quad in the gap.
	var flash_visible := latest.age < _duration * FLASH_FADE_END
	var accents := _pulse.multimesh.visible_instance_count > 1
	_light_active = flash_visible or accents or in_flight or _pending_contact
	_pulse.visible = _opacity > 0.0 and (flash_visible or accents)

func _draw_wisps() -> void:
	var count := 0
	for wisp in _groups:
		if wisp.age <= 0.0 or wisp.age >= WISP_LIFE or _opacity <= 0.0:
			continue
		var t := minf(wisp.age / WISP_LIFE, 1.0)
		var alpha := _opacity * 0.23 * smoothstep(0.0, 0.24, t) * (1.0 - smoothstep(0.28, 1.0, t))
		for i in 3:
			var angle := wisp.angle + i * 2.4
			var drift := Vector3(cos(angle), 1.1 + 0.58 * i, sin(angle))
			var center := _clear_cover(wisp.origin + drift * (0.04 + t * 0.18), wisp.cover)
			var size := (0.09 + 0.15 * t) * (1.0 - 0.12 * i)
			var axes := Basis(Vector3.UP, angle + 0.3 * t).scaled(Vector3.ONE * size)
			_smoke.multimesh.set_instance_transform(count, Transform3D(axes, center))
			_smoke.multimesh.set_instance_color(count, Color(0.71, 0.66, 0.59, alpha))
			count += 1
	_smoke.multimesh.visible_instance_count = count
	_smoke.visible = count > 0

func _physics_process(delta: float) -> void:
	_debris_active = false
	for item in _pool:
		if item.age >= LIFE:
			continue
		item.age += delta
		# Only extend the rebound if the first fall already needed extra time.
		if item.age > FADE_START and item.flight_left > 0.0 \
				and (item.bounce == 0 or (item.bounce == 1 and item.flight_left < EXTRA_FLIGHT)):
			var held := minf(item.age - FADE_START, item.flight_left)
			item.flight_left -= held
			item.age -= held
		if item.age >= LIFE:
			continue
		_debris_active = true
		item.previous_position = item.position
		item.previous_rotation = item.rotation
		if item.bounce < 2:
			_advance(item, delta)
	if not _debris_active:
		_debris.multimesh.visible_instance_count = 0
		_debris.hide()
		set_physics_process(false)

func _present_debris(fraction: float) -> void:
	# Interpolate each casing before compacting the batch. A draw slot can
	# belong to a different casing after an expiry or pool wrap.
	var count := 0
	var spin_axis := Vector3(0.55, 0.0, 0.835).normalized()
	for item in _pool:
		if item.age >= LIFE:
			continue
		var fade := 1.0 - smoothstep(FADE_START, LIFE, item.age)
		var axes := Basis(spin_axis, lerp_angle(item.previous_rotation, item.rotation, fraction))
		var point := item.previous_position.lerp(item.position, fraction)
		_debris.multimesh.set_instance_transform(count, Transform3D(axes.scaled(Vector3.ONE * fade), point))
		count += 1
	_debris.multimesh.visible_instance_count = count
	_debris.visible = count > 0

func set_arena_bounds(bounds: Array[AABB]) -> void:
	var removed := bounds.size() < _arena_bounds.size()
	_arena_bounds = bounds
	if not removed:
		return
	# Resume falling when a supporting platform is removed mid-effect.
	for item in _pool:
		if item.age < LIFE and item.bounce >= 2 and item.position.y > item.floor_y + 0.01 \
				and not _crosses_fixture(item.position, item.position + Vector3.DOWN * 0.08):
			item.bounce = 1
			item.velocity = Vector3.ZERO

func _crosses_fixture(start: Vector3, end: Vector3) -> bool:
	for box in _arena_bounds:
		if box.intersects_segment(start, end) != null:
			return true
	return false

func _advance(item: Fleck, delta: float, extra_sweeps := 2) -> void:
	# Integrate from the launch velocity so the free-flight arc stays
	# consistent across physics rates. Sweep to that endpoint as usual.
	var initial_y := item.velocity.y
	var remaining := 0.0
	var next := item.position + item.velocity * delta
	next.y -= 0.5 * CASING_GRAVITY * delta * delta
	item.velocity.y -= CASING_GRAVITY * delta
	item.rotation += item.spin * delta
	# Light mode keeps the cheap plane on open ground. Sweep only the
	# segments that could enter a wall or land on an elevated tread.
	var crosses_launch := item.launch_plane.normal != Vector3.ZERO and (
		item.launch_plane.is_point_over(item.position) != item.launch_plane.is_point_over(next))
	if _debris_mode == 1 or crosses_launch or (not _arena_bounds.is_empty() and _crosses_fixture(item.position, next)):
		_collision_ray.from = item.position
		_collision_ray.to = next
		var hit := get_world_3d().direct_space_state.intersect_ray(_collision_ray)
		if not hit.is_empty():
			next = hit.position + hit.normal * 0.035
			if hit.normal.y > 0.9999:
				# Keep the ray's confirmed contact on finite platforms. Its
				# height gives the ballistic impact time before the offset.
				remaining = _after_contact(delta, initial_y, item.position.y - hit.position.y)
				item.velocity.y += CASING_GRAVITY * remaining
			elif absf(hit.normal.y) < 0.0001:
				# Horizontal travel is linear up to a vertical wall. Restore
				# the height and speed at impact before deflecting the shell.
				var normal_speed: float = item.velocity.dot(hit.normal)
				if normal_speed < -0.00001:
					var travel: Vector3 = hit.position - item.position
					var elapsed := clampf(travel.dot(hit.normal) / normal_speed, 0.0, delta)
					remaining = delta - elapsed
					next.y = item.position.y + elapsed * (initial_y - 0.5 * CASING_GRAVITY * elapsed)
					item.velocity.y = initial_y - CASING_GRAVITY * elapsed
			item.velocity = item.velocity.bounce(hit.normal) * 0.26
			# Only a supporting face can settle the shell. Side impacts
			# deflect it even when two walls are reached in rapid succession.
			if hit.normal.y > 0.7:
				item.bounce += 1
	elif next.y <= item.floor_y and item.velocity.y < 0.0:
		remaining = _after_contact(delta, initial_y, item.position.y - item.floor_y)
		next -= item.velocity * remaining
		next.y = item.floor_y
		item.velocity.y += CASING_GRAVITY * remaining
		item.velocity = item.velocity.bounce(Vector3.UP) * 0.26
		item.bounce += 1
	if item.bounce == 1 and item.generation >= 0:
		casing_landed.emit(next, next.y > item.floor_y + 0.01, item.hull, item.generation)
		item.generation = -1
	item.position = next
	if item.bounce >= 2:
		item.rotation = PI * 0.5
	elif remaining > 0.000001 and extra_sweeps > 0:
		# Bound extra queries at corners and avoid counting spin twice.
		item.rotation -= item.spin * remaining
		_advance(item, remaining, extra_sweeps - 1)

static func _after_contact(delta: float, initial_y: float, height: float) -> float:
	var impact_speed := sqrt(maxf(0.0, initial_y * initial_y + 2.0 * CASING_GRAVITY * height))
	return clampf(delta - (initial_y + impact_speed) / CASING_GRAVITY, 0.0, delta)
