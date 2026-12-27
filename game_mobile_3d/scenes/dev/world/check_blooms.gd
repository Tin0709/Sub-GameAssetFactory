extends SceneTree
## Recover the ground pivot from the exact Evergreen packed transform.
## Exercise both sides of each terrain edge and both streaming schedules.
func _initialize():
	run.call_deferred()

func run():
	var w=preload("World.tscn").instantiate()
	root.add_child(w)
	await process_frame
	var valley=w.valley
	var woods=valley.flora
	var layer=woods.viewer
	if not layer or not layer.blades:
		print("Requires private viewer, use -- study")
		quit(2)
		return
	var failed=0
	var cells=0
	var counts=[0,0,0,0]
	var cover={}
	var flowers={}
	var samples=0
	for x in range(500,700,50):
		for z in range(300,550,50):
			var cell=Vector2i(x,z)
			var before=[{},0,0]
			var whole=[{},0,0]
			var slices=[{},0,0]
			var recipe=layer.bloom_style
			layer.bloom_style=0
			woods.seed_strip(cell,before,50)
			layer.bloom_style=recipe
			woods.seed_strip(cell,whole,50)
			while slices[1]<50:woods.seed_strip(cell,slices,5)
			if hash(slices)!=hash(whole) or before[2]!=whole[2] or hash(before[0])!=hash(whole[0]):failed+=1
			cells+=1
			if whole.size()<4:continue
			for id in whole[3]:
				var buf=whole[3][id]
				var idx=id-layer.FIRST_FLOWER
				if idx<0 or idx>3:
					if hash(buf)!=hash(before[3].get(id,[])):failed+=1
					continue
				var b=layer._bounds[id]
				var anchor=b.get_center()
				anchor.y=b.position.y
				for i in range(0,buf.size(),16):
					counts[idx]+=1
					var pos=Vector3.ZERO
					for axis in 3:
						var j=i+4*axis
						pos[axis]=buf[j+3]+anchor.dot(Vector3(buf[j],buf[j+1],buf[j+2]))
					var k=valley.kind(pos.x,pos.z)
					cover[k]=cover.get(k,0)+1
					var gap=absf(pos.y-valley.ground(pos.x,pos.z))
					if not pos.is_finite() or gap>.002 or k in [9,10,11,12,13,15,4]:
						if failed<5:print("Root ",pos," land ",k," gap ",gap)
						failed+=1
					var meter=Vector2i(floori(pos.x),floori(pos.z))
					flowers[meter]=flowers.get(meter,0)+1
					if flowers[meter]>2:failed+=1
					samples+=1
	for count in counts:
		if count==0:failed+=1
	print("BLOOMS ",counts," roots ",samples," surfaces ",cover," cells ",cells," errors ",failed)
	quit(int(failed!=0 or samples==0))
