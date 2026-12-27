extends RefCounted
## Visual-only fit for a stepped surface over a continuous height field.
## sample(x,z) returns the actual visible height, or NAN outside the map's
## supported materials. The physics body and camera keep following the ramp.
var sample:Callable
var points:Array[Array]=[[],[]]
var offset:=Vector3.ZERO
var ray:=PhysicsRayQueryParameters3D.new()
var limit:=.60

func setup(actor:CharacterBody3D,height_at:Callable,max_lift:float)->void:
	if not actor.primary_ready or not actor.direction_adapter or not actor.render_presenter:return
	for side in 2:
		for e in actor.direction_adapter._sole_points[side]:
			points[side].append([e.bone,Transform3D(e.bind)*Vector3(e.point)])
		if points[side].is_empty():return
	sample=height_at
	ray.exclude=[actor.get_rid()]
	ray.collision_mask=actor.collision_mask
	limit=max_lift
	actor.render_presenter.support_shift=solve

func is_field(shape:Object)->bool:
	return shape is CollisionShape3D and shape.shape is HeightMapShape3D

func on_field(actor:CharacterBody3D)->bool:
	if not actor.is_on_floor() or actor.jump_active or actor.is_dead:return false
	# Some trunks share a body with terrain. Check shapes, not bodies.
	var terrain:=false
	for i in actor.get_slide_collision_count():
		var hit:=actor.get_slide_collision(i)
		if hit.get_normal().y<.6:continue
		if not is_field(hit.get_collider_shape()):return false
		terrain=true
	if terrain:return true
	# Downhill floor snapping can report support without any slide contacts.
	ray.from=actor.global_position+Vector3.UP*.22
	ray.to=actor.global_position-Vector3.UP*.28
	var result:=actor.get_world_3d().direct_space_state.intersect_ray(ray)
	if result.is_empty() or not result.collider is StaticBody3D:return false
	var body:StaticBody3D=result.collider
	return is_field(body.shape_owner_get_owner(body.shape_find_owner(result.shape)))

func target(actor:CharacterBody3D,bones:Array)->Vector3:
	var root:=actor.global_position
	var base:float=sample.call(root.x,root.z)
	if not is_finite(base) or not on_field(actor):return Vector3.ZERO
	var highest:=-INF
	var lowest:=INF
	var overhang:=Vector3.ZERO
	var extra:=-INF
	var aim:=Vector3(actor.velocity.x,0.,actor.velocity.z)*.038
	for boot in points:
		for e in boot:
			var p:=Transform3D(bones[e[0]])*Vector3(e[1])
			var y:float=sample.call(p.x,p.z)
			if not is_finite(y) or y>root.y+limit:continue
			lowest=minf(lowest,y)
			if y>base and actor.current_speed<.12:
				# A single toe grazing the next tile should not lift the
				# whole pose by a block. Test a small inset towards the body.
				var d:=(root-p)*Vector3(1.,0.,1.)
				var inset:=d.limit_length(.064)
				var low:float=sample.call(p.x+inset.x,p.z+inset.z)
				if low==base:
					extra=maxf(extra,y-p.y)
					overhang=inset
					y=low
			elif aim.length_squared()>.001:
				# Anticipate contact with the next riser, preserving the swing.
				var next:float=sample.call(p.x+aim.x,p.z+aim.z)
				if is_finite(next) and next<=root.y+limit and next>y:
					y=lerpf(y,next,.53)
			highest=maxf(highest,y-p.y)
	if not is_finite(highest):return Vector3.ZERO
	if extra>highest+.20:
		# Accept only if all corners still fit the lower shelf.
		for boot in points:
			for e in boot:
				var p:=Transform3D(bones[e[0]])*Vector3(e[1])+overhang
				if sample.call(p.x,p.z)!=base:
					highest=maxf(highest,extra)
					overhang=Vector3.ZERO
	else:overhang=Vector3.ZERO
	if lowest==base and absf(base-root.y)<.015 and highest<.04:return overhang
	overhang.y=clampf(highest+.002,-limit,limit)
	return overhang

func solve(actor:CharacterBody3D,bones:Array,reset:bool)->Vector3:
	if reset or not sample.is_valid():
		offset=Vector3.ZERO
		return offset
	var goal:=target(actor,bones)
	var dt:=actor.get_physics_process_delta_time()
	var rise:=goal.y>offset.y
	var delta:=(goal.y-offset.y)*(1.-exp(-dt*(28. if rise else 21.)))
	offset.y+=clampf(delta,-2.9*dt,3.5*dt)
	offset.x=move_toward(offset.x,goal.x,.51*dt)
	offset.z=move_toward(offset.z,goal.z,.51*dt)
	if offset.length_squared()<.00000004 and goal==Vector3.ZERO:offset=Vector3.ZERO
	return offset
