extends RefCounted
## Compact creek and southern pools. Reuse resident meshes and original
## planting sites. Keep water stamps at their exact sixteenth-metre roots.
const REEDS := 17
const SEDGE := 3
const TRACK_GRASS := 10
const PEBBLES := 15
const SHINGLE := 12
const Quarry := preload("quarry.gd")
const CAST := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
const NO_CAST := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
var _land
var _field:=FastNoiseLite.new()
var _pages:={}
var _shadow:=-1
var _lush:=false
var _short_reeds:=false
var _gravel:=false
var _pit_reeds:=false
var _marsh:=0
var _stride:=PackedInt32Array()

func bind(land,args)->void:
	_land=land
	_lush="--cp16-lush-bank" in args
	_short_reeds="--cp16-reed44" in args
	_gravel="cp16-no-gravel" not in args
	_pit_reeds="--cp16-no-pit-reeds" not in args and "old_reeds" not in args
	_marsh=0
	if _gravel and not _short_reeds and "old_reeds" not in args:
		_marsh=3
		for trial in [0,1,2,3]:
			if "cp16-marsh-%d"%trial in args:_marsh=trial
	_stride=PackedInt32Array([land.span.x,1,-land.span.x,-1])
	_field.seed=3367
	_field.frequency=.167
	_field.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_field.fractal_type=FastNoiseLite.FRACTAL_FBM
	_field.fractal_octaves=2

func frame(shadow:int,protected:Array)->void:
	# The northern falls and the hand-placed bed at West Pond have
	# their own comparisons. The pit shares only the cattail mesh.
	for key:Vector2i in _pages.keys():
		if not is_instance_valid(_pages[key][0]):_pages.erase(key)
	if shadow!=_shadow:
		_shadow=shadow
		for page in _pages.values():
			for row in page[2]:
				if row[4] and is_instance_valid(row[0]):row[0].cast_shadow=shadow
	for key:Vector2i in _land.near:
		if key in protected:continue
		if _pages.has(key) and _pages[key][1]==null:continue
		var north:=key.y< -150
		var pit:=false
		if north:
			if not _gravel:continue
			# Never write into a loose-rock batch owned by the quarry.
			var page_rect:=Rect2(Vector2(key),Vector2(50.,50.))
			pit=page_rect.intersects(Quarry.PIT)
			if (pit and not _pit_reeds) or page_rect.intersects(Quarry.FORK):continue
		elif key.x<0 and key.y<250:continue
		var tile=_land.near[key]
		if _land.pending.has(key):
			if not _pages.has(key):_pages[key]=[tile,_land.pending[key][0],[]]
			continue
		var page:Array=_pages.get(key,[tile,{},[]])
		_install(tile,page[1],page[2],north,pit)
		page[1]=null
		_pages[key]=page

