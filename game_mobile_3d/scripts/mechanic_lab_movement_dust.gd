extends Node3D

const EffectSource := preload("res://scripts/mechanic_lab_effect_source.gd")
const WeaponSource := preload("res://scripts/mechanic_lab_weapon_source.gd")
const SOURCE := "extracted/2026-10-25 19-26-25/Game/Spicewood/FX/Smoke/T_SmokePixel.png"
const SOURCE_SHA256 := "78d326787c4065d70e227ec386a7330f53621c8733ad114bc80eaea7f7f1b5fc"
const GAUNTLET_DEBRIS_SOURCE := "extracted/2026-10-25 19-26-25/Game/Spicewood/FX/Explosion/Materials/Debris/T_GenericDebris.png"
const GAUNTLET_DEBRIS_HASH := "b700bc41b85fd6afb00a76bdf7966d708557ac11b01b54eeab4330932e3639f4"
const GAUNTLET_DEBRIS_GRAVITY := 14.7
const DEBRIS_RESTITUTION := 0.60
const DEBRIS_SURFACE_DAMPING := 0.25
const DEBRIS_CONTACT_SKIN := 0.002
# Project the two authored mesh-local offsets along the Lab's strike direction.
const GAUNTLET_DEBRIS_FORWARD := 1.80
const GAUNTLET_IMPACT_DUST_FORWARD := 0.90
const FRAMES := [0, 9, 10, 16, 24, 25]
# All six nearest-filtered masks fit inside the central 12 by 12 texels.
const SMOKE_VISIBLE_FRACTION := 12.0 / 16.0
const CAPACITY := 16
const SOURCE_LANDING_CAPACITY := 24
const LANDING_SHADER := preload("res://materials/mechanic_lab_landing_dust.gdshader")
const COMBAT_PARTICLE_COVER_SHADER := preload("res://materials/mechanic_lab_combat_puff.gdshader")
const COMBAT_PUFF_OFFSET := Vector3.UP * 0.16
# Cover the furthest corner of the puff at full scale, including its rise.
const COMBAT_PUFF_COVER_RADIUS := 0.90
# Maximum light debris travel during its visible airborne arc, plus the sprite.
const COMBAT_DEBRIS_COVER_RADIUS := 2.60
# The source landing curve dissipates most of its speed in the first few ticks.
# Include the entire plume and the maximum billboard footprint.
const SOURCE_LANDING_COVER_RADIUS := 1.80
const COMBAT_PARTICLE_COVER_BOXES := 2
# Camera distance in NS_Step_Dust, NS_PlayerLanding_Medium_Dust and NS_Debris_Generic_Small.
const SOURCE_CAMERA_RANGE := 100.0
const HEAVY_PARTICLE_COUNT := 10
const DUST_BIRTH_HEIGHT := 0.05
const STEP_ALPHA_PATH := "reports/depth/vfx/step-dust-alpha.private.json"
const STEP_ALPHA_HASH := "c2dae47cc6feaad21508e960739ab5451fcdd691bb194b70ffd85380285579ff"
const LANDING_CURVES_PATH := "reports/depth/vfx/landing-dust-curves.private.json"
const LANDING_CURVES_HASH := "c3144bc6635533a38f59e99fc7b63037beb00209fad19295ff0e37a8156151a3"
const SOURCE_PHYSICS_STEP := 1.0 / 60.0
const PARTICLE_SEED := 27381
# Keep the lab grass tint. The dirt and stone tints lift the source tile
# medians toward a lighter, less saturated dust color.
const SURFACE_DUST := {
	"grass": Color("#c8b67b"),
	"dirt": Color("#b1815d"),
	"stone": Color("#b6b6b6"),
}

class Particle:
	var sprite: Sprite3D
	var cover_material: ShaderMaterial
	var cover_radius := 0.0
	var origin: Vector3
	var velocity: Vector3
	var age := 0.0
	var contact_tick := -1.0
	var draw_pending := false
	var awaiting_ground_draw := false
	var presentation_delay_ticks := 0.0
	var duration := 0.0
	var opacity := 0.0
	var run_drag := 0.0
	var debris_drag := 0.0
	var debris_radius := 0.0
	var debris_previous := Vector3.ZERO
	var debris_position := Vector3.ZERO
	var debris_velocity := Vector3.ZERO
	var debris_previous_age := 0.0
	var debris_age := 0.0
	var debris_contacts := 0
	var debris_resting := false
	var debris_support_id := 0
	var landing_tick := -1
	var landing_position: Vector3

var _actor: CharacterBody3D
var _ground: CollisionShape3D
var _terrain_contact: Callable
var _landing_contact: Callable
var wind_overlaps: Callable
var movement_cover: Callable
var _heavy_delay: Callable
var _particles: Array[Particle] = []
var _next := 0
var _contact_clock := false
var _heavy_landing_point := Vector3.ZERO
var _heavy_landing_frame := -1
var _burst_frame := -1
var _burst_point: Vector3
var _burst_surface: String
var _random := RandomNumberGenerator.new()
var _landing_random: RandomNumberGenerator
var _landing_batch: MultiMeshInstance3D
var _landing_batch_tint: Color = SURFACE_DUST.grass
var _run_profile: Callable
var _run_alpha := PackedFloat32Array()
var _run_alpha_duration := 1.0
var _landing_alpha := PackedFloat32Array()
var _landing_alpha_duration := 1.0
var _landing_drag := PackedFloat32Array()
var _smoke_texture: Texture2D
var _gauntlet_debris_texture: Texture2D
var _using_gauntlets: Callable
var detailed_debris := false
var combat_debris_enabled := true:
	set(enabled):
		if combat_debris_enabled == enabled:
			return
		combat_debris_enabled = enabled
		if not enabled:
			for particle in _particles:
				if particle.debris_drag > 0.0:
					particle.sprite.hide()
			set_physics_process(_burst_frame >= 0)
