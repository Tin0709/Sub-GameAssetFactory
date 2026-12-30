extends RefCounted
## Look across the contours. A colony belongs to a single world-space
## catchment even if its first and last roots are on different pages.
const Quarry = preload("quarry.gd")
const SPAN := 7
const REACH := 3
const PAGE := 50
var broad: bool
var trial: int
var _terrain

func _init(terrain, spreading: int) -> void:
	_terrain = terrain
	trial=spreading
	broad = spreading>=2

func strip(job: Dictionary, stop: int) -> void:
	var key: Vector2i = job.key
	var offset: Vector2i = _terrain.offset
	var span: Vector2i = _terrain.span
	var end := offset+span
	var level: PackedFloat32Array = _terrain.top
	var soil: PackedByteArray = _terrain.land
	var records: PackedFloat32Array = job.buf
	var count: int = job.count
	var first: int = key.y+job.row
	job.row = stop
	for z in range(first+posmod(-first,SPAN),key.y+stop,SPAN):
		if z<offset.y+5 or z>=end.y-5: continue
		var row := (z-offset.y)*span.x-offset.x
		for x in range(key.x+posmod(-key.x,SPAN),key.x+PAGE,SPAN):
			if x<offset.x+5 or x>=end.x-5: continue
			var i := row+x
			if soil[3*i]>2: continue
			# A half-metre lip on an otherwise flat lawn is not a slope.
			var rise_x := level[i+REACH]-level[i-REACH]
			var rise_z := level[i+span.x*REACH]-level[i-span.x*REACH]
			if maxf(absf(rise_x),absf(rise_z))<1.: continue
			var focus := Vector2(x+.5,z+.5)
			if Quarry.PIT.grow(5.).has_point(focus) or Quarry.FORK.grow(5.).has_point(focus): continue
			var kept := true
			for at: Vector2 in job.beds:
				if focus.distance_squared_to(at)<24.*24.:
					kept = false
					break
			if not kept: continue
			var uphill := Vector2i.RIGHT*signi(int(rise_x*2.)) if absf(rise_x)>absf(rise_z) else Vector2i.DOWN*signi(int(rise_z*2.))
			var across := Vector2i(-uphill.y,uphill.x)
			var center := Vector2i(x,z)
			var bits := hash(center)&0x7fffffff
			if trial==5 and ((bits>>12)&3)==0: continue
			var drift := (bits%5)-2
			var line := center+across*drift
			var along := uphill.y*span.x+uphill.x
			var lateral := across.y*span.x+across.x
			# Trace at most six metres. A gap, a full-height wall or a
			# change of slope ends the colony rather than bridging it.
			var run: Array[int] = []
			for t in range(-REACH,REACH):
				var j := i+drift*lateral+t*along
				var rise := level[j+along]-level[j]
				if rise==0. and soil[3*j]<=2 and soil[3*j+2]<=188: continue
				if rise==.5 and _clear(line+uphill*t,uphill,j,along,lateral,job.reserve):
					run.append(t)
					if run.size()==3: break
				elif run.size()>=2: break
				else: run.clear()
			if run.size()<2: continue
			# At least one lip must continue sideways on the *same* pair
			# of levels. Never turn two isolated tips into a new row.
			var shoulders: Array[Vector2i] = []
			var lean := -1 if bits&32 else 1
			var bulge := (bits>>7)%run.size()
			for n in run.size():
				var t := run[n]
				var j := i+drift*lateral+t*along
				var side := lean if n<=bulge else -lean
				for wing: int in [side,-side]:
					var k := j+lateral*wing
					if level[k]!=level[j] or level[k+along]!=level[j+along]: continue
					if not _clear(line+uphill*t+across*wing,uphill,k,along,lateral,job.reserve): continue
					shoulders.append(Vector2i(t,wing))
					if n!=bulge or not broad: break
			if shoulders.is_empty(): continue
			var extra := mini(3,shoulders.size()) if broad else 1
			if (count+run.size()+extra)*16>records.size(): continue
			# A taller central plume or a low spreading mat. Anchor every
			# part separately, including the small ends on either side.
			for n in run.size():
				var t := run[n]
				var j := i+drift*lateral+(t+1)*along
				_root(records,count,line+uphill*t,uphill,level[j],soil[3*j],1. if n==bulge else .82)
				count += 1
			for n in extra:
				var wing := shoulders[(bulge+n)%shoulders.size()]
				var j := i+(drift+wing.y)*lateral+(wing.x+1)*along
				_root(records,count,line+uphill*wing.x+across*wing.y,uphill,level[j],soil[3*j],.77 if n==0 else .61)
				count += 1
	job.buf = records
	job.count = count

func _clear(low: Vector2i, up: Vector2i, i: int, step: int, cross_step: int, reserve: Dictionary) -> bool:
	if reserve.has(low) or reserve.has(low+up): return false
	var soil: PackedByteArray = _terrain.land
	var plot: PackedByteArray = _terrain.plot_index
	var water: PackedFloat32Array = _terrain.water_height
	var deck: PackedFloat32Array = _terrain.deck
	# One complete cell of clearance from streets, paths, banks, gardens,
	# crops and structures. Bare natural stone can flank but not root a fan.
	for t in range(-1,3):
		var j := i+t*step
		for a in range(-1,2):
			var k := j+a*cross_step
			var kind := soil[3*k]
			if kind>2 and (kind!=15 or (a==0 and (t==0 or t==1))): return false
			if a==0 and (t==0 or t==1) and soil[3*k+2]>188: return false
			if plot[k] or not is_nan(water[k]) or not is_nan(deck[k]): return false
	return true

func _root(records: PackedFloat32Array, slot: int, low: Vector2i, up: Vector2i, y: float, kind: int, size: float) -> void:
	var bits := hash(low+Vector2i(1049,-703))
	var width := size*(.79+.21*float(bits&255)/255.)
	var depth := (.72+.39*float((bits>>8)&255)/255.)*(.56+.44*size)
	var height := size*(.76+.26*float((bits>>16)&255)/255.)
	var tint := float((bits>>24)&255)/255.
	var dye := Color(.65,.73,.59).lerp(Color(.92,.87,.62),tint)
	if kind==1: dye = Color(.43,.55,.53).lerp(Color(.72,.75,.59),tint)
	if kind==2: dye = Color(1.,.70,.41).lerp(Color(1.19,.90,.56),tint)
	if trial>=3:
		# Enlarge the heart, leave the perimeter thin. The root cell
		# and its neighbours have already passed the clearance check.
		width*=1.+.59*size
		height*=1.+.27*size
		depth*=1.16
		dye=dye.lerp(Color(.54,.76,.55),.37)
		if trial==5:
			width *= .76 + .24 * tint
			height *= .83 + .17 * tint
			dye *= .82 if kind==1 else .94
	# Local +Z runs down the bank. The root sits just behind the rim;
	# all foliage is inside +/- .47 m before the shader's small sway.
	var side := Vector2(up)
	var tangent := Vector2(-side.y,side.x)
	var slide := (.49-.47*width)*(float((bits>>4)&255)/128.-1.)
	var lip := Vector2(low)+Vector2(.5,.5)+side*.5+tangent*slide
	var p := slot*16
	records[p] = tangent.x*width
	records[p+2] = -side.x*depth
	records[p+3] = lip.x
	records[p+5] = height
	records[p+7] = y
	records[p+8] = tangent.y*width
	records[p+10] = -side.y*depth
	records[p+11] = lip.y
	records[p+12] = dye.r
	records[p+13] = dye.g
	records[p+14] = dye.b
	records[p+15] = 1.
