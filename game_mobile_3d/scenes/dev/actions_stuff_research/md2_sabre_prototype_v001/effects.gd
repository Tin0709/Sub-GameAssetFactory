extends Node3D
## A bounded ribbon follows the actual exported blade markers. These authored
## gates describe fast motion only; whiffs do not spawn fake damage or hitstop.
const EffectSource := preload("res://scripts/mechanic_lab_effect_source.gd")
const RIBBON_SHADER := preload("res://materials/mechanic_lab_sabre_ribbon.gdshader")
const SLASH_TEXTURE := "extracted/2026-10-25 19-26-25/Game/Spicewood/FX/Combat/Materials/T_Slash_Grayscale.png"
const SLASH_TEXTURE_SHA256 := "bd5d52c41304562f1f4108aa5fc564f09d0e23766fd489a2d45ae8c30a7e11a5"
const MAX_SAMPLES:=28
const PARTICLE_CAPACITY:=48
const MAX_PARTICLE_HISTORY:=16
const SPARK_GRAVITY := Vector3(0.0, -1.8, 0.0)
const GROUND_SPARK_SIZE := Vector2(0.035, 0.07)
const RIBBON_U := [0.0, 1.0, 1.0, 0.0, 1.0, 0.0]
const RIBBON_SAMPLE := [0, 0, 1, 0, 1, 1]
const RIBBON_LIFETIME := 0.14
const NEON_ARC_CENTER := 0.64
const NEON_ARC_END_RADIUS := 0.20
const NEON_ARC_UV_OFFSET := 2.0
const NEON_ARC_ANGULAR_STEP := PI / 36.0
const COVER_EDGE_STEPS := 6
const RIBBON_TINT := Color(1.0, 0.73, 0.23)
const RIBBON_EDGE_TINT := Color(1.0, 0.97, 0.82)
signal blade_sparks_born(point: Vector3)

enum RibbonStrip { STANDARD, ROUNDED, THRUST }

var samples:Array[Dictionary]=[]
var particles:Array[Dictionary]=[]
var clock:=0.
var serial:=-1
var bursts:=0
var ribbon:MeshInstance3D
var capture_ribbon_strips := false
var presented_ribbon_vertices := PackedVector3Array()
var presented_ribbon_styles := PackedByteArray()
var sparks:MultiMeshInstance3D
var enabled:=true
var blade_trail_enabled := true
var neon_combat := false
var ribbon_has_cover := false
var rounded_ribbon_clearance: Callable
var trail_end_fraction: Callable
var presented_blade_fraction: Callable
var ribbon_sample_capacity := MAX_SAMPLES
var interpolate_ground_trail_edges := false
var smooth_ribbon_opacity := false
var align_ribbon_head := false
var spark_duration_scale := 1.0
var thrust_glint_half_height := 0.20
var intensity:=.75
var _mesh:=ImmediateMesh.new()
var _rng:=RandomNumberGenerator.new()
var _undrawn_landing_sparks: Dictionary[int, Vector3] = {}
var _trim_spark_draw_range := false
var _spark_empty_since := INF
var _spark_draw_layers := 1
var _was_active:=false
var _ribbon_section := 0
var _ribbon_lifetime := RIBBON_LIFETIME
var _ribbon_opacity_scale := 1.0
var _ribbon_tint := RIBBON_TINT
var _ribbon_edge_tint := RIBBON_EDGE_TINT
var _thrust_glint_started := INF
var _previous_base := Vector3.ZERO
var _previous_tip:=Vector3.ZERO
var _ribbon_cover_actor: Node3D
var _cover_origin := Vector2.ZERO
var _previous_cover_origin := Vector2.ZERO

func _ready()->void:
	_rng.seed=2761026
	ribbon=MeshInstance3D.new();ribbon.name="BoundedBladeRibbon";ribbon.mesh=_mesh;add_child(ribbon)
	var material:=StandardMaterial3D.new();material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo=true;material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.no_depth_test=false;ribbon.material_override=material;ribbon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spark_mesh:=QuadMesh.new();spark_mesh.size=GROUND_SPARK_SIZE
	var spark_material:=StandardMaterial3D.new();spark_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_material.vertex_color_use_as_albedo=true;spark_material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED;spark_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	spark_mesh.material=spark_material
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_colors=true;mm.mesh=spark_mesh;mm.instance_count=PARTICLE_CAPACITY
	sparks=MultiMeshInstance3D.new();sparks.name="BoundedArcSparks";sparks.multimesh=mm;sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(sparks)
	for i in PARTICLE_CAPACITY:
		particles.append({"life": 0.0, "position": Vector3.ZERO, "velocity": Vector3.ZERO,
			"duration": 0.3, "born": -INF, "expires_at": -INF, "history": []})
	reset()

func use_private_slash_material() -> void:
	var material := ShaderMaterial.new()
	material.shader = RIBBON_SHADER
	material.set_shader_parameter(&"neon_arc_band", Vector2(NEON_ARC_CENTER, NEON_ARC_END_RADIUS))
	var slash := EffectSource.load_image(SLASH_TEXTURE, SLASH_TEXTURE_SHA256, Vector2i(128, 128))
	if slash != null:
		material.set_shader_parameter(&"source_slash", ImageTexture.create_from_image(slash))
		material.set_shader_parameter(&"use_source_slash", true)
	ribbon.material_override = material