var _debris_sphere := SphereShape3D.new()
var _debris_query := PhysicsShapeQueryParameters3D.new()

func _ready() -> void:
	_debris_query.shape = _debris_sphere
	_debris_query.collision_mask = 1
	set_physics_process(false)

func setup(actor: CharacterBody3D, ground: CollisionShape3D = null, terrain_contact := Callable(),
		heavy_delay := Callable(), landing_contact := Callable(), run_profile := Callable(), contact_clock := false) -> bool:
	var texture := _load_mask()
	if texture == null:
		return false
	_smoke_texture = texture
	_actor = actor
	_ground = ground
	_terrain_contact = terrain_contact
	_landing_contact = landing_contact
	_heavy_delay = heavy_delay
	_contact_clock = contact_clock
	if run_profile.is_valid():
		var path := WeaponSource.verified_path(WeaponSource.research_root(), STEP_ALPHA_PATH, STEP_ALPHA_HASH)
		if not path.is_empty():
			var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
			_run_alpha = PackedFloat32Array(data.alpha)
			_run_alpha_duration = float(data.alpha_duration)
			_run_profile = run_profile
	_random.seed = PARTICLE_SEED
	_grow_particle_pool(CAPACITY)
	actor.surface_contact.connect(_on_surface_contact)
	actor.heavy_jump_landed.connect(_on_heavy_jump_landed)
	actor.presentation_reset.connect(clear)
	set_process(false)
	return true

func _grow_particle_pool(capacity: int) -> void:
	for i in range(_particles.size(), capacity):
		var particle := Particle.new()
		particle.sprite = _make_smoke_sprite()
		particle.sprite.hide()
		add_child(particle.sprite)
		_particles.append(particle)

func _make_smoke_sprite() -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = _smoke_texture
	sprite.hframes = 8
	sprite.vframes = 4
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sprite

func make_ground_sprite_pipeline_sample(covered := false) -> Sprite3D:
	var sample := _make_smoke_sprite()
	sample.name = "CoveredGroundSmokePipelineSample" if covered else "GroundSpritePipelineSample"
	sample.modulate.a = 0.0
	if covered:
		var material := ShaderMaterial.new()
		material.shader = COMBAT_PARTICLE_COVER_SHADER
		material.set_shader_parameter(&"particle_texture", sample.texture)
		sample.material_override = material
	return sample

func use_source_landing(batch_render := false) -> void:
	var path := WeaponSource.verified_path(WeaponSource.research_root(), LANDING_CURVES_PATH, LANDING_CURVES_HASH)
	if path.is_empty():
		return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_landing_alpha = PackedFloat32Array(data.alpha)
	_landing_alpha_duration = float(data.alpha_duration)
	_landing_drag = PackedFloat32Array(data.drag)
	# The source landing emitter has its own particle variation.
	_landing_random = RandomNumberGenerator.new()
	_landing_random.seed = PARTICLE_SEED
	_grow_particle_pool(SOURCE_LANDING_CAPACITY)
	if batch_render and RenderingServer.get_current_rendering_method() == "mobile":
		_create_landing_batch()

func _create_landing_batch() -> void:
	var material := ShaderMaterial.new()
	material.shader = LANDING_SHADER
	material.set_shader_parameter("smoke_mask", _smoke_texture)
	material.set_shader_parameter("dust_tint", _landing_batch_tint)
	material.set_shader_parameter("camera_range_squared", SOURCE_CAMERA_RANGE ** 2)
	var quad := QuadMesh.new()
	quad.material = material
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_custom_data = true
	instances.mesh = quad
	instances.instance_count = SOURCE_LANDING_CAPACITY
	instances.visible_instance_count = 0
	_landing_batch = MultiMeshInstance3D.new()
	_landing_batch.name = "LandingDustBatch"
	_landing_batch.multimesh = instances
	_landing_batch.sorting_use_aabb_center = true
	_landing_batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_landing_batch.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_landing_batch.hide()
	add_child(_landing_batch)

