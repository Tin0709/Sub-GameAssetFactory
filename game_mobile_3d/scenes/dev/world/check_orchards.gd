extends SceneTree
## Audit tree centres against the final transforms. Cover the porch, projections,
## annex, street approach and a safety margin beyond the eaves.
func _initialize():
	run.call_deferred()

func areas(b):
	var boxes=[Rect2(-b.width,-b.depth,2*b.width,2*b.depth)]
	if b.address=="Farm-S":boxes.append(Rect2(-3.26,-9.58,6.52,6.52))
	if b.address=="Six-W":boxes.append(Rect2(-5.,-13.75,10.,10.))
	var porch=b.spec[6]
	boxes.append(Rect2(-porch[0],b.depth,porch[0]+porch[1],porch[2]))
	var parts=preload("frontage.gd")
	if b.address in parts.BAY:boxes.append(parts.projection(b))
	if b.address in parts.RETURN:
		var s=parts.RETURN[b.address]
		boxes.append(Rect2(-b.width-s[0],b.depth-s[1],s[0],s[1]+porch[2]))
	if b.spec[7]!="none":
		var ext={"car":[3.58,6.51],"woodshed":[2.64,3.84],"bay":[2.,4.48]}[b.spec[7]]
		boxes.append(Rect2(b.width,-b.depth if b.spec[7]=="woodshed" else b.depth-ext[1],ext[0],ext[1]))
	return boxes

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var plan=current_scene.street.plan
	var trees=[]
	for n in plan.find_children("*","CollisionShape3D",true,false):
		if n.shape is BoxShape3D and n.shape.size.is_equal_approx(Vector3(.52,4,.52)):
			trees.append(n.global_position)
	var street_count=trees.size()
	for group in current_scene.valley.flora.stands.values():
		for tx in group:trees.append(tx.origin)
	var faults=0
	var edges=0
	var land=current_scene.valley
	var garden=land.flora.borders
	var row_trees=garden.windbreak
	var flags=OS.get_cmdline_user_args()
	if current_scene.mode=="World" and "--legacy-trees" not in flags and "block_row" not in flags:
		if row_trees.size()!=19:faults+=1
		if not ["open_oak","deep_oak","open_gardens"].any(func(flag):return flag in flags) and garden.lawn_corners.size()!=garden.YARDS.size():faults+=1
		for root in garden.lawn_corners:
			var min_gap=999.
			var other
			for t in trees:
				var d=Vector2(t.x-root.x,t.z-root.z).length()
				if d>.01 and d<min_gap:
					min_gap=d
					other=t
			for parcel in plan.yards:
				var home=parcel[2]
				if parcel[1].distance_to(Vector2(root.x,root.z))>24.:continue
				for part in home.solid.get_children():
					if not part is CollisionShape3D or not part.shape is BoxShape3D:continue
					var rect=part.global_transform*AABB(-.5*part.shape.size,part.shape.size)
					if rect.grow(.53).intersects(AABB(root,Vector3(.01,4.,.01))):
						print("Curb trunks hit ",root,home.address,rect)
						faults+=1
			if min_gap<3.6:
				print("Curb trunks close ",root,other,min_gap)
				faults+=1
		print("Curb trunks in yard ",garden.lawn_corners.size())
		var distance=999.
		for root in row_trees:
			if land.kind(root.x,root.z)!=13 or absf(land.ground(root.x,root.z)-root.y)>.001:faults+=1
			if root.z>0. and absf(root.x-119.)<5.6:faults+=1
			var found=0
			for i in street_count:
				var d=(trees[i]-root-Vector3.UP*2.).length()
				if d<.01:found+=1
				else:distance=minf(distance,d)
			if found!=1:faults+=1
			var cell=Vector2i(floori(root.x/50.),floori(root.z/50.))*50
			var placed=0
			for kind in [2,3,4,5]:
				for tree in land.flora.catalog[cell].get(kind,[]):
					if tree.origin.is_equal_approx(root):placed+=1
			if placed!=1:faults+=1
		if distance<2.65:faults+=1
		print("Windbreak matches ",row_trees.size()," min ",distance," faults ",faults)
	for row in plan.yards:
		var b=row[2]
		var zones=areas(b)
		for p in trees:
			if absf(row[1].x-p.x)>18. or absf(row[1].y-p.z)>18.:continue
			var f=b.to_local(p)
			var pos=Vector2(f.x,f.z)
			var alert=0
			for area in zones:
				if area.grow(.88).has_point(pos):alert=2
				elif area.grow(2.36).has_point(pos):alert=maxi(1,alert)
			if f.z>b.depth and f.z<12 and absf(f.x-b.entrance)<1.38:alert=2
			if alert==2:
				print("TRUNK ",b.address," ",p," ",pos)
				faults+=1
			elif alert==1:
				print("EDGE ",b.address," ",p)
				edges+=1
	print("TREES ",trees.size()," street ",street_count," landmarks ",plan.yards.size()," trunk ",faults," eave warnings ",edges)
	quit(int(faults>0 or street_count<60))
