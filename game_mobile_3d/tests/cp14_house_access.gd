extends "res://tests/cp14_house_walk.gd"
## Extend each real street-to-room route with a trip to the usable side
## of a fixture. --plan-only diagnoses clearances and is NOT a walk test.
## Approach to an accessible side only. This does not simulate use or animate drawers.
## --headless --audio-driver Dummy --fixed-fps 10 --quit-after 180000
## --script res://tests/cp14_house_access.gd [-- --select Oak-2 Oak-3]
const PITCH=.08
const LIMIT=156
const PAD=.34 # Jade's 30 cm radius, plus a small steering margin.
var masks={}
var parcel=""
var targets={}
var approached=0
var visited={}

# Mandatory stops keyed by address. A missing streamed item must fail
# even when the rest of the room is accessible.
const FITTINGS={
	"SF-01":["desk","model_sloop/pond"],
	"SF-02":["laundry","linen_bin/fold"],
	"SF-03":["dining","cine_reels/cine"],
	"SF-10":["kitchen","pie_board/bake"],
	"Ridge-0":["front","sample_rack/grain"],
	"Ridge-1":["hall","music_case/strings"],
	"Ridge-2":["kitchen","fruit_scale/orchard"],
	"Ridge-3":["front","yarn_reel/warp"],
	"Ridge-4":["kitchen","honey_counter/comb"],
	"Ridge-5":["front","glass_case/coldframe"],
	"Ridge-6":["hall","field_pack/trail"],
	"Ridge-7":["child","fort_chest/blocks"],
	"Park-1":["bed","sand_bench/shore"],
	"Park-2":["hall","flower_wrap/stall"],
	"Park-3":["hall","quilt_ladder/patterns"],
	"Park-4":["kitchen","grill_cart/smoker"],
	"Six-1":["front","ticket_case/station"],
	"Six-2":["hall","chalk_desk/scores"],
	"Six-3":["front","plant_press/herbarium"],
	"Six-4":["kitchen","weather_desk/records"],
	"Elm-0":["hall","art_bins/picnic"],
	"Elm-1":["front","dress_form/linen"],
	"Elm-2":["front","toolbox/saws"],
	"Elm-3":["hall","pool_basket/swim"],
	"Elm-4":["kitchen","canning/preserves"],
	"Elm-5":["bed","rail_table/branch"],
	"Elm-6":["front","seed_frame/cuttings"],
	"Elm-7":["front","fabric_shop/cutting"],
	"Elm-8":["hall","fair_chest/parade"],
	"Elm-9":["hall","dog_cot/sleep"],
	"Laurel-0":["hall","lending_case/library"],
	"Laurel-1":["lounge","console_radio/receiver"],
	"Laurel-2":["front","dye_horse/swatch"],
	"Laurel-3":["kitchen","seed_press/packets"],
	"Laurel-4":["hall","changing_bench/boots"],
}

func required_fit(id):
	if "--prior-heir" in options and id.begins_with("SF-"):return []
	if "--prior-ridge" in options and id.begins_with("Ridge-"):return []
	if "--prior-park" in options and (id.begins_with("Park-") or id.begins_with("Six-")):return []
	if "--prior-elm-interior" in options and id.begins_with("Elm-"):return []
	if "--prior-laurel-interior" in options and id.begins_with("Laurel-"):return []
	return FITTINGS.get(id,[])

func check_coverage(label):
	var fitting=required_fit(label.left(-2))
	if not fitting.is_empty() and not visited.has(fitting[1]):
		print("OMITTED ",label," ",fitting[1])
		return false
	var ok=true
	for key in targets:
		if key.get_slice("/",0) in ["chair","bed","sofa","wc","vanity","tub","wardrobe","laundry","fridge","tap","stove"] and not visited.has(key):
			print("OMITTED ",label," ",key)
			ok=false
	return ok