func use_historical_ribbon_cover(actor: Node3D) -> void:
	_ribbon_cover_actor = actor
	var position := actor.global_position
	_cover_origin = Vector2(position.x, position.z)
	_previous_cover_origin = _cover_origin
	var material := ribbon.material_override as ShaderMaterial
	material.set_shader_parameter(&"use_historical_cover_origin", true)

func make_ribbon_pipeline_sample() -> MeshInstance3D:
	var source := ribbon.material_override as ShaderMaterial
	if source == null:
		return null
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	# A single triangle supplies the same vertex attributes as the live ribbon.
	for point: Vector3 in [Vector3.ZERO, Vector3.RIGHT * 0.6, Vector3.UP * 0.6]:
		mesh.surface_set_color(Color.WHITE)
		mesh.surface_set_uv(Vector2(point.x, point.y))
		if _ribbon_cover_actor != null:
			mesh.surface_set_uv2(Vector2.ZERO)
		mesh.surface_add_vertex(point)
	mesh.surface_end()
	var sample := MeshInstance3D.new()
	sample.name = "BladeRibbonPipelineSample"
	sample.mesh = mesh
	var material := source.duplicate() as ShaderMaterial
	material.set_shader_parameter(&"opacity_scale", 0.0)
	sample.material_override = material
	return sample

func use_spark_cover(material: ShaderMaterial, trim_draw_range := false) -> void:
	var batch := sparks.multimesh
	if not _trim_spark_draw_range:
		_spark_draw_layers = sparks.layers
	batch.instance_count = 0
	batch.use_custom_data = true
	batch.instance_count = PARTICLE_CAPACITY
	batch.visible_instance_count = -1
	sparks.material_override = material
	_trim_spark_draw_range = trim_draw_range
	if _trim_spark_draw_range:
		_spark_empty_since = INF
		_present_sparks(clock, true)
	else:
		batch.custom_aabb = AABB()
		sparks.layers = _spark_draw_layers

func sample(delta:float,active:bool,base:Vector3,tip:Vector3,attack_serial:int,edge_age:float=-1.0,style:Dictionary={})->void:
	clock+=delta
	if _ribbon_cover_actor != null:
		var position := _ribbon_cover_actor.global_position
		_cover_origin = Vector2(position.x, position.z)
	if not enabled or not blade_trail_enabled:active=false
	if active:
		if serial != attack_serial:
			samples.clear()
			serial = attack_serial
			_was_active = false
			_ribbon_section = 0
		if not _was_active:
			_ribbon_section += 1
			_ribbon_lifetime = style.get("lifetime", RIBBON_LIFETIME)
			_ribbon_opacity_scale = style.get("opacity_scale", 1.0)
			_ribbon_tint = style.get("tint", RIBBON_TINT)
			_ribbon_edge_tint = _ribbon_tint.lerp(Color.WHITE, 0.74) if style.has("tint") else RIBBON_EDGE_TINT
			_set_ribbon_style(style)
			_thrust_glint_started = clock - clampf(edge_age, 0.0, delta) if style.get("thrust_glint", false) else INF
			_sample_trail_edge(delta, edge_age, base, tip)
		var point := _trail_sample(base, tip, clock, _cover_origin)
		if _was_active and trail_end_fraction.is_valid() and not samples.is_empty():
			var previous: Dictionary = samples.back()
			var was_visible: bool = previous.tip_u > 0.0
			if previous.section == point.section and was_visible != (point.tip_u > 0.0):
				_sample_cover_edge(previous.time, was_visible, base, tip)
		if not _was_active and _ribbon_section == 1 and point.tip_u == 1.0:
			_burst(tip,tip-_previous_tip)
		samples.append(point)
	elif _was_active and serial == attack_serial and enabled and blade_trail_enabled:
		_sample_trail_edge(delta, edge_age, base, tip)
	while samples.size() > ribbon_sample_capacity:
		samples.pop_front()
	var display_lag:=1./maxf(1.,Engine.physics_ticks_per_second)
	while not samples.is_empty() and clock-float(samples[0].time)>float(samples[0].lifetime)+display_lag:samples.pop_front()
	for particle:Dictionary in particles:
		if float(particle.life)>0.:
			_advance_spark(particle, delta)
		if particle.life > 0.0 or clock <= float(particle.expires_at) + display_lag:
			var history:Array=particle.history
			history.append({"time":clock,"position":particle.position,"life":particle.life})
			while history.size()>2 and clock-float(history[1].time)>display_lag+1./120.:history.pop_front()
			while history.size()>MAX_PARTICLE_HISTORY:history.pop_front()
	_was_active=active;_previous_base=base;_previous_tip=tip
	_previous_cover_origin = _cover_origin

func _sample_cover_edge(previous_time: float, was_visible: bool, base: Vector3, tip: Vector3) -> void:
	# End or resume the strip as close as possible to the edge of cover.
	var visible_weight := 0.0 if was_visible else 1.0
	var hidden_weight := 1.0 - visible_weight
	var edge: Dictionary = {}
	for _step in COVER_EDGE_STEPS:
		var weight := (hidden_weight + visible_weight) * 0.5
		var point := _trail_sample(_previous_base.lerp(base, weight), _previous_tip.lerp(tip, weight),
			lerpf(previous_time, clock, weight), _previous_cover_origin.lerp(_cover_origin, weight))
		if point.tip_u > 0.0:
			visible_weight = weight
			edge = point
		else:
			hidden_weight = weight
	if not edge.is_empty():
		samples.append(edge)

