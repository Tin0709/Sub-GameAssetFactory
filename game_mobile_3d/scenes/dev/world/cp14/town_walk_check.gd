extends "res://scenes/dev/world/cp14/verify.gd"
## Follow contiguous public routes in NW survey coordinates. One spawn per walk.
## Run with --headless --audio-driver Dummy --fixed-fps 15
## --script res://scenes/dev/world/cp14/town_walk_check.gd [-- aged]
const WALKS={
"A1": [[304,333.5],[324.7,333.5],[324.7,344],[329,344],[330,353],[344,371],[348,373],[388,373]],
"A1 service":[[400,340],[416,340]],
"A2":[[424,335],[459,335],[482,335],[494,335],[538,335]],
"A2 civic":[[494,335],[494,365.7],[462,365.7],[460,365.7],[460,335]],
"A3":[[596,314],[596,329.3],[570.5,329.3],[596,329.3],[649,329.3]],
"B1":[[328,382],[328,399],[355,399],[355,395]],
"B2":[[424,408],[455,408],[462,408],[462,383],[460,383],[460,373],[460,383],[462,383],[462,420],[462,422],[488,422],[488,402.5],[514,402.5],[514,383]],
"B2 stalls":[[436,382],[436,398],[438,398],[438,408],[462,408]],
"B3":[[601,383],[601,405],[626,405],[626,439],[626,445],[626,471]],
"C1":[[304,481.5],[319,481.5],[343.8,481.5],[343.8,510],[375,510],[375,519]],
"C1 play":[[323,455],[323,481],[318,481],[318,486.8],[323,486.8],[323,494],[343.8,494],[360,494]],
"C2":[[524.9,462.9],[524.9,490],[523,490],[523,519]],
"C3":[[573,480],[582,480],[582,462.6],[593,462.6],[596,480],[586,480],[586,494]],
"C3 service":[[667,488],[645,488],[644,483],[635,483],[629,483]],
"D1":[[304,558],[326,558],[415,558]],
"D2":[[415,558],[470,558],[479,558],[479,556]],
"D3":[[634,586],[634,578],[618,578],[634,578],[634,558],[610,558],[667,558]]
}
func check():
	set_meta("cp14",true)
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	w=current_scene
	await wait_ticks(12)
	jade=w.street.player
	jade.scripted_input=true
	w.set_fixed_jade(true)
	var args=OS.get_cmdline_user_args()
	if "aged" in args:
		w.cycle_state()
		await wait_ticks(10)
	var spills=w.street.plan.find_children("WalkSpill_*","MultiMeshInstance3D",false,false)
	if spills.size()!=3 or w.street.plan.outbreak.visible!=("aged" in args):
		print("FAIL phase or spill count")
		failures+=1
	for spill in spills:
		if spill.visible!=("aged" in args):
			print("FAIL visibility ",spill.name)
			failures+=1
	if not "only" in args:
		collisions()
		await arrivals()
	for key in WALKS:
		if "only" in args and key not in args:continue
		var path=[]
		for pt in WALKS[key]:path.append(Vector2(pt[0]-600.,pt[1]-450.))
		await follow(key,path)
	print("WALK ",legs," legs ",snappedf(travel,.1),"m ",failures," failures")
	unload_current_scene()
	await wait_ticks(3)
	quit(1 if failures else 0)

func arrivals():
	var count=0
	var bad=0
	for b in w.valley.layout.buildings:
		if b.x<300 or b.x>672 or b.z<310 or b.z>590:continue
		count+=1
		var spot=w.PLACES["%02d · %s"%[int(b.num),b.name]]
		w.teleport(spot[0],spot[1])
		await wait_ticks(18)
		var diff=Vector2(jade.position.x-spot[0],jade.position.z-spot[1])
		if diff.length()>1.5 or not jade.is_on_floor():
			print("FAIL arrival ",b.id," ",diff," ",jade.position)
			bad+=1
	print("ARRIVALS ",count-bad,"/",count)
	if count!=50 or w.valley.layout.buildings.size()!=92:
		print("FAIL expected 50 buildings out of 92")
		failures+=1
	failures+=bad

# Compare each new street solid against other district solids, including
# older lots. Minor contacts under 2 cm in plan or 5 cm in height are OK.
func collisions():
	var plan=w.street.plan
	if not plan.has_meta("walk_first"):
		print("FAIL missing town walk")
		failures+=1
		return
	var sites=plan.solid.get_children()
	var shapes=[]
	var first=plan.get_meta("walk_first")
	var last=plan.get_meta("walk_last")
	for item in sites:
		var s=item.shape.size
		shapes.append(item.transform*AABB(-s*.5,s))
	var shift=Vector3(600,0,450)
	var n=0
	for i in range(first,last):
		var b=shapes[i]
		if b.position.x< -300 or b.end.x>72 or b.position.z< -140 or b.end.z>140:
			print("OOB ",b)
			n+=1
		for j in shapes.size():
			if i<=j and j<last:continue
			if b.intersects(shapes[j]):
				var intersect=b.intersection(shapes[j])
				if intersect.size.x>.02 and intersect.size.z>.02 and intersect.size.y>.05:
					print("CONFLICT ",b.get_center()+shift," vs ",shapes[j].get_center()+shift," ",intersect.size)
					n+=1
		for pool in w.valley.flora.stands.values():
			for tree in pool:
				var pt=tree.origin
				if Rect2(b.position.x,b.position.z,b.size.x,b.size.z).grow(.2).has_point(Vector2(pt.x,pt.z)):
					print("TRUNK ",pt+shift," ",b.get_center()+shift)
					n+=1
	print("SHAPES ",last-first," conflicts ",n)
	failures+=n
