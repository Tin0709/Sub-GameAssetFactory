extends SceneTree
# Flood the solid crown from the first stem, independently for the two levels.
func _initialize():
	run.call_deferred()

func run():
	var grove=preload("grove.gd").new()
	root.add_child(grove)
	grove.add_child(grove.overview)
	grove.bark_pass=true
	grove.weathered="straight_snag" not in OS.get_cmdline_user_args()
	var faults=0
	for id in range(7)+[8,9]:
		var kit=preload("canopy.gd").new()
		var data=kit.build(grove,id).surface_get_arrays(0)
		var ids=data[Mesh.ARRAY_INDEX]
		var points=data[Mesh.ARRAY_VERTEX]
		var uv=data[Mesh.ARRAY_TEX_UV]
		var low=data[Mesh.ARRAY_TEX_UV2]
		var boxes=[]
		var fruit=0
		var low_leaves=0
		var arms=Vector2i.ZERO
		var n=0
		while n<ids.size():
			if uv[ids[n]].x>1.5:
				n+=12
				continue
			var box=AABB(points[ids[n]],Vector3.ZERO)
			for j in 36:box=box.expand(points[ids[n+j]])
			if uv[ids[n]].x==.0625:
				var height=low[ids[n]].x
				if height<=0. or box.position.y<height:faults+=1
				for j in 36:
					if low[ids[n+j]].x!=height:faults+=1
			if uv[ids[n]].x==.125:
				if uv[ids[n]].y==-1.:arms.x+=1
				if uv[ids[n]].y==-2.:arms.y+=1
			if is_equal_approx(uv[ids[n]].x,-.3):
				low_leaves+=1
				for j in 36:
					if not is_equal_approx(uv[ids[n+j]].x,-.3) or uv[ids[n+j]].y!=0.:faults+=1
			if uv[ids[n]].x<-.36:
				fruit+=1
				for j in 36:
					if not is_equal_approx(uv[ids[n+j]].x,-.42) or uv[ids[n+j]].y!=0.:faults+=1
			boxes.append(box)
			n+=36
		if arms!=(Vector2i(2,2) if id>=8 else Vector2i.ZERO):faults+=1
		if low_leaves!=(14 if id>=8 else 0) or fruit!=(12 if id>=8 else 0):
			print("Tree ",id," unexpected fruit tags ",fruit," or leaf tags ",low_leaves)
			faults+=1
		for count in [boxes.size(),kit.core]:
			if not count:continue
			var loose=range(1,count)
			var stack=[0]
			while not stack.is_empty():
				var current=boxes[stack.pop_back()]
				for k in loose.duplicate():
					if current.intersects(boxes[k]):
						loose.erase(k)
						stack.append(k)
			if loose.size():
				print("CROWN ",id," / ",count," loose ",loose)
				faults+=1
		print("TREE ",id," vertices ",points.size()," tris ",ids.size()/3," far ",kit.core*12)
	quit(int(faults>0))
