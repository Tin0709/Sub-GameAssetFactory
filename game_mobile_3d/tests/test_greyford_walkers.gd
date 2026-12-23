extends SceneTree
## Run with --headless --fixed-fps 60 --script res://tests/test_greyford_walkers.gd
var failed := false
var lab
var pack
var moves := {}
var hits := {}
var hit_feedback := false
var tumble := 0.
var landed := false
var saw_player_flash := false
var heard := {}
var attack_extent := 0.
var walk_range := Vector2(10.,-10.)

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true

func key(code: Key, down: bool=true) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)

func frames(n: int) -> void:
	for i in n:
		await physics_frame
		saw_player_flash = saw_player_flash or not pack.red_meshes.is_empty()
		for name in pack.audio._voice_groups:
			if name != &"": heard[name] = true
		for voice in pack.audio._corpse_impact_voices:
			if voice.stream: heard[&"body_fall"] = true
		for mob in pack.get_children():
			var skin = mob.skin
			moves[skin.mode] = true
			hit_feedback = hit_feedback or mob.prior_flash>0.
			if skin.mode=="walk" and skin.move>.99:
				walk_range.x = minf(walk_range.x,skin.hips.position.y)
				walk_range.y = maxf(walk_range.y,skin.hips.position.y)
				for arm in skin.arms:
					check(arm[2].global_position.y < arm[0].global_position.y-.19,"Stiff forward reach during walk")
			if skin.mode=="attack":
				var palm: Vector3 = skin.arms[skin.lead][2].global_position
				attack_extent = maxf(attack_extent,mob.to_local(palm).z)
			if skin.mode=="ragdoll":
				check(skin.chest.global_transform.is_finite(),"Invalid corpse transform")
				var travel: Vector3 = skin.chest.global_position-mob.global_position
				if mob.ragdoll.running:
					tumble = maxf(tumble,travel.slide(Vector3.UP).length())
				if mob._corpse_parked:
					landed = landed or absf(travel.y)<.45

func run() -> void:
	lab = load("res://scenes/dev/greyford_v2/GreyfordV2.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	pack = lab.encounter
	if pack.get_child_count()!=3:
		push_error("Missing local combat library or residents")
		quit(1)
		return
	var p = lab.player
	p.scripted_input = true
	pack.sabre_contact.connect(func(_point,_direction,clip,_index,_serial,_lethal): hits[clip] = true)
	await frames(235)
	check(not pack.hunting and pack.hp==100,"Passive exploration")
	check(walk_range.y-walk_range.x>.067,"Walk bounce")
	key(KEY_Z)
	await frames(3)
	check(pack.get_child_count()==0,"Disabled actors still present")
	key(KEY_Z)
	key(KEY_B)
	await frames(181)
	check(pack.hp<100 and saw_player_flash,"Missing enemy contact or player feedback")
	check(attack_extent>.85,"Attack fails to reach forward")
	key(KEY_E)
	await frames(175)
	key(KEY_E,false)
	await frames(108)
	check(pack.kills==3 and hit_feedback,"Ground combo and impact flash")
	check(tumble>1. and landed,"No physical launch or landing")
	check(pack.movement and pack.movement.rejected_count==0 and pack.movement.loaded_count>0,"Surface bank")
	check(p.reference_audio.played_count>=3,"Missing Sabre swing")
	for group in [&"hit",&"hurt",&"death",&"zombie_step_stone",&"zombie_hit",&"zombie_windup",&"body_fall"]:
		check(heard.has(group),"Missing audio cue "+group)
	for clip in ["Attack1","Attack2","NativeFinisher"]:
		check(hits.has(clip),"Missing "+clip)
	for mode in ["idle","walk","run","attack","stagger","ragdoll"]:
		check(moves.has(mode),"Missing motion "+mode)
	await frames(250)
	check(pack.get_child_count()==0,"Retired corpses")
	key(KEY_R)
	await frames(113)
	p.requested_jump=true
	await frames(1)
	p.requested_jump=false
	await frames(7)
	key(KEY_E)
	await frames(5)
	key(KEY_E,false)
	await frames(79)
	check(hits.has("AirAttack"),"Landing strike")
	lab.travel(0)
	await frames(6)
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = Vector3(.25,3.,14.)
	wall.add_child(collider)
	wall.position = Vector3(15.4,1.5,6.)
	lab.add_child(wall)
	await frames(53)
	var clerk = pack.get_child(0)
	check(not clerk._target_visible and not clerk._target_aggressive and clerk.screened,"Sight through wall")
	wall.queue_free()
	await frames(42)
	check(clerk._target_aggressive and not clerk.screened,"Failure to reacquire")
	await frames(680)
	check(pack.hp==0 and p.is_dead,"Death state")
	key(KEY_R)
	await frames(6)
	check(not p.is_dead and pack.hp==100 and pack.get_child_count()==3,"Respawn")
	print("GREYFORD WALKERS ", "FAIL" if failed else "PASS"," ",moves," ",hits," reach=",attack_extent," throw=",tumble," bounce=",walk_range," audio=",heard.keys())
	quit(int(failed))