func _sample_trail_edge(delta: float, edge_age: float, base: Vector3, tip: Vector3) -> void:
	# Near a tick boundary the regular pose on that edge may be inactive.
	# Deduplicate actual samples instead of discarding all near-edge cues.
	const TIME_EPSILON := 0.000000001
	if edge_age < 0.0 or edge_age > delta + TIME_EPSILON or clock <= delta:
		return
	var elapsed := minf(edge_age, delta)
	var edge_time := clock - elapsed
	if (not _was_active and elapsed <= TIME_EPSILON) \
			or (not samples.is_empty() and edge_time <= float(samples[-1].time) + TIME_EPSILON):
		return
	var weight := 1.0 - elapsed / delta
	samples.append(_trail_sample(_previous_base.lerp(base, weight), _previous_tip.lerp(tip, weight),
		edge_time, _previous_cover_origin.lerp(_cover_origin, weight)))

func _trail_sample(base: Vector3, tip: Vector3, time: float, origin: Vector2) -> Dictionary:
	var tip_u := float(trail_end_fraction.call(base, tip)) if trail_end_fraction.is_valid() else 1.0
	var end := tip if tip_u == 1.0 else base.lerp(tip, tip_u)
	var point := {"base": base, "tip": end, "tip_u": tip_u, "time": time, "section": _ribbon_section,
		"lifetime": _ribbon_lifetime, "opacity_scale": _ribbon_opacity_scale,
		"tint": _ribbon_tint, "edge_tint": _ribbon_edge_tint,
		"thrust_glint_started": _thrust_glint_started}
	if _ribbon_cover_actor != null:
		point.cover_origin = origin
	return point

func _burst(point: Vector3, direction: Vector3, publish_sample := false, sample_time := -1.0,
		landing := false, launch_basis := Basis.IDENTITY) -> void:
	bursts+=1;var added:=0
	var born := clock if sample_time < 0.0 else minf(sample_time, clock)
	var age := clock - born
	for index in particles.size():
		var particle := particles[index]
		if _undrawn_landing_sparks.has(index) or particle.life > 0.0 \
				or clock < float(particle.expires_at) + 1.0 / maxf(1.0, Engine.physics_ticks_per_second):
			continue
		var duration:=_rng.randf_range(.13,.3)
		particle.position=point;particle.velocity=direction.normalized()*_rng.randf_range(.2,.8)+Vector3(_rng.randf_range(-.7,.7),_rng.randf_range(.1,.7),_rng.randf_range(-.7,.7))
		particle.origin = point
		particle.landing = landing
		if landing:
			particle.velocity = launch_basis * Vector3(particle.velocity)
			_undrawn_landing_sparks[index] = particle.velocity
		particle.duration=duration;particle.life=duration;particle.born=born;particle.history.clear();added+=1
		particle.expires_at = born + duration
		if publish_sample:
			particle.history.append({"time":born,"position":point,"life":duration})
		if age > 0.0:
			_advance_spark(particle, age)
			if publish_sample:
				particle.history.append({"time":clock,"position":particle.position,"life":particle.life})
		if added>=8:break
	if added > 0:
		_spark_empty_since = INF
		if not landing:
			blade_sparks_born.emit(point)
func contact(point: Vector3, direction: Vector3, publish_sample := false, sample_time := -1.0) -> void:
	if enabled:
		_burst(point, direction, publish_sample, sample_time)
func landing_contact(point: Vector3, sample_time: float, normal := Vector3.UP) -> void:
	if enabled:
		_burst(point, Vector3.UP, true, sample_time, true, Basis(Quaternion(Vector3.UP, normal)))

func _advance_spark(particle: Dictionary, delta: float) -> void:
	var step := delta / spark_duration_scale
	var life: float = particle.life
	particle.life = maxf(0.0, life - step)
	particle.velocity += SPARK_GRAVITY * step
	particle.position += particle.velocity * step
	# History is indexed in display seconds, even when the particles age
	# at a different speed. Retain the last sample for interpolation.
	particle.expires_at += minf(life, step) * (spark_duration_scale - 1.0)

func _present_landing_sparks(display_clock: float) -> void:
	if _undrawn_landing_sparks.is_empty():
		return
	var step := 1.0 / maxf(1.0, Engine.physics_ticks_per_second)
	for index: int in _undrawn_landing_sparks.keys():
		var particle := particles[index]
		var age := display_clock - float(particle.born)
		if age < 0.0:
			continue
		var initial_velocity := _undrawn_landing_sparks[index]
		_undrawn_landing_sparks.erase(index)
		if age <= step or not enabled:
			continue
		# Match the wave and dust on a late first frame. Reuse the original
		# launch, including its RNG sample, and resume from the visible pose.
		particle.born = display_clock - step
		particle.expires_at = particle.born + particle.duration
		particle.position = particle.origin
		particle.velocity = initial_velocity
		particle.life = particle.duration
		var history: Array = particle.history
		history.clear()
		history.append({"time": particle.born, "position": particle.position, "life": particle.life})
		_advance_spark(particle, step)
		history.append({"time": display_clock, "position": particle.position, "life": particle.life})
		if clock > display_clock:
			_advance_spark(particle, clock - display_clock)
			history.append({"time": clock, "position": particle.position, "life": particle.life})

