extends RefCounted
## Small wedges of slipped sod in half-step hollows. The local origin is
## the joint between the riser and the LOWER tread, +Z points downhill.
## Field drills, paths, steps and harvest collisions are read-only.
const SIDE := 50
const LIMIT := 112
const RANGE := 84.
const DIR := [Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT]
var _land
var _enabled := false
var _allowed := {}
var _fields := {}
var _pages := {}
var _job := {}
var _mesh: Mesh
var _damp: FastNoiseLite
var _style:=0

func bind(w) -> void:
	clear()
	_style=1 if "cp16-field-margin" in w.args else 0
	for i in 7:
		if "cp16-husk-%d"%i in w.args:_style=i
	if not _style or not w.compact or w.mode!="World": return
	if not w.street.plan or not w.street.plan.crops: return
	_land = w.valley
	# Material 17 also includes vegetables. Identify fields by the same
	# one-based IDs as the surveyed drills, never by soil colour alone.
	for i in _land.layout.fieldsOrder.size():
		var id: String = _land.layout.fieldsOrder[i]
		var crop: String = _land.layout.plots[id].crop
		if crop=="fallow" or crop=="hay": _allowed[i+1] = true
	# A 32 m drill page plus a strip of wild grass outside the track.
	# Keep references so crop_light can re-fit its rows before frame().
	for plot in w.street.plan.crops.plots:
		var center: Vector2 = plot.center
		var first := Vector2i(((center-Vector2.ONE*25.)/SIDE).floor())*SIDE
		var last := Vector2i(((center+Vector2.ONE*25.)/SIDE).floor())*SIDE
		for z in range(first.y,last.y+1,SIDE):
			for x in range(first.x,last.x+1,SIDE):
				var key := Vector2i(x,z)
				if not _fields.has(key): _fields[key] = []
				if plot.key=="hay" or plot.key=="fallow": _fields[key].append(plot)
	_damp = FastNoiseLite.new()
	_damp.seed = 73829
	_damp.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_damp.frequency = .206
	_damp.fractal_type = FastNoiseLite.FRACTAL_NONE

func set_enabled(on: bool) -> void:
	if on and not is_instance_valid(_land): return
	_enabled = on
	if on: return
	_job.clear()
	for pair in _pages.values():
		if is_instance_valid(pair[1]):
			pair[1].hide()
			pair[1].queue_free()
	_pages.clear()

func clear() -> void:
	set_enabled(false)
	_fields.clear()
	_allowed.clear()
	_mesh = null
	_damp = null
	_land = null

func frame(w) -> void:
	if not _enabled or not is_instance_valid(_land) or _land.nature_layer!=0: return
	var eye: Vector3 = w.street.player.global_position if w.lens_id<2 else w.focus
	var here := Vector2(eye.x,eye.z)
	if not _job.is_empty():
		if not is_instance_valid(_job.owner) or here.distance_squared_to(_job.center)>RANGE*RANGE:
			_job.clear()
	if _job.is_empty():
		for key in _pages.keys():
			if not is_instance_valid(_pages[key][0]): _pages.erase(key)
		var best := RANGE*RANGE
		var next := Vector2i.ZERO
		for key: Vector2i in _land.near:
			if _pages.has(key) or not _fields.has(key): continue
			var d := here.distance_squared_to(Vector2(key)+Vector2(25.,25.))
			if d<best:
				best = d
				next = key
		if best>=RANGE*RANGE: return
		_job = {"owner":_land.near[next],"key":next,"row":0,"center":Vector2(next)+Vector2(25.,25.),
			"blocked":_occupied(next),"count":0,"items":[]}
	_strip()
	if _job.row>=SIDE:
		_finish()
		_job.clear()

func _occupied(key: Vector2i) -> Dictionary:
	var blocked := {}
	# Keep a full cell free around each drill root on the lower tread.
	var bounds := Rect2i(key,Vector2i(SIDE,SIDE))
	var overlap := Rect2(bounds).grow(16.)
	for plot in _fields[key]:
		if not overlap.has_point(plot.center): continue
		var drill: PackedFloat32Array = plot.drill
		for n in range(0,drill.size(),16):
			var cell := Vector2i(floori(drill[n+3]),floori(drill[n+11]))
			if bounds.has_point(cell): blocked[cell] = true
	var grove = _land.flora
	for dz in range(-1,2):
		for dx in range(-1,2):
			var tile := key+Vector2i(dx,dz)*SIDE
			for roll: Transform3D in grove.harvest.rolls.get(tile,[]):
				_reserve(blocked,bounds,roll.origin,2)
			for trunk: Transform3D in grove.stands.get(tile,[]):
				_reserve(blocked,bounds,trunk.origin,1)
			for rock: Transform3D in grove.outcrops.get(tile,[]):
				_reserve(blocked,bounds,rock.origin,ceili(1.42*rock.basis.x.length()))
	return blocked

