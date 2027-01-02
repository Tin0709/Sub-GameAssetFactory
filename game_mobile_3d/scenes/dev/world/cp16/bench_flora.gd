extends RefCounted
## Opt-in low plants on natural half-block steps. One foliage draw per
## occupied page, shared by all the growing edges in that page.
const Ecology = preload("../ecology.gd")
const Quarry = preload("quarry.gd")
const Beds = preload("planting.gd")
const Hillside = preload("hillside_flora.gd")
const DIR := [Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT]
const SIDE := 50
const MAX_CLUMPS := 224
const ROWS := 10
const RANGE := 85.
var _terrain
var _enabled := false
var _light := false
var _bed := false
var _tufts: Hillside
var _noise := FastNoiseLite.new()
var _forms: Array[Mesh] = []
var _pages := {}
var _job := {}

func bind(w) -> void:
	clear()
	if not w.compact or w.mode!="World" or "cp16-bench-off" in w.args: return
	var trial:=0 if "cp16-bench-bed" in w.args or "cp16-bench-light" in w.args or "cp16-bench-old" in w.args else 5
	for i in range(6):
		if "cp16-tuft-%d"%i in w.args:trial=i
	if trial:
		_terrain = w.valley
		_tufts = Hillside.new(_terrain,trial)
		return
	_bed = "cp16-bench-bed" in w.args
	_light = not _bed and "cp16-bench-light" in w.args
	if not (_bed or _light or "cp16-bench-old" in w.args): return
	_terrain = w.valley
	_noise.seed = 17093
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = .196
	_noise.fractal_type = FastNoiseLite.FRACTAL_NONE

func set_enabled(on: bool) -> void:
	if not is_instance_valid(_terrain) or _enabled==on: return
	_enabled = on
	if not on:
		_job.clear()
		for page in _pages.values():
			var node = page[1]
			if is_instance_valid(node):
				node.hide()
				node.queue_free()
		_pages.clear()

func clear() -> void:
	set_enabled(false)
	_job.clear()
	_pages.clear()
	_forms.clear()
	_terrain = null
	_tufts = null
	_enabled = false
	_bed = false
	_light = false

func frame(w) -> void:
	if not _enabled or not is_instance_valid(_terrain): return
	var point: Vector3 = w.street.player.global_position if w.lens_id<2 else w.focus
	var here := Vector2(point.x,point.z)
	if _terrain.nature_layer!=0: return
	if not _job.is_empty():
		if not is_instance_valid(_job.owner) or here.distance_squared_to(_job.center)>RANGE*RANGE:
			_job.clear()
	if _job.is_empty():
		# A single short strip per frame. New pages are chosen by distance,
		# so the order in the terrain's streaming queue cannot affect growth.
		for key in _pages.keys():
			if not is_instance_valid(_pages[key][0]): _pages.erase(key)
		var best := RANGE*RANGE
		var next := Vector2i.ZERO
		for key: Vector2i in _terrain.near:
			if _pages.has(key): continue
			var d := here.distance_squared_to(Vector2(key)+Vector2(25.,25.))
			if d<best:
				best = d
				next = key
		if best>=RANGE*RANGE: return
		_start(next)
	_strip()
	if _job.row>=SIDE:
		_finish()
		_job.clear()

func _start(key: Vector2i) -> void:
	# Include the neighbouring tree pages. A crossing owns both treads
	# up to three cells from its centre, including across page edges.
	var pad := Rect2i(key-Vector2i.ONE,Vector2i(52,52))
	if _tufts: pad = pad.grow(Hillside.REACH)
	var reserve := {}
	var grove = _terrain.flora
	for dz in range(-1,2):
		for dx in range(-1,2):
			var tile := key+Vector2i(dx,dz)*SIDE
			for trunk: Transform3D in grove.stands.get(tile,[]):
				var p := Vector2i(floori(trunk.origin.x),floori(trunk.origin.z))
				if pad.has_point(p): reserve[p] = true
			for tr: Transform3D in grove.outcrops.get(tile,[]):
				var p := Vector2i(floori(tr.origin.x),floori(tr.origin.z))
				var reach := ceili(1.41*tr.basis.x.length())
				if not pad.grow(reach).has_point(p): continue
				for z in range(p.y-reach,p.y+reach+1):
					for x in range(p.x-reach,p.x+reach+1): reserve[Vector2i(x,z)] = true
	var beds := []
	for at: Vector2 in Beds.SPOTS:
		if pad.grow(20).has_point(Vector2i(at)): beds.append(at)
	var buf := PackedFloat32Array()
	buf.resize(MAX_CLUMPS*16)
	buf.fill(0.)
	_job = {"owner":_terrain.near[key],"key":key,"center":Vector2(key)+Vector2(25.,25.),
		"row":0,"reserve":reserve,"beds":beds,"count":0,"buf":buf}

