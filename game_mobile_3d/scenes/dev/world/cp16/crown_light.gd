extends RefCounted
## Keep a single small, tiled coverage mask across new and streamed crowns.
## Each opening is a few neighbouring leaves, not a per-pixel coin toss.
const SIZE := 128
var _mask: ImageTexture
var _materials: Array[ShaderMaterial] = []
var _weight := 0.

func bind(w) -> void:
	clear()
	var grove = w.valley.flora
	_materials.append(grove.canopy_mat)
	if grove.viewer:
		if grove.viewer.pine_ok: _materials.append(grove.viewer.forest.canopy)
		if grove.viewer.oak_ok: _materials.append(grove.viewer.oaks.canopy)

func set_enabled(enabled: bool, daylight := 1.) -> void:
	var amount := clampf(daylight, 0., 1.) if enabled else 0.
	if amount == _weight: return
	if amount > 0. and not _mask:
		_mask = _openings()
		for material in _materials:
			material.set_shader_parameter(&"cp16_openings", _mask)
	_weight = amount
	for material in _materials:
		material.set_shader_parameter(&"cp16_sun", amount)

var _mode:=0
var variant:=1
func window(on:bool):
	var mode:=variant if on else 0
	if _mode==mode:return
	_mode=mode
	for mat in _materials:mat.set_shader_parameter("cp16_window",mode)

func clear() -> void:
	window(false)
	set_enabled(false)
	if _mask:
		for material in _materials:
			material.set_shader_parameter(&"cp16_openings", null)
	_mask = null
	_materials.clear()

func _openings() -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 16078
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_L8)
	for i in 131:
		var x := rng.randi_range(0, SIZE-1)
		var y := rng.randi_range(0, SIZE-1)
		var density := rng.randf_range(.47, 1.)
		for j in rng.randi_range(1, 3):
			var rx := rng.randi_range(2, 3)
			var ry := 5 - rx
			for dx in range(-rx, rx+1):
				for dy in range(-ry, ry+1):
					var rim := absi(dx) + absi(dy)
					if rim > 3: continue
					var value := density * (1. - .09 * rim)
					var px := posmod(x+dx,SIZE)
					var py := posmod(y+dy,SIZE)
					if image.get_pixel(px,py).r < value:
						image.set_pixel(px,py,Color(value,value,value))
			x += rng.randi_range(-3, 3)
			y += rng.randi_range(-2, 2)
	return ImageTexture.create_from_image(image)
