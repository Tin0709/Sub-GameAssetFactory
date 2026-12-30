extends RefCounted
## Slate Run. Swap only the display batches of the surveyed outcrops.
## Grove still owns the roots, quarter turns, support tests and bodies.
const Quarry = preload("quarry.gd")
const OUTCROP := 7
const ROOT := -2.48
const TOE := -2.13
const BED := [Vector2(-.5,-.36),Vector2(-.31,-.5),Vector2(.39,-.5),Vector2(.5,-.24),
	Vector2(.5,.36),Vector2(.32,.5),Vector2(-.42,.5),Vector2(-.5,.41)]
var _flora
var _enabled := false
var _skirts := false
var _packed := false
var _pages := {}
var _live := {}

func bind(w) -> void:
	clear()
	_packed = "cp16-skirt-rock" not in w.args and "cp16-talus" not in w.args
	_skirts = _packed or "cp16-skirt-rock" in w.args
	# The older view tests may call behind_crown with a per-rock origin.
	# Stone view 3+ clears by world position. The CP15 window is also
	# position-only, so there is no runtime camera-distance handoff.
	for i in 3:
		if "cp16-stone-%d"%i in w.args:_packed=false
	if not w.compact or w.mode!="World" or "cp16-no-talus" in w.args:return
	if not w.valley.flora.fit_ledge or "--cp16-old-quarry" in w.args:return
	_flora = w.valley.flora
	_prepare(w.valley)

func set_enabled(on:bool) -> void:
	if on==_enabled or _pages.is_empty():return
	_enabled = on
	if on:
		frame(null)
	else:
		for entry in _live.values():_restore(entry)
		_live.clear()

func clear() -> void:
	set_enabled(false)
	_pages.clear()
	_flora = null
	_skirts = false
	_packed = false

# Use the flooded quarry's actual shoreline and the 56 m apron in
# cp14/bake_land.py. Bedrock hills beyond the pit keep their old rocks.
func _shore(v) -> PackedVector2Array:
	for polygon in v.layout.water.coordinates:
		var line := PackedVector2Array()
		var middle := Vector2.ZERO
		for point in polygon[0]:
			var p := Vector2(point[0],point[1])+Vector2(v.offset)
			line.append(p)
			middle += p
		if line.size()>2 and Quarry.PIT.has_point(middle/line.size()):return line
	return PackedVector2Array()

func _in_pit(v,p:Vector2,shore:PackedVector2Array) -> bool:
	if not Quarry.PIT.has_point(p) or v.kind(p.x,p.y)!=15:return false
	var index:int = v.index(p.x,p.y)
	if not is_nan(v.deck[index]) or not is_nan(v.water_height[index]):return false
	for j in range(1,shore.size()):
		var nearest := Geometry2D.get_closest_point_to_segment(p,shore[j-1],shore[j])
		if p.distance_squared_to(nearest)<56.*56.:return true
	return false

# Seed the first fracture in a seam, then keep identical profiles apart.
# Work in survey order across page boundaries, independent of streaming.
func _profile(p:Vector2,earlier:Array[Vector3]) -> int:
	var pick := posmod(hash(Vector2i(p.floor())),3)
	var gap := Vector3(81.,81.,81.)
	for q in earlier:
		var index := int(q.y)
		gap[index] = minf(gap[index],p.distance_squared_to(Vector2(q.x,q.z)))
	for i in 3:
		if gap[i]>gap[pick]:pick=i
	earlier.append(Vector3(p.x,pick,p.y))
	return pick

