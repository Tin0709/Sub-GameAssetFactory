extends RefCounted
## Per-page planting treatment. Only review parcels retain a copy-on-write
## reference to their original CPU records. Rebuild the same root channel
## as the display, including flowers and shoreline, on every A/B switch.
const SPOTS := [Vector2(-309,-346),Vector2(-289,355),Vector2(131,284),Vector2(366,-96)]
var enabled := false
var pages := {}
var footprints := PackedVector4Array()
var noise := FastNoiseLite.new()
var _stamping := false
var thin := true

func _init():
	noise.seed=19960517
	noise.frequency=.156
	noise.fractal_octaves=2
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH

func register(viewer, key: Vector2i, cards: Dictionary, props: Dictionary, terrain) -> Dictionary:
	if _stamping or not terrain or not terrain.compact_world:return cards
	var center := Vector2.INF
	for point in SPOTS:
		if Rect2(Vector2(key),Vector2(50,50)).grow(19.).has_point(point):
			center=point
			break
	if not center.is_finite():return cards
	var batches: Dictionary={}
	for child in terrain.near[key].get_children():
		if not child is MultiMeshInstance3D or not child.multimesh:continue
		var kind:int=viewer._meshes.find(child.multimesh.mesh)
		var bloom:bool=center==SPOTS[3] and viewer.flower_stamp(kind)>=0
		if kind>=0 and (kind<viewer.FIRST_FLOWER or bloom) and cards.has(kind) and child.multimesh.instance_count*16==cards[kind].size():
			batches[kind]=child.multimesh
	if batches.is_empty():return cards
	var page:Dictionary={"origin":center,"base":cards,"props":props,"batches":batches,"filtered":{},"total":0,"removed":0}
	pages[key]=page
	return _apply(page,viewer) if enabled else cards

func _apply(page: Dictionary,viewer) -> Dictionary:
	var cards:Dictionary=page.base
	if enabled:
		if page.filtered.is_empty():_trim(page,viewer)
		cards=page.filtered
	for kind in page.batches:
		if cards[kind].size()==page.base[kind].size() and page.base[kind].size()==page.batches[kind].instance_count*16:continue
		var mm:MultiMesh=page.batches[kind]
		mm.instance_count=cards[kind].size()/16
		if mm.instance_count>0:mm.buffer=cards[kind]
	return cards

func _trim(page: Dictionary,viewer):
	page.filtered=page.base.duplicate()
	var center:Vector2=page.origin
	var pads:Array[Rect2]=[]
	for f in footprints:
		var at:=Vector2(f.x,f.y)
		var half_span:=Vector2(f.z,f.w)*.89
		if at.distance_squared_to(center)<400.:pads.append(Rect2(at-half_span,half_span*2.))
	for kind:int in page.batches:
		var buf:PackedFloat32Array=page.base[kind]
		var arr:=PackedFloat32Array()
		var bloom:bool=viewer.flower_stamp(kind)>=0
		var pivot:Vector3=viewer._bounds[kind].get_center() if kind<3 or bloom else Vector3.ZERO
		for i in range(0,buf.size(),16):
			var x:=buf[i+3]+buf[i]*pivot.x+buf[i+2]*pivot.z
			var z:=buf[i+11]+buf[i+8]*pivot.x+buf[i+10]*pivot.z
			var d:=Vector2(x,z).distance_squared_to(center)
			if d<324.:
				var inside:=d<169.
				if inside:page.total+=1
				var clear:=false
				for pad in pads:
					if pad.has_point(Vector2(x,z)):
						clear=true
						break
				var edge:=smoothstep(169.,324.,d)
				var band:=noise.get_noise_2d(x,z)+.12*noise.get_noise_2d(z*2.7,x*2.7)
				if center==SPOTS[2]:
					# The lightest stripe is a winding desire line, not a road.
					band-=.28*(1.-smoothstep(.22,1.46,absf(z-284.+sin(x*.57)*1.52)))
				if thin and center==SPOTS[3]:
					# An uneven break in the field. Leave flower swathes on both sides.
					var lane:=absf(z+96.-.87*sin((x-366.)*.56))
					var wear:=1.-smoothstep(.43,1.65,lane)
					if bloom:
						clear=clear or d<2.15 or lane<(.78+.37*band)*(1.-edge)
						band+=.48
					else:
						band+=.075-.34*wear
						clear=clear or d<.92
				if clear or (thin and band<-.162-edge*.8):
					if inside:page.removed+=1
					continue
			arr.append_array(buf.slice(i,i+16))
		page.filtered[kind]=arr

func set_enabled(value:bool,terrain):
	if value==enabled:return
	enabled=value
	var viewer=terrain.flora.viewer
	if not viewer:return
	_stamping=true
	for key in pages:
		var page:Dictionary=pages[key]
		viewer.imprint(key,_apply(page,viewer),page.props,terrain)
	_stamping=false

func totals()->Vector2i:
	var cards:=Vector2i.ZERO
	for page in pages.values():cards+=Vector2i(page.removed,page.total)
	return cards