func _install(tile,props:Dictionary,swaps:Array,shore_only:bool,pit:bool)->void:
	# First identify riparian pages without reading any transforms back
	# from a graphics buffer. The viewer may already own the initial tile.
	var patches:={}
	for node in tile.get_children():
		if not node is MultiMeshInstance3D or not node.multimesh:continue
		var original:MultiMesh=node.multimesh
		var kind:int=_land.flora.herbs.find(original.mesh)
		if _marsh and pit and kind==TRACK_GRASS:
			if not original.use_custom_data and not original.use_colors:patches[kind]=node
			continue
		if pit and (kind!=REEDS or original.use_colors):continue
		if kind in [REEDS,SEDGE,PEBBLES,SHINGLE] and not original.use_custom_data:
			patches[kind]=node
	if not patches.has(SEDGE) and not patches.has(REEDS) and not patches.has(TRACK_GRASS):return
	for kind:int in patches:
		var node:MultiMeshInstance3D=patches[kind]
		var original:MultiMesh=node.multimesh
		var rows:Array=props.get(kind,[])
		var retained:=rows.size()==original.instance_count
		var out:Array[Transform3D]=[]
		var colors:=PackedColorArray()
		var fans:Array[Transform3D]=[]
		var tints:=PackedColorArray()
		var changed:=false
		for i in original.instance_count:
			var tr:Transform3D=rows[i] if retained else original.get_instance_transform(i)
			var p:=tr.origin
			var index:int=_land.index(p.x,p.z)
			var surface:int=_land.land[index*3]
			if kind==TRACK_GRASS:
				if _haul_track(out,colors,tr,index,surface):
					changed=true
					continue
			elif pit:
				if _pit_rush(out,colors,p,index,surface,fans,tints):
					changed=true
					continue
			elif (surface==3 or surface==5 or (surface==4 and kind==REEDS)) and is_nan(_land.deck[index]) and not _land.plot_index[index]:
				if _marsh in [1,2] and surface!=4 and kind in [SEDGE,REEDS] and _stream_margin(index):
					_marsh_plant(out,colors,p,kind==SEDGE,0.)
					changed=true
					continue
				var strand:=_shore(index,surface==4) if _gravel else -1
				if strand>=0 or not shore_only:
					_bed(out,colors,kind,tr,index,surface==4,strand)
					changed=true
					continue
			out.append(tr)
			colors.append(Color.WHITE)
		if not changed:continue
		var mm:=_colored_batch(original.mesh,out,colors)
		if not fans.is_empty():
			# Move existing roots to the spike-free companion mesh. One
			# child at most per pit page, inheriting the source visibility.
			var extra:=MultiMeshInstance3D.new()
			extra.name="ShallowSedge"
			extra.layers=node.layers
			extra.visibility_range_end=node.visibility_range_end
			extra.visibility_range_end_margin=node.visibility_range_end_margin
			extra.cast_shadow=node.cast_shadow
			extra.multimesh=_colored_batch(_land.flora.herbs[SEDGE],fans,tints)
			node.add_child(extra)
			swaps.append([extra,null,extra.multimesh,extra.cast_shadow,false])
		# The new northern banks share their batches with bridge approaches
		# and high cuts. Keep those pages' original shadow policy intact.
		var plant:=not shore_only and (kind==REEDS or kind==SEDGE)
		swaps.append([node,original,mm,node.cast_shadow,plant])
		node.multimesh=mm
		if plant:node.cast_shadow=_shadow

func _colored_batch(mesh:Mesh,rows:Array[Transform3D],colors:PackedColorArray)->MultiMesh:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.use_colors=true
	mm.instance_count=rows.size()
	for i in rows.size():
		mm.set_instance_transform(i,rows[i])
		mm.set_instance_color(i,colors[i])
	return mm

# The flooded pit has a stone rim (15) between still water (4) and
# damp sand (5). Trace the short shelf from either side, once per
# existing root. A page boundary has no effect on the test.
func _slate_rim(index:int,immersed:bool)->bool:
	var width:=_stride[0]
	if index<4*width or index>=_land.top.size()-4*width or index%width<4 or index%width>=width-4:return false
	var land:PackedByteArray=_land.land
	var edge:float=_land.water_height[index]+.5 if immersed else _land.top[index]
	for dir in 8:
		var step:=_stride[dir&3]
		if dir>=4:step+=_stride[(dir+1)&3]
		var other:=index
		var rock:=false
		for distance in 4:
			other+=step
			if _land.plot_index[other] or not is_nan(_land.deck[other]):break
			var kind:=land[other*3]
			if kind==4:
				if land[other*3+1]!=0 or absf(_land.water_height[other]+.5-edge)>.01:break
				if immersed:continue
				if rock:return true
				break
			if absf(_land.top[other]-edge)>.01:break
			if kind==15:
				if immersed:return true
				rock=true
			elif kind!=5 or rock or immersed:break
	return false

