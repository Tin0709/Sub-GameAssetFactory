extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	w.manual=true
	var forest=w.valley.flora
	var routes=[Vector2.ZERO,Vector2(386.,0.),Vector2(-346.,0.)]
	for y in range(-750,751,75):
		for x in range(-1000,1001,80):routes.append(Vector2(x,y))
	var failed=0
	for source in [forest.catalog,w.valley.backdrop.fringe]:
		var radius=386. if is_same(source,forest.catalog) else 346.
		var index=preload("grove.gd").StandIndex.new()
		var totals=[0,0]
		if source.is_empty():failed+=1
		for here in routes:
			var expected=[]
			for pass_id in 2:
				var start=Time.get_ticks_usec()
				var batch=[]
				for key in (source if pass_id==0 else index.nearby(source,here,radius)):
					if here.distance_to(Vector2(key)+Vector2(25.,25.))<radius:batch.append(key)
				totals[pass_id]+=Time.get_ticks_usec()-start
				if pass_id==0:expected=batch
				elif expected!=batch:failed+=1
		print("STANDS ",source.size()," cells, ",routes.size()," points. Scan/index us ",totals," failures ",failed)
	quit(int(failed>0))
