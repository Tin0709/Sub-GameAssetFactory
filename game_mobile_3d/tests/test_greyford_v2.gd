extends SceneTree
var lab
var failed:=false
var review:=OS.get_cmdline_user_args().has("--review")

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool,message:String) -> void:
	if not ok:
		push_error(message)
		failed=true

func frames(n:int) -> void:
	for i in n:await physics_frame

func shot(label:String) -> void:
	if not review:return
	for i in 6:await RenderingServer.frame_post_draw
	var folder:=OS.get_environment("GREYFORD_REVIEW")
	check(not folder.is_empty() and root.get_texture().get_image().save_jpg(folder.path_join(label+".jpg"),.89)==OK,label)

func check_market() -> void:
	var key:=InputEventKey.new()
	key.keycode=KEY_P
	key.pressed=true
	lab._unhandled_input(key)
	check(lab.stage==12,"Market shortcut")
	var materials:Array=lab.town.market_materials
	var stalls:Array=lab.town.occluders.filter(func(item):return materials.has(item.mesh.material_override))
	check(stalls.size()==10,"Expected ten market canopies, got "+str(stalls.size()))
	check(not materials.is_empty(),"Market contact batches")
	if materials.is_empty():return
	var paint:ShaderMaterial=materials[0]
	check(paint.shader==lab.town.Weathered and paint.get_shader_parameter("contact_field").z>0.,"Market surface")
	check(lab.cover.market_mix==1. and paint.get_shader_parameter("street_power")<.1,"Market daylight")
	lab.fog_mode=2
	lab.weather()
	check(paint.get_shader_parameter("street_power")==1.,"Market street lights")
	key.keycode=KEY_L
	lab._unhandled_input(key)
	check(paint.get_shader_parameter("power")==0.,"Market power off")
	lab._unhandled_input(key)
	lab.fog_mode=0
	lab.weather()
	lab.travel(0)
	check(lab.cover.market_mix==0. and paint.get_shader_parameter("power")==1.,"Restore meadow / power")

