extends RefCounted
## Optional sky samples for the authored origins of low and tall grass.

const MARKER := 0.625
const KINDS := {"short_grass": 0, "tall_grass": 2}

var materials: Dictionary = {}

func install(level: Node3D, samples: Variant) -> void:
	if not samples is Array or samples.is_empty():
		return
	var transfer: Dictionary = {}
	for row: Variant in samples:
		if not row is Array or row.size() != 6 or not KINDS.has(row[3]):
			return
		for slot in [0, 1, 2, 4, 5]:
			if (not (row[slot] is float or row[slot] is int) or not is_finite(float(row[slot]))):
				return
		var key := _receiver_key(Vector3(row[0], row[1], row[2]), KINDS[row[3]])
		var ratio := Vector2(row[4], row[5])
		if transfer.has(key) or ratio != ratio.clamp(Vector2.ZERO, Vector2.ONE):
			return
		transfer[key] = ratio

	var matched: Dictionary = {}
	var batches: Array[Dictionary] = []
	for batch: MultiMeshInstance3D in level.geometry.vegetation_batches:
		var kind: String = batch.get_meta("kind", "")
		var instances := batch.multimesh
		if not KINDS.has(kind) or instances.use_custom_data:
			continue
		var transforms: Array[Transform3D] = []
		var colors := PackedColorArray()
		var used := false
		for index in instances.instance_count:
			var transform := instances.get_instance_transform(index)
			var key := _receiver_key(batch.global_transform * transform.origin, KINDS[kind])
			transforms.append(transform)
			if transfer.has(key):
				var ratio: Vector2 = transfer[key]
				colors.append(Color(ratio.x, ratio.y, MARKER, 0.))
				matched[key] = true
				used = true
			else:
				colors.append(Color(1., 1., 0., 0.))
		if used:
			batches.append({"instances":instances, "transforms":transforms, "colors":colors})

	# Leave the original instances untouched if a sampled placement is missing.
	if matched.size() != transfer.size():
		return
	for row: Dictionary in batches:
		var instances: MultiMesh = row.instances
		var mesh := instances.mesh
		var visible_count := instances.visible_instance_count
		instances.instance_count = 0
		instances.use_custom_data = true
		instances.instance_count = row.transforms.size()
		instances.visible_instance_count = visible_count
		for index in instances.instance_count:
			instances.set_instance_transform(index, row.transforms[index])
			instances.set_instance_custom_data(index, row.colors[index])
		for surface in mesh.get_surface_count():
			var material := mesh.surface_get_material(surface) as ShaderMaterial
			if material != null:
				materials[material] = true

static func _receiver_key(at: Vector3, kind: int) -> Vector4i:
	var q := Vector3i((at * 1000.).round())
	return Vector4i(q.x, q.y, q.z, kind)
