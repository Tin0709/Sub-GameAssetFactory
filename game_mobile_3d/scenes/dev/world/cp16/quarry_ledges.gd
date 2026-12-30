extends RefCounted
## Shallow, fractured slabs that settle against the *upper* wall of a
## bench. One shared mesh, one draw per near page. No collision shapes.
const Geology=preload("../ecology.gd")
const PIT:=Rect2i(309,-422,288,229)
const FORK:=Rect2i(-208,-444,79,77)
const DIRECTIONS:=[Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT]
const UNSET:=Vector2i(100000,100000)
var _terrain
var _mesh:Mesh
var _field:=FastNoiseLite.new()
var _light:=false
var _mineral:=false
var _contact:=true
var _pages:={}
var _center:=UNSET
var _layer:=-1
var _soil
var _base:=PackedVector4Array()
var _mixed:=PackedVector4Array()

func setup(terrain,args)->void:
	_terrain=terrain
	_light="--cp16-light-ledges" in args
	_mineral="--cp16-moss-ledges" not in args
	_contact="--cp16-no-ledge-contact" not in args
	_field.frequency=.158
	_field.seed=493
	_field.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_field.fractal_type=FastNoiseLite.FRACTAL_NONE

func frame(w)->void:
	var pos:Vector3=w.street.player.global_position
	var center:=Vector2i(roundi(pos.x/8.),roundi(pos.z/8.))*8
	var near:=Rect2i(center-Vector2i(28,28),Vector2i(56,56))
	if not PIT.intersects(near) and not FORK.intersects(near):
		if _center!=UNSET:clear()
		return
	var refresh:bool=center!=_center or _layer!=_terrain.nature_layer
	_center=center
	_layer=_terrain.nature_layer
	for key:Vector2i in _pages.keys():
		if not is_instance_valid(_pages[key][0]) or not Rect2i(key,Vector2i(50,50)).intersects(near.grow(16)):
			_release(key)
			refresh=true
	for z in range(floori(near.position.y/50.)*50,near.end.y,50):
		for x in range(floori(near.position.x/50.)*50,near.end.x,50):
			var key:=Vector2i(x,z)
			if _pages.has(key) or not _terrain.near.has(key) or _terrain.pending.has(key):continue
			var tile:=Rect2i(key,Vector2i(50,50))
			var cut:=tile.intersection(PIT if x>0 else FORK)
			_pages[key]=_assemble(key,cut)
			refresh=true
	if refresh and _contact:
		_update_feet(w.daylight.review.soil,near)

func _make_mesh()->Mesh:
	# The right end has split away. Local -Z touches the wall. Dressed
	# edges use the same rock grain, sky and mist as the tall outcrops.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if _mineral:
		Geology.chip(st,Vector3(-.062,0.,-.095),Vector3(.787,.263,.446),Color("655e5e"),Color("898684"))
		Geology.chip(st,Vector3(.216,0.,.112),Vector3(.433,.145,.304),Color("625959"),Color("7b7472"))
		Geology.chip(st,Vector3(-.198,0.,.156),Vector3(.266,.096,.201),Color("655f55"),Color("877d6e"))
	else:
		Geology.stone(st,Vector3(-.062,.07,-.106),Vector3(.79,.19,.40),Color("736858"),Color("9d9783"))
		Geology.chip(st,Vector3(.253,.014,.126),Vector3(.362,.128,.298),Color("685e53"),Color("857b6b"))
		Geology.chip(st,Vector3(-.159,0.,.182),Vector3(.256,.091,.192),Color("615a52"),Color("888570"))
	st.index()
	var arrays:=st.commit_to_arrays()
	if _mineral:
		# Use the neutral grit finish on the exposed slate. The broken
		# fragment alone picks up the same living moss as the outcrops.
		var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
		var index:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		# The three chips have the same tessellation.
		for i in floori(index.size()*2./3.):uv[index[i]]=Vector2.ZERO
		arrays[Mesh.ARRAY_TEX_UV]=uv
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	result.surface_set_material(0,_terrain.flora.mat)
	return result

