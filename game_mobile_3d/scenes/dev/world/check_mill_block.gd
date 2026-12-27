extends "check_roads.gd"
## Verify the loaded block with the same swept boxes used by county traffic.
## Occupied bays are tested up to the bumper. Vacant bays take a full car.
const ROUTES=[
	[Vector2(-22.,15.12),Vector2(-1.17,15.12),Vector2(-1.17,11.)],
	[Vector2(-15.,15.26),Vector2(-9.,15.26),Vector2(-9.,18.5)],
	[Vector2(-58.5,11.24),Vector2(-58.5,18.51),Vector2(-59.2,19.76),Vector2(-59.2,30.),Vector2(-30.,30.)],
	[Vector2(-59.99,30.),Vector2(-60.22,47.8),Vector2(-31.,47.8)],
	[Vector2(-27.,31.9),Vector2(-27.,51.),Vector2(-41.,51.)],
	[Vector2(-46.6,18.47),Vector2(-22.,18.47),Vector2(-22.,-.39)],
	[Vector2(-30.,30.),Vector2(-58.7,30.),Vector2(-59.2,28.),Vector2(-59.2,19.)]]

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	world=current_scene
	world.teleport(-43.,28.)
	for i in 12:await physics_frame
	probe.shape=hull
	probe.collision_mask=1
	probe.exclude=[world.street.player.get_rid()]
	var plan=world.street.plan
	var spill=plan.get_node("Miller interrupted delivery")
	var flyer=plan.get_node("Alder event flyer")
	var sheet=plan.clay.get_shader_parameter("contacts").get_image()
	for pt in [Vector2(-63.5,37.39),Vector2(-36.4,53.12),Vector2(-41.17,53.77)]:
		var tone=sheet.get_pixelv(Vector2i((pt+Vector2.ONE*112.)*4.)).r
		if tone<.75:
			print("MILL Missing contact ",pt," ",tone)
			failed+=1
	for phase in 3:
		var aged=phase==1
		if plan.market.aged!=aged:world.cycle_state()
		for i in 4:await physics_frame
		if spill.visible!=aged or flyer.visible==aged or plan.outbreak.get_child_count()!=5:failed+=1
		section("Rear access",[Vector2(-66.,50.),Vector2(-10.,50.)],2.54,6.15,3.21)
		section("Food aisle",[Vector2(-35.,2.),Vector2(3.,2.)],2.18,4.84,1.9)
		for i in 5:
			var z=34.545+i*2.85
			var occupied=i in [1,3]
			section("Video "+str(i),[Vector2(-74.,z),Vector2(-66.24 if occupied else -63.46,z)],2.15,.51 if occupied else 4.73,1.92)
		for x in [-64.2,-61.35,-55.64,-52.96]:
			var occupied=x in [-64.2,-55.64]
			section("June "+str(x),[Vector2(x,22.),Vector2(x,17.8 if occupied else 14.96)],2.15,.52 if occupied else 4.73,1.95)
		for i in [-4,-1,0,3,4]:
			var x=-13.42+i*2.86
			section("Alder "+str(x),[Vector2(x,2.),Vector2(x,7.44)],2.15,4.73,1.95)
		if phase<2:
			for route in ROUTES:await walk(route)
	print("MILL ",count," samples, ",failed," failures")
	quit(int(failed>0))

func walk(route):
	var actor=world.street.player
	world.teleport(route[0].x,route[0].y)
	for i in 10:await physics_frame
	actor.scripted_input=true
	actor.requested_run=true
	for dest in route.slice(1):
		var dist=INF
		for i in 660:
			var here=Vector2(actor.position.x,actor.position.z)
			dist=here.distance_to(dest)
			if dist<.18:break
			actor.requested_direction=here.direction_to(dest)
			await physics_frame
			if actor.position.y<-.24 or actor.position.y>.2:break
		if dist>=.18:
			print("MILL Jade ",dest," blocked ",actor.position)
			failed+=1
			break
	actor.requested_direction=Vector2.ZERO
	actor.scripted_input=false
