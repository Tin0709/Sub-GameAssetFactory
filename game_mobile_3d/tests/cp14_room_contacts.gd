extends SceneTree
## Run with --audio-driver Dummy --rendering-method mobile --script
## res://tests/cp14_room_contacts.gd [-- --select Oak-1 SF-10].
## Broad phase only. Review visually before adjusting any mesh. Reject boxes
## that simply touch and keep intentionally shared subparts of one item together.
const Sites=preload("res://scenes/dev/world/cp14/garden_sites.gd")
var items=0
var opening_checks=0
var decor_checks=0
var weave_checks=0
var pull_checks=0
var crowns=0
var pairs=0
var support_checks=0
var support_groups=0
var warnings=0
var unit=AABB(-Vector3.ONE*.5,Vector3.ONE)
func _initialize():run.call_deferred()
func run():
	if DisplayServer.get_name()=="headless":
		printerr("A live renderer is required for MultiMesh transforms")
		quit(2)
		return
	for id in Sites.SITES:
		if "--select" in OS.get_cmdline_user_args() and id not in OS.get_cmdline_user_args():continue
		set_meta("architecture_yard",id)
		change_scene_to_file("res://scenes/dev/architecture/ArchitectureLab.tscn")
		await scene_changed
		var s=current_scene.get_node("Bowen" if id=="Oak-1" else id)
		await process_frame
		audit(s.home,id)
		check_weaves(s.home,id)
		check_supports(s.home,id)
		check_pullout(s.home,id)
		garden(s,id)
	print("MOUNT CHECKS ",support_checks," in ",support_groups," groups")
	print("PULLOUT CHECKS ",pull_checks)
	print("WEAVE CHECKS ",weave_checks)
	print("WALL CONTACTS ",opening_checks," FREE DECOR ",decor_checks)
	print("GEOMETRY crowns ",crowns," items ",items," pairs ",pairs," suspects ",warnings)
	quit(int(not items or warnings>0))
func audit(b,id):
	var bodies=[]
	var mesh=[]
	var seen={}
	for row in b.furniture_rows:
		var label=str(row.id.trim_prefix("creek."),"/",row.slot," @",row.frame.origin.snapped(Vector3.ONE*.01))
		for j in range(row.first,row.last):seen[j]=label
		items+=1
		for span in row.bins.values():
			var mm=b.batch_nodes[span[4]].multimesh
			for idx in range(span[0],span[1]):
				var tr=mm.get_instance_transform(idx)
				var box=tr*unit
				if box.size[box.size.min_axis_index()]>.011:
					mesh.append([label,box])
	for j in b.solid.get_child_count():
		var shape=b.solid.get_child(j)
		if not shape.shape is BoxShape3D:continue
		var box=shape.transform*AABB(-shape.shape.size*.5,shape.shape.size)
		if box.end.y<.08 or box.position.y>6.12:continue
		bodies.append([seen.get(j,"shell"+str(j)+"@"+str(box.get_center().snapped(Vector3.ONE*.01))),box])
	print("COUNT ",id," ",mesh.size()," pieces ",bodies.size()," hulls")
	check(id,bodies,{},true)
	check(id,mesh,{},false)
	check_openings(b,id,mesh)

# The interior frame includes the window stool and curtain folds, which
# correctly have no physics hull. Compare their actual mesh extents to
# independent furnishings. Skip floor contact and fixtures that deliberately
# tie into the facade (e.g. a wall bracket or the surround of a fireplace).
func check_openings(b,id,mesh):
	var shell=[]
	# A porch planter can be in the outside batch. Exclude furniture from
	# the shell so the test never compares a pot against its own bounds.
	var assigned={}
	for row in b.furniture_rows:
		for span in row.bins.values():
			if not assigned.has(span[4]):assigned[span[4]]={}
			for i in range(span[0],span[1]):assigned[span[4]][i]=true
	# The two sliding bathroom leaves deliberately retract into the wall.
	# Exclude just their own instances, never the rest of the shared batch.
	var moving=b.get("wash_leaves")
	if moving:
		var bucket=moving.bucket
		if not assigned.has(bucket):assigned[bucket]={}
		for i in moving.rest.size():assigned[bucket][moving.index+i]=true
	var loose=[]
	for key in b.batch_nodes:
		var layer=key.get_slice("/",0)
		if layer not in ["walls","up","outside","decor","decor_up"]:continue
		var mm=b.batch_nodes[key].multimesh
		var indices=assigned.get(key,{})
		for j in mm.instance_count:
			if indices.has(j):continue
			var a=mm.get_instance_transform(j)*unit
			if layer in ["decor","decor_up"]:
				# The tile finish under the bath fixtures sits 14 mm proud.
				# Keep actual loose rugs (18 mm) in the chair/door check.
				if a.size.y<=.021 and minf(a.size.x,a.size.z)>2. and fposmod(a.end.y,3.2)<.015:continue
				if a.size[a.size.min_axis_index()]>.006:loose.append(a)
			elif a.end.y>.15 and a.size[a.size.min_axis_index()]>.011:shell.append(a)
	check_decor(id,loose,shell,mesh)
	shell.sort_custom(func(a,c):return a.position.x<c.position.x)
	var problems={}
	for row in mesh:
		var name=row[0]
		if name.get_slice("/",0) not in ["bed","wardrobe","chest","mirror","sofa","table","finley_piano","planter","bolt","fridge","chair","laundry","lending_case","console_radio","dye_horse","seed_press","changing_bench","art_bins","dress_form","toolbox","pool_basket","canning","rail_table","seed_frame","fabric_shop","fair_chest","dog_cot","sand_bench","flower_wrap","quilt_ladder","grill_cart","ticket_case","chalk_desk","plant_press","weather_desk","sample_rack","music_case","fruit_scale","yarn_reel","honey_counter","glass_case","field_pack","fort_chest"]:continue
		var part=row[1]
		if part.end.y<.15:continue
		opening_checks+=1
		for a in shell:
			if a.position.x>=part.end.x:break
			if not part.intersects(a):continue
			var overlap=part.intersection(a)
			if overlap.size[overlap.size.min_axis_index()]<.009:continue
			if not problems.has(name) or overlap.get_volume()>problems[name].get_volume():
				problems[name]=overlap
	for name in problems:
		print("REVEAL ",id," ",name," ",problems[name])
		warnings+=1

