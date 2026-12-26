extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var land=current_scene.valley
	var checked=0
	var total=0
	var failures={}
	for row in current_scene.street.plan.yards:
		var house=row[2]
		if house.address not in house.LOTS:continue
		var car=house.spec[7]=="car"
		var center=house.width+(1.79 if car else -.58)
		var start=house.depth-(6.51 if car else -house.spec[6][2])
		var reach=28.5 if house.rotation.y>.8 and house.address.begins_with("Ridge") else 0.
		if reach==0.:
			var road=143 if house.address.begins_with("Elm") else 84 if house.address.begins_with("Laurel") else 24
			reach=absf(row[1].y-road)-3.
			for lot in house.BLOCKS:
				if lot[0]==house.address:reach=lot[4]
		for z in range(-13,ceili(reach)+1):
			for x in range(-13,13):
				var p=house.to_global(Vector3(x+.5,0,z+.5))
				var idx=land.index(p.x,p.z)*3
				if land.land[idx]!=13 or land.land[idx+2]==0:continue
				total+=1
				if z+.5>reach+.49:continue
				var drive=z+.5>start-.54 and absf(x+.5-center)<(2.32 if car else 2.47)
				var walk=z+.5>house.depth-.53 and absf(x+.5-house.entrance)<1.41
				if drive or walk or (absf(x+.5)<house.width+.5 and absf(z+.5)<house.depth+.5):
					failures[house.address]=Vector2(x+.5,z+.5)
		checked+=1
	print("LAWN ",checked," sites ",total," weighted samples. Conflicts ",failures)
	quit(int(not failures.is_empty() or total==0))
