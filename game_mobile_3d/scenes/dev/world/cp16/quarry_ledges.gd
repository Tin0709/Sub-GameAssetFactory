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
var _chips:=false
var _shelves:=false
var _rooted:=false
var _rosette:Mesh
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
	_chips="cp16-chips" in args
	_field.frequency=.158
	_field.seed=493
	_field.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_field.fractal_type=FastNoiseLite.FRACTAL_NONE

func set_bedding(enabled:bool,rooted:bool=false)->void:
	if enabled==_shelves and rooted==_rooted:return
	_rooted=rooted
	clear()
	_shelves=enabled

func frame(w)->void:
	var pos:Vector3=w.street.player.global_position
	var center:=Vector2i(roundi(pos.x/8.),roundi(pos.z/8.))*8
	var near:=Rect2i(center-Vector2i(28,28),Vector2i(56,56))
	if not PIT.intersects(near) and not FORK.intersects(near):
		if _center!=UNSET:clear()
		return
	if _rooted and not _rosette and PIT.intersects(near):
		_rosette=w.daylight.review.bench.slate_rosette(_terrain.flora.mat)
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

# Trace the dry sand on both sides of a half-block riser. A ledge can
# continue across a page border, so derive the seed from its true first
# cell. Cache only the runs visited while assembling this page.
func _sand_band(marks:Dictionary,i:int,wall:int,cell:Vector2i,across:int)->int:
	var address:=4*i+wall
	if marks.has(address):return marks[address]
	var land:PackedByteArray=_terrain.land
	var top:PackedFloat32Array=_terrain.top
	var water:PackedFloat32Array=_terrain.water_height
	var deck:PackedFloat32Array=_terrain.deck
	var plots:PackedByteArray=_terrain.plot_index
	var axis:=wall&1
	var stride:int=1 if axis==0 else _terrain.span.x
	var first:=i
	var count:=0
	for direction:int in [-1,1]:
		var steps:int=cell[axis]-PIT.position[axis]+1 if direction<0 else PIT.end[axis]-cell[axis]-1
		var a:=i if direction<0 else i+stride
		for j in steps:
			var b:=a+across
			if top[a]!=top[i] or top[b]!=top[i]+.5 or land[3*a]!=5 or land[3*b]!=5:break
			if plots[a] or plots[b] or not is_nan(deck[a]) or not is_nan(deck[b]):break
			if not is_nan(water[a]) or not is_nan(water[b]):break
			if direction<0:first=a
			count+=1
			a+=direction*stride
		if count==0:return 0
	# Short shelves retain the existing noise-driven distribution. Leave
	# clear sand on either end of each pocket to avoid a line of stones.
	for j in count:marks[4*(first+j*stride)+wall]=-1 if count>=6 else 0
	if count>=6:
		var groups:=maxi(1,roundi(count/(7.5 if _light else 5.25)))
		for group in groups:
			var left:=floori(float(group*count)/groups)
			var right:=floori(float((group+1)*count)/groups)
			var seed_bits:=hash(Vector2i(first+group*stride,wall))
			var pick:=left+1+posmod(seed_bits,right-left-2)
			marks[4*(first+pick*stride)+wall]=1
			if not _light and ((seed_bits>>12)&7)<3:
				var step_to:=1 if 2*pick<left+right-1 else -1
				marks[4*(first+(pick+step_to)*stride)+wall]=2 if step_to>0 else 3
	return marks[address]

