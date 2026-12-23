extends "res://scenes/dev/art_direction/lab.gd"

const District = preload("res://scenes/dev/greyford/district.gd")
const Mist = preload("res://scenes/dev/greyford/mist.gdshader")
const LAMPS := [Vector3(-8.95,5.6,5.86),Vector3(9,5.5,10.64),Vector3(3,2.83,5.25),
	Vector3(15.22,3.42,4.88),Vector3(-25.,2.55,-12.21),Vector3(-3.5,4.68,5.35)]
const STARTS := [Vector3(3,.09,8.9),Vector3(15.3,.08,7.),Vector3(-24.95,.1,-10.),Vector3(3,.58,1.7)]
var district := District.new()
var mist := ShaderMaterial.new()
var place: Label
var fog_mode := 0
var elapsed := 0.
var garage_light: OmniLight3D

func _ready() -> void:
	DisplayServer.window_set_title("Greyford Lab   /   Main Street")
	add_child(presentation)
	presentation.begin(self)
	lighting()
	add_child(district.build(1))
	shops.append(district)
	selected=0
	ui()
	player=Factory.create(true)
	player.name="Jade"
	player.position=STARTS[0]
	$Actors.add_child(player)
	player.set_process_input(false)
	player.set_process_unhandled_input(false)
	if not player.get("primary_ready"):
		failure()
		return
	presentation.setup()
	for mesh in player.find_children("*","MeshInstance3D",true,false):
		mesh.hide()
	jade=Appearance.new()
	if not jade.setup(player,"Jade"):
		jade.free()
		jade=null
		failure()
		return
	jade.show_skin(true)
	reset()
	print("GREYFORD_READY Jade ",jade.meshes.size()," rooms ",district.rooms.size()+1)

func select_style(_k: int) -> void:
	# The inherited missing-source notice also runs before a player is available.
	camera.position=Vector3(24,20,32)
	camera.look_at(Vector3.ZERO)

func reset() -> void:
	travel(0)

func travel(k: int) -> void:
	player._reset_map_actor_at(STARTS[k],.24)
	overview=1. if k!=3 else 0.
	manual=false
	inside=false
	door=0.
	heading=.52 if k==0 else .34
	tilt=.52 if k!=3 else .9
	zoom=[19.,17.,16.,12.][k]
	camera.size=zoom
	pivot=focus(STARTS[k])
	aim()
	update_view(1.)
	mist.set_shader_parameter("focus",STARTS[k])

func lighting() -> void:
	super.lighting()
	var sky: WorldEnvironment = find_children("*","WorldEnvironment",false,false)[0]
	var env := sky.environment
	env.fog_enabled=false
	env.background_color=Color("99aeb3")
	env.ambient_light_color=Color("99b4d2")
	env.ambient_light_energy=.49
	env.tonemap_exposure=1.18
	env.tonemap_white=3.8
	env.glow_enabled=true
	env.glow_intensity=.54
	env.glow_bloom=.06
	var sun: DirectionalLight3D = find_children("*","DirectionalLight3D",false,false)[0]
	sun.rotation_degrees=Vector3(-29,134,0)
	sun.light_color=Color("c3d9dc")
	sun.light_energy=.49
	sun.shadow_blur=2.3
	sun.directional_shadow_max_distance=86.
	get_viewport().msaa_3d=Viewport.MSAA_4X
	for i in LAMPS.size():
		var lamp := OmniLight3D.new()
		lamp.position=LAMPS[i]-Vector3.UP*.32
		lamp.light_color=Color("ffb464")
		lamp.light_energy=[6.,9.,3.,4.,5.,.65][i]
		lamp.omni_range=[8.,9.,4.8,5.7,6.,3.][i]
		lamp.omni_attenuation=1.
		if i==3:garage_light=lamp
		add_child(lamp)
	var veil := MeshInstance3D.new()
	veil.name="ValleyMist"
	var cover := QuadMesh.new()
	cover.size=Vector2(2,2)
	veil.mesh=cover
	veil.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	veil.extra_cull_margin=512.
	mist.shader=Mist
	mist.render_priority=120
	mist.set_shader_parameter("lamps",PackedVector3Array(LAMPS))
	veil.material_override=mist
	camera.add_child(veil)
	veil.position.z=-1.

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1,KEY_2,KEY_3,KEY_4: travel(event.keycode-KEY_1)
			KEY_R: reset()
			KEY_H: $HUD.visible=not $HUD.visible
			KEY_F: manual=not manual
			KEY_G:
				fog_mode=(fog_mode+1)%3
				mist.set_shader_parameter("strength",[1.,1.48,0.][fog_mode])
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:zoom=maxf(6.,zoom*.88)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom=minf(32.,zoom/.88)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		heading-=event.relative.x*.007
		tilt=clampf(tilt+event.relative.y*.005,.26,1.26)
		overview=0.

