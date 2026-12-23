extends Node3D
const Market := preload("res://scenes/dev/art_direction/market.gd")
const Appearance := preload("res://scripts/mechanic_lab_player_skin.gd")
const Factory := preload("res://scripts/world_map_player_factory.gd")
const SPAWN := Vector3(3.,.04,7.92)
const TITLES := ["1   A  ·  MD2 Enhanced", "2   B  ·  Blocky Realism", "3   C  ·  Stylized Diorama"]
var presentation := preload("res://scripts/world_map_presentation.gd").new()
var shops: Array[Market] = []
var buttons: Array[Button] = []
var player: CharacterBody3D
var jade: Node3D
var selected := 1
var heading := .62
var tilt := .573
var zoom := 18.8
var door := 0.
var inside := false
var cut := false
var overview := 1.
var manual := false
var pivot := Vector3.ZERO
@onready var camera: Camera3D = $View

func _ready() -> void:
	DisplayServer.window_set_title("Art Direction Lab   /   Oak Mart")
	add_child(presentation)
	presentation.begin(self)
	lighting()
	for i in 3:
		var kit := Market.new()
		add_child(kit.build(i))
		shops.append(kit)
	ui()
	player = Factory.create(true)
	player.name = "Jade"
	player.position = SPAWN
	$Actors.add_child(player)
	if not player.get("primary_ready"):
		failure()
		return
	player.set_process_input(false)
	player.set_process_unhandled_input(false)
	presentation.setup()
	for mesh in player.find_children("*","MeshInstance3D",true,false):
		mesh.hide()
	jade = Appearance.new()
	if not jade.setup(player,"Jade"):
		jade.free()
		failure()
		return
	jade.show_skin(true)
	reset()
	select_style(1)
	print("ART_DIRECTION_READY Jade ",jade.meshes.size()," variants ",shops.size())

func failure() -> void:
	push_error("Jade or private player unavailable. Check MD2_RESEARCH_ROOT.")
	var notice := Label.new()
	notice.text = "Thiếu dữ liệu Jade trong MD2 Research"
	$HUD.add_child(notice)
	notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	set_process(false)
	set_process_unhandled_input(false)
	select_style(1)

func reset() -> void:
	player._reset_map_actor_at(SPAWN,.25)
	zoom = 18.8
	heading = .62
	tilt = .573
	camera.size = zoom
	inside = false
	overview = 1.
	pivot = focus(SPAWN)
	manual = false
	door = 0.
	aim()

func lighting() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("99bdca")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cedefc")
	env.ambient_light_energy = .45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.09
	env.tonemap_white = 3.
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 53.
	env.fog_depth_end = 78.
	env.fog_light_color = Color("a4c2c7")
	var sky := WorldEnvironment.new()
	sky.environment = env
	add_child(sky)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42,124,0)
	sun.light_color = Color("ffe5be")
	sun.light_energy = 1.75
	sun.shadow_enabled = true
	camera.far = 95.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 70
	sun.shadow_bias = .07
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	sun.shadow_blur = 1.15
	sun.shadow_normal_bias = .7
	add_child(sun)
	get_viewport().msaa_3d = Viewport.MSAA_2X

func select_style(k: int) -> void:
	selected = k
	for i in shops.size():
		var node := shops[i].world
		node.visible = i == k
		var body: StaticBody3D = node.get_node("Solids")
		body.collision_mask = 0
		body.collision_layer = int(i == k)
		buttons[i].button_pressed = i==k
	if jade and is_instance_valid(jade):
		update_view(1.,true)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_2, KEY_3: select_style(event.keycode-KEY_1)
			KEY_TAB: select_style((selected+1)%3)
			KEY_R: reset()
			KEY_H: $HUD.visible = not $HUD.visible
			KEY_F: manual = not manual
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: zoom=maxf(6.,zoom*.88)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom=minf(23.,zoom/.88)
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		heading -= event.relative.x*.007
		tilt = clampf(tilt+event.relative.y*.005,.29,1.24)

func focus(p: Vector3) -> Vector3:
	var k := smoothstep(9.,18.8,camera.size)*overview
	var toward := Vector3(0,0,1).rotated(Vector3.UP,heading)
	return p + Vector3.UP * (1.08 + k*1.44) - toward * k * (1. if inside else 6.95)

