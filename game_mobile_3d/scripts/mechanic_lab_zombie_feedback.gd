extends Node3D
## The digit silhouettes come from the external MD2 cue atlas. Timing and colors are lab settings.

const HealthBars := preload("res://scripts/mechanic_lab_health_bars.gd")
const DamageNumbers := preload("res://scripts/mechanic_lab_damage_numbers.gd")
const FILL_HOLD_SECONDS := 0.12
const FILL_DRAIN_PER_SECOND := 1.9
const NUMBER_START_SIDE_OFFSET := 0.12

var digits: Array[Texture2D]
var effects: Node3D
var bar: MeshInstance3D
var health_bars: HealthBars
var damage_numbers: DamageNumbers
var bar_slot := -1
var _health_ratio := 1.0
var _delayed_ratio := 1.0
var _delay := 0.0
var _fill_pending := false
var _health_hit_index := 0
var _serial := 0
static var _bar_mesh: QuadMesh
static var _bar_material: ShaderMaterial
static var _decimal_point: Texture2D

func _ready() -> void:
	if health_bars != null:
		bar_slot = health_bars.add_bar(self)
	else:
		_create_individual_bar()
	set_process(false)

func _create_individual_bar() -> void:
	if _bar_mesh == null:
		_bar_mesh = HealthBars.make_quad()
		_bar_material = ShaderMaterial.new()
		_bar_material.shader = HealthBars.HEALTH_SHADER
	bar = MeshInstance3D.new()
	bar.name = "OverheadHealth"
	bar.mesh = _bar_mesh
	bar.material_override = _bar_material
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bar)
	bar.position.y = HealthBars.BAR_HEIGHT

func show_hit(amount: int, remaining: int, maximum: int, hit_index: int, origin: Vector3,
		splash := false, number_opacity := 1.0, splash_anchor := Vector3.INF, short_number := false) -> void:
	var latest := hit_index > _health_hit_index
	show_hit_health(remaining, maximum, hit_index)
	if latest and not splash and health_bars != null:
		health_bars.mark_direct_hit(self if remaining > 0 else null)
	_spawn_number(amount, origin, splash or short_number, number_opacity, splash_anchor)

func show_hit_health(remaining: int, maximum: int, hit_index: int) -> void:
	# A projectile can present a newer hit while a melee pose is still in flight.
	if hit_index <= _health_hit_index:
		return
	_health_hit_index = hit_index
	_health_ratio = float(remaining) / maximum
	if remaining <= 0:
		_remove_batched_bar()
		if bar != null:
			bar.hide()
	else:
		_update_bar_fill()
	_delay = FILL_HOLD_SECONDS
	_fill_pending = remaining > 0 and bar_slot >= 0
	set_process(remaining > 0)

func _process(delta: float) -> void:
	if _fill_pending:
		# The first displayed hit already has the new red fill. Do not
		# charge time before the hit to the yellow fill's hold.
		_fill_pending = false
		return
	var drain_time := maxf(0.0, delta - _delay) if bar_slot >= 0 else delta
	_delay = maxf(0.0, _delay - delta)
	if _delay > 0.0:
		return
	_delayed_ratio = move_toward(_delayed_ratio, _health_ratio, drain_time * FILL_DRAIN_PER_SECOND)
	_update_bar_fill()
	if is_equal_approx(_delayed_ratio, _health_ratio):
		set_process(false)

func _update_bar_fill() -> void:
	if bar_slot >= 0:
		health_bars.set_bar_health(bar_slot, _health_ratio, _delayed_ratio)
	elif bar != null:
		bar.set_instance_shader_parameter("health_ratio", _health_ratio)
		bar.set_instance_shader_parameter("delayed_ratio", _delayed_ratio)

func _exit_tree() -> void:
	_remove_batched_bar()

func _remove_batched_bar() -> void:
	if bar_slot >= 0 and is_instance_valid(health_bars):
		health_bars.remove_bar(bar_slot)
		bar_slot = -1

func damage_number_origin() -> Vector3:
	return global_position + Vector3.UP * 2.40

