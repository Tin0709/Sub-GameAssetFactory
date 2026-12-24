extends Node3D
## One isolated house study. Keep the inspector camera and subject intact on return.
const Builder=preload("res://scenes/dev/architecture/orchard_house.gd")
const Furniture=preload("res://scenes/dev/architecture/furniture.gd")
const Hero=preload("res://scenes/dev/greyford_v2/jade_actor.gd")
const Appearance=preload("res://scripts/mechanic_lab_player_skin.gd")
const Presentation=preload("res://scripts/world_map_presentation.gd")
const STOPS:=["Hiên nhà","Phòng khách","Bếp và bàn ăn","Phòng ngủ lớn","Phòng làm việc","Phòng hai giường","Khung cửa","Bàn và ghế"]
const PROFILES:=[
	{"title":"A   Gốc","frame":0,"furniture":0},
	{"title":"B   Chunky","frame":1,"furniture":1},
	{"title":"C   Chunky Plus","frame":2,"furniture":2},
	{"title":"Khung C · Nội thất B","frame":2,"furniture":1}]
const DEFAULT_PROFILE:=3
# Local Blender outputs, with a separate contact/edge map baked for each silhouette.
const HASHES:=[
	{},
	{"Hearth":"fd64ae2cff6fe8c4364d62f1546e1edfa3951263742a1548d3a1603ae4c53a13",
	"Meadow":"fd4c010ea2bc9bcbec049b6c35dcbdc4d40720933ecf47f9a424abec82198251"},
	{"Hearth":"2849bf76ce8b111e181a10464ab752cd059ddeb79f1c9ff360dd02018933b129",
	"Meadow":"e6b7e1e5153eade5767c3c370621bcc6e3d5209dd07ab5039a01ed6dd033ee51"}]
# Foot position and heading for the guided stops. Free movement is always available.
const SPOTS:=[
	[Vector3(0,.05,11.6),0.],
	[Vector3(-1.08,.34,1.53),1.86],
	[Vector3(1.13,.34,.76),-2.02],
	[Vector3(-3.28,.34,-2.27),.12],
	[Vector3(0,.34,-2.24),.0],
	[Vector3(4.5,.34,-2.21),-.12],
	[Vector3(0,.34,.04),.0],
	[Vector3(1.75,.34,3.42),-1.48]]
var house:=Builder.new()
var presentation:=Presentation.new()
var player:Hero
var jade:Appearance
var actors:=Node3D.new()
var foot_shadow:MeshInstance3D
var view:=Camera3D.new()
var probe:=PhysicsShapeQueryParameters3D.new()
var stop:=0
var walking:=false
var first_person:=false
var plan:=false
var yaw:=0.
var pitch:=0.
var zoom:=0.
var distance:=0.
var floor_y:=0.
var error:=""
var lamps_on:=true
var show_finish:=true
var minutes:=-1
var daylight
var installs:Array[MeshInstance3D]=[]
var models:={}
var light_strengths:Array[float]=[]
var profile:=0
var studies:={}
var model_sets:={}
var mill:Node3D
var surface:Shader

func prepare(lab)->bool:
	daylight=lab.lighting
	mill=lab.mill
	surface=lab.material.shader
	name="CountryHome"
	actors.name="Actors"
	add_child(actors)
	add_child(presentation)
	add_child(view)
	view.near=.038
	view.far=160.
	# Build just the selected house. Keep A available as a fallback if the
	# approved local set is missing or has changed since verification.
	profile=DEFAULT_PROFILE
	var furniture:int=PROFILES[profile].furniture
	models=load_models(furniture)
	if models.is_empty():
		error="Thiếu dữ liệu "+PROFILES[furniture].title
		profile=0
		furniture=0
		models=load_models(furniture)
		if models.is_empty():return false
	model_sets[furniture]=models
	add_child(house.construct(lab.mill.surface.get_shader_parameter("atlas"),PROFILES[profile].frame))
	furnish()
	for p in house.lamps:light(p,1.4,3.55)
	for point in [Vector2(3.24,2.38),Vector2(-4.,2.72),Vector2(0,-2.85),Vector2(-4.25,-2.76),Vector2(4.52,-2.84)]:
		light(Vector3(point.x,2.49,point.y),1.8,4.95)
	light(Vector3(-5.97,1.36,-4.81),.88,2.52)
	light(Vector3(-3.05,1.36,-4.81),.88,2.52)
	light(Vector3(4.51,1.35,-4.83),1.,2.62)
	light(Vector3(-2.62,1.85,4.78),1.13,3.14)
	light(Vector3(-5.25,.92,.64),.65,2.)
	studies[profile]=[house,models,installs]
	var sphere:=SphereShape3D.new()
	sphere.radius=.145
	probe.shape=sphere
	probe.collision_mask=1
	view.make_current()
	overview(false)
	update_lights()
	return true

