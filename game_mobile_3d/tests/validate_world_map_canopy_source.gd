extends SceneTree

const Source := preload("res://scripts/world_map_canopy_source.gd")

class LeafGeometry extends Node3D:
	var _leaf_sources := {"leaf": []}
	var _parts: Dictionary = {}


func _initialize() -> void:
	verify.call_deferred()


func verify() -> void:
	var geometry := LeafGeometry.new()
	var image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.2, 0.4, 0.6, 1.))
	image.set_pixel(1, 0, Color(.5, .2, .1, .25))
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(image)
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.FORWARD])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	geometry._parts["leaf"] = [{"mesh": mesh, "transform": Transform3D.IDENTITY}]

	var failures: Array[String] = []
	var original := Source.signature(geometry)
	var mask := Source.cutout_mask(material)
	if original.is_empty() or mask.is_empty() or mask[1] != PackedByteArray([1, 0, 1, 1]):
		failures.append("Read the actual RGBA alpha coverage with row order.")
	image.set_pixel(0, 0, Color(.7, .1, .9, 1.))
	material.albedo_texture = ImageTexture.create_from_image(image)
	if Source.signature(geometry) != original:
		failures.append("A color-only texture edit keeps the signature.")
	image.set_pixel(0, 0, Color(.7, .1, .9, 0.))
	material.albedo_texture = ImageTexture.create_from_image(image)
	if Source.signature(geometry) == original:
		failures.append("A change in cutout coverage invalidates the signature.")
	image.set_pixel(0, 0, Color(.7, .1, .9, 1.))
	material.albedo_texture = ImageTexture.create_from_image(image)
	geometry._parts["leaf"][0].transform = Transform3D.IDENTITY.translated(Vector3(.1, 0., 0.))
	if Source.signature(geometry) == original:
		failures.append("A changed source mesh transform invalidates the signature.")
	material.albedo_texture = null
	if not Source.signature(geometry).is_empty():
		failures.append("An unavailable alpha mask cannot validate the signature.")

	geometry.free()
	print("CANOPY_SOURCE failures=", failures)
	quit(int(not failures.is_empty()))
