extends Node3D
const Mill=preload("res://scenes/dev/wilderness/windmill.gd")
const Meadow=preload("res://scenes/dev/wilderness/meadow.gd")
const Terrain=preload("res://scripts/world_map_distant_terrain.gd")
# UV0 of the upward faces in overworld_fidelity_v001, Grass block 1 and 2.
const GRASS_TOPS:=[Vector2i(832,656),Vector2i(912,656)]
const PATCH:=32
const BLOCKS:=768
const PanelUI=preload("res://scenes/dev/architecture/inspector.gd")
const PARTS:=["Toàn bộ","Chân tháp","Thân và mái","Cánh quạt"]
const FOCUS:=[Vector3(.0,4.17,1.48),Vector3(0,1.4,0),Vector3(0,5.7,0),Vector3(0,6.5,3.)]
const SPAN:=[12.6,7.25,9.65,9.6]
var lighting:=preload("res://scenes/dev/architecture/study_light.gd").new()
var mill:=Mill.new()
var ground:=MeshInstance3D.new()
var material:=ShaderMaterial.new()
var atlas:Texture2D
var panel:=PanelUI.new()
var geometry:Array[Array]=[]
var counts:=[0]
var mode:=0
var part:=0
var outdoors:=true
var sample:Dictionary={}
var match_tile:=false
var yaw:=-.74
var pitch:=.675
var size:=12.45
var shift:=Vector3.ZERO
var grass_ready:=false
@onready var camera:Camera3D=$Orbit

func _ready()->void:
	DisplayServer.window_set_title("Architecture Lab   /   01   •   Cối xay gió")
	if not mill.setup(false):
		mill.free()
		var notice:=Label.new()
		notice.text="Thiếu bộ cối xay PlainsA1 trong MD2 Research.\nKiểm tra MD2_RESEARCH_ROOT và các tệp tham chiếu."
		$Interface.add_child(notice)
		notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		panel.free()
		ground.free()
		set_process_unhandled_input(false)
		return
	add_child(mill)
	get_viewport().msaa_3d=Viewport.MSAA_4X
	RenderingServer.directional_shadow_atlas_set_size(4096,false)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	lighting.setup($Atmosphere,$Daylight)
	atlas=mill.surface.get_shader_parameter("atlas")
	material.shader=preload("res://scenes/dev/architecture/surface.gdshader")
	material.set_shader_parameter("atlas",atlas)
	for piece in mill.parts:
		piece.material_override=material
		var arrays:=piece.mesh.surface_get_arrays(0)
		geometry.append(arrays)
		counts.append(arrays[Mesh.ARRAY_VERTEX].size()/3)
		counts[0]+=counts.back()
	grass_ready=setup_ground()
	add_child(ground)
	var contact:=MeshInstance3D.new()
	contact.mesh=PlaneMesh.new()
	contact.mesh.size=Vector2(14,14)
	contact.position=Vector3(0,.009,0)
	contact.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shadow:=ShaderMaterial.new()
	shadow.shader=preload("res://scenes/dev/architecture/contact.gdshader")
	contact.material_override=shadow
	mill.get_node("Yard").add_child(contact)
	panel.lab=self
	$Interface.add_child(panel)
	get_viewport().size_changed.connect(view)
	reset()
	print("ARCHITECTURE triangles=",counts," profiles=",lighting.active," grass=",grass_ready)

# One flat surface. Each 16px repeat spans one mill block, with the grid
# anchored at the mill origin. Extract before mip generation to avoid bleed.
func setup_ground()->bool:
	ground.name="GrassFloor"
	ground.position=mill.position
	ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var plane:=PlaneMesh.new()
	plane.size=Vector2.ONE*BLOCKS*Meadow.BLOCK
	ground.mesh=plane
	var mat:=StandardMaterial3D.new()
	ground.material_override=mat
	mat.roughness=1.
	mat.metallic_specular=0.
	mat.albedo_color=Color("515955")
	var source:=Mill.private_source()
	var path:=source.root.path_join(Terrain.ROOT).path_join(Terrain.ATLAS_PATH)
	if not source.permitted(path) or not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=Terrain.ATLAS_SHA:
		push_warning("Grass floor unavailable: missing or changed private Overworld atlas.")
		return false
	var image:=Image.load_from_file(path)
	if not image or image.get_size()!=Vector2i(1024,1024):return false
	# The private Overworld meadow uses 82% primary turf. Keep the pattern
	# deterministic when switching parts, hour or zoom.
	var tile:=Image.create_empty(PATCH*16,PATCH*16,false,image.get_format())
	var rng:=RandomNumberGenerator.new()
	rng.seed=7202
	for z in PATCH:
		for x in PATCH:
			var corner:Vector2i=GRASS_TOPS[0 if rng.randf()<.82 else 1]
			tile.blit_rect(image,Rect2i(corner,Vector2i(16,16)),Vector2i(x,z)*16)
	tile.generate_mipmaps()
	mat.albedo_color=Color.WHITE
	mat.albedo_texture=ImageTexture.create_from_image(tile)
	mat.texture_repeat=true
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	mat.uv1_scale=Vector3(BLOCKS/PATCH,BLOCKS/PATCH,1.)
	return true

