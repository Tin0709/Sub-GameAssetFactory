extends "res://scenes/dev/greyford/greyford.gd"

const Block := preload("res://scenes/dev/art_direction_v3/district.gd")
const Air := preload("res://scenes/dev/art_direction_v2/air.gdshader")
const POINTS := [Vector3(-23.21,.08,1.82),Vector3(-1.233,.09,-8.692),Vector3(17,.09,5.84)]
const LABELS := ["01   Tán lá 2D","02   Nhà ngoại ô","03   Quick Mart"]
const SOURCES := [Vector3(14.552,2.845,.564),Vector3(19.448,2.845,.564),Vector3(-5.88,1.73,-10.55),
	Vector3(1.151,1.18,-14.337),Vector3(4.236,1.18,-14.337)]
const OrchardGrass=preload("res://scenes/dev/art_direction_v3/orchard_grass.gd")
var turf:OrchardGrass
var env:Environment
var sun:DirectionalLight3D
var practicals: Array[Light3D]=[]
var bounce:Array[OmniLight3D]=[]
var illuminated:=true
var stage:=0
var entry:=Vector3.ZERO
var sheltered:=0.
var status_text: Label
var portrait:OmniLight3D

func _ready() -> void:
	district=Block.new()
	super._ready()
	DisplayServer.window_set_title("Art Direction Lab V3    /    Orchard Lane")
	if jade:
		turf=OrchardGrass.new()
		turf.name="ForestCover"
		add_child(turf)
		if not turf.grow(player,district.grass_sites):
			push_warning("Verified MD2 ForestA1 cover unavailable. Check MD2_RESEARCH_ROOT.")
		# A camera-facing bounce for the actor only. Leave the street in shadow.
		portrait=OmniLight3D.new()
		portrait.light_cull_mask=2
		portrait.light_energy=1.46
		portrait.light_color=Color("ffddb4")
		portrait.omni_attenuation=1.
		portrait.omni_range=4.8
		portrait.light_specular=0.
		for part in jade.meshes:part.set_layer_mask_value(2,true)
		add_child(portrait)
		print("ART_V3_READY")

func lighting() -> void:
	super.lighting()
	env=find_children("*","WorldEnvironment",false,false)[0].environment
	sun=find_children("*","DirectionalLight3D",false,false)[0]
	env.tonemap_exposure=1.045
	env.tonemap_white=4.
	env.glow_bloom=0.
	env.glow_intensity=.46
	RenderingServer.directional_shadow_atlas_set_size(4096,false)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	sun.shadow_bias=.05
	sun.shadow_normal_bias=.24
	# Fit shadow precision to the orthographic orbit (42 m from the focus).
	camera.near=10.
	camera.far=92.
	sun.directional_shadow_max_distance=86.
	for light in find_children("*","OmniLight3D",false,false):light.free()
	mist.shader=Air
	mist.set_shader_parameter("lights",PackedVector3Array(SOURCES))
	mist.set_shader_parameter("lamp_power",1.)
	for i in SOURCES.size():
		if i<2:porch_light(SOURCES[i]-Vector3.UP*.156)
		else:lamp(SOURCES[i]-Vector3.UP*.15,Color("ffb25d"),1.72,3.42)
	porch_light(Vector3(24.24,2.57,-4.5))
	for p in [Vector3(-3.5,2.49,-12.6),Vector3(2.8,2.49,-11.45),Vector3(-2.96,2.47,-8.726)]:
		lamp(p,Color("ffc486"),1.58,4.97)
	for x in [13.,17.,21.]:
		for z in [-2.,-6.]:lamp(Vector3(x,3.18,z),Color("ffddae"),2.7,4.72)
	# Daylight bounced off warm floors just inside the actual openings.
	for p in [Vector3(-3.83,1.29,-7.47),Vector3(3.69,1.19,-12.13),Vector3(-1.07,1.29,-7.03),Vector3(17.,1.33,-1.43)]:
		var fill:=OmniLight3D.new()
		fill.position=p
		fill.omni_range=4.12
		fill.omni_attenuation=.69
		fill.light_specular=0.
		add_child(fill)
		bounce.append(fill)
	weather()

func porch_light(p:Vector3) -> void:
	var fixture:=SpotLight3D.new()
	fixture.position=p
	fixture.rotation_degrees.x=-90
	fixture.spot_angle=64.
	fixture.spot_angle_attenuation=1.12
	fixture.spot_range=4.54
	fixture.light_color=Color("ffd18a")
	fixture.light_specular=.36
	fixture.shadow_enabled=true
	fixture.shadow_blur=1.72
	add_child(fixture)
	practicals.append(fixture)