# A low flake at the downhill end of an exposed bed. Local +Z points
# out of the foot. Keep the back of the flake embedded and check the
# whole support against the actual tread before accepting any corner.
func _skirt(v,tr:Transform3D,rows:Array) -> void:
	var p := Vector2(tr.origin.x,tr.origin.z)
	var seed_bits := hash(Vector2i(p.floor()))
	var size := tr.basis.x.length()
	var best := 0.
	var chosen := Transform3D.IDENTITY
	for j in 8:
		# On narrow steps, try a small chip under the main body instead
		# of letting the outer end project unsupported past the riser.
		if j==4 and best>0.:break
		var narrow := j>=4
		var k:int = (j+seed_bits)&3
		var axis := tr.basis.z if (k&1)==0 else tr.basis.x
		var out := Vector2(axis.x,axis.z).normalized().round()*(1. if k<2 else -1.)
		var across := Vector2(out.y,-out.x)
		var reach:float = [.965,1.37,.965,1.193][k]
		# The offset spur is on the right, towards local +Z.
		var drift := -.38 if k==1 else .32*float((seed_bits>>3)&15)/15.-.16
		var edge := p+(out*reach+across*drift)*size
		if narrow:
			var extent := size*(1.117 if k==1 else reach)
			if extent>1.37:continue
			edge = p+out*minf(extent,1.21)+across*(.21 if k==1 else .02)
		var tread := edge+out*.14
		var y:float = v.ground(tread.x,tread.y)
		var drop := tr.origin.y+.15-y
		if drop<.45 or (drop<.95 and size<.81):continue
		var score := drop+float((seed_bits>>(8+4*k))&15)*.012
		if score<=best:continue
		var width := clampf(size*(.82+.36*float((seed_bits>>5)&31)/31.),.72,1.32)
		var depth := .72+.34*float((seed_bits>>13)&31)/31.
		if narrow:
			width = .68+.14*float((seed_bits>>5)&31)/31.
			depth = .59+.06*float((seed_bits>>13)&31)/31.
		var safe := true
		for u in [-.62,0.,.58]:
			for d in [-.24,.43]:
				var q := edge+across*(float(u)*width)+out*(float(d)*depth)
				var index:int = v.index(q.x,q.y)
				if v.land[3*index] not in [15,5] or v.plot_index[index] or not is_nan(v.deck[index]) or not is_nan(v.water_height[index]):
					safe = false
					break
				var ground:float = v.top[index]
				if ground<y or (d>0. and ground>y):
					safe = false
					break
			if not safe:break
		if not safe:continue
		var height := .73+.27*float((seed_bits>>19)&31)/31.
		var basis := Basis(Vector3(across.x,0.,across.y),Vector3.UP,Vector3(out.x,0.,out.y))
		chosen = Transform3D(basis.scaled_local(Vector3(width,height,depth)),Vector3(edge.x,y,edge.y))
		best = score
	if best>0.:rows.append(chosen)

func _prepare(v) -> void:
	var shore := _shore(v)
	if shore.is_empty():return
	var shapes:Array[Mesh] = [null,null,null,_flora.variants[OUTCROP],null]
	var templates := {}
	for slot:int in [0,1,2,4]:
		if slot==4 and not _skirts:continue
		var tool := _profile_mesh(3 if slot==4 else slot)
		if _packed:
			# Capture the indexed arrays before any GPU upload.
			templates[slot] = tool.commit_to_arrays()
		else:
			shapes[slot] = tool.commit()
			shapes[slot].surface_set_material(0,_flora.mat)
	var earlier:Array[Vector3] = []
	var keys:Array = _flora.outcrops.keys()
	keys.sort()
	for key:Vector2i in keys:
		if not Quarry.PIT.intersects(Rect2(Vector2(key),Vector2(50.,50.))):continue
		var roots:Array = _flora.outcrops[key]
		var rows := [[],[],[],[]]
		if _skirts:rows.append([])
		for tr:Transform3D in roots:
			var p := Vector2(tr.origin.x,tr.origin.z)
			var slot := _profile(p,earlier) if _in_pit(v,p,shore) else 3
			rows[slot].append(tr)
			if _skirts and slot!=3:_skirt(v,tr,rows[4])
		if rows[3].size()==roots.size():continue
		var batches:Array[MultiMesh] = []
		if _packed:batches.append(_pack_page(key,rows,templates))
		for i in rows.size():
			# Old stones (slot 3) still displace their cap from the
			# original instance transform in foliage.gdshaderinc.
			if rows[i].is_empty() or (_packed and i!=3):continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = shapes[i]
			mm.use_colors = i!=3
			mm.instance_count = rows[i].size()
			for j in mm.instance_count:
				var tr:Transform3D = rows[i][j]
				mm.set_instance_transform(j,tr)
				if i!=3:mm.set_instance_color(j,_vein(tr.origin))
			batches.append(mm)
		_pages[key] = batches

