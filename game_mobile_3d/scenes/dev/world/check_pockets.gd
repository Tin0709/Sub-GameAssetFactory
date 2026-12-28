extends SceneTree
## Verify the actual render instances on Mobile (the dummy renderer
## does not round-trip MultiMesh buffers). Independent of collision tests.
func _initialize():
	run.call_deferred()

func run():
	var count=0
	var samples=0
	var faults=0
	var dummy=DisplayServer.get_name()=="headless"
	var kit=preload("lot_factory.gd")
	for key in preload("homestead.gd").LOTS:
		if kit.TYPES.has(key):continue
		var b=kit.create(key)
		root.add_child(b)
		b.build_lot(key,true)
		b.stage_furniture()
		b.finish_furniture()
		var door=b.wash_leaves
		if not door:
			faults+=1
			print("POCKET missing ",key)
			b.free()
			continue
		var mesh:MultiMesh=b.shared_batches[door.bucket]
		var start=door.index
		var n=door.rest.size()
		assert(start+n<=mesh.instance_count and n>0 and n%2==0)
		for pass_id in 2:
			b.condition(pass_id==1)
			b.stream(true)
			var dir=1 if pass_id==0 else -1
			for i in 49:
				var z=(24-i)*.125*dir
				b.under_roof(Vector3(door.center.x,0.,door.center.y+z))
				if absf(z)<=.72 and door.travel<.999:faults+=1
				if absf(z)>=2.4 and door.travel>.001:faults+=1
				if not dummy:
					for index in [0,n/2]:
						var part=mesh.get_instance_transform(start+index)
						var sign_x=-1. if index==0 else 1.
						var clearance=sign_x*(part.origin.x-door.center.x)-part.basis.x.length()*.5
						if absf(z)<=.72 and clearance<.639 or absf(z)>=2.4 and absf(clearance)>.008:
							print("POCKET ",key," z ",z," leaf ",index," clearance ",clearance)
							faults+=1
				samples+=1
			b.stream(false)
		count+=1
		b.free()
		if count%8==0:await process_frame
	print("POCKET ",count," homes ",samples," checks, GPU buffers ",not dummy," faults ",faults)
	quit(int(faults>0 or count==0))