func _exit_tree() -> void:
	var path:="rendering/lights_and_shadows/"
	RenderingServer.directional_shadow_atlas_set_size(
		ProjectSettings.get_setting_with_override(path+"directional_shadow/size"),
		ProjectSettings.get_setting_with_override(path+"directional_shadow/16_bits"))
	RenderingServer.directional_soft_shadow_filter_set_quality(ProjectSettings.get_setting_with_override(path+"directional_shadow/soft_shadow_filter_quality"))
	RenderingServer.positional_soft_shadow_filter_set_quality(ProjectSettings.get_setting_with_override(path+"positional_shadow/soft_shadow_filter_quality"))

func weather() -> void:
	mist.set_shader_parameter("strength",[.19,.49,.89][fog_mode])
	sun.rotation_degrees=[Vector3(-32,55,0),Vector3(-55,49,0),Vector3(-16,107,0)][fog_mode]
	sun.shadow_blur=[1.62,3.8,2.67][fog_mode]
	for fixture in practicals:
		if fixture is SpotLight3D:fixture.light_energy=[3.2,5.,8.8][fog_mode]
	for fill in bounce:
		fill.light_color=Color(["ffda9a","bfd9ff","93c2fe"][fog_mode])
		fill.light_energy=[.97,.61,.09][fog_mode]
	sun.light_color=Color(["ffdb9e","e6edff","ff9b69"][fog_mode])
	sun.light_energy=[2.59,.69,.48][fog_mode]
	env.ambient_light_color=Color(["adc6fa","c4deff","789bd7"][fog_mode])
	env.ambient_light_energy=[.39,.56,.33][fog_mode]
	env.background_color=Color(["ffdfbb","a5c4cc","4a6982"][fog_mode])

func lamp(p: Vector3,color: Color,power: float,radius: float) -> void:
	var l:=OmniLight3D.new()
	l.position=p
	l.omni_range=radius
	l.light_color=color
	l.light_energy=power
	l.omni_attenuation=1.1
	l.light_specular=.22
	l.shadow_enabled=p.y>=2.4 and p.z< -1. and p.x<22.
	l.shadow_bias=.055
	l.shadow_normal_bias=.35
	l.shadow_blur=1.18
	add_child(l)
	practicals.append(l)

func travel(k: int) -> void:
	stage=k
	entry=POINTS[k]
	player._reset_map_actor_at(entry,.20)
	manual=false
	inside=false
	door=0.
	overview=1.
	heading=[.17,.218,.39][k]
	tilt=[.296,.76,.384][k]
	zoom=[11.88,10.97,14.55][k]
	camera.size=zoom
	pivot=focus(entry)
	aim()
	update_view(1.)
	mist.set_shader_parameter("focus",entry)
	for i in buttons.size():buttons[i].button_pressed=i==stage

func focus(p: Vector3) -> Vector3:
	var view:Vector3=[Vector3(-21,3.838,0),Vector3(-1.12,1.29,-10.52),Vector3(17.,2.153,.5)][stage]
	return (p+Vector3.UP*1.16).lerp(view,overview)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1,KEY_2,KEY_3: travel(event.keycode-KEY_1)
			KEY_TAB:travel((stage+1)%3)
			KEY_R:travel(stage)
			KEY_L:
				illuminated=not illuminated
				for l in practicals:l.visible=illuminated
				mist.set_shader_parameter("lamp_power",float(illuminated))
				district.lights(illuminated)
			KEY_4:return
			KEY_G:
				fog_mode=(fog_mode+1)%3
				weather()
			_:super._unhandled_input(event)
	else:
		# Orbit the actual subject until Jade starts moving.
		var framing:=overview
		super._unhandled_input(event)
		overview=framing