func _strip() -> void:
	if _tufts:
		_tufts.strip(_job,mini(SIDE,_job.row+ROWS))
		return
	var key: Vector2i = _job.key
	var terrain: PackedByteArray = _terrain.land
	var level: PackedFloat32Array = _terrain.top
	var plots: PackedByteArray = _terrain.plot_index
	var decks: PackedFloat32Array = _terrain.deck
	var water: PackedFloat32Array = _terrain.water_height
	var stride: int = _terrain.span.x
	var offset: Vector2i = _terrain.offset
	var end: Vector2i = offset+_terrain.span-Vector2i.ONE
	var delta := [stride,1,-stride,-1]
	var reserve: Dictionary = _job.reserve
	var buf: PackedFloat32Array = _job.buf
	var count: int = _job.count
	var stop := mini(SIDE,_job.row+ROWS)
	for z in range(key.y+_job.row,key.y+stop):
		if z<=offset.y or z>=end.y: continue
		var row := (z-offset.y)*stride-offset.x
		for x in range(maxi(key.x,offset.x+1),mini(key.x+SIDE,end.x)):
			var i := row+x
			var kind := terrain[3*i]
			if kind>2 and (_bed or kind!=15): continue
			if kind<=2 and (terrain[3*i+1]==0 or terrain[3*i+2]>188): continue
			if plots[i] or not is_nan(decks[i]) or not is_nan(water[i]): continue
			var cell := Vector2i(x,z)
			var dice := hash(cell)
			if (dice&255)>157 or reserve.has(cell): continue
			var y := level[i]
			var wall := -1
			var sides := 0
			# Reserve one cell around construction, tracks, water and fields.
			# A one-metre vertical cliff cannot support this two-level root.
			for j in 4:
				var d := ((dice>>8)+j)&3
				var k: int = i+delta[d]
				var other := terrain[3*k]
				if (other>2 and other!=15) or plots[k] or not is_nan(decks[k]) or not is_nan(water[k]):
					wall = -1
					break
				if level[k]-y==.5 and terrain[3*k+2]<240:
					# Both treads need real sod. The survey marks scree
					# from 189 up, even where the biome is still grass.
					if _bed and (other>2 or terrain[3*k+1]==0 or terrain[3*k+2]>188): continue
					wall = d
					sides += 1
			if wall<0: continue
			var side: Vector2 = DIR[wall]
			if reserve.has(cell+Vector2i(side)): continue
			var lip := Vector2(x+.5,z+.5)+side*.5
			if Quarry.PIT.has_point(lip) or Quarry.FORK.has_point(lip): continue
			var protected := false
			for at: Vector2 in _job.beds:
				if lip.distance_squared_to(at)<361.:
					protected = true
					break
			if protected: continue
			# Long shaded seams collect in patches. A re-entrant corner
			# traps extra soil, but dry grass holds fewer trailing plants.
			var vigor := float((dice>>10)&63)/63.
			var tint := float((dice>>16)&63)/63.
			var scale := float((dice>>22)&127)/127.
			var mass := _noise.get_noise_2d(x+.17*z,z-.27*y)+(.1 if _bed else .25)*(vigor-.5)
			if sides>1: mass += .12
			var threshold := .095 if kind==1 else .185 if kind==15 else .054
			if _bed:
				kind = terrain[3*(i+delta[wall])]
				threshold = .38 if kind==2 else .26 if kind==1 else .24
			if mass<threshold+(.13 if _light else 0.): continue
			# A bounded deterministic sample keeps the steepest 50 m pages
			# from filling the render queue, without a horizontal cut line.
			count += 1
			var slot := count-1 if count<=MAX_CLUMPS else ((dice>>8)%count)
			if slot>=MAX_CLUMPS: continue
			var green := smoothstep(.04,.53,mass)
			var length := .61+.24*green+.18*tint
			var depth := .72+.29*scale
			var height := .82+.25*vigor
			var reveal := -.218+.335*tint
			var dye := Color(.80,.88,.79).lerp(Color(1.,.93,.62),scale)
			var lean := 0.
			if _bed:
				# Scale at the upper tread. Vary bend and overhang
				# independently so a page needs just one mesh.
				var shape := hash(cell+Vector2i(91,-119))
				lean = (.44*float(shape&255)/255.-.22)*length
				# Fit the full swept footprint even at the lowest point
				# of the shared half-step clearance envelope.
				length = minf(length,(.48-.656*absf(lean))/.452)
				depth = .63+.48*scale
				height = .78+.38*vigor
				reveal = -.202+.174*float((shape>>8)&255)/255.
				dye = Color(.56,.66,.62).lerp(Color(.78,.75,.56),tint)
				if kind==1: dye = Color(.41,.50,.47).lerp(Color(.59,.63,.58),tint)
				if kind==2: dye = Color(.84,.60,.38).lerp(Color(1.,.73,.44),tint)
			else:
				if kind==1: dye = Color(.65,.85,.91).lerp(Color(.97,1.,.77),tint)
				if kind==15: dye = Color(.83,.82,.83).lerp(Color(.86,.98,.69),vigor)
			var tangent := Vector2(side.y,-side.x)
			var shift := (.49-.452*length-.656*absf(lean))*(1.86*scale-.93)
			var center := lip+tangent*shift-side*reveal*depth
			var p := 16*slot
			# Local +Z is downhill. These four bases contain no yaw jitter.
			buf[p] = -tangent.x*length
			if _bed: buf[p+1] = -tangent.x*lean
			buf[p+2] = -side.x*depth
			buf[p+3] = center.x
			buf[p+5] = height
			buf[p+7] = y+.5
			buf[p+8] = -tangent.y*length
			if _bed: buf[p+9] = -tangent.y*lean
			buf[p+10] = -side.y*depth
			buf[p+11] = center.y
			buf[p+12] = dye.r
			buf[p+13] = dye.g
			buf[p+14] = dye.b
			buf[p+15] = 1.
	_job.buf = buf
	_job.row = stop
	_job.count = count

