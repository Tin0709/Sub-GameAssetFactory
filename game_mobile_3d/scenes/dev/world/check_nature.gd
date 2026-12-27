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
		var outer=map.backdrop.grasses
		if outer:
			if outer.visible!=(layer==0):return -1
			for id in outer.active:
				if not map.near.has(id) or not outer.faces.has(id):return -1
				for pair in outer.active[id]:
					if pair[0].visible_instance_count!=(-1 if outer.is_visible_in_tree() else pair[1]):return -1
					if pair[0].instance_count<=pair[1]:return -1
			for id in outer.buffer:
				if not map.pending.has(id):return -1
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
	var places=[Vector3(-211,0,-420),Vector3(257,2,-132),Vector3(617,5,422)]
	if "outskirts" in OS.get_cmdline_user_args():
		places.append_array([Vector3(-895.,0,-225),Vector3(828.,0,744),Vector3(-49,0,-744),Vector3(1095,0,22),Vector3(0,0,0)])
	for pos in places:
		world.teleport(pos.x,pos.z)
		map.refresh(pos,true)
		if map.backdrop and map.backdrop.grasses and map.flora.viewer and map.flora.viewer.blades:
			var outer=map.backdrop.grasses
			if not outer.buffer.is_empty():failures+=1
			var at_edge=absf(pos.z)>730. or pos.x< -870. or pos.x>1080.
			if at_edge==outer.active.is_empty():failures+=1
			if at_edge:
				var draws=0
				var fans=0
				for patch in outer.active.values():
					draws+=patch.size()
					for pair in patch:fans+=pair[0].instance_count-pair[1]
				print("Fringe ",pos," patches ",outer.active.size()," batches ",draws," instances ",fans)
				world.set_camera(3)
				if outer.is_visible_in_tree() or count_layer(map,0)<0:failures+=1
				world.set_camera(0)
				map.refresh(pos,true)
				if not outer.is_visible_in_tree():failures+=1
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
		var next=pos+Vector3.RIGHT*(212. if pos.x<873. else -212.)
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
