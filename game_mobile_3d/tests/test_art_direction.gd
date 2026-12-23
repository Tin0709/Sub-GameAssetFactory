extends SceneTree
## Local MD2 Research required. Exercise live physics and the shortcut keys.
var lab
var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, reason: String) -> void:
	if not value:
		failed = true
		push_error(reason)

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func press(code: Key) -> void:
	for down in [true,false]:
		var ev := InputEventKey.new()
		ev.pressed = down
		ev.keycode = code
		ev.physical_keycode = code
		root.push_input(ev,true)
		await process_frame

func run() -> void:
	lab = load("res://scenes/dev/art_direction/ArtDirectionLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await ticks(30)
	if not lab.player.get("primary_ready") or not lab.jade or not lab.jade.visible:
		push_error("No Jade")
		quit(1)
		return
	var player = lab.player
	check(lab.selected==1 and lab.shops.size()==3,"Wrong default")
	await press(KEY_H)
	check(not lab.get_node("HUD").visible,"Hide controls")
	await press(KEY_H)
	await press(KEY_F)
	await ticks(16)
	check(lab.cut,"Roof inspection")
	await press(KEY_F)
	await ticks(16)
	check(not lab.cut,"Roof restoration")
	await press(KEY_TAB)
	check(lab.selected==2,"Tab navigation")
	for i in 3:
		await press(KEY_R)
		await ticks(14)
		var pos: Vector3 = player.position
		var before: float = lab.camera.size
		await press(KEY_1+i)
		check(lab.selected==i and player.position.distance_to(pos)<.01 and lab.camera.size==before,"Variant teleport")
		var v = lab.shops[i]
		for kit in lab.shops:
			check(kit.world.visible==(kit==v) and kit.world.get_node("Solids").collision_layer==int(kit==v),"Duplicate map")
		player.scripted_input = true
		player.requested_run = true
		player.requested_direction = Vector2.UP
		await ticks(70)
		player.requested_direction = Vector2.ZERO
		await ticks(20)
		print("Interior ",i," ",player.position)
		check(lab.inside and lab.cut and absf(player.position.y-.42)<.05 and player.position.z<1.,"Entrance blocked")
		check(v.roof.get_child(0).material_override.get_shader_parameter("fade")==0.,"Roof still visible")
		player.requested_direction = Vector2.DOWN
		await ticks(64)
		player.requested_direction = Vector2.ZERO
		await ticks(26)
		check(player.position.z>7. and not lab.cut and lab.door==0. and player.is_on_floor(),"Could not exit")
		player._reset_map_actor_at(Vector3(2.,.04,-6.3))
		await ticks(24)
		check(lab.cut and not lab.inside,"Back wall blocking Jade")
		player.requested_direction=Vector2.DOWN
		await ticks(28)
		player.requested_direction=Vector2.ZERO
		check(player.position.z < -4.5,"Walked through back wall")
		player._reset_map_actor_at(Vector3(-10.12,.04,-3.9))
		await ticks(20)
		check(v.trees[0][0].get_child(0).material_override.get_shader_parameter("fade")==0.,"Pine not hidden")
		await press(KEY_R)
		await ticks(20)
		check(v.trees[0][0].get_child(0).material_override.get_shader_parameter("fade")==1.,"Pine not restored")
	print("ART_DIRECTION ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