func _pit_rush(rows:Array[Transform3D],colors:PackedColorArray,p:Vector3,index:int,surface:int,
		fans:Array[Transform3D],tints:PackedColorArray)->bool:
	if surface!=4 and surface!=5:return false
	if not Quarry.PIT.has_point(Vector2(p.x,p.z)) or _land.plot_index[index] or not is_nan(_land.deck[index]):return false
	if absf(_land.top[index]-p.y)>.01:return false
	var immersed:=surface==4
	var depth:float=_land.water_height[index]-p.y if immersed else 0.
	if immersed and (_land.land[3*index+1]!=0 or not is_finite(depth) or depth<.3 or depth>1.):return false
	if not _slate_rim(index,immersed):return false
	# Keep the stamped foot, including the slight offsets of older sites.
	# Limit the widest leaf (.476 m) to its support, with room for wind.
	var cell:=Vector2i(floori(p.x),floori(p.z))
	var offset:=(Vector2(p.x,p.z)-Vector2(cell)-Vector2(.5,.5)).abs()
	var limit:=(.45-maxf(offset.x,offset.y))/.476
	if limit<.55:return false
	if _marsh:
		var bloom:=_marsh_growth(cell)
		if _marsh==2 and bloom<.51:
			_marsh_plant(fans,tints,p,true,depth,bloom)
		else:
			_marsh_plant(rows,colors,p,false,depth,bloom)
		return true
	var bits:=hash(cell)
	var age:=float((bits>>10)&255)/255.
	var size:=float((bits>>19)&255)/255.
	var patch:=_field.get_noise_2d(cell.x+.5,cell.y+.5)
	var growth:=smoothstep(-.14,.36,patch+.25*(age-.5))
	# Measure the visible head from water level, not from the lake bed.
	# Lower, cooler fans separate the taller flowering colonies.
	var head:=lerpf(.75+.18*size,1.32+.26*age,growth)
	if not immersed:head*=.77
	var spread:=minf(limit,.85+.14*growth+.09*size)
	var turn:=Basis(Vector3.UP,((bits>>27)&3)*PI*.5)
	rows.append(Transform3D(turn.scaled_local(Vector3(spread,(depth+head)/1.345,spread)),p))
	colors.append(Color(.66,.79,.76).lerp(Color(1.,.97,.87),.68*growth+.32*age))
	return true

# Root-scale variation over colonies that cross page boundaries.
func _marsh_growth(cell:Vector2i)->float:
	var point:=Vector2(cell)+Vector2(.5,.5)
	var wave:=_field.get_noise_2d(point.x*1.36-46.,point.y*.95+112.)
	var fine:=_field.get_noise_2d(point.x*.75+51.,point.y*1.86-32.)
	var seed:=float((hash(cell)>>7)&255)/255.-.5
	return smoothstep(-.20,.27,.72*wave+.35*fine+.27*seed)

func _marsh_plant(rows:Array[Transform3D],colors:PackedColorArray,p:Vector3,fan:bool,depth:float,bloom:=-1.)->void:
	var cell:=Vector2i(floori(p.x),floori(p.z))
	if bloom<0.:bloom=_marsh_growth(cell)
	var bits:=hash(cell)
	var vigor:=float((bits>>17)&255)/255.
	var age:=float(bits&255)/255.
	var turn:=Basis(Vector3.UP,((bits>>27)&3)*PI*.5)
	if depth==0.:
		if bloom<(.12 if _marsh!=2 else .28) and age<.64:return
		p=Vector3(cell.x+.5,p.y,cell.y+.5)+turn.x*((age-.5)*.285)+turn.z*((vigor-.5)*.245)
	var offset:=(Vector2(p.x,p.z)-Vector2(cell)-Vector2(.5,.5)).abs()
	var limit:=(.447-maxf(offset.x,offset.y))/.477
	var spread:=minf(limit,.60+.29*bloom+.081*vigor)
	var head:=lerpf(.48+.14*vigor,1.15+.29*age,bloom)
	if fan:head=lerpf(.33+.11*vigor,.66+.16*age,bloom)
	if depth==0.:head*=.81
	var height:=(depth+head)/(.8927 if fan else 1.345)
	rows.append(Transform3D(turn.scaled_local(Vector3(spread,height,spread*(.71+.29*vigor))),p))
	var tint:=Color(.38,.615,.64).lerp(Color(.85,.89,.71),.77*bloom+.23*age)
	if depth==0.:tint*=Color(.84,.88,.78)
	colors.append(tint)

