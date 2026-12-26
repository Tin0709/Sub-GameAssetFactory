extends SceneTree
## Audit the physical furniture footprint against walls and other placement IDs.
func _initialize():
	run.call_deferred()

func run():
	var faults={}
	var found=0
	var types=preload("homestead.gd")
	for key in types.LOTS.keys()+types.CIVIC.keys():
		var home=preload("lot_factory.gd").create(key)
		root.add_child(home)
		home.build_lot(key,false)
		var ids={}
		var placements={}
		for item in home.furniture_rows:
			var identity=item.id+"@"+item.slot
			if placements.has(identity):
				var duplicate="duplicate "+identity
				if not faults.has(duplicate):faults[duplicate]=[]
				faults[duplicate].append(key)
			placements[identity]=true
			for i in range(item.first,item.last):ids[i]=item.id+"@"+item.slot
		var boxes=[]
		for child in home.solid.get_children():
			var extent=child.shape.size
			boxes.append(child.transform*AABB(-extent*.5,extent))
		for i in ids:
			found+=1
			for j in boxes.size():
				if ids.has(j) and (i>=j or ids[i]==ids[j]):continue
				var shared=boxes[i].intersection(boxes[j]).size
				if minf(shared.x,minf(shared.y,shared.z))<.024:continue
				var label=ids[i]+" / "+ids.get(j,"structure")
				if not faults.has(label):faults[label]=[]
				faults[label].append([key,shared])
		home.free()
	for label in faults:
		print(label," ",faults[label].size()," ",faults[label].slice(0,2))
	print("FIT CHECK ",found," shapes, ",faults.size()," conflicts")
	quit(int(not faults.is_empty()))