func _sync_landing_batch() -> void:
	var instances := _landing_batch.multimesh
	var can_batch := true
	var batch_tint := Color.TRANSPARENT
	# A single tint can share one draw. During a surface change or an
	# overlapping debris burst, keep per-sprite transparency sorting.
	for particle in _particles:
		if not particle.sprite.visible or particle.draw_pending:
			continue
		var tint := Color(particle.sprite.modulate, 1.0)
		if particle.debris_drag > 0.0 or (batch_tint.a > 0.0 and tint != batch_tint):
			can_batch = false
			break
		batch_tint = tint
	var camera := get_viewport().get_camera_3d() if wind_overlaps.is_valid() else null
	var count := 0
	var bounds := AABB()
	var largest_size := 0.0
	for particle in _particles:
		var sprite := particle.sprite
		if not sprite.visible or particle.draw_pending or particle.debris_drag > 0.0 \
				or (particle.landing_tick < 0 and particle.run_drag <= 0.0):
			continue
		var size := sprite.pixel_size * 16.0
		var batch_sprite: bool = can_batch and sprite.material_override == null \
			and (camera == null or not wind_overlaps.call(camera, sprite.global_position, size * SMOKE_VISIBLE_FRACTION))
		var layers := 0 if batch_sprite else 1
		if sprite.layers != layers:
			sprite.layers = layers
		if not batch_sprite:
			continue
		var point := to_local(sprite.global_position)
		instances.set_instance_transform(count, Transform3D(Basis.IDENTITY, point))
		instances.set_instance_custom_data(count, Color(float(sprite.frame), sprite.modulate.a, size, 0.0))
		bounds = AABB(point, Vector3.ZERO) if count == 0 else bounds.expand(point)
		largest_size = maxf(largest_size, size)
		count += 1
	instances.visible_instance_count = count
	if count > 0:
		if batch_tint != _landing_batch_tint:
			_landing_batch_tint = batch_tint
			var material := instances.mesh.material as ShaderMaterial
			material.set_shader_parameter("dust_tint", batch_tint)
		# Include the half diagonal of the largest camera-facing quad.
		instances.custom_aabb = bounds.grow(largest_size * 0.71)
	_landing_batch.visible = count > 0

func setup_zombie_steps(batch: MultiMeshInstance3D) -> bool:
	return batch.setup(_smoke_texture, _run_alpha, _run_alpha_duration, true)

func use_gauntlet_debris(equipped: Callable) -> void:
	var image := EffectSource.load_image(GAUNTLET_DEBRIS_SOURCE, GAUNTLET_DEBRIS_HASH, Vector2i(16, 16))
	if image != null:
		_gauntlet_debris_texture = ImageTexture.create_from_image(image)
		_using_gauntlets = equipped

static func _load_mask() -> Texture2D:
	var atlas := EffectSource.load_image(SOURCE, SOURCE_SHA256, Vector2i(128, 64))
	if atlas == null:
		return null
	atlas.convert(Image.FORMAT_RGBA8)
	# The exported RGB channels are masks. Preserve the atlas alpha exactly.
	var pixels := atlas.get_data()
	for i in range(0, pixels.size(), 4):
		pixels[i] = 255
		pixels[i + 1] = 255
		pixels[i + 2] = 255
	return ImageTexture.create_from_image(Image.create_from_data(128, 64, false, Image.FORMAT_RGBA8, pixels))

func _on_heavy_jump_landed(point: Vector3, _forward: Vector3, _serial: int, _fall_height: float) -> void:
	# The player posts this immediately before the ordinary surface event.
	_heavy_landing_point = point
	_heavy_landing_frame = Engine.get_physics_frames()

func _on_surface_contact(point: Vector3, landed: bool) -> void:
	var step_size := float(_run_profile.call()) if not landed and _run_profile.is_valid() else -1.0
	if is_zero_approx(step_size):
		return
	var heavy := landed and _heavy_landing_frame == Engine.get_physics_frames()
	if heavy:
		point = _heavy_landing_point
	_heavy_landing_frame = -1
	var ground_point: Vector3
	var surface := "grass"
	if _terrain_contact.is_valid():
		var resolver := _landing_contact if landed and _landing_contact.is_valid() else _terrain_contact
		var contact: Dictionary = resolver.call(point)
		if contact.is_empty():
			return
		ground_point = contact.position
		surface = contact.surface
	else:
		var box := _ground.shape as BoxShape3D if is_instance_valid(_ground) else null
		if box == null or _ground.disabled:
			return
		var half := box.size * 0.5
		var local := _ground.to_local(point)
		if absf(local.x) > half.x or absf(local.z) > half.z:
			return
		ground_point = _ground.to_global(Vector3(local.x, half.y, local.z))
	if heavy and _using_gauntlets.is_valid() and _using_gauntlets.call():
		# MechanicLab has emitted the weapon cues from the heavy landing event.
		return
	if heavy and _heavy_delay.is_valid():
		var delay := float(_heavy_delay.call())
		# A montage with explicit debris cues owns the complete heavy burst.
		if delay < 0.0:
			return
		var delay_ticks := ceili(delay * Engine.physics_ticks_per_second)
		if delay_ticks > 0:
			_burst_frame = Engine.get_physics_frames() + delay_ticks
			_burst_point = ground_point
			_burst_surface = surface
			set_physics_process(true)
			return
	if step_size > 0.0:
		_emit_run_dust(ground_point, surface, step_size)
	elif landed and not heavy and not _landing_alpha.is_empty():
		_emit_source_landing(ground_point, surface)
	else:
		_emit_dust(ground_point, surface, landed, heavy)

func _physics_process(delta: float) -> void:
	var tick := Engine.get_physics_frames()
	if _burst_frame >= 0 and tick >= _burst_frame:
		_burst_frame = -1
		_emit_dust(_burst_point, _burst_surface, true, true)
	var moving_debris := false
	for particle in _particles:
		if particle.debris_radius <= 0.0 or particle.debris_resting or not particle.sprite.visible:
			continue
		var age_ticks := tick - particle.contact_tick - particle.presentation_delay_ticks
		if particle.awaiting_ground_draw:
			# Keep the next step available to interpolate on the first visible frame.
			age_ticks = minf(age_ticks, 1.0)
		var age := age_ticks * delta
		if age < particle.duration:
			_advance_colliding_debris(particle, age)
			moving_debris = moving_debris or not particle.debris_resting
	set_physics_process(_burst_frame >= 0 or moving_debris)

