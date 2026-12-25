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
	var hud=app.get_node("HUD")
	check(hud.visible and hud.get_node("PlayerSkin").get_selected_id()==app.PlayerSkin.JADE,"Forest toolbar skin")
	var skins:OptionButton=hud.get_node("PlayerSkin")
	for id in [app.PlayerSkin.MD2,app.PlayerSkin.JADE]:
		skins.select(skins.get_item_index(id))
		skins.item_selected.emit(skins.selected)
		check(app._selected_skin==id,"Toolbar skin switch")
	var bag:Button=hud.get_node("PinkDuffel")
	bag.button_pressed=true
	check(bag.button_pressed and hud._bag!=null,"Wear duffel")
	bag.button_pressed=false
	var picker:OptionButton=hud.get_node("Weapon")
	check(picker.selected==app.Weapon.COPPER,"Default toolbar weapon")
	picker.item_selected.emit(app.Weapon.SABRE)
	await ticks(3)
	check(app._equipped_weapon==app.Weapon.SABRE and picker.selected==app.Weapon.SABRE,"Toolbar switch")
	key(KEY_X)
	await ticks(5)
	check(app._equipped_weapon==app.Weapon.COPPER and picker.selected==app.Weapon.COPPER,"Sync hotkey")
	hud.get_node("Settings").button_pressed=true
	check(hud.get_node("MD2GrassToggle").visible and not app.toolbar.visible,"Forest settings drawer")
	hud.get_node("Settings").button_pressed=false
	check(app.toolbar.visible and app.clock.visible,"Restore quick controls")
	for button in ["SpawnZombie","SpawnBabyZombie","SpawnMossy"]:
		hud.get_node(button).pressed.emit()
		await ticks(3)
	check(mobs.living()==3 and mobs.get_child(1).is_baby and mobs.get_child(2).is_mossy,"Three individual spawn buttons")
	var count:OptionButton=hud.get_node("CrowdSpawnCount")
	count.select(count.get_item_index(5))
	count.item_selected.emit(count.selected)
	hud.get_node("SpawnCrowd").pressed.emit()
	await ticks(25)
	check(mobs.living()==8 and not count.disabled and not hud.get_node("CrowdComposition").disabled,"Spawn group and unlock settings")
	key(KEY_R,true)
	await ticks(8)
	check(mobs.living()==0,"Manual spawn reset")
	Input.action_press("move_right")
	await ticks(12)
	Input.action_release("move_right")
	await ticks(55)
	check(mobs.living()==0 and app.pending==0 and app.wave==0,"Movement must not start a wave")
	app.wave_button.pressed.emit()
	await ticks(65)
	check(mobs.living()==8 and app.wave==1,"First encounter from HUD button")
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
		check(mobs.living()==0 and app.pending==0,"No automatic wave from gun %d"%i)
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
	key(KEY_F)
	check(paused and app.armory.visible and app.armory.items.size()==app.get_node("HUD/Weapon").item_count,"Full armory")
	key(KEY_ESCAPE)
	check(not paused and not app.armory.visible,"Close armory")
	for slot in range(app.Weapon.FLINT):
		key(KEY_F)
		app.armory.items[slot].pressed.emit()
		await ticks(5)
		check(not paused and app._equipped_weapon==slot and actor.rifle==null,"Select slot %d"%slot)
		var serial:int=actor.combo.serial
		mouse(MOUSE_BUTTON_LEFT,true)
		await ticks(13)
		mouse(MOUSE_BUTTON_LEFT,false)
		await ticks(35)
		if slot==app.Weapon.BOW:
			check(app._bow.ammo<15,"Loose arrow")
		elif slot==app.Weapon.CROSS_POLLINATOR:
			check(app._crossbow.ammo<25,"Fire crossbow")
		else:
			check(actor.combo.serial>serial,"Strike slot %d"%slot)
		check(mobs.living()==0 and app.pending==0,"No automatic wave from slot %d"%slot)
		key(KEY_R,true)
		await ticks(6)
	key(KEY_6)
	await ticks(5)
	mouse(MOUSE_BUTTON_LEFT,true)
	await ticks(6)
	mouse(MOUSE_BUTTON_LEFT,false)
	key(KEY_2)
	check(app._equipped_weapon==app.Weapon.SABRE and app.weapon_pending==app.Weapon.COPPER,"Wait for strike")
	await ticks(65)
	check(app._equipped_weapon==app.Weapon.COPPER,"Finish queued swap")
	key(KEY_X)
	check(app._equipped_weapon==app.Weapon.SABRE,"Swap back")
	key(KEY_R,true)
	await ticks(5)
	actor._reset_map_actor_at(Vector3(0.,app.land.RIM_HEIGHT+.003,64.7),0.)
	await ticks(10)
	var contact:Dictionary=app._floor_contact_at(actor.position,true)
	check(contact.has("receiver") and contact.receiver.has_node("Mesh") and actor.position.y>.3,"Ridge impact receiver")
	var start:float=actor.position.y
	Input.action_press("jump")
	await ticks(6)
	Input.action_release("jump")
	mouse(MOUSE_BUTTON_LEFT,true)
	await ticks(8)
	mouse(MOUSE_BUTTON_LEFT,false)
	check(actor.position.y>start,"Air strike on ridge")
	await ticks(65)
	check(actor.has_ground_support(),"Land on ridge")
	app._set_combat_audio(false)
	for slot in app.armory.items:
		key(KEY_R,true)
		await ticks(6)
		app._choose_weapon(slot)
		await ticks(4)
		check(app._equipped_weapon==slot,"Jump loadout %d"%slot)
		Input.action_press("move_right")
		await ticks(10)
		var origin:Vector3=actor.position
		var firing:bool=slot==app.Weapon.COPPER
		var landed:=0
		Input.action_press("jump")
		for i in 40:
			await physics_frame
			if i==3:Input.action_release("jump")
			if i==6 and firing:mouse(MOUSE_BUTTON_LEFT,true)
			if i==20 and firing:mouse(MOUSE_BUTTON_LEFT,false)
			if i==13:check(absf(actor.position.y-origin.y-2.428)<.02,"Running apex %d"%slot)
			if landed==0 and actor._grounded:landed=i+1
		Input.action_release("move_right")
		check(landed==32 and actor.active_clip=="Run","Run after impact %d"%slot)
		# MechanicLab accelerates from 7 m/s on the ground to 8 m/s in flight.
		check(absf(actor.position.distance_to(origin)-5.2)<.03,"Keep MechanicLab air pace %d"%slot)
		if firing:check(actor.rifle.shots>0,"Shoot while jumping")
		check(mobs.living()==0 and app.pending==0,"Quiet running jump %d"%slot)
	key(KEY_R,true)
	await ticks(12)
	app.queue_free()
	await ticks(8)
	print("Pine combat failures ",failures)
	quit(1 if failures else 0)