func load_models(index:int)->Dictionary:
	var loaded:={}
	var library:={}
	for idx in [Furniture.HEARTH,Furniture.ORIGINAL]:
		var catalog:=Furniture.new()
		catalog.group=idx
		var label:=catalog.collection_name()
		var path:=Furniture.Hearth.path() if idx==Furniture.HEARTH else Furniture.Meadow.path()
		if index==0:
			if not catalog.valid(idx):return {}
		else:
			path=path.get_base_dir().get_base_dir().path_join("Orchard/Scale/%s/%s.glb"%["ABC"[index],label])
			if not OS.has_feature("editor") or not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=HASHES[index][label]:
				return {}
		var items:Array=Furniture.SETS[idx].items
		var meshes:=Furniture.Meadow.read(path,items)
		if meshes.size()!=items.size() or not meshes.all(catalog.usable):return {}
		library[idx]=meshes
	for idx in library:
		var catalog:=Furniture.new()
		catalog.group=idx
		catalog.attach(library[idx],mill,self,surface,false)
		for i in catalog.pieces.size():
			var key:String=("H" if idx==Furniture.HEARTH else "M")+str(i)
			loaded[key]=catalog.pieces[i]
			loaded[key].hide()
	return loaded

# Keep one shared actor, light rig and camera. Only the displayed shell
# participates in collision queries. Repeated A/B switches reuse its geometry.
func switch_profile(index:int)->void:
	if index<0 or index>=PROFILES.size():return
	error=""
	if profile==index:return
	var previous:=house
	if not studies.has(index):
		var preset:Dictionary=PROFILES[index]
		var furniture:int=preset.furniture
		if not model_sets.has(furniture):
			var fresh:=load_models(furniture)
			if fresh.is_empty():
				error="Thiếu dữ liệu "+PROFILES[furniture].title
				return
			model_sets[furniture]=fresh
		house=Builder.new()
		house.lights=previous.lights
		models=model_sets[furniture]
		installs=[]
		add_child(house.construct(previous.mat.get_shader_parameter("atlas"),preset.frame))
		furnish()
		studies[index]=[house,models,installs]
	else:
		house=studies[index][0]
		models=studies[index][1]
		installs=studies[index][2]
	profile=index
	for shell in [previous,house]:
		var active:bool=shell==house
		shell.world.visible=active
		var solid:StaticBody3D=shell.world.get_node("Solids")
		solid.collision_layer=1 if active else 0
		solid.collision_mask=solid.collision_layer
	house.roof.visible=not plan
	house.mat.set_shader_parameter("finish_on",show_finish)
	update_lights()

func light(at:Vector3,energy:float,radius:float)->void:
	var bulb:=OmniLight3D.new()
	bulb.position=at
	bulb.light_color=Color("ffbd74")
	bulb.light_specular=.12
	bulb.omni_range=radius
	bulb.omni_attenuation=1.24
	house.lights.append(bulb)
	light_strengths.append(energy)
	add_child(bulb)

func update_lights()->void:
	minutes=daylight.minutes
	house.mat.set_shader_parameter("lamps_on",lamps_on)
	for key in ["H6","H15"]:models[key].material_override.set_shader_parameter("lit_shade",lamps_on)
	var day:=smoothstep(345.,500.,minutes)*(1.-smoothstep(948.,1130.,minutes))
	for i in house.lights.size():
		house.lights[i].visible=lamps_on
		house.lights[i].light_energy=light_strengths[i]*lerpf(1.,.36,day)

