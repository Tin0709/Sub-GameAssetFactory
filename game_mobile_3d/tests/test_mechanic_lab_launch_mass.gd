extends SceneTree

const LAB := preload("res://scenes/dev/MechanicLab.tscn")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	lab.player.set_physics_process(false)
	var group := lab.get_node("Zombies")
	group._load_baby_assets()
	var failures: Array[String] = []
	for baby in [false, true]:
		var baseline := Vector3.ZERO
		for multiplier in [1.0, 0.5, 2.0, 1.0]:
			group._spawn_serial = 0
			var origin: Vector3 = lab.player.global_position
			group._spawn_at(origin + Vector3(6, 0.02, 0), origin, lab.player, lab.get_node("CombatEffects"), true, baby)
			var actor = group.get_child(0)
			await physics_frame
			await physics_frame
			var masses: Array[float] = []
			var original_mass := 0.0
			for bone: PhysicalBone3D in actor.ragdoll.bodies.values():
				masses.append(bone.mass)
				original_mass += bone.mass
			if actor._death_reference_mass != original_mass:
				failures.append("Packed rig has no exact launch mass, baby=%s" % baby)
			group.ragdoll_mass_multiplier = multiplier
			actor.take_hit(actor.health, Vector3.RIGHT)
			await physics_frame
			await physics_frame
			var impulse: Vector3 = actor.ragdoll.total_applied_impulse
			var label := "baby=%s mass=%s" % [baby, multiplier]
			if baseline == Vector3.ZERO:
				baseline = impulse
			if not actor.ragdoll.running or impulse == Vector3.ZERO or impulse != baseline:
				failures.append(label + " impulse")
			var i := 0
			for bone: PhysicalBone3D in actor.ragdoll.bodies.values():
				if not is_equal_approx(bone.mass, masses[i] * multiplier):
					failures.append(label + " " + bone.name)
				i += 1
			print(label, " impulse=", impulse)
			actor.free()
	lab.free()
	print("LAB_LAUNCH_MASS failures=", failures)
	quit(int(not failures.is_empty()))
