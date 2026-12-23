extends SceneTree
# Run with --headless --fixed-fps 60 --script res://tests/test_eastgate.gd
var lab
var failed:=false

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool,label:String) -> void:
	if not ok:
		failed=true
		push_error(label+" at "+str(lab.player.position))

func settle(n:int) -> void:
	for i in n:await physics_frame

func walk(start:Vector3,d:Vector2,dist:float) -> void:
	var p=lab.player
	lab.heading=0.
	lab.aim()
	p._reset_map_actor_at(start,PI)
	await settle(8)
	for i in 290:
		p.requested_direction=d
		p.requested_run=true
		await physics_frame
		var delta:Vector3=p.position-start
		if Vector2(delta.x,delta.z).dot(d)>dist:break
	p.requested_direction=Vector2.ZERO
	await settle(14)
	print("WALK ",start," to ",p.position)

func run() -> void:
	lab=load("res://scenes/dev/eastgate/EastgateMall.tscn").instantiate()
	root.add_child(lab)
	current_scene=lab
	await settle(26)
	var p=lab.player
	p.scripted_input=true
	check(lab.mira and lab.mira.visible,"Mira")
	check(lab.mall.shop_count==67,"Retail count")
	# The middle of every shop entrance must accept a full-height player.
	var q:=PhysicsShapeQueryParameters3D.new()
	var clearance:=BoxShape3D.new()
	clearance.size=Vector3(1.,1.93,1.8)
	q.shape=clearance
	q.exclude=[p.get_rid()]
	var space:PhysicsDirectSpaceState3D=p.get_world_3d().direct_space_state
	for f in 2:
		for z in [61.,95.]:
			for wing in 2:
				var x:=65.+150*wing
				var widths:=[8.,9.,10.,9.,8.,8.,10.,9.,9.]
				if f==1 and wing==1 and z>90:widths=[20.,20.,20.,20.]
				for w in widths:
					q.transform=Transform3D(Basis.IDENTITY,Vector3(x+.5*w,1.04+5.4*f,z))
					check(space.intersect_shape(q,1).is_empty(),"Blocked shop "+str(q.transform.origin))
					x+=w
	for k in lab.ROUTES.size():
		lab.travel(k)
		await settle(18)
		check(p.position.distance_to(lab.entry)<.22 and p.is_on_floor(),"Spawn %d"%k)
		check(lab.upstairs==(lab.entry.y>4.),"Storey %d"%k)
	lab.travel(0)
	await walk(Vector3(178,.08,154),Vector2.UP,18.)
	check(lab.inside and p.position.z<139.,"South entrance")
	for rect:Rect2 in lab.mall.stair_slots:
		var z:=rect.get_center().y- (1. if rect.size.y>3. else 0.)
		var x:=rect.position.x
		await walk(Vector3(x-1.5,.07,z),Vector2.RIGHT,15.)
		check(lab.upstairs and p.position.x>x+12 and absf(p.position.y-5.4)<.08,"Ascent")
		await walk(Vector3(x+13.5,5.47,z),Vector2.LEFT,15.)
		check(not lab.upstairs and p.position.x<x and absf(p.position.y)<.08,"Descent")
	lab.encounter.enabled=true
	for k in [0,4,5]:
		lab.travel(k)
		await settle(32)
		check(lab.encounter.hunting and lab.encounter.get_child_count()==3,"Local patrol")
	lab.encounter.stop_audio()
	lab.process_mode=Node.PROCESS_MODE_DISABLED
	await settle(10)
	print("EASTGATE_TEST ",not failed)
	quit(int(failed))