func samples_at(display_time: float, blade_base: Variant = null, blade_tip: Variant = null) -> Array:
	var result: Array = []
	for point: Dictionary in samples:
		if display_time - float(point.time) > float(point.lifetime):
			continue
		if float(point.time) <= display_time:
			result.append(point)
			continue
		if result.is_empty():
			break
		var previous: Dictionary = result.back()
		if previous.section != point.section or previous.tip_u <= 0.0 or point.tip_u <= 0.0:
			break
		var elapsed := display_time - float(previous.time)
		if elapsed <= 0.0 and not align_ribbon_head:
			break
		var weight := clampf(elapsed / maxf(0.000001, float(point.time) - float(previous.time)), 0.0, 1.0)
		var previous_base: Vector3 = previous.base
		var previous_tip: Vector3 = previous.tip
		var base := previous_base.lerp(point.base, weight)
		var tip := previous_tip.lerp(point.tip, weight)
		# Clear spans can use the presented markers directly. Covered spans need a cut at the displayed pose.
		var full_span: bool = previous.tip_u == 1.0 and point.tip_u == 1.0
		var head_base: Vector3 = blade_base if full_span and blade_base != null else base
		var head_tip: Vector3 = blade_tip if full_span and blade_tip != null else tip
		var head_u := lerpf(previous.tip_u, point.tip_u, weight)
		var origin := Vector2.ZERO
		if _ribbon_cover_actor != null:
			origin = Vector2(previous.cover_origin).lerp(point.cover_origin, weight)
		var can_clip_pose := align_ribbon_head and _ribbon_cover_actor != null and presented_blade_fraction.is_valid()
		var exact_cover := false
		if can_clip_pose and (not full_span or ribbon_has_cover) and blade_base != null and blade_tip != null:
			var fraction := float(presented_blade_fraction.call(blade_base, blade_tip, origin))
			if fraction >= 0.0 and (not full_span or fraction < 1.0):
				exact_cover = true
				head_base = blade_base
				head_tip = head_base.lerp(blade_tip, fraction)
				head_u = fraction
		if align_ribbon_head and (head_base != base or head_tip != tip or exact_cover):
			# At the start both ends meet at the displayed blade. Ease the previous
			# end back to its stored pose as the new segment grows.
			var adjusted := previous.duplicate()
			adjusted.base = previous_base + (head_base - base) * (1.0 - weight)
			adjusted.tip = previous_tip + (head_tip - tip) * (1.0 - weight)
			if exact_cover:
				adjusted.tip_u = lerpf(head_u, previous.tip_u, weight)
			# Even two clear stored poses can move this adjusted segment into a wall.
			if elapsed > 0.0 and can_clip_pose and (ribbon_has_cover or exact_cover):
				var fraction := float(presented_blade_fraction.call(adjusted.base, adjusted.tip, previous.cover_origin))
				if fraction >= 0.0 and fraction < 1.0:
					adjusted.tip = Vector3(adjusted.base).lerp(adjusted.tip, fraction)
					adjusted.tip_u *= fraction
			result[-1] = adjusted
		if elapsed > 0.0:
			var head := {
				"base": head_base, "tip": head_tip,
				"tip_u": head_u, "time": display_time,
				"section": point.section,
				"lifetime": point.lifetime, "opacity_scale": point.opacity_scale,
				"tint": point.tint, "edge_tint": point.edge_tint,
				"thrust_glint_started": point.thrust_glint_started,
			}
			if _ribbon_cover_actor != null:
				head.cover_origin = origin
			result.append(head)
		break
	return result
func particle_at(index:int,display_time:float)->Dictionary:
	var particle:Dictionary=particles[index];var history:Array=particle.history
	if history.is_empty() or display_time<float(history[0].time):return {"position":particle.position,"life":0.}
	var previous:Dictionary=history[0]
	for state:Dictionary in history:
		if float(state.time)<=display_time:previous=state
		else:
			var weight:=clampf((display_time-float(previous.time))/maxf(.000001,float(state.time)-float(previous.time)),0.,1.)
			return {"position":Vector3(previous.position).lerp(state.position,weight),"life":lerpf(previous.life,state.life,weight)}
	return {"position":previous.position,"life":previous.life}
func present(display_time:float=-1.,blade_base:Variant=null,blade_tip:Variant=null)->void:
	var time:=clock if display_time<0. else minf(display_time,clock)
	var shown: Array = samples if display_time < 0.0 else samples_at(time, blade_base, blade_tip)
	var rounded_spans: Array[Dictionary] = []
	var distances := PackedVector2Array()
	if neon_combat and shown.size() > 1:
		rounded_spans = _rounded_ribbon_spans(shown)
		distances = _ribbon_end_distances(shown, rounded_spans)
	_mesh.clear_surfaces()
	if capture_ribbon_strips:
		presented_ribbon_vertices.clear()
		presented_ribbon_styles.clear()
	var has_surface := false
	for i in range(1, shown.size()):
		var a: Dictionary = shown[i - 1]
		var b: Dictionary = shown[i]
		if not _ribbon_samples_join(a, b):
			continue
		if not has_surface:
			_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			has_surface = true
		var age_a := clampf((time - float(a.time)) / float(a.lifetime), 0.0, 1.0)
		var age_b := clampf((time - float(b.time)) / float(b.lifetime), 0.0, 1.0)
		var ages := Vector2(age_a, age_b)
		# Each sample keeps the same opacity on the quads that meet at it.
		var alpha_scale := intensity * 0.58 * float(a.opacity_scale)
		var opacity := Vector2(1.0 - age_a, 1.0 - (age_b if smooth_ribbon_opacity else age_a)) * alpha_scale
		if rounded_spans.is_empty() or rounded_spans[i].is_empty():
			_add_ribbon_span(a, b, a, ages, opacity)
		else:
			_add_rounded_span(rounded_spans[i], ages, opacity, a.tint, distances[i - 1], distances[i])
	if not shown.is_empty():
		var latest: Dictionary = shown[-1]
		if is_finite(float(latest.thrust_glint_started)):
			var glint_age := time - float(latest.thrust_glint_started)
			var envelope := smoothstep(0.0, 0.022, glint_age) * (1.0 - smoothstep(0.042, 0.113, glint_age))
			var exposed := smoothstep(0.60, 0.92, float(latest.tip_u))
			var opacity := intensity * envelope * exposed
			if opacity > 0.01:
				# The tip can clear cover before a second ribbon sample is visible.
				if not has_surface:
					_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
					has_surface = true
				_add_thrust_glint(latest, opacity)
	if has_surface:
		_mesh.surface_end()
	_present_landing_sparks(time)
	_present_sparks(time, display_time < 0.0)