func _vein(p:Vector3) -> Color:
	var vein := Vector2i((Vector2(p.x,p.z)/18.).floor())
	return Color(.83,.92,1.).lerp(Color(1.,.96,.81),float(hash(vein)&255)/255.)

# One shared-material surface per page. Keep the vertices close to
# zero, then supply the page translation on the single remaining instance.
func _pack_page(key:Vector2i,rows:Array,templates:Dictionary) -> MultiMesh:
	var page := Transform3D(Basis.IDENTITY,Vector3(key.x+25.,0.,key.y+25.))
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	var triangles := PackedInt32Array()
	for slot:int in templates:
		if rows[slot].is_empty():continue
		var source:Array = templates[slot]
		var src_points:PackedVector3Array = source[Mesh.ARRAY_VERTEX]
		var src_normals:PackedVector3Array = source[Mesh.ARRAY_NORMAL]
		var src_colors:PackedColorArray = source[Mesh.ARRAY_COLOR]
		var src_uv:PackedVector2Array = source[Mesh.ARRAY_TEX_UV]
		var src_indices:PackedInt32Array = source[Mesh.ARRAY_INDEX]
		for tr:Transform3D in rows[slot]:
			var offset := points.size()
			var local := Transform3D(tr.basis,tr.origin-page.origin)
			var tint := _vein(tr.origin)
			points.append_array(local*src_points)
			uv.append_array(src_uv)
			# Match the material's normalize(mat3(MODEL_MATRIX)*NORMAL)
			# including the nonuniform depth scale on the low flakes.
			for j in src_points.size():
				normals.append((tr.basis*src_normals[j]).normalized())
				colors.append(src_colors[j]*tint)
			for index in src_indices:triangles.append(offset+index)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,_flora.mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = 1
	mm.set_instance_transform(0,page)
	# The streamer's MultiMesh node is at the world origin. Its bounds
	# must include this translation, unlike the ArrayMesh's local box.
	mm.custom_aabb = page*mesh.get_aabb()
	return mm

func frame(_w) -> void:
	if not _enabled or not is_instance_valid(_flora):return
	for key in _pages:
		var cluster = _flora.active.get(key)
		if _live.has(key):
			var entry:Dictionary = _live[key]
			if is_instance_valid(cluster) and is_instance_valid(entry.node) and entry.cluster==cluster:continue
			_restore(entry)
			_live.erase(key)
		if is_instance_valid(cluster):_install(key,cluster)

func _install(key:Vector2i,cluster:Node3D) -> void:
	var batches:Array = _pages[key]
	for node in cluster.get_children():
		if not node is MultiMeshInstance3D or not node.multimesh:continue
		if node.multimesh.mesh!=_flora.variants[OUTCROP]:continue
		if node.multimesh.instance_count!=_flora.outcrops[key].size():continue
		var entry := {"cluster":cluster,"node":node,"source":node.multimesh,"first":batches[0],"extra":[]}
		node.multimesh = batches[0]
		# Any unmerged batches inherit the grove's visibility settings.
		for i in range(1,batches.size()):
			var other := MultiMeshInstance3D.new()
			other.multimesh = batches[i]
			other.cast_shadow = node.cast_shadow
			other.layers = node.layers
			other.extra_cull_margin = node.extra_cull_margin
			other.visibility_range_end = node.visibility_range_end
			other.visibility_range_end_margin = node.visibility_range_end_margin
			cluster.add_child(other)
			entry.extra.append(other)
		_live[key] = entry
		return

func _restore(entry:Dictionary) -> void:
	if is_instance_valid(entry.node) and entry.node.multimesh==entry.first:
		entry.node.multimesh = entry.source
	for node in entry.extra:
		if is_instance_valid(node):node.free()