func reset()->void:
	mode=0
	outdoors=true
	mill.paused=true
	mill.fan.rotation.z=Mill.PHOTO_ANGLE
	lighting.set_phase(1)
	select(0)

func select(index:int)->void:
	part=index
	sample.clear()
	shift=Vector3.ZERO
	size=SPAN[part]
	yaw=-.26 if part==3 else -.74
	pitch=.18 if part==3 else .675 if part==0 else .44
	for i in mill.parts.size():mill.parts[i].visible=part==0 or i==part-1
	refresh()

func refresh()->void:
	var landscape:=outdoors and part==0
	ground.visible=landscape
	mill.get_node("Yard").visible=landscape
	material.set_shader_parameter("mode",mode)
	if sample.is_empty():match_tile=false
	material.set_shader_parameter("highlight",match_tile)
	lighting.set_display(landscape,mode!=1)
	view()
	panel.queue_redraw()

func view()->void:
	var basis:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-pitch)
	var centre:=mill.to_global(FOCUS[part])+shift
	var viewport:=get_viewport().get_visible_rect().size
	camera.size=size*maxf(1.,viewport.y*1.32/viewport.x)
	camera.global_transform=Transform3D(basis,centre+basis.z*14.-basis.y*size*.035)
	panel.queue_redraw()

func command(action:String)->void:
	match action:
		"reset":reset()
		"motion":
			mill.paused=not mill.paused
			if not mill.paused and sample.get("index",-1)==2:sample.clear()
		"yard":
			if part!=0:
				outdoors=true
				select(0)
			else:outdoors=not outdoors
		"hide":$Interface.visible=not $Interface.visible
		"close":sample.clear()
		"match":
			if not sample.is_empty():match_tile=not match_tile
		"material":mode=(mode+1)%4
		"light":lighting.next_phase()
		_:
			var index:=action.right(1).to_int()
			if action.begins_with("part"):select(index)
			if action.begins_with("time"):lighting.set_phase(index)
			if action.begins_with("mode"):mode=index
	refresh()

func _unhandled_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1,KEY_2,KEY_3,KEY_4:select(event.keycode-KEY_1)
			KEY_P,KEY_SPACE:command("motion")
			KEY_T:command("material")
			KEY_L:command("light")
			KEY_G:command("yard")
			KEY_H:command("hide")
			KEY_R:command("reset")
			KEY_ESCAPE:command("close")
			KEY_A:command("match")
	elif event is InputEventMouseMotion:
		if event.button_mask&MOUSE_BUTTON_MASK_RIGHT:
			yaw-=event.relative.x*.006
			pitch=clampf(pitch+event.relative.y*.005,.02 if part==0 and outdoors else -1.47,1.52)
			view()
		elif event.button_mask&MOUSE_BUTTON_MASK_MIDDLE:
			shift+=camera.basis*Vector3(-event.relative.x,event.relative.y,0)*camera.size/get_viewport().get_visible_rect().size.y
			view()
		elif $Interface.visible:panel.hover(event.position)
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				size=clampf(size*(.88 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1./.88),1.,21.)
				view()
			MOUSE_BUTTON_LEFT:
				if $Interface.visible and panel.press(event.position):return
				pick(event.position)

# The GPU uses a triangle list with original UV0. Query the same faces, including
# the animated rotor, without depending on physics proxies or baking a texture.
func pick(point:Vector2)->void:
	var origin:=camera.project_ray_origin(point)
	var direction:=camera.project_ray_normal(point)
	sample.clear()
	var nearest:=INF
	for i in mill.parts.size():
		var piece:=mill.parts[i]
		if not piece.visible:continue
		var inverse:=piece.global_transform.affine_inverse()
		var start:=inverse*origin
		var ray:=inverse.basis*direction
		var v:PackedVector3Array=geometry[i][Mesh.ARRAY_VERTEX]
		var uv:PackedVector2Array=geometry[i][Mesh.ARRAY_TEX_UV]
		for j in range(0,v.size(),3):
			var hit:Variant=Geometry3D.ray_intersects_triangle(start,ray,v[j],v[j+1],v[j+2])
			if hit==null:continue
			var dist:=start.distance_squared_to(hit)
			if dist>=nearest:continue
			nearest=dist
			var bary:=Geometry3D.get_triangle_barycentric_coords(hit,v[j],v[j+1],v[j+2])
			var lower:=uv[j].min(uv[j+1]).min(uv[j+2])
			var upper:=uv[j].max(uv[j+1]).max(uv[j+2])
			var inset:=((upper-lower)*.25).min(Vector2.ONE*(.20/128.))
			var texel:=(uv[j]*bary.x+uv[j+1]*bary.y+uv[j+2]*bary.z).clamp(lower+inset,upper-inset).posmod(1.)*128.
			var area:=(v[j+1]-v[j]).cross(v[j+2]-v[j]).length()
			var uv_area:=absf((uv[j+1]-uv[j]).cross(uv[j+2]-uv[j]))
			sample={"index":i,"triangle":j/3,"position":Vector3(hit),"pixel":texel.floor(),
				"density":128.*sqrt(uv_area/maxf(area,.0000001)),"uv":uv.slice(j,j+3),"face":v.slice(j,j+3)}
	if not sample.is_empty():
		mill.paused=true
		$Interface.show()
		material.set_shader_parameter("tile_index",(sample.pixel/16.).floor())
	refresh()