func _present_sparks(time: float, use_current_state: bool) -> void:
	var spark_batch := sparks.multimesh
	var previous_slots := spark_batch.visible_instance_count
	if _trim_spark_draw_range and time >= _spark_empty_since and previous_slots == 0:
		return
	var cover_enabled := spark_batch.use_custom_data
	var visible_slots := 0
	var bounds := AABB()
	for i in particles.size():
		var particle:Dictionary=particles[i]
		var shown_particle:Dictionary=particle if use_current_state else particle_at(i,time)
		var fade:=float(shown_particle.life)/float(particle.duration)
		var opacity := fade * intensity if enabled else 0.0
		if _trim_spark_draw_range and previous_slots >= 0 and i >= previous_slots and opacity <= 0.0:
			# Slots outside the previous draw range already have zero alpha.
			continue
		var scale:=Vector3.ONE*(maxf(.001,fade) if enabled else .001)
		var position:Vector3=shown_particle.position
		spark_batch.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(scale),position))
		spark_batch.set_instance_color(i,Color(1.,.87,.4,opacity))
		if cover_enabled and fade > 0.0:
			# Use the shown position so cover follows the interpolated particle.
			var offset := sparks.global_basis * (position - Vector3(particle.origin))
			spark_batch.set_instance_custom_data(i, Color(offset.x, offset.y, offset.z, 0.0 if particle.landing else 1.0))
		if opacity > 0.0:
			if _trim_spark_draw_range:
				bounds = AABB(position, Vector3.ZERO) if visible_slots == 0 else bounds.expand(position)
			visible_slots = i + 1
	if _trim_spark_draw_range:
		# The Lab flips this pool back on for a burst. Supply bounds for the
		# full-sized quads before exposing its instances and render layer.
		var margin := GROUND_SPARK_SIZE.length() * 0.5 + 0.001
		spark_batch.custom_aabb = bounds.grow(margin) if visible_slots > 0 else AABB()
		# Keep pool indices stable and submit only through the last visible slot.
		if previous_slots != visible_slots:
			spark_batch.visible_instance_count = visible_slots
		var layers := _spark_draw_layers if visible_slots > 0 else 0
		if sparks.layers != layers:
			sparks.layers = layers
		if visible_slots == 0 and not _has_more_spark_samples():
			_spark_empty_since = time

func _has_more_spark_samples() -> bool:
	if not _undrawn_landing_sparks.is_empty():
		return true
	for particle: Dictionary in particles:
		var history: Array = particle.history
		if particle.life > 0.0 or (not history.is_empty() and history.back().life > 0.0):
			return true
	return false

static func _ribbon_samples_join(a: Dictionary, b: Dictionary) -> bool:
	return a.section == b.section and a.tip_u > 0.0 and b.tip_u > 0.0

func _rounded_ribbon_spans(shown: Array) -> Array[Dictionary]:
	var circle := _ribbon_circle(shown)
	var clear_run := _clear_rounded_run(shown, circle) if ribbon_has_cover else []
	var spans: Array[Dictionary] = []
	spans.resize(shown.size())
	for i in range(1, shown.size()):
		var a: Dictionary = shown[i - 1]
		var b: Dictionary = shown[i]
		if a.tip_u != 1.0 or b.tip_u != 1.0 or not _ribbon_samples_join(a, b):
			continue
		var points: PackedVector3Array
		if not clear_run.is_empty():
			points = clear_run[i]
		else:
			var before: Dictionary = shown[i - 2] if not ribbon_has_cover and i >= 2 else {}
			var after: Dictionary = shown[i + 1] if not ribbon_has_cover and i + 1 < shown.size() else {}
			points = _rounded_span_points(a, b, before, after, {} if ribbon_has_cover else circle)
			if ribbon_has_cover and not _rounded_points_clear(points, a, b):
				continue
		var distance_along := PackedFloat32Array()
		distance_along.resize(points.size() >> 1)
		var center := points[0].lerp(points[1], NEON_ARC_CENTER)
		var length := 0.0
		for row in range(2, points.size(), 2):
			var next_center := points[row].lerp(points[row + 1], NEON_ARC_CENTER)
			length += center.distance_to(next_center)
			distance_along[row >> 1] = length
			center = next_center
		spans[i] = {"points": points, "distance_along": distance_along}
	return spans

func _ribbon_center(pose: Dictionary) -> Vector3:
	return Vector3(pose.base).lerp(displayed_ribbon_tip(pose), NEON_ARC_CENTER)