func check():
	if "--fixture-photos" in options and "--photos" not in options:
		printerr("--fixture-photos requires --photos and JADE_SCREEN")
		quit(2)
		return
	if "--plan-only" not in options:
		await super.check()
		return
	set_meta("cp14",true)
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	w=current_scene
	await wait_ticks(20)
	jade=w.street.player
	jade.scripted_input=true
	w.set_fixed_jade(true)
	for id in Sites.SITES:
		if "--select" in options and id not in options:continue
		var b=w.street.plan.settlement.at[id]
		var path=itinerary(id,b)
		var start=b.to_global(Vector3(path[0][0],0,path[0][1]))
		w.teleport(start.x,start.z)
		await wait_ticks(20)
		reset(b,id)
		for pt in path:
			if pt.size()<3:continue
			for key in stations(id,b,pt[2]):
				var track=route(b,pt,key)
				if track.is_empty():
					print("GAP ",id," ",pt[2]," ",key," ",targets.get(key,[]))
					failures+=1
				else:
					visited[key]=true
					approached+=1
		if not check_coverage(id):failures+=1
	print("PLAN ONLY ",approached," planned, ",failures," missing")
	unload_current_scene()
	await process_frame
	await process_frame
	quit(int(failures>0 or approached==0))

var exact_stop=""
func reset(b,label):
	parcel=label
	var fitting=required_fit(label if Sites.SITES.has(label) else label.left(-2))
	exact_stop="" if fitting.is_empty() else fitting[1]
	visited.clear()
	targets.clear()
	masks.clear()
	for row in b.furniture_rows:
		var bounds=AABB()
		for i in range(row.first,row.last):
			var p=b.solid.get_child(i)
			if not p.shape is BoxShape3D:continue
			var bin=p.transform*AABB(-p.shape.size*.5,p.shape.size)
			bounds=bin if not bounds.has_volume() else bounds.merge(bin)
		# Laurel has a wet room without a raised tub. Stand over its
		# actual drain 43 cm out from the fitting on the east wall.
		if row.id=="creek.shower":
			var head=row.frame.origin
			var facing=row.frame.basis.z
			targets["shower/bath"]=[Vector2(head.x,head.z),Vector2.ZERO,Vector2(facing.x,facing.z),0]
		if not bounds.has_volume():continue
		var dir=Vector2(row.frame.basis.z.x,row.frame.basis.z.z).normalized()
		var pos=Vector2(bounds.get_center().x,bounds.get_center().z)
		var half=Vector2(bounds.size.x,bounds.size.z)*.5
		var key=row.id.trim_prefix("creek.")+"/"+row.slot
		targets[key]=[pos,half,dir,roundi(bounds.position.y/3.2)]
		if key=="kitchen/kitchen":
			for point in [["tap",.226],["stove",-1.081]]:
				var t=row.frame*Vector3(point[1],0,0)
				targets[point[0]]=[Vector2(t.x,t.z),half,dir,0]

func available(keys):
	return keys.filter(func(k):return targets.has(k))

func stations(id,b,key):
	var list=base_stations(id,b,key)
	var fitting=required_fit(id)
	if not fitting.is_empty() and fitting[0]==key:list.append(fitting[1])
	if "chair/seat-a" in list and (id=="Laurel-4" or id in ["SF-01","SF-03","SF-10","Ridge-1","Ridge-2","Ridge-4","Ridge-7","Park-1","Six-2","Six-4","Elm-0","Elm-3","Elm-5","Elm-8"]) and not fitting.is_empty():list.append("chair/seat-c")
	if id in ["Six-4","SF-10"] and "chair/seat-c" in list:list.append("chair/seat-d")
	return list