# Untagged keepsakes are batched outside the inspector records. Test their
# fitted boxes against independent furniture and the wall, including trim.
func check_decor(id,loose,shell,mesh):
	if loose.is_empty():return
	decor_checks+=loose.size()
	var fixed=mesh.duplicate()
	for box in shell:fixed.append(["shell",box])
	fixed.sort_custom(func(a,b):return a[1].position.x<b[1].position.x)
	var problems={}
	for box in loose:
		for row in fixed:
			if row[1].position.x>=box.end.x:break
			if not row[1].intersects(box):continue
			var hit=row[1].intersection(box)
			if hit.size[hit.size.min_axis_index()]<.006:continue
			var item=row[0]
			if not problems.has(item) or hit.get_volume()>problems[item].get_volume():
				problems[item]=hit
	for item in problems:
		print("DECOR ",id," ",item," ",problems[item])
		warnings+=1

func check(id,boxes,suspects,hulls):
	boxes.sort_custom(func(a,b):return a[1].position.x<b[1].position.x)
	for j in boxes.size():
		var row=boxes[j]
		var a=row[1]
		for k in range(j+1,boxes.size()):
			var other=boxes[k]
			var b=other[1]
			if b.position.x>=a.end.x:break
			if row[0]==other[0] or not a.intersects(b):continue
			if hulls and row[0].begins_with("shell") and other[0].begins_with("shell"):continue
			pairs+=1
			var overlap=a.intersection(b)
			if overlap.size[overlap.size.min_axis_index()]<(.035 if hulls else .012):continue
			var key=[row[0],other[0]]
			key.sort()
			var v=overlap.get_volume()
			if not suspects.has(key) or v>suspects[key].get_volume():suspects[key]=overlap
	for key in suspects:
		var hit=suspects[key]
		print("HULL " if hulls else "PART ",id," ",key," ",hit.size.snapped(Vector3.ONE*.001))
		warnings+=1

# Check the actual courtyard trees. The room itinerary cannot catch leaves
# passing through a window, and many porches extend beyond the house box.
func garden(study,id):
	var b=study.home
	var parts=[]
	var h=6.2 if b.upper!=null else 3.
	parts.append(AABB(Vector3(-b.width,0.,-b.depth),Vector3(2.*b.width,h,2.*b.depth)))
	for key in ["roof","walls","up"]:
		if not b.layers.has(key):continue
		for piece in b.layers[key].get_children():
			if not piece is MultiMeshInstance3D:continue
			var local=b.global_transform.affine_inverse()*piece.global_transform
			var mm=piece.multimesh
			for i in mm.instance_count:
				var shell=local*mm.get_instance_transform(i)*unit
				if shell.end.y>1.8:parts.append(shell)
	var bark=study.find_child("Bowen_Bark",true,false)
	var nodes=study.trees.map(func(t):return t[2])
	if bark:nodes.append(bark)
	if not bark or study.trees.is_empty() or parts.size()==1:
		warnings+=1
		print("INCOMPLETE ",id," crown or shell missing")
	for node in nodes:
		var local=b.global_transform.affine_inverse()*node.global_transform
		var region=local*node.mesh.get_aabb()
		var shell=parts.filter(func(box):return box.intersects(region))
		var hits=0
		var sample=AABB()
		for i in node.mesh.get_surface_count():
			var points=node.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			if points.size()%4!=0:
				warnings+=1
				print("INCOMPLETE ",id," garden mesh is no longer quad based")
				continue
			# Yard leaves and branches are emitted as sets of four corners.
			for j in range(0,points.size(),4):
				var bounds=AABB(local*points[j],Vector3.ZERO)
				for k in range(1,4):bounds=bounds.expand(local*points[j+k])
				if bounds.end.y<1.8:continue
				for box in shell:
					if bounds.intersects(box):
						hits+=1
						sample=bounds
						break
		if hits:
			warnings+=1
			print("TREE ",id," ",node.name," ",hits," faces near ",sample.get_center())
	crowns+=study.trees.size()

