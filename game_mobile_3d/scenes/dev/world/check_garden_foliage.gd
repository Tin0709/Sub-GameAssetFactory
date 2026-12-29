extends SceneTree
## Sample each garden silhouette without loading a map or private assets.
## Every piece must connect to the base. Overlapping boxes must not share
## an outward face or they can shimmer when the camera moves.
const Leaves=preload("garden_foliage.gd")

class Probe:
	var boxes:Array[AABB]=[]

	func box(x,y,z,w,h,d,_color):
		var size:=Vector3(w,h,d)
		boxes.append(AABB(Vector3(x,y,z)-.5*size,size))

	func check(label:String)->bool:
		var visited:={0:true}
		var queue:=[0]
		while not queue.is_empty():
			var base=boxes[queue.pop_back()]
			for i in boxes.size():
				if not visited.has(i) and base.intersects(boxes[i]):
					visited[i]=true
					queue.append(i)
		var valid:=visited.size()==boxes.size()
		if not valid:push_error("%s has detached leaves" % label)
		for i in boxes.size():
			for j in i:
				if not boxes[i].intersects(boxes[j]):continue
				for axis in 3:
					var low=boxes[i].position[axis]-boxes[j].position[axis]
					var high=boxes[i].end[axis]-boxes[j].end[axis]
					if minf(absf(low),absf(high))<.0001:
						push_error("%s has coincident faces on %d and %d" % [label,i,j])
						valid=false
		boxes.clear()
		return valid

func _initialize():
	var probe:=Probe.new()
	var results:=[]
	for i in 2:
		Leaves.hanging_leaves(probe,2*i-1)
		results.append(probe.check("basket"))
		Leaves.greens(probe,0.,0.,i)
		results.append(probe.check("greens"))
		for width in [.64,.73,.8,.9]:
			Leaves.ground_leaves(probe,0.,width,i)
			results.append(probe.check("border %.2f" % width))
	Leaves.seedling(probe,0.,0.,0.)
	results.append(probe.check("seedling"))
	for i in 3:
		Leaves.tomato(probe,0.,0.,i)
		results.append(probe.check("tomato"))
	print("GARDEN ",results.size()," silhouettes, failures ",results.count(false))
	quit(int(false in results))