func base_stations(id,b,key):
	match key:
		"front","bed":
			if (key=="front")==(id in b.FRONT_BEDS):return ["bed/master","wardrobe/master"]
			return ["bed/child","chair/child"] if b.spec[10]=="child" else ["chair/"+b.spec[10]]+available(["sofa/study"])
		"lounge":return ["sofa/lounge"]
		"kitchen":
			var points=["fridge/kitchen","stove","tap"]
			if not b.upper and (id.begins_with("SF-") or id not in b.DINING_ROOMS):points+=["chair/seat-a","chair/seat-b"]
			return points
		"table":return ["fridge/kitchen","stove","tap","chair/seat-a","chair/seat-b"] if id in b.STREET_KITCHENS else ["chair/seat-a","chair/seat-b"]
		"bath","wash":return available(["vanity/bath","wc/bath","tub/bath","laundry/bath"] + (["shower/bath"] if id=="SF-02" else []))
		"sew":return ["chair/sewing"]
		"dining":return ["chair/seat-a","chair/seat-b"]
		"desk":return ["bed/child","chair/child"]
		"master":return ["bed/master","wardrobe/master"]
		"guest":
			if id=="SF-10":return ["bed/guest","wardrobe/guest"]
			if id=="Six-4":return ["bed/spare"]
			return ["telescope/observatory"] if id=="SF-03" else ["sofa/spare"]+available(["chair/spare"])
		"study":return ["vanity/up-bath","wc/up-bath","tub/up-bath"] if id=="SF-10" else ["chair/study"]+available(["sofa/study"])
		"child":return ["bed/child"]+available(["chair/child"])
		"mudroom":return ["bootrack/boots","preserves/pantry"]
		"laundry":return ["laundry/shed"]
		"sunroom":return ["sofa/sunroom","sofa/sunroom_armchair"]
		"spinet":return ["piano_bench/piano_stool"]
		"carport":return ["table/garage","laundry/garage"]
	return []

func mask(b,level):
	if masks.has(level):return masks[level]
	var grid=AStarGrid2D.new()
	grid.region=Rect2i(-LIMIT,-LIMIT,2*LIMIT+1,2*LIMIT+1)
	grid.cell_size=Vector2.ONE*PITCH
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for p in b.solid.get_children():
		if not p is CollisionShape3D or not p.shape is BoxShape3D or p.disabled:continue
		var shape=p.transform*AABB(-p.shape.size*.5,p.shape.size)
		if shape.end.y<level*3.2+.075 or shape.position.y>level*3.2+1.68:continue
		var lo=Vector2(shape.position.x,shape.position.z)
		var hi=Vector2(shape.end.x,shape.end.z)
		var rect=Rect2i(Vector2i(((lo-Vector2.ONE*PAD)/PITCH).ceil()),Vector2i.ZERO)
		rect.end=Vector2i(((hi+Vector2.ONE*PAD)/PITCH).floor())+Vector2i.ONE
		if rect.intersects(grid.region):grid.fill_solid_region(rect.intersection(grid.region))
	# Never seek shortcuts across an open stair shaft.
	if b.upper:grid.fill_solid_region(Rect2i(-12,-32,25,65))
	masks[level]=grid
	return grid

func clear(grid,a,c):
	var n=ceili(a.distance_to(c)*2.5)
	for i in n+1:
		var cell=Vector2i(Vector2(a).lerp(c,float(i)/maxi(n,1)).round())
		if grid.is_point_solid(cell):return false
	return true