func _next_particle(texture: Texture2D, camera_range := 0.0) -> Particle:
	if _contact_clock and _particles[_next].sprite.visible:
		_next = _reusable_particle_slot()
	var particle := _particles[_next]
	_next = (_next + 1) % _particles.size()
	if particle.sprite.material_override != null:
		particle.sprite.material_override = null
	particle.cover_radius = 0.0
	if particle.sprite.texture != texture:
		particle.sprite.frame = 0
		particle.sprite.hframes = 8 if texture == _smoke_texture else 1
		particle.sprite.vframes = 4 if texture == _smoke_texture else 1
		particle.sprite.texture = texture
	particle.draw_pending = _contact_clock
	particle.awaiting_ground_draw = false
	particle.presentation_delay_ticks = 0.0
	var layers := 0 if particle.draw_pending else 1
	if particle.sprite.layers != layers:
		particle.sprite.layers = layers
	particle.debris_drag = 0.0
	particle.debris_radius = 0.0
	particle.debris_support_id = 0
	particle.sprite.visibility_range_end = camera_range
	return particle

func _reusable_particle_slot() -> int:
	var tick := Engine.get_physics_frames()
	var step := get_physics_process_delta_time()
	var soonest := _next
	var settled := -1
	var shortest_remaining := INF
	for offset in _particles.size():
		var index := (_next + offset) % _particles.size()
		var particle := _particles[index]
		if not particle.sprite.visible:
			return index
		var age_ticks := tick - particle.contact_tick - particle.presentation_delay_ticks
		if particle.awaiting_ground_draw:
			age_ticks = minf(age_ticks, 1.0)
		var remaining := particle.duration - age_ticks * step
		if remaining <= 0.0:
			return index
		if settled < 0 and particle.debris_radius > 0.0 and particle.debris_resting:
			settled = index
		if remaining < shortest_remaining:
			soonest = index
			shortest_remaining = remaining
	return settled if settled >= 0 else soonest

func emit_gauntlet_impact(debris_point: Vector3, puff_point: Vector3, surface: String,
		puff_cover: Dictionary = {}, debris_cover: Dictionary = {}) -> void:
	if _gauntlet_debris_texture == null:
		return
	var tick := Engine.get_physics_frames()
	emit_combat_debris(debris_point, surface, tick, false, Basis.IDENTITY, debris_cover)
	emit_combat_puff(puff_point, surface, tick, puff_cover)

func emit_combat_debris(ground_point: Vector3, surface: String, tick: float, medium := false,
		launch_basis := Basis.IDENTITY, cover: Dictionary = {}) -> void:
	if not combat_debris_enabled or _gauntlet_debris_texture == null:
		return
	# NS_Debris_Generic_Small, CPUCollisions_Low_Med:
	# 3–5 sprites, 15 cm, 1–1.5 s, and 350–650 cm/s in an upward cone.
	# The Shovel's medium cue uses a larger version of the same pool.
	var tint: Color = SURFACE_DUST.get(surface, SURFACE_DUST.grass)
	var size := 0.21 if medium else 0.15
	var radius := 0.0
	var launch_position := ground_point
	if detailed_debris:
		radius = Vector2(size, size).length() * 0.5
		var clear_position: Variant = _clear_debris_launch(ground_point, radius)
		if clear_position == null:
			return
		launch_position = clear_position
	var count := _random.randi_range(5, 7) if medium or detailed_debris else _random.randi_range(3, 5)
	for i in count:
		var particle := _next_particle(_gauntlet_debris_texture, SOURCE_CAMERA_RANGE)
		particle.awaiting_ground_draw = _contact_clock
		var yaw := _random.randf_range(0.0, TAU)
		var outer_angle := deg_to_rad(_random.randf_range(17.5, 25.0))
		var up := _random.randf_range(cos(outer_angle), 1.0)
		var planar := sqrt(1.0 - up * up)
		var direction := Vector3(cos(yaw) * planar, up, sin(yaw) * planar)
		particle.velocity = launch_basis * direction * _random.randf_range(3.5, 6.5)
		particle.origin = ground_point
		particle.age = 0.0
		particle.contact_tick = tick
		particle.duration = _random.randf_range(5.0, 6.0) if detailed_debris else _random.randf_range(1.0, 1.5)
		particle.debris_drag = _random.randf_range(0.8, 1.2)
		particle.sprite.global_position = ground_point
		particle.sprite.pixel_size = size / 16.0
		particle.sprite.scale = Vector3.ONE
		particle.sprite.modulate = tint
		if detailed_debris:
			particle.debris_radius = radius
			particle.debris_position = launch_position
			particle.debris_previous = launch_position
			particle.debris_velocity = particle.velocity
			particle.debris_age = 0.0
			particle.debris_previous_age = 0.0
			particle.debris_contacts = 0
			particle.debris_resting = false
			particle.sprite.global_position = launch_position
		else:
			particle.cover_radius = COMBAT_DEBRIS_COVER_RADIUS
			_apply_particle_cover(particle, cover, true)
		particle.sprite.show()
	if detailed_debris:
		set_physics_process(true)
	set_process(true)

