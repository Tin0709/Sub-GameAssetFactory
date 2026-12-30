extends RefCounted
## Exposed sediment on the wet side of a natural bank. The shelf never
## becomes a walking surface. Each 50 m tile owns its optional batches.
const Geology := preload("../ecology.gd")
const Quarry := preload("quarry.gd")
const Pond := preload("pond_bank.gd")
const Water := preload("water_response.gd")
const DIR := [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT]
const SIDE := 50
const REACH := 86.
const LIMIT := 84
# Wet end of paint_shingle in materials/shore_paint.gdshaderinc.
const SILT := Color(.354,.352,.368)
const CLAY := Color(.485,.397,.309)
const BEACH := Color(.748,.613,.424)

var variant := 0
var _shoal := 0
var _land
var _enabled := false
var _active := 0
var _mesh: Mesh
var _slate: Mesh
var _pages := {}
var _job := {}
# CPU placements belong to this valley only. Avoid keeping inactive meshes.
var _cache := {}
var _slate_rows := {}
var _profile := 0
var _step := PackedInt32Array()

func bind(w) -> void:
	clear()
	if not w.compact or w.mode!="World": return
	_land = w.valley
	_step = PackedInt32Array([_land.span.x,1,-_land.span.x,-1])
	variant = 7
	for i in range(8):
		if "cp16-apron-%d"%i in w.args: variant = i
	_shoal = 3
	for i in [0,1,2,3,4,5,6]:
		if "cp16-shoal-%d"%i in w.args: _shoal = i

func set_enabled(on: bool) -> void:
	_enabled = on and is_instance_valid(_land)
	if not _enabled: _reset()

func _reset() -> void:
	_job.clear()
	for page: Array in _pages.values():
		for j in range(1,page.size()):
			if is_instance_valid(page[j]):
				page[j].hide()
				page[j].queue_free()
	_pages.clear()
	_mesh = null
	_slate = null
	_active = 0

func clear() -> void:
	set_enabled(false)
	variant = 0
	_shoal = 0
	_cache.clear()
	_slate_rows.clear()
	_land = null

func frame(w) -> void:
	if not _enabled or not is_instance_valid(_land): return
	if variant!=_active:
		_reset()
		_active = variant
		if _profile!=_active:
			_profile = _active
			_cache.clear()
			_slate_rows.clear()
	if _active<1 or _active>7 or _land.nature_layer!=0: return
	# Flora owns the stone material. Never cache a missing batch at startup.
	if _shoal>0 and (not is_instance_valid(_land.flora) or not is_instance_valid(_land.flora.mat)): return
	var eye: Vector3 = w.street.player.global_position if w.lens_id<2 else w.focus
	var here := Vector2(eye.x,eye.z)
	if not _job.is_empty():
		if not is_instance_valid(_job.owner) or here.distance_squared_to(_job.center)>REACH*REACH:
			_job.clear()
	if _job.is_empty():
		for key in _pages.keys():
			if not is_instance_valid(_pages[key][0]): _pages.erase(key)
		var best := REACH*REACH
		var next := Vector2i.ZERO
		for key: Vector2i in _land.near:
			if _pages.has(key): continue
			var d := here.distance_squared_to(Vector2(key)+Vector2(25.,25.))
			if d<best:
				best = d
				next = key
		if best>=REACH*REACH: return
		if not _cache.has(next) and not _may_have_shelf(next):
			_cache[next] = []
		if _cache.has(next):
			_mount(next,_land.near[next],_cache[next])
			return
		var pad := 9 if _active>=3 else 2
		var pit := _shoal>0 and Quarry.PIT.intersects(Rect2(Vector2(next),Vector2(SIDE,SIDE)))
		if pit: pad = maxi(pad,6)
		_job = {"owner":_land.near[next],"key":next,"center":Vector2(next)+Vector2(25.,25.),
			"pad":pad,"row":-pad,"sites":{},"pit":pit,"scree":[],"notches":{}}
	_scan()
	if _job.row>=SIDE+_job.pad:
		_finish()
		_job.clear()

# A group must have its head in the owner tile. Use the native byte
# scan on dry pages instead of testing 68 x 68 samples in GDScript.
# The 0.5 m depth tag can appear in other channels: false positives
# simply fall through to the exact test in _scan().
func _may_have_shelf(key: Vector2i) -> bool:
	var start: Vector2i = key-_land.offset
	var stride: int = _land.span.x*3
	var pos := start.y*stride+start.x*3
	var bytes: PackedByteArray = _land.land
	for row in SIDE:
		if bytes.slice(pos,pos+SIDE*3).has(162): return true
		pos += stride
	return false

