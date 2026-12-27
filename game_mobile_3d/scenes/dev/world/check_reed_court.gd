extends "check_roads.gd"
## Reed's Bait & Ice. Park off Mill Road, read the weigh-in slate, visit
## the till and follow the actual angler survey in both directions.
const STALL=Vector2(677.32,34.67)
const BOARD=Vector2(671.10,37.45)
const TILL=Vector2(674.,47.16)
const ENTRY=Vector2(675.35,30.65)
var phase:String

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	world=current_scene
	var plan=world.street.plan
	var jade=world.street.player
	var shops=plan.yards.filter(func(row):return row[0]=="Mill-B")
	var rain=plan.get_node_or_null("Derby rain streaks")
	var cans=plan.get_node_or_null("Minnow delivery")
	var trail=world.valley.survey.get("reed_trail",[])
	if shops.is_empty() or not rain or not cans or trail.size()<2:
		print("REED missing shop, derby board, minnow delivery or angler trail")
		quit(1)
		return
	var shop=shops.front()[2]
	var bank=[]
	for pt in trail:bank.append(Vector2(pt[0],pt[1]))
	probe.shape=hull
	probe.collision_mask=1
	probe.exclude=[jade.get_rid()]
	for aged in [false,true]:
		phase="after" if aged else "1996"
		if plan.market.aged!=aged:world.cycle_state()
		world.teleport(ENTRY.x,ENTRY.y)
		for i in 12:await physics_frame
		if not shop.active or shop.aged!=aged or rain.visible!=aged or cans.visible==aged:
			print("REED ",phase," active ",shop.active," shop age ",shop.aged," rain ",rain.visible," cans ",cans.visible)
			failed+=1
		drive()
		objects(shop,aged)
		await visit(jade,shop,bank)
	print("REED ",count," collision samples, ",failed," failures")
	quit(int(failed>0))

func drive():
	# From the bridge in the eastbound lane. Complete the right turn on
	# the widened gravel before drawing up beside the pickup.
	var radius=4.4
	var center=Vector2(STALL.x-radius,25.86+radius)
	var points=[Vector2(668.,25.86)]
	for i in 37:
		points.append(center+Vector2.from_angle(-PI*.5+i*PI/72.)*radius)
	points.append(STALL)
	section(phase+" Mill to Reed",points,2.,4.70,1.95)
	points.reverse()
	section(phase+" Reed reverse to Mill",points,2.,4.70,1.95)
	# Flat grass would pass a clearance test but leave the wheels off
	# the surveyed apron. Check each tyre track through the gravel throat.
	for side in [-1.,1.]:
		var x=STALL.x+side*.775
		for z in range(30,37):
			var v=world.valley
			if v.kind(x,z)!=11 or absf(v.ground(x,z))>.05:
				print("REED ",phase," missing gravel ",Vector2(x,z)," kind ",v.kind(x,z)," y ",v.ground(x,z))
				failed+=1
				break

func objects(shop,aged):
	var yard=world.street.plan.solid
	# Check the box, cab and bonnet at different heights. A reversed
	# pickup has no cab at the forward shoulder sample.
	for dz in [-1.93,1.93]:
		contact("Pickup",Vector3(680.04,.59,34.67+dz),yard)
	contact("Cab",Vector3(680.04,1.4,35.47),yard)
	var axis=Vector3.RIGHT.rotated(Vector3.UP,deg_to_rad(175.))
	for dx in [-1.04,0.,1.04]:
		contact("Derby board",Vector3(BOARD.x,1.03,BOARD.y)+axis*dx,yard)
	contact("Till",Vector3(674.,.64,48.479),shop.solid)
	contact("Porch supplies",Vector3(671.85,.27,40.23),shop.solid,aged)
	section(phase+" Tailgates",[Vector2(675.35,31.45),Vector2(681.6,31.45)],1.2,.5,1.94)
	section(phase+" Wheel stops to shop",[Vector2(681.6,38.48),Vector2(674.,38.48)],1.2,.5,1.94)
	section(phase+" Shop entrance",[Vector2(674.,36.2),Vector2(674.,44.2)],1.30,.5,1.94)

func contact(label,point,body,expected:=true):
	hull.size=Vector3(.09,.1,.09)
	probe.transform=Transform3D(Basis.IDENTITY,point)
	var hits=world.get_world_3d().direct_space_state.intersect_shape(probe)
	count+=1
	if hits.any(func(hit):return hit.collider==body)!=expected:
		print("REED ",phase," ",label," at ",point," expected collision ",expected)
		failed+=1

func visit(jade,shop,bank):
	var route=[ENTRY,Vector2(675.35,34.67),Vector2(671.21,36.20),
		Vector2(674.,36.20),Vector2(674.,42.),TILL,Vector2(674.,42.)]
	jade.scripted_input=true
	var ok=await walk(jade,shop,route,"court")
	if ok:ok=await walk(jade,shop,bank,"to creek")
	if ok:
		var back=bank.duplicate()
		back.reverse()
		ok=await walk(jade,shop,back,"from creek")
	jade.requested_direction=Vector2.ZERO
	jade.requested_run=false
	jade.scripted_input=false
	if not ok:failed+=1
	print("REED ",phase," Jade ",jade.position," cumulative failures ",failed)

func walk(jade,shop,route,label):
	var v=world.valley
	var flat=label=="court"
	for dest in route:
		var here=Vector2(jade.position.x,jade.position.z)
		var budget=75+ceili(here.distance_to(dest)*22.)
		while here.distance_to(dest)>(.14 if flat else .22):
			jade.requested_direction=here.direction_to(dest)
			jade.requested_run=true
			await physics_frame
			here=Vector2(jade.position.x,jade.position.z)
			budget-=1
			var gap=absf(jade.position.y-v.ground(here.x,here.y))
			if budget<=0 or gap>(.35 if flat else 1.05) or v.kind(here.x,here.y)==4:
				print("REED ",phase," ",label," blocked at ",jade.position," toward ",dest," ground delta ",gap)
				return false
		if flat or dest==route.back():
			jade.requested_direction=Vector2.ZERO
			for i in 6:await physics_frame
			if not jade.is_on_floor() or (dest==TILL and not shop.cut):
				print("REED ",phase," ",label," at ",jade.position," grounded ",jade.is_on_floor()," cut ",shop.cut)
				return false
	return true