func _ribbon_end_distances(shown: Array, spans: Array[Dictionary]) -> PackedVector2Array:
	var distances := PackedVector2Array()
	distances.resize(shown.size())
	var previous_center := Vector3.ZERO
	for i in shown.size():
		var sample: Dictionary = shown[i]
		var center := _ribbon_center(sample)
		if i > 0 and _ribbon_samples_join(shown[i - 1], sample):
			var span := spans[i]
			var length := previous_center.distance_to(center) if span.is_empty() else float(span.distance_along[-1])
			distances[i] = Vector2(distances[i - 1].x + length, 0.0)
		previous_center = center
	for i in range(shown.size() - 2, -1, -1):
		if _ribbon_samples_join(shown[i], shown[i + 1]):
			distances[i] = Vector2(distances[i].x, distances[i + 1].x + distances[i + 1].y - distances[i].x)
	return distances

func _ribbon_circle(shown: Array) -> Dictionary:
	if shown.size() < 3:
		return {}
	var start := _ribbon_center(shown[0])
	var chord := _ribbon_center(shown[-1]) - start
	var length := chord.length()
	if length < 0.35:
		return {}
	var along := chord / length
	var outward := Vector3.ZERO
	var centers := PackedVector3Array()
	var furthest := 0.0
	var backtrack := 0.0
	for i in shown.size():
		var pose: Dictionary = shown[i]
		if pose.tip_u != 1.0 or (i > 0 and not _ribbon_samples_join(shown[i - 1], pose)):
			return {}
		var offset := _ribbon_center(pose) - start
		var distance := offset.dot(along)
		furthest = maxf(furthest, distance)
		backtrack = maxf(backtrack, furthest - distance)
		var lateral := offset - along * distance
		if lateral.length_squared() > outward.length_squared():
			outward = lateral
		centers.append(lateral)
	var bow := outward.length()
	if bow < 0.065 * length:
		return {}
	outward /= bow
	var off_plane := 0.0
	for lateral in centers:
		var height := lateral.dot(outward)
		off_plane = maxf(off_plane, (lateral - outward * maxf(0.0, height)).length())
	# Ease in as a coherent sweep forms. Loops and reversing/corkscrew poses
	# keep their original curved trail instead of folding across its chord.
	var ratio := bow / length
	var weight := smoothstep(0.35, 1.25, length) * smoothstep(0.065, 0.145, ratio)
	weight *= 1.0 - smoothstep(0.38, 0.48, ratio)
	weight *= 1.0 - smoothstep(0.015, 0.095, backtrack / length)
	weight *= 1.0 - smoothstep(0.04, 0.12, off_plane / length)
	if weight <= 0.0:
		return {}
	var sagitta := clampf(ratio * 1.38, 0.28, 0.43) * length
	var half_chord := length * 0.5
	var center_height := (sagitta * sagitta - half_chord * half_chord) / (2.0 * sagitta)
	var radius := sagitta - center_height
	return {"start": start, "along": along, "outward": outward, "length": length,
		"center_height": center_height, "radius_squared": radius * radius, "weight": weight}

func _rounded_span_points(a: Dictionary, b: Dictionary, before: Dictionary, after: Dictionary,
		circle: Dictionary) -> PackedVector3Array:
	var base_a: Vector3 = a.base
	var base_b: Vector3 = b.base
	var span_a: Vector3 = Vector3(a.tip) - base_a
	var span_b: Vector3 = Vector3(b.tip) - base_b
	# Give the geometry more samples where the blade turns sharply.
	var half_steps := clampi(ceili(span_a.angle_to(span_b) / (2.0 * NEON_ARC_ANGULAR_STEP)), 1, 12)
	# Fillet each joint from the midpoint of the incoming sweep to the midpoint
	# of the outgoing sweep. Open ends stay on their original blade markers.
	var entry := {}
	var exit := {}
	var middle := {}
	if not before.is_empty() and before.tip_u == 1.0 and _ribbon_samples_join(before, a):
		entry = _rounded_blade_midpoint(before, a)
	if not after.is_empty() and after.tip_u == 1.0 and _ribbon_samples_join(b, after):
		exit = _rounded_blade_midpoint(b, after)
	if not entry.is_empty() or not exit.is_empty():
		middle = _rounded_blade_midpoint(a, b)
		half_steps = maxi(half_steps, 3)
	var steps := half_steps * 2
	var poses: Array[Dictionary] = [_round_blade_join(entry, a, middle, 0.5) if not entry.is_empty() else a]
	for step in range(1, steps + 1):
		var progress := float(step) / steps
		var next := b
		if progress <= 0.5 and not entry.is_empty():
			next = _round_blade_join(entry, a, middle, progress + 0.5)
		elif progress >= 0.5 and not exit.is_empty():
			next = _round_blade_join(middle, b, exit, progress - 0.5)
		elif step < steps:
			var base := base_a.lerp(base_b, progress)
			next = {"base": base, "tip": base + span_a.slerp(span_b, progress), "tip_u": 1.0}
		poses.append(next)
	if not circle.is_empty():
		# Offset both markers together, leaving the recorded animation, the
		# blade width, and the two ends of the visible sweep intact.
		var origin: Vector3 = circle.start
		var along: Vector3 = circle.along
		var outward: Vector3 = circle.outward
		var length: float = circle.length
		for i in poses.size():
			var pose := poses[i]
			var center := _ribbon_center(pose) - origin
			var distance := center.dot(along)
			if distance <= 0.0001 or distance >= length - 0.0001:
				continue
			var x := distance - length * 0.5
			var height := float(circle.center_height) + sqrt(maxf(0.0, float(circle.radius_squared) - x * x))
			var shift := outward * clampf(height - center.dot(outward), -0.42, 0.42) * float(circle.weight)
			poses[i] = {"base": Vector3(pose.base) + shift, "tip": Vector3(pose.tip) + shift, "tip_u": 1.0}
	# The same widened blade rows drive clearance, arc length, and mesh emission.
	var points := PackedVector3Array()
	points.resize(poses.size() * 2)
	for i in poses.size():
		points[i * 2] = poses[i].base
		points[i * 2 + 1] = displayed_ribbon_tip(poses[i])
	return points

