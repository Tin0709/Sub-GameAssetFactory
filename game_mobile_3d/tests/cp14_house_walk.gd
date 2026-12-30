extends "res://scenes/dev/world/cp14/verify.gd"
## Run with --headless --audio-driver Dummy --fixed-fps 10 --script
## res://tests/cp14_house_walk.gd [-- --select Oak-1 Six-4] [--day | --aged].
## Omit --headless for --photos, set JADE_SCREEN to a local evidence folder.
## Actual CP14 collision & cutaway regression. Each traversal has one start
## outside only. Never relocate Jade on failure or continue past a blocked door.
const Sites=preload("res://scenes/dev/world/cp14/garden_sites.gd")
var options=OS.get_cmdline_user_args()
var output=OS.get_environment("JADE_SCREEN")
var stage=OS.get_environment("PILOT_STAGE")
var visits=0
var rooms_checked=0

func check():
	if "--photos" in options and (DisplayServer.get_name()=="headless" or not DirAccess.dir_exists_absolute(output)):
		printerr("Photos require a viewport and an existing JADE_SCREEN directory")
		quit(2)
		return
	if "--select" in options:
		for id in options:
			if not id.begins_with("--") and id not in Sites.SITES:
				printerr("Unknown parcel ",id)
				quit(2)
				return
	set_meta("cp14",true)
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	w=current_scene
	await wait_ticks(20)
	jade=w.street.player
	jade.scripted_input=true
	jade.requested_run=false
	w.set_fixed_jade(true)
	w.get_node("Interface").hide()
	var lots=[]
	for r in w.valley.layout.buildings:
		if r.cat=="house" or r.id=="SF-10":lots.append(r.id)
	if w.street.plan.settlement.at.size()!=92 or Sites.SITES.size()!=46 or lots.size()!=46 or Sites.SITES.keys().any(func(id):return lots.count(id)!=1):
		printerr("Inventory changed. Reconcile the audit.")
		quit(2)
		return
	for phase in 2:
		if phase and "--day" in options:continue
		if not phase and "--aged" in options:continue
		if w.street.plan.market.aged!=(phase==1):w.cycle_state()
		w.set_hour(1110 if phase else 930)
		await wait_ticks(15)
		for id in Sites.SITES:
			if "--select" in options and id not in options:continue
			var b=w.street.plan.settlement.at[id]
			var route=itinerary(id,b)
			if not id.begins_with("SF-") and b.spec[7]!="none":
				add_wing(id,b,route)
			var first=route.pop_front()
			var start=b.to_global(Vector3(first[0],0,first[1]))
			w.teleport(start.x,start.z)
			await wait_ticks(16)
			var label=id+"-"+str(phase)
			var here=b.to_local(jade.global_position)
			var before=travel
			var seen={}
			var ok=Vector2(here.x,here.z).distance_to(Vector2(first[0],first[1]))<.3 and jade.is_on_floor() and b.aged==(phase==1) and w.street.fixed_jade
			if not ok:print("FAIL arrival ",label," ",here," wanted ",first," aged ",b.aged)
			for pt in route:
				if not ok:break
				ok=await reach(b,label,pt,seen)
			var missing=[]
			for k in b.rooms.size():
				if not seen.has(k):missing.append(str(k)+"/"+b.rooms[k][2])
			if not missing.is_empty():
				ok=false
				print("UNVERIFIED ",label," ",missing)
			if not ok:failures+=1
			visits+=1
			rooms_checked+=seen.size()
			print("RESULT ",label," ",ok," ",seen.size(),"/",b.rooms.size()," ",snappedf(travel-before,.01),"m ",seen.values())
	print("DONE ",visits," visits ",rooms_checked," zones ",legs," legs ",snappedf(travel,.01),"m ",failures," incomplete")
	unload_current_scene()
	await process_frame
	await process_frame
	quit(int(failures>0 or not visits))

func reach(b,label,pt,seen):
	var goal=b.to_global(Vector3(pt[0],0,pt[1]))
	var best=INF
	var stale=0
	var arrived=false
	for tick in 680:
		var here=jade.global_position
		var direction=Vector2(goal.x-here.x,goal.z-here.z)
		if direction.length()<.105:
			arrived=true
			break
		if direction.length()<best-.005:
			stale=0
			best=direction.length()
		stale+=1
		if stale>26:break
		jade.requested_direction=direction.normalized()
		await physics_frame
		travel+=here.distance_to(jade.global_position)
	jade.requested_direction=Vector2.ZERO
	await wait_ticks(5)
	var pos=b.to_local(jade.global_position)
	var name=b.room(pos)
	var spot=pt[2] if pt.size()>2 else ""
	var level=pt[3] if pt.size()>3 else 0
	var indoor=level>=0 and spot!=""
	var ok=arrived and Vector2(pos.x,pos.z).distance_to(Vector2(pt[0],pt[1]))<.28 and jade.is_on_floor()
	if indoor:
		ok=ok and absf(pos.y-level*3.2)<.19 and b.floor_index==level and b.cut and (not b.upper or b.low==(level==0))
		if pt.size()>4:ok=ok and name==pt[4]
	if spot=="bath" and "wash_leaves" in b and b.wash_leaves:ok=ok and b.wash_leaves.travel>.95
	if spot=="return":ok=ok and not b.cut and b.floor_index==0
	if not ok:
		print("FAIL ",label," target ",pt," got ",pos," ",name," floor ",b.floor_index," cut ",b.cut," low ",b.low," ground ",jade.is_on_floor())
	if "--trace" in options:print("AT ",label," ",pt," -> ",pos," ",name)
	if "--photos" in options and (not ok or spot!="") and ("--key" not in options or not ok or spot in ["front","bath","guest","master","kitchen","dining","lounge","table","wood","garage"]):
		await snap(label+"-"+(spot if ok else "block"))
	if not ok:return false
	if indoor:
		for i in b.rooms.size():
			var r=b.rooms[i]
			if r[1]==level and r[0].has_point(Vector2(pos.x,pos.z)) and name==r[2]:seen[i]=str(level)+"/"+name
	legs+=1
	return true

