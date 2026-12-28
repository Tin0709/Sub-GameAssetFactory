extends "check_mill_block.gd"
## Station 1 in World. Join the existing clinic walk at its east end,
## then take the gap between the sheriff office and the two maples.
const FRONT=-81.37
const WEST=-99.30
const REAR=-90.44
const VISIT=[
	Vector2(FRONT,3.),Vector2(FRONT,7.16),Vector2(FRONT,18.49),
	Vector2(-77.8,18.49),Vector2(-91.,18.49),Vector2(WEST,18.49),
	Vector2(-111.3,18.82),Vector2(WEST,18.49),Vector2(WEST,4.),
	Vector2(WEST,-10.5),Vector2(REAR,-10.5),Vector2(REAR,-6.18)]
const PUMPER=-92.15
const SPARE=-86.05
const WIDTH=2.574
const LENGTH=8.61
const PARKED_Z=.218

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	world=current_scene
	var plan=world.street.plan
	var station=plan.get_node_or_null("Station 1")
	if not station:
		print("ENGINE missing Station 1 in World")
		quit(1)
		return
	var jade=world.street.player
	probe.shape=hull
	probe.collision_mask=1
	probe.exclude=[jade.get_rid()]
	for aged in [false,true]:
		var era="after" if aged else "1996"
		if plan.market.aged!=aged:world.cycle_state()
		var route=VISIT.duplicate()
		if aged:route.reverse()
		await walk(route)
		jade.requested_run=false
		for i in 6:await physics_frame
		var foot=Vector2(jade.position.x,jade.position.z)
		if foot.distance_to(route.back())>.45 or not jade.is_on_floor() or not station.cut:
			print("ENGINE ",era," Jade ",jade.position," toward ",route.back()," grounded ",jade.is_on_floor()," cut ",station.cut)
			failed+=1
		if station.aged!=aged or station.provision.disabled!=aged or station.relief.disabled==aged:
			print("ENGINE ",era," station age or provision colliders out of sync")
			failed+=1
		footways(era)
		departure(era,station)
		serve(era)
		await delivery(plan,era,aged)
		print("ENGINE ",era," arrival ",jade.position," cumulative failures ",failed)
	print("ENGINE ",count," swept samples, ",failed," failures")
	quit(int(failed>0))

func footways(era):
	# Sample continuously down to 2 cm, including low obstructions that
	# the ordinary 16 cm vehicle datum would pass over.
	section(era+" Front passage",[Vector2(FRONT,3.),Vector2(FRONT,7.16)],1.12,.5,1.94,-.14)
	section(era+" Rear passage",[Vector2(REAR,-10.5),Vector2(REAR,-6.18)],1.12,.5,1.94,-.14)
	section(era+" Public walk",[Vector2(FRONT,7.16),Vector2(FRONT,18.49),Vector2(-77.8,18.49)],1.28,.5,1.94,-.14)
	section(era+" Mill to clinic",[Vector2(-77.8,18.49),Vector2(WEST,18.49),Vector2(-111.3,18.82)],1.28,.5,1.94,-.14)
	section(era+" West and rear",[Vector2(WEST,18.49),Vector2(WEST,-10.5),Vector2(REAR,-10.5)],1.28,.5,1.94,-.14)

func departure(era,station):
	# Verify the standing engine rather than making space by hiding it.
	hull.size=Vector3(.12,.14,.1)
	for z in [PARKED_Z-4.15,PARKED_Z,PARKED_Z+4.15]:
		probe.transform=Transform3D(Basis.IDENTITY,Vector3(PUMPER,1.2,z))
		var hits=world.get_world_3d().direct_space_state.intersect_shape(probe)
		count+=1
		if not hits.any(func(hit):return hit.collider==station.solid):
			print("ENGINE ",era," missing pumper body at ",Vector2(PUMPER,z))
			failed+=1
	# check_roads covers eastbound turns from z=11. Start the westbound
	# sweep at the spare bay's actual centre, or just beyond the parked
	# bumper at z=4.523. Both envelopes pass through the gate at z=5.5.
	for x in [PUMPER,SPARE]:
		var start=PARKED_Z+LENGTH+.06 if x==PUMPER else PARKED_Z
		var radius=7.5
		var centre=Vector2(x-radius,21.55-radius)
		var path=[Vector2(x,start)]
		for i in 49:path.append(centre+Vector2.from_angle(i*PI/96.)*radius)
		path.append(Vector2(-119.,21.55))
		section(era+" Engine west "+str(x),path,WIDTH,LENGTH,3.35)

func serve(era):
	section(era+" volunteer aisle",[Vector2(-69.29,23.),Vector2(-69.29,-11.02)],3.88,1.55,2.4,-.13)
	# The second stall runs from z 1.28 to 7.62 in world space.
	# Leave 13 cm at each painted end at full manoeuvre travel.
	const CENTRE=4.45
	section(era+" parallel bay",[Vector2(-72.49,CENTRE-.67),Vector2(-72.49,CENTRE+.67)],2.14,4.74,1.98)
	section(era+" visitor exit",[Vector2(-97.14,14.39),Vector2(-97.14,22.)],2.15,.58,2.)
	section(era+" intake walk",[Vector2(-102.26,8.83),Vector2(-102.26,18.45)],1.32,.49,1.96,-.14)
	section(era+" records to wash",[Vector2(-104.68,-7.52),Vector2(-104.68,-10.5),Vector2(-89.11,-10.5),Vector2(-89.11,-11.52),Vector2(-74.15,-11.52)],1.21,.49,1.96,-.14)
	# Van follows a quarter circle out of the volunteer lane to the
	# public side road. The return uses the same physical envelope.
	var path=[Vector2(-69.26,21.4)]
	for i in 31:
		path.append(Vector2(-62.36,-3.02)+Vector2.from_angle(PI+i*PI/60.)*6.9)
	path.append(Vector2(-46.,-9.92))
	section(era+" kitchen access",path,2.29,5.49,2.41)

func delivery(plan,era,aged):
	var trail=plan.get_node_or_null("June last delivery")
	if not trail or trail.visible!=aged:
		print("ENGINE ",era," missing or wrongly phased kitchen stock")
		failed+=1
	# The final metre follows the kitchen staff passage, beside the door leaf.
	var passage=[Vector2(-50.64,-15.98),Vector2(-50.64,-9.45),Vector2(-57.09,-9.45),Vector2(-57.09,-4.58),Vector2(-57.09,1.47)]
	if aged:passage.reverse()
	await walk(passage)
	var jade=world.street.player
	jade.requested_run=false
	for i in 5:await physics_frame
	if not jade.is_on_floor() or Vector2(jade.position.x,jade.position.z).distance_to(passage.back())>.44:
		print("ENGINE ",era," kitchen walk stopped at ",jade.position)
		failed+=1
	section(era+" June walk",[Vector2(-57.09,-7.),Vector2(-57.09,-1.4)],1.09,.38,1.88,-.13)
	section(era+" staff car",[Vector2(-63.91,-13.79),Vector2(-63.91,-9.63)],2.09,4.71,1.81)
	section(era+" east walk",[Vector2(-50.63,-18.),Vector2(-50.63,-5.38)],1.4,.47,1.9,-.08)
