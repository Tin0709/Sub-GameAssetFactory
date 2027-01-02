extends RefCounted
## Optional CP16 water response on the existing terrain materials.
## No replacement shader, reflection viewport or changes to light ownership.
const PARAMETERS = [&"cp16_tide", &"cp16_water", &"cp16_falls", &"cp16_current", &"cp16_stream_shade", &"cp16_ripples",
		&"cp16_stream_count", &"cp16_mouth_bounds", &"cp16_mouths", &"cp16_riffles", &"cp16_sluices",
		&"cp16_span", &"cp16_axis", &"cp16_head", &"cp16_guide", &"cp16_ed_rests"]
# Endpoints and half extents of the two landings in cp14/landmarks.gd.
const LANDINGS = {Vector2(-289., 393.): Vector2(3.4, 1.305),
		Vector2(425., 282.): Vector2(2.8, 1.56)}
var _world
var _materials: Array[ShaderMaterial] = []
var _original := {}
var _crossings := []
var _last := Vector2.INF
var _nearest := -2
var _guide := Vector4.INF

# Compile equal-level joins once, independent of the camera and the
# active terrain pages. Raster order lets adjacent edges share one run.
const DIRECTIONS := [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
const RUN_LIMIT := 8
# Match all three waterfall arrays in water_response.gdshaderinc.
const DROP_LIMIT := 13
const WET_CHIP := 18
const EDDY := 256
const EDDY_SLATE := 512
const EDDY_SELECT := 1024
const EDDY_SPUR := 2048
const EDDY_TRANSMISSION := 4096
const EDDY_GAPS := 8192
# Same half-span as cp16_ed_apply. Ordinary sills measure about 8 m
# from the centre to a bank. The broad reaches exceed 16 m per side.
const EDDY_HALF_SPAN := 12.
var _bars := {}
var _stones := {}
var _layer := -1
var _bank := false
var _bar_at := Vector2.INF
var _mouths := PackedVector4Array()
var _riffles := PackedVector4Array()
var _sluices := PackedVector4Array()
var _eddy_slots := PackedVector4Array()
var _stream_count := Vector2i.ZERO
var _mouth_bounds := Vector4.ZERO

func _trace(v, rollers:bool, rapids:bool) -> void:
	var cells:PackedByteArray = v.land
	var water:PackedFloat32Array = v.water_height
	var size:Vector2i = v.span
	var origin:Vector2i = v.offset
	if water.size()!=size.x*size.y:return
	var mode:=_ripple_mode(_world.args) if rapids else 0
	var half_stones:=(mode&EDDY_SLATE)!=0 and ((mode&EDDY_SELECT)==0 or (mode&EDDY_SPUR)!=0)
	if (mode&EDDY_SLATE)!=0:
		_eddy_slots.resize(DROP_LIMIT)
		_eddy_slots.fill(Vector4.ONE*128.)
	var offsets := [-3,3,-3*size.x,3*size.x]
	var runs := [{},{}]
	var falls := {}
	var headings := {}
	var at := cells.find(4)
	while at>=0:
		if at%3==0 and cells[at+1]>0 and cells[at+1]<128:
			var id := at/3
			var x := id%size.x
			var z := id/size.x
			var crest := cells[at+1]>=64
			for j in 4:
				var next:int = at+offsets[j]
				if next<0 or next>=cells.size() or (j==0 and x==0) or (j==1 and x==size.x-1):continue
				if cells[next]!=4:continue
				var side:Vector2i = DIRECTIONS[j]
				if not crest and cells[next+1]==0 and water[id]==water[next/3]:
					var edges:Dictionary = runs[j>>1]
					var axis := Vector2i(absi(side.y),absi(side.x))
					var end := Vector2i(x,z)+origin+side.max(Vector2i.ZERO)+axis
					edges[end]=edges.get(end-axis,end-axis)
					edges.erase(end-axis)
				elif crest and cells[next+1]>>6==2:
					var drop := water[id]-water[next/3]
					var tall := rapids and (is_equal_approx(drop,2.) or is_equal_approx(drop,3.))
					if not is_equal_approx(drop,.5) and not (rollers and is_equal_approx(drop,1.)) and not tall:continue
					# Doubled coordinates identify edge midpoints exactly.
					var mid_edge := 2*(Vector2i(x,z)+origin)+Vector2i.ONE+side
					falls[mid_edge]=Vector2(water[id],drop)
					if rollers:
						var angle := (float(cells[at+1]&63)-1.)*(TAU/62.)-PI
						headings[mid_edge]=Vector2.from_angle(angle)
		at=cells.find(4,at+1)
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for edges:Dictionary in runs:
		for end:Vector2i in edges:
			var start:Vector2i=edges[end]
			var mid:=Vector2(start+end)*.5
			var half_span:=Vector2(end-start)*.5
			_mouths.append(Vector4(mid.x,mid.y,half_span.x,half_span.y))
			lo=lo.min(Vector2(start))
			hi=hi.max(Vector2(end))
	if not _mouths.is_empty():_mouth_bounds=Vector4(lo.x,lo.y,hi.x,hi.y)
	# Link only edges that share both levels. Average their flow vectors
	# to keep foam aligned with the stream around each corner.
	for seed:Vector2i in falls.keys():
		if not falls.has(seed):continue
		var level:Vector2=falls[seed]
		falls.erase(seed)
		var chain:Array[Vector2i]=[seed]
		var total:=Vector2.ZERO
		var heading:=Vector2.ZERO
		var i:=0
		while i<chain.size():
			var here:=chain[i]
			total+=Vector2(here)*.5
			if rollers:heading+=headings[here]
			i+=1
			for d:Vector2i in DIRECTIONS:
				for adj:Vector2i in [here+2*d,here+d+Vector2i(d.y,-d.x)]:
					if falls.get(adj)!=level:continue
					falls.erase(adj)
					chain.append(adj)
		var middle:=total/float(chain.size())
		var radius:=0.
		for q in chain:radius=maxf(radius,middle.distance_to(Vector2(q)*.5))
		_riffles.append(Vector4(middle.x,middle.y,(radius+2.)*(radius+2.),level.x))
		if rollers:
			heading=heading.normalized()
			var width:=0.
			if rapids and (level.y>.75 or half_stones):
				width=_bar_sites(v,chain,middle,heading,level)
			_sluices.append(Vector4(heading.x,heading.y,level.y,width))
	# Leave a different survey on its original treatment if it cannot fit.
	_stream_count=Vector2i(_mouths.size() if _mouths.size()<=RUN_LIMIT else 0,
			_riffles.size() if _riffles.size()<=(DROP_LIMIT if rapids else RUN_LIMIT) else 0)
	if _stream_count.y==0:_bars.clear()
	_mouths.resize(RUN_LIMIT)
	_riffles.resize(DROP_LIMIT)
	if rollers:_sluices.resize(DROP_LIMIT)

# Grove's two chipped stones already carry the wet line and local stone
# grain. Their top and foot are +.403 and -.8494 in mesh coordinates.
# Seat one shard into the lip, the second into the bed just downstream.
func _chip(rows:Array,point:Vector2,turn:Basis,water:float,foot:float,rise:float,width:float,depth:float,tone:float) -> void:
	var scale_y:=(water+rise-foot)/1.2524
	var base:=water+rise-.403*scale_y
	var pose:=Transform3D(turn.scaled_local(Vector3(width,scale_y,depth)),Vector3(point.x,base,point.y))
	rows.append([pose,Color(water-base,.44,0.,0.),Color(tone,tone*1.02,tone*1.06)])

# A convex nose has one upper cell sharing two perpendicular faces with
# the pool below. Reserve a water-only 4 x 4 footprint around that vertex
# and reject planted gravel, fords and bridge decks at the contact.
func _corner_dir(v,corner:Vector2,level:Vector2) -> Vector2:
	var outwards:=Vector2.ZERO
	for dz in range(-2,2):
		for dx in range(-2,2):
			var delta:=Vector2(dx+.5,dz+.5)
			var cell:=corner+delta
			var idx:int=v.index(cell.x,cell.y)
			if v.land[3*idx]!=4 or not is_nan(v.deck[idx]):return Vector2.ZERO
			var above:bool=is_equal_approx(v.water_height[idx],level.x)
			if not above and not is_equal_approx(v.water_height[idx],level.x-level.y):return Vector2.ZERO
			if absf(delta.x)>.5 or absf(delta.y)>.5:continue
			var depth:int=v.land[3*idx+2]
			if depth<196:return Vector2.ZERO
			var band:int=v.land[3*idx+1]>>6
			if depth<=226 and band>0:
				var limit:=74 if band==1 else (46 if band==2 else 18)
				if (hash(Vector2i(cell.floor()))&255)<limit:return Vector2.ZERO
			if above:
				if not outwards.is_zero_approx():return Vector2.ZERO
				outwards=-2.*delta
	return outwards

# One cap with two lower, offset shelves. The cap sits back on the high
# cell and each toe stands on its own bed. All three use the wet mesh.
func _corner_rocks(v,rows:Array,corner:Vector2,across:Vector2,heading:Vector2,level:Vector2) -> void:
	var down:=Vector2(across.x,0.) if absf(heading.x)>absf(heading.y) else Vector2(0.,across.y)
	var flank:=across-down
	var turn:=Basis(Vector3.UP,atan2(down.x,down.y))
	var cross_turn:=Basis(Vector3.UP,atan2(flank.x,flank.y))
	var bits:=hash(Vector2i(corner))
	var cut:=float(bits&255)/255.
	var rake:=float((bits>>8)&255)/255.
	var pool:=level.x-level.y
	var front:=corner+down*(.52+.19*cut)-flank*(.13+.25*rake)
	var side:=corner+flank*(.56+.17*rake)-down*(.28+.19*cut)
	var a:float=v.top[v.index(front.x,front.y)]-.05
	var b:float=v.top[v.index(side.x,side.y)]-.05
	var cap:=corner-down*(.23+.17*rake)-flank*(.16+.18*cut)
	_chip(rows,cap,turn,level.x,minf(a,b),.106+.19*cut,2.56+.59*rake,2.11+.33*cut,.67+.16*rake)
	_chip(rows,front,turn,pool,a,.047+level.y*(.39+.24*rake),2.06-.40*cut,1.49+.28*rake,.69+.14*cut)
	_chip(rows,side,cross_turn,pool,b,.07+level.y*(.68-.22*cut),1.58+.33*cut,1.35+.22*rake,.73+.13*(1.-rake))

# Only the little downstream shards may step beyond the central 2 x 2.
# Recheck their beds and Grove occupancy within the reserved footprint.
func _scatter_toe(v,rows:Array,point:Vector2,turn:Basis,pool:float,size:float,tone:float) -> void:
	var i:int=v.index(point.x,point.y)
	if not is_equal_approx(v.water_height[i],pool):return
	var depth:int=v.land[3*i+2]
	if depth<196:return
	var band:int=v.land[3*i+1]>>6
	if depth<=226 and band>0:
		var limit:=74 if band==1 else (46 if band==2 else 18)
		if (hash(Vector2i(point.floor()))&255)<limit:return
	_chip(rows,point,turn,pool,v.top[i]-.05,.13*size,size,.73*size,tone)

# The inside of a bend collects low, overlapping plates. At broad
# metre-high sills let the surveyed bed decide which spurs remain exposed.
func _stepped_rocks(v,rows:Array,corner:Vector2,across:Vector2,heading:Vector2,level:Vector2,bank:float) -> void:
	var down:=Vector2(across.x,0.) if absf(heading.x)>absf(heading.y) else Vector2(0.,across.y)
	var flank:=across-down
	var turn:=Basis(Vector3.UP,atan2(down.x,down.y))
	var cross_turn:=Basis(Vector3.UP,atan2(flank.x,flank.y))
	var bits:=hash(Vector2i(corner))
	var cut:=float(bits&255)/255.
	var rake:=float((bits>>8)&255)/255.
	var pool:=level.x-level.y
	var front:=corner+down*.5-flank*.5
	var side:=corner+flank*.5-down*.5
	var a:float=v.top[v.index(front.x,front.y)]-.05
	var b:float=v.top[v.index(side.x,side.y)]-.05
	var broad:=level.y>.75
	var low:bool=pool-minf(a,b)<1.8 if broad else bank*heading.cross(across)<0.
	if low:
		# A slumped group never breaks the upper waterline. One broad
		# foot occupies the pool and the chips trail away on one side.
		front=corner+down*(.27+.14*rake)-flank*.14
		side=corner+flank*(.58+.16*cut)-down*.44
		_chip(rows,front,turn if broad else cross_turn,pool,a,level.y*(.49+.14*rake),
				2.71+.36*cut,1.69+.22*rake,.62+.13*cut)
		_chip(rows,side,cross_turn,pool,b,.044+level.y*(.29+.12*cut),
				1.66+.18*rake,1.61,.68+.11*rake)
		var tail:=corner+down*.77+flank*(.68+.19*rake)
		_chip(rows,tail,turn,pool,v.top[v.index(tail.x,tail.y)]-.05,
				.083+.13*cut,1.24,.89+.26*rake,.77)
		_scatter_toe(v,rows,corner+down*1.26-flank*(.36+.39*cut),cross_turn,pool,.71+.28*rake,.72)
		_scatter_toe(v,rows,corner+flank*1.32+down*(.32+.16*rake),turn,pool,.54+.18*cut,.84)
		return
	# A narrower exposed spur is buttressed on the pool side, so even
	# the full step has a broad, wet base rather than a tall dark shaft.
	var cap:=corner-down*(.22+.11*rake)-flank*(.16+.22*cut)
	front=corner+down*(.43+.13*rake)-flank*.11
	side=corner+flank*(.68+.10*cut)-down*(.34+.26*rake)
	_chip(rows,cap,turn,level.x,minf(a,b),(.064 if broad else .114)+.112*cut,
			(1.98 if broad else 2.42)+.41*rake,1.97+.27*cut,.67+.14*rake)
	_chip(rows,front,turn,pool,a,level.y*(.61+.15*rake),2.39+.38*cut,1.65,.71+.12*cut)
	_chip(rows,side,cross_turn,pool,b,.061+level.y*(.31+.14*cut),1.53,1.32+.27*rake,.69+.14*rake)
	_scatter_toe(v,rows,corner+down*1.21+flank*(.46+.29*rake),cross_turn,pool,.91+.20*cut,.79)

func _corner_sites(v,rows:Array,chain:Array[Vector2i],middle:Vector2,axis:Vector2,heading:Vector2,level:Vector2,width:float) -> Vector4:
	var seen:={}
	var tips:Array[Vector4]=[]
	for q in chain:
		var end:=Vector2i.DOWN if (q.x&1)==0 else Vector2i.RIGHT
		for vertex:Vector2i in [q-end,q+end]:
			if seen.has(vertex):continue
			seen[vertex]=true
			var corner:=Vector2(vertex)*.5
			var span:=absf((corner-middle).dot(axis))
			if span<2.15 or width-span<1.75:continue
			var across:=_corner_dir(v,corner,level)
			if not across.is_zero_approx():tips.append(Vector4(corner.x,corner.y,across.x,across.y))
	var slots:=Vector4.ONE*128.
	var count:=0
	for bank:float in [-1.,1.]:
		var targets:Array[float]=[.47+.108*bank]
		if width>=EDDY_HALF_SPAN:
			targets[0]=.61+.04*bank
			targets.append(.30-.04*bank)
		for target in targets:
			var chosen:=Vector4.ZERO
			var best:=INF
			for tip in tips:
				var offset:=(Vector2(tip.x,tip.y)-middle).dot(axis)
				if offset*bank<0.:continue
				if count>0 and absf(offset-slots[count-1])<3.25:continue
				var score:=absf(offset*bank-target*width)
				if score>=best:continue
				best=score
				chosen=tip
			if best==INF:continue
			var anchor:=Vector2(chosen.x,chosen.y)
			if "cp16-eddy-4" not in _world.args:
				_stepped_rocks(v,rows,anchor,Vector2(chosen.z,chosen.w),heading,level,bank)
			else:
				_corner_rocks(v,rows,anchor,Vector2(chosen.z,chosen.w),heading,level)
			slots[count]=(anchor-middle).dot(axis)
			count+=1
	return slots

# Distances are measured across the current, so turning a corner does not
# restart the pattern. Keep a broad central chute between the two banks.
func _bar_sites(v,chain:Array[Vector2i],middle:Vector2,heading:Vector2,level:Vector2) -> float:
	var axis:=Vector2(-heading.y,heading.x)
	var width:=0.
	for q in chain:width=maxf(width,absf((Vector2(q)*.5-middle).dot(axis)))
	if width<6.:return 0.
	if "cp16-rapids-water" in _world.args or not v.flora.wet_stones:return width
	var mode:=_ripple_mode(_world.args)
	var broken_sill:=(mode&32)!=0
	var selective:=(mode&EDDY_SELECT)!=0
	if (mode&EDDY_SPUR)!=0 and _sluices.size()<_eddy_slots.size() and (level.y<.75 or (level.y<=1. and width>=EDDY_HALF_SPAN)):
		var group:=[]
		_eddy_slots[_sluices.size()]=_corner_sites(v,group,chain,middle,axis,heading,level,width)
		_batch(v,middle,group)
		return width
	var eddy:=level.y<=1. and _sluices.size()<_eddy_slots.size() and (not selective or width>=EDDY_HALF_SPAN)
	var pattern:=hash(Vector2i(middle.floor())) if eddy else 0
	var slots:=Vector4.ONE*128.
	var count:=0
	var rows:=[]
	for bank:float in [-1.,1.]:
		# Same two shoulders as the foam mask in cp16_cataract.
		var gaps:Array[float]=[1.73+.41*bank,width*.68+.48*bank]
		if eddy:
			# Vary the arm lengths on each bank. On narrow runs leave
			# one inner opening clear, always preserving the middle.
			var arm:=(pattern>>(8 if bank>0. else 0))&255
			gaps[0]=maxf(1.2,width*(.13+.006*(arm&15)))
			gaps[1]=width*(.56+.009*(arm>>4))
			if width<10. and (bank>0.)==((pattern&65536)!=0):gaps.pop_back()
		for gap:float in gaps:
			var wanted:=(width-gap)*bank
			var best:=1.85 if eddy else .73
			var join:=Vector2.ZERO
			var down:=Vector2.ZERO
			var landing:=-1
			for q in chain:
				var at:=Vector2(q)*.5
				var error:=absf((at-middle).dot(axis)-wanted)
				if error>(1.15 if eddy else .72):continue
				var side:=Vector2.RIGHT if (q.x&1)==0 else Vector2.DOWN
				var a:int=v.index(at.x-side.x*.5,at.y-side.y*.5)
				var b:int=v.index(at.x+side.x*.5,at.y+side.y*.5)
				if not is_nan(v.deck[a]) or not is_nan(v.deck[b]):continue
				if v.water_height[a]<v.water_height[b]:
					side=-side
					b=a
				# Favour the outer face. Avoid a second foot where the
				# underlying channel already grew a large gravel cap.
				var cell:=Vector2i((at+side*.5).floor())
				var taken:bool=v.land[3*b+2]<=226 and (hash(cell)&255)<46
				var score:=error-.23*heading.dot(side)+(.42 if taken else 0.)
				if eddy:
					var up:=at-side*.5
					var above:int=v.index(up.x,up.y)
					if taken or (v.land[3*above+2]<=226 and (hash(Vector2i(up.floor()))&255)<74):continue
					# Bias the cap toward the short return around a turn.
					score=error+.68*absf(heading.dot(side))
				if score>=best:continue
				best=score
				join=at
				down=side
				landing=b
			if landing<0:continue
			var bits:=hash(Vector2i(join*2.))
			var cut:=float(bits&255)/255.
			var turn:=Basis(Vector3.UP,atan2(down.x,down.y))
			var pool:=level.x-level.y
			if eddy:
				# Straddle the actual edge, with a lower, asymmetric toe in
				# the landing cell. Send only successfully seated positions
				# to the water shader, in its own cross-stream coordinates.
				slots[count]=(join-middle).dot(axis)
				count+=1
				# Keep the broad-fall caps low and set back into the
				# upper bed, exposing only the tapered front at the lip.
				var cap:=join-down*(.22 if selective else .07)
				var rise:=.054+.108*cut if selective else .092+.24*cut
				var breadth:=1.34+.42*cut if selective else 1.13+.56*cut
				_chip(rows,cap,turn,level.x,v.top[landing]-.05,rise,
						breadth,1.12-.18*cut,.71+.16*cut)
				var heel:=join+down*.56+Vector2(down.y,-down.x)*(.23 if bits&256 else -.23)
				_chip(rows,heel,turn,pool,v.top[landing]-.05,.12+(.12+.18*level.y)*(1.-cut),
						.66+.36*(1.-cut),.78,.87-.19*cut)
				continue
			if broken_sill:
				# Leave the fall visible behind the cap. These two fragments
				# rise from the plunge bed, not through the full water column.
				var floor_y:float=v.top[landing]-.05
				var lift:=.23+(.12+.18*cut)*level.y
				_chip(rows,join+down*.21,turn,pool,floor_y,lift,1.02,.83,.78+.13*cut)
				var shard:=join+down*.68+Vector2(down.y,-down.x)*(.21 if bits&256 else -.21)
				_chip(rows,shard,turn,pool,floor_y,.13+.16*(1.-cut),.55,.52,.83-.16*cut)
				continue
			# The upper fragment straddles the true vertical sheet. Its
			# toe ends under the plunge pool, with no floating underside.
			_chip(rows,join-down*.065,turn,level.x,pool-.14,.08+.17*cut,
					1.02,.76+.22*cut,.69+.16*cut)
			var toe:=join+down*.56+Vector2(down.y,-down.x)*(.16 if bits&256 else -.16)
			_chip(rows,toe,turn,pool,v.top[landing]-.05,.17+(.16+.16*level.y)*(1.-cut),
					.70,.75,.86-.19*cut)
	if eddy:_eddy_slots[_sluices.size()]=slots
	_batch(v,middle,rows)
	return width

func _batch(v,middle:Vector2,rows:Array) -> void:
	if not rows.is_empty():
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=v.flora.herbs[WET_CHIP]
		mm.use_custom_data=true
		mm.use_colors=true
		mm.instance_count=rows.size()
		for i in rows.size():
			mm.set_instance_transform(i,rows[i][0])
			mm.set_instance_custom_data(i,rows[i][1])
			mm.set_instance_color(i,rows[i][2])
		_bars[middle]=mm

# One local batch per nearby fall. Never edit the streamer's plant groups.
func _show_bars(target:Vector2,layer:int) -> void:
	_layer=layer
	for at:Vector2 in _bars:
		if layer!=0 or at.distance_squared_to(target)>60.*60.:
			if _stones.has(at):
				var old:MultiMeshInstance3D=_stones[at]
				if is_instance_valid(old):
					old.hide()
					old.queue_free()
				_stones.erase(at)
		elif not _stones.has(at):
			var node:=MultiMeshInstance3D.new()
			node.name="RiverSlate"
			node.multimesh=_bars[at]
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_world.valley.add_child(node)
			_stones[at]=node

func bind(w) -> void:
	clear()
	_world = w
	for mat in [w.valley.mat, w.valley.park]:
		if mat is ShaderMaterial and mat.shader and mat not in _materials:
			_materials.append(mat)
	if not w.compact:
		return
	for row in w.valley.survey.bridges:
		# Only narrow single-span timber crossings. Wider roads use
		# mitred joints and different columns in cp14/crossings.gd.
		if row[4] > 4.:
			continue
		var first := Vector2(row[0],row[1])
		var end := Vector2(row[2],row[3])
		var center := (first+end)*.5
		var run := first.distance_to(end)
		var axis := first.direction_to(end)
		var pitch := run / ceilf(run/7.)
		_crossings.append([Vector4(center.x,center.y,row[4]*.5,run*.5),
			Vector4(axis.x,axis.y,row[5]+.021,pitch),LANDINGS.get(end,Vector2.ZERO)])

# set_enabled is scoped to the CP16 water group in Ref and Mobile.
# Preserve the two previous visual trials and an explicit pre-trial control.
func _ripple_mode(args:PackedStringArray) -> int:
	if "cp16-rollers-off" in args:return 0
	var trial := 0
	if "cp16-ripples" in args or "cp16-ripples-falls" in args:trial |= 1
	if "cp16-ripples" in args or "cp16-ripples-shade" in args:trial |= 2
	if "cp16-rollers" in args:return 6
	if "cp16-rollers-falls" in args:return 4 | (trial & 2)
	if trial!=0:return trial
	# The earlier live bank probe does not supply baked edge distances.
	if "live_lips" in args or "old_stream" in args or "soil_flags" in args:return 2
	if "--cp16-dryfall" not in args and "no_lip" not in args:
		if "cp16-eddy-0" in args:return 254
		if "cp16-eddy-3" in args:return 254 | EDDY | EDDY_SLATE | EDDY_SELECT
		if "cp16-eddy-2" in args:return 254 | EDDY | EDDY_SLATE
		if "cp16-eddy-1" in args:return 254 | EDDY
		if "cp16-rapids-bend" in args:return 254
		if "cp16-rapids-normal" in args:return 126
		if "cp16-rapids-foam" in args:return 62
		if "cp16-rapids" in args or "cp16-rapids-water" in args:return 30
		if "cp16-classic-falls" not in args:
			var mode := 254 | EDDY | EDDY_SLATE | EDDY_SELECT | EDDY_SPUR
			if "cp16-eddy-5" in args or "cp16-eddy-4" in args:return mode
			if "cp16-eddy-6" in args:return mode | EDDY_TRANSMISSION
			return mode | EDDY_TRANSMISSION | EDDY_GAPS
	return 14

# The bank is environmental art. Keep its props in C and D even when
# water shading is disabled; B should only change the moving sheet.
func set_landscape(on:bool):
	if _bank==on:return
	_bank=on
	_bar_at=Vector2.INF
	# The landscape switch may move while the water group stays enabled.
	# Never leave the rock wakes in the pool after hiding their emitters.
	if not _eddy_slots.is_empty() and not _original.is_empty():
		var mode:=_ripple_mode(_world.args)
		for mat in _original:
			mat.set_shader_parameter(&"cp16_ripples",mode if on else (mode & ~EDDY_SLATE))
	if not on:
		if not _stones.is_empty():_show_bars(Vector2.ZERO,-1)
		return
	if _world.compact and _mouths.is_empty() and "--cp16-stream46" not in _world.args and "--cp16-old-current" not in _world.args:
		var bits:=_ripple_mode(_world.args)
		if (bits & 16)!=0:_trace(_world.valley,(bits & 4)!=0,true)
	frame(_world)

func set_enabled(on: bool, reference:=true) -> void:
	# A tier switch can keep the water group live. Update the edge
	# treatment without disturbing the original uniforms or the clock.
	var tide:=3 if reference else 2
	if on:
		for i in range(5):
			if "cp16-tide-%d"%i in _world.args:tide=i
	if on == (not _original.is_empty()):
		if on:
			for mat in _materials:
				mat.set_shader_parameter(&"cp16_tide",tide)
		return
	if on:
		var stream:bool = _world.compact and "--cp16-stream46" not in _world.args and "--cp16-old-current" not in _world.args
		var ripples := _ripple_mode(_world.args) if stream else 0
		if stream and _mouths.is_empty():_trace(_world.valley,(ripples&4)!=0,(ripples&16)!=0)
		if not _bank:ripples &= ~EDDY_SLATE
		for mat in _materials:
			_original[mat] = {}
			for key in PARAMETERS:
				_original[mat][key] = mat.get_shader_parameter(key)
			mat.set_shader_parameter(&"cp16_water",true)
			mat.set_shader_parameter(&"cp16_tide",tide)
			mat.set_shader_parameter(&"cp16_falls",_world.compact and "--cp16-dryfall" not in _world.args)
			mat.set_shader_parameter(&"cp16_current",_world.compact and "--cp16-old-current" not in _world.args)
			mat.set_shader_parameter(&"cp16_stream_shade",_world.compact and "--cp16-reed44" not in _world.args)
			mat.set_shader_parameter(&"cp16_ripples",ripples)
			if stream:
				mat.set_shader_parameter(&"cp16_mouth_bounds",_mouth_bounds)
				mat.set_shader_parameter(&"cp16_mouths",_mouths)
				mat.set_shader_parameter(&"cp16_riffles",_riffles)
				if (ripples&4)!=0:mat.set_shader_parameter(&"cp16_sluices",_sluices)
				if not _eddy_slots.is_empty():mat.set_shader_parameter(&"cp16_ed_rests",_eddy_slots)
			mat.set_shader_parameter(&"cp16_stream_count",_stream_count if stream else Vector2i.ZERO)
		frame(_world)
	else:
		for mat in _original:
			for key in PARAMETERS:
				mat.set_shader_parameter(key,_original[mat][key])
		_original.clear()
		_last = Vector2.INF
		_guide = Vector4.INF
		_nearest = -2

func frame(w) -> void:
	if _bank and not _bars.is_empty():
		var eye:=Vector2(w.street.target.x,w.street.target.z)
		if _bar_at.distance_squared_to(eye)>=4. or _layer!=w.valley.nature_layer:
			_bar_at=eye
			_show_bars(eye,w.valley.nature_layer)
	if _original.is_empty():
		return
	var lamp: OmniLight3D = w.street.trail_light
	var next := Vector4.ZERO
	if lamp.is_visible_in_tree() and lamp.light_energy>.001:
		var at := lamp.global_position
		# Let the reflected patch recede as the lamp fades, without
		# changing its real radius or its illumination on the deck.
		var radius := lamp.omni_range * smoothstep(0.,.21,lamp.light_energy)
		next = Vector4(at.x,at.y,at.z,radius)
	if next != _guide:
		_guide = next
		for mat in _materials:
			mat.set_shader_parameter(&"cp16_guide",next)
	var target: Vector2 = Vector2(w.street.target.x,w.street.target.z)
	if _last.distance_squared_to(target) < 4.:
		return
	_last = target
	var index := -1
	var closest := 80.*80.
	for i in _crossings.size():
		var span: Vector4 = _crossings[i][0]
		var distance := target.distance_squared_to(Vector2(span.x,span.y))
		if distance < closest:
			closest = distance
			index = i
	if index == _nearest:
		return
	_nearest = index
	for mat in _materials:
		mat.set_shader_parameter(&"cp16_span",_crossings[index][0] if index >= 0 else Vector4.ZERO)
		if index >= 0:
			mat.set_shader_parameter(&"cp16_axis",_crossings[index][1])
			mat.set_shader_parameter(&"cp16_head",_crossings[index][2])

func clear() -> void:
	set_landscape(false)
	set_enabled(false)
	_bars.clear()
	_mouths.clear()
	_riffles.clear()
	_sluices.clear()
	_eddy_slots.clear()
	_stream_count=Vector2i.ZERO
	_mouth_bounds=Vector4.ZERO
	_materials.clear()
	_crossings.clear()
	_world = null
