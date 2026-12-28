extends SceneTree
## Tap once near the end of a real launcher reload, before control returns.
var failures := []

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
	var slot = lab.Weapon.ROCKET_JUMPER
	menu.select(slot)
	menu.item_selected.emit(slot)
	var r = lab._rifle
	for mode in ["early","tap","double","focus","swap","reset","held"]:
		r.reset(true)
		p.requested_run = mode == "double"
		p.requested_direction = Vector2.RIGHT if p.requested_run else Vector2.ZERO
		p._q = true
		p._c = true
		for i in 12: await physics_frame
		p.attack(true)
		await physics_frame
		if mode != "held": p.attack(false)
		var threshold := 0.15 if mode == "early" else 0.11
		var tapped := false
		var ready := -1
		var fired := -1
		var seated_tip := Vector3.ZERO
		for tick in 165:
			if not tapped and r.reload_time >= 0 and r.ammo == 1 and r._reload_duration - r.reload_time <= threshold:
				tapped = true
				if mode != "held":
					p.attack(true)
					p.attack(false)
				if mode == "double":
					p.attack(true)
					p.attack(false)
				if mode == "focus": r.release_inputs()
				if mode == "reset": r.reset(true)
				if mode == "swap":
					for index in [lab.Weapon.SABRE,slot]:
						menu.select(index)
						menu.item_selected.emit(index)
			await physics_frame
			if tapped and ready < 0 and r.reload_time < 0:
				ready = tick
				if mode in ["tap", "double"]:
					seated_tip = p.visual.to_local(r.mount.to_global(r.profile.tip))
			if r.shots >= 2 and fired < 0:
				fired = tick
				# Measure in player space so a moving shooter can turn freely.
				var tip: Vector3 = p.visual.to_local(r.mount.to_global(r.profile.tip))
				var pitch := absf(asin(r.mount.global_basis.y.normalized().y))
				if seated_tip.distance_to(tip) > 0.025 or pitch > deg_to_rad(8.0):
					failures.append([mode, "launcher not seated", seated_tip.distance_to(tip), rad_to_deg(pitch)])
		p.attack(false)
		var queued: bool = mode in ["tap","double"]
		var expected := 2 if queued else (0 if mode == "reset" else 1)
		if not tapped or ready < 0 or r.shots != expected or (queued and fired != ready + 1):
			failures.append([mode,tapped,ready,fired,r.shots])
		print("BUFFER ",[mode,ready,fired,r.shots])
	lab.free()
	print("ROCKET_BUFFER ",failures)
	quit(int(not failures.is_empty()))
