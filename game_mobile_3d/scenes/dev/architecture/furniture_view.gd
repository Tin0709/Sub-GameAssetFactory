extends Node3D
## Draw only selected ranges. The presentation camera shares the Lab viewport.
const Jade=preload("jade_scale.gd")
const MODES=["Studio","Ánh sáng game","Albedo","Clay","Wireframe","UV Checker"]
const POSES={"Trước":[0,0],"Sau":[180,0],"Trái":[-90,0],"Phải":[90,0],"Trên":[0,90],"Dưới":[0,-90],"Góc ¾":[32,28]}
var s
var catalog
var world
var cam=Camera3D.new()
var neutral=Environment.new()
var lighting=DirectionalLight3D.new()
var saved_sun
static var shaders={}
var active={}
var solo=false
var auto=false
var mode=0
var component=""
var grid=false
var axes=false
var jade=false
var collision=false
var perspective=false
var angle=.56
var tilt=.49
var factor=1.
var offset=Vector2.ZERO
var focus
var span
var seat
var ground
var overlay
var revealed
var point
var extent=13.
var azimuth=.32
var elevation=1.12
var show_walls=false
var cut_front=false
var eye_view=false
var hover_id=""
var tint_selection=true

func setup(street,registry):
	s=street
	catalog=registry
	saved_sun=s.lab.lighting.sun.visible
	add_child(cam)
	cam.current=false
	s.view.make_current()
	neutral.background_mode=Environment.BG_COLOR
	neutral.background_color=Color("a4a5a6")
	neutral.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	neutral.ambient_light_color=Color("faf9f7")
	neutral.ambient_light_energy=.5
	neutral.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	add_child(lighting)
	lighting.hide()
	lighting.rotation_degrees=Vector3(-55,-37,0)
	lighting.light_energy=.89
	lighting.shadow_enabled=true
	lighting.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	lighting.shadow_bias=.044
	lighting.shadow_blur=2.65
	lighting.shadow_normal_bias=.29

func clear_world():
	if is_instance_valid(world):world.free()
	if is_instance_valid(revealed):revealed.free()
	if is_instance_valid(overlay):overlay.free()
	lighting.hide()
	s.visible=true
	s.lab.lighting.sun.visible=saved_sun
	s.view.make_current()
	hover_id=""

func select(r,close_up=true):
	active=r
	eye_view=false
	component=""
	s.residential=-1 if r.place in ["finch","alder"] else s.plan.homes.find(r.b)
	s.at_finch=r.place=="finch"
	s.review.pair=false
	s.review.shot=-1
	s.wide_area=false
	s.eyes=false
	s.lens=1
	s.inspect_lower=r.floor==1
	if close_up or point==null:reset()
	else:redraw_view()

# Use the visible side, independent of the mounting frame or mirrored wall.
func facing(item)->float:
	if item.id=="creek.hearth" and item.slot=="parlor":return PI
	if item.id=="creek.tissue":return PI*.5
	return 0.

func reset():
	eye_view=false
	if solo:
		angle=.56+facing(active)
		tilt=.49
		factor=1.
		offset=Vector2.ZERO
	else:
		azimuth=(active.b.global_basis*active.frame.basis).orthonormalized().get_euler().y+.29+facing(active)
		elevation=1.12
		match active.id:
			"creek.tissue":
				elevation=.68
				azimuth+=.49 if active.frame.origin.y<0. else -.49
			"creek.chair","creek.staff_table","creek.bowl","creek.offering","creek.hay":
				elevation=1.485
			"creek.planter","creek.bench","creek.lamp":
				azimuth+=PI
				elevation=1.31
			"creek.books":
				if str(active.slot).begins_with("archive"):elevation=.09
			"creek.hearth","creek.headstone","creek.mains":
				elevation=.64
		extent=clampf(active.bounds.size.length()*2.35,2.,16.)
		point=active.b.to_global(active.center)
	redraw_view()

