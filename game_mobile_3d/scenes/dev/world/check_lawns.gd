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
	var borders=land.flora.borders
	var tested=0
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
		var rows=borders.parcels.get(house.address,[]).duplicate()
		if house.address in borders.trees:
			rows.append([borders.trees[house.address],-3,1.04])
		for point in rows:
			var r=point[2]*.57
			var pos=point[0]
			var local=house.to_local(pos)
			var lane=absf(local.x-center)<2.05+r and local.z>start-r
			var path=absf(local.x-house.entrance)<1.+r
			var porch=local.z<house.depth+house.spec[6][2]+r and absf(local.x)<house.width+r
			if land.kind(pos.x,pos.z)!=13 or absf(land.ground(pos.x,pos.z)-pos.y)>.01 or lane or path or porch:
				failures[house.address]=local
			tested+=1
		checked+=1
	if "open_gardens" not in OS.get_cmdline_user_args():
		if borders.trees.size()!=borders.TREES.size() or tested!=borders.count+borders.trees.size():failures["total"]=tested
		for key in borders.PLANS:
			if borders.parcels.get(key,[]).size()<6:failures[key]="sparse"
	for root in borders.stems:
		var near=INF
		var found=0
		for key in land.flora.catalog:
			if absf(root.x-key.x-25)>60. or absf(root.z-key.y-25)>60.:continue
			var group=land.flora.catalog[key]
			for species in group:
				for tr in group[species]:
					var p=tr.origin
					if p==root:
						found+=1
						continue
					near=minf(near,p.distance_to(root))
		var clearance=INF
		for dx in range(-7,8):
			for dz in range(-7,8):
				if land.kind(root.x+dx,root.z+dz)>2:
					clearance=minf(clearance,Vector2(dx,dz).length()-.5)
		if found!=1 or near<3. or clearance<1.5:failures[str(root)]=[found,near,clearance]
	print("Curb trunks ",borders.stems.size())
	print("Border points ",tested)
	print("LAWN ",checked," sites ",total," weighted samples. Conflicts ",failures)
	quit(int(not failures.is_empty() or total==0))
