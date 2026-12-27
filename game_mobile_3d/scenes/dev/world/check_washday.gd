extends SceneTree
# Real rendering backend required to read the collision-free fabric batches.
func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	w.manual=true
	var wash=w.wash
	assert(wash.lines.size()==6)
	var checked=0
	var peak=0.
	for rail in wash.lines:
		var eye=rail.center+rail.home.global_basis*rail.frame.basis.z*4.
		var aim=(rail.center-eye).normalized()
		w.street.plan.update_houses(eye,eye,false)
		assert(rail.home.active)
		var all_parts=[]
		for group in rail.clothes:
			assert(group.size() in [3,5])
			all_parts.append_array(group)
		assert(all_parts.size()==19)
		var mounts=[]
		for item in rail.home.furniture_rows:
			if item.id!="creek.washline":continue
			for span in item.bins.values():
				var mesh=rail.home.shared_batches[span[4]]
				for j in range(span[0],span[1]):
					if all_parts.any(func(p):return p[0]==mesh and p[1]==j):continue
					mounts.append([mesh,j,mesh.get_instance_transform(j)])
		assert(mounts.size()==18)
		for q in [0,1]:
			wash.quality=q
			wash.clock=0.
			var furthest=0.
			for tick in 120:
				wash.update(.05,eye,aim,false)
				assert(rail.moved)
				for i in 5:
					var hinge=rail.pivot+rail.frame.basis.z*(.38 if i%2 else -.38)
					var base
					for p in rail.clothes[i]:
						var actual=p[0].get_instance_transform(p[1])
						var diff=actual*p[2].affine_inverse()
						if base==null:base=diff
						assert((diff*hinge).distance_to(hinge)<.0001)
						assert(diff.basis.is_equal_approx(base.basis))
						assert(diff.origin.distance_to(base.origin)<.0001)
						assert(absf(diff.basis.determinant()-1.)<.0001)
						furthest=maxf(furthest,actual.origin.distance_to(p[2].origin))
						checked+=1
				for p in mounts:assert(p[0].get_instance_transform(p[1])==p[2])
			assert(furthest>.012 and furthest<.30)
			if q==0:peak=furthest
			else:assert(absf(furthest/peak-.43)<.01)
		print(rail.home.address," peak motion ",peak)
		for state in [[eye,-aim,false,0],[eye,aim,true,0],[eye,aim,false,2],[eye-aim*21.,aim,false,0]]:
			wash.quality=0
			wash.update(.1,eye,aim,false)
			wash.quality=state[3]
			wash.update(.1,state[0],state[1],state[2])
			assert(not rail.moved)
			for p in all_parts:assert(p[0].get_instance_transform(p[1])==p[2])
		wash.update(.1,eye,aim,false)
		w.street.plan.update_houses(eye+Vector3.RIGHT*105.,eye,false)
		wash.update(.1,eye,aim,false)
		assert(not rail.home.active and not rail.moved)
	print("WASHDAY ",checked," poses across six yards, restored")
	quit()