# In alcoves and under low shelves a long orthographic ray crosses walls.
# Keep the orbit available. The eye preset uses the approach side of the
# selected fixture, relative to its own building and independent of lot yaw.
func approach(r):
	var c:Vector3=r.center
	match r.id:
		"creek.chair":
			if str(r.slot).begins_with("wait"):
				return c+r.frame.basis.orthonormalized()*Vector3(.43 if r.slot=="wait0" else -.43,.84,-1.51)
		"creek.swing":
			if r.slot=="yard":return c+Vector3(.68,.25,-3.32)
		"creek.hearth":
			if r.slot=="parlor":return c+Vector3(2.11,.84,-.52)
		"creek.tissue":return c+r.frame.basis.orthonormalized()*Vector3(.51,.21,.42)
		"creek.headstone":return c+(Vector3(.93,.46,1.08) if r.slot=="2-3" else Vector3(.21,.63,1.95))
		"creek.offering":return c+Vector3(1.22,.83,-1.31)
		"creek.reliefcot":return c+Vector3(-c.x,1.17,-.25)
		"creek.books":
			if str(r.slot).begins_with("archive"):return c+Vector3(1.11,.05,-.07)
		"creek.mains":return c+Vector3(.49,.62,-1.97)
		"creek.bench":
			if r.place=="house0":return c+Vector3(1.34,1.39,.25 if str(r.slot)=="1" else -.46)
		"creek.lamp":
			if r.slot=="pastor":return c+Vector3(-.43,.44,-1.43)
		"creek.planter":
			if r.slot=="lobby":return c+Vector3(-.97,.73,.21)
		"creek.cart":
			if r.slot=="story":return c+Vector3(-1.52,.95,-1.05)
		"creek.bivouac":return c+Vector3(1.27,1.53,2.15)
		"creek.strip_lamp":
			return c+Vector3(.23,-1.29,-1.14 if c.z>0. else .84)
		"creek.row_light","creek.ceiling":
			return c+Vector3(.29,-1.32,.84)
		"creek.hay":
			if r.floor==2:return c+Vector3(-.94,.86,2.4)
	return null

func context_camera():
	s.lens=1
	s.target=point
	s.orbit=azimuth
	s.pitch=elevation
	s.zoom=extent/s.Plans.SIZE[s.layout]
	s.covered=show_walls
	for roof in s.plan.roofs:roof.visible=show_walls
	if eye_view:
		var r=active
		var reach={"creek.bed":2.63,"creek.chest":1.05,"creek.computer":1.14,"creek.wc":1.23}.get(r.id,1.25)
		var pos=r.b.to_global(r.center+r.frame.basis.orthonormalized()*Basis(Vector3.UP,facing(r))*Vector3(.08,1.58-r.center.y+catalog.level_anchor(r.place,r.floor).y,reach))
		var approach_eye=approach(r)
		if approach_eye!=null:pos=r.b.to_global(approach_eye)
		var aim=Transform3D(Basis.IDENTITY,pos).looking_at(point,Vector3.UP)
		s.lens=2
		s.target=pos
		s.orbit=aim.basis.get_euler().y
		s.pitch=-aim.basis.get_euler().x
		s.zoom=clampf(extent/(active.bounds.size.length()*2.35),.45,1.32)
	s.frame_view()
	if cut_front and not eye_view:
		var reach=s.view.position.distance_to(point) if s.plan.campus_pad else 175.
		s.view.near=maxf(.08,reach-maxf(.44,active.bounds.size.length()*.58))