# Follow only uninterrupted sand or mud to flowing water. Leave bridge
# shoulders and planted ground alone even when the river runs below.
func _stream_margin(index:int)->bool:
	var width:=_stride[0]
	if index<6*width or index>=_land.top.size()-6*width or index%width<6 or index%width>=width-6:return false
	var land:PackedByteArray=_land.land
	var deck:PackedFloat32Array=_land.deck
	var current:=false
	for dir in 8:
		var step:=_stride[dir&3]
		if dir>=4:step+=_stride[(dir+1)&3]
		if not is_nan(deck[index+step]) or not is_nan(deck[index+step*2]):return false
		if dir>=4:continue
		var other:=index
		for distance in 6:
			other+=step
			if not is_nan(deck[other]):return false
			if _land.plot_index[other]:break
			var kind:=land[other*3]
			if kind==4:
				var rise:float=_land.top[index]-_land.water_height[other]
				if land[3*other+1]!=0 and rise>=-.05 and rise<=1.53:current=true
				break
			if kind!=3 and kind!=5:break
	return current

# Sparse grass between the ruts on the pit haul roads only.
func _haul_track(rows:Array[Transform3D],colors:PackedColorArray,tr:Transform3D,index:int,surface:int)->bool:
	if surface!=10 or _land.land[3*index+1]==0 or _land.plot_index[index] or not is_nan(_land.deck[index]):return false
	var p:=tr.origin
	if not Quarry.PIT.has_point(Vector2(p.x,p.z)) or absf(_land.top[index]-p.y)>.01:return false
	var cell:=Vector2i(floori(p.x),floori(p.z))
	var growth:=_marsh_growth(cell)
	if growth<(.16 if _marsh==1 else .48):return true
	if _marsh==3 and _field.get_noise_2d(p.x*.61,p.z*.61)<-.055:return true
	var turn:=Basis(Vector3.UP,((hash(cell)>>27)&3)*PI*.5)
	var delta:=(Vector2(p.x,p.z)-Vector2(cell)-Vector2(.5,.5)).clamp(Vector2(-.186,-.186),Vector2(.186,.186))
	var width:=minf((.455-maxf(absf(delta.x),absf(delta.y)))/.49,.62+.22*growth)
	var height:=(.45+.38*growth)*(.8 if _marsh>=2 else 1.)
	var origin:=Vector3(cell.x+.5+delta.x,p.y,cell.y+.5+delta.y)
	rows.append(Transform3D(turn.scaled_local(Vector3(width,height,width)),origin))
	colors.append(Color(.73,.62,.53).lerp(Color(.78,.83,.64),growth))
	return true

# Find the nearest bank normal, constrained to the same shallow beach.
# No page rescan or new sites. Check only resident shoreline roots once.
func _shore(index:int,immersed:bool)->int:
	var width:=_stride[0]
	if index<3*width or index>=_land.top.size()-3*width or index%width<3 or index%width>=width-3:return -1
	var land:PackedByteArray=_land.land
	var deck:PackedFloat32Array=_land.deck
	var shore:=-1
	var nearest:=4
	for dir in 4:
		var step:=_stride[dir]
		if not is_nan(deck[index+step+_stride[(dir+1)&3]]):return -1
		for distance in range(1,4):
			var other:=index+step*distance
			if not is_nan(deck[other]):return -1
			if distance>=nearest or _land.plot_index[other]:break
			var kind:=land[other*3]
			if kind!=3 and kind!=5 and kind!=4:break
			if immersed==(kind==4):continue
			var rise:float=_land.top[other if immersed else index]-_land.water_height[index if immersed else other]
			if rise>=-.05 and rise<1.05:
				nearest=distance
				shore=dir
			break
	return shore