func _assemble(key:Vector2i,cut:Rect2i)->Array:
	var owner:Node3D=_terrain.near[key]
	var rows:Array[Transform3D]=[]
	var colors:=PackedColorArray()
	var pads:=PackedVector4Array()
	if not cut.has_area():return [owner,null,pads]
	var land:PackedByteArray=_terrain.land
	var elevation:PackedFloat32Array=_terrain.top
	var deck:PackedFloat32Array=_terrain.deck
	var plots:PackedByteArray=_terrain.plot_index
	var width:int=_terrain.span.x
	var step:=[width,1,-width,-1]
	var start:int=_terrain.index(cut.position.x,cut.position.y)
	for z in range(cut.position.y,cut.end.y):
		var row:=start+(z-cut.position.y)*width
		for x in range(cut.position.x,cut.end.x):
			var i:=row+x-cut.position.x
			var kind:=land[i*3]
			if kind!=5 and kind!=15:continue
			if plots[i] or not is_nan(deck[i]):continue
			var y:=elevation[i]
			var bits:=hash(Vector2i(x,z))
			if (bits&255)>168:continue
			var wall:=-1
			var rise:=.37
			for j in 4:
				var dir:=(j+(bits>>8))&3
				var other:int=i+step[dir]
				var h:=elevation[other]-y
				if h>rise and (land[other*3]==5 or land[other*3]==15):
					wall=dir
					rise=h
			if wall<0:continue
			var pocket:=_field.get_noise_2d(x+.29*z,z-.27*y)
			var force:=pocket+.17*minf(1.,rise-.5)+.16*(float(bits&255)/168.-.5)
			var threshold:=(.47 if _light else .34) if _mineral else (.237 if _light else .125)
			if force<threshold:continue
			var edge:=Vector2(x+.5,z+.5)
			var side:Vector2=DIRECTIONS[wall]
			var along:=Vector2(side.y,-side.x)
			var length:=.64+.36*float((bits>>10)&31)/31.
			var span:=.55+.42*float((bits>>15)&31)/31.
			var height:=.66+.50*float((bits>>20)&31)/31.
			if _mineral:
				span=clampf(span+.15,.62,1.08)
				if force<.50:
					length*=.72
					height*=.6
			if kind==5 and y<-.8:
				height*=.69
				span*=.79
			var offset:=(.5-.464*length)*(.96 if bits&0x20 else -.96)
			var p:=edge+side*(.5-.307*span)+along*offset
			var basis:=Basis(Vector3.UP,(wall+2)*PI*.5).scaled_local(Vector3(length,height,span))
			var tr:=Transform3D(basis,Vector3(p.x,y,p.y))
			rows.append(tr)
			var t:=float((bits>>25)&63)/63.
			var color:=Color(.73,.77,.81).lerp(Color(.98,.83,.68),t)
			var damp:=clampf(force+.25*float(y<0.)+.15*float(kind==15)-.13,0.,.88)
			if _mineral:damp*=.52
			colors.append(color.lerp(Color(.49,.78,.38),damp))
			var foot:=tr*Vector3(-.062,0.,-.106)
			var extent:=along.abs()*(.395*length)+side.abs()*(.2*span)
			pads.append(Vector4(foot.x,foot.z,extent.x,extent.y))
	if rows.is_empty():return [owner,null,pads]
	if not _mesh:_mesh=_make_mesh()
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=_mesh
	mm.use_colors=true
	mm.instance_count=rows.size()
	for i in rows.size():
		mm.set_instance_transform(i,rows[i])
		mm.set_instance_color(i,colors[i])
	var node:=MultiMeshInstance3D.new()
	node.name="QuarryFallenSlate"
	node.multimesh=mm
	node.visible=_terrain.nature_layer==0
	owner.add_child(node)
	return [owner,node,pads]

func _update_feet(soil,near:Rect2i)->void:
	# Share the world's existing 48 m contact field and its on/off and
	# quality switches. Never feed every chip in the quarry to the cache.
	var pads:=PackedVector4Array()
	if _layer==0:
		for key:Vector2i in _pages:
			if not Rect2i(key,Vector2i(50,50)).intersects(near):continue
			for pad:Vector4 in _pages[key][2]:
				if near.has_point(Vector2i(floori(pad.x),floori(pad.y))):pads.append(pad)
	var original:PackedVector4Array=_base if _soil==soil and soil.pads==_mixed else soil.pads
	var updated:=original+pads
	if updated!=soil.pads:
		soil.pads=updated
		if soil.last_key==_center and soil.delay==0:soil.invalidate()
	_base=original
	_mixed=updated
	_soil=soil

func _release(key:Vector2i)->void:
	var node=_pages[key][1]
	if is_instance_valid(node):
		node.hide()
		node.queue_free()
	_pages.erase(key)

func clear()->void:
	if _soil and _soil.pads==_mixed and _mixed!=_base:
		_soil.pads=_base
		_soil.invalidate()
	_soil=null
	_base=PackedVector4Array()
	_mixed=PackedVector4Array()
	for key in _pages.keys():_release(key)
	_center=UNSET
