extends RefCounted
## Compact creek and southern pools. Reuse resident meshes and original
## planting sites. Keep water stamps at their exact sixteenth-metre roots.
const REEDS := 17
const SEDGE := 3
const PEBBLES := 15
const SHINGLE := 12
const CAST := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
const NO_CAST := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
var _land
var _field:=FastNoiseLite.new()
var _pages:={}
var _shadow:=-1
var _lush:=false
var _short_reeds:=false

func bind(land,args)->void:
	_land=land
	_lush="--cp16-lush-bank" in args
	_short_reeds="--cp16-reed44" in args
	_field.seed=3367
	_field.frequency=.167
	_field.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_field.fractal_type=FastNoiseLite.FRACTAL_FBM
	_field.fractal_octaves=2

func frame(shadow:int,protected:Array)->void:
	# The pit, the northern falls and the hand-placed bed at West Pond
	# have their own comparisons and must never share a replacement.
	for key:Vector2i in _pages.keys():
		if not is_instance_valid(_pages[key][0]):_pages.erase(key)
	if shadow!=_shadow:
		_shadow=shadow
		for page in _pages.values():
			for row in page[2]:
				if row[4] and is_instance_valid(row[0]):row[0].cast_shadow=shadow
	for key:Vector2i in _land.near:
		if key.y< -150 or (key.x<0 and key.y<250) or key in protected:continue
		if _pages.has(key) and _pages[key][1]==null:continue
		var tile=_land.near[key]
		if _land.pending.has(key):
			if not _pages.has(key):_pages[key]=[tile,_land.pending[key][0],[]]
			continue
		var page:Array=_pages.get(key,[tile,{},[]])
		_install(tile,page[1],page[2])
		page[1]=null
		_pages[key]=page

func _install(tile,props:Dictionary,swaps:Array)->void:
	# First identify riparian pages without reading any transforms back
	# from a graphics buffer. The viewer may already own the initial tile.
	var patches:={}
	for node in tile.get_children():
		if not node is MultiMeshInstance3D or not node.multimesh:continue
		var original:MultiMesh=node.multimesh
		var kind:int=_land.flora.herbs.find(original.mesh)
		if kind in [REEDS,SEDGE,PEBBLES,SHINGLE] and not original.use_custom_data:
			patches[kind]=node
	if not patches.has(SEDGE) and not patches.has(REEDS):return
	for kind:int in patches:
		var node:MultiMeshInstance3D=patches[kind]
		var original:MultiMesh=node.multimesh
		var rows:Array=props.get(kind,[])
		var retained:=rows.size()==original.instance_count
		var out:Array[Transform3D]=[]
		var colors:=PackedColorArray()
		var changed:=false
		for i in original.instance_count:
			var tr:Transform3D=rows[i] if retained else original.get_instance_transform(i)
			var p:=tr.origin
			var index:int=_land.index(p.x,p.z)
			var surface:int=_land.land[index*3]
			if (surface==3 or surface==5 or (surface==4 and kind==REEDS)) and is_nan(_land.deck[index]) and not _land.plot_index[index]:
				_bed(out,colors,kind,tr,index,surface==4)
				changed=true
			else:
				out.append(tr)
				colors.append(Color.WHITE)
		if not changed:continue
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=original.mesh
		mm.use_colors=true
		mm.instance_count=out.size()
		for i in out.size():
			mm.set_instance_transform(i,out[i])
			mm.set_instance_color(i,colors[i])
		var plant:=kind==REEDS or kind==SEDGE
		swaps.append([node,original,mm,node.cast_shadow,plant])
		node.multimesh=mm
		if plant:node.cast_shadow=_shadow

func _bed(rows:Array[Transform3D],colors:PackedColorArray,kind:int,tr:Transform3D,index:int,immersed:bool)->void:
	var p:=tr.origin
	var cell:=Vector2(floorf(p.x)+.5,floorf(p.z)+.5)
	var bits:=hash(Vector2i(cell.floor()))
	var tilt:=float((bits>>8)&255)/255.
	var vigor:=float(bits&255)/255.
	var patch:=_field.get_noise_2d(cell.x,cell.y)
	var mass:=patch+.17*(vigor-.5)+(.086 if _lush else 0.)
	var rain:=smoothstep(-.23,.31,mass)
	var turn:=Basis(Vector3.UP,float((bits>>16)&3)*PI*.5)
	if immersed:
		# Never remove or shift a submerged root. The shared atlas marks
		# contact and ripple here. Vary the exposed part above this bed.
		var depth:float=_land.water_height[index]-p.y
		if not is_finite(depth):
			rows.append(tr)
			colors.append(Color.WHITE)
			return
		var crown:=smoothstep(.08,.77,rain)
		# Leaves end below the seed head. Keep some green above the
		# surface even for the smaller plants rooted a metre down.
		var head:=lerpf(.54+.09*tilt,.92+.49*tilt,crown)
		var spread:=.69+.55*crown+.15*vigor
		if _short_reeds:
			head=.19+crown*(.73+.49*tilt)
			spread=.51+.73*crown+.15*vigor
		rows.append(Transform3D(turn.scaled_local(Vector3(spread,(depth+head)/1.345,spread)),p))
		colors.append(Color(.37,.60,.67).lerp(Color(.81,.94,.77),crown*.71+vigor*.29))
		return
	if kind==PEBBLES or kind==SHINGLE:
		# Fragments gather in the gaps between the larger patches.
		if mass>-.065+.11*tilt:return
		var coarse:=kind==SHINGLE
		var size:=(.68+.33*tilt) if coarse else (.52+.38*tilt)
		var origin:=Vector3(cell.x,p.y,cell.y)
		rows.append(Transform3D(turn.scaled_local(Vector3(size,.7*size,size)),origin))
		colors.append(Color(.66,.61,.56))
		if not coarse and mass<-.23:
			var side:=turn.x*.31-turn.z*.19
			rows.append(Transform3D(turn.scaled_local(Vector3(.59,.43,.53)),origin+side))
			colors.append(Color(.48,.49,.51))
		return
	var moisture:=clampf((float(_land.land[3*index+2])-23.)/71.,0.,1.)
	if mass<.066-.12*moisture:return
	var width:=.88+.5*rain+.1*tilt
	var height:=(.45+.49*rain+.25*tilt)*(.73+.27*moisture)
	if kind==REEDS:height*=.85
	var tint:=Color(.71,.70,.48).lerp(Color(.36,.77,.88),rain*moisture)
	var center:=Vector3(cell.x,p.y,cell.y)
	var pair:=mass>.18 and vigor>.27
	var root:=center+turn.x*(.205 if pair else (tilt-.5)*.32)+turn.z*((vigor-.5)*.26)
	rows.append(Transform3D(turn.scaled_local(Vector3(width,height,width)),root))
	colors.append(tint)
	if pair:
		var shift:=-turn.x*.201+turn.z*(.16 if tilt<.5 else -.16)
		rows.append(Transform3D(turn.rotated(Vector3.UP,PI*.5).scaled_local(Vector3(.84,height*.58,.85)),center+shift))
		colors.append(tint*Color(.80,.87,.66))

func clear()->void:
	for page in _pages.values():
		for row in page[2]:
			if is_instance_valid(row[0]) and row[0].multimesh==row[2]:
				row[0].multimesh=row[1]
				row[0].cast_shadow=row[3]
	_pages.clear()
	_shadow=-1
