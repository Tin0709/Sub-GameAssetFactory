extends "res://scenes/dev/greyford/greyford.gd"

const Block := preload("res://scenes/dev/art_direction_v2/block.gd")
const Air := preload("res://scenes/dev/art_direction_v2/air.gdshader")
const POINTS := [Vector3(2.84,.08,8.52),Vector3(-3.92,.09,-15.5),Vector3(18.35,.09,1.9)]
const LABELS := ["01   Oak Mart","02   Phòng khách & bếp","03   Gara"]
const SOURCES := [Vector3(3,2.84,5.65),Vector3(-9.07,4.76,7.5),Vector3(-25,2.51,-12.1),
	Vector3(-4.74,2.57,-19.06),Vector3(15.4,2.73,-3.23)]
var practicals: Array[OmniLight3D]=[]
var illuminated:=true
var stage:=0
var entry:=Vector3.ZERO
var sheltered:=0.
var status_text: Label
var portrait:OmniLight3D

func _ready() -> void:
	district=Block.new()
	super._ready()
	DisplayServer.window_set_title("Art Direction Lab V2    /    Greyford")
	if jade:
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
		print("ART_V2_READY")

func lighting() -> void:
	super.lighting()
	var env: Environment=find_children("*","WorldEnvironment",false,false)[0].environment
	env.ambient_light_color=Color("8297e8")
	env.ambient_light_energy=.31
	env.tonemap_exposure=1.02
	env.tonemap_white=4.
	env.background_color=Color("335e77")
	env.glow_bloom=.0
	env.glow_intensity=.61
	var sun: DirectionalLight3D=find_children("*","DirectionalLight3D",false,false)[0]
	sun.rotation_degrees=Vector3(-42,-48,0)
	sun.light_energy=.69
	sun.shadow_bias=.072
	sun.shadow_normal_bias=.32
	sun.light_color=Color("ffccad")
	sun.shadow_blur=1.65
	for light in find_children("*","OmniLight3D",false,false):
		light.free()
	mist.shader=Air
	mist.set_shader_parameter("lights",PackedVector3Array(SOURCES))
	mist.set_shader_parameter("lamp_power",1.)
	lamp(Vector3(3.,2.41,6.14),Color("ff922e"),5.6,5.9)
	lamp(Vector3(2.87,1.76,7.64),Color("ffa039"),3.84,4.9)
	lamp(SOURCES[1]-Vector3.UP*.25,Color("ffb566"),7.,7.3)
	lamp(SOURCES[2],Color("ffba68"),4.,5.)
	lamp(Vector3(-4.6,2.24,-18.72),Color("ffb459"),4.2,5.7)
	lamp(Vector3(-6.72,1.72,-15.05),Color("ff9851"),2.1,3.8)
	lamp(Vector3(-3.12,2.7,-16.3),Color("ffd69b"),1.76,5.1)
	lamp(Vector3(15.32,2.36,-2.83),Color("ffac4e"),4.7,5.1)
	lamp(Vector3(20.65,1.88,-2.49),Color("63d7ff"),2.15,4.24)
	lamp(Vector3(18.73,3.41,1.03),Color("ffca89"),2.24,6.)
	lamp(Vector3(.12,2.81,-1.1),Color("ffcf82"),2.26,6.)

func lamp(p: Vector3,color: Color,power: float,radius: float) -> void:
	var l:=OmniLight3D.new()
	l.position=p
	l.omni_range=radius
	l.light_color=color
	l.light_energy=power
	l.omni_attenuation=1.1
	l.light_specular=0.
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
	heading=[.47,.45,.31][k]
	tilt=[.462,.64,.68][k]
	zoom=[17.65,8.75,10.85][k]
	camera.size=zoom
	pivot=focus(entry)
	aim()
	update_view(1.)
	mist.set_shader_parameter("focus",entry)
	for i in buttons.size():buttons[i].button_pressed=i==stage

func focus(p: Vector3) -> Vector3:
	var view: Vector3=[Vector3(1.06,2.16,2.48),Vector3(-4,1.26,-17.),Vector3(18,1.29,0.)][stage]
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
			_:super._unhandled_input(event)
	else:
		super._unhandled_input(event)
		if event is InputEventMouseButton and event.pressed:overview=0.

# Hide foreground objects across the width of an opened room, including the
# furniture at the edges of the overview, before falling back to Jade's sightline.
var foreground: Dictionary={}
func update_view(dt:float,switching:=false) -> void:
	foreground.clear()
	var eye:=player.position+Vector3.UP
	var dir:=camera.global_basis.z
	var lateral:=camera.global_basis.x
	var span:=0.
	if absf(eye.x)<7. and absf(eye.z)<4.6:span=7.3
	for room in district.rooms:
		if room.bounds.has_point(eye):
			span=room.bounds.size.x*.72
			break
	if span>0.:
		for tree in district.trees:
			var delta:Vector3=tree[1]-eye
			if delta.dot(dir)>0. and absf(delta.dot(lateral))<span+2.5:
				foreground[tree[0]]=true
		for pole in district.poles:
			var delta:Vector3=pole[1]-eye
			if delta.dot(dir)>0. and delta.dot(dir)<21.:foreground[pole[0]]=true
	super.update_view(dt,switching)

func fade(node:Node3D,hidden:bool,dt:float) -> void:
	super.fade(node,hidden or foreground.has(node),dt)

func _process(dt: float) -> void:
	if player.position.y< -3.:travel(stage)
	if player.position.distance_to(entry)>.53:overview=move_toward(overview,0.,dt*1.1)
	var p: Vector3=presentation.player_position()
	portrait.position=p+Vector3.UP*2.15+Vector3(.37,0.,1.68).rotated(Vector3.UP,heading)
	portrait.light_energy=1.46 if illuminated else .95
	camera.size=lerpf(camera.size,zoom,1.-exp(-14.*dt))
	pivot=pivot.lerp(focus(p),1.-exp(-11.*dt))
	aim()
	update_view(dt)
	var room_name:="Phố chính"
	if inside:room_name="Oak Mart"
	for i in district.rooms.size():
		if district.rooms[i].bounds.has_point(p+Vector3.UP):
			room_name=["Rustline Auto","Nhà phía tây","Bếp & phòng khách","Pine Row","Pine Row","Trạm kiểm lâm"][i]
	sheltered=move_toward(sheltered,float(room_name!="Phố chính"),dt*3.4)
	mist.set_shader_parameter("interior",sheltered)
	mist.set_shader_parameter("focus",p)
	status_text.text="   "+room_name+"    ·    "+["Sương sớm","Sương dày","Trời trong"][fog_mode]+"    ·    "+("Đèn bật" if illuminated else "Đèn tắt")+"   "

func ui() -> void:
	var panel:=PanelContainer.new()
	$HUD.add_child(panel)
	panel.add_theme_stylebox_override("panel",plate("101829eb",9))
	var row:=HBoxContainer.new()
	panel.add_child(row)
	var title:=Label.new()
	title.text="   ART DIRECTION    /    V2     "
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
	status_text.add_theme_font_size_override("font_size",13)
	row.add_child(status_text)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	panel.position.y=14
	var keys:=Label.new()
	keys.text="WASD   Di chuyển     Shift   Đi chậm     Chuột phải   Xoay     Cuộn   Zoom     L   Đèn     G   Sương     F   Mái     R   Về góc mẫu     H   Ẩn"
	keys.add_theme_font_size_override("font_size",14)
	keys.add_theme_stylebox_override("normal",plate("101829df",16))
	$HUD.add_child(keys)
	keys.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	keys.position.y-=16