# Read across every seam, even when the next tile is unloaded. For a
# shoal, two heads can claim the same tip up to three cells from either
# side, and the rival can have a further three cells on its opposite arm.
func _scan() -> void:
	var origin: Vector2i = _job.key
	var offset: Vector2i = _land.offset
	var bounds: Vector2i = _land.span
	var land: PackedByteArray = _land.land
	var pad: int = _job.pad
	var rim := 4 if _active>=3 else 2
	var stop := mini(SIDE+pad,_job.row+(17 if _active>=3 else 15))
	var start := maxi(origin.x-pad,offset.x+rim)
	var end := mini(origin.x+SIDE+pad,offset.x+bounds.x-rim)
	for z in range(origin.y+_job.row,origin.y+stop):
		if z<offset.y+rim or z>=offset.y+bounds.y-rim: continue
		var i := (z-offset.y)*bounds.x+start-offset.x
		for x in range(start,end):
			var at := i*3
			# Blue stores 128 + 68 * depth. Use only the first half-metre shelf.
			if land[at]==4 and land[at+2]==162 and land[at+1]<64:
				var cell := Vector2i(x,z)
				if _job.pit and land[at+1]==0 and Quarry.PIT.has_point(Vector2(cell)):
					_notch(cell,i,land)
				else:
					_bank(cell,i,land)
			i += 1
	_job.row = stop

func _bank(cell: Vector2i, i: int, land: PackedByteArray) -> void:
	var a := -1
	var b := -1
	for d in 4:
		var k := land[3*(i+_step[d])]
		if k==4: continue
		if k!=3 and k!=5: return
		if a<0: a = d
		elif b<0 and d-a!=2: b = d
		else: return
	if a<0: return
	var point := Vector2(cell)+Vector2(.5,.5)
	if Quarry.PIT.grow(2.).has_point(point) or Quarry.FORK.grow(2.).has_point(point): return
	if Pond.STRIP.grow(2.).has_point(point): return
	for pier: Vector2 in Water.LANDINGS:
		if point.distance_squared_to(pier)<144.: return
	var top: PackedFloat32Array = _land.top
	var wet: PackedFloat32Array = _land.water_height
	var deck: PackedFloat32Array = _land.deck
	var plots: PackedByteArray = _land.plot_index
	var y := wet[i]
	if not is_finite(y) or absf(y-top[i]-.5)>.015: return
	var height := top[i+_step[a]]-y
	if _active>=3 and b>=0 and top[i+_step[a]]!=top[i+_step[b]]: return
	if b>=0: height = minf(height,top[i+_step[b]]-y)
	if height<.49 or height>1.01: return
	var reeds := 0
	for dz in range(-2,3):
		for dx in range(-2,3):
			var j := i+dz*_step[0]+dx
			if not is_nan(deck[j]): return
			var k := land[j*3]
			if k==4:
				# Includes all three white-water tags and any untagged drop.
				if land[3*j+1]>=64 or wet[j]!=y: return
				if _active>=3 and height<1. and land[3*i+1]==0 and land[3*j+1]==0:
					if _reed_bed(cell+Vector2i(dx,dz)):
						reeds += 1
						if reeds>=5: return
			elif absi(dx)<=1 and absi(dz)<=1:
				if plots[j] or (k!=3 and k!=5) or top[j]<y+.49: return
	# Preserve the open-water stamp of the resident still-water reed beds.
	# Use the grove's shelter envelope before its individual plant lottery.
	if land[3*i+1]==0 and _reed_bed(cell): return
	if _active>=3:
		# Wider reserve on either side of a bridge. Only the outer two
		# rings remain to be inspected after the common footprint test.
		for r in [3,4]:
			for u in range(-r,r):
				for d in 4:
					if not is_nan(deck[i+r*_step[d]+u*_step[(d+1)&3]]): return
	var seed_bits := _mix(i)
	var rank := (seed_bits&4095)+(975 if b>=0 else 0)
	if rank<1151 and _active<3: return
	_job.sites[cell] = [rank,seed_bits,a,b,height,y,i]

