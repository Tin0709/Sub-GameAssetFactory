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
	var trays=0
	for row in current_scene.street.plan.yards:
		var house=row[2]
		if house.address not in house.LOTS:continue
		if house.leaf_trays and house.address in preload("front_garden.gd").BEDS:
			var tags=house.furniture_rows.filter(func(item):return item.id=="creek.front_border")
			if tags.size()!=1 or house.tray_planting.is_empty():
				failures[house.address+"-tray"]="missing tray"
			else:
				trays+=1
				for item in house.tray_planting:
					var q=tags[0].frame.affine_inverse()*item[0]
					if absf(q.z)>.373 or absf(q.y-.039)>.001:failures[house.address+"-seat"]=q
					var plant=house.transform*item[0]
					var tile=Vector2i(floori(plant.x*.02),floori(plant.z*.02))*50
					if not borders.cells.get(tile,[]).any(func(entry):return entry[0].is_equal_approx(plant) and entry[1]==item[1]):
						failures[house.address+"-streaming"]=plant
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
			# Test all three legs of the shifted walk, including the actual
			# curb connection instead of an unused strip of lawn beyond it.
			if house.address=="Elm-3" and current_scene.street.plan.mill_block and "old_west" not in OS.get_cmdline_user_args():
				var turn=preload("family_paths.gd").LOTS[house.address][2]
				var street=house.entrance+2.59
				var cross=absf(local.z-turn)<1.+r and local.x>house.entrance-1.-r and local.x<street+1.+r
				path=cross or (path and local.z<turn) or (local.z>turn and absf(local.x-street)<1.+r)
			var links=preload("family_paths.gd").ROAD
			if house.address in links and current_scene.street.plan.mill_block and "old_mill_lawns" not in OS.get_cmdline_user_args():
				var link=links[house.address]
				var extent=1.91 if house.address=="Mill-2" else .735
				if absf(local.z-link[2])<extent+r and local.x>house.entrance-.75-r and local.x<center+r:
					failures[house.address+"-link"]=local
			var porch=local.z<house.depth+house.spec[6][2]+r and absf(local.x)<house.width+r
			if land.kind(pos.x,pos.z)!=13 or absf(land.ground(pos.x,pos.z)-pos.y)>.01 or lane or path or porch:
				failures[house.address]=local
			if house.address in borders.STOOPS:
				for trunk in borders.lawn_corners:
					if Vector2(pos.x-trunk.x,pos.z-trunk.z).length()<r+.28:
						failures[house.address+"-trunk"]=local
				var wrap=preload("frontage.gd").RETURN.get(house.address)
				if wrap and local.z<house.depth+house.spec[6][2]+r and local.x> -house.width-wrap[0]-r:
					failures[house.address+"-return"]=local
				for lot in house.BLOCKS:
					var other=lot[0]
					var kin=house.LOTS[other]
					var carport=kin[7]=="car"
					var neighbour=Vector2(pos.x-lot[1],pos.z-lot[2]).rotated(deg_to_rad(lot[3]))
					var px=kin[2]+(1.79 if carport else -.58)
					var curb=kin[3]+(-6.51 if carport else kin[6][2])
					if neighbour.y>curb-r and neighbour.y<lot[4]+r and absf(neighbour.x-px)<r+(1.79 if carport else 1.93):
						failures[house.address+"-drive-"+other]=neighbour
			tested+=1
		checked+=1
	if "open_gardens" not in OS.get_cmdline_user_args():
		if borders.trees.size()!=borders.TREES.size() or tested!=borders.count+borders.trees.size():failures["total"]=tested
		for key in borders.PLANS:
			if borders.parcels.get(key,[]).size()<6:failures[key]="sparse"
	if "box_rows" not in OS.get_cmdline_user_args() and "open_gardens" not in OS.get_cmdline_user_args():
		for name in borders.STOOPS:
			if borders.parcels.get(name,[]).size()<6:failures[name]="sparse"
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
	print("LAWN window trays ",trays)
	print("LAWN ",checked," sites ",total," weighted samples. Conflicts ",failures)
	quit(int(not failures.is_empty() or total==0))