func _reserve(blocked: Dictionary, bounds: Rect2i, p: Vector3, radius: int) -> void:
	var cell := Vector2i(floori(p.x),floori(p.z))
	if not bounds.grow(radius).has_point(cell): return
	for z in range(cell.y-radius,cell.y+radius+1):
		for x in range(cell.x-radius,cell.x+radius+1):
			blocked[Vector2i(x,z)] = true

func _strip() -> void:
	var key: Vector2i = _job.key
	var blocked: Dictionary = _job.blocked
	var terrain: PackedByteArray = _land.land
	var plots: PackedByteArray = _land.plot_index
	var level: PackedFloat32Array = _land.top
	var decks: PackedFloat32Array = _land.deck
	var water: PackedFloat32Array = _land.water_height
	var stride: int = _land.span.x
	var offset: Vector2i = _land.offset
	var end: Vector2i = offset+_land.span
	var delta := [stride,1,-stride,-1]
	var stop := mini(SIDE,_job.row+10)
	for z in range(key.y+_job.row,key.y+stop):
		if z<offset.y+6 or z>=end.y-6: continue
		var row := (z-offset.y)*stride-offset.x
		for x in range(maxi(key.x,offset.x+6),mini(key.x+SIDE,end.x-6)):
			var i := row+x
			var kind := terrain[i*3]
			if kind==0:
				if plots[i] or not terrain[i*3+1] or terrain[i*3+2]>188: continue
			elif (kind!=8 and kind!=17) or not _allowed.has(plots[i]): continue
			var y := level[i]
			if level[i+1]!=y+.5 and level[i-1]!=y+.5 and level[i+stride]!=y+.5 and level[i-stride]!=y+.5: continue
			var cell := Vector2i(x,z)
			if blocked.has(cell) or not is_nan(water[i]) or not is_nan(decks[i]): continue
			var wall := -1
			var corner := -1
			for d in 4:
				var j: int = i+delta[d]
				if level[j]!=y+.5 or terrain[3*j]!=kind or plots[j]!=plots[i]: continue
				if not is_nan(water[j]) or not is_nan(decks[j]): continue
				if wall<0: wall = d
				elif absi(wall-d)!=2: corner = d
			if wall<0: continue
			if kind==0:
				# Only the wild shoulder beside a surveyed headland (19).
				# Never grow on the actual headland, road or access gap.
				var fringe := false
				for step: int in delta:
					for dist in range(1,7):
						if terrain[3*(i+dist*step)]==19:
							fringe = true
							break
					if fringe: break
				if not fringe: continue
			_place(cell,y,kind,wall,corner)
	_job.row = stop

func _place(cell: Vector2i, y: float, kind: int, wall: int, corner: int) -> void:
	# Long runs only collect in damp pockets. A concave turn traps a
	# deeper tongue of loose soil with the high end against both walls.
	var dice := hash(cell)
	var roll := float(dice&255)/255.
	var drift := float((dice>>8)&255)/255.
	var slump := float((dice>>16)&255)/255.
	var spread := float((dice>>24)&255)/255.
	var mass := _damp.get_noise_2d(cell.x,cell.y)+.22*(roll-.5)
	if corner>=0: mass += .30
	if (_style<2 or kind==0) and mass<(.225 if kind==17 else .15): return
	var lush := smoothstep(.10,.73,mass)
	var width := .54+.17*lush+.28*spread
	var height := .35+.30*lush+.29*slump
	var depth := .54+.30*lush+.34*(1.-slump)
	if _style>=2 and kind!=0:
		# Straw collects at the foot of an inside bend. The lower
		# envelope fits the same empty metre as the stems it replaces.
		if mass<(-.18 if corner>=0 else .015):return
		var weight:=smoothstep(-.08,.64,mass)
		width=.78+.19*spread
		height=.67+.33*weight+.13*slump
		depth=.94+.32*weight
		if _style>=5:
			if corner<0 and mass<.21:return
			if _style==6 and kind==17 and mass<.42:return
			width=.87+.11*spread
			depth=.84+.42*weight
			height=1.32+.21*slump if corner>=0 else .94+.39*weight
		if _style==3:
			width*=.77+.23*weight
			height*=.73+.29*roll
	var side: Vector2 = DIR[wall]
	var tangent := Vector2(-side.y,side.x)
	if corner>=0:
		# Pick the other support instead of reflecting X. A mirrored
		# instance reverses triangle winding in this two-sided material.
		if tangent.dot(DIR[corner])>0.:
			side = DIR[corner]
			tangent = Vector2(-side.y,side.x)
		depth += .17
	var shift := (.5-.5*width)*(-1. if corner>=0 else 1.9*roll-.95)
	var p := Vector2(cell)+Vector2(.5,.5)+side*.5+tangent*shift
	var axes := Basis(Vector3(tangent.x,0.,tangent.y)*width,Vector3.UP*height,Vector3(-side.x,0.,-side.y)*depth)
	var pose := Transform3D(axes,Vector3(p.x,y,p.y))
	# Linear instance multipliers for fallow, cut hay and wild turf.
	var dye := Color(.71,.56,.54) if kind==17 else Color(.63,.88,.61) if kind==8 else Color(.16,.40,.29)
	if _style>=2 and kind==8:dye=Color(1.22,1.34,.81).lerp(Color(.74,1.17,.47),slump)
	if _style==3 and kind==17 or _style>=5 and kind==17:dye=Color(.91,.80,.76)
	dye = dye.lerp(dye.darkened(.12),drift)
	var items: Array = _job.items
	_job.count += 1
	if items.size()<LIMIT:
		items.append([pose,dye])
	else:
		# Bound dense pages without dropping the last few scan lines.
		var slot: int = posmod(hash(cell+Vector2i(39,-72)),_job.count)
		if slot<LIMIT: items[slot] = [pose,dye]

