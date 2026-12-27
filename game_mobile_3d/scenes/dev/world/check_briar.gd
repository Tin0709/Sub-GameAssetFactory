extends "check_roads.gd"
## West Mill Road. Check the live yard and streamed weigh office in both
## states, including the return from the ticket desk to the dispatch lift.
const GATE=Vector2(-673.6,18.62)
const WALK=[
	Vector2(-673.6,17.34),Vector2(-673.6,-.8),Vector2(-673.6,-5.42),
	Vector2(-673.6,1.32),Vector2(-677.35,1.32),Vector2(-677.35,-20.1),
	Vector2(-660.1,-20.1),Vector2(-660.1,-18.91),Vector2(-660.1,-20.1),
	Vector2(-659.15,-20.1),Vector2(-663.35,-20.1),
	Vector2(-663.35,-12.),Vector2(-663.35,-20.1)]

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	world=current_scene
	var plan=world.street.plan
	var jade=world.street.player
	var mill=plan.yards.filter(func(row):return row[0]=="Mill-Y")
	var weather=plan.get_node_or_null("Briar Run weathering")
	if mill.is_empty() or not weather:
		print("BRIAR missing mill or dispatch")
		quit(1)
		return
	probe.shape=hull
	probe.collision_mask=1
	probe.exclude=[jade.get_rid()]
	for aged in [false,true]:
		if plan.market.aged!=aged:world.cycle_state()
		world.teleport(GATE.x,GATE.y)
		for minute in [720,1260]:
			world.set_hour(minute)
			await process_frame
			var lamp=plan.get_node_or_null("Briar dispatch sign")
			if not lamp or lamp.visible!=(not aged and minute==1260):
				print("BRIAR sign power mismatch ",minute," aged ",aged)
				failed+=1
		for i in 12:await physics_frame
		if Vector2(jade.position.x,jade.position.z).distance_to(GATE)>.2:
			print("BRIAR gate landing displaced ",jade.position)
			failed+=1
		var building=mill.front()[2]
		if not building.active or building.aged!=aged or weather.visible!=aged:
			print("BRIAR stream or phase mismatch ",aged)
			failed+=1
		# The grading entrance closes after the outbreak. The west
		# path to dispatch must remain accessible in either state.
		occupied("Grading barrier",Vector2(-659.17,-2.23),building.solid,aged)
		parking()
		access()
		jade.scripted_input=true
		for dest in WALK:
			if not await reach(jade,dest):
				print("BRIAR Jade blocked ",aged," at ",jade.position," toward ",dest)
				failed+=1
				break
		jade.requested_direction=Vector2.ZERO
		jade.requested_run=false
		jade.scripted_input=false
		print("BRIAR after ",aged," Jade ",jade.position," cumulative failures ",failed)
	print("BRIAR ",count," collision samples, ",failed," failures")
	quit(int(failed>0))

func occupied(label,point,body=null,expected:=true):
	# A clear aisle means little if the vehicle or the load never spawned.
	# Test support at working height independently of the number of boxes.
	hull.size=Vector3(.1,.12,.1)
	probe.transform=Transform3D(Basis.IDENTITY,Vector3(point.x,.58,point.y))
	var hits=world.get_world_3d().direct_space_state.intersect_shape(probe)
	count+=1
	if body==null:body=world.street.plan.solid
	if hits.any(func(hit):return hit.collider==body)!=expected:
		print("BRIAR collision mismatch ",label," ",point," expected ",expected)
		failed+=1

func parking():
	# Sample both ends as well as the cab to catch a rotated vehicle.
	for dx in [-1.82,0.,1.82]:
		occupied("pickup",Vector2(-654.99+dx,6.7575))
		occupied("wagon",Vector2(-677.2+dx,9.4525))
	section("Pickup approach",[Vector2(-643.,6.7575),Vector2(-652.1,6.7575)],2.15,.52,2.)
	section("Wagon approach",[Vector2(-689.,9.4525),Vector2(-679.99,9.4525)],2.15,.52,2.)
	# The neighbouring bays must still accept the full vehicle envelope.
	section("East bay",[Vector2(-643.,9.4525),Vector2(-654.99,9.4525)],2.15,4.73,2.)
	section("West bay",[Vector2(-689.,6.7575),Vector2(-677.2,6.7575)],2.15,4.73,2.)

func access():
	# The open office leaf projects 1.389 m towards the gate. End the
	# full-width sweep at its tip and check the offset doorway separately.
	section("Gate to porch",[Vector2(-673.6,17.34),Vector2(-673.6,-.92)],1.45,.48,1.97,-.1)
	section("Weigh door",[Vector2(-673.532,-.92),Vector2(-673.532,-2.8)],1.38,.48,1.97)
	occupied("Graded boards",Vector2(-660.69,-17.67))
	occupied("Pallet jack",Vector2(-659.15,-18.686))
	section("Dispatch face",[Vector2(-662.9,-20.1),Vector2(-655.8,-20.1)],1.45,.52,2.)
	section("Bay 2",[Vector2(-663.35,-20.1),Vector2(-663.35,-12.)],2.65,.57,2.56)
	section("Tally access",[Vector2(-660.1,-20.1),Vector2(-660.1,-18.91)],.95,.48,1.94)
	section("Truck return",[Vector2(-682.,-26.5),Vector2(-650.,-26.5)],2.59,9.25,3.91)

func reach(jade,dest):
	var delta=dest-Vector2(jade.position.x,jade.position.z)
	for i in ceili(delta.length()*22.)+90:
		if delta.length()<.17:break
		jade.requested_run=true
		jade.requested_direction=delta.normalized()
		await physics_frame
		delta=dest-Vector2(jade.position.x,jade.position.z)
		if absf(jade.position.y)>.35:return false
	jade.requested_direction=Vector2.ZERO
	if delta.length()>=.17:return false
	for i in 5:await physics_frame
	return jade.is_on_floor() and absf(jade.position.y)<.25
