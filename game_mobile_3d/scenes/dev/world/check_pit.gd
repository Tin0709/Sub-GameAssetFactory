extends "check_glade.gd"
const Pockets=preload("slate_green.gd")

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var v=w.valley
	var woods=v.flora
	if not woods.viewer or not woods.viewer.blades:
		print("PIT needs study")
		quit(2)
		return
	var sheet=Image.create(v.span.x,v.span.y,false,Image.FORMAT_RGBA8)
	sheet.fill(Color.WHITE)
	Pockets.soil(v,sheet)
	var painted=0
	var errors=0
	for z in range(-360,-240):
		for x in range(630,820):
			var alpha=sheet.get_pixelv(Vector2i(x,z)-v.offset).a8
			if alpha==255:continue
			if alpha>224 or v.kind(x,z) not in [5,15]:errors+=1
			painted+=1
	var plants=0
	for cell in Pockets.POCKETS:
		var whole=[{},0,0]
		var slices=[{},0,0]
		woods.seed_strip(cell,whole,50)
		while slices[1]<50:woods.seed_strip(cell,slices,5)
		if hash(whole)!=hash(slices):errors+=1
		var unique=[{},0,0]
		Pockets.seed(cell,unique,woods.viewer,v)
		for kind in unique[3]:
			var buf=unique[3][kind]
			var pivot=Vector3.ZERO if kind>=3 and kind<=8 else woods.viewer._bounds[kind].get_center()
			for i in range(0,buf.size(),16):
				var x=buf[i+3]+buf[i]*pivot.x+buf[i+2]*pivot.z
				var z=buf[i+11]+buf[i+8]*pivot.x+buf[i+10]*pivot.z
				var at=Vector2i(floori(x),floori(z))
				if not Rect2i(cell,Vector2i(50,50)).has_point(at) or sheet.get_pixelv(at-v.offset).a8>224:errors+=1
				plants+=1
	print("PIT seeds ",plants," soil ",painted," cell errors ",errors)
	if errors or plants<50 or painted<plants:
		quit(1)
		return
	var route=[[712.,-338.],[719.,-334.],[721.,-328.],[716.,-322.],[708.,-316.],[704.,-309.],[699.,-302.],[701.,-294.],[703.,-281.],[703.,-275.],[701.,-272.],[700.,-271.],[702.,-267.]]
	w.teleport(route[0][0],route[0][1])
	for i in 12:await physics_frame
	var p=w.street.player
	p.scripted_input=true
	var board=w.street.plan.get_node_or_null("Slate Run rescue point")
	if not board or board.solid.get_child_count()!=1:
		print("PIT missing rescue point")
		quit(1)
		return
	for side in [-1,1]:
		for dx in [-.16,.16]:
			for dz in [-.17,.17]:
				var foot=board.to_global(Vector3(side*.478+dx,0,dz))
				if absf(v.ground(foot.x,foot.z)-foot.y)>.01 or v.kind(foot.x,foot.z)==4:
					print("PIT invalid footing ",foot)
					quit(1)
					return
	for phase in 2:
		if board.layers.goods.visible!=(phase==0) or not board.layers.reserve.visible or not board.layers.text.visible:
			print("PIT incorrect rescue point state ",phase)
			quit(1)
			return
		if not await traverse(w,p,route,false,"PIT "+str(phase)):
			quit(1)
			return
		p.requested_direction=Vector2.ZERO
		route.reverse()
		if phase==0:
			w.cycle_state()
			w.set_hour(1260)
			for j in 12:await physics_frame
	print("PIT PASS")
	quit()