func route(b,pt,key):
	var t=targets.get(key,[])
	var level=pt[3] if pt.size()>3 else 0
	if t.is_empty() or t[3]!=maxi(level,0):return []
	var grid=mask(b,t[3])
	var start=Vector2i((Vector2(pt[0],pt[1])/PITCH).round())
	# A rounded steering cell can be occupied when the actual Jade capsule
	# beside it fits. Walk out of that margin, never clear a blocked cell.
	var step_out=grid.is_point_solid(start)
	if step_out:
		var nearest=INF
		for i in range(-2,3):
			for j in range(-2,3):
				var p=Vector2i((Vector2(pt[0],pt[1])/PITCH).round())+Vector2i(i,j)
				var dist=Vector2(pt[0],pt[1]).distance_to(Vector2(p)*PITCH)
				if dist<nearest and not grid.is_point_solid(p):
					nearest=dist
					start=p
	if grid.is_point_solid(start):
		if "--trace" in options:print("ORIGIN ",parcel," ",key," at ",Vector2(start)*PITCH)
		return []
	var dir=t[2]
	var side=Vector2(dir.y,-dir.x)
	var faces=[dir]
	if key.begins_with("bed/"):faces=[side,-side,dir]
	if key.begins_with("chair/"):faces=[side,-side,dir]
	if key=="telescope/observatory":faces=[-dir]
	var choices=[]
	for normal in faces:
		var along=Vector2(normal.y,-normal.x)
		var span=along.abs().dot(t[1])
		if key in ["tap","stove"]:span=.3
		for gap in [.46,.39,.54]:
			for fraction in [0.,.52,-.52,.85,-.85]:
				# Walk to the middle of the new fixtures, not just a free edge.
				if key==exact_stop and fraction!=0.:continue
				var edge=t[0]+normal*normal.abs().dot(t[1])+along*fraction*span
				var dest=Vector2i(((edge+normal*gap)/PITCH).round())
				if not grid.is_in_boundsv(dest) or grid.is_point_solid(dest):continue
				var cost=Vector2(start).distance_to(dest)+absf(fraction)*4.+absf(gap-.46)*15.
				choices.append([cost,dest])
	choices.sort_custom(func(a,b):return a[0]<b[0])
	for pair in choices:
		var path=grid.get_id_path(start,pair[1])
		if path.is_empty() or path.size()>105:continue
		var points=[Vector2(start)*PITCH] if step_out else []
		var i=0
		while i+1<path.size():
			var j=path.size()-1
			while j>i+1 and not clear(grid,path[i],path[j]):j-=1
			points.append(Vector2(path[j])*PITCH)
			i=j
		if points.is_empty():points.append(Vector2(start)*PITCH)
		return points
	return []

func step_to(b,label,point):
	# The final 28 cm are a short analog stick ease-out to avoid overshoot.
	var dst=b.to_global(Vector3(point.x,0,point.y))
	var prev=INF
	var stuck=0
	for tick in 360:
		var from=jade.global_position
		var delta=Vector2(dst.x-from.x,dst.z-from.z)
		if delta.length()<.046:break
		if delta.length()<prev-.003:
			prev=delta.length()
			stuck=0
		stuck+=1
		if stuck>24:break
		jade.requested_direction=(delta/.28).limit_length()
		await physics_frame
		travel+=from.distance_to(jade.global_position)
	jade.requested_direction=Vector2.ZERO
	await wait_ticks(4)
	var loc=b.to_local(jade.global_position)
	if Vector2(loc.x,loc.z).distance_to(point)>.074 or not jade.is_on_floor():
		print("STOP ",label," ",loc," target ",point)
		return false
	legs+=1
	return true

func reach(b,label,pt,seen):
	if not await super.reach(b,label,pt,seen):return false
	if parcel!=label:reset(b,label)
	if pt.size()<3:return true
	if pt[2]=="return":
		if not check_coverage(label):return false
		print("STATIONS ",label," ",visited.size())
	var id=label.left(-2)
	var origin=Vector2(pt[0],pt[1])
	for key in stations(id,b,pt[2]):
		var path=route(b,pt,key)
		if path.is_empty():
			print("GAP ",label," ",pt," ",key)
			return false
		for point in path:
			if not await step_to(b,label+" "+key,point):return false
		var loc=b.to_local(jade.global_position)
		var level=targets[key][3]
		# The old terrain datum let the boot soles sink by about 6 cm.
		# Allow raised porch slabs but never an unsupported indoor floor.
		if absf(loc.y-level*3.2)>.035 or b.floor_index!=level or not b.cut:
			print("FLOOR ",label," ",key," ",loc," cut ",b.cut)
			return false
		visited[key]=true
		print("USE ",label," ",key," ",loc.snapped(Vector3.ONE*.01)," ",b.room(loc))
		if "--fixture-photos" in options and ("--key" not in options or key in ["table/garage","laundry/garage","stove","wardrobe/master","sofa/sunroom","sofa/lounge","sofa/spare"]):await snap(label+"-use-"+key.replace("/","-"))
		approached+=1
		path.pop_back()
		path.reverse()
		path.append(origin)
		for point in path:
			if not await step_to(b,label+" return "+key,point):return false
	return true