func material(src,style):
	var mat=src.duplicate()
	for k in ["flat_lod","cutaway"]:mat.set_shader_parameter(k,false)
	for k in ["upper_fade","canopy_reveal","reveal"]:mat.set_shader_parameter(k,0.)
	if style!=1:
		for k in ["use_spill","use_zones"]:mat.set_shader_parameter(k,false)
		mat.set_shader_parameter("night",0.)
	if style<=1:return mat
	if not shaders.has(style):
		var sh=Shader.new()
		var code=src.shader.code
		var output=""
		match style:
			2:output="ALBEDO=col; EMISSION=vec3(0.);"
			3:output="ALBEDO=vec3(.62); ROUGHNESS=.9; METALLIC=0.; EMISSION=vec3(0.);"
			4:output="ALBEDO=vec3(.025,.21,.23); EMISSION=vec3(.03,.07,.07);"
			5:output="ALBEDO=mix(vec3(.055,.14,.15),vec3(.76,.83,.75),mod(dot(floor(cell*64.),vec2(1.)),2.)); EMISSION=vec3(0.);"
			6,7:output="ALBEDO=vec3(.18,1.,.68); ALPHA="+(".09;" if style==6 else ".18;")
		var flags={2:"unshaded",3:"specular_disabled",4:"unshaded,wireframe",5:"unshaded",6:"unshaded,depth_draw_never",7:"unshaded,depth_draw_never,depth_test_disabled"}
		sh.code=code.left(code.rfind("}")).replace("specular_schlick_ggx",flags[style])+output+"}"
		shaders[style]=sh
	# Rebinding a shader can clear its uniform values, copy from the source explicitly.
	var props=mat
	mat=ShaderMaterial.new()
	mat.shader=shaders[style]
	for u in src.shader.get_shader_uniform_list():
		var value=props.get_shader_parameter(u.name)
		if value!=null:mat.set_shader_parameter(u.name,value)
	return mat

func assembly(r,style,parent):
	var cache={}
	var box
	var inverse=r.frame.affine_inverse()
	for bin in r.bins.values():
		if component!="" and solo and bin[5]!=component:continue
		var node=r.b.batch_nodes[bin[4]]
		var source=node.multimesh
		var mm=MultiMesh.new()
		mm.mesh=catalog.mesh_for(r.b,bin)
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.use_custom_data=true
		mm.instance_count=bin[1]-bin[0]
		for i in mm.instance_count:
			var k=bin[0]+i
			var t=source.get_instance_transform(k)
			mm.set_instance_transform(i,t)
			mm.set_instance_color(i,source.get_instance_color(k))
			mm.set_instance_custom_data(i,source.get_instance_custom_data(k))
			var a=inverse*t*catalog.UNIT
			box=a if box==null else box.merge(a)
		var draw=MultiMeshInstance3D.new()
		draw.multimesh=mm
		var src=node.material_override
		if not cache.has(src):cache[src]=material(src,style)
		draw.material_override=cache[src]
		if style>=6:draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(draw)
	for pane in r.glass:
		if style<6:
			var copy=MeshInstance3D.new()
			copy.mesh=pane.mesh
			copy.transform=pane.transform
			copy.material_override=pane.material_override
			parent.add_child(copy)
	return box

func guides(parent):
	var mesh=ImmediateMesh.new()
	var draw=MeshInstance3D.new()
	draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw.mesh=mesh
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.no_depth_test=collision
	mesh.surface_begin(Mesh.PRIMITIVE_LINES,mat)
	parent.add_child(draw)
	return mesh

func line(mesh,a,b,c):
	mesh.surface_set_color(Color(c))
	mesh.surface_add_vertex(a)
	mesh.surface_add_vertex(b)

func shapes(parent,r):
	if not collision or r.first==r.last:return
	var mesh=guides(parent)
	for i in range(r.first,r.last):
		var body=r.b.solid.get_child(i)
		if not body.shape is BoxShape3D:continue
		var a=AABB(-body.shape.size*.5,body.shape.size)
		for j in 8:
			for bit in [1,2,4]:
				if not j&bit:line(mesh,body.transform*a.get_endpoint(j),body.transform*a.get_endpoint(j|bit),"ffca46")
	mesh.surface_end()

func highlight(uid=""):
	if is_instance_valid(overlay):overlay.free()
	hover_id=uid
	var r=catalog.items.get(uid,active)
	overlay=Node3D.new()
	add_child(overlay)
	overlay.global_transform=r.b.global_transform
	if uid==active.uid:r=active
	if tint_selection and (uid!="" or not r.has("recipe")):assembly(r,7 if uid!="" else 6,overlay)
	shapes(overlay,r)