func _reed_bed(cell: Vector2i) -> bool:
	var shelter := smoothstep(-1.31,1.15,sin(cell.x*.24+cell.y*.19)+cos(cell.y*.35-cell.x*.04))
	var pocket := sin(cell.x*.382-cell.y*.184)+cos(cell.y*.711+cell.x*.179)
	return pocket>-.79+1.79*(1.-shelter)

# A flooded quarry notch has two perpendicular slate faces (15). Sand
# (5) often starts just one cell behind the rim. Keep the shallow reed
# stamp and any nearby plot, bridge or moving water clear of the stones.
func _notch(cell: Vector2i, i: int, land: PackedByteArray) -> void:
	var a := -1
	var b := -1
	for d in 4:
		var k := land[3*(i+_step[d])]
		if k==4: continue
		if k!=15: return
		if a<0: a = d
		elif b<0 and d-a!=2: b = d
		else: return
	if b<0: return
	var top: PackedFloat32Array = _land.top
	var wet: PackedFloat32Array = _land.water_height
	var deck: PackedFloat32Array = _land.deck
	var plots: PackedByteArray = _land.plot_index
	var y := wet[i]
	if not is_finite(y) or absf(y-top[i]-.5)>.015: return
	if absf(top[i+_step[a]]-y-.5)>.015 or absf(top[i+_step[b]]-y-.5)>.015: return
	for dz in range(-2,3):
		for dx in range(-2,3):
			var j := i+dz*_step[0]+dx
			if plots[j] or not is_nan(deck[j]): return
			var k := land[3*j]
			if k==4:
				if land[3*j+1]!=0 or wet[j]!=y: return
			elif (k!=5 and k!=15) or top[j]<y+.49: return
	# Fine stone dust collects in the inner angle, even beside the rushes.
	# Retain the empty wall between pockets instead of trimming the whole pit.
	if _shoal>=5 and not _reed_bed(cell) and Rect2i(_job.key,Vector2i(SIDE,SIDE)).has_point(cell):
		var face:Vector2=-DIR[a]
		var run:Vector2=-DIR[b]
		var roll:=sin(cell.x*.42+cell.y*.19)+cos(cell.y*.71-cell.x*.17)
		var fan:=smoothstep(-1.24,1.09,roll)
		var size:=float((_mix(i+983)>>7)&31)/31.
		var tint:=Color("72665d").lerp(Color("a39987"),.38*size+.31*fan).srgb_to_linear()
		var plate:=Vector2(cell)+Vector2(.5,.5)-(run+face)*.18
		if _shoal==5 and fan>.27:
			_add(_job.scree,plate,face,y,1.29+.69*fan,1.21+.92*size,.259+.191*fan,tint)
		elif _shoal==6 and fan>.09:
			_add(_job.scree,plate,face,y,1.77+.75*fan,1.35+.72*size,.343+.143*fan,tint)
			if fan>.57 and not _reed_bed(cell+Vector2i(run)):
				_add(_job.scree,plate+run*.86+face*.26,run,y,.81+.5*size,1.28,.13+.12*size,tint*.85)
	if _near_reeds(cell): return
	var bits := _mix(i+386)
	_job.notches[cell] = [bits&4095,bits,a,b,y]

func _near_reeds(cell: Vector2i) -> bool:
	var land: PackedByteArray = _land.land
	var i: int = _land.index(cell.x,cell.y)
	for dz in range(-1,2):
		for dx in range(-1,2):
			var at := 3*(i+dz*_step[0]+dx)
			if land[at]==4 and land[at+2]==162 and _reed_bed(cell+Vector2i(dx,dz)): return true
	return false