func snap(label):
	await wait_ticks(20)
	await RenderingServer.frame_post_draw
	var v=w.get_viewport()
	var im=v.get_texture().get_image()
	if v.use_hdr_2d:im=load("res://scenes/dev/world/review_color.gd").display(im,true)
	im.save_jpg(output+"/"+label+"-"+stage+".jpg",.9)

func itinerary(id,b):
	if id in ["SF-01","SF-02"]:return heritage(id)
	if id in ["SF-03","SF-10","Six-4","Ridge-7","Oak-4"]:return floors(id,b)
	var x=b.entrance
	var z=b.depth
	var street=Sites.curb_for(id)-1.
	var doglegs={"Mill-3":[-4.53,11.57],"Laurel-1":[3.98,12.08],"Laurel-3":[-3.48,11.83],
		"Park-2":[-3.84,13.77],"Six-2":[3.93,12.59]}
	var path=[[x,street]]
	if id in doglegs:
		var turn=doglegs[id]
		path=[[turn[0],street],[turn[0],turn[1]],[x,turn[1]]]
	var entrance=path.duplicate(true)
	path.append([x,z+1.,"porch",-1])
	if id=="Ridge-4":path.append_array([[x,5.92],[-3.01,5.92],[-2.62,8.,"sunroom",0,"Hiên kính"],[-3.01,5.92],[x,5.92]])
	var front=b.flex_door()
	var back=b.bedroom_door()
	path.append([x,z-1.])
	if id=="Ridge-1":
		path.append_array([[.09,4.097],[3.347,4.146],[3.704,5.528,"spinet",0,"Góc đàn"],[3.347,4.146],[.09,4.097]])
	path.append_array([[-.28,front],[-2.88,front,"front"]])
	if id=="Oak-3":path.append_array([[-3.58,4.57,"quilt"],[-2.88,front]])
	if id=="Oak-2":path.append_array([[-2.897,5.57,"bay"],[-2.88,front]])
	path.append_array([[-.28,front],[-.28,.88],[-.28,back,"hall",0,"Hành lang"],[-2.89,back,"bed"]])
	if id=="Six-1":path.append_array([[-3.37,-1.41],[-2.71,-2.59],[-2.71,-4.55,"rail"],[-2.71,back]])
	path.append_array([[-.28,back],[-.28,-z+2.28,"bath",0,"Phòng tắm"],[-.28,.88]])
	if id in b.DINING_ROOMS:
		var door=(b.width+1.064)*.5+.21
		path.append_array([[.58,.67],[.59,-.68],[1.94,-.74,"kitchen"],[door,-.62,"table"],[door,.87,"lounge"],[.59,.76]])
	elif id in b.STREET_KITCHENS:
		path.append_array([[1.45,2.44,"table"],[1.01,.74],[1.78,-.04],[1.94,-z*.39,"lounge"],[1.78,-.04],[1.01,.74]])
	else:
		# Walk down the middle of the service aisle instead of scraping
		# the chair backs on the two narrow tenant-house plans.
		var lane=1.773 if id in ["Mill-3","Elm-2"] else 1.94
		path.append_array([[1.01,.74],[1.78,-.04],[lane,-z*.39,"kitchen"]])
		if id in b.GALLEYS:
			path.append_array([[lane,1.26-z],[2.14,-z],[2.14,-z-2.49,"yard",-1],[2.14,-z],[lane,1.26-z]])
		path.append_array([[1.78,-.04],[1.01,.74],[.72,2.72,"lounge"]])
	path.append_array([[-.28,front],[x,z-1.],[x,z+1.]])
	entrance.reverse()
	entrance[-1].append_array(["return",-1])
	return path+entrance

