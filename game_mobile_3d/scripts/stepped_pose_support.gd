extends RefCounted
## Visual-only fit for a stepped surface over a continuous height field.
## sample(x,z) returns the actual visible height, or NAN outside the map's
## supported materials. The physics body and camera keep following the ramp.
var sample:Callable
var points:Array[Array]=[[],[]]
var offset:=0.
var limit:=.60

func setup(actor:CharacterBody3D,height_at:Callable,max_lift:float)->void:
	if not actor.primary_ready or not actor.direction_adapter or not actor.render_presenter:return
	for side in 2:
		for e in actor.direction_adapter._sole_points[side]:
			points[side].append([e.bone,Transform3D(e.bind)*Vector3(e.point)])
		if points[side].is_empty():return
	sample=height_at
	limit=max_lift
	actor.render_presenter.support_lift=solve

func on_field(actor:CharacterBody3D)->bool:
	if not actor.is_on_floor() or actor.jump_active or actor.is_dead:return false
	# Never follow terrain hidden below a floor, bridge, tree or prop.
	# Some colliders share a body with terrain so check the hit shape.
	var terrain:=false
	for i in actor.get_slide_collision_count():
		var hit:=actor.get_slide_collision(i)
		if hit.get_normal().y<.6:continue
		var shape=hit.get_collider_shape()
		if not shape is CollisionShape3D or not shape.shape is HeightMapShape3D:return false
		terrain=true
	return terrain

func target(actor:CharacterBody3D,bones:Array)->float:
	if not on_field(actor):return 0.
	var root:=actor.global_position
	var base:float=sample.call(root.x,root.z)
	if not is_finite(base):return 0.
	var highest:=-INF
	var lowest:=INF
	for boot in points:
		for e in boot:
			var p:=Transform3D(bones[e[0]])*Vector3(e[1])
			var y:float=sample.call(p.x,p.z)
			if not is_finite(y) or y>root.y+limit:continue
			highest=maxf(highest,y-p.y)
			lowest=minf(lowest,y)
	if not is_finite(highest):return 0.
	# Keep the authored foot motion on flat ground. Only compensate
	# for the difference between the support ramp and the visible steps.
	if lowest==base and absf(base-root.y)<.015 and highest<.04:return 0.
	return clampf(highest+.002,-limit,limit)

func solve(actor:CharacterBody3D,bones:Array,reset:bool)->float:
	if reset or not sample.is_valid():
		offset=0.
		return 0.
	var goal:=target(actor,bones)
	var dt:=actor.get_physics_process_delta_time()
	var rise:=goal>offset
	var delta:=(goal-offset)*(1.-exp(-dt*(24. if rise else 16.)))
	offset+=clampf(delta,-2.65*dt,3.4*dt)
	if absf(offset)<.0002 and goal==0.:offset=0.
	return offset