func _clear_debris_launch(ground_point: Vector3, radius: float) -> Variant:
	# A motion cast skips shapes the sphere already overlaps. Resolve spawn
	# contacts once for the burst so every fragment starts on the same side.
	var centre := ground_point + Vector3.UP * (radius + DEBRIS_CONTACT_SKIN)
	var space := get_world_3d().direct_space_state
	_debris_sphere.radius = radius
	_debris_query.motion = Vector3.ZERO
	for i in 4:
		_debris_query.transform.origin = centre
		var contact := space.get_rest_info(_debris_query)
		if contact.is_empty():
			return centre
		var corrected := centre + _debris_contact_offset(centre, contact, radius)
		# A narrow gap can push the sphere past the opposite face in one correction.
		var path := PhysicsRayQueryParameters3D.create(centre, corrected, _debris_query.collision_mask)
		path.hit_from_inside = true
		if not space.intersect_ray(path).is_empty():
			return null
		centre = corrected
	_debris_query.transform.origin = centre
	return centre if space.get_rest_info(_debris_query).is_empty() else null

static func _debris_contact_offset(centre: Vector3, contact: Dictionary, radius: float) -> Vector3:
	var normal: Vector3 = contact.normal
	var separation := (centre - Vector3(contact.point)).dot(normal)
	return normal * maxf(DEBRIS_CONTACT_SKIN, radius + DEBRIS_CONTACT_SKIN - separation)

func _advance_colliding_debris(particle: Particle, age: float) -> void:
	var step := age - particle.debris_age
	if step <= 0.0:
		return
	particle.debris_previous = particle.debris_position
	particle.debris_previous_age = particle.debris_age
	particle.debris_age = age
	var velocity := (particle.debris_velocity + Vector3.DOWN * GAUNTLET_DEBRIS_GRAVITY * step) / (1.0 + particle.debris_drag * step)
	var motion := velocity * step
	var distance := motion.length()
	if distance <= 0.000001:
		particle.debris_velocity = velocity
		return
	_debris_sphere.radius = particle.debris_radius
	_debris_query.transform.origin = particle.debris_position
	_debris_query.motion = motion
	var space := get_world_3d().direct_space_state
	var fractions := space.cast_motion(_debris_query)
	particle.debris_position += motion * fractions[0]
	particle.debris_velocity = velocity
	# Probe just inside the swept contact for its normal. Also test the end
	# of a clear sweep: small overlaps can be missed by the motion query,
	# which then ignores that receiver on the following tick.
	var probe := fractions[1] + DEBRIS_CONTACT_SKIN / distance if fractions[0] < 1.0 else 1.0
	_debris_query.transform.origin = particle.debris_previous + motion * probe
	_debris_query.motion = Vector3.ZERO
	var contact := space.get_rest_info(_debris_query)
	if contact.is_empty() and fractions[0] < 1.0:
		# A grazing sweep may enter too shallowly for the overlap probe.
		_debris_query.margin = DEBRIS_CONTACT_SKIN
		contact = space.get_rest_info(_debris_query)
		_debris_query.margin = 0.0
	if contact.is_empty():
		# Stay at the safe point for this step. Only a support contact can settle the fragment.
		return
	var normal: Vector3 = contact.normal
	particle.debris_position += _debris_contact_offset(particle.debris_position, contact, particle.debris_radius)
	particle.debris_contacts += 1
	var approach := maxf(0.0, -velocity.dot(normal))
	var tangent := velocity.slide(normal) * (1.0 - DEBRIS_SURFACE_DAMPING)
	var resting_contact := normal.y > 0.55 and particle.debris_contacts >= 3 and approach < 0.85
	particle.debris_velocity = tangent if resting_contact else tangent + normal * (approach * DEBRIS_RESTITUTION)
	particle.debris_resting = resting_contact and tangent.length_squared() < 0.16
	if particle.debris_resting:
		particle.debris_support_id = contact.collider_id

func resume_unsupported_debris() -> void:
	var tick := Engine.get_physics_frames()
	var step := get_physics_process_delta_time()
	for particle in _particles:
		if not particle.sprite.visible or not particle.debris_resting or particle.debris_support_id == 0 \
				or is_instance_valid(instance_from_id(particle.debris_support_id)):
			continue
		var age := (tick - particle.contact_tick - particle.presentation_delay_ticks) * step
		if age >= particle.duration:
			continue
		# Restart the solver at the current tick and settled position.
		# The time spent resting must not become one large integration step.
		particle.debris_age = age
		particle.debris_previous_age = age
		particle.debris_previous = particle.debris_position
		particle.debris_velocity = Vector3.ZERO
		particle.debris_contacts = 0
		particle.debris_support_id = 0
		particle.debris_resting = false
		set_physics_process(true)

func emit_combat_puff(ground_point: Vector3, surface: String, tick: float,
		cover: Dictionary = {}) -> void:
	var particle := _next_particle(_smoke_texture, SOURCE_CAMERA_RANGE)
	particle.awaiting_ground_draw = _contact_clock
	particle.origin = ground_point + COMBAT_PUFF_OFFSET
	particle.velocity = Vector3.UP * 0.33
	particle.age = 0.0
	particle.contact_tick = tick
	particle.duration = 0.27
	particle.opacity = 0.62
	particle.run_drag = 0.0
	particle.landing_tick = -1
	particle.sprite.frame = 10
	particle.sprite.pixel_size = 0.88 / 16.0
	particle.sprite.scale = Vector3.ONE
	particle.sprite.global_position = particle.origin
	particle.sprite.modulate = Color(SURFACE_DUST.get(surface, SURFACE_DUST.grass), particle.opacity)
	particle.cover_radius = COMBAT_PUFF_COVER_RADIUS
	_apply_particle_cover(particle, cover)
	particle.sprite.show()
	set_process(true)