func redraw_view():
	clear_world()
	if not solo:
		context_camera()
		# Roof-mounted lights would otherwise be culled with the open roof.
		if not show_walls and active.id in ["creek.strip","creek.ceiling","creek.flood","creek.row_light","creek.strip_lamp"]:
			revealed=Node3D.new()
			add_child(revealed)
			revealed.global_transform=active.b.global_transform
			assembly(active,1,revealed)
		highlight()
		return
	s.visible=false
	s.lab.lighting.sun.visible=saved_sun and mode==1
	lighting.visible=mode!=1
	neutral.background_color=Color("354144") if mode==3 else Color("a4a5a6")
	cam.environment=s.view.environment if mode==1 else neutral
	cam.make_current()
	world=Node3D.new()
	add_child(world)
	world.global_transform=active.b.global_transform
	var box=assembly(active,mode,world)
	if active.has("recipe") and component=="":box=active.bounds
	shapes(world,active)
	seat=Node3D.new()
	world.add_child(seat)
	seat.transform=active.frame
	var base=box.get_center()
	base.y=box.position.y
	ground=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2.ONE*140
	ground.mesh=plane
	ground.position=base-Vector3.UP*.002
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("364345") if mode==3 else Color("838688")
	mat.roughness=1.
	ground.material_override=mat
	seat.add_child(ground)
	if grid or axes:
		var mesh=guides(seat)
		if grid:
			var step=.1 if box.size.length()<1 else .5
			for i in range(-12,13):
				for d in [Vector3.RIGHT,Vector3.BACK]:
					var p=base+d*step*i
					var v=d.cross(Vector3.UP)*step*12
					line(mesh,p-v,p+v,"737a7a" if i%5 else "505a5a")
		if axes:
			for i in 3:line(mesh,base,base+Basis.IDENTITY[i]*maxf(.18,box.size.length()*.7),["f75747","60d680","478cea"][i])
		mesh.surface_end()
	if jade:
		var actor=Jade.new()
		add_child(actor)
		if actor.prepare():
			actor.reparent(seat,false)
			actor.position=base+Vector3.RIGHT*(box.size.x*.5+.72)
			box=box.merge(AABB(actor.position-Vector3(.52,0,.37),Vector3(1.04,1.94,.74)))
	focus=seat.to_global(box.get_center())
	span=maxf(.045,box.size.length()*1.19)
	orbit()

func orbit():
	var axes_view=seat.global_basis*Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,-tilt)
	var size=span*factor
	var dist=maxf(2.,span*1.4)
	if perspective:dist=size*1.58
	# Fit the neutral rig's shadow texels to the sample, not an entire room.
	# The scene light used in Game mode keeps its own approved settings.
	# At grazing angles include the floor all the way to the top of the
	# orthographic frame. Avoid a horizontal clipping line behind the feet.
	var reach=maxf(size,span)*5.6
	if tilt>.015:
		var half_size=size*maxf(1.,cam.get_viewport().size.y/float(cam.get_viewport().size.x))
		var above=focus.y-ground.global_position.y+offset.y*size*cos(tilt)
		if not perspective:
			# The bottom ortho ray can otherwise start below the plane.
			dist=maxf(dist,minf(52.,(.55*half_size*cos(tilt)-above)/sin(tilt)))
			reach=maxf(reach,(above+.55*half_size*cos(tilt))/sin(tilt))
	var far_limit=110. if mode==1 else clampf(dist+reach,5.,110.)
	if perspective:cam.set_perspective(37.,.003,far_limit)
	else:cam.set_orthogonal(size,.003,far_limit)
	lighting.directional_shadow_max_distance=far_limit
	lighting.directional_shadow_pancake_size=clampf(span*1.8,1.5,20.)
	ground.visible=tilt>.015
	cam.global_transform=Transform3D(axes_view,focus+axes_view*Vector3(offset.x*size,offset.y*size,dist))

func move(delta,pan):
	if solo:
		if pan:offset+=Vector2(-delta.x,delta.y)/get_viewport().size.y
		else:
			angle-=delta.x*.008
			tilt=clampf(tilt+delta.y*.008,-PI*.5,PI*.5)
		orbit()
	else:
		if not pan:eye_view=false
		if pan:point+=(-s.view.basis.x*delta.x+s.view.basis.y*delta.y)*extent/get_viewport().size.y
		else:
			azimuth-=delta.x*.008
			elevation=clampf(elevation+delta.y*.008,.18,1.57)
		context_camera()

func zoom_by(value):
	if solo:
		factor=clampf(factor*value,.16,4.)
		orbit()
	else:
		extent=clampf(extent*value,.65,48.)
		context_camera()