func _profile_mesh(profile:int) -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Persistent slate tag, with no automatic displacement of the split.
	st.set_uv(Vector2(-.75,0.))
	match profile:
		0:
			# Two unequal leaves parted along a deep, tapering saw cut.
			_cut(st,ROOT,.55,Vector2(.02,-.08),"726965","766f60",[
				Vector2(-1.16,-.58),Vector2(-.69,-.93),Vector2(.77,-.93),Vector2(1.08,-.45),
				Vector2(1.08,.38),Vector2(.42,.86),Vector2(-.98,.86),Vector2(-1.16,.68)])
			_cut(st,TOE,.45,Vector2(.02,-.19),"756d65","898374",[
				Vector2(.34,.11),Vector2(.57,-.12),Vector2(1.14,-.12),Vector2(1.32,.07),
				Vector2(1.32,.68),Vector2(1.04,.86),Vector2(.44,.86),Vector2(.34,.65)])
			_cut(st,.18,1.30,Vector2(.34,-.14) if _skirts else Vector2(.13,-.06),"827870","a09687",[
				Vector2(-1.11,-.55),Vector2(-.73,-.85),Vector2(-.07,-.85),Vector2(-.07,.26),
				Vector2(-.25,.74),Vector2(-.91,.74),Vector2(-1.11,.53)])
			_cut(st,.15,.84 if _skirts else 1.06,Vector2(-.22,.04),"706b65","898773",[
				Vector2(.015,-.76),Vector2(.79,-.76),Vector2(1.02,-.37),Vector2(1.02,.21),
				Vector2(.53,.66),Vector2(-.08,.66),Vector2(.015,.21)])
		1:
			# Full-height shear exposed on the back wall. One long
			# dipping plane falls into a broken shelf on the near face.
			_cut(st,ROOT,1.30,Vector2(-.26,-.09),"776f6c","988e85",[
				Vector2(-1.14,-.48),Vector2(-.79,-.89),Vector2(.73,-.89),Vector2(1.03,-.45),
				Vector2(1.03,.07),Vector2(.34,.14),Vector2(-.74,.49),Vector2(-1.14,.49)])
			_cut(st,TOE,.54,Vector2(-.11,-.14),"6f6661","918876",[
				Vector2(.36,.01),Vector2(.62,-.14),Vector2(1.19,-.14),Vector2(1.33,.21),
				Vector2(1.33,.72),Vector2(1.11,.91),Vector2(.45,.91),Vector2(.36,.74)])
			_cut(st,-.08,.84,Vector2(.20,-.14),"817872","938a74",[
				Vector2(-1.09,.48),Vector2(-.59,.30),Vector2(.29,.11),Vector2(.65,.11),
				Vector2(.65,.55),Vector2(.35,.90),Vector2(-.88,.90),Vector2(-1.09,.75)])
		2:
			# Transverse rib with a low, snapped end and an exposed
			# stepped toe. The narrow ridge runs across the first split.
			_cut(st,ROOT,.76,Vector2(-.06,.12),"79716a","948d78",[
				Vector2(-1.15,-.54),Vector2(-.61,-.92),Vector2(.67,-.92),Vector2(1.05,-.46),
				Vector2(1.05,.23),Vector2(.23,.92),Vector2(-.95,.92),Vector2(-1.15,.61)])
			_cut(st,TOE,.89,Vector2(-.23,-.05),"726962","90877d",[
				Vector2(.32,.28),Vector2(.54,-.08),Vector2(1.16,-.08),Vector2(1.31,.22),
				Vector2(1.31,.53),Vector2(.89,.88),Vector2(.46,.88),Vector2(.32,.69)])
			_cut(st,.26,1.30,Vector2(.30,-.12) if _skirts else Vector2(.08,-.12),"887d71","aa9d88",[
				Vector2(-1.12,-.14),Vector2(-.78,-.37),Vector2(.87,-.37),Vector2(.96,-.22),
				Vector2(.71,.21),Vector2(-.61,.21),Vector2(-1.12,.04)])
			_cut(st,.41,.86 if _skirts else .99,Vector2(-.11,-.14),"6e6863","8a8278",[
				Vector2(-.97,.30),Vector2(.03,.30),Vector2(.28,.48),
				Vector2(.05,.71),Vector2(-.73,.71),Vector2(-.97,.59)])
		3:
			# An attached pair, no freestanding obstacles. Highest point
			# 28 cm, split outer tip drops almost flush with the soil.
			_cut(st,-.125,.28,Vector2(-.07,-.18),"685f5e","897e72",[
				Vector2(-.62,-.24),Vector2(.28,-.24),Vector2(.28,.11),
				Vector2(-.05,.38),Vector2(-.45,.38),Vector2(-.62,.19)])
			_cut(st,-.09,.17,Vector2(-.1,-.12),"74685e","857c6f",[
				Vector2(.19,-.17),Vector2(.58,-.17),Vector2(.58,.16),
				Vector2(.41,.43),Vector2(.02,.43),Vector2(.02,.24)])
	st.index()
	return st