func run() -> void:
	lab=load("res://scenes/dev/greyford_v2/GreyfordV2.tscn").instantiate()
	root.add_child(lab)
	current_scene=lab
	await frames(24)
	if not lab.jade:
		quit(1)
		return
	var p=lab.player
	p.scripted_input=true
	if OS.get_cmdline_user_args().has("--scale"):
		await scale_shot()
		quit(int(failed))
		return
	check(lab.jade.visible and lab.cover._field!=null,"Jade / Forest")
	var sites:Array=lab.town.sites+lab.town.rooms
	var homes:=0
	var exits:=0
	var space:PhysicsDirectSpaceState3D=p.get_world_3d().direct_space_state
	var capsule:CapsuleShape3D
	for part in p.find_children("*","CollisionShape3D",true,false):
		if part.shape is CapsuleShape3D:capsule=part.shape
	check(capsule!=null and is_equal_approx(capsule.height,1.7),"Actual Jade height")
	print("JADE_CAPSULE ",capsule.height," by ",capsule.radius*2.)
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=capsule
	query.exclude=[p.get_rid()]
	for i in sites.size():
		var b:AABB=sites[i].bounds
		for j in i:
			check(not b.intersects(sites[j].bounds),"Overlap "+str(i)+" and "+str(j)+" "+str(b))
		for road in lab.town.highways:
			check(not road.intersects(Rect2(b.position.x,b.position.z,b.size.x,b.size.z)),"Road overlap "+str(i))
		if sites[i].get("kind")=="HOUSE":homes+=1
		if sites[i].has("node"):
			var lot=sites[i].node
			check(is_equal_approx(lot.basis.z.z,sites[i].sign),"Door faces road "+str(i))
			check(sites[i].parts.size()>=5,"Cutaway groups "+str(i))
		for side in [-1,1]:
			if side==-1 and i>=lab.town.sites.size():continue
			for step in [-.65,0.,.65]:
				var at:=b.get_center()
				at.z+=side*(b.size.z*.5+step)
				at.y=capsule.height*.5+.05
				query.transform=Transform3D(Basis.IDENTITY,at)
				var found:=space.intersect_shape(query,1)
				if found.size():check(false,"Door blocked "+str(i)+" "+str(at)+" "+str(found[0].collider.get_path()))
			exits+=1
	var goals:=0
	var flats:=0
	for site in sites:
		goals+=audit_path(site,capsule,space,query)
		if site.has("upstairs"):
			flats+=1
			goals+=audit_path(site,capsule,space,query,true)
	check(flats==8 and sites.size()==160 and exits==318,"Incomplete neighbourhood")
	check(goals>=2169,"Incomplete interior coverage")
	print("INDOOR_CHECK sites=",sites.size()," destinations=",goals)
	print("PLAN_CHECK lots=",sites.size()," homes=",homes," passages=",exits)
	await stair_walk()
	check_market()
	if OS.get_cmdline_user_args().has("--street"):
		lab.travel(12)
		await frames(20)
		lab.get_node("HUD").hide()
		await shot("district12")
		await street_shots()
		await interiors(sites.filter(func(s):return s.has("upstairs")))
		print("MARKET_TEST ","FAIL" if failed else "PASS")
		quit(int(failed))
		return
	for i in lab.town.STOPS.size():
		lab.travel(i)
		await frames(23)
		check(p.is_on_floor() and p.position.distance_to(lab.entry)<.3,"Spawn "+str(i)+" "+str(p.position))
		if i==0:
			await shot("start")
			lab.atlas.show()
			await shot("map")
			lab.atlas.hide()
			lab.get_node("HUD").hide()
		await shot("district"+str(i))
		if i==0:
			lab.fog_mode=2
			lab.weather()
			await shot("dusk")
			lab.fog_mode=0
			lab.weather()
	lab.travel(0)
	await frames(24)
	lab.heading=0.
	lab.aim()
	for frame in 74:
		p.requested_direction=Vector2(0,-1)
		p.requested_run=true
		await physics_frame
	p.requested_direction=Vector2.ZERO
	await frames(20)
	print("MART_WALK ",p.position)
	check(lab.inside and p.position.z<0,"Quick Mart crossing")
	await shot("indoors")
	for point in [Vector3(-83,.1,7),Vector3(-83,.1,2),Vector3(54,.1,-1),Vector3(269,.1,21),Vector3(246,.1,270),Vector3(lab.town.river(307)-5,.1,307),Vector3(148,.1,-154),Vector3(-79,.1,-91)]:
		p._reset_map_actor_at(point,.25)
		lab.cover.refresh(point,true)
		lab.heading=.32
		lab.tilt=.69
		lab.pivot=lab.focus(point)
		await frames(28)
		check(p.is_on_floor() and p.position.distance_to(point)<.31,"Floor "+str(point))
		await shot("visit"+str(int(point.x))+"_"+str(int(point.z)))
	# Control-path smoke test, including one-click atlas travel and a full grass tile swap.
	var key:=InputEventKey.new()
	key.pressed=true
	for code in [KEY_L,KEY_L,KEY_G,KEY_M]:
		key.keycode=code
		lab._unhandled_input(key)
	check(lab.illuminated and lab.atlas.visible and lab.fog_mode==1,"Weather, lighting, map")
	if review:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var click:=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.pressed=true
		click.position=lab.atlas.zones[10].get_center()
		lab.atlas._gui_input(click)
		check(lab.stage==10 and not lab.atlas.visible,"Rail yard selection")
	check(lab.cover.live.size()==25,"Bounded ground cover")
	if review and OS.get_cmdline_user_args().has("--interiors"):
		await interiors(sites)
		await street_shots()
	print("GREYFORD_TEST ","FAIL" if failed else "PASS")
	quit(int(failed))

