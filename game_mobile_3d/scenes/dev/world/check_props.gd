extends SceneTree
## Inspect individual rendered furniture parts that do not have collisions.
## Conservative broad phase. A diagonal or sculpted part needs visual review.
const Home=preload("homestead.gd")
const Factory=preload("lot_factory.gd")
var warnings={}
var parts=0
var items=0

func _initialize():
	run.call_deferred()

func sample(b):
	var rows=[]
	for item in b.furniture_rows:
		var pieces=[]
		var label=item.id.trim_prefix("creek.")+"@"+str(item.slot)
		var bounds=AABB()
		for span in item.bins.values():
			if span[3] not in ["decor","decor_up"]:continue
			var mm=b.shared_batches[span[4]]
			for i in range(span[0],span[1]):
				var tr=mm.get_instance_transform(i)
				var box=tr*AABB(-Vector3.ONE*.5,Vector3.ONE)
				bounds=box if pieces.is_empty() else bounds.merge(box)
				pieces.append(box)
		if pieces.is_empty():continue
		parts+=pieces.size()
		items+=1
		for other in rows:
			if not bounds.intersects(other[1]):continue
			var worst=.008
			var where
			for x in pieces:
				if not x.intersects(other[1]):continue
				for y in other[2]:
					var shared=x.intersection(y)
					var depth=shared.size[shared.size.min_axis_index()]
					if depth>worst:
						worst=depth
						where=shared.get_center()
			if where!=null:
				var key=other[0]+" / "+label
				if not key in warnings:warnings[key]=[]
				warnings[key].append([b.address,snappedf(worst,.001),where])
		rows.append([label,bounds,pieces])

func run():
	if DisplayServer.get_name()=="headless":
		printerr("Use the Mobile renderer. Dummy MultiMesh returns identity transforms.")
		quit(2)
		return
	for key in Home.LOTS.keys()+Home.CIVIC.keys():
		var b=Factory.create(key)
		root.add_child(b)
		b.build_lot(key,false)
		sample(b)
		b.free()
	for key in warnings:print(key," x",warnings[key].size()," ",warnings[key][0])
	print("PROP REVIEW ",parts," parts ",items," placements ",warnings.size()," candidates")
	quit()
