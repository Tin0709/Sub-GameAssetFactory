extends "res://scenes/dev/building/testing_grass_plants.gd"

const PATCH_SIZES := {
	"lawn": Vector2(.87, .43),
	"short": Vector2(1.18, 0.66),
	"tall": Vector2(1.23, 0.90),
}

const WHITE_FLOWERS := ["SM_OxeyeDaisy_A", "SM_AzureBluetFlower_A"]

var _root_heights: Dictionary[Vector2i, float] = {}


func configure_roots(path: String, reviewer: CharacterBody3D) -> String:
	if not FileAccess.file_exists(path):
		return "Thiếu sơ đồ vị trí cỏ của công trình."
	var layout: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not layout is Dictionary or layout.get("schema") != 1 or not layout.get("roots") is Array:
		return "Sơ đồ cỏ không hợp lệ."
	var bundle := _read_bundle()
	if bundle == null or ForestCover.load_into(bundle).is_empty():
		return "Thiếu mẫu cỏ bụi MD2 Forest trong MD2 Research."
	_reviewer = reviewer
	var groups := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 30713
	var flowers := {}
	for row: Array in layout.roots:
		if row[3] in WHITE_FLOWERS:
			if flowers.is_empty():
				flowers = PlainsPlanting.load_species(bundle, PackedStringArray(WHITE_FLOWERS))
			if not flowers.has(row[3]):
				return "Thiếu hoa MD2: " + str(row[3])
			var asset: String = flowers[row[3]]
			var root := Vector3(row[0], row[1], row[2])
			var flower: Mesh = bundle.meshes[asset]
			# A bluet is a wide cluster, while the daisy is upright. Limit spread in pots.
			var bounds := flower.get_aabb()
			var width := maxf(bounds.size.x, bounds.size.z)
			var scale_factor := minf(.82 / bounds.size.y, 1.25 / width)
			if row[4]:
				scale_factor = minf(.54 / bounds.size.y, .77 / width)
			var pivot := bounds.get_center()
			pivot.y = bounds.position.y
			var basis := Basis(Vector3.UP, rng.randf_range(0., TAU)).scaled(Vector3.ONE * scale_factor)
			if not groups.has(asset):
				groups[asset] = {"poses": [], "phases": []}
			groups[asset].poses.append(Transform3D(basis, root - basis * pivot))
			groups[asset].phases.append(rng.randf_range(0., TAU))
			continue
		var size: Vector2 = PATCH_SIZES[row[3]]
		var position := Vector3(row[0], row[1], row[2])
		var cell := Vector2i(floori(position.x), floori(position.z))
		_root_heights[cell] = maxf(position.y, _root_heights.get(cell, -INF))
		var lawn: bool = row[3] == "lawn"
		var angle := rng.randf_range(0., TAU)
		var spread := Vector3(cos(angle), 0., sin(angle)) * .16 if lawn else Vector3.ZERO
		var start := rng.randi_range(0, COVER.size() - 1)
		for index in (2 if lawn else 1):
			var species: String = COVER[(start + index) % COVER.size()]
			var mesh: Mesh = bundle.meshes[species]
			var offset := spread if index == 0 else -spread
			var patch_size := size * rng.randf_range(.88, 1.12)
			var pose := _patch_pose(mesh, position + offset, angle + index * 1.88, patch_size)
			if not groups.has(species):
				groups[species] = {"poses": [], "phases": []}
			groups[species].poses.append(pose)
			groups[species].phases.append(rng.randf_range(0., TAU))
	_configure_batches(bundle, groups, 52.)
	return ""


func _patch_pose(mesh: Mesh, root: Vector3, yaw: float, size: Vector2) -> Transform3D:
	var bounds := mesh.get_aabb()
	var width := maxf(bounds.size.x, bounds.size.z)
	var horizontal := size.x / width
	var scale := Vector3(horizontal, size.y / bounds.size.y, horizontal)
	var rotation := Basis(Vector3.UP, yaw)
	# Lean the cards from their roots so their native leaf silhouettes also read from above.
	var lean := Basis(Vector3.RIGHT, Vector3(.74, 1., -.46), Vector3.BACK)
	var basis := rotation * lean * Basis.from_scale(scale)
	var pivot := bounds.get_center()
	pivot.y = bounds.position.y
	return Transform3D(basis, root - basis * pivot)


func _surface_height(x: float, z: float) -> float:
	return _root_heights.get(Vector2i(floori(x), floori(z)), -INF)