# Reachability on an inset 15 cm grid using the built scene's solids, including
# the two Orchard Lane buildings in world coordinates. No going outside around walls.
func audit_path(site:Dictionary,capsule:CapsuleShape3D,space:PhysicsDirectSpaceState3D,query:PhysicsShapeQueryParameters3D,upper:=false) -> int:
	var base:float=lab.town.Plan.LEVEL if upper else 0.
	var b:AABB=site.bounds
	var anchor:=not site.has("node")
	var origin:=Vector2(b.get_center().x,b.get_center().z) if anchor else Vector2.ZERO
	var body:Node3D=lab.town.world if anchor else site.node
	var floors:=Vector2(b.size.x,b.size.z)
	var address:=str(site.get("kind","Anchor"))+str(b.get_center())
	const GRID:=.15
	var half:=Vector2i((floors*.5-Vector2.ONE*.36)/GRID)
	var size:=half*2+Vector2i.ONE
	var blocked:=PackedByteArray()
	blocked.resize(size.x*size.y)
	var reach:=PackedInt32Array()
	var walls:Array[Rect2]=[]
	for part:CollisionShape3D in body.get_node("Solids").get_children():
		if not part.shape is BoxShape3D:
			check(anchor and part.shape is ConcavePolygonShape3D,"Unexpected non-box interior")
			continue
		var ext:Vector3=(part.basis*part.shape.size).abs()*.5
		if site.has("upstairs") and not is_zero_approx(part.rotation.x):
			# Reserve the stair opening on both grids. Test its walkable slope separately.
			ext.z=lab.town.Plan.LANDING
		elif part.position.y-ext.y>base+capsule.height or part.position.y+ext.y<base+.08:continue
		var loc:=Vector2(part.position.x,part.position.z)-origin
		var radius:=Vector2(ext.x,ext.z)
		var rect:=Rect2(loc-radius,radius*2.)
		if not rect.intersects(Rect2(-floors*.5,floors)):continue
		if not anchor or Rect2(-floors*.5,floors).has_point(loc):
			for prev in walls:
				if minf(radius.x,radius.y)<.12 and minf(prev.size.x,prev.size.y)<.24:continue
				var overlap:=rect.intersection(prev).size
				if minf(overlap.x,overlap.y)>.033:check(false,"Furniture overlap "+address+str(rect,prev))
			walls.append(rect)
		var spread:=radius+Vector2.ONE*(capsule.radius+.01)
		var lo:=(Vector2i(((loc-spread)/GRID).ceil())+half).max(Vector2i.ZERO)
		var hi:=(Vector2i(((loc+spread)/GRID).floor())+half).min(size-Vector2i.ONE)
		for z in range(lo.y,hi.y+1):
			for x in range(lo.x,hi.x+1):blocked[z*size.x+x]=1
	var start:=(size.y-1)*size.x+half.x
	if upper:start=(half.y+roundi(-4.57/GRID))*size.x+half.x+roundi(lab.town.Plan.CX/GRID)
	check(blocked[start]==0,"Blocked entrance "+address)
	blocked[start]=2
	reach.append(start)
	var cursor:=0
	while cursor<reach.size():
		var index:=reach[cursor]
		cursor+=1
		for next:int in [index-1,index+1,index-size.x,index+size.x]:
			if next<0 or next>=blocked.size() or blocked[next]:continue
			if absi(next%size.x-index%size.x)>1:continue
			blocked[next]=2
			reach.append(next)
	var targets:Array=site.upstairs if upper else site.destinations
	check(targets.size()>=3,"Missing destinations "+address)
	for goal in targets:
		var target:Vector2=goal[1]-origin
		var at:=Vector2i((target/GRID).round())+half
		var arrived:=false
		for j in [0,-1,1]:
			for i in [0,-1,1]:
				var cell:=at+Vector2i(i,j)
				if blocked[cell.y*size.x+cell.x]!=2:continue
				var pt:=Vector2(cell-half)*GRID+origin
				var floor_point:=body.to_global(Vector3(pt.x,base+capsule.height*.5+.05,pt.y))
				query.transform=Transform3D(Basis.IDENTITY,floor_point)
				if space.intersect_shape(query,1).is_empty():
					arrived=true
					break
			if arrived:break
		check(arrived,"Unreachable "+address+" "+goal[0]+" "+str(target))
	return targets.size()


func interiors(sites:Array) -> void:
	lab.atlas.hide()
	lab.get_node("HUD").hide()
	lab.fog_mode=0
	lab.weather()
	lab.stage=0
	lab.overview=0.
	var seen:={}
	for site in sites:
		var bounds:AABB=site.bounds
		var center:=bounds.get_center()
		var kind:String=site.get("kind","Orchard" if center.x<0 else "QuickMart")
		if kind=="HOUSE":
			if center.z!=2:continue
			kind+=str(int(center.x))
		if seen.has(kind):continue
		seen[kind]=true
		var at:=Vector3(center.x,.09,center.z)
		if kind in ["CHAPEL","CINEMA","HALL"]:at.x+=.13
		if kind=="QuickMart":at.z+=1.
		lab.player._reset_map_actor_at(at,.15)
		lab.cover.refresh(at,true)
		lab.heading=.16 if site.get("sign",1)>0 else PI+.16
		lab.tilt=1.01
		lab.pivot=lab.focus(at)
		lab.zoom=maxf(bounds.size.z*1.02,bounds.size.x*.681)+1.88
		lab.camera.size=lab.zoom
		lab.aim()
		lab.update_view(1.)
		await frames(5)
		await shot("room-"+kind)