func update_view(dt:float,_switching:=false) -> void:
	player.set_movement_camera_basis(camera.global_basis)
	var eye:=player.position+Vector3.UP*1.14
	var dir:=camera.global_basis.z
	var location:Vector3=player.position
	var fixtures:=Vector3.ONE
	inside=false
	for i in district.rooms.size():
		var room:Dictionary=district.rooms[i]
		var bounds:AABB=room.bounds
		var occupied:=bounds.has_point(eye)
		var opened:=occupied or bounds.intersects_ray(eye,dir)!=null or (manual and bounds.grow(5.).has_point(eye))
		inside=inside or occupied
		fade(room.roof,opened,dt)
		for j in 4:
			var normal:Vector3=[Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK][j]
			var hide_side:bool=opened and normal.dot(dir)>.012
			fade(room.walls[j],hide_side,dt)
			if i==0:
				for node in room.walls[j].get_children():
					if node.name.begins_with("SashGlass"):fade(node,hide_side,dt)
			if i==1 and j==3:
				cut=hide_side
				fade(district.glass,cut,dt)
				for slider in district.doors:
					fade(slider,cut,dt)
					fade(slider.get_child(1),cut,dt)
				if cut:fixtures.x=0.
		if i==0:
			fade(district.divider,opened and (dir.x*(.516-eye.x)>0. or absf(eye.x-.516)<.69),dt)
	mist.set_shader_parameter("fixtures",fixtures)
	var near_door:bool=absf(location.x-17.)<1.64 and absf(location.z)<1.83
	door=move_toward(door,float(near_door),dt*4.9)
	for j in 2:district.doors[j].position.x=(2*j-1)*door*1.106
	for tree in district.groves:
		var center:Vector3=tree.p
		var k:float=tree.scale
		var obscured:=false
		for y in [.45,1.74]:
			var target:Vector3=location+Vector3.UP*y
			var near:Vector3=target+dir*maxf(0.,(center+Vector3.UP*4.89*k-target).dot(dir))
			var delta:Vector3=(near-center)/k-Vector3.UP*4.89
			obscured=obscured or (delta*Vector3(1.,1.63,1.)).length()<4.38
		var trunk:=AABB(center-Vector3(.71,0,.71)*k,Vector3(1.42,4.27,1.42)*k)
		var blocked:=trunk.intersects_ray(eye,dir)!=null
		var clear_room:bool=inside and (center-eye).dot(dir)>0. and absf((center-eye).dot(camera.global_basis.x))<8.9
		var hidden:=blocked or obscured or clear_room
		fade(tree.wood,hidden,dt)
		fade(tree.leaves,hidden,dt)

func left_entry() -> bool:
	return player.position.distance_to(entry)>.53

func _process(dt: float) -> void:
	if player.position.y< -3.:travel(stage)
	if overview>0. and left_entry():overview=move_toward(overview,0.,dt*1.1)
	var p: Vector3=presentation.player_position()
	portrait.position=p+Vector3.UP*2.15+Vector3(.37,0.,1.68).rotated(Vector3.UP,heading)
	portrait.light_energy=(.98 if illuminated else .52) if inside else .46
	camera.size=lerpf(camera.size,zoom,1.-exp(-14.*dt))
	pivot=pivot.lerp(focus(p),1.-exp(-11.*dt))
	aim()
	update_view(dt)
	var room_name:="Orchard Lane"
	if inside:room_name="Quick Mart" if p.x>8 else "Nhà ngoại ô"
	sheltered=move_toward(sheltered,float(inside),dt*3.4)
	mist.set_shader_parameter("interior",sheltered)
	mist.set_shader_parameter("focus",p)
	status_text.text="   "+room_name+"    ·    "+["Nắng chiều","Nhiều mây","Sương tối"][fog_mode]+"    ·    "+("Đèn bật" if illuminated else "Đèn tắt")+"   "

func ui() -> void:
	var panel:=PanelContainer.new()
	$HUD.add_child(panel)
	panel.add_theme_stylebox_override("panel",plate("101829eb",9))
	var row:=HBoxContainer.new()
	panel.add_child(row)
	var title:=Label.new()
	title.text="   ART DIRECTION    /    V3     "
	title.add_theme_font_size_override("font_size",14)
	title.add_theme_color_override("font_color",Color("ffca78"))
	row.add_child(title)
	for i in 3:
		var b:=Button.new()
		b.text=LABELS[i]
		b.toggle_mode=true
		b.focus_mode=Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size",14)
		for state in ["normal","hover","pressed","hover_pressed"]:
			var active: bool="pressed" in state
			b.add_theme_stylebox_override(state,plate("ffca7a" if active else ("374759" if state=="hover" else "1e3041"),14))
			b.add_theme_color_override("font_"+state+"_color",Color("211d27" if active else "e6efff"))
		row.add_child(b)
		b.pressed.connect(travel.bind(i))
		buttons.append(b)
	status_text=Label.new()
	status_text.custom_minimum_size.x=305
	status_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status_text.add_theme_font_size_override("font_size",13)
	row.add_child(status_text)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	panel.position.y=14
	var keys:=Label.new()
	keys.text="WASD   Di chuyển     Shift   Đi chậm     Chuột phải   Xoay     Cuộn   Zoom     L   Đèn     G   Thời tiết     F   Mái     R   Về góc mẫu     H   Ẩn"
	keys.add_theme_font_size_override("font_size",14)
	keys.add_theme_stylebox_override("normal",plate("101829df",16))
	$HUD.add_child(keys)
	keys.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	keys.position.y-=16
