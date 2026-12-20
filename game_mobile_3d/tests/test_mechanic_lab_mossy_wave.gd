extends SceneTree
## Local mechanical and audio checks, including cancellation before the first batch.
const LAB := preload("res://scenes/dev/MechanicLab.tscn")
const Sound := preload("res://scripts/mechanic_lab_combat_audio.gd")
const Zombie := preload("res://scripts/mechanic_lab_zombie.gd")
var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

func run() -> void:
	if AudioServer.get_driver_name() != "Dummy":
		quit(2)
		return
	var lab = LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var group = lab.get_node("Zombies")
	var audio: Sound = lab._combat_audio
	var spawn := lab.get_node("HUD/SpawnCrowd") as Button
	var kinds := lab.get_node("HUD/CrowdComposition") as OptionButton
	var counts := lab.get_node("HUD/CrowdSpawnCount") as OptionButton
	counts.select(counts.get_item_index(10))
	kinds.select(kinds.get_item_index(lab.CrowdComposition.ADULTS))
	spawn.button_down.emit()
	check(audio._mossy_task < 0, "Ordinary waves do not request Mossy audio")
	kinds.select(kinds.get_item_index(lab.CrowdComposition.ALL_TYPES))
	spawn.button_down.emit()
	var job := audio._mossy_task
	check(job >= 0 and not audio._groups.has(&"mossy_idle"), "Button queues a private load")
	spawn.pressed.emit()
	check(job == audio._mossy_task, "A second request reuses the same task")
	lab.reset_player()
	for frame in 240:
		await process_frame
		if audio._mossy_task < 0:
			break
	check(group.get_child_count() == 0 and not spawn.disabled, "Reset prevents late spawning")
	check(audio._mossy_task < 0 and audio._mossy_bank.is_empty(), "Cancelled wave releases task")
	var n := 0
	for event in ["idle", "aggro", "step", "attack", "hurt", "death"]:
		var samples: Array = audio._groups.get(StringName("mossy_" + event), [])
		for i in samples.size():
			var path := Sound._research_root().path_join("combat_audio_cache/mossy-b-v1/%s-%d.wav" % [event, i + 1])
			var original := AudioStreamWAV.load_from_file(path)
			check(original != null and samples[i].data == original.data and samples[i].mix_rate == 24000 and not samples[i].stereo,
				"Unchanged PCM " + event + str(i))
			n += 1
	check(n == 25, "All 25 private cues available")
	spawn.pressed.emit()
	check(audio._mossy_task < 0, "Retry uses the loaded bank")
	var previous := 0
	for frame in 360:
		await process_frame
		check(group.get_child_count() - previous <= lab.CROWD_SPAWN_LIMIT_PER_FRAME, "Per-frame spawn limit")
		previous = group.get_child_count()
		if not spawn.disabled:
			break
	check(previous == 10 and lab._mossy_audio_ready, "Retry completes all types")
	var mobile := RenderingServer.get_current_rendering_method() == &"mobile"
	for i in previous:
		var actor: Zombie = group.get_child(i)
		check(actor.is_mossy == (i % 5 == 2) and actor.is_baby == (i % 5 == 4), "Wave order " + str(i))
		actor.show_hit_flash(0.8)
		if mobile:
			check(actor._lab_flash_skin != null and actor._mesh.material_override == actor._lab_flash_skin, "Skin flash " + str(i))
		else:
			check(actor._mesh.material_overlay != null, "Fallback flash " + str(i))
	if mobile:
		check(Zombie._flash_material == null, "No unused fallback overlay compiled")
	lab.free()
	# Releasing the owning scene must join even an unfinished request.
	var other := Sound.new()
	root.add_child(other)
	other.queue_mossy()
	root.remove_child(other)
	check(other._mossy_task < 0 and other._mossy_bank.is_empty(), "Exit joins outstanding worker")
	other.free()
	await create_timer(0.18).timeout
	print("MOSSY_WAVE pcm=", n, " mobile=", mobile, " failures=", failures)
	quit(int(not failures.is_empty()))