func place(key:String,x:float,z:float,turn:=0.,base:=Builder.DECK)->float:
	var source:MeshInstance3D=models[key]
	var obj:=MeshInstance3D.new()
	obj.name="Placed_"+key+"_"+str(installs.size())
	obj.mesh=source.mesh
	obj.material_override=source.material_override
	obj.scale=source.scale
	obj.rotation.y=turn*PI*.5
	var bounds:=obj.mesh.get_aabb()
	var foot:=bounds.get_center()
	foot.y=bounds.position.y
	obj.position=Vector3(x,base,z)-obj.basis*foot
	house.world.add_child(obj)
	installs.append(obj)
	var span:=bounds.size*source.scale
	if base==Builder.DECK:
		var body:=CollisionShape3D.new()
		var shape:=BoxShape3D.new()
		shape.size=Vector3(span.x*.97,span.y,span.z*.97)
		if key=="H15":shape.size=Vector3(.39,span.y,.39)
		body.shape=shape
		body.rotation.y=obj.rotation.y
		body.position=Vector3(x,base+span.y*.5,z)
		house.world.get_node("Solids").add_child(body)
		# Tight foot shadows in the shade of the roof.
		var patch:=MeshInstance3D.new()
		var plane:=PlaneMesh.new()
		plane.size=Vector2(span.x,span.z)*1.18
		patch.mesh=plane
		patch.rotation.y=obj.rotation.y
		patch.position=Vector3(x,base+.022,z)
		var shade_material:=ShaderMaterial.new()
		shade_material.shader=preload("res://scenes/dev/architecture/under_prop.gdshader")
		patch.material_override=shade_material
		patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		house.world.add_child(patch)
	return base+span.y

func furnish()->void:
	# Lounge, with a clear route behind the sofa to the sleeping wing.
	place("H0",-2.54,2.72,-1.)
	place("H1",-4.64,4.61,2.24)
	place("H2",-4.16,2.72,1.)
	place("H3",-6.39,2.61,1.)
	place("H15",-2.62,4.78)
	place("H10",-1.65,5.12,2.)
	# Kitchen work run, dining table and four chairs.
	place("H12",6.36,.13,-1.)
	place("H13",6.36,1.02,-1.)
	place("H11",6.36,2.62,-1.)
	place("H8",3.24,2.55)
	for x in [2.71,3.77]:
		place("H9",x,1.64)
		place("H9",x,3.47,2.)
	place("H14",4.16,5.05,2.)
	# Master bedroom.
	place("H4",-4.51,-4.10)
	place("H6",-5.99,-4.94)
	place("H6",-3.03,-4.94)
	place("H7",-6.33,-1.69,1.)
	place("H14",-4.56,-1.14,2.)
	# Study. The books in the cabinet and the open journal are part of the GLBs.
	place("M2",0,-4.89)
	place("M3",-.22,-4.04,2.)
	place("M4",-1.40,-4.56,1.)
	# Shared sleeping room. Two distinct bed styles and one reading lamp.
	place("H5",3.08,-4.09)
	place("M0",5.86,-4.14)
	place("M5",4.51,-4.95,0.,place("M1",4.51,-4.95))
	place("H10",6.47,-1.84,-1.)
	place("H14",2.84,-1.16,2.)