func refresh_combat_cover(sample_cover: Callable) -> void:
	var burst_covers: Dictionary[Vector4, Dictionary] = {}
	for particle in _particles:
		if particle.cover_radius <= 0.0 or not particle.sprite.visible:
			continue
		var radius := particle.cover_radius
		var point := particle.origin
		var key := Vector4(point.x, point.y, point.z, radius)
		if not burst_covers.has(key):
			burst_covers[key] = sample_cover.call(point, radius, COMBAT_PARTICLE_COVER_BOXES)
		var cover := burst_covers[key]
		if cover.is_empty():
			particle.sprite.material_override = null
		else:
			_apply_particle_cover(particle, cover, particle.debris_drag > 0.0)

func _apply_particle_cover(particle: Particle, cover: Dictionary, debris_arc := false) -> void:
	if cover.is_empty():
		return
	if particle.cover_material == null:
		particle.cover_material = ShaderMaterial.new()
		particle.cover_material.shader = COMBAT_PARTICLE_COVER_SHADER
	var material := particle.cover_material
	material.set_shader_parameter(&"particle_texture", particle.sprite.texture)
	material.set_shader_parameter(&"effect_origin", particle.origin)
	material.set_shader_parameter(&"dust_tint", particle.sprite.modulate)
	material.set_shader_parameter(&"debris_arc", debris_arc)
	var midpoint := particle.origin
	if debris_arc and particle.age > 0.0:
		midpoint += _source_debris_offset(particle.velocity, particle.debris_drag, particle.age * 0.5)
	material.set_shader_parameter(&"arc_midpoint", midpoint)
	var shader_axes: PackedVector4Array = cover.axes.duplicate()
	material.set_shader_parameter(&"cover_count", shader_axes.size() / 3)
	material.set_shader_parameter(&"cover_cylinder_mask", cover.get("cylinder_mask", 0))
	shader_axes.resize(COMBAT_PARTICLE_COVER_BOXES * 3)
	material.set_shader_parameter(&"cover_axes", shader_axes)
	particle.sprite.material_override = material

func emit_heavy_ground_contact(point: Vector3, surface: String, normal: Vector3) -> void:
	var ground_basis := Basis(Quaternion(Vector3.UP, normal))
	var start := point + normal * DUST_BIRTH_HEIGHT + Vector3.UP * 0.015
	var wall_ray := PhysicsRayQueryParameters3D.create(start, start, 1)
	_emit_dust(point, surface, true, true, wall_ray, ground_basis)

func _emit_dust(ground_point: Vector3, surface: String, landed: bool, heavy: bool,
		wall_ray: PhysicsRayQueryParameters3D = null, ground_basis := Basis.IDENTITY) -> void:
	var tint: Color = SURFACE_DUST.get(surface, SURFACE_DUST.grass)
	var motion := _actor.get_real_velocity()
	motion.y = 0.0
	var running := motion.length_squared() > 16.0
	if not landed:
		ground_point -= motion.normalized() * (0.12 if running else 0.06)
	var count := 5 if landed else (3 if running else 2)
	var spread := 0.24 if landed else 0.11
	if heavy:
		count = HEAVY_PARTICLE_COUNT
		spread = 0.42
	for i in count:
		var particle := _next_particle(_smoke_texture)
		var angle := _random.randf_range(0.0, TAU)
		var radial := ground_basis * Vector3(cos(angle), 0.0, sin(angle))
		particle.origin = ground_point + radial * _random.randf_range(0.02, spread) + ground_basis.y * DUST_BIRTH_HEIGHT
		particle.velocity = radial * _random.randf_range(0.18, 0.62) - motion * 0.065 + Vector3.UP * 0.25
		particle.age = 0.0
		particle.contact_tick = Engine.get_physics_frames()
		particle.run_drag = 0.0
		particle.landing_tick = -1
		particle.duration = _random.randf_range(0.19, 0.28) if landed else _random.randf_range(0.14, 0.22)
		particle.opacity = 0.58 if landed else (0.44 if running else 0.36)
		particle.sprite.frame = FRAMES[_random.randi_range(0, FRAMES.size() - 1)]
		particle.sprite.pixel_size = _random.randf_range(0.010, 0.016) if landed else _random.randf_range(0.007, 0.013)
		if heavy:
			particle.awaiting_ground_draw = _contact_clock
			var tangent_speed := radial * _random.randf_range(0.65, 1.45)
			particle.velocity = tangent_speed + Vector3.UP * _random.randf_range(0.45, 0.85)
			particle.duration = _random.randf_range(0.28, 0.40)
			particle.opacity = 0.72
			particle.sprite.pixel_size *= 1.45
			if wall_ray != null:
				_limit_heavy_dust_travel(particle, ground_point, wall_ray, ground_basis.y, tangent_speed)
		particle.sprite.scale = Vector3.ONE
		particle.sprite.global_position = particle.origin
		particle.sprite.modulate = Color(tint, particle.opacity)
		particle.sprite.show()
	set_process(true)

func _limit_heavy_dust_travel(particle: Particle, ground_point: Vector3, ray: PhysicsRayQueryParameters3D,
		normal: Vector3, tangent_speed: Vector3) -> void:
	# Keep the wall ray parallel to the ground so a slope cannot be its own blocker.
	var offset := (particle.origin - ground_point).slide(normal)
	# The render curve's planar travel is monotonic and ends at 60% of
	# the constant-speed displacement.
	var reach := offset + tangent_speed * particle.duration * 0.60
	ray.to = ray.from + reach
	var wall := get_world_3d().direct_space_state.intersect_ray(ray)
	if wall.is_empty():
		return
	var fraction := clampf((ray.from.distance_to(wall.position) - DEBRIS_CONTACT_SKIN) / reach.length(), 0.0, 1.0)
	particle.origin += offset * (fraction - 1.0)
	particle.velocity += tangent_speed * (fraction - 1.0)