func _spawn_number(amount: int, origin: Vector3, splash: bool, opacity: float, splash_anchor: Vector3) -> void:
	var camera := get_viewport().get_camera_3d()
	var side := camera.global_basis.x if camera != null else Vector3.RIGHT
	var lateral := side * (1.0 if _serial % 2 == 0 else -1.0)
	_serial += 1
	if damage_numbers != null:
		damage_numbers.add_number(amount, origin, lateral, splash, opacity, splash_anchor)
	else:
		spawn_number(amount, digits, effects, origin, lateral, Color(1.0, 1.0, 1.0, opacity))

static func make_number_glyph(texture: Texture2D, tint: Color, draw_priority: int) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = texture
	sprite.modulate = tint
	sprite.pixel_size = DamageNumbers.NUMBER_PIXEL_SIZE
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.render_priority = draw_priority
	return sprite

static func amount_text(amount: float) -> String:
	return str(int(amount)) if amount == floorf(amount) else String.num(amount, 1)

static func spawn_number(amount: float, glyphs: Array[Texture2D], parent: Node3D,
		origin: Vector3, lateral: Vector3, tint: Color = Color.WHITE, draw_priority := 1,
		pixel_size := DamageNumbers.NUMBER_PIXEL_SIZE) -> Tween:
	if glyphs.size() != DamageNumbers.DIGIT_COUNT:
		return null
	var number := Node3D.new()
	number.name = "DamageNumber"
	number.set_meta("amount", amount)
	var text := amount_text(amount)
	var sprites: Array[Sprite3D] = []
	for i in text.length():
		var dot := text[i] == "."
		var sprite := make_number_glyph(glyphs[0 if dot else text.unicode_at(i) - 48], tint, draw_priority)
		if dot:
			if _decimal_point == null:
				var mark := Image.create(7, 7, false, Image.FORMAT_RGBA8)
				mark.fill(Color.BLACK)
				mark.fill_rect(Rect2i(1, 1, 5, 5), Color.WHITE)
				_decimal_point = ImageTexture.create_from_image(mark)
			sprite.texture = _decimal_point
			sprite.offset.y = -9.0
		sprite.pixel_size = pixel_size
		sprite.offset.x = (i - (text.length() - 1) * 0.5) * DamageNumbers.DIGIT_ADVANCE
		number.add_child(sprite)
		sprites.append(sprite)
	parent.add_child(number, true)
	number.global_position = origin + lateral * NUMBER_START_SIDE_OFFSET
	number.scale = Vector3.ONE * 0.85
	var tween := number.create_tween().set_parallel()
	tween.tween_property(number, "global_position", number.global_position + Vector3.UP * 0.74 + lateral * 0.32,
		DamageNumbers.NUMBER_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(number, "scale", Vector3.ONE * 1.13,
		DamageNumbers.POP_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for sprite in sprites:
		tween.tween_property(sprite, "modulate:a", 0.0, DamageNumbers.FADE_DURATION).set_delay(
			DamageNumbers.NUMBER_DURATION - DamageNumbers.FADE_DURATION)
	tween.chain().tween_callback(number.queue_free)
	return tween

static func load_digits(path: String) -> Array[Texture2D]:
	const DIGIT_SIZE := DamageNumbers.DIGIT_SIZE
	var textures: Array[Texture2D] = []
	var atlas := Image.load_from_file(path)
	if atlas == null or atlas.get_size() != Vector2i(DamageNumbers.DIGIT_COUNT * DIGIT_SIZE, DIGIT_SIZE):
		return textures
	for digit in DamageNumbers.DIGIT_COUNT:
		var image := atlas.get_region(Rect2i(digit * DIGIT_SIZE, 0, DIGIT_SIZE, DIGIT_SIZE))
		for y in DIGIT_SIZE:
			for x in DIGIT_SIZE:
				var masks := image.get_pixel(x, y)
				if masks.a < 0.5:
					image.set_pixel(x, y, Color.TRANSPARENT)
				elif masks.r > masks.g:
					image.set_pixel(x, y, Color(1.0, 0.97, 0.80))
				else:
					image.set_pixel(x, y, Color(0.10, 0.038, 0.023))
		textures.append(ImageTexture.create_from_image(image))
	return textures