# A scattered broken lip versus a wider fall of stone which wraps over
# the adjacent returns. Both share the same heads across streaming seams.
func _wash(notches: Dictionary, bounds: Rect2i) -> Array:
	var items := []
	for cell: Vector2i in notches:
		var site: Array = notches[cell]
		if not bounds.has_point(cell) or not _wins(cell,site[0],notches,6,36): continue
		var bits: int = site[1]
		var face: Vector2 = -DIR[site[2]]
		var run: Vector2 = -DIR[site[3]]
		if (bits&0x20000)!=0:
			var swap := face
			face = run
			run = swap
		var mid := Vector2(cell)+Vector2(.5,.5)
		var root := mid-face*.1875-run*.0625
		var y: float = site[4]
		var span := float((bits>>12)&31)/31.
		var lift := float((bits>>23)&31)/31.
		var tone := float((bits>>18)&31)/31.
		var dye := Color(.76,.81,.88).lerp(Color(1.,.94,.81),tone)
		if _shoal==1:
			_chip(items,root,face,y,1.61+.42*span,1.02+.22*tone,.245+.105*lift,dye)
			_chip(items,mid+run*(.69+.19*span),run,y,.70+.25*tone,.84,.135+.068*tone,dye*.87)
			if lift>.37:
				_chip(items,mid+face*.69-run*.125,face,y,.67,.47+.22*span,.09+.065*span,dye*.79)
		elif _shoal>=3:
			# Fractured blocks reach the break in the quarry wall. Push
			# their tails downhill on the lake bed, away from dry land.
			var high:=.491+.16*lift if _shoal==3 else .54+.33*lift
			var crest:=mid+face*.1875+run*.25
			_chip(items,crest,face,y,2.11+.61*span,1.63+.41*tone,high,dye)
			_flank(items,mid,run,face,y,1.14+.22*tone,dye*.91)
			var tail:=mid+run*(1.03+.29*span)+face*.49
			if not _near_reeds(Vector2i(tail.floor())):
				_chip(items,tail,run,y,1.28+.43*tone,1.47,high*.69,dye*.86)
			if _shoal>=4 or span>.41:
				_flank(items,mid,face,run,y,.9+.47*lift,dye*.81)
			var toe:=mid+face*(1.27+.34*lift)+run*.5625
			if not _near_reeds(Vector2i(toe.floor())):
				_chip(items,toe,face,y,.95+.39*span,1.04,.15+.174*tone,dye*.82)
				if _shoal==4:
					_chip(items,toe+run*.6875+face*.5625,face,y,.7,.78,.13+.08*lift,dye*.72)
		else:
			_chip(items,root,face,y,2.07+.42*span,1.39+.24*tone,.318+.084*lift,dye)
			_flank(items,mid,run,face,y,.89+.34*tone,dye*.92)
			if span>.21:
				_flank(items,mid,face,run,y,.74+.28*lift,dye*.82)
			_chip(items,mid+face*(.68+.21*lift)+run*.375,face,y,1.02+.31*span,.69,.116+.053*tone,dye*.78)
		if items.size()>=LIMIT-6: break
	return items

func _flank(items: Array, mid: Vector2, along: Vector2, face: Vector2, y: float, size: float, dye: Color) -> void:
	# Turn with the actual stair, or continue along the straight wall.
	var next := mid+along-face
	if _land.land[3*_land.index(next.x,next.y)]!=4: next = mid+along
	var shelter := _near_reeds(Vector2i(next.floor()))
	if shelter: size = minf(size,.88)
	var center := next.lerp(mid,.25 if shelter else .125)-face*.0625
	_chip(items,center,face,y,1.49*size,1.06*size,.207*size,dye)

func _chip(items: Array, point: Vector2, face: Vector2, y: float, width: float, depth: float,
		rise: float, dye: Color) -> void:
	var p := point.snapped(Vector2.ONE/16.)
	var i: int = _land.index(p.x,p.y)
	if _land.land[3*i]!=4 or _land.land[3*i+2]!=162 or _land.water_height[i]!=y: return
	# Ecology.chip extends from -.44 to +.80. Bury the foot 5 cm in the
	# bed and encode the waterline relative to the instance, as in Grove.
	var scale_y := (.55+rise)/1.24
	var base := y+rise-.8*scale_y
	var basis := Basis(Vector3(face.y,0.,-face.x)*width,Vector3.UP*scale_y,Vector3(face.x,0.,face.y)*depth)
	items.append([Transform3D(basis,Vector3(p.x,base,p.y)),Color(dye.r,dye.g,dye.b),Color(y-.05-base,0.,0.,0.)])

func _wet_slate() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Geology.chip(st,Vector3.ZERO,Vector3.ONE,Color("655e5e"),Color("898684"),_land.flora.wet_stones)
	st.index()
	var result := st.commit()
	result.surface_set_material(0,_land.flora.mat)
	return result

func _mix(n: int) -> int:
	n = (((n>>16)^n)*0x45d9f3b)&0xffffffff
	n = (((n>>16)^n)*0x45d9f3b)&0xffffffff
	return (n>>16)^n

