extends SceneTree
## Attribute visible and shadow submissions without changing world streaming or lighting.
var review=preload("inspection.gd").new()
var groups={}
func _initialize():
	run.call_deferred()

func classify(n,key,w):
	if n is Node3D and not n.visible:return
	if n==w.valley:key="ground"
	elif n==w.valley.flora:key="stands"
	elif n==w.valley.flora.overview:key="distant"
	elif key=="ground" and n is MultiMeshInstance3D:key="herbs"
	elif n.get_script() and n is Node3D:
		key=n.get_script().resource_path.get_file().get_basename()
	if n is VisualInstance3D and not n is Light3D:
		if not groups.has(key):groups[key]=[]
		groups[key].append(n)
	for child in n.get_children():classify(child,key,w)

func calls():
	return Vector2i(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	w.manual=false
	w.get_node("Interface").hide()
	w.set_hour(720)
	for name in ["town","driver","mill","farm","timber"]:
		review.pose(w,[-97,1.54,26,-47,2,26] if name=="mill" else review.SPOTS[name])
		await review.wait_frames(48)
		groups.clear()
		classify(w,"root",w)
		var total=calls()
		var data=[]
		for key in groups:
			for node in groups[key]:node.hide()
			await review.wait_frames(3)
			var delta=total-calls()
			for node in groups[key]:node.show()
			if delta.x+delta.y>=8:data.append([delta.x,key,delta.y])
		data.sort_custom(func(a,b):return a[0]>b[0])
		print(name," ",total," ",data)
	quit()
