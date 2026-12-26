extends SceneTree
## Compare the two-phase path with synchronous Lab construction in a real viewport.
const Factory=preload("lot_factory.gd")
func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	w.manual=true
	var plan=w.street.plan
	var tested=0
	var placements=0
	# Test one address at a time, so the first arrival cannot prewarm neighbours.
	var all_rows=plan.yards.duplicate()
	for row in all_rows:
		plan.yards.assign([row])
		var b=row[2]
		if b.fitted:continue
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
	print("STAGE ",tested," houses ",placements," placements")
	quit()
