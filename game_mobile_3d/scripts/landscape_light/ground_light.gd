extends RefCounted
## Small, camera-independent light cache for stepped terrain. Sampled by the
## material, not projected onto the screen. Height is resident, contacts follow
## a quantised focus. Values encode occlusion, never an accumulated tint.
const SIZE := 48
const PPM := 8
const EDGE := SIZE * PPM
const HOPS := 8
var heights: ImageTexture
var field: ImageTexture
var receivers: Array
var origin := Vector2i(100000,100000)
var last_us := 0
var boxes := 0
var pads := PackedVector4Array()
var last_key := Vector2i(100000,100000)
var delay := 0
var active := false
var detail := 0.
var _sample_scale := 1
var settings := Vector4.ZERO
var view := 0
var _query := PhysicsShapeQueryParameters3D.new()

func bind(materials: Array, dimensions: Vector2i, elevation: PackedFloat32Array):
	assert(elevation.size()==dimensions.x*dimensions.y)
	receivers=materials
	var h=Image.create_from_data(dimensions.x,dimensions.y,false,Image.FORMAT_RF,elevation.to_byte_array())
	h.convert(Image.FORMAT_RH)
	heights=ImageTexture.create_from_image(h)
	field=ImageTexture.create_from_image(Image.create_empty(EDGE,EDGE,false,Image.FORMAT_R8))
	var area:=BoxShape3D.new()
	area.size=Vector3(SIZE+2,12.,SIZE+2)
	_query.shape=area
	for mat in materials:
		mat.set_shader_parameter("relief_height",heights)
		mat.set_shader_parameter("relief_contact",field)

func configure(gain: Vector4, quality: float, debug: int):
	settings=gain
	# Only switch size on an active tier change. The previous map continues
	# to be sampled until the physics pages for the new one are ready.
	var divisor:=1 if quality>.5 else 2
	if gain!=Vector4.ZERO and _sample_scale!=divisor:
		_sample_scale=divisor
		invalidate()
	detail=quality
	view=debug
	active=settings!=Vector4.ZERO or view!=0
	for mat in receivers:
		mat.set_shader_parameter("relief_active",active)
		mat.set_shader_parameter("relief_gain",settings)
		mat.set_shader_parameter("relief_quality",detail)
		mat.set_shader_parameter("relief_show",view)

func invalidate():
	last_key=Vector2i(100000,100000)

func release():
	configure(Vector4.ZERO,0.,0)
	for mat in receivers:
		mat.set_shader_parameter("relief_height",null)
		mat.set_shader_parameter("relief_contact",null)
	receivers.clear()
	field=null
	heights=null

func update(space: PhysicsDirectSpaceState3D, foot: Vector3, floor_at: Callable):
	if not active or (settings.y==0. and view!=2):return
	var key:=Vector2i(roundi(foot.x/HOPS),roundi(foot.z/HOPS))*HOPS
	if key!=last_key:
		last_key=key
		# Wait for collision pages on teleport. Walking over a cache boundary
		# retains at least 20 m of valid old support either side of the camera.
		delay=3
	if delay<=0:return
	delay-=1
	if delay!=0:return
	var t:=Time.get_ticks_usec()
	origin=key-Vector2i.ONE*(SIZE/2)
	_query.transform=Transform3D(Basis.IDENTITY,Vector3(key.x,foot.y,key.y))
	var hits:=space.intersect_shape(_query,2048)
	var supports:Array[Rect2]=[]
	for row in hits:
		var body=row.collider
		if not body is StaticBody3D:continue
		var item=body.shape_owner_get_owner(body.shape_find_owner(row.shape))
		if not item is CollisionShape3D or not item.shape is BoxShape3D:continue
		var box:AABB=item.global_transform*AABB(-item.shape.size*.5,item.shape.size)
		if box.size.y<.16 or maxf(box.size.x,box.size.z)>26.:continue
		var c:=box.get_center()
		var base:float=floor_at.call(c.x,c.z)
		if box.position.y>base+.16 or box.end.y<base+.13:continue
		supports.append(Rect2((Vector2(box.position.x,box.position.z)-Vector2(origin))*PPM,Vector2(box.size.x,box.size.z)*PPM))
	for pad in pads:
		var mid:=Vector2(pad.x,pad.y)-Vector2(origin)
		if minf(mid.x,mid.y)<-2. or maxf(mid.x,mid.y)>SIZE+2.:continue
		var half_span:=Vector2(pad.z,pad.w)*.89
		supports.append(Rect2((mid-half_span)*PPM,half_span*2.*PPM))
	boxes=supports.size()
	var width:=EDGE/_sample_scale
	var scale:=1./_sample_scale
	var sheet:=Image.create_empty(width,width,false,Image.FORMAT_R8)
	var bounds:=Rect2i(0,0,width,width)
	# Outer to inner guarantees a maximum even where several boxes overlap.
	# Nine reference contours or five on mobile. A pole has a shorter reach
	# than the footing of a store. Never stamp an airborne floor or a deck.
	for i in range(9,0,-_sample_scale):
		var u:=float(i-1)/8.
		var shade:=Color(pow(1.-u*.89,1.85),0,0)
		for rect in supports:
			var radius:=minf(1.,.51+.11*minf(rect.size.x,rect.size.y))
			var grown:=rect.grow((.5+u*7.5)*radius)
			var start:=Vector2i((grown.position*scale).round())
			var cut:=Rect2i(start,Vector2i((grown.end*scale).round())-start).intersection(bounds)
			if cut.has_area():sheet.fill_rect(cut,shade)
	# Keep the ImageTexture object bound to paving and storefronts.
	if field.get_width()!=width:field.set_image(sheet)
	else:field.update(sheet)
	for mat in receivers:mat.set_shader_parameter("relief_region",Vector3(origin.x,origin.y,1./SIZE))
	last_us=Time.get_ticks_usec()-t

