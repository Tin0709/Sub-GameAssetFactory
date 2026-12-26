extends SceneTree
## Project the physical envelope onto each window on both sides of the wall.
## Use the packed glass transforms from the Mobile renderer.
var kitchens=0
var aligned=0
var panes=0
var faults=0

func _initialize():
	run.call_deferred()

func inspect(home,parent):
	for node in parent.get_children():
		if not node is MultiMeshInstance3D:continue
		var mm=node.multimesh
		for i in mm.instance_count:
			var pose=mm.get_instance_transform(i)
			var at=pose.origin
			var n=pose.basis.z.normalized()
			var axis=pose.basis.x.normalized()
			var w=pose.basis.x.length()
			var h=pose.basis.y.length()
			if w<.52 or h<.51:continue
			panes+=1
			for item in home.furniture_rows:
				if item.id!="creek.kitchen":continue
				var at_sink=item.frame.affine_inverse()*at
				if at_sink.z<-.84 or at_sink.z>0. or at_sink.y>2.5 or absf(at_sink.x)>2.:continue
				if absf(at_sink.x-.226)<.08 and w>.85 and w<1.25 and at_sink.y-h*.5>1.11:
					aligned+=1
				else:print("SINK ",home.address," ",at_sink," span ",w)
			for part in home.solid.get_children():
				if part.disabled or part in home.storm_shapes:continue
				var half=part.shape.size*.5
				var box=part.transform*AABB(-half,2.*half)
				var reach=box.size*.5
				var delta=box.get_center()-at
				var dz=delta.dot(n)
				var front=reach.dot(n.abs())
				if absf(dz)-front>.475:continue
				if absf(dz)<.099 and front<=.162:continue
				var side=reach.dot(axis.abs())
				var dx=delta.dot(axis)
				var a=minf(w*.5,dx+side)-maxf(-w*.5,dx-side)
				var dy=delta.y
				var b=minf(h*.5,dy+reach.y)-maxf(-h*.5,dy-reach.y)
				if a<.115 or b<.165:continue
				print("BLOCK ",home.address," ",at," ",box.get_center()," ",snappedf(a*b/(w*h),.01)," ",snappedf(dz,.01))
				faults+=1

func run():
	if DisplayServer.get_name()=="headless":quit(2);return
	for id in preload("homestead.gd").LOTS:
		var home=preload("lot_factory.gd").create(id)
		root.add_child(home)
		home.build_lot(id,false)
		kitchens+=home.furniture_rows.filter(func(item):return item.id=="creek.kitchen").size()
		inspect(home,home.layers.glass)
		inspect(home,home.glass_above)
		home.free()
	print("CASINGS ",panes," exposed windows, ",faults," intrusions, ",aligned," / ",kitchens," aligned sinks")
	quit(int(faults>0 or panes<200 or aligned!=kitchens or kitchens!=preload("homestead.gd").LOTS.size()))