func emit_braking_dust(sole: Vector3, incoming: Vector3) -> void:
	var contact: Dictionary = _terrain_contact.call(sole)
	if contact.is_empty():
		return
	var normal: Vector3 = contact.normal
	var tint: Color = SURFACE_DUST.get(contact.surface, SURFACE_DUST.grass)
	var particle := _next_particle(_smoke_texture, SOURCE_CAMERA_RANGE)
	particle.origin = contact.position + normal * 0.075
	particle.velocity = incoming.slide(normal).normalized() * -0.95 + normal * 0.22
	particle.age = 0.0
	particle.contact_tick = Engine.get_physics_frames()
	particle.duration = 0.20
	particle.opacity = 0.50
	particle.run_drag = 0.0
	particle.landing_tick = -1
	particle.sprite.frame = 9
	particle.sprite.pixel_size = 0.022
	particle.sprite.scale = Vector3.ONE
	particle.sprite.global_position = particle.origin
	particle.sprite.modulate = Color(tint, particle.opacity)
	particle.sprite.show()
	set_process(true)

func _emit_run_dust(ground_point: Vector3, surface: String, size: float) -> void:
	# NS_Step_Dust spawns one sprite 20 cm above the supported foot, with
	# zero initial velocity and an upward acceleration of 100 cm/s².
	var particle := _next_particle(_smoke_texture, SOURCE_CAMERA_RANGE)
	particle.origin = ground_point + Vector3.UP * 0.20
	particle.velocity = Vector3.ZERO
	particle.age = 0.0
	particle.contact_tick = Engine.get_physics_frames()
	particle.duration = _random.randf_range(0.80, 1.75)
	particle.run_drag = _random.randf_range(4.0, 10.0)
	particle.landing_tick = -1
	_show_source_particle(particle, surface, size, _run_alpha[0], _random)
	if movement_cover.is_valid():
		# Cover can intersect any corner of the billboard as it rises.
		var rise := source_step_height(particle.duration, particle.run_drag)
		particle.cover_radius = size * sqrt(0.5) + rise
		var cover: Dictionary = movement_cover.call(particle.origin, particle.cover_radius, COMBAT_PARTICLE_COVER_BOXES)
		_apply_particle_cover(particle, cover)
	set_process(true)

func _emit_source_landing(ground_point: Vector3, surface: String) -> void:
	# NS_PlayerLanding_Medium_Dust at full scalability. The launch occupies
	# the band from 85 to 90 degrees about the vertical axis.
	var origin := ground_point + Vector3.UP * 0.50
	var has_cover_query := movement_cover.is_valid()
	var cover: Dictionary = movement_cover.call(origin, SOURCE_LANDING_COVER_RADIUS, COMBAT_PARTICLE_COVER_BOXES) \
		if has_cover_query else {}
	for i in _landing_random.randi_range(4, 6):
		var particle := _next_particle(_smoke_texture, SOURCE_CAMERA_RANGE)
		particle.origin = origin
		particle.landing_position = particle.origin
		particle.landing_tick = 0
		particle.age = 0.0
		particle.contact_tick = Engine.get_physics_frames()
		particle.duration = _landing_random.randf_range(1.0, 2.0)
		particle.run_drag = 0.0
		var yaw := _landing_random.randf_range(0.0, TAU)
		var up := _landing_random.randf_range(0.0, sin(deg_to_rad(5.0)))
		var planar := sqrt(1.0 - up * up)
		particle.velocity = Vector3(cos(yaw) * planar, up, sin(yaw) * planar) * _landing_random.randf_range(20.0, 35.0)
		_show_source_particle(particle, surface, 1.0, _landing_alpha[0], _landing_random)
		particle.cover_radius = SOURCE_LANDING_COVER_RADIUS if has_cover_query else 0.0
		_apply_particle_cover(particle, cover)
	set_process(true)

func _show_source_particle(particle: Particle, surface: String, size: float, alpha: float, rng: RandomNumberGenerator) -> void:
	particle.sprite.frame = FRAMES[rng.randi_range(0, FRAMES.size() - 1)]
	particle.sprite.pixel_size = size / 16.0
	particle.sprite.scale = Vector3.ONE
	particle.sprite.global_position = particle.origin
	particle.sprite.modulate = Color(SURFACE_DUST.get(surface, SURFACE_DUST.grass), alpha)
	particle.sprite.show()

static func _sample_curve(curve: PackedFloat32Array, normalized_age: float) -> float:
	var cursor := clampf(normalized_age, 0.0, 1.0) * (curve.size() - 1)
	var index := floori(cursor)
	return lerpf(curve[index], curve[mini(index + 1, curve.size() - 1)], cursor - index)

static func _source_damped_travel(age: float, drag: float) -> float:
	# Sum the cooked velocity update on the Lab clock, then interpolate
	# with the next solved velocity between ticks.
	var ticks := floori(age / SOURCE_PHYSICS_STEP)
	var elapsed := ticks * SOURCE_PHYSICS_STEP
	var divisor := 1.0 + drag * SOURCE_PHYSICS_STEP
	var decay := pow(divisor, -ticks)
	return (1.0 - decay) / drag + (age - elapsed) * decay / divisor