func _wins(cell: Vector2i, rank: int, sites: Dictionary, pad:=2, radius_squared:=5) -> bool:
	for dz in range(-pad,pad+1):
		for dx in range(-pad,pad+1):
			if dx*dx+dz*dz>radius_squared: continue
			var other := cell+Vector2i(dx,dz)
			if not sites.has(other): continue
			var score: int = sites[other][0]
			if score>rank or (score==rank and other>cell): return false
	return true

# Trace the actual wet chain to the next corner. A tip moves diagonally
# across a convex turn, then follows the other wall until it meets a notch.
func _arm(cell: Vector2i, wall: int, side: int, sites: Dictionary) -> Array[Vector2i]:
	var links: Array[Vector2i] = []
	var p := cell
	for hop in 3:
		var straight := p-Vector2i(DIR[side])
		var turn := straight+Vector2i(DIR[wall])
		if sites.has(straight) and sites[straight][2]==wall:
			p = straight
		elif sites.has(turn) and (sites[turn][2]==side or sites[turn][3]==side):
			p = turn
			var swap := side
			side = wall
			wall = swap
		else: break
		if sites[p][5]!=sites[cell][5] or sites[p][4]!=sites[cell][4]: break
		links.append(p)
		if sites[p][3]>=0:
			if sites[p][2]==sites[cell][2] and sites[p][3]==sites[cell][3]:
				return links
			break
	return []

# One high point per connected shoal. Competing heads cannot both stamp
# the same end, including when the intervening corner crosses a tile edge.
func _shoals(items: Array, sites: Dictionary, bounds: Rect2i) -> void:
	var heads := {}
	var claims := {}
	for cell: Vector2i in sites:
		var site: Array = sites[cell]
		if site[3]<0: continue
		var left := _arm(cell,site[2],site[3],sites)
		var right := _arm(cell,site[3],site[2],sites)
		if left.is_empty() and right.is_empty(): continue
		var bits: int = site[1]
		var rank: int = site[0]+(2700 if not left.is_empty() and not right.is_empty() else 0)
		if rank<=1750: continue
		if left.is_empty() or (not right.is_empty() and (bits&0x20000)!=0):
			var swap := left
			left = right
			right = swap
		var reach := left.size()+right.size()
		if reach>4 or (reach==4 and (bits&0x20000)!=0) or (mini(left.size(),right.size())>1 and (bits&0x40000)!=0):
			right = []
		heads[cell] = [rank,left,right]
		for p: Vector2i in left+right:
			if claims.has(p):
				var other: Vector2i = claims[p]
				if heads[other][0]>rank or (heads[other][0]==rank and other>cell): continue
			claims[p] = cell
	for cell: Vector2i in heads:
		if not bounds.has_point(cell) or not _wins(cell,heads[cell][0],heads,4,17): continue
		var left: Array = heads[cell][1]
		var right: Array = heads[cell][2]
		var taken := false
		for p: Vector2i in left+right:
			if claims[p]!=cell:
				taken = true
				break
		if taken: continue
		# Some exposed heads are scoured clean where another lobe
		# starts close along the same watercourse.
		if _active==7 and (sites[cell][1]&0x18000000)==0: continue
		_lobe(items,cell,sites[cell],0,1)
		for chain: Array in [left,right]:
			for j in chain.size():
				var p: Vector2i = chain[j]
				_lobe(items,p,sites[p],j+1,chain.size())
		if items.size()>=LIMIT-4: break

func _lobe(items: Array, cell: Vector2i, site: Array, step: int, length: int) -> void:
	var bits: int = site[1]
	var a: int = site[2]
	var b: int = site[3]
	if b>=0 and (bits&0x20000)!=0:
		var swap := a
		a = b
		b = swap
	var face: Vector2 = -DIR[a]
	var root := Vector2(cell)+Vector2(.5,.5)-face*.1875
	if b>=0: root += DIR[b]*.0625
	var broad := float((bits>>12)&31)/31.
	var hue := float((bits>>19)&15)/15.
	var lift := float((bits>>23)&31)/31.
	var sand: bool = _land.land[3*(site[6]+_step[a])]==5
	var dye := SILT.lerp(CLAY,.82 if sand else .55)
	dye = dye.lerp(BEACH,(.225 if sand else .16)+.14*hue).srgb_to_linear()
	var fade := float(step)/float(length)
	var rise := .329+.076*lift+.066*(float(site[4])-.5) if step==0 else .274-.12*fade+.062*lift
	var width := (1.89 if step==0 else 1.44)+.39*broad
	var depth := (1.48 if step==0 else 1.19)+.28*hue
	if _active>=4:
		rise *= .92 if step==0 else .83
		width = (2.36 if step==0 else 1.51)+.31*broad
		depth += .25*(1.-fade)
		dye = dye.lerp(SILT.srgb_to_linear(),.28)
	if _active==7:
		var reach:=float((bits>>13)&63)/63.
		depth*=.72+.33*reach
		width*=.82+.20*lift
		dye*=.86+.09*lift-.04*fade
	_add(items,root,face,site[5],width,depth,rise,dye*(1.-.15*fade))

