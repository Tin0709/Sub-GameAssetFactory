extends SceneTree
## Verify the actual indexed stream, since a segment-order regression can
## bridge stalks, open a row or isolate an ear in the low-resolution mesh.
func _initialize():
	run.call_deferred()
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var plants=current_scene.valley.flora.herbs
	var faults=0
	for crop in [6,7,8,19]:
		var data=plants[crop].surface_get_arrays(0)
		var points=data[Mesh.ARRAY_VERTEX]
		var uv=data[Mesh.ARRAY_TEX_UV]
		var full=data[Mesh.ARRAY_INDEX]
		var far=plants[crop].get_meta("far_indices") if plants[crop].has_meta("far_indices") else preload("haymaking.gd").distant_row(full) if crop==19 else preload("cereal.gd").cut(full,crop)
		var before=faults
		var levels=[full,far]
		if plants[crop].has_meta("mid_indices"):
			var middle=plants[crop].get_meta("mid_indices")
			if middle.size()!=62*3 or middle.size()>=full.size(): faults+=1
			levels.insert(1,middle)
		for tri in levels:
			for i in range(0,tri.size(),3):
				var v=points[tri[i]]
				var a=points[tri[i+1]]
				var b=points[tri[i+2]]
				if (v-a).cross(v-b).length()<.00002:faults+=1
				if crop==19:
					# On a two-sided surface reversed triangles turn black in sunlight.
					var normals=data[Mesh.ARRAY_NORMAL]
					var outward=normals[tri[i]]+normals[tri[i+1]]+normals[tri[i+2]]
					if (a-v).cross(b-v).dot(outward)>=0.:faults+=1
					if uv[tri[i]].x!=.3125:faults+=1
				if crop==19 and tri==far and i<24:
					if maxf(v.x,maxf(a.x,b.x))-minf(v.x,minf(a.x,b.x))<1.:faults+=1
				if crop in [6,7] and plants[crop].has_meta("far_indices"):
					for k in [tri[i],tri[i+1],tri[i+2]]:
						if not Rect2(0,0,1,1).has_point(uv[k]):faults+=1
					if far.size()!=12:faults+=1
				elif crop<8:
					for k in [tri[i],tri[i+1],tri[i+2]]:
						var lift=maxf(0.,points[k].y)*(.5 if crop==7 else 1.)
						if absf(uv[k].y-lift)>.001 or absf(uv[k].x-1.25)>.001:faults+=1
		print("Cereal ",crop," triangles ",full.size()/3," -> ",far.size()/3," faults ",faults-before)
	if current_scene.valley.flora.corn_mat:
		faults+=await check_rows(current_scene)
		faults+=check_horizon(current_scene.valley,7)
		if current_scene.valley.flora.wheat_mat:
			faults+=check_horizon(current_scene.valley,6)
			faults+=await check_wheat(current_scene)
	quit(int(faults!=0))

func check_rows(w):
	var flora=w.valley.flora
	var initial=flora.corn_style
	var errors=0
	w.teleport(438.5,-304.5)
	await process_frame
	for variant in 4:
		var baseline={}
		for stamp in 3:
			var count=0
			for root in w.valley.near.values():
				for node in root.get_children():
					if not node.has_meta("corn_rows"):continue
					var mm=node.multimesh
					var active=flora.corn_style!="old"
					if mm.mesh!=flora.herbs[7] or mm.use_custom_data!=active:errors+=1
					if active!=node.has_node("Volunteer"):errors+=1
					if stamp==0:baseline[node]=mm.buffer
					if stamp==2 and baseline[node]!=mm.buffer:errors+=1
					count+=mm.instance_count
					for i in mm.instance_count:
						var p=mm.get_instance_transform(i).origin
						if w.valley.kind(p.x,p.z)!=7 or absf(p.y-w.valley.ground(p.x,p.z))>.05:errors+=1
			if not count:errors+=1
			if stamp<2:w.cycle_state()
			print("ROWS ",flora.corn_style," ",stamp," ",count," instances, faults ",errors)
		w._unhandled_input(keypress(KEY_F7))
		await process_frame
	if flora.corn_style!=initial:errors+=1
	return errors

func keypress(code):
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	return event

# Check every square metre under each distant stand, including the four
# diagonal neighbours on bends in the field and at tractor turnarounds.
func check_horizon(valley,species):
	var root=valley.flora.distant_corn if species==7 else valley.flora.distant_wheat
	if not root:return 0
	var count=0
	var faults=0
	var stamped={}
	for cluster in root.get_children():
		var mm=cluster.multimesh
		for j in mm.instance_count:
			var tr=mm.get_instance_transform(j)
			var extent=(tr.basis.x.abs()+tr.basis.z.abs())*1.5
			var lo=tr.origin-extent
			var hi=tr.origin+extent
			count+=1
			for z in range(roundi(lo.z),roundi(hi.z)):
				for x in range(roundi(lo.x),roundi(hi.x)):
					var cell=Vector2i(x,z)
					if valley.kind(x,z)!=species or stamped.has(cell) or absf(valley.ground(x,z)-tr.origin.y)>.01:
						if faults<4:print("ROWS overhang ",cell," ",valley.kind(x,z)," ",tr.origin)
						faults+=1
					var east_west=valley.land[3*valley.index(x,z)+2]>127
					if east_west!=(absf(tr.basis.x.x)>.1):faults+=1
					stamped[cell]=true
	var expected=0
	for i in range(0,valley.land.size(),3):
		if valley.land[i]==species:expected+=1
	faults+=abs(expected-stamped.size())
	print("ROWS horizon ",species," ",count," stands ",stamped.size()," square metres, faults ",faults)
	return faults+int(count==0)

func check_wheat(world):
	var valley=world.valley
	var flora=valley.flora
	var errors=0
	var counts=[]
	for pos in [Vector2(266.,9.),Vector2(412.,89.),Vector2(-211.,425.)]:
		world.teleport(pos.x,pos.y)
		for j in 12:await process_frame
		var patches=[]
		var count=0
		for cell in valley.near.values():
			for node in cell.get_children():
				if not node is MultiMeshInstance3D or node.multimesh.mesh!=flora.herbs[6]:continue
				patches.append(node)
				var mm=node.multimesh
				count+=mm.instance_count
				for i in mm.instance_count:
					var p=mm.get_instance_transform(i).origin
					if valley.kind(p.x,p.z)!=6 or absf(p.y-valley.ground(p.x,p.z))>.05:errors+=1
					if not mm.use_custom_data or mm.get_instance_custom_data(i).a!=0.:errors+=1
		if count==0:errors+=1
		counts.append(count)
		for layer in [1,2,0]:
			valley.show_nature(layer)
			if flora.distant_wheat.is_visible_in_tree()!=(layer==0):errors+=1
			for node in patches:
				if node.visible!=(layer==0):errors+=1
		world.cycle_state()
		if not flora.wheat_mat.get_shader_parameter("aged"):errors+=1
		world.cycle_state()
		if flora.wheat_mat.get_shader_parameter("aged"):errors+=1
	print("ROWS wheat nearby ",counts," faults ",errors)
	return errors