func _assemble(key:Vector2i,cut:Rect2i)->Array:
	var owner:Node3D=_terrain.near[key]
	var rows:Array[Transform3D]=[]
	var herbs:Dictionary={}
	var spills:Array[Transform3D]=[]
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
	var marks:={}
	var chipped:=_chips and key.x>0
	for z in range(cut.position.y,cut.end.y):
		var row:=start+(z-cut.position.y)*width
		for x in range(cut.position.x,cut.end.x):
			var i:=row+x-cut.position.x
			var kind:=land[i*3]
			if kind!=5 and kind!=15:continue
			if plots[i] or not is_nan(deck[i]):continue
			var y:=elevation[i]
			var bits:=hash(Vector2i(x,z))
			var sand:=chipped and kind==5 and y>=0.
			if not sand and (bits&255)>168:continue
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
			var chip:=0
			if sand and rise==.5:
				chip=_sand_band(marks,i,wall,Vector2i(x,z),step[wall])
			if chip<0 or (chip==0 and (bits&255)>168):continue
			if chip>0:
				# Keep narrow treads and the approaches to paths clear.
				var free_cell:int=i-step[wall]
				if elevation[free_cell]!=y or land[3*free_cell]!=5 or plots[free_cell]:continue
				if not is_nan(deck[free_cell]) or not is_nan(_terrain.water_height[free_cell]):continue
				var trunk:=false
				for tree:Transform3D in _terrain.flora.stands.get(key,[]):
					if floori(tree.origin.x)==x and floori(tree.origin.z)==z:
						trunk=true
						break
				if trunk:continue
			var pocket:=_field.get_noise_2d(x+.29*z,z-.27*y)
			var force:=pocket+.17*minf(1.,rise-.5)+.16*(float(bits&255)/168.-.5)
			var threshold:=(.47 if _light else .34) if _mineral else (.237 if _light else .125)
			var shelf:=_shelves and key.x>0 and y>=0. and rise>=.5 and is_nan(_terrain.water_height[i])
			if shelf:
				# Eroding shelves collect rubble in pockets along the scarp.
				threshold=.09 if rise>.5 else .19
			# A pocket can replace one chip only across a dry half-step.
			# The upper and lower roots share a fixed vertical separation.
			if _rooted and shelf and rise==.5 and chip==0:
				var safe:=true
				var transverse:int=step[(wall+1)&3]
				var corners:=0
				for k in [i+step[wall],i+transverse,i-transverse,i-step[wall]]:
					if land[3*k] not in [5,15] or plots[k] or not is_nan(deck[k]) or not is_nan(_terrain.water_height[k]):
						safe=false
						break
					if elevation[k]!=y:corners+=1
				var patch:=_field.get_noise_2d(x*.63-6.,z*.47+10.)+.31*pocket+.11*float(corners-1)
				var scatter:=float(hash(Vector2i(x+38,z-71))&255)/255.
				if safe and patch>(.38 if corners>=2 else .65) and scatter>.26:
					var normal:Vector2=DIRECTIONS[wall]
					var lip:=Vector2(x+.5,z+.5)+normal*.5
					var jitter:=float((bits>>8)&31)/31.
					var spread:=clampf(.54+.25*patch+.31*jitter,.65,1.)
					lip+=Vector2(normal.y,-normal.x)*(.5-.46*spread)*(jitter*2.-1.)
					var axis:=Basis(Vector3.UP,(wall+2)*PI*.5).scaled_local(Vector3(spread,1.,.61+.39*scatter))
					spills.append(Transform3D(axis,Vector3(lip.x,y+rise,lip.y)))
					var toe_pad:=lip-normal*.18
					pads.append(Vector4(toe_pad.x,toe_pad.y,.28,.25))
					continue
			if chip==0 and force<threshold:continue
			var edge:=Vector2(x+.5,z+.5)
			var side:Vector2=DIRECTIONS[wall]
			var along:=Vector2(side.y,-side.x)
			var length:float
			var span:float
			var height:float
			var offset:float
			if chip>0:
				# The dark toe meets the lower tread. The largest chip rises
				# at most 22 cm, close to the walk surface against the wall.
				length=.78+.22*float((bits>>10)&31)/31.
				span=.71+.31*float((bits>>15)&31)/31.
				height=.76+.28*float((bits>>20)&31)/31.
				offset=(.5-.464*length)*(.84 if bits&32 else -.84)
				if chip>1:
					length*=.54
					height*=.51
					span*=.68
					offset=(.5-.464*length)*signf(along.x+along.y)*(-.95 if chip==2 else .95)
			else:
				length=.64+.36*float((bits>>10)&31)/31.
				span=.55+.42*float((bits>>15)&31)/31.
				height=.66+.50*float((bits>>20)&31)/31.
				if _mineral:
					span=clampf(span+.15,.62,1.08)
					if force<.50:
						length*=.72
						height*=.6
				if kind==5 and y<-.8:
					height*=.69
					span*=.79
				offset=(.5-.464*length)*(.96 if bits&0x20 else -.96)
			if shelf and chip==0:
				length=maxf(length,.84)
				span=1.16+.23*float((bits>>13)&15)/15.
				height=minf(1.44,1.+.58*force)
				offset=clampf(offset,-.5+.46*length,.5-.46*length)
			var p:=edge+side*(.5-.307*span)+along*offset
			if shelf and force>(.24 if _rooted else .21) and elevation[i-step[wall]]<=y:
				# Avoid the traffic edge and any wet neighbour. Instead of
				# outlining every step, let one pocket span nearby ledges.
				var soil:=_field.get_noise_2d(.47*x+12.,.55*z-9.)
				var pocket_edge:=soil+.21*force
				if pocket_edge>.19 and (bits&31)<26:
					var open:=true
					for dz in [-width,0,width]:
						for dx in [-1,0,1]:
							var k:int=i+dz+dx
							if land[3*k] not in [5,15] or plots[k] or not is_nan(deck[k]) or not is_nan(_terrain.water_height[k]):
								open=false
					if open:
						var dry:=rise<=.5 and kind==5 and _field.get_noise_2d(x*.26,z*.25)>-.14
						var id:=5 if dry else 1
						var scale:=clampf(.57+.78*pocket_edge,.62,1.08)
						var point:=edge-side*.13+along*(.16 if bits&64 else -.16)
						var turn:=Basis(Vector3.UP,(bits&3)*PI*.5)
						if not herbs.has(id):herbs[id]=[]
						herbs[id].append(Transform3D(turn.scaled(Vector3.ONE*scale),Vector3(point.x,y-.025,point.y)))
						pads.append(Vector4(point.x,point.y,.26*scale,.24*scale))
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
	if rows.is_empty() and spills.is_empty():return [owner,null,pads]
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
	if not spills.is_empty():
		var sheet:=MultiMesh.new()
		sheet.transform_format=MultiMesh.TRANSFORM_3D
		sheet.mesh=_rosette
		sheet.use_colors=true
		sheet.instance_count=spills.size()
		for i in spills.size():
			sheet.set_instance_transform(i,spills[i])
			var hue:=float(hash(spills[i].origin)&255)/255.
			sheet.set_instance_color(i,Color(.32,.39,.38).lerp(Color(.76,.69,.51),hue))
		var cover:=MultiMeshInstance3D.new()
		cover.multimesh=sheet
		cover.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		cover.name="SlateRosettes"
		node.add_child(cover)
	if not herbs.is_empty():_terrain.flora.plant(node,herbs)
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