func heritage(id):
	if id=="SF-01":
		return [[-.68,16.],[-.68,6.46,"porch",-1],[-.68,1.23],[-3.71,1.23,"desk"],[-.68,1.23],[-.68,-1.23],
			[-2.5,-1.23],[-2.5,-3.3,"master"],[-2.5,-1.23],[-.68,-1.23],[.01,-1.23],[.01,-2.87,"bath"],
			[.01,.13],[2.,.13],[2.,-3.09,"kitchen"],[2.,.13],[4.15,.13],[4.15,3.52],[3.03,3.52,"lounge"],
			[4.15,3.52],[4.15,.13],[-.68,.13],[-.68,7.73],[7.,7.73],[7.,.12,"carport",-1],
			[7.,7.73],[-.68,7.73],[-.68,16.,"return",-1]]
	return [[-2.81,16.],[-2.81,13.21],[.12,13.21],[.12,5.69,"porch",-1],[.12,1.654],[3.71,1.654,"sew"],
		[.12,1.654],[.12,-.71],[2.32,-.71],[2.32,-1.04],[4.31,-1.04,"master"],[2.32,-1.04],[.12,-.71],
		[.12,-2.61,"bath"],[.12,-.56],[-1.58,-.56],[-1.58,-2.86],[-3.68,-2.86,"kitchen"],
		[-1.58,-2.86],[-1.58,-.56],[.12,-.56],[.12,.32],[-3.3,.32,"lounge"],[.12,.32],[.12,8.16],
		[-6.51,8.16],[-6.51,-5.21],[-2.64,-5.21],[-2.64,-7.04,"laundry",0,"Nhà giặt"],
		[-2.64,-5.21],[-6.51,-5.21],[-6.51,8.16],[.12,8.16],[.12,13.21],[-2.81,13.21],[-2.81,16.,"return",-1]]

func floors(id,b):
	var x=0. if id.begins_with("SF-") else b.entrance
	var road=Sites.curb_for(id)-1.
	var hall=3.69
	var aisle=2.29 if id=="Six-4" else 2.08
	var path=[[x,road],[x,b.depth+1.,"porch",-1],[0.,hall,"entry"],[-2.31,hall,"lounge"],[0.,hall],
		[aisle,hall,"dining"],[aisle,-hall],[3.9,-hall,"kitchen"],[0.,-hall,"rear"],[-2.45,-hall,"wash"],[0.,-hall],
		[0.,-b.depth-1.42,"back",-1],[0.,-hall],[aisle,-hall],[aisle,hall],[0.,hall],
		[0.,-hall,"up",1],[-2.52,-hall,"child",1],[0.,-hall],[3.17,-hall,"study",1],[1.67,-hall],
		[1.67,.4,"corridor",1],[1.67,hall],[3.16,hall,"guest",1],[0.,hall,"landing",1],[-2.48,hall,"master",1],
		[1.67,hall],[1.67,-hall],[0.,-hall],[0.,hall,"down"],[x,b.depth+1.],[x,road,"return",-1]]
	if id=="SF-03":path.remove_at(11) # Hawkins has a rear window, not a door.
	if id=="SF-10":
		path[11]=[0.,-7.12,"mudroom"]
		path.insert(12,[0.,-10.16,"back",-1])
	return path

# A second excursion on foot from the same curb, without reloading the lot.
func add_wing(id,b,path):
	var first=path[0]
	var road=first[1]
	var kind=b.spec[7]
	var x=b.width+(1.79 if kind=="car" else 1.25 if kind=="woodshed" else 1.)
	var z=b.depth
	var lane=x
	if id in ["Oak-1","Oak-2","Laurel-1","Laurel-4","Oak-6"]:lane=x-1.48
	var approaches={
		"Elm-9":[[first[0],9.86],[5.04,9.86],[5.04,7.12],[x,7.12]],
		"Park-3":[[first[0],14.35],[6.55,14.35],[6.55,8.2],[x,8.2]],
		"Ridge-1":[[first[0],9.09],[7.04,9.09],[7.04,4.13]],
		"Ridge-3":[[8.95,road],[8.95,4.33],[x,4.33]],
		"Ridge-5":[[first[0],10.21],[3.13,10.21],[3.13,9.37],[x,9.37]],
		"Oak-1":[[.22,9.21],[6.49,9.21],[6.49,1.45],[7.26,1.45]],
		"Oak-5":[[first[0],8.13],[x,8.13]],
		"Mill-0":[[6.29,road],[6.29,6.71],[x,6.71]],
		"Mill-3":[[-4.53,11.57],[b.entrance,11.57],[b.entrance,8.77],[3.24,8.77],[3.24,8.12],[x,8.12]],
		"Laurel-3":[[-3.48,11.83],[.35,11.83],[.35,9.24],[x,9.24]],
	}
	var approach=approaches.get(id,[[lane,road],[lane,z+1.17],[x,z+.57]])
	if kind=="car":
		approach.append_array([[x,z-2.78],[x,z-5.03,"garage",0,"Garage" if id in b.Frontage.ENCLOSED else "Hiên xe"]])
	elif kind=="woodshed":approach.append([x,-z+2.46,"wood"])
	else:approach.append([x,z-2.29,"bay"])
	path[-1]=[first[0],road]
	path.append_array(approach)
	approach.pop_back()
	approach.reverse()
	path.append_array(approach)
	path.append([first[0],road,"return",-1])
