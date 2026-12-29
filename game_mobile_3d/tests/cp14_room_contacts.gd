extends SceneTree
## Run with --audio-driver Dummy --rendering-method mobile --script
## res://tests/cp14_room_contacts.gd [-- --select Oak-1 SF-10].
## Broad phase only. Review visually before adjusting any mesh. Reject boxes
## that simply touch and keep intentionally shared subparts of one item together.
const Sites=preload("res://scenes/dev/world/cp14/garden_sites.gd")
var items=0
var pairs=0
var warnings=0
var unit=AABB(-Vector3.ONE*.5,Vector3.ONE)
func _initialize():run.call_deferred()
func run():
	if DisplayServer.get_name()=="headless":
		printerr("A live renderer is required for MultiMesh transforms")
		quit(2)
		return
	for id in Sites.SITES:
		if "--select" in OS.get_cmdline_user_args() and id not in OS.get_cmdline_user_args():continue
		set_meta("architecture_yard",id)
		change_scene_to_file("res://scenes/dev/architecture/ArchitectureLab.tscn")
		await scene_changed
		var s=current_scene.get_node("Bowen" if id=="Oak-1" else id)
		await process_frame
		audit(s.home,id)
	print("GEOMETRY items ",items," pairs ",pairs," suspects ",warnings)
	quit(int(not items or warnings>0))
func audit(b,id):
	var bodies=[]
	var mesh=[]
	var seen={}
	for row in b.furniture_rows:
		var label=str(row.id.trim_prefix("creek."),"/",row.slot," @",row.frame.origin.snapped(Vector3.ONE*.01))
		for j in range(row.first,row.last):seen[j]=label
		items+=1
		for span in row.bins.values():
			var mm=b.batch_nodes[span[4]].multimesh
			for idx in range(span[0],span[1]):
				var tr=mm.get_instance_transform(idx)
				var box=tr*unit
				if box.size[box.size.min_axis_index()]>.011:
					mesh.append([label,box])
	for j in b.solid.get_child_count():
		var shape=b.solid.get_child(j)
		if not shape.shape is BoxShape3D:continue
		var box=shape.transform*AABB(-shape.shape.size*.5,shape.shape.size)
		if box.end.y<.08 or box.position.y>6.12:continue
		bodies.append([seen.get(j,"shell"+str(j)+"@"+str(box.get_center().snapped(Vector3.ONE*.01))),box])
	print("COUNT ",id," ",mesh.size()," pieces ",bodies.size()," hulls")
	check(id,bodies,{},true)
	check(id,mesh,{},false)
func check(id,boxes,suspects,hulls):
	boxes.sort_custom(func(a,b):return a[1].position.x<b[1].position.x)
	for j in boxes.size():
		var row=boxes[j]
		var a=row[1]
		for k in range(j+1,boxes.size()):
			var other=boxes[k]
			var b=other[1]
			if b.position.x>=a.end.x:break
			if row[0]==other[0] or not a.intersects(b):continue
			if hulls and row[0].begins_with("shell") and other[0].begins_with("shell"):continue
			pairs+=1
			var overlap=a.intersection(b)
			if overlap.size[overlap.size.min_axis_index()]<(.035 if hulls else .012):continue
			var key=[row[0],other[0]]
			key.sort()
			var v=overlap.get_volume()
			if not suspects.has(key) or v>suspects[key].get_volume():suspects[key]=overlap
	for key in suspects:
		var hit=suspects[key]
		print("HULL " if hulls else "PART ",id," ",key," ",hit.size.snapped(Vector3.ONE*.001))
		warnings+=1