func _finish() -> void:
	var tile: Node3D = _job.owner
	var records: PackedFloat32Array = _job.buf
	var key: Vector2i = _job.key
	_pages[key] = [tile,null]
	if _job.count==0: return
	records.resize(mini(MAX_CLUMPS,_job.count)*16)
	if _forms.is_empty():
		if _tufts: _forms.append(_crossing(_tufts.broad))
		else:
			for i in 3: _forms.append(_trailing(i) if _bed else _clump(i))
	var mm := MultiMesh.new()
	mm.mesh = _forms[posmod(hash(key),_forms.size())]
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = records.size()/16
	mm.buffer = records
	var patch := MultiMeshInstance3D.new()
	patch.name = "CP16BankPlants"
	patch.multimesh = mm
	patch.extra_cull_margin = .14
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.visibility_range_end = 102.
	tile.add_child(patch)
	_pages[key][1] = patch

# Root the sprigs just inside the upper face. Blades curl out toward +Z
# so the grass material's range fade folds them back into their own bank.
func _crossing(broad: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv2(Vector2.ZERO)
	var root := Vector3(-.058,-.053,-.16)
	var printed: bool = _terrain.flora.mat.get_shader_parameter(&"meadow")!=null
	if _tufts.trial>=4:
		# An arched fern with a broken fan of smaller leaves at the foot.
		_leaf(st,root,Vector3(-.412,-.17,.41),.189,.243,Color("698e48"))
		_leaf(st,root,Vector3(.29,-.29,.52),.215,.218,Color("739d4e"))
		_leaf(st,root,Vector3(-.086,-.39,.63),.203,.18,Color("649344"))
		if printed:
			_fan(st,root,Vector3(-.155,.739,-.27),.97,0,1)
			_fan(st,root,Vector3(.132,.26,.42),.91,2,3)
			_fan(st,root,Vector3(.12,.54,-.48),.82,2,1)
	elif broad:
		# A low fan of round leaves, with a longer shaded spill in the
		# middle. The back fronds break up the outline on the high side.
		_leaf(st,root,Vector3(-.39,-.21,.31),.25,.132,Color("7c9a46"))
		_leaf(st,root,Vector3(.385,-.32,.43),.246,.10,Color("60853d"))
		_leaf(st,root,Vector3(-.145,-.44,.61),.29,.155,Color("628630"))
		_leaf(st,root,Vector3(.114,-.235,.51),.216,.187,Color("93a94e"))
		if printed:
			_fan(st,root,Vector3(.043,.31,-.55),.84,2,1)
			_fan(st,root,Vector3(-.032,.21,.225),.855,0,1)
	else:
		# Slimmer grass with a standing crest, a second fan nodding down
		# the cut, and exposed gaps between its individual lower blades.
		_leaf(st,root,Vector3(-.245,-.16,.37),.122,.20,Color("96af54"))
		_leaf(st,root,Vector3(.068,-.325,.53),.164,.148,Color("779443"))
		_leaf(st,root,Vector3(.291,-.09,.295),.103,.16,Color("84a44b"))
		if printed:
			_fan(st,root,Vector3(-.054,.51,-.325),.808,1,3)
			_fan(st,root,Vector3(.144,.344,.236),.608,1,1)
			_fan(st,Vector3(.043,-.062,-.054),Vector3(.04,-.33,.40),.74,0,3)
	st.index()
	var mesh := st.commit()
	mesh.surface_set_material(0,_terrain.flora.mat)
	return mesh

# All roots and the instance pivot sit on the high tread. Height variation
# and the foliage shader's distance fade cannot lift a loose lower stone.
func _trailing(style: int) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv2(Vector2.ZERO)
	var root := Vector3(0.,-.052,-.09)
	var side := -1. if style==1 else 1.
	# Each leaf runs continuously from the shaded heart through a raised
	# shoulder and over the edge. Keep the tips at different depths.
	_leaf(st,root,Vector3(-.26*side,-.13,.34),.179,.136,Color("567e39"))
	_leaf(st,root,Vector3(.22*side,-.211,.46),.21,.097,Color("708e41"))
	_leaf(st,root,Vector3(-.06*side,-.31 if style!=2 else -.19,.57),.237,.159,Color("709647"))
	if _terrain.flora.mat.get_shader_parameter(&"meadow") != null:
		_fan(st,root,Vector3(-.036*side,.33,-.238),.64,style,1)
		_fan(st,root,Vector3(.145*side,.245,.113),.415,2-style,1)
	st.index()
	var mesh := st.commit()
	mesh.surface_set_material(0,_terrain.flora.mat)
	return mesh

func _leaf(st: SurfaceTool, root: Vector3, end: Vector3, width: float, lift: float, hue: Color) -> void:
	# Same soft lighting as the nearby grass, without the high-contrast
	# perforations of the tree spray on these much smaller silhouettes.
	var joints := [root,Vector3(end.x*.48,lift,.103),Vector3(end.x*.84,lift*.38,end.z*.77),end]
	var breadth := [.32,.94,1.,.39]
	var tone := [.28,.92,1.,.65]
	var ink := hue.srgb_to_linear()
	st.set_normal(Vector3.UP)
	for i in 3:
		for j in [0,1,2,2,1,3]:
			var k: int = i+int(j>=2)
			var across: float = (.5 if j&1 else -.5)*width*breadth[k]
			st.set_color(ink*tone[k])
			st.set_uv(Vector2(1.125,.065*k))
			st.add_vertex(joints[k]+Vector3.RIGHT*across)

# A single stepped footprint. Along X every rooted corner is within
# ±.452 m. The stems start behind the lip even at maximum exposure. The
# slate base is below the lower tread even on the shortest clump.
func slate_rosette(material:Material) -> Mesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv2(Vector2.ZERO)
	Ecology.stone(st,Vector3(.02,-.341,.243),Vector3(.84,.37,.57),Color("6d6260"),Color("999277"),-.56)
	Ecology.chip(st,Vector3(-.244,-.516,.532),Vector3(.37,.18,.36),Color("625552"),Color("898370"))
	var heart:=Vector3(-.06,-.058,-.112)
	_leaf(st,heart,Vector3(.31,-.14,.51),.23,.21,Color("8a9d45"))
	_leaf(st,heart,Vector3(-.32,-.21,.47),.19,.145,Color("798b37"))
	_leaf(st,heart,Vector3(.025,-.302,.646),.195,.078,Color("758533"))
	_fan(st,heart,Vector3(.09,.41,-.27),.83,1,1)
	_fan(st,Vector3(-.18,-.535,.46),Vector3(-.26,-.11,.64),.54,2,3)
	st.index()
	var mesh:=st.commit()
	mesh.surface_set_material(0,material)
	return mesh

func _clump(style: int) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv2(Vector2.ZERO)
	var green := Color(["779b43","98a74b","679354"][style])
	var shade := Color(["43682e","526e2e","3c6443"][style])
	var rock := Color(["736d58","706350","69665b"][style])
	var moss := Color(["879247","8c8c56","738745"][style])
	var chip := -.093 if style==1 else .107
	Ecology.chip(st,Vector3(chip,-.545,.053),Vector3(.61,.344,.485),rock,moss)
	# A thin, dark litter seam at the base meets a low, outlying sprig.
	# The second step is drawn by the leaf silhouette, not a shelf of rock.
	if style==2:
		Ecology.chip(st,Vector3(-.243,-.562,.189),Vector3(.339,.263,.295),rock,moss.darkened(.16))
	if _terrain.flora.mat.get_shader_parameter(&"meadow") != null:
		_fan(st,Vector3(-chip,-.656,.303),Vector3(-chip*.5,-.107,.531),.63,style,1)
		_fan(st,Vector3(chip,-.049,-.244),Vector3(.03,.264,.037),.78,2-style,3)
		if style!=1:
			_fan(st,Vector3(-.07,-.04,-.17),Vector3(-.147,.152,.224),.48,style,0)
	# Hanging sprays curl out of the shaded crease. The width and reach
	# change independently, leaving glimpses of the soil through each fan.
	_spray(st,Vector3(.043,-.078,-.164),Vector3(-.109,-.283,.533),.673,green)
	_spray(st,Vector3(.072,-.066,-.17),Vector3(.215,-.391,.333),.42,shade.lightened(.055))
	if style!=2:
		_spray(st,Vector3(-.19,-.063,-.172),Vector3(-.225,-.175,.36),.444,green.lightened(.058))
	st.index()
	var mesh := st.commit()
	mesh.surface_set_material(0,_terrain.flora.mat)
	return mesh

# Reuse the three native plant prints, with a short blade wind lever.
func _fan(st: SurfaceTool, a: Vector3,b: Vector3,width: float,slot: int,kind: int) -> void:
	for j in [0,1,2,2,1,3]:
		var right := float(j&1)
		var tip := float(j>=2)
		st.set_normal(Vector3.UP)
		st.set_color(Color(.74,.83,.76).lerp(Color(.94,1.,.97),tip))
		st.set_uv2(Vector2(slot*32+4+24*right,kind*32+8+16*tip)/Vector2(128.,192.))
		st.set_uv(Vector2(1.375,.28*tip))
		st.add_vertex(a.lerp(b,tip)+Vector3.RIGHT*((right-.5)*width*(.76+.24*tip)))

func _spray(st: SurfaceTool,a: Vector3,b: Vector3,width: float,hue: Color) -> void:
	for j in [0,1,2,2,1,3]:
		var right := float(j&1)
		var tip := float(j>=2)
		st.set_normal(Vector3(0.,.847,.531))
		st.set_color(hue.srgb_to_linear()*(.67+.56*tip))
		st.set_uv(Vector2(2.+right,.8125*tip))
		st.add_vertex(a.lerp(b,tip)+Vector3.RIGHT*((right-.5)*width*(.76+.24*tip)))
