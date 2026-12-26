extends "check_trail.gd"
## Exercise rebuilding, disposal and range-limited collisions while travelling
## to each side of the valley, including the working gap between wagons.
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var valley=w.valley
	var g=valley.flora
	var h=g.harvest
	var fault=false
	var placements=0
	var sampled=[]
	for key in h.rolls:
		for tx in h.rolls[key]:
			for last in sampled:
				if tx.origin.distance_to(last)<1.39:fault=true
			sampled.append(tx.origin)
			for t in g.stands[key]:
				if t.origin.distance_to(tx.origin)<2.1:fault=true
			for i in range(-1,2):
				for j in range(-1,2):
					var p=tx.origin+Vector3(i,0,j)
					if valley.kind(p.x,p.z)!=8 or valley.ground(p.x,p.z)!=p.y:fault=true
			placements+=1
	if placements!=53:fault=true
	var cells={}
	for site in [Vector2(180,442),Vector2(854,117),Vector2(-550,462),Vector2(173,490)]:
		w.teleport(site.x,site.y)
		await physics_frame
		for key in h.rolls:
			var delta=site.distance_to(Vector2(key)+Vector2(25,25))
			if delta<139:
				cells[key]=true
				var count=0
				for n in valley.hits[key].get_children():
					if n.shape==h.solid:count+=1
				if count!=h.rolls[key].size():fault=true
				var node=g.active[key].get_node("RoundBales")
				if node.multimesh.instance_count!=count*3:fault=true
			elif delta>422 and (g.active.has(key) or valley.hits.has(key)):fault=true
	if cells.size()!=h.rolls.size():fault=true
	var lanes={
		"tate":[[850,97],[850,103],[847,108],[847,117],[854,117],[861,117],[865,117]],
		"price":[[175,389],[175,396],[175,403],[175,410],[175,417],[175,424],[175,431],[175,438],[175,445],[175,452],[175,459],[175,466]],
		"willow":[[-544,444],[-544,451],[-544,458],[-544,465],[-544,472],[-544,479],[-544,486]]}
	for field in lanes:
		if await walk_trail(w,w.street.player,field,lanes[field]):fault=true
	print("Hay rolls ",placements," cells ",cells.size(),"/",h.rolls.size()," failed ",fault)
	quit(int(fault))