# Keep both original Ecology.stone footprints down to their exact seats.
# The fracture begins above the contact band. Every piece has a closed
# underside, a narrow light-catching lip and a single flat bedding plane.
func _cut(st:SurfaceTool,seat:float,peak:float,dip:Vector2,wall:String,face:String,outline:Array) -> void:
	var center := Vector2.ZERO
	for p:Vector2 in outline:center+=p
	center/=outline.size()
	var top := PackedVector3Array()
	var lip := PackedVector3Array()
	var foot := PackedVector3Array()
	var lower := PackedVector3Array()
	var high := -INF
	for p:Vector2 in outline:
		var q := p.move_toward(center,.066)
		high = maxf(high,q.dot(dip))
		top.append(Vector3(q.x,q.dot(dip),q.y))
	var main := seat==ROOT or seat==TOE
	for i in outline.size():
		var p:Vector2 = outline[i]
		top[i].y+=peak-high
		lip.append(Vector3(p.x,top[i].y-.062,p.y))
		if main:
			p = BED[i]*Vector2(2.31,1.93)+Vector2(-.038,0.) if seat==ROOT else BED[i]*Vector2(1.12,1.15)+Vector2(.81,.38)
			lower.append(Vector3(p.x,seat,p.y))
		foot.append(Vector3(p.x,.04 if main else seat,p.y))
	var base := Color(wall).srgb_to_linear()
	var cap := Color(face).srgb_to_linear()
	var rim := base.lerp(cap,.7)*1.13
	if main:_sides(st,lower,foot,base*.42,base*.79)
	_sides(st,foot,lip,base*(.79 if main else .64),base)
	_sides(st,lip,top,base,rim)
	var bottom := lower if main else foot
	_cap(st,bottom,base*.37,true)
	_cap(st,top,cap,false)

func _sides(st:SurfaceTool,a:PackedVector3Array,b:PackedVector3Array,low:Color,high:Color) -> void:
	for i in a.size():
		var j := (i+1)%a.size()
		st.set_normal((b[j]-a[i]).cross(a[j]-a[i]).normalized())
		st.set_color(low)
		st.add_vertex(a[i])
		st.add_vertex(a[j])
		st.set_color(high)
		st.add_vertex(b[j])
		st.set_normal((a[i]-b[j]).cross(b[i]-b[j]).normalized())
		st.add_vertex(b[j])
		st.add_vertex(b[i])
		st.set_color(low)
		st.add_vertex(a[i])

func _cap(st:SurfaceTool,ring:PackedVector3Array,color:Color,below:bool) -> void:
	var center := Vector3.ZERO
	for v in ring:center+=v
	center/=ring.size()
	var normal := (center-ring[0]).cross(ring[1]-ring[0]).normalized()
	st.set_normal(-normal if below else normal)
	st.set_color(color)
	for i in ring.size():
		var j := (i+1)%ring.size()
		st.add_vertex(center)
		st.add_vertex(ring[j] if below else ring[i])
		st.add_vertex(ring[i] if below else ring[j])