func _add_rounded_span(span: Dictionary, ages: Vector2, opacity: Vector2, tint: Color,
		distance_a: Vector2, distance_b: Vector2) -> void:
	var points: PackedVector3Array = span.points
	var lengths: PackedFloat32Array = span.distance_along
	var ages_with_offset := ages + Vector2.ONE * NEON_ARC_UV_OFFSET
	var age := ages_with_offset.x
	var color := Color(tint, opacity.x)
	var cap := _rounded_cap_distances(distance_a, points[0].distance_to(points[1]))
	for step in range(1, lengths.size()):
		var progress := float(step) / (lengths.size() - 1)
		var next_age := lerpf(ages.x, ages.y, progress) + NEON_ARC_UV_OFFSET
		var next_color := Color(tint, lerpf(opacity.x, opacity.y, progress))
		var end_distances := distance_b if step == lengths.size() - 1 \
			else distance_a + Vector2(1.0, -1.0) * lengths[step]
		var row := step * 2
		var next_cap := _rounded_cap_distances(end_distances, points[row].distance_to(points[row + 1]))
		var vertices := [points[row - 2], points[row - 1], points[row + 1],
			points[row - 2], points[row + 1], points[row]]
		if capture_ribbon_strips:
			_record_ribbon_strip(RibbonStrip.ROUNDED, vertices[0], vertices[1], vertices[2], vertices[5])
		for corner in vertices.size():
			var first: bool = RIBBON_SAMPLE[corner] == 0
			_mesh.surface_set_uv(Vector2(RIBBON_U[corner], age if first else next_age))
			_mesh.surface_set_uv2(cap if first else next_cap)
			_mesh.surface_set_color(color if first else next_color)
			_mesh.surface_add_vertex(vertices[corner])
		age = next_age
		color = next_color
		cap = next_cap

func _rounded_cap_distances(distances: Vector2, width: float) -> Vector2:
	# The end distance and the visible half-width use the same world-space radius.
	var half_width := width * NEON_ARC_END_RADIUS
	# Leave space between caps even while a swing has only just started to appear.
	var cap_length := maxf(0.001, minf(half_width, (distances.x + distances.y) * 0.48))
	# Clamp in the shader, after rasterization interpolates the distances.
	return distances / cap_length

static func _rounded_blade_midpoint(a: Dictionary, b: Dictionary) -> Dictionary:
	var base_a: Vector3 = a.base
	var base_b: Vector3 = b.base
	var base := base_a.lerp(base_b, 0.5)
	var blade := (Vector3(a.tip) - base_a).slerp(Vector3(b.tip) - base_b, 0.5)
	return {"base": base, "tip": base + blade}

static func _round_blade_join(start: Dictionary, corner: Dictionary, end: Dictionary, t: float) -> Dictionary:
	var start_base: Vector3 = start.base
	var corner_base: Vector3 = corner.base
	var end_base: Vector3 = end.base
	var base := start_base.lerp(corner_base, t).lerp(corner_base.lerp(end_base, t), t)
	var start_blade := Vector3(start.tip) - start_base
	var corner_blade := Vector3(corner.tip) - corner_base
	var end_blade := Vector3(end.tip) - end_base
	var blade := start_blade.slerp(corner_blade, t).slerp(corner_blade.slerp(end_blade, t), t)
	return {"base": base, "tip": base + blade, "tip_u": 1.0}

func _clear_rounded_run(shown: Array, circle: Dictionary) -> Array:
	if shown.size() < 3 or not rounded_ribbon_clearance.is_valid() or _ribbon_cover_actor == null:
		return []
	# Certify the complete sweep together, so both sides of a fillet use the
	# same pose. A clipped or separate section keeps the per-span cover path.
	var spans := []
	spans.resize(shown.size())
	var bounds := AABB(shown[0].base, Vector3.ZERO)
	for i in range(1, shown.size()):
		var a: Dictionary = shown[i - 1]
		var b: Dictionary = shown[i]
		if a.tip_u != 1.0 or b.tip_u != 1.0 or not _ribbon_samples_join(a, b):
			return []
		var before: Dictionary = shown[i - 2] if i >= 2 else {}
		var after: Dictionary = shown[i + 1] if i + 1 < shown.size() else {}
		var points := _rounded_span_points(a, b, before, after, circle)
		spans[i] = points
		for point in points:
			bounds = bounds.expand(point)
	for sample: Dictionary in shown:
		var origin: Vector2 = sample.cover_origin
		bounds = bounds.expand(Vector3(origin.x, bounds.position.y, origin.y))
	return spans if rounded_ribbon_clearance.call(bounds) else []

