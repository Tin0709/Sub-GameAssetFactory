extends SceneTree
## A thin post cuts the shoulder bore but clears the player centre and reticle.

func _initialize():
	run.call_deferred()

func run():
	var lab = load("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var p = lab.player
	p.scripted_input = true
	for i in 15: await physics_frame
	var menu = lab.get_node("HUD/Weapon")
	menu.select(lab.Weapon.ROCKET_JUMPER)
	menu.item_selected.emit(menu.selected)
	var r = lab._rifle
	var wall := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.18, 1.15, 0.16)
	var hit := CollisionShape3D.new()
	hit.shape = box
	wall.add_child(hit)
	lab.add_child(wall)
	var failed := []
	for travel in [Vector2.ZERO, Vector2.RIGHT, Vector2.LEFT]:
		for blocked in [true,false]:
			wall.position = Vector3(20,2,20)
			lab.reset_player()
			p.scripted_input = true
			p.visual.rotation.y = 0.
			p.hybrid_motion.facing.reset(0.)
			p._q = true
			p._c = true
			p.requested_run = travel != Vector2.ZERO
			p.requested_direction = travel
			for i in 40: await physics_frame
			var ahead: Vector3 = r.mount.global_basis.y.normalized()
			var side: Vector3 = ahead.cross(Vector3.UP).normalized()
			# Allow one tick for the physics server to register the blocker, then fire on the next.
			wall.global_position = r.mount.global_position + ahead * 0.06 + p.get_real_velocity() * (2.0 / Engine.physics_ticks_per_second)
			if not blocked: wall.global_position += side * 0.50
			await physics_frame
			p.attack(true)
			await physics_frame
			p.attack(false)
			var rocket = r.rocket
			var tip: Vector3 = rocket.start
			var base: Vector3 = p.global_position + Vector3.UP * 1.25
			var space = lab.get_world_3d().direct_space_state
			var direct = space.intersect_ray(PhysicsRayQueryParameters3D.create(base,tip,1))
			var bore = space.intersect_ray(PhysicsRayQueryParameters3D.create(tip-r.mount.global_basis.y*1.10,tip,1))
			print("CORNER ",[travel,blocked,base,tip,wall.global_position,direct.has("position"),bore.has("position"),rocket.detonated,rocket.cursor])
			if r.shots != 1 or not direct.is_empty() or bore.has("position") != blocked or rocket.detonated != blocked:
				failed.append([travel,blocked])
			if blocked and not bore.is_empty() and (rocket.cursor.distance_to(bore.position)>0.015 or rocket._flashing or not rocket.wall_mode):
				failed.append("impact")
			for i in 4: await physics_frame
			if blocked and rocket.stream.visible_instance_count != 0: failed.append("trail")
			if not blocked and (rocket.detonated or rocket.cursor.distance_to(tip)<0.9): failed.append("flight")
	lab.free()
	print("ROCKET_CORNER ",failed)
	quit(int(not failed.is_empty()))
