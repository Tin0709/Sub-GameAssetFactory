extends SceneTree
## Godot --headless --audio-driver Dummy --script res://tests/test_landscape_light.gd
const Rig = preload("res://scripts/landscape_light/light_rig.gd")
const Profile = preload("res://assets/graphics/biomes/sycamore_day.tres")
var failures := 0
var deliveries := 0

func check(valid: bool, note: String) -> void:
	if not valid:
		push_error(note)
		failures += 1

func receive(sample: Dictionary):
	deliveries += 1 if not sample.is_empty() else 100

func _initialize():
	run.call_deferred()

func run():
	var rig := Rig.new(Profile)
	var old = Profile.duplicate()
	old.schema_version = -1
	check(Rig.new(old).profile.schema_version == 1, "unsupported resource version")
	check(Profile.sample(0.) == Profile.sample(1440.), "midnight")
	check(Profile.sample(NAN) == Profile.sample(720.), "invalid clock")
	check(Profile.sample(0.).lamp > Profile.sample(720.).lamp, "lantern handoff")
	check(Profile.sample(720.,1.).air < Profile.sample(720.).air, "room haze")
	var previous: Dictionary = Profile.sample(-1.)
	for m in 1441:
		var tick: Dictionary = Profile.sample(m)
		for key in ["lamp","ambient_energy","energy","exposure"]:
			check(is_finite(tick[key]) and absf(previous[key]-tick[key])<.06, "clock step %d %s"%[m,key])
		previous = tick
	rig.bind(null)
	rig.light(0.,Vector3.ZERO)
	rig.release()
	for offset in [Vector3.ZERO,Vector3(-942,38,271)]:
		var host := Node3D.new()
		root.add_child(host)
		var cam := Camera3D.new()
		var sun := DirectionalLight3D.new()
		var lamp := OmniLight3D.new()
		host.add_child(cam)
		host.add_child(sun)
		host.add_child(lamp)
		var original := Environment.new()
		cam.environment = original
		sun.directional_shadow_max_distance = 29.
		lamp.light_energy = .22
		lamp.hide()
		var backup := [sun.basis, sun.shadow_blur, sun.shadow_enabled, lamp.light_color, lamp.light_energy]
		cam.basis = Basis(Vector3.UP,.63)*Basis(Vector3.RIGHT,-PI/4.)
		cam.position = offset + cam.basis.z*36.07
		cam.set_perspective(26.231283,.1,180.)
		rig.bind(cam,sun,lamp)
		rig.listen(receive)
		rig.light(720.,offset)
		check(cam.environment != original and not lamp.visible, "instance ownership")
		var reach := sun.directional_shadow_max_distance
		check(reach * sun.directional_shadow_fade_start >= 47., "far receiver coverage")
		for i in 10:rig.frame(offset)
		check(reach == sun.directional_shadow_max_distance, "camera stability")
		cam.set_orthogonal(14.5,-8.,72.)
		cam.position = offset + cam.basis.z*25.
		rig.light(1260.,offset)
		check(lamp.visible and lamp.light_energy>0.,"night")
		check(sun.directional_shadow_max_distance < reach,"orthographic fit")
		rig.release()
		check(not lamp.visible and original==cam.environment and sun.directional_shadow_max_distance == 29., "release")
		check(backup==[sun.basis, sun.shadow_blur, sun.shadow_enabled, lamp.light_color, lamp.light_energy],"sun or guide leaked")
		rig.bind(cam,sun,null,true)
		rig.light(720., offset)
		check(cam.environment == original, "host compositor")
		host.remove_child(cam)
		check(sun.directional_shadow_max_distance==29., "camera exit")
		host.add_child(cam)
		rig.bind(cam)
		rig.light(900.,offset,1.)
		host.queue_free()
		await process_frame
		await process_frame
		rig.release()
	check(deliveries==204, "receiver lifecycle")
	print("Landscape light, 1441 clock samples and two origins. Failures ", failures)
	quit(int(failures>0))
