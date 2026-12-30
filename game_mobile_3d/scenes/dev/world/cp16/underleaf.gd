extends RefCounted
## Reshape settled woodland understory, never the RNG stream, tree stands
## or authored gardens. Reuse only batches already present on this page.
var enabled := false
var pages := {}
var shapes := {}
var cast_shadows := "cp16-flat-laurel" not in OS.get_cmdline_user_args()

func register(viewer, key: Vector2i, cards: Dictionary, terrain, pixels: PackedByteArray,
		stride: int, label: int) -> PackedByteArray:
	if not terrain or not terrain.compact_world or not terrain.near.has(key):return pixels
	var first: int = viewer.shrub_start
	if not cards.has(first) and not cards.has(first+1):return pixels
	if not pages.has(key):
		var patch := _compose(viewer,key,cards,terrain,first)
		if patch.is_empty():return pixels
		pages[key]=patch
		if enabled:_upload(patch)
	# The art switch can refresh grass and flowers on a resident page.
	# Keep that fresh contact layer, never a copy of the whole grass buffer.
	var page: Dictionary = pages[key]
	page.ground=pixels
	page.stride=stride
	page.label=label
	return _contacts(viewer,key,page) if enabled else pixels

func _compose(viewer, key: Vector2i, cards: Dictionary, terrain, first: int) -> Dictionary:
	var batches := {}
	var sprigs := []
	for child in terrain.near[key].get_children():
		if not child is MultiMeshInstance3D or not child.multimesh:continue
		var kind: int = viewer._meshes.find(child.multimesh.mesh)
		if kind!=first and kind!=first+1 and not viewer.is_fern(kind):continue
		if cards.has(kind) and child.multimesh.instance_count*16==cards[kind].size():
			batches[kind]=child.multimesh
			if cast_shadows and shapes.has(kind):sprigs.append([child,child.cast_shadow])
	var base := {}
	var trial := {}
	var sites: Array[Vector4i] = []
	for kind in [first,first+1]:
		if not batches.has(kind):continue
		var buf: PackedFloat32Array = cards[kind]
		base[kind]=buf
		trial[kind]=PackedFloat32Array()
		var pivot: Vector3 = viewer._bounds[kind].get_center()
		for i in range(0,buf.size(),16):
			var x := floori(buf[i+3]+buf[i]*pivot.x+buf[i+2]*pivot.z)
			var z := floori(buf[i+11]+buf[i+8]*pivot.x+buf[i+10]*pivot.z)
			if terrain.kind(x,z)!=1:
				trial[kind].append_array(buf.slice(i,i+16))
				continue
			# Rank independently of species. The first shrub wins ties when
			# sites are settled, so processing it first would bias every group.
			var bits := hash(Vector2i(z+383,x-227))&0x7fffffff
			sites.append(Vector4i(bits,x,z,kind))
	# Even a bank-only page uses the same pair of shrub meshes. Only
	# woodland sites are ranked or converted to ferns.
	if sites.is_empty() and (shapes.is_empty() or base.is_empty()):return {}
	sites.sort_custom(func(a:Vector4i,b:Vector4i):return a.x<b.x)
	var clusters := {}
	var lowered := PackedInt32Array()
	var laurel := not shapes.is_empty()
	var radius := 9 if laurel else 7
	for site in sites:
		var bits := site.x
		var pos := Vector2i(site.y,site.z)
		var local := pos-key
		var bin := local/radius
		var closest := radius*radius+1
		var neighbour := -1
		var heading := -1
		var nearby := 0
		for dz in range(-1,2):
			for dx in range(-1,2):
				var bucket := bin+Vector2i(dx,dz)
				if not clusters.has(bucket):continue
				for other: Vector4i in clusters[bucket]:
					var d := pos.distance_squared_to(Vector2i(other.x,other.z))
					if d<=64:nearby+=1
					if d<closest:
						closest=d
						neighbour=other.y
						heading=other.w
		var root := Vector3(pos.x+.5,terrain.ground(pos.x,pos.y),pos.y+.5)
		var turn := (bits>>8)&3
		var yaw := float(turn)*PI*.5
		# Open short sightlines in crowded stands. Retain occasional pairs
		# and leave isolated bushes at their full authored block scale.
		var chance := 82 if closest<=17 else 54 if closest<=29 else 24 if closest<=45 else 0
		# Break long runs of equally spaced shoulders in clearings. Only
		# dense woodland groups give way to another existing fern.
		if laurel and nearby>0:
			chance=mini(90,chance+(13 if closest<=45 else 19)+mini(22,11*(nearby-1)))
		if bits%100<chance:
			var fern: int = viewer.broad_fern if bits&1024 else viewer.short_fern
			if not batches.has(fern):fern=viewer.short_fern if batches.has(viewer.short_fern) else viewer.fern_index
			if batches.has(fern):
				if not base.has(fern):
					base[fern]=cards[fern]
					trial[fern]=cards[fern].duplicate()
				var width := 1.91 if fern==viewer.broad_fern else 1.31 if fern==viewer.short_fern else .78
				viewer.plant_fern(trial,fern,root,yaw,width)
				lowered.append(local.x+50*local.y)
				continue
		var kind := site.w
		var alternate := first+1 if kind==first else first
		if neighbour==kind and batches.has(alternate):kind=alternate
		if laurel and turn==heading:
			turn=(turn+1+((bits>>17)%3))&3
			yaw=float(turn)*PI*.5
		var box: AABB = viewer._bounds[kind]
		var size: Vector2 = Vector2(maxf(box.size.x,box.size.z),box.size.y)*viewer.cover_profile.shrub_block
		viewer._layout._add_patch(trial[kind],box,root-Vector3.UP*.025,yaw,size,float(bits&255)*PI/256.,0.)
		if not clusters.has(bin):clusters[bin]=[]
		clusters[bin].append(Vector4i(pos.x,kind,pos.y,turn))
	return {"base":base,"trial":trial,"batches":batches,"lowered":lowered,"sprigs":sprigs}

