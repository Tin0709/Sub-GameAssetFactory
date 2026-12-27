extends "check_mill_block.gd"
## Follow the two existing zebras between the forecourt and dispatch.
## Intermediate stops keep each leg within the inherited movement timeout.
const EAST=63.86
const WEST=56.09
const LINK=[
	Vector2(53.,18.85),Vector2(EAST,18.85),Vector2(EAST,7.),
	Vector2(EAST,-6.),Vector2(EAST,-19.),Vector2(EAST,-31.62),
	Vector2(EAST,-38.56),Vector2(EAST,-44.83),Vector2(WEST,-44.83),
	Vector2(WEST,-32.),Vector2(WEST,-19.45),Vector2(48.36,-19.45),
	Vector2(48.36,-24.4),Vector2(37.45,-24.4)]

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	world=current_scene
	var plan=world.street.plan
	var jade=world.street.player
	probe.shape=hull
	probe.collision_mask=1
	probe.exclude=[jade.get_rid()]
	world.teleport(EAST,-19.)
	for frame in 10:await physics_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		surfaces(plan)
		if "slabs" in OS.get_cmdline_user_args():
			quit(int(failed>0))
			return
	for aged in [false,true]:
		var era="after" if aged else "1996"
		if plan.market.aged!=aged:world.cycle_state()
		for frame in 6:await physics_frame
		if plan.market.aged!=aged:
			print("OAK LINK failed to enter ",era)
			failed+=1
		clearance(era)
		var route=LINK.duplicate()
		if aged:route.reverse()
		# Focus changes can clear run while the scripted route is active.
		physics_frame.connect(keep_running)
		# The local X offset on the motel west face points south in World.
		# Follow the landing to the door before turning through both jambs.
		var laundry=[Vector2(41.94,-24.43),Vector2(53.,-24.43),Vector2(56.09,-24.81),
			Vector2(EAST,-24.81),Vector2(EAST,-22.08),Vector2(66.42,-22.08)]
		if aged:laundry.reverse()
		await walk(laundry)
		await walk(route)
		physics_frame.disconnect(keep_running)
		jade.requested_run=false
		for frame in 4:await physics_frame
		var miss=Vector2(jade.position.x,jade.position.z).distance_to(route.back())
		if miss>.45 or not jade.is_on_floor():
			print("OAK LINK ",era," Jade ",jade.position," miss ",miss," grounded ",jade.is_on_floor())
			failed+=1
		print("OAK LINK ",era," end ",jade.position," cumulative failures ",failed)
	print("OAK LINK ",count," swept samples, ",failed," failures")
	quit(int(failed>0))

func keep_running():
	if world.street.player.scripted_input:world.street.player.requested_run=true

func clearance(era):
	# The low foot probe includes posts and roots below vehicle clearance.
	section(era+" East walk",[Vector2(EAST,-44.83),Vector2(EAST,18.85)],1.19,.5,1.94,-.14)
	section(era+" Postal walk",[Vector2(WEST,-44.83),Vector2(WEST,-17.625)],1.19,.5,1.94,-.14)
	section(era+" Laundry crossing",[Vector2(41.94,-24.43),Vector2(54.61,-24.43),Vector2(56.09,-24.81),Vector2(64.86,-24.81)],1.19,.50,1.94,-.14)
	for z in [-44.83,18.85]:
		section(era+" Zebra "+str(z),[Vector2(WEST,z),Vector2(EAST,z)],1.19,.5,1.94,-.14)
	section(era+" Dispatch lane",[Vector2(60.,-19.45),Vector2(18.,-19.45)],2.15,4.73,2.46)
	# Reproduce the guest car's changing heading through the west cut.
	var turn=[]
	for i in 33:
		turn.append(Vector2(60.,-34.).bezier_interpolate(Vector2(63.1,-34.),
			Vector2(65.03,-36.7),Vector2(68.13,-36.7),i/32.))
	turn.append(Vector2(72.15,-36.7))
	section(era+" Pine west",turn,2.,4.7,1.85)

# The town shares a flat collision floor. On rendered runs also inspect
# visible street boxes, including the recessed bedding between pours.
func surfaces(plan):
	var zone=AABB(Vector3(55.,-.08,-44.05),Vector3(10.,.33,62.))
	var panels:Array[AABB]=[]
	for n in plan.get_children():
		if not n is MultiMeshInstance3D or not n.is_visible_in_tree():continue
		var mesh=n.multimesh
		if not mesh or not mesh.mesh is BoxMesh or not (n.global_transform*n.get_aabb()).intersects(zone):continue
		for i in mesh.instance_count:
			var box=(n.global_transform*mesh.get_instance_transform(i))*mesh.mesh.get_aabb()
			if box.intersects(zone) and box.end.y<=.25:panels.append(box)
	strip_height("East",panels,EAST,-31.62,17.8)
	strip_height("West",panels,WEST,-44.045,-21.505)
	strip_height("Pine cut",panels,EAST,-38.56,-31.62,true)
	strip_height("Postal cut",panels,WEST,-21.505,-17.375,true)

func strip_height(label,panels,x,start,end,drive:=false):
	var rows=ceili((end-start)*10.)
	var bad=0
	var joints=0
	for j in rows:
		var z=lerpf(start,end,(j+.5)/rows)
		for i in 12:
			var u=x-.55+.1*i
			var top=-1.
			for box in panels:
				if box.position.z<=z and box.end.z>=z and box.position.x<=u and box.end.x>=u:
					top=maxf(top,box.end.y)
			if top<-.029 or top>.029:
				if bad==0:print("OAK LINK ",label," surface ",Vector2(u,z)," y ",top)
				bad+=1
			if top<-.01:joints+=1
	# Do not let the older, lower motel apron pass as a new sidewalk.
	var low=float(joints)/(rows*12)
	if bad>0 or (not drive and low>.08):failed+=1
	print("OAK LINK ",label," samples ",rows*12," invalid ",bad," low fraction ",low)
