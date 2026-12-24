extends "res://scenes/dev/greyford_v2/jade_actor.gd"
## First Morning only. Keep ACT poses on the grounded gait through short,
## supported height changes. A real ledge still hands off to the air controller.
const BLOCK:=preload("valley.gd").B
const JUMP_PEAK:=1.015
const APEX_SECONDS:=.238
const STEP_LIMIT:=BLOCK+.012
const SNAP:=.045

class Approach extends "res://scripts/mechanic_lab_step_up.gd":
	func lift(body:CharacterBody3D,dir:Vector3,dt:float,enabled:bool)->bool:
		# Reserve more horizontal travel at a run. Keep all MechanicLab head,
		# landing and steering checks, including the rounded capsule transfer.
		if not active:
			var speed:=Vector2(body.velocity.x,body.velocity.z).length()
			_approach_reach=clampf(speed*.141-.246,.065,.46)
		var starting:=not active
		var lifting:=before_move(body,dir,dt,enabled,.09,STEP_LIMIT,.166)
		if lifting and starting:
			# Give a full block more time without dragging out shallow steps.
			_duration+=smoothstep(.45,BLOCK,_target_y-_start_y)*(.096-.053*_approach_reach/.46)
		return lifting

	var corner:=false
	var corner_top:=Vector3.ZERO

	func _probe(body:CharacterBody3D,dir:Vector3,dt:float,minimum:float,maximum:float)->float:
		corner=false
		var rise:=super._probe(body,dir,dt,minimum,maximum)
		if rise>0. or not body.is_on_wall():return rise
		# Inside corner between two different heights. Only follow a real
		# blocking terrace and the actual heading, never a neighbouring prop.
		var collision:=body.get_node(_shape_path) as CollisionShape3D
		if not collision or collision.disabled or not collision.shape is CapsuleShape3D:return 0.
		var capsule:=collision.shape as CapsuleShape3D
		var space:=body.get_world_3d().direct_space_state
		var mask:=body.collision_mask & 1
		var exclude:Array[RID]=[body.get_rid()]
		var feet:=body.global_position
		var wall:=_ray(space,feet+Vector3.UP*.05,feet+Vector3.UP*.05+dir*(capsule.radius*1.55+.03),mask,exclude)
		if wall.is_empty() or not wall.collider.is_in_group(&"morning_ground") or wall.normal.dot(dir)>-.25:return 0.
		var landing:=feet+dir*(capsule.radius*2.+.18)
		var top:=_ray(space,landing+Vector3.UP*(maximum+.03),landing+Vector3.UP*(minimum-.01),mask,exclude)
		if top.is_empty() or not top.collider.is_in_group(&"morning_ground") or top.normal.y<cos(body.floor_max_angle):return 0.
		rise=top.position.y-feet.y
		if rise<minimum or rise>maximum:return 0.
		var start:=collision.global_transform
		start.origin+=Vector3.UP*.025-dir*.006
		if not _clear_sweep(space,capsule,start,Vector3.UP*rise,mask,exclude):return 0.
		start.origin+=Vector3.UP*rise
		if not _clear_sweep(space,capsule,start,landing-feet+dir*.006,mask,exclude):return 0.
		corner=true
		corner_top=top.position
		_front_normal=wall.normal
		_front_point=wall.position
		_support_y=corner_top.y
		_capsule_radius=capsule.radius
		_diagonal_landing=true
		return rise

	func _still_supported(body:CharacterBody3D)->bool:
		if not corner:return super._still_supported(body)
		var hit:=_ray(body.get_world_3d().direct_space_state,corner_top+Vector3.UP*.05,
				corner_top-Vector3.UP*.05,body.collision_mask & 1,[body.get_rid()])
		return not hit.is_empty() and hit.normal.y>=cos(body.floor_max_angle)

	func _landing_rise(space:PhysicsDirectSpaceState3D,landing:Vector3,feet_y:float,
			direction:Vector3,radius:float,minimum:float,maximum:float,
			floor_normal_minimum:float,mask:int,exclude:Array[RID])->float:
		var rise:=super._landing_rise(space,landing,feet_y,direction,radius,minimum,maximum,floor_normal_minimum,mask,exclude)
		if rise>.51:
			var hit:=_ray(space,landing+Vector3.UP*(rise+.045),landing+Vector3.UP*(rise-.055),mask,exclude)
			# Taller strides are for terraces, not for walking over the fire.
			if hit.is_empty() or not hit.collider.is_in_group(&"morning_ground"):return 0.
		return rise

var steps:=Approach.new(^"BodyCollision",.5,.075,true)
var descending:=false
var _start_y:=0.
var _elapsed:=0.
var _duration:=0.
var _queued:=0.

func _apply_jump_settings(force:bool=false)->void:
	super._apply_jump_settings(force)
	gravity=2.*JUMP_PEAK/(APEX_SECONDS*APEX_SECONDS)
	jump_height=JUMP_PEAK
	if measured_jump_active:
		jump_runtime_profile.normal_air_speed_m_s=run_speed

func _reset_map_actor_at(at:Vector3,yaw:float=0.)->void:
	steps.reset()
	descending=false
	smooth_step_active=false
	_queued=0.
	super._reset_map_actor_at(at,yaw)

func _resolve_jump_press(pressed:bool,enabled:bool,dt:float)->bool:
	if not enabled:
		_queued=0.
		return false
	if pressed and smooth_step_active:_queued=.29
	if _queued>0.:
		_queued=maxf(0.,_queued-dt)
		if not is_on_floor() or velocity.y>0.:return false
		_queued=0.
		return true
	return pressed

func _support_y()->float:
	var origin:=global_position+Vector3.UP*.076
	var hit:=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
		origin,origin-Vector3.UP*(STEP_LIMIT+.085),collision_mask,[get_rid()]))
	if hit.is_empty() or hit.normal.y<cos(floor_max_angle):return -INF
	return hit.position.y

func _move_actor(dt:float,intent:Vector2,allow_step:bool)->bool:
	var before:=global_position.y
	var tied:=is_on_floor() or smooth_step_active
	var traversing:=allow_step and tied and _jump_stage not in ["JumpTakeoff","JumpAirborne"]
	var up:=steps.lift(self,Vector3(intent.x,0.,intent.y),dt,traversing and not descending)
	if descending and traversing:
		_elapsed+=dt
		var y:=_support_y()
		if y<_start_y-STEP_LIMIT or _elapsed>_duration+.13:
			descending=false
		else:
			var goal:=lerpf(_start_y,y,smoothstep(0.,_duration,_elapsed))
			velocity.y=clampf((goal-before)/dt,-6.4,0.)
	elif not traversing:descending=false
	move_and_slide()
	steps.after_move(self,up)
	# At the end of a descent the easing curve can end exactly on the
	# surface, without move_and_slide registering the contact until next tick.
	if descending and _elapsed>=_duration and not is_on_floor():
		apply_floor_snap()
	if is_on_floor():
		descending=false
		if not steps.active and traversing:velocity.y=0.
		return steps.active
	if steps.active:return true
	if not traversing:return false
	var ground:=_support_y()
	if ground < (_start_y if descending else before)-STEP_LIMIT:
		descending=false
		return false
	if not descending:
		_start_y=before
		_elapsed=0.
		_duration=clampf(.095+.17*maxf(0.,before-ground),.11,.245)
		descending=true
	return true
