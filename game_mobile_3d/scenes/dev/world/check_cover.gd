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
		var foot=AABB()
		var low=INF
		var shift=spruces.offsets[i]
		for n in mesh.get_surface_count():
			var v=mesh.surface_get_arrays(n)[Mesh.ARRAY_VERTEX]
			for p in v:low=minf(low,(shift*p).y)
		var empty=true
		for n in mesh.get_surface_count():
			var v=mesh.surface_get_arrays(n)[Mesh.ARRAY_VERTEX]
			for p in v:
				var q=shift*p
				if q.y>low+.065:continue
				foot=AABB(q,Vector3.ZERO) if empty else foot.expand(q)
				empty=false
		print("FOOT ",i," ",foot," stated ",spruces.widths[i])
		print("SPRUCE ",i," ",spruces.offsets[i]*mesh.get_aabb()," triangles ",max(mesh.surface_get_array_index_len(0),mesh.surface_get_array_len(0))/3)
	var oak=preload("field_oaks.gd").new()
	var present=oak.open()
	print("OAK viewer ",present)
	for i in oak.meshes.size():
		var mesh=oak.meshes[i]
		var box=oak.offsets[i]*mesh.get_aabb()
		var foot=AABB()
		var empty=true
		for p in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var q=oak.offsets[i]*p
			if q.y>box.position.y+.065:continue
			foot=AABB(q,Vector3.ZERO) if empty else foot.expand(q)
			empty=false
		var rows=mesh.surface_get_arrays(0)
		var levels=[{},{}]
		for j in rows[Mesh.ARRAY_VERTEX].size():
			var p=oak.offsets[i]*rows[Mesh.ARRAY_VERTEX][j]
			var leaf=rows[Mesh.ARRAY_TEX_UV][j].x<.5
			var r=levels[1 if leaf else 0]
			var y=snappedf(p.y,.5)
			r[y]=r.get(y,0)+1
		print("LEVELS ",i," ",levels)
		print("OAK ",i," ",box," foot ",foot," tris ",mesh.surface_get_array_index_len(0)/3)
	oak.free()
	await process_frame
	quit(int(not found or not loaded or (not present and "oak" in OS.get_cmdline_user_args())))