static func source_step_height(age: float, drag: float) -> float:
	return (age - _source_damped_travel(age, drag)) / drag

static func _source_debris_offset(velocity: Vector3, drag: float, age: float) -> Vector3:
	var terminal := Vector3.DOWN * (GAUNTLET_DEBRIS_GRAVITY / drag)
	return terminal * age + (velocity - terminal) * _source_damped_travel(age, drag)

func _update_source_landing(particle: Particle) -> void:
	# Use the cooked semi-implicit velocity update on a fixed clock, with
	# interpolation to the current render time between simulation ticks.
	var tick := floori(particle.age / SOURCE_PHYSICS_STEP)
	while particle.landing_tick < tick:
		particle.landing_tick += 1
		var progress := particle.landing_tick * SOURCE_PHYSICS_STEP / particle.duration
		var drag := _sample_curve(_landing_drag, progress)
		particle.velocity = (particle.velocity + Vector3.UP * 0.50 * SOURCE_PHYSICS_STEP) / (1.0 + drag * SOURCE_PHYSICS_STEP)
		particle.landing_position += particle.velocity * SOURCE_PHYSICS_STEP
	var remainder := particle.age - particle.landing_tick * SOURCE_PHYSICS_STEP
	var next_drag := _sample_curve(_landing_drag, (particle.landing_tick + 1) * SOURCE_PHYSICS_STEP / particle.duration)
	var next_velocity := (particle.velocity + Vector3.UP * 0.50 * SOURCE_PHYSICS_STEP) / (1.0 + next_drag * SOURCE_PHYSICS_STEP)
	particle.sprite.global_position = particle.landing_position + next_velocity * remainder
	particle.sprite.modulate.a = _sample_curve(_landing_alpha, particle.age / (particle.duration * _landing_alpha_duration))

static func contact_render_tick() -> float:
	# Match the player presenter: interpolate the previous completed physics
	# interval, with the new particle at its origin for its contact tick.
	var tick := float(Engine.get_physics_frames())
	if not Engine.is_in_physics_frame():
		tick += Engine.get_physics_interpolation_fraction() - 1.0
	return tick

func _process(delta: float) -> void:
	var active := false
	var render_tick := contact_render_tick() if _contact_clock else 0.0
	var step := get_physics_process_delta_time() if _contact_clock else 0.0
	for particle in _particles:
		if not particle.sprite.visible:
			continue
		if _contact_clock:
			# Keep the particle off screen until the interpolated foot reaches
			# the pose that emitted it. The sprite stays active in the pool.
			var pending := render_tick < particle.contact_tick
			if pending != particle.draw_pending:
				particle.draw_pending = pending
				particle.sprite.layers = 0 if pending else 1
			var age_ticks := render_tick - particle.contact_tick
			if not pending and particle.awaiting_ground_draw:
				# A late first frame still shows the start of the ground impact.
				particle.awaiting_ground_draw = false
				particle.presentation_delay_ticks = maxf(age_ticks - 1.0, 0.0)
			particle.age = maxf(age_ticks - particle.presentation_delay_ticks, 0.0) * step
		else:
			particle.age += delta
		if particle.age >= particle.duration:
			particle.sprite.hide()
			continue
		var progress := particle.age / particle.duration
		if particle.debris_drag > 0.0:
			if particle.debris_radius > 0.0:
				var interval := particle.debris_age - particle.debris_previous_age
				var weight := clampf((particle.age - particle.debris_previous_age) / interval, 0.0, 1.0) if interval > 0.0 else 1.0
				particle.sprite.global_position = particle.debris_previous.lerp(particle.debris_position, weight)
			else:
				var offset := _source_debris_offset(particle.velocity, particle.debris_drag, particle.age)
				particle.sprite.global_position = particle.origin + offset
				if particle.sprite.material_override != null:
					var midpoint := _source_debris_offset(particle.velocity, particle.debris_drag, particle.age * 0.5)
					particle.cover_material.set_shader_parameter(&"arc_midpoint", particle.origin + midpoint)
			particle.sprite.modulate.a = 1.0 - smoothstep(0.8, 1.0, progress)
			active = true
			continue
		if particle.landing_tick >= 0:
			_update_source_landing(particle)
			active = true
			continue
		if particle.run_drag > 0.0:
			# Sample the damped rise from the foot-contact clock.
			var height := source_step_height(particle.age, particle.run_drag)
			particle.sprite.global_position = particle.origin + Vector3.UP * height
			particle.sprite.modulate.a = _sample_curve(_run_alpha, progress / _run_alpha_duration)
			active = true
			continue
		particle.sprite.global_position = particle.origin + particle.velocity * particle.age * (1.0 - 0.4 * progress)
		particle.sprite.scale = Vector3.ONE * (1.0 + 0.35 * progress)
		particle.sprite.modulate.a = particle.opacity * (1.0 - smoothstep(0.12, 1.0, progress))
		active = true
	if _landing_batch != null:
		_sync_landing_batch()
	set_process(active)

func clear() -> void:
	_heavy_landing_frame = -1
	_burst_frame = -1
	set_physics_process(false)
	for particle in _particles:
		particle.sprite.hide()
	if _landing_batch != null:
		_landing_batch.multimesh.visible_instance_count = 0
		_landing_batch.hide()
	set_process(false)