func _contacts(viewer, key: Vector2i, page: Dictionary) -> PackedByteArray:
	var pixels: PackedByteArray = page.ground.duplicate()
	var stride: int = page.stride
	for at in page.lowered:
		# Block planting reserved exactly these nine empty cells. Release
		# the old crown and stamp one centred fern at (8/16,8/16).
		for row in [-50,0,50]:
			for col in [-1,0,1]:
				var slot: int = stride*(at+row+col)
				pixels[slot]=0
				pixels[slot+1]=0
		pixels[at*stride]=0x88
		pixels[at*stride+1]=page.label
	for kind in page.trial:
		if not viewer.is_fern(kind):
			viewer.imprint_shrub(pixels,stride,key,page.trial[kind],kind,page.label)
	return pixels

func _upload(page: Dictionary) -> void:
	for pair in page.sprigs:
		if is_instance_valid(pair[0]):
			pair[0].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled else pair[1]
	var cards: Dictionary = page.trial if enabled else page.base
	for kind in cards:
		var mm: MultiMesh = page.batches[kind]
		var buffer: PackedFloat32Array = cards[kind]
		if shapes.has(kind):mm.mesh=shapes[kind][int(enabled)]
		if mm.instance_count*16!=buffer.size():mm.instance_count=buffer.size()/16
		if not buffer.is_empty():mm.buffer=buffer

func set_enabled(viewer, value: bool) -> void:
	if enabled==value:return
	enabled=value
	# Newly streamed pages must use the same mesh as resident batches.
	# Preserve the surveyed root pivot and block scale for both designs.
	for kind in shapes:viewer._meshes[kind]=shapes[kind][int(enabled)]
	for key: Vector2i in pages:
		var page: Dictionary = pages[key]
		_upload(page)
		var pixels: PackedByteArray = _contacts(viewer,key,page) if enabled else page.ground
		var layer := posmod(key.x/50,7)+7*posmod(key.y/50,7)
		viewer.tuft_map.update_layer(Image.create_from_data(50,50,false,viewer.empty_bed.get_format(),pixels),layer)
