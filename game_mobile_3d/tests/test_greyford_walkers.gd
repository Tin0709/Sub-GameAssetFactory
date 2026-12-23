extends SceneTree
var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool, message:String) -> void:
	if not ok:
		push_error(message)
		failed = true

func run() -> void:
	var lab = load("res://scenes/dev/greyford_v2/GreyfordV2.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	for i in 12: await physics_frame
	check(lab.walkers.size()==3,"Missing Quick Mart residents")
	var space:PhysicsDirectSpaceState3D = lab.player.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = CapsuleShape3D.new()
	query.shape.radius = .34
	query.shape.height = 1.64
	query.exclude = [lab.player.get_rid()]
	for w in lab.walkers:
		var last := [Vector3.INF,Vector3.INF]
		var slip := 0.
		var low := INF
		var high := -INF
		var blocked := 0
		var min_height := INF
		var min_gap := INF
		var min_reach := INF
		var min_elbow := INF
		var sway := [Vector2(INF,-INF),Vector2(INF,-INF)]
		var heave := [Vector2(INF,-INF),Vector2(INF,-INF)]
		for i in 1200:
			w.advance(1./60.)
			var left:Node3D = w.legs[0][2]
			var right:Node3D = w.legs[1][2]
			min_gap = minf(min_gap,left.global_position.distance_to(right.global_position))
			low = minf(low,w.hips.position.y)
			high = maxf(high,w.hips.position.y)
			for j in 2:
				var shoulder:Node3D = w.arms[j][0]
				var elbow:Node3D = w.arms[j][1]
				var hand:Node3D = w.arms[j][2]
				var wrist:Vector3 = w.to_local(hand.global_position)
				var reach:Vector3 = wrist-w.to_local(shoulder.global_position)
				var upper := elbow.global_position-shoulder.global_position
				var lower := hand.global_position-elbow.global_position
				min_elbow = minf(min_elbow,PI-upper.angle_to(lower))
				min_reach = minf(min_reach,reach.z)
				sway[j] = Vector2(minf(sway[j].x,wrist.x),maxf(sway[j].y,wrist.x))
				heave[j] = Vector2(minf(heave[j].x,wrist.y),maxf(heave[j].y,wrist.y))
				var boot:Node3D = w.legs[j][2]
				var sole := boot.to_global(Vector3(0,-.131,.05))
				min_height = minf(min_height,sole.y)
				if fposmod(w.phase+j*.5,1.) <= .5:
					if last[j].is_finite(): slip = maxf(slip,sole.distance_to(last[j]))
					last[j] = sole
				else: last[j] = Vector3.INF
			if i%6==0:
				query.transform = Transform3D(Basis.IDENTITY,w.global_position+Vector3.UP*.92)
				if not space.intersect_shape(query,1).is_empty(): blocked+=1
		print(w.name," slip ",slip," low ",min_height," feet ",min_gap," bounce ",high-low," blocked ",blocked)
		check(slip<.002 and min_height>-.002 and min_gap>.21 and high-low>.06,"Foot placement or spring")
		check(blocked==0,"Blocked route")
		print("Arms ", min_reach," elbow ",rad_to_deg(min_elbow)," sway ",sway," heave ",heave)
		check(min_reach>.35 and min_elbow>deg_to_rad(157.),"Both arms must stay extended")
		for j in 2:
			check(sway[j].y-sway[j].x>.08 and heave[j].y-heave[j].x>.09,"Stiff wrist")
	var e := InputEventKey.new()
	e.keycode = KEY_Z
	e.pressed = true
	lab._unhandled_input(e)
	for i in 3: await process_frame
	check(not lab.walkers[0].visible,"Z did not hide the walkers")
	lab._unhandled_input(e)
	for i in 3: await process_frame
	check(lab.walkers[0].visible,"Z did not show the walkers")
	print("GREYFORD_WALKERS ", "FAIL" if failed else "PASS")
	quit(int(failed))
