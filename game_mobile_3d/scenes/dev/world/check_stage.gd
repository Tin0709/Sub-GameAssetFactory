extends SceneTree
## Compare the two-phase path with synchronous Lab construction in a real viewport.
const Factory=preload("lot_factory.gd")
func _initialize():
	run.call_deferred()

func check_shell(b):
	if not b.silhouette or b.shell_counts.is_empty():return 0
	var mm=b.silhouette.multimesh
	var start=0
	var seen=0
	for band in range(b.SIZES.size(),-1,-1):
		var stop=b.shell_counts[band]
		assert(stop>=start and stop<=mm.instance_count)
		for i in range(start,stop):
			var tx=mm.get_instance_transform(i)
			var axes=tx.basis
			var diameter=sqrt(axes.x.length_squared()+axes.y.length_squared()+axes.z.length_squared())
			var span=b.shell_span(axes.x,axes.y,axes.z,diameter) if b.area_shell else diameter
			assert(b.SIZES.bsearch(span+.00001,false)>=band)
			assert(b.SIZES.bsearch(span-.00001,false)<=band)
			assert(tx.origin.length()+.5*diameter<=b.shell_radius+.001)
			if band<b.SIZES.size() and diameter>b.SIZES[band]+.00001:
				assert(b.area_shell and band>=1)
				var size=axes.get_scale().abs()
				var areas=Vector3(size.y*size.z,size.x*size.z,size.x*size.y)
				assert(areas.length()<=.25*b.SIZES[band]*b.SIZES[band]+.00001)
				assert(diameter<2.*b.SIZES[band]+.00001)
			seen+=1
		start=stop
		var reach=b.shell_radius+1000.*(.9 if band==4 else b.SIZES[band]-.01)
		b.range_shell(Vector3.FORWARD*reach,Vector3.FORWARD*.001)
		assert(b.shell_band==band and mm.visible_instance_count==stop)
	assert(seen==mm.instance_count)
	b.range_shell(Vector3.FORWARD*1200.,Vector3.FORWARD*.001)
	b.range_shell(Vector3.FORWARD*1200.,Vector3.ZERO)
	assert(b.shell_band==0 and mm.visible_instance_count==seen)
	return seen

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	w.manual=true
	var plan=w.street.plan
	var tested=0
	var parts=0
	var placements=0
	# Test one address at a time, so the first arrival cannot prewarm neighbours.
	var all_rows=plan.yards.duplicate()
	for row in all_rows:
		plan.yards.assign([row])
		var b=row[2]
		if b.fitted:continue
		if DisplayServer.get_name()!="headless":parts+=check_shell(b)
		var pos=b.to_global(Vector3(b.entrance,0.,b.depth+2.))
		var interior=b.to_global(Vector3(b.entrance,0.,b.depth-.8))
		b.stage_furniture()
		assert(not b.active and b.staged and not b.fitted)
		assert(b.solid.process_mode==Node.PROCESS_MODE_DISABLED)
		plan.preparing=b
		plan.update_houses(pos,pos,false,true,true)
		assert(not b.active and b.staged)
		if tested%2:
			# Complete preparation out of view before arriving.
			plan.update_houses(pos+Vector3.UP*94.,pos,false,false,true)
			assert(not b.active and b.fitted and not b.layers.decor.visible)
		# Fresh teleport on the other half must finish during this call.
		plan.update_houses(interior,interior,true)
		assert(b.fitted and not b.staged and b.active and b.layers.decor.visible)
		assert(b.solid.process_mode==Node.PROCESS_MODE_INHERIT and b.cut)
		var lab=Factory.create(row[0])
		root.add_child(lab)
		lab.build_lot(row[0])
		assert(lab.furniture_rows.size()==b.furniture_rows.size())
		assert(lab.solid.get_child_count()==b.solid.get_child_count())
		for i in lab.furniture_rows.size():
			var x=lab.furniture_rows[i]
			var y=b.furniture_rows[i]
			assert(x.id==y.id and x.slot==y.slot and x.frame.is_equal_approx(y.frame))
			placements+=1
		lab.free()
		b.stream(false)
		assert(not b.layers.decor.visible)
		tested+=1
		await process_frame
	plan.yards.assign(all_rows)
	assert(tested==all_rows.size())
	print("Dormant shell records ",parts)
	print("STAGE ",tested," houses ",placements," placements")
	quit()
