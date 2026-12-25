extends SceneTree
## Run with --headless --fixed-fps 60 --script res://tests/test_pine_combat.gd
## Requires the same private sources as MechanicLab.
var app
var failures := 0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool, message:String)->void:
	if not ok:
		push_error(message)
		failures+=1

func key(code:Key, shift:=false)->void:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.shift_pressed=shift
	event.pressed=true
	root.push_input(event,true)
	event.pressed=false
	root.push_input(event,true)

func mouse(button:MouseButton, down:bool)->void:
	var event:=InputEventMouseButton.new()
	event.position=root.get_visible_rect().size*.5
	event.button_index=button
	event.pressed=down
	root.push_input(event,true)

func ticks(n:int)->void:
	for i in n:await physics_frame

func run()->void:
	app=load("res://scenes/dev/map_and_gameplay/MapAndGameplay.tscn").instantiate()
	root.add_child(app)
	current_scene=app
	await ticks(15)
	var actor=app.player
	var mobs=app.get_node("Zombies")
	if not app.loaded or actor.rifle==null:
		push_error("Missing forest combat resources")
		quit(1)
		return
	var gun=actor.rifle
	check(gun._selected=="Copper" and gun.ammo==30 and app._combat_audio.enabled,"Copper and audio")
	check(mobs.living()==0,"Quiet spawn")
	Input.action_press("move_right")
	await ticks(12)
	Input.action_release("move_right")
	await ticks(55)
	check(mobs.living()==8,"First encounter")
	var baby:=0
	var mossy:=0
	for z in mobs.get_children():
		if z.is_baby:baby+=1
		if z.is_mossy:mossy+=1
	check(baby==1 and mossy==1,"Mixed wave")
	key(KEY_TAB)
	await ticks(6)
	check(paused and app.plan.visible,"Pause during fight")
	key(KEY_TAB)
	mouse(MOUSE_BUTTON_LEFT,true)
	var ragdoll:=false
	var fx:=false
	for i in 95:
		await physics_frame
		for z in mobs.get_children():
			if z.health<=0 and z.ragdoll!=null:ragdoll=true
		if gun.fx._pulse.multimesh.visible_instance_count>0:fx=true
	mouse(MOUSE_BUTTON_LEFT,false)
	print("Combat shots ",gun.shots," remaining ",mobs.living()," ragdoll ",ragdoll," muzzle ",fx)
	check(mobs.living()<8 and gun.shots>0 and ragdoll and fx,"Auto fire and feedback")
	key(KEY_R)
	await ticks(6)
	check(gun.reload_time>=0.0,"Reload")
	key(KEY_R,true)
	await ticks(8)
	check(mobs.living()==0 and gun.ammo==30 and app.player_health==100.,"Restart")
	for i in 5:
		key(KEY_1+i)
		await ticks(5)
		check(gun._selected==app.FIELD_SET[app.Weapon.FLINT+i],"Select gun %d"%i)
		var ammo:int=gun.ammo
		mouse(MOUSE_BUTTON_LEFT,true)
		await ticks(6)
		mouse(MOUSE_BUTTON_LEFT,false)
		check(gun.ammo<ammo,"Shoot gun %d"%i)
		await ticks(12)
	key(KEY_R,true)
	await ticks(8)
	actor._reset_map_actor_at(Vector3(0,.12,62.5))
	await ticks(10)
	key(KEY_Z)
	await ticks(65)
	check(mobs.living()==8,"Spawn outside original 49m boundary")
	for z in mobs.get_children():
		var p:=Vector2(z.position.x,z.position.z)
		check(p.y>49. and app.land.outside(p)==0.,"Open ground near ridge")
	key(KEY_R,true)
	await ticks(5)
	app._set_combat_audio(false)
	app.queue_free()
	await ticks(8)
	print("Pine combat failures ",failures)
	quit(1 if failures else 0)