func aim() -> void:
	camera.position = pivot + Vector3(0,sin(tilt),cos(tilt)).rotated(Vector3.UP,heading)*42.
	camera.look_at(pivot)

func _process(dt: float) -> void:
	if player.position.y < -3.: reset()
	camera.size = lerpf(camera.size,zoom,1.-exp(-14.*dt))
	overview = move_toward(overview,0.,dt*.86) if player.position.distance_to(SPAWN)>.86 or absf(heading-.62)>.05 else overview
	pivot = pivot.lerp(focus(presentation.player_position()),1.-exp(-11.*dt))
	aim()
	update_view(dt)

func fade(node: Node3D,hidden: bool,dt: float) -> void:
	var m: ShaderMaterial = node.get_child(0).material_override
	var v: float = m.get_shader_parameter("fade")
	var amount := move_toward(v,0. if hidden else 1.,dt*6.)
	if amount!=v: m.set_shader_parameter("fade",amount)

func update_view(dt: float, switching := false) -> void:
	var shop := shops[selected]
	var p := player.position
	var dir := camera.global_basis.z
	var eye := p + Vector3.UP*1.31
	var zone := AABB(Vector3(-7.,-.1,-4.5),Vector3(14.,shop.height+1.1,9.))
	inside = zone.grow(.12 if inside else -.04).has_point(p)
	cut = inside or manual or zone.intersects_ray(eye,dir)!=null
	if not switching:
		door = move_toward(door,1. if absf(p.x-3.)<1.86 and absf(p.z-4.5)<2.42 else 0.,dt*5.)
	fade(shop.roof,cut,dt)
	for i in 4:
		var normal: Vector3 = [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK][i]
		var blocking := normal.dot(dir)>.02 or normal.dot(p)>(6.53 if i<2 else 4.02)
		fade(shop.walls[i],cut and blocking,dt)
	for i in 2:
		shop.doors[i].position.x = (2*i-1)*door*1.13
		fade(shop.doors[i],cut and (dir.z>0. or p.z>4.),dt)
	for item in shop.trees:
		var h: float = item[2]
		var base: Vector3 = item[1]
		var canopy := AABB(base+Vector3(-2.3,h*.29,-2.3),Vector3(4.6,h*.74,4.6))
		var trunk := AABB(base-Vector3(.43,0,.43),Vector3(.86,h,.86))
		fade(item[0],canopy.intersects_ray(eye,dir)!=null or trunk.intersects_ray(eye,dir)!=null,dt)

func plate(color: String,padding: int) -> StyleBoxFlat:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(color)
	bg.set_corner_radius_all(7)
	bg.content_margin_left = padding
	bg.content_margin_right = padding
	bg.content_margin_top = 9
	bg.content_margin_bottom = 9
	return bg

func ui() -> void:
	var panel := PanelContainer.new()
	$HUD.add_child(panel)
	panel.add_theme_stylebox_override("panel",plate("132322ed",10))
	var row := HBoxContainer.new()
	panel.add_child(row)
	var title := Label.new()
	title.text = "   OAK MART    /    JADE     "
	title.add_theme_color_override("font_color",Color("ffcf83"))
	title.add_theme_font_size_override("font_size",14)
	row.add_child(title)
	for i in 3:
		var b := Button.new()
		b.text = TITLES[i]
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size",15)
		for state in ["normal","hover","pressed","hover_pressed"]:
			var active: bool = "pressed" in state
			b.add_theme_stylebox_override(state,plate("ffcf83" if active else ("3b514b" if state=="hover" else "203431"),17))
			b.add_theme_color_override("font_"+state+"_color",Color("242521" if active else "f5f6eb"))
		row.add_child(b)
		b.pressed.connect(select_style.bind(i))
		buttons.append(b)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	panel.position.y = 16
	var help := Label.new()
	help.text = "WASD   Di chuyển     ·     Shift   Đi chậm     ·     Cuộn   Zoom     ·     Chuột phải   Xoay     ·     F   Xem trong nhà     ·     R   Đặt lại     ·     H   Ẩn"
	help.add_theme_font_size_override("font_size",14)
	help.add_theme_stylebox_override("normal",plate("132322dc",17))
	$HUD.add_child(help)
	help.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	help.position.y -= 16