func jade_bounds() -> AABB:
	# Deform the actual GLB vertices. Mesh AABBs alone represent the bind pose.
	var low:=Vector3.INF
	var high:=-Vector3.INF
	for piece:MeshInstance3D in lab.jade.meshes:
		var rig:Skeleton3D=piece.get_node(piece.skeleton)
		var bones:Array[Transform3D]=[]
		for i in piece.skin.get_bind_count():
			var id:=piece.skin.get_bind_bone(i)
			var label:=piece.skin.get_bind_name(i)
			if label!=&"":id=rig.find_bone(label)
			bones.append(rig.global_transform*rig.get_bone_global_pose(id)*piece.skin.get_bind_pose(i))
		for surface in piece.mesh.get_surface_count():
			var arrays:=piece.mesh.surface_get_arrays(surface)
			var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var stride:=roundi(float(arrays[Mesh.ARRAY_BONES].size())/vertices.size())
			for i in vertices.size():
				var pt:=Vector3.ZERO
				for j in stride:
					var k:=i*stride+j
					var weight:float=arrays[Mesh.ARRAY_WEIGHTS][k]
					if weight>0.:pt+=(bones[arrays[Mesh.ARRAY_BONES][k]]*vertices[i])*weight
				low=low.min(pt)
				high=high.max(pt)
	return AABB(low-lab.player.position,high-low)

func scale_shot() -> void:
	lab.get_node("HUD").hide()
	lab.heading=PI+.294
	lab.tilt=.518
	lab.zoom=5.4
	lab.camera.size=lab.zoom
	var site:Dictionary=lab.town.sites.filter(func(s):return s.bounds.get_center().x==-83 and s.bounds.get_center().z==2)[0]
	var bed:Vector2=site.destinations.filter(func(g):return g[0]=="bed")[0][1]
	var at:Vector3=site.node.to_global(Vector3(bed.x,.08,bed.y))
	lab.player._reset_map_actor_at(at,.16)
	lab.cover.refresh(at,true)
	lab.pivot=lab.focus(at)
	lab.aim()
	lab.update_view(1.)
	await frames(36)
	var actual:=jade_bounds()
	check(absf(actual.size.y-1.70)<.04 and absf(actual.position.y)<.04,"Jade scale and feet")
	print("JADE_BODY ",actual)
	await shot("bedside-new")


func stair_walk() -> void:
	var p=lab.player
	lab.travel(12)
	lab.get_node("HUD").hide()
	for site in lab.town.sites:
		if not site.has("upstairs"):continue
		var shop:Node3D=site.node
		var at:=shop.to_global(Vector3(lab.town.Plan.CX,.08,4.74))
		p._reset_map_actor_at(at,PI)
		lab.heading=.19 if site.sign>0 else PI+.19
		lab.tilt=.92
		lab.zoom=17.
		lab.camera.size=17.
		lab.pivot=lab.focus(at)
		lab.aim()
		lab.update_view(1.)
		await frames(22)
		for heading in [-1.,1.]:
			var ticks:=0
			for tick in 130:
				# Simulate a held key each tick, even when the review window loses focus.
				p.requested_direction=Vector2(0,heading*site.sign)
				p.requested_run=true
				ticks+=1
				await physics_frame
				if shop.to_local(p.position).z*heading>4.55:break
			p.requested_direction=Vector2.ZERO
			await frames(18)
			var pos:=shop.to_local(p.position)
			var top:bool=heading<0.
			print("STAIR ",site.kind," ",pos," ticks ",ticks)
			check(p.is_on_floor() and pos.z*heading>4.52 and absf(pos.y-(lab.town.Plan.LEVEL if top else 0.))<.05,"Stair "+site.kind)
			check(lab.lit_upper==top and is_equal_approx(site.upper_parts[0].material_override.get_shader_parameter("fade"),float(top)),"Storey visibility")
			if top and site.kind in ["BOOKS","DELI"]:await shot("landing-"+site.kind)
	lab.get_node("HUD").show()

func street_shots() -> void:
	lab.get_node("HUD").hide()
	lab.fog_mode=0
	lab.weather()
	lab.stage=12
	lab.overview=0.
	for setup in [
		["promenade",Vector3(36,.095,198),.59,.68,25.],
		["market",Vector3(36,.095,190),-.38,.51,14.],
		["flat",Vector3(20.81,4.05,182),.22,.95,15.4],
		["house",Vector3(-83,.1,12.3),.51,.52,13.8],
		["kitchen",Vector3(-61,.1,2),.18,1.04,13.8],
	]:
		var at:Vector3=setup[1]
		lab.player._reset_map_actor_at(at,.16)
		lab.cover.refresh(at,true)
		lab.heading=setup[2]
		lab.tilt=setup[3]
		lab.zoom=setup[4]
		lab.camera.size=lab.zoom
		lab.pivot=lab.focus(at)
		lab.aim()
		lab.update_view(1.)
		await frames(18)
		check(lab.player.is_on_floor() and lab.player.position.distance_to(at)<.24,"Review floor "+setup[0])
		await shot(setup[0])