func _finish() -> void:
	var owner: Node3D = _job.owner
	var sites: Dictionary = _job.sites
	var bounds := Rect2i(_job.key,Vector2i(SIDE,SIDE))
	var items := []
	if _active>=3:
		_shoals(items,sites,bounds)
	else:
		for cell: Vector2i in sites:
			if not bounds.has_point(cell) or not _wins(cell,sites[cell][0],sites): continue
			_group(items,cell,sites[cell])
			if items.size()>=LIMIT-2: break
	if not _job.scree.is_empty():items.append_array(_job.scree)
	if not _job.notches.is_empty():
		_slate_rows[_job.key] = _wash(_job.notches,bounds)
	_cache[_job.key] = items
	_mount(_job.key,owner,items)

func _mount(key: Vector2i, owner: Node3D, items: Array) -> void:
	_pages[key] = [owner]
	if not items.is_empty():
		if not _mesh: _mesh = _plate()
		_pages[key].append(_batch(owner,items,_mesh,false))
	if _slate_rows.has(key) and not _slate_rows[key].is_empty():
		if not _slate: _slate = _wet_slate()
		_pages[key].append(_batch(owner,_slate_rows[key],_slate,true))

func _batch(owner: Node3D, items: Array, mesh: Mesh, wet: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.use_colors = true
	mm.use_custom_data = wet
	mm.instance_count = items.size()
	for j in items.size():
		mm.set_instance_transform(j,items[j][0])
		mm.set_instance_color(j,items[j][1])
		if wet: mm.set_instance_custom_data(j,items[j][2])
	var patch := MultiMeshInstance3D.new()
	patch.name = "CP16QuarryWash" if wet else "CP16BankApron"
	patch.multimesh = mm
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.visibility_range_end = 86.
	owner.add_child(patch)
	return patch

func _group(items: Array, cell: Vector2i, site: Array) -> void:
	var bits: int = site[1]
	var a: int = site[2]
	var b: int = site[3]
	if b>=0 and (bits&0x20000)!=0:
		var tmp := a
		a = b
		b = tmp
	var face: Vector2 = -DIR[a]
	var run := Vector2(face.y,-face.x)
	# The side runner grows out of the notch and along the free wall.
	if b>=0: run = -DIR[b]
	elif (bits&0x40000)!=0: run = -run
	var mid := Vector2(cell)+Vector2(.5,.5)
	var y: float = site[5]
	var height: float = site[4]
	var sand: bool = _land.land[3*(site[6]+_step[a])]==5
	var reach := float((bits>>12)&31)/31.
	var split := float((bits>>19)&15)/15.
	var tone := float((bits>>23)&15)/15.
	var dye := SILT.lerp(CLAY,.76 if sand else .49)
	var root := mid-face*.3125
	if b>=0: root -= run*.125
	if _active==1:
		# A broad slumped tongue. Its dipped end trails into the shallows.
		dye = dye.lerp(BEACH,(.21 if sand else .13)+.15*tone).srgb_to_linear()
		var rise := minf(.34,height*(.415+.21*split))
		_add(items,root,face,y,1.56+.82*reach,.95+.29*split,rise,dye)
		_add(items,mid+run*(.5+.32*reach)-face*.0625,face,y,
			.81+.49*split,.69+.21*reach,.129+.049*tone,dye*.79)
		if tone>.58 and b>=0:
			_add(items,mid+face*.32-run*.25,run,y,.91,.78,.138,dye*.71)
	else:
		# Broken, higher back plates and a low flooded spur on alternating sides.
		dye = dye.lerp(BEACH,.09+.19*tone).srgb_to_linear()
		var rise := minf(.49,height*(.55+.30*reach))
		_add(items,root,face,y,.93+.65*split,.84+.26*reach,rise,dye)
		var nose := mid+run*(.31+.27*split)+face*(.03+.17*tone)
		_add(items,nose,run,y,.59+.47*reach,.84+.39*split,.15+.085*tone,dye*.81)
		if reach>.28 or b>=0:
			_add(items,mid+face*.43-run*(.125+.19*tone),face,y,
				.55+.44*tone,.61+.24*split,.125+.039*split,dye*.73)

func _add(items: Array, point: Vector2, face: Vector2, y: float, width: float, depth: float,
		rise: float, ink: Color) -> void:
	var p := point.snapped(Vector2.ONE/16.)
	var i: int = _land.index(p.x,p.y)
	if _land.land[3*i]!=4 or _land.water_height[i]!=y: return
	if _land.land[3*i+1]==0 and _reed_bed(Vector2i(p.floor())): return
	var basis := Basis(Vector3(face.y,0.,-face.x)*width,Vector3.UP*rise,Vector3(face.x,0.,face.y)*depth)
	items.append([Transform3D(basis,Vector3(p.x,y,p.y)),Color(ink.r,ink.g,ink.b)])

# The local origin is at water level. Both profiles reach below the 0.5 m
# bed even at minimum scale. A shaded bevel, never a bright foam line,
# joins their tops to the water. Horizontal measurements are sixteenths.
func _plate() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv2(Vector2.ZERO)
	# Static earth for a continuous shoal. The comparison profiles retain
	# the cut-hay tag and its per-fragment light switch.
	st.set_uv(Vector2(.25 if _active>=3 else .3125,0.))
	var ring := [Vector2(-8,-4),Vector2(-4,-8),Vector2(6,-8),Vector2(8,1),
		Vector2(3,7),Vector2(-4,8),Vector2(-8,3)]
	if _active==2:
		ring = [Vector2(-8,-5),Vector2(3,-8),Vector2(8,-5),Vector2(8,5),
			Vector2(1,8),Vector2(-8,4)]
	var bevel := .68 if _active==1 else .78 if _active>=3 else .84
	var roll := 1.24 if _active==1 else 1.84 if _active>=3 else .69
	if _active>=4:
		# A broad slope into the shallows leaves a quiet break in the
		# square shore. The ledge is narrower in the vertical direction.
		ring = [Vector2(-8,-8),Vector2(8,-8),Vector2(8,3),Vector2(5,7),
			Vector2(-6,8),Vector2(-8,4)]
		bevel = .44
		roll = 4.5
		if _active==5 or _active==7: roll = 34.
		if _active==6:
			bevel = .62
			roll = 127.
	for j in ring.size():
		var a: Vector2 = ring[j]/16.
		var b: Vector2 = ring[(j+1)%ring.size()]/16.
		var outward := Vector3(b.y-a.y,0.,a.x-b.x).normalized()
		var cap_a := Vector3(a.x*bevel,_lip(a),a.y*bevel)
		var cap_b := Vector3(b.x*bevel,_lip(b),b.y*bevel)
		var toe_a := Vector3(a.x,-.14,a.y)
		var toe_b := Vector3(b.x,-.14,b.y)
		st.set_normal(Vector3.UP)
		st.set_color(Color.WHITE)
		st.add_vertex(cap_a)
		st.add_vertex(cap_b)
		st.add_vertex(Vector3(0.,1.,-.125))
		st.set_normal((outward+Vector3.UP*roll).normalized())
		for idx in [0,1,2,2,3,0]:
			var v := toe_a if idx==0 else toe_b if idx==1 else cap_b if idx==2 else cap_a
			var f := .47 if idx<2 else .87
			if _active>=3: f = .66 if idx<2 else .92
			if _active>=4: f = .79 if idx<2 else .98
			st.set_color(Color(f,f,f))
			st.add_vertex(v)
		st.set_normal(outward)
		st.set_color(Color(.35,.35,.35))
		for idx in [0,1,2,2,3,0]:
			var v := toe_a if idx==0 or idx==3 else toe_b
			if idx<2: v.y = -4.5
			st.add_vertex(v)
	st.index()
	var result := st.commit()
	result.surface_set_material(0,_land.flora.mat)
	return result

func _lip(v: Vector2) -> float:
	if _active==1: return .70-.52*v.y-.23*v.x
	if _active>=4: return .74-.36*v.y+.02*v.x
	if _active>=3: return .806-.246*v.y+.09*v.x
	return .905-.125*v.y
