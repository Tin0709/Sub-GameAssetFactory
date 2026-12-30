extends RefCounted
## Orchard-only art switch. The 50 m canopy streamer owns node lifetime.
## Never edit the survey, near/far handoff, root transforms or trunk bodies.
const Crown = preload("orchard_crown.gd")
const FloorBeds = preload("orchard_floor.gd")
const Grove = preload("../grove.gd")
var _flora
var _enabled := false
var _roots := {}
var _tiles := {}
var _rows := {}
var _live := {}

func bind(w) -> void:
	clear()
	if not w.compact or w.mode!="World" or not w.street.plan.crops: return
	_flora = w.valley.flora
	for root: Vector3 in w.street.plan.crops.orchards:
		var key := Vector2i(floori(root.x/50.),floori(root.z/50.))*50
		if not _tiles.has(key): _tiles[key] = []
		_tiles[key].append(root)
		_roots[root] = true

func set_enabled(on: bool) -> void:
	if on==_enabled or not is_instance_valid(_flora): return
	_enabled = on
	if not on:
		for entry in _live.values(): _restore(entry)
		_live.clear()
		return
	if _rows.is_empty(): _prepare()
	_refresh()

func clear() -> void:
	set_enabled(false)
	_enabled = false
	_flora = null
	_tiles.clear()
	_roots.clear()
	_rows.clear()
	_live.clear()

func frame(_w) -> void:
	if _enabled: _refresh()

func _refresh() -> void:
	for key in _rows:
		# Match the terrain's 139 m arrival / 164 m release band.
		# The original single batch per species remains intact farther out.
		var ground = _flora.map.near.get(key)
		var cluster = _flora.active.get(key) if is_instance_valid(ground) else null
		if _live.has(key):
			var installed = _live[key]
			if is_instance_valid(cluster) and installed.cluster==cluster and installed.ground==ground: continue
			_restore(installed)
			_live.erase(key)
		if is_instance_valid(cluster): _install(key,cluster,ground)

func _prepare() -> void:
	# Private mesh builder keeps the live grove's SurfaceTool and RNG intact.
	var maker := Grove.new()
	maker.map = _flora.map
	maker.orchard_flare = _flora.orchard_flare
	maker.bark_pass = true
	var shapes := {}
	for kind in [8,9]:
		shapes[kind] = []
		for index in 2:
			var crown := Crown.new()
			crown.profile = index
			var mesh := crown.build(maker,kind)
			mesh.surface_set_material(0,_flora.canopy_mat)
			shapes[kind].append(mesh)
	# The display-only overview is normally adopted by Grove.setup().
	maker.overview.free()
	maker.free()
	var floor_beds := FloorBeds.new()
	floor_beds.build(_flora.map)
	for key in _tiles:
		var batches := {}
		for kind in [8,9]:
			var points: Array = _flora.catalog[key].get(kind,[])
			if points.is_empty(): continue
			var groups := [[],[],[]]
			for tr: Transform3D in points:
				var p := tr.origin
				var bits := hash(Vector2i(floori(p.x),floori(p.z)))
				var shape := posmod(bits,3) if _roots.has(p) else 0
				groups[shape].append(tr)
			var sets := []
			for n in 3:
				if groups[n].is_empty(): continue
				var mesh: Mesh = _flora.variants[kind] if n==0 else shapes[kind][n-1]
				sets.append(_stand(mesh,groups[n],kind==8))
			batches[kind] = sets
		_rows[key] = {"batches":batches,"beds":floor_beds.beds(_tiles[key])}

func _stand(mesh: Mesh, points: Array, apple: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.use_custom_data = true
	mm.use_colors = apple
	mm.instance_count = points.size()
	# The buried root is below local Y=0. Only the crown above ground
	# belongs in the camera's clearance calculation.
	var top := mesh.get_aabb().end.y
	for i in points.size():
		var tr: Transform3D = points[i]
		var p := tr.origin
		mm.set_instance_transform(i,tr)
		mm.set_instance_custom_data(i,Color(p.x,p.y,p.z,top*tr.basis.y.length()))
		if apple:
			var sunlit := hash(Vector2i(floori(p.x),floori(p.z)))%5==0 and _roots.has(p)
			mm.set_instance_color(i,Color(1.19,1.015,.79) if sunlit else Color.WHITE)
	return mm

func _install(key: Vector2i, cluster: Node3D, ground: Node3D) -> void:
	var entry := {"cluster":cluster,"ground":ground,"source":[],"extra":[]}
	var page: Dictionary = _rows[key]
	for node in cluster.get_children():
		if not node is MultiMeshInstance3D or not node.multimesh: continue
		var kind: int = _flora.variants.find(node.multimesh.mesh)
		if not page.batches.has(kind): continue
		var sets: Array = page.batches[kind]
		entry.source.append([node,node.multimesh])
		node.multimesh = sets[0]
		for j in range(1,sets.size()):
			var other := MultiMeshInstance3D.new()
			other.multimesh = sets[j]
			other.cast_shadow = node.cast_shadow
			other.extra_cull_margin = node.extra_cull_margin
			other.visibility_range_end = node.visibility_range_end
			other.visibility_range_end_margin = node.visibility_range_end_margin
			cluster.add_child(other)
			entry.extra.append(other)
	for mm in page.beds:
		if not mm: continue
		var understory := MultiMeshInstance3D.new()
		understory.multimesh = mm
		understory.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		understory.visibility_range_end = 96.
		understory.extra_cull_margin = .35
		understory.visible = _flora.map.nature_layer==0
		ground.add_child(understory)
		entry.extra.append(understory)
	_live[key] = entry

func _restore(entry: Dictionary) -> void:
	for pair in entry.source:
		if is_instance_valid(pair[0]): pair[0].multimesh = pair[1]
	for node in entry.extra:
		if is_instance_valid(node): node.free()