func _process(dt: float) -> void:
	elapsed+=dt
	if player.position.y< -3.:reset()
	if player.velocity.length()>.4 and player.is_on_floor(): overview=move_toward(overview,0.,dt*.87)
	camera.size=lerpf(camera.size,zoom,1.-exp(-12.*dt))
	var actor_pos: Vector3=presentation.player_position()
	pivot=pivot.lerp(focus(actor_pos),1.-exp(-11.*dt))
	aim()
	update_view(dt)
	mist.set_shader_parameter("focus",actor_pos)
	garage_light.light_energy=3.85+.14*sin(elapsed*5.)-2.36*pow(maxf(0.,cos(elapsed*2.1)),60.)
	var area := "MAIN STREET"
	if inside:area="OAK MART"
	elif actor_pos.x>11. and actor_pos.z<10.:area="RUSTLINE AUTO"
	elif actor_pos.x< -19 and actor_pos.z< -9.:area="RANGER STATION"
	elif actor_pos.z< -10. or actor_pos.x< -19.:area="PINE ROW"
	elif actor_pos.z>18.:area="SOUTH WOODS"
	place.text="  GREYFORD    /    "+area+"       ·       "+["Sương sớm","Sương dày","Tắt sương"][fog_mode]+"  "

func update_view(dt: float,switching:=false) -> void:
	super.update_view(dt,switching)
	var eye := player.position+Vector3.UP*1.18
	var dir := camera.global_basis.z
	var visible_lamps := Vector3(0. if cut else 1.,1.,1.)
	for room in district.rooms:
		var bounds: AABB=room.bounds
		var opened := bounds.has_point(eye) or bounds.intersects_ray(eye,dir)!=null or (manual and bounds.grow(4.).has_point(eye))
		fade(room.roof,opened,dt)
		if opened and dir.z>.012:
			if room.roof.name.begins_with("Garage"):visible_lamps.y=0.
			if room==district.rooms.back():visible_lamps.z=0.
		for i in 4:
			var n: Vector3=[Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK][i]
			var side := n.dot(eye-bounds.get_center())>absf(n.dot(bounds.size))*.5-.25
			fade(room.walls[i],opened and (n.dot(dir)>.012 or side),dt)
	mist.set_shader_parameter("fixtures",visible_lamps)
	for pole in district.poles:
		var bounds := AABB(pole[1]-Vector3(.6,0,.62),Vector3(1.2,7.,1.24))
		var cable := AABB(pole[1]+Vector3(0,7.7,-1.05),Vector3(pole[2],1.7,2.1))
		fade(pole[0],bounds.intersects_ray(eye,dir)!=null or cable.intersects_ray(eye,dir)!=null,dt)

func ui() -> void:
	place=Label.new()
	$HUD.add_child(place)
	place.add_theme_stylebox_override("normal",plate("122125df",9))
	place.add_theme_color_override("font_color",Color("f0d8ac"))
	place.add_theme_font_size_override("font_size",15)
	place.position=Vector2(18,18)
	var help := Label.new()
	help.text="1  Oak Mart     2  Gara     3  Trạm     4  Trong tiệm       /       WASD  Di chuyển    Shift  Đi chậm    Chuột phải  Xoay    Cuộn  Zoom    G  Sương    F  Mái    R  Về đầu    H  Ẩn"
	help.add_theme_font_size_override("font_size",14)
	help.add_theme_stylebox_override("normal",plate("101d21dc",16))
	$HUD.add_child(help)
	help.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	help.position.y-=14
