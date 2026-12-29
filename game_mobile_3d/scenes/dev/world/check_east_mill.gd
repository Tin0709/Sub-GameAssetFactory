extends "check_mill_block.gd"
## Check the short walk through three parcels and the forecourt bypass
## against the real player hull and the real static colliders in both eras.
const WALKS=[
	[Vector2(72.,18.49),Vector2(99.25,18.49),Vector2(96.18,18.49),Vector2(96.18,2.)],
	[Vector2(-1.,18.49),Vector2(14.,18.69),Vector2(31.,18.49),Vector2(35.,19.08),Vector2(53.,19.08),Vector2(60.,18.85),Vector2(72.,18.49),Vector2(72.,6.)],
	[Vector2(31.,21.),Vector2(31.,18.49),Vector2(32.85,18.49),Vector2(32.85,-3.99),Vector2(36.45,-3.99)],
	[Vector2(32.85,.1),Vector2(32.85,-5.83),Vector2(33.89,-8.36),Vector2(33.89,-14.1),Vector2(32.85,-16.9),Vector2(32.85,-19.),Vector2(24.85,-19.),Vector2(24.85,-41.6),Vector2(34.,-41.6),Vector2(34.,-38.8)],
	[Vector2(48.36,-41.44),Vector2(48.36,-24.4),Vector2(37.45,-24.4),Vector2(37.45,-26.2)],
	[Vector2(90.88,6.8),Vector2(90.88,-11.94),Vector2(82.,-11.94)]]

# Collision shares the level town plane. Inspect rendered slabs separately
# so that even narrow blades of turf through a loading stripe are detected.
func paving(plan):
	var panels:Array[AABB]=[]
	var apron=[]
	for node in plan.get_children():
		if node is not MultiMeshInstance3D:continue
		var mesh=node.multimesh
		for idx in mesh.instance_count:
			var t=node.global_transform*mesh.get_instance_transform(idx)
			var box=t*mesh.mesh.get_aabb()
			if box.end.x>=72.9 and box.position.x<=98.52 and box.end.z>=6.24 and box.position.z<=19.75 and box.end.y>=-.07 and box.end.y<=.04 and box.size.y>=.105:
				apron.append([box,t])
			if box.end.y<-.041 or box.end.y>.034 or box.size.y<.105:continue
			if box.end.x<17.4 or box.position.x>57. or box.end.z< -40. or box.position.z> -17.37:continue
			panels.append(box)
	grade_check(apron)
	var samples=0
	var gaps=0
	for strip in [Rect2(17.41,-21.49,39.56,4.06),Rect2(32.24,-27.7,13.13,6.28),
			Rect2(45.46,-38.83,8.72,17.42),Rect2(24.22,-40.61,1.29,19.18)]:
		for i in ceili(strip.size.x*16.):
			for j in ceili(strip.size.y*16.):
				var q=strip.position+Vector2(i,j)/16.
				var hit=false
				for box in panels:
					if q.x>=box.position.x and q.x<=box.end.x and q.y>=box.position.z and q.y<=box.end.z:
						hit=true
						break
				if not hit:gaps+=1
				samples+=1
	print("MILL EAST paving ",samples," gaps ",gaps)
	if gaps>0:failed+=1

# Inspect top planes rather than AABB maxima. A sheared ramp has the
# correct bound even when installed backwards. Ignore thin paint and wear.
func grade_check(apron):
	var errors=0
	var points=[]
	for x in [78.47,85.25]:
		for dx in [-1.7,0.,1.7]:
			for i in 50:
				var f=(i+.5)/50.
				points.append(Vector3(x+dx,.004-.069*f,6.244+f))
	for x in [74.46,78.47,85.25,96.18]:
		for dx in [-.85,0.,.85]:
			for i in 90:
				var z=17.505+i*.025
				points.append(Vector3(x+dx,lerpf(-.065,-.022,minf(1.,(z-17.5)/.3)),z))
	for i in 510:
		var x=72.93+i*.05
		if x<90.08 or x>93.86:points.append(Vector3(x,-.022,18.49))
	for q in points:
		var top=-1.
		for panel in apron:
			var box=panel[0]
			if q.x<box.position.x or q.x>box.end.x or q.z<box.position.z or q.z>box.end.z:continue
			var t=panel[1]
			var normal=t.basis.z.cross(t.basis.x)
			if absf(normal.y)<.00001:continue
			top=maxf(top,q.y+normal.dot(t.origin+t.basis.y*.5-q)/normal.y)
		if absf(q.y-top)>.001:
			if errors<3:print("Pike expected ",q," actual ",top)
			errors+=1
	print("Pike grade ",points.size()," samples, ",errors," errors")
	if errors:failed+=1

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	world=current_scene
	probe.shape=hull
	probe.collision_mask=1
	probe.exclude=[world.street.player.get_rid()]
	var plan=world.street.plan
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		paving(plan)
		if "slabs" in OS.get_cmdline_user_args():
			quit(int(failed>0))
			return
	var tire=plan.get_node("Pike replacement")
	for phase in 3:
		var aged=phase==1
		if plan.market.aged!=aged:world.cycle_state()
		world.teleport(72.,8.5)
		for i in 10:await physics_frame
		if tire.visible==aged:failed+=1
		for x in [78.47,85.25]:
			section("Pike bay "+str(x),[Vector2(x,21.5),Vector2(x,-3.)],2.18,5.25,2.29)
			section("Pike exit "+str(x),[Vector2(x,-3.),Vector2(x,21.5)],2.18,5.25,2.29)
		section("Pike waiting",[Vector2(69.46,22.),Vector2(69.46,14.2)],2.15,4.73,1.95)
		section("Reclaim",[Vector2(91.98,-14.54),Vector2(72.,-14.54)],2.14,4.86,2.45)
		section("Pike turn",[Vector2(91.98,-10.5),Vector2(91.98,3.69),Vector2(91.7,5.31),Vector2(90.9,7.14),Vector2(89.2,8.65),Vector2(67.,8.65)],2.14,4.86,2.1)
		section("West pump",[Vector2(41.69,22.),Vector2(41.69,.95)],2.15,4.73,1.95)
		section("East pump",[Vector2(48.31,22.),Vector2(48.31,19.),Vector2(47.09,14.5),Vector2(47.09,4.)],2.15,4.73,1.95)
		world.teleport(34.,-43.5)
		for i in 6:await physics_frame
		section("Mail cart",[Vector2(37.45,-24.9),Vector2(34.71,-24.90),Vector2(34.71,-25.93)],.735,1.165,1.62)
		section("Back lane",[Vector2(60.,-19.45),Vector2(18.,-19.45)],2.15,4.73,2.46)
		section("Dispatch",[Vector2(51.,-49.),Vector2(51.,-29.),Vector2(48.,-24.4),Vector2(39.,-24.4)],2.14,4.86,2.45)
		for z in [-30.58,-35.92]:
			section("Oak "+str(z),[Vector2(51.,z),Vector2(45.28,z)],2.15,4.73,1.95)
		if phase<2:
			for route in WALKS:await walk(route)
	print("MILL East ",count," sweeps, ",WALKS.size()*2," Jade routes, ",failed," failures")
	quit(int(failed>0))