func _bed(rows:Array[Transform3D],colors:PackedColorArray,kind:int,tr:Transform3D,index:int,immersed:bool,strand:=-1)->void:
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
		if strand>=0:
			# A few upright spikes break the contour of lower, spreading
			# leaves. Keep every stamped water contact precisely in place.
			crown=smoothstep(.19,.87,rain+.32*(tilt-.5))
			head=lerpf(.49+.19*vigor,.89+.53*tilt,crown)
			spread=.65+.58*crown+.23*tilt
		if _short_reeds:
			head=.19+crown*(.73+.49*tilt)
			spread=.51+.73*crown+.15*vigor
		rows.append(Transform3D(turn.scaled_local(Vector3(spread,(depth+head)/1.345,spread)),p))
		colors.append(Color(.37,.60,.67).lerp(Color(.81,.94,.77),crown*.71+vigor*.29))
		return
	if kind==PEBBLES or kind==SHINGLE:
		# Fragments gather in the gaps between the larger patches.
		if strand>=0:
			var sand:bool=_land.land[3*index]==5
			var strength:=smoothstep(-.13,.31,-mass+(.14 if sand else -.055))
			if strength>.10 and (strength>.68 or vigor<.71):_flakes(rows,colors,kind,Vector3(cell.x,p.y,cell.y),strand,strength,tilt,vigor)
			return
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
	if strand>=0:
		# Sparse runners and tightly paired fans alternate along wet mud.
		if mass<.14-.10*moisture:return
		var growth:=smoothstep(.05,.41,mass)
		var size:=(.84+.46*growth+.12*tilt)
		var lift:=(.36+.46*growth+.34*vigor)*(.73+.27*moisture)
		if kind==REEDS:lift*=.84
		var color:=Color(.56,.60,.44).lerp(Color(.32,.71,.84),moisture*growth)
		var root_a:=Vector3(cell.x,p.y,cell.y)+turn.x*.155+turn.z*((vigor-.5)*.26)
		rows.append(Transform3D(turn.scaled_local(Vector3(size,lift,size)),root_a))
		colors.append(color)
		if growth>.31:
			var root_b:=root_a-turn.x*.35-turn.z*((vigor-.5)*.48)
			rows.append(Transform3D(turn.rotated(Vector3.UP,PI*.5).scaled_local(Vector3(.87,lift*.62,.81)),root_b))
			colors.append(color*Color(.75,.89,.72))
		return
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

# Flatten the two existing chipped profiles. Their long axis follows the
# bank. Offsets account for the small attached flake on the +X, +Z corner
# of each mesh, keeping both feet inside the original one-metre support.
func _flakes(rows:Array[Transform3D],colors:PackedColorArray,kind:int,mid:Vector3,strand:int,strength:float,tilt:float,vigor:float)->void:
	var large:=kind==SHINGLE
	var pose:=Basis(Vector3.UP,(strand+int(vigor>.62)-int(tilt<.24))*PI*.5)
	var length:=.63+.33*strength+.12*(tilt-.5)
	var depth:=.53+.37*vigor
	var rise:=.48+.39*strength+.20*tilt
	var size:=Vector3(length*1.17,rise*.49,depth*.82) if large else Vector3(length*2.14,rise*1.07,depth*1.39)
	var offset:=-.025 if large else -.10
	var ledge:=mid+pose.x*(offset+.04*(vigor-.5))+pose.z*(.025+.083*tilt)
	var hue:=Color(.68,.67,.60).lerp(Color(1.13,1.04,1.08),tilt)
	if large:hue*=Color(1.08,.91,1.24)
	rows.append(Transform3D(pose.scaled_local(size),ledge))
	colors.append(hue)
	if strength<.41:return
	var flake:=Vector3(.44,.22,.36) if large else Vector3(.96,.49,.61)
	var tail:=mid+pose.x*(.17 if tilt>.49 else -.17)-pose.z*(.254+.088*vigor)
	rows.append(Transform3D(pose.rotated(Vector3.UP,PI).scaled_local(flake),tail))
	colors.append(hue*Color(.69,.73,.78))

func clear()->void:
	for page in _pages.values():
		for row in page[2]:
			if is_instance_valid(row[0]) and row[0].multimesh==row[2]:
				if row[1]==null:
					row[0].hide()
					row[0].queue_free()
					continue
				row[0].multimesh=row[1]
				row[0].cast_shadow=row[3]
	_pages.clear()
	_shadow=-1