# A print-only quad has no depth, so probe the real mesh. Require a
# supported centre and four edges, including the raised screened porch.
func check_weaves(b,id):
	var floor_boxes=[]
	for key in b.batch_nodes:
		if key.get_slice("/",0) not in ["walls","up","outside","decor","decor_up"]:continue
		var mm=b.batch_nodes[key].multimesh
		var aabb=mm.mesh.get_aabb()
		for i in mm.instance_count:
			var a=mm.get_instance_transform(i)*aabb
			if a.size.y<.004 or maxf(a.size.x,a.size.z)<.7:continue
			if a.end.y<-.01 or a.end.y>3.24:continue
			floor_boxes.append(a)
	for row in b.furniture_rows:
		if row.id not in ["creek.rug","creek.toys"]:continue
		for span in row.bins.values():
			var mm=b.batch_nodes[span[4]].multimesh
			for i in range(span[0],span[1]):
				var a=mm.get_instance_transform(i)*mm.mesh.get_aabb()
				var p=a.get_center()
				var ok=a.size.y>.003
				for delta in [Vector2.ZERO,Vector2(-.48,-.48),Vector2(.48,-.48),Vector2(.48,.48),Vector2(-.48,.48)]:
					var x=p.x+delta.x*a.size.x
					var z=p.z+delta.y*a.size.z
					var found=false
					for f in floor_boxes:
						if absf(f.end.y-a.position.y)>.001:continue
						if x<f.position.x-.016 or x>f.end.x+.016 or z<f.position.z-.016 or z>f.end.z+.016:continue
						found=true
						break
					if not found:
						ok=false
						break
				if not ok:
					print("WEAVE ",id," ",row.id," ",row.slot," ",a)
					warnings+=1
				weave_checks+=1

# A path to the side of a chair doesn't guarantee it can be pulled
# out. Sweep 45 cm behind the backrest in the chair's own axes using
# the actual furniture and partition hulls. No moving furniture in play.
func check_pullout(b,id):
	for row in b.furniture_rows:
		if row.id!="creek.chair":continue
		var seat=b.solid.get_child(row.first)
		var tr=Transform3D(row.frame.basis,seat.position).affine_inverse()
		var half=seat.shape.size*.5
		var sweep=AABB(Vector3(-half.x,-half.y+.03,half.z),Vector3(half.x*2.,1.,.45))
		pull_checks+=1
		for i in b.solid.get_child_count():
			if i>=row.first and i<row.last:continue
			var obstacle=b.solid.get_child(i)
			if not obstacle.shape is BoxShape3D:continue
			var a=(tr*obstacle.transform)*AABB(-.5*obstacle.shape.size,obstacle.shape.size)
			if not sweep.intersects(a):continue
			print("PULLOUT ",id," ",row.slot," gap ",snappedf(a.position.z-half.z,.001)," ",a)
			warnings+=1

# Flood-fill all interior mesh parts. A tagged item can itself be floating
# and must never be treated as a structural anchor for other decor. A bracket
# or pin may be the group's only support. This is a contact test on mesh AABBs,
# not a claim that the anchor is strong enough or free of overlap.
func check_supports(b,id):
	var assigned={}
	for row in b.furniture_rows:
		for span in row.bins.values():
			for i in range(span[0],span[1]):assigned[[span[4],i]]=row.id
	var root=[]
	var names={}
	var loose=[]
	for key in b.batch_nodes:
		var layer=key.get_slice("/",0)
		if layer not in ["walls","up","outside","decor","decor_up","ceiling","shell"]:continue
		var mm=b.batch_nodes[key].multimesh
		var aabb=mm.mesh.get_aabb()
		for i in mm.instance_count:
			var a=mm.get_instance_transform(i)*aabb
			if layer in ["decor","decor_up"]:
				loose.append(a)
				names[a]=assigned.get([key,i],"trim")
				support_checks+=1
			else:root.append(a)
	while not loose.is_empty():
		var q=[loose.pop_back()]
		var bounds=q[0]
		var fastened=false
		var n=0
		while n<q.size():
			var reach=q[n].grow(.004)
			n+=1
			if not fastened:
				for a in root:
					if reach.intersects(a):
						fastened=true
						break
			var i=loose.size()-1
			while i>=0:
				if reach.intersects(loose[i]):
					var a=loose.pop_at(i)
					bounds=bounds.merge(a)
					q.append(a)
				i-=1
		support_groups+=1
		if not fastened:
			warnings+=1
			print("FREE ",id," ",names[q[0]]," ",q.size()," ",bounds)
