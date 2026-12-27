extends "check_mill_block.gd"
## Pike's east lane. Leave the wrecker parked, test its exit beyond the
## nose and take Jade around both flanks before entering the rear door.
const VISIT=[
	Vector2(90.88,-1.1875),Vector2(97.96,-1.1875),Vector2(97.96,-9.49),
	Vector2(94.24,-9.49),Vector2(94.24,-1.1875),Vector2(90.88,-1.1875),
	Vector2(90.88,-11.94),Vector2(81.94,-11.94),Vector2(81.94,-7.93)]
var era:String

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	world=current_scene
	var plan=world.street.plan
	var jade=world.street.player
	var shops=plan.yards.filter(func(row):return row[0]=="Mill-G")
	var replacement=plan.get_node_or_null("Pike replacement")
	if shops.is_empty() or not replacement:
		print("PIKE missing garage or tyre rack")
		quit(1)
		return
	var garage=shops.front()[2]
	probe.shape=hull
	probe.collision_mask=1
	probe.exclude=[jade.get_rid()]
	for aged in [false,true]:
		era="after" if aged else "1996"
		if plan.market.aged!=aged:world.cycle_state()
		await walk(VISIT)
		jade.requested_run=false
		for frame in 6:await physics_frame
		var foot=Vector2(jade.position.x,jade.position.z)
		if foot.distance_to(VISIT.back())>.45 or not jade.is_on_floor() or not garage.cut:
			print("PIKE ",era," rear entry ",jade.position," grounded ",jade.is_on_floor()," cut ",garage.cut)
			failed+=1
		if not garage.active or garage.aged!=aged or replacement.visible==aged:
			print("PIKE ",era," active ",garage.active," shop age ",garage.aged," replacement ",replacement.visible)
			failed+=1
		var pocket=plan.get_node_or_null("Pike slips")
		if not pocket or pocket.visible==aged or not plan.lamps.pike_light:
			print("PIKE ",era," missing gauge lamp or wrong overnight envelopes")
			failed+=1
		parked()
		access()
		dispatch()
		print("PIKE ",era," Jade ",jade.position," cumulative failures ",failed)
	print("PIKE ",count," collision samples, ",failed," failures")
	quit(int(failed>0))

func parked():
	# Probe the real street body at different heights. The high cab and
	# low wheel lift distinguish the two ends even if the hull is split.
	contact("Key box",Vector3(87.76,1.32,-10.027))
	contact("Air dial",Vector3(90.,1.41,-1.1875))
	contact("Air foot",Vector3(90.,.11,-1.1875))
	contact("Grille",Vector3(96.18,.67,-2.21))
	contact("Cab",Vector3(96.18,1.56,-4.16))
	contact("Wheel lift",Vector3(96.18,.41,-8.08))
	for side in [-1.,1.]:
		contact("Locker",Vector3(96.18+side*.95,.93,-6.39))
		contact("Stop",Vector3(96.18+side*.855,.06,-8.66))
	# The usual vehicle datum passes above the stops. Lower this probe
	# to wheel height to verify a gap behind the stowed crossbar.
	section(era+" Lift gap",[Vector2(96.15,-8.39),Vector2(96.21,-8.39)],.17,1.94,.55,-.14)

func contact(label,point):
	hull.size=Vector3(.08,.06,.08)
	probe.transform=Transform3D(Basis.IDENTITY,point)
	var hits=world.get_world_3d().direct_space_state.intersect_shape(probe)
	count+=1
	if not hits.any(func(hit):return hit.collider==world.street.plan.solid):
		print("PIKE ",era," missing ",label," collision at ",point)
		failed+=1

func access():
	section(era+" Air service",[Vector2(90.88,1.5),Vector2(90.88,-4.37)],1.18,.5,1.94)
	section(era+" Air bay to rear",[Vector2(91.98,3.69),Vector2(91.98,-11.86)],2.14,4.86,2.45)
	section(era+" Reclaim",[Vector2(91.98,-14.54),Vector2(72.,-14.54)],2.14,4.86,2.45)
	section(era+" Rear door",[Vector2(81.94,-11.94),Vector2(81.94,-7.93)],1.1,.5,1.94)
	# The outboard wheel stop reduces the fence-side gap to 1.038 m.
	section(era+" Fence side",[Vector2(97.96,-1.19),Vector2(97.96,-9.49)],.95,.5,1.94,-.14)
	section(era+" Air side",[Vector2(94.24,-1.19),Vector2(94.24,-9.49)],1.08,.5,1.94,-.14)
	section(era+" Drain",[Vector2(94.24,-9.49),Vector2(97.96,-9.49)],1.12,.5,1.94,-.14)

func dispatch():
	# First test the narrow strip between the parked grille (z=-2.091)
	# and the trailing edge of the first complete 6.30 m envelope.
	section(era+" Nose",[Vector2(96.18,-1.82),Vector2(96.18,-1.45)],2.35,.46,2.55)
	# Take 43 cm of the open apron before turning to clear the inside
	# edge of the dropped curb without crossing Mill's centre line.
	var radius=5.72
	var center=Vector2(96.61-radius,22.08-radius)
	var route=[Vector2(96.18,1.5)]
	for i in range(1,32):
		var t=i/32.
		route.append(Vector2(96.18+.43*smoothstep(0.,1.,t),lerpf(1.5,center.y,t)))
	for i in 49:route.append(center+Vector2.from_angle(i*PI/96.)*radius)
	route.append(Vector2(68.,22.08))
	section(era+" Dispatch west",route,2.35,6.30,2.55)