func _finish() -> void:
	var owner: Node3D = _job.owner
	var items: Array = _job.items
	_pages[_job.key] = [owner,null]
	if items.is_empty(): return
	if not _mesh: _mesh = _sod()
	var mm := MultiMesh.new()
	mm.mesh = _mesh
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = items.size()
	for i in items.size():
		mm.set_instance_transform(i,items[i][0])
		mm.set_instance_color(i,items[i][1])
	var patch := MultiMeshInstance3D.new()
	patch.name = "CP16FieldMargin"
	patch.multimesh = mm
	patch.extra_cull_margin = .06
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.visibility_range_end = 86.
	owner.add_child(patch)
	_pages[_job.key][1] = patch

# Five short facets, with a raised turf lip and a shaded bank running
# below the lower tread. Each section gives X, height, cap depth, toe
# depth in sixteenths. Neither scaling nor range fade moves the root.
func _sod() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv2(Vector2.ZERO)
	# Stationary, cloud-lit leaves.gdshader branch. The cap follows the
	# ground normal, the apron borrows a small amount of the bank normal.
	st.set_uv(Vector2(.25 if _style>=4 else .3125,0.))
	var cuts := [Vector4(-8,-1,1,2),Vector4(-6,4,3,6),Vector4(-2,5,2,8),
		Vector4(2,3,3,7),Vector4(4,2,1,4),Vector4(8,-1,1,3)]
	if _style>=5:
		cuts=[Vector4(-8,-1,1,3),Vector4(-6,4,3,6),Vector4(-3,4,4,8),Vector4(2,5,4,7),Vector4(6,3,2,5),Vector4(8,-1,1,3)]
	var turf := Color("bc925e").srgb_to_linear()
	for part in 2:
		st.set_normal(Vector3.UP if part==0 else Vector3(0.,1.,.16).normalized())
		for i in range(cuts.size()-1):
			for idx in [0,1,2,2,1,3]:
				var cut: Vector4 = cuts[i+(idx&1)]/16.
				var band: int = part+int(idx>=2)
				var v := Vector3(cut.x,cut.y,-.024)
				if band==1: v = Vector3(cut.x,cut.y-.027,cut.z)
				if band==2: v = Vector3(cut.x,-.044,cut.w)
				st.set_color(turf*(.73 if band==0 else .53 if band==2 else .87 if part==0 else .76))
				st.add_vertex(v)
	# Small flattened shoots emerge from the clod, rather than hanging
	# down from the high step. Only their tips carry the foliage wind mask.
	st.set_normal(Vector3.UP)
	var root := Vector3(-.16,.08,.13)
	if _style>=5:root.y=.215
	_shoot(st,root,Vector3(-.31,.355,.18),Vector3(-.39,.32,.33),.113,Color("9c974f"))
	_shoot(st,root,Vector3(-.03,.39,.21),Vector3(.07,.37,.29),.13,Color("b1ac5c"))
	_shoot(st,root,Vector3(-.09,.32,.39),Vector3(-.12,.195,.52),.146,Color("939448"))
	_shoot(st,Vector3(.11,.03,.11),Vector3(.24,.23,.24),Vector3(.36,.16,.285),.10,Color("b29959"))
	st.index()
	var result := st.commit()
	result.surface_set_material(0,_land.flora.mat)
	return result

func _shoot(st: SurfaceTool, base: Vector3, bend: Vector3, tip: Vector3, width: float, color: Color) -> void:
	var axis := Vector3.UP.cross(tip-base).normalized()*width
	var ink := color.srgb_to_linear()
	for i in 2:
		for idx in [0,1,2,2,1,3]:
			var j := i+int(idx>=2)
			var center := base if j==0 else bend if j==1 else tip
			var breadth := .34 if j==0 else 1. if j==1 else .54
			st.set_color(ink*(.31 if j==0 else 1. if j==1 else .85))
			st.set_uv(Vector2(1.125,.047*j))
			st.add_vertex(center+axis*(float(idx&1)-.5)*breadth)