func spawn(index:=0)->bool:
	if not player:
		if not Appearance.source_available("Jade"):
			error="Thiếu mẫu Jade"
			return false
		player=Hero.new()
		player.name="Jade"
		actors.add_child(player)
		player.run_speed=3.65
		player.walk_speed=1.52
		player.set_process_input(false)
		player.set_process_unhandled_input(false)
		for m in player.find_children("*","MeshInstance3D",true,false):m.hide()
		jade=Appearance.new()
		if not player.primary_ready or not jade.setup(player,"Jade"):
			jade.free()
			player.free()
			error="Kiểm tra dữ liệu Jade"
			return false
		presentation.begin(self)
		presentation.setup()
		jade.show_skin(true)
		foot_shadow=MeshInstance3D.new()
		var floor_patch:=PlaneMesh.new()
		floor_patch.size=Vector2(1.03,.81)
		foot_shadow.mesh=floor_patch
		foot_shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var contact:=ShaderMaterial.new()
		contact.shader=preload("res://scenes/dev/architecture/under_prop.gdshader")
		contact.set_shader_parameter("foot",true)
		foot_shadow.material_override=contact
		actors.add_child(foot_shadow)
	player.process_mode=Node.PROCESS_MODE_INHERIT
	player.show()
	walking=true
	daylight.env.fog_enabled=true
	plan=false
	house.roof.show()
	view.projection=Camera3D.PROJECTION_PERSPECTIVE
	first_person=false
	go(index)
	return true

func go(index:int)->void:
	if not walking:
		spawn(index)
		return
	stop=index
	var p:Vector3=SPOTS[index][0]
	yaw=SPOTS[index][1]
	pitch=.265 if index>=3 else .16 if index else -.075
	zoom=2.53 if index>=3 else 3.25 if index else 5.3
	if index>=6:
		pitch=.135 if index==6 else .31
		zoom=3.72 if index==6 else 3.13
	player._reset_map_actor_at(p,yaw if index==6 else .15 if index==7 else yaw+PI)
	floor_y=p.y-.04
	follow(p,0.)

func overview(open:bool)->void:
	walking=false
	daylight.env.fog_enabled=false
	if player:
		player.process_mode=Node.PROCESS_MODE_DISABLED
		player.hide()
		foot_shadow.hide()
	plan=open
	house.roof.visible=not open
	view.projection=Camera3D.PROJECTION_ORTHOGONAL
	yaw=0. if open else -.51
	pitch=1.39 if open else .392
	zoom=16.3 if open else 17.3
	orbit()

func orbit()->void:
	var center:=Vector3(0,1.1 if plan else 2.73,1.14)
	var basis:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-pitch)
	if not plan:center-=basis.x*zoom*.075
	view.size=zoom*maxf(1.,1.57/get_viewport().get_visible_rect().size.aspect())
	view.global_transform=Transform3D(basis,center+basis.z*30.)

func follow(p:Vector3,dt:float)->void:
	var basis:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-pitch)
	var target:=Vector3(p.x,floor_y+1.46,p.z)
	var shoulder:=0. if stop==6 else -.50 if stop==7 else minf(.56,.157*zoom)
	var arm:=basis.z*zoom+basis.x*shoulder
	probe.transform=Transform3D(Basis.IDENTITY,target)
	probe.motion=arm
	var limit:=get_world_3d().direct_space_state.cast_motion(probe)[0]*arm.length()
	distance=minf(limit,lerpf(distance,limit,1.-exp(-8.*dt))) if dt>0. else limit
	var close:=first_person or distance<(1.52 if jade.visible else 1.68)
	jade.visible=not close
	foot_shadow.visible=not close and player.is_on_floor()
	foot_shadow.position=p+Vector3.UP*.024
	view.fov=69. if close else 58.
	view.global_transform=Transform3D(basis,target+(Vector3.UP*.08 if close else arm.normalized()*distance))

func rotate_by(delta:Vector2)->void:
	yaw-=delta.x*.005
	pitch=clampf(pitch+delta.y*.004,-1.05 if walking else .048,1.22 if walking else PI*.5)
	if not walking:orbit()

func scroll(up:bool)->void:
	zoom=clampf(zoom*(.89 if up else 1./.89),1.8 if walking else 3.,8. if walking else 31.)
	if not walking:orbit()

func _process(dt:float)->void:
	if minutes!=daylight.minutes:update_lights()
	if not walking:return
	if player.position.y< -3. or absf(player.position.x)>75. or absf(player.position.z)>75.:go(0)
	var p:=presentation.player_position()
	if player.is_on_floor() or player.smooth_step_active:floor_y=lerpf(floor_y,p.y,1.-exp(-16.*dt))
	follow(p,dt)