func _rounded_points_clear(points: PackedVector3Array, a: Dictionary, b: Dictionary) -> bool:
	if not rounded_ribbon_clearance.is_valid() or _ribbon_cover_actor == null:
		return false
	var bounds := AABB(a.base, Vector3.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	# The shader traces at the height of the ribbon from the historical
	# player origin. Include both ends of that horizontal origin field.
	var height := bounds.get_center().y
	for sample in [a, b]:
		var origin: Vector2 = sample.cover_origin
		bounds = bounds.expand(Vector3(origin.x, height, origin.y))
	return rounded_ribbon_clearance.call(bounds)

func _add_ribbon_span(a: Dictionary, b: Dictionary, style: Dictionary, ages: Vector2, opacity: Vector2) -> void:
	_add_ribbon_strip(a, b, 0.0, ages, style.tint, opacity, not ribbon_has_cover)
	if a.tip_u > 0.86 or b.tip_u > 0.86:
		# Keep the thinner edge strip on the steel.
		_add_ribbon_strip(a, b, 0.86, ages, style.edge_tint, opacity * 0.8, false)

func _add_ribbon_strip(a: Dictionary, b: Dictionary, inner_u: float, ages: Vector2, tint: Color,
		opacity: Vector2, extend_glow: bool) -> void:
	var inner := Vector2(minf(inner_u, a.tip_u), minf(inner_u, b.tip_u))
	var outer := Vector2(a.tip_u, b.tip_u)
	var start_a := Vector3(a.base).lerp(a.tip, inner.x / outer.x)
	var start_b := Vector3(b.base).lerp(b.tip, inner.y / outer.y)
	var tip_a: Vector3 = displayed_ribbon_tip(a) if extend_glow else a.tip
	var tip_b: Vector3 = displayed_ribbon_tip(b) if extend_glow else b.tip
	var points := [start_a, tip_a, tip_b, start_a, tip_b, start_b]
	if capture_ribbon_strips and inner.x < 0.85:
		# The narrow steel highlight normally duplicates this strip's coverage.
		_record_ribbon_strip(RibbonStrip.STANDARD, start_a, tip_a, tip_b, start_b)
	var historical_cover := _ribbon_cover_actor != null
	var extra_a := Vector2(a.cover_origin) if historical_cover else Vector2.ZERO
	var extra_b := Vector2(b.cover_origin) if historical_cover else Vector2.ZERO
	for corner in points.size():
		var sample_index: int = RIBBON_SAMPLE[corner]
		_mesh.surface_set_uv(Vector2(lerpf(inner[sample_index], outer[sample_index], RIBBON_U[corner]), ages[sample_index]))
		if historical_cover:
			_mesh.surface_set_uv2(extra_a if sample_index == 0 else extra_b)
		_mesh.surface_set_color(Color(tint, opacity[sample_index]))
		_mesh.surface_add_vertex(points[corner])

func _add_thrust_glint(point: Dictionary, opacity: float) -> void:
	# The thrust can sweep nearly zero area. Span its outer blade length
	# vertically so the accent adds no horizontal reach past the clipped tip.
	var end: Vector3 = point.tip
	var start := Vector3(point.base).lerp(end, 0.42)
	var half_height := displayed_thrust_half_height()
	if capture_ribbon_strips:
		var offset := Vector3.UP * half_height
		_record_ribbon_strip(RibbonStrip.THRUST, start - offset, start + offset, end + offset, end - offset)
	if _ribbon_cover_actor != null:
		_mesh.surface_set_uv2(point.cover_origin)
	for corner in RIBBON_SAMPLE.size():
		var along: float = float(RIBBON_SAMPLE[corner])
		var across: float = RIBBON_U[corner]
		# Negative V lets the glint share this mesh's one slash material.
		_mesh.surface_set_uv(Vector2(along, across - 1.5))
		_mesh.surface_set_color(Color(1.0, 1.0, 1.0, opacity))
		var height := (across * 2.0 - 1.0) * half_height
		_mesh.surface_add_vertex(start.lerp(end, along) + Vector3.UP * height)


func _record_ribbon_strip(style: RibbonStrip, inner_a: Vector3, outer_a: Vector3,
		outer_b: Vector3, inner_b: Vector3) -> void:
	presented_ribbon_styles.append(style)
	presented_ribbon_vertices.append(inner_a)
	presented_ribbon_vertices.append(outer_a)
	presented_ribbon_vertices.append(outer_b)
	presented_ribbon_vertices.append(inner_b)


func displayed_thrust_half_height() -> float:
	return thrust_glint_half_height * (2.35 if neon_combat else 1.0)

func displayed_ribbon_tip(sample: Dictionary) -> Vector3:
	var tip: Vector3 = sample.tip
	if not neon_combat or sample.tip_u < 0.999:
		return tip
	var base: Vector3 = sample.base
	return _extended_ribbon_tip(base, tip)

static func _extended_ribbon_tip(base: Vector3, tip: Vector3) -> Vector3:
	return tip + ((tip - base) * 0.75).limit_length(0.85)

func _set_ribbon_style(style: Dictionary) -> void:
	var material := ribbon.material_override as ShaderMaterial if ribbon != null else null
	if material != null:
		material.set_shader_parameter(&"sabre_spin_head", style.get("sabre_spin_head", false))
		material.set_shader_parameter(&"tool_spin_head", style.get("tool_spin_head", false))
		material.set_shader_parameter(&"sword_amber_tail", style.get("sword_amber_tail", false))

func clear_blade_trail() -> void:
	_set_ribbon_style({})
	samples.clear()
	_was_active = false
	_ribbon_section = 0
	serial = -1
	_mesh.clear_surfaces()
	presented_ribbon_vertices.clear()
	presented_ribbon_styles.clear()

func reset()->void:
	clear_blade_trail()
	_undrawn_landing_sparks.clear()
	_spark_empty_since = INF
	clock = 0.0
	for particle: Dictionary in particles:
		particle.life = 0.0
		particle.born = -INF
		particle.expires_at = -INF
		particle.history.clear()
	if sparks!=null:present()
