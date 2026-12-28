extends SceneTree
# Flood the solid crown from the first stem, independently for the two levels.
func _initialize():
	run.call_deferred()

# An axis-aligned box alone cannot prove a tapered limb touches its
# parent. Test the convex corners against both sets of face normals
# and all cross-edge separating axes, at each retained detail level.
func hull(data,ids,n):
	var corners=PackedVector3Array()
	var axes=PackedVector3Array()
	var edges=PackedVector3Array()
	for j in range(n,n+36,3):
		var first:Vector3=data[ids[j]]
		var u:Vector3=data[ids[j+1]]-first
		var v:Vector3=data[ids[j+2]]-first
		var normal=u.cross(v)
		assert(normal.length_squared()>0.)
		axes.append(normal.normalized())
		for k in 3:
			var p:Vector3=data[ids[j+k]]
			if not corners.has(p):corners.append(p)
			edges.append((p-data[ids[j+(k+1)%3]]).normalized())
	return [corners,axes,edges]

func separate(a,b,axis:Vector3)->bool:
	var lo=INF
	var hi=-INF
	for p:Vector3 in a:
		var d=p.dot(axis)
		lo=minf(lo,d)
		hi=maxf(hi,d)
	var above=true
	var below=true
	for p:Vector3 in b:
		var d=p.dot(axis)
		if d>lo:below=false
		if d<hi:above=false
		if not above and not below:return false
	return above or below

func touches(a,b):
	for axis in a[1]+b[1]:
		if separate(a[0],b[0],axis):return false
	for u:Vector3 in a[2]:
		for v:Vector3 in b[2]:
			var axis=u.cross(v)
			if axis.length_squared()>1e-10 and separate(a[0],b[0],axis.normalized()):return false
	return true

func run():
	var grove=preload("grove.gd").new()
	root.add_child(grove)
	grove.add_child(grove.overview)
	if "bare_kit" not in OS.get_cmdline_user_args():
		grove.map={"cover_profile":preload("res://assets/graphics/biomes/creek_meadow.tres")}
	grove.bark_pass=true
	grove.forking="spiral_boughs" not in OS.get_cmdline_user_args()
	grove.weathered="straight_snag" not in OS.get_cmdline_user_args()
	var faults=0
	for id in range(7)+[8,9]:
		var kit=preload("canopy.gd").new()
		var data=kit.build(grove,id).surface_get_arrays(0)
		var ids=data[Mesh.ARRAY_INDEX]
		var points=data[Mesh.ARRAY_VERTEX]
		var uv=data[Mesh.ARRAY_TEX_UV]
		var low=data[Mesh.ARRAY_TEX_UV2]
		if grove.map!=null:
			for i in points.size():
				if uv[i].x<-.1 and uv[i].x>-.36 and not points[i].is_equal_approx(points[i].snapped(Vector3.ONE*.125)):
					faults+=1
		var leaves:Array[AABB]=[]
		var apples:Array[AABB]=[]
		var boxes=[]
		var hulls=[]
		var fruit=0
		var low_leaves=0
		var leaf_boxes=0
		var arms=Vector2i.ZERO
		var n=0
		while n<ids.size():
			if uv[ids[n]].x>1.5:
				n+=12
				continue
			var box=AABB(points[ids[n]],Vector3.ZERO)
			for j in 36:box=box.expand(points[ids[n+j]])
			if uv[ids[n]].x==-.25:leaf_boxes+=1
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
				apples.append(box)
				for j in 36:
					if not is_equal_approx(uv[ids[n+j]].x,-.42) or uv[ids[n+j]].y!=0.:faults+=1
			if grove.map!=null and uv[ids[n]].x<-.1 and uv[ids[n]].x>-.36:
				if not box.has_volume():faults+=1
				for b in leaves:
					if not box.intersects(b):continue
					for axis in 3:
						if box.position[axis]==b.position[axis] or box.end[axis]==b.end[axis]:
							print("CROWN ",id," coincident shelf ",axis," ",box," ",b)
							faults+=1
				leaves.append(box)
			boxes.append(box)
			hulls.append(hull(points,ids,n))
			n+=36
		if id in [3,4,5] and grove.forking and leaf_boxes!=24:faults+=1
		if arms!=(Vector2i(2,2) if id>=8 else Vector2i.ZERO):faults+=1
		if low_leaves!=(14 if id>=8 else 0) or fruit!=(12 if id>=8 else 0):
			print("Tree ",id," unexpected fruit tags ",fruit," or leaf tags ",low_leaves)
			faults+=1
		if grove.map!=null:
			for apple in apples:
				var visible=0
				for corner in 8:
					var covered=false
					for leaf in leaves:
						if leaf.has_point(apple.get_endpoint(corner)):covered=true
					if not covered:visible+=1
				if visible==0 or visible==8:
					print("CROWN ",id," buried or detached fruit ",apple)
					faults+=1
		for count in [boxes.size(),kit.core]:
			if not count:continue
			var loose=range(1,count)
			var stack=[0]
			while not stack.is_empty():
				var current=stack.pop_back()
				for k in loose.duplicate():
					if boxes[current].intersects(boxes[k]) and touches(hulls[current],hulls[k]):
						loose.erase(k)
						stack.append(k)
			if loose.size():
				print("CROWN ",id," / ",count," loose ",loose)
				faults+=1
		print("TREE ",id," vertices ",points.size()," tris ",ids.size()/3," far ",kit.core*12)
	quit(int(faults>0))
