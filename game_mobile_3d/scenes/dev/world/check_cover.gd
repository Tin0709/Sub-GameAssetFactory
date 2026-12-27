extends SceneTree
## Native, read-only inventory of the local research viewer. No file export.
const Cover=preload("../map_and_gameplay/grass.gd")
const Forest=preload("../first_morning/forest.gd")
func _initialize():
	check.call_deferred()
func check():
	var player=CharacterBody3D.new()
	root.add_child(player)
	var meadow=Cover.new()
	root.add_child(meadow)
	var loaded=meadow.grow(player)
	print("GROUND COVER ",loaded)
	for i in meadow._meshes.size():
		var mesh=meadow._meshes[i]
		print("COVER ",i," ",meadow._bounds[i]," triangles ",max(mesh.surface_get_array_index_len(0),mesh.surface_get_array_len(0))/3)
	var spruces=Forest.new()
	root.add_child(spruces)
	var reader=Forest.Grove.new()
	var source=preload("../wilderness/windmill.gd").private_source().root
	var found=spruces._read(source,reader)
	reader.free()
	for i in spruces.meshes.size():
		var mesh=spruces.meshes[i]
		print("SPRUCE ",i," ",spruces.offsets[i]*mesh.get_aabb()," triangles ",max(mesh.surface_get_array_index_len(0),mesh.surface_get_array_len(0))/3)
	await process_frame
	quit(int(not found or not loaded))
