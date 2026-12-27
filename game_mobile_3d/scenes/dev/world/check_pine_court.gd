extends "check_roads.gd"
## Pine Hollow in World. Sweep a guest car through the court, then walk
## from the crossing to the desk, along the porch to 102 and back out.
const AISLE=-36.70
const BAY=-32.68
const CROSSING=Vector2(69.94,AISLE)
const OFFICE=Vector2(69.94,-25.16)
const ROOM=Vector2(80.24,-25.92)
const PORCH=Vector2(69.94,-28.92)
const DOOR=Vector2(81.59,-28.92)
const INSIDE=Vector2(81.59,-25.92)
const WALK=[PORCH,OFFICE,PORCH,DOOR,INSIDE,ROOM,INSIDE,DOOR,PORCH,CROSSING]
var phase:String

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	world=current_scene
	var plan=world.street.plan
	var lodge=plan.get_node_or_null("Pine Hollow")
	if not lodge:
		print("PINE COURT missing Pine Hollow in World")
		quit(1)
		return
	if DisplayServer.get_name()!="headless":
		check_surface(plan)
		if "paving" in OS.get_cmdline_user_args():
			quit(int(failed>0))
			return
	var jade=world.street.player
	probe.shape=hull
	probe.collision_mask=1
	probe.exclude=[jade.get_rid()]
	for aged in [false,true]:
		phase="after" if aged else "1996"
		if plan.market.aged!=aged:world.cycle_state()
		world.teleport(CROSSING.x,CROSSING.y)
		for i in 12:await physics_frame
		if lodge.aged!=aged or lodge.layers.story.visible!=aged:
			print("PINE COURT ",phase," lodge age ",lodge.aged," closure ",lodge.layers.story.visible)
			failed+=1
		parked("Fishing wagon",81.33)
		parked("East guest",93.57)
		drive()
		section(phase+" Reception crossing",[CROSSING,PORCH],1.4,.5,1.95)
		section(phase+" Porch to 102",[PORCH,DOOR],1.05,.5,1.95)
		await visit(jade,lodge)
	print("PINE COURT ",count," collision samples, ",failed," failures")
	quit(int(failed>0))

func parked(label,x):
	# A missing or sideways vehicle must fail even if the aisle is clear.
	hull.size=Vector3(.1,.14,.1)
	for dz in [-1.86,0.,1.86]:
		var p=Vector3(x,.61,BAY+dz)
		probe.transform=Transform3D(Basis.IDENTITY,p)
		var hits=world.get_world_3d().direct_space_state.intersect_shape(probe)
		count+=1
		if not hits.any(func(hit):return hit.collider==world.street.plan.solid):
			print("PINE COURT ",phase," missing ",label," collision at ",p)
			failed+=1

func drive():
	# Check the full original highway entrance as well as the two turns.
	section(phase+" North",[Vector2(86,-49),Vector2(86,-39)],2.,4.7,1.85)
	for side in [-1.,1.]:
		var turn=[]
		for i in 37:
			var a=PI*i/72.
			turn.append(Vector2(86+side*3.7*(1.-cos(a)),AISLE-3.7*(1.-sin(a))))
		section(phase+" North turn "+str(side),turn,2.,4.7,1.85)
	# Ease across the offset from the side road before the first stall.
	var west=[]
	var start=Vector2(60,-34)
	var radius=BAY-AISLE
	var join=Vector2(72.15-radius,AISLE)
	for i in 33:
		west.append(start.bezier_interpolate(start+Vector2(3.1,0),join-Vector2(3.1,0),join,i/32.))
	west.append(Vector2(93.57,AISLE))
	section(phase+" West through court",west,2.,4.7,1.85)
	# The bumper clears the 156 mm wheel stop at the standard 160 mm
	# sweep datum. Approach 78.27 from the east to avoid the sign plinth.
	for x in [72.15,75.21,78.27,84.39,87.45,90.51]:
		var side=1. if x==78.27 else -1.
		var arc=[]
		for i in 37:
			var a=PI*i/72.
			arc.append(Vector2(x+side*radius*(1.-sin(a)),BAY-radius*cos(a)))
		section(phase+" Guest bay "+str(x),arc,2.,4.7,1.85)

func visit(jade,lodge):
	if Vector2(jade.position.x,jade.position.z).distance_to(CROSSING)>.2:
		print("PINE COURT ",phase," landing displaced from ",CROSSING," to ",jade.position)
		failed+=1
	jade.scripted_input=true
	for dest in WALK:
		var delta=dest-Vector2(jade.position.x,jade.position.z)
		for step in ceili(delta.length()*22.)+75:
			if delta.length()<.12:break
			jade.requested_run=true
			jade.requested_direction=delta.normalized()
			await physics_frame
			delta=dest-Vector2(jade.position.x,jade.position.z)
			if absf(jade.position.y)>.35:break
		jade.requested_direction=Vector2.ZERO
		for frame in 5:await physics_frame
		if delta.length()>=.12 or not jade.is_on_floor() or absf(jade.position.y)>.25:
			print("PINE COURT ",phase," Jade at ",jade.position," toward ",dest," grounded ",jade.is_on_floor())
			failed+=1
			break
		if dest==OFFICE or dest==ROOM:
			var expected="Lễ tân" if dest==OFFICE else "Phòng 102"
			var actual=lodge.room(lodge.to_local(jade.global_position))
			if actual!=expected or not lodge.cut:
				print("PINE COURT ",phase," expected ",expected," got ",actual," cut ",lodge.cut," at ",jade.position)
				failed+=1
	jade.requested_run=false
	jade.scripted_input=false
	print("PINE COURT ",phase," Jade ",jade.position," cumulative failures ",failed)

# A kerb doesn't need collision to look like a barrier. Sample the actual
# horizontal road boxes uploaded to the renderer, including thin overlays.
func check_surface(plan):
	var lane=Rect2(77.,-51.6,12.,5.4)
	var entry=Rect2(83.,-46.2,6.,1.7)
	var patches=[]
	for n in plan.get_children():
		if not n is MultiMeshInstance3D or not n.multimesh or not n.multimesh.mesh is BoxMesh:continue
		if not n.is_visible_in_tree():continue
		if not (n.global_transform*n.get_aabb()).intersects(AABB(Vector3(76.,-.15,-52.),Vector3(14.,.56,8.))):continue
		var mesh=n.multimesh
		for i in mesh.instance_count:
			var box=(n.global_transform*mesh.get_instance_transform(i))*mesh.mesh.get_aabb()
			if box.end.y<-.07 or box.end.y>.35:continue
			var area=Rect2(box.position.x,box.position.z,box.size.x,box.size.z)
			if lane.intersects(area) or entry.intersects(area):patches.append([area,box.end.y])
	var tested=0
	var bad=0
	for strip in [lane,entry]:
		for i in ceili(strip.size.x*10.):
			for j in ceili(strip.size.y*10.):
				var at=strip.position+Vector2(i*.1+.05,j*.1+.05)
				var top=-1.
				for row in patches:
					if row[0].has_point(at):top=maxf(top,row[1])
				tested+=1
				if top<-.06 or top>.02:
					if bad==0:print("PINE COURT surface discontinuity ",at," y ",top)
					bad+=1
	print("PINE COURT drive samples ",tested," invalid ",bad)
	if bad>0:failed+=1
