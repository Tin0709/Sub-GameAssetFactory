extends SceneTree
## Exercise the actual V shortcut, including hidden pages arriving from
## both a normal strip stream and a bookmark jump across the valley.
func _initialize():
	run.call_deferred()

func count_layer(map,layer):
	if map.nature_layer!=layer or map.flora.visible!=(layer!=2):return -1
	if (map.mat.get_shader_parameter("planted")==false)!=(layer==2):return -1
	if map.flora.viewer and map.flora.viewer.tuft_map:
		for material in [map.mat,map.park]:
			if (material.get_shader_parameter("leaf_bed")>0.)!=(layer==0):return -1
	if map.backdrop:
		if map.backdrop.border.visible!=(layer!=2):return -1
		for child in map.backdrop.get_children():
			if child is MultiMeshInstance3D and child.visible!=(layer!=2):return -1
	var batches=0
	for cell in map.near:
		if not map.hits.has(cell) or not is_instance_valid(map.hits[cell]):return -1
		for part in map.near[cell].get_children():
			if part is MultiMeshInstance3D:
				if part.visible!=(layer==0):return -1
				batches+=1
	return batches

func run():
	var world=preload("World.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var map=world.valley
	var key=InputEventKey.new()
	key.keycode=KEY_V
	key.pressed=true
	var failures=0
	var batches=0
	world.set_camera(4)
	world._unhandled_input(key)
	if map.nature_layer!=0:failures+=1
	world.set_camera(0)
	for pos in [Vector3(-211,0,-420),Vector3(257,2,-132),Vector3(617,5,422)]:
		world.teleport(pos.x,pos.z)
		map.refresh(pos,true)
		var count=count_layer(map,0)
		var hits=map.hits.duplicate()
		var pose=world.camera.global_transform
		for layer in [1,2,0]:
			world._unhandled_input(key)
			var current=count_layer(map,layer)
			if count<=0 or current!=count or hits!=map.hits or pose!=world.camera.global_transform:
				print("Layer ",layer," prior ",count," current ",current," hits ",hits==map.hits," camera ",pose==world.camera.global_transform)
				failures+=1
		world._unhandled_input(key)
		world._unhandled_input(key)
		var next=pos+Vector3.RIGHT*212.
		for i in 2000:
			map.refresh(next,false)
			if map.pending.is_empty() and map.queue.is_empty():break
		if not map.pending.is_empty() or not map.queue.is_empty():
			print("Still pending ",map.pending.size()," ",map.queue.size())
			failures+=1
		var streamed=count_layer(map,2)
		if streamed<=0:
			print("Load error ",streamed)
			failures+=1
		world._unhandled_input(key)
		if count_layer(map,0)!=streamed:failures+=1
		batches+=streamed
	print("Nature layer restore ",batches," errors ",failures)
	world.queue_free()
	await process_frame
	quit(int(failures>0))
