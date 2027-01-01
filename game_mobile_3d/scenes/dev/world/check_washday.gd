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
	var flag=wash.banner
	assert(flag and flag.global_basis.x.dot(wash.BREEZE.normalized())>.84)
	var pattern=wash.silk.get_shader_parameter("stripes").get_image()
	var stars=0
	for y in 35:
		for x in 48:
			if pattern.get_pixel(x,y).r>.8:stars+=1
	assert(stars==250 and pattern.has_mipmaps())
	for i in 13:assert((pattern.get_pixel(77,5*i+2).g>.6)==(i%2==1))
	for params in [[5.,0,false,false,1.],[6.,1,false,false,.43],[48.,0,false,false,.5],[50.,2,false,false,0.],[65.,0,false,false,0.],[5.,0,true,false,0.],[6.,0,false,true,0.]]:
		var pos=flag.global_position+Vector3.RIGHT*params[0]
		wash.quality=params[1]
		wash.update(.125,pos,Vector3.RIGHT if params[2] else Vector3.LEFT,params[3])
		var wind=wash.silk.get_shader_parameter("breeze")
		assert(is_equal_approx(wind.y,params[4]))
		if params[4]>0.:assert(is_equal_approx(wind.x,wash.clock))
		else:assert(wind==Vector2.ZERO)
	print("WASHDAY Park Street 50 marks, 13 stripes, 7 wind states")
	var chart=w.valley.mat.get_shader_parameter("plot_contact").get_image()
	var survey=w.valley.mat.get_shader_parameter("survey").get_image()
	var checked=0
	var peak=0.
	for rail in wash.lines:
		for x in [-2.18,2.18]:
			var pt=rail.home.global_transform*rail.frame*Vector3(x,0,0)
			var at=Vector2(pt.x,pt.z)
			var stamp=survey.get_pixelv(Vector2i(at.floor())-w.valley.offset)
			var uv=Vector2(stamp.g8,stamp.b8)+at-at.floor()
			if stamp.r8 in [0,2]:
				var strip=w.valley.mat.get_shader_parameter("park_back")
				var rel=at-Vector2(strip.x,strip.y)
				var slot=int(strip.z)+floori(rel.x/28.)
				uv=Vector2(slot%8,slot/8)*32.+Vector2(2.+fposmod(rel.x,28.),2.+rel.y)
			else:assert(stamp.r8>=20 and stamp.r8<=27)
			assert(chart.get_pixelv(Vector2i(uv*3.)).r>.75)
		var eye=rail.center+rail.home.global_basis*rail.frame.basis.z*4.
		var aim=(rail.center-eye).normalized()
		w.street.plan.update_houses(eye,eye,false)
		assert(rail.home.active)
		var all_parts=[]
		for i in 5:
			var group=rail.clothes[i]
			var style=preload("backyard.gd").WASH[rail.home.address][i][0]
			assert(group.size()==(6 if style=="b" else 8))
			assert(group.filter(func(p):return p[3]).size()==(2 if style in ["t","s"] else 4))
			all_parts.append_array(group)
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
			var flex=[0.,0.,0.,0.,0.]
			for tick in 120:
				wash.update(.05,eye,aim,false)
				assert(rail.moved)
				for i in 5:
					var hinge=rail.pivot+rail.frame.basis.z*(.38 if i%2 else -.38)
					var base=[null,null]
					for p in rail.clothes[i]:
						var actual=p[0].get_instance_transform(p[1])
						var diff=actual*p[2].affine_inverse()
						var part=int(p[3])
						if base[part]==null:base[part]=diff
						assert(diff.basis.is_equal_approx(base[part].basis))
						assert(diff.origin.distance_to(base[part].origin)<.0001)
						assert(absf(diff.basis.determinant()-1.)<.0001)
						furthest=maxf(furthest,actual.origin.distance_to(p[2].origin))
						checked+=1
					assert((base[0]*hinge).distance_to(hinge)<.0001)
					var seam=rail.seams[i]
					assert((base[0]*seam).distance_to(base[1]*seam)<.0001)
					var angle=base[0].basis.y.angle_to(base[1].basis.y)
					assert(angle<.22)
					flex[i]=maxf(flex[i],angle)
				for p in mounts:assert(p[0].get_instance_transform(p[1])==p[2])
			assert(furthest>.012 and furthest<.32)
			assert(flex.min()>.002)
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
