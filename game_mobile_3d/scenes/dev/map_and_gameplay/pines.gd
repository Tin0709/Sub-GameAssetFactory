extends "res://scenes/dev/first_morning/forest.gd"
const Layout = preload("layout.gd")
const Basin = preload("basin.gd")
var interior := 0
var groups_used := PackedInt32Array()
var planted: Array[Vector2] = []
var player_cue_transition:=Vector3.ZERO
var trunk_reveal:=0.
var cue_leaf_fill:=0.

func spruce_visible()->bool:return visible

func set_player_cue_weight(target:float,transition:Vector3,reveal:float,fill:float)->void:
	player_cue_transition=transition
	trunk_reveal=reveal
	cue_leaf_fill=fill
	canopy.set_shader_parameter("cue",Vector4(target,reveal,fill,transition.x*transition.z))

func populate(land:Basin, root:String) -> bool:
	var reader := Grove.new()
	var loaded := _read(root,reader)
	reader.free()
	if not loaded or meshes.size()!=5:
		return false
	# Only use the verified source meshes, preserving the embedded mesh transforms.
	var atlas: Texture2D=canopy.get_shader_parameter("atlas")
	canopy.shader=preload("pine.gdshader")
	canopy.set_shader_parameter("rim_height",Basin.RIM_HEIGHT)
	canopy.set_shader_parameter("atlas",atlas)
	if RenderingServer.get_rendering_device()!=null:
		# Keep bark out of the alpha mip chain. Both passes sample the same leaf half.
		var image:=atlas.get_image()
		var leaves:=image.get_region(Rect2i(0,0,image.get_width()/2,image.get_height()))
		leaves.fix_alpha_edges()
		if leaves.generate_mipmaps()==OK:
			canopy.set_shader_parameter("leaves",ImageTexture.create_from_image(leaves))
			canopy.set_shader_parameter("gap_rank",ImageTexture.create_from_image(Grove.small_leaf_gap_mask(leaves)))
			canopy.set_shader_parameter("filtered_atlas",true)
	var rng:=RandomNumberGenerator.new()
	rng.seed=25477
	var trunks := {}
	shade_map.resize(Valley.SIDE*Valley.SIDE)
	for i in Layout.FOREST.size():
		var first := count
		for j in 172:
			var r := Vector2(17-i%4,9+i%4)*sqrt(rng.randf())
			if j%4==1:r*=1.5
			var p:Vector2=Layout.FOREST[i]+(Vector2.from_angle(rng.randf()*TAU)*r).rotated(i*.73)
			if p.length()<Layout.CLEARING or land.outside(p)>0. or not _room(land,p):
				continue
			_place(land,trunks,rng,p,rng.randf_range(.57,1.02))
		groups_used.append(count-first)
	interior=count
	# Stagger sites along the irregular foothills, leaving the open loop clear.
	for j in range(-20,21):
		for i in range(-25,70 if land.include_town else 26):
			var p := Vector2(i*3.97+rng.randf_range(-1.4,1.4),j*3.97+rng.randf_range(-1.4,1.4))
			var d := land.outside(p)
			if land.on_paving(p):continue
			if d>15. or (d>=5.1 and d<7.4) or (d>8. and rng.randf()<.46):
				continue
			if (d==0. and land.outside(p+p.normalized()*rng.randf_range(1.,9.))==0.) or not _room(land,p):
				continue
			_place(land,trunks,rng,p,rng.randf_range(.72,1.17) if d<6. else rng.randf_range(.46,.78))
	if land.include_town:
		for p:Vector2 in land.Hollow.TREES:
			if _room(land,p):_place(land,trunks,rng,p,rng.randf_range(.53,.76))
	# Frame the clearing from the sunward edge. Keep the 16 m arena, trails
	# and the procedural sequence intact, including all existing trunk sites.
	for p in [Vector2(-15.32,5.57),Vector2(-16.3,.65)]:
		if p.length()>=Layout.CLEARING and _room(land,p):
			var variant:=4 if p.y>4. else 1
			_plant(land,sites,trunks,variant,p.x/Valley.B,p.y/Valley.B,1.06,1)
			planted.append(p)
	var cover:=Image.create_from_data(Valley.SIDE,Valley.SIDE,false,Image.FORMAT_R8,shade_map)
	land.surface.set_shader_parameter("tree_cover",ImageTexture.create_from_image(cover))
	# Retain the R8 footprint for the per-metre canopy field during setup.
	for key:Vector3i in sites:
		var mm := MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=meshes[key.z]
		mm.instance_count=sites[key].size()
		var box: AABB = offsets[key.z]*mm.mesh.get_aabb()
		for i in mm.instance_count:
			var tf:Transform3D=sites[key][i]
			mm.set_instance_transform(i,tf*offsets[key.z])
			var top := box.end.y*tf.basis.x.length()
			mm.set_instance_custom_data(i,Color(tf.origin.x,tf.origin.y,tf.origin.z,top))
		var batch:=MultiMeshInstance3D.new()
		batch.multimesh=mm
		batch.material_override=canopy
		batch.extra_cull_margin=.35
		# Include lowered foothill instances in the camera culling bounds.
		var bounds:=mm.get_aabb()
		var low:=bounds.get_center()
		low.y=0.
		batch.custom_aabb=bounds.expand(low)
		add_child(batch)
		batches[key]=batch
	return true

func _room(land:Basin,p:Vector2)->bool:
	for q in planted:
		if p.distance_squared_to(q)<14.44:
			return false
	for j in range(-3,4):
		for i in range(-3,4):
			if land.field[Valley.offset(p.x/Valley.B+i,p.y/Valley.B+j)+1]>90:
				return false
	return true

func _place(land:Basin,trunks:Dictionary,rng:RandomNumberGenerator,p:Vector2,factor:float)->void:
	var variant := rng.randi_range(0,3) if rng.randf()<.89 else 4
	_plant(land,sites,trunks,variant,p.x/Valley.B,p.y/Valley.B,factor,rng.randi()%4)
	planted.append(p)
