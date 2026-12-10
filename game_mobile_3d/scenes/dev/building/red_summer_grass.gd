extends "res://scenes/dev/building/testing_grass_plants.gd"

const BUSHY_SOURCE := "SM_PlainsBush_02"
const PATCH_SIZES := {
	"lawn": Vector2(.98, .44),
	"short": Vector2(1.18, 0.66),
	"tall": Vector2(1.23, 0.90),
}

var _root_heights: Dictionary[Vector2i, float] = {}


func configure_roots(path: String, reviewer: CharacterBody3D) -> String:
	if not FileAccess.file_exists(path):
		return "Thiếu sơ đồ vị trí cỏ của Red Summer House."
	var layout: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not layout is Dictionary or layout.get("schema") != 1 or not layout.get("roots") is Array:
		return "Sơ đồ cỏ Red Summer House không hợp lệ."
	var bundle := _read_bundle()
	if bundle == null or ForestCover.load_into(bundle).is_empty():
		return "Thiếu mẫu cỏ bụi MD2 Forest trong MD2 Research."
	var shrub := PlainsPlanting.load_species(bundle, PackedStringArray([BUSHY_SOURCE]))
	if not shrub.has(BUSHY_SOURCE):
		return "Thiếu mẫu cỏ bụi MD2 cho Red Summer House."
	var bushy_asset: String = shrub[BUSHY_SOURCE]
	_reviewer = reviewer
	var groups := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 30713
	for row: Array in layout.roots:
		var size: Vector2 = PATCH_SIZES[row[3]]
		var position := Vector3(row[0], row[1], row[2])
		var cell := Vector2i(floori(position.x), floori(position.z))
		_root_heights[cell] = maxf(position.y, _root_heights.get(cell, -INF))
		var lawn: bool = row[3] == "lawn"
		var angle := rng.randf_range(0., TAU)
		var spread := Vector3(cos(angle), 0., sin(angle)) * .16 if lawn else Vector3.ZERO
		var start := rng.randi_range(0, COVER.size() - 1)
		for index in (2 if lawn else 1):
			# The native shrub has angled leaves that stay visible from the overview.
			var species: String = bushy_asset if index == 0 else COVER[start]
			var mesh: Mesh = bundle.meshes[species]
			var offset := spread if index == 0 else -spread
			var patch_size := size * rng.randf_range(.88, 1.12)
			if index > 0:
				patch_size *= Vector2(.7, .78)
			var pose := _patch_pose(mesh, position + offset, angle + index * 1.16, patch_size)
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
	var basis := rotation * Basis.from_scale(scale)
	var pivot := bounds.get_center()
	pivot.y = bounds.position.y
	return Transform3D(basis, root - basis * pivot)


func _surface_height(x: float, z: float) -> float:
	return _root_heights.get(Vector2i(floori(x), floori(z)), -INF)
