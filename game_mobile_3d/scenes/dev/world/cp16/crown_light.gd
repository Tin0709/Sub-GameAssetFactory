extends RefCounted
## Keep a single small, tiled coverage mask across new and streamed crowns.
## Each opening is a few neighbouring leaves, not a per-pixel coin toss.
const SIZE := 128
var _mask: ImageTexture
var _materials: Array[ShaderMaterial] = []
var _weight := 0.
var spray:=5

func bind(w) -> void:
	clear()
	for option in [0,1,2,3,4,5]:
		if "cp16-spray-%d"%option in w.args:spray=option
	if w.compact and w.street.plan.get("garden_surfaces") is Dictionary:
		_garden=w.street.plan.garden_surfaces
	var grove = w.valley.flora
	_materials.append(grove.canopy_mat)
	if grove.viewer:
		if grove.viewer.pine_ok: _materials.append(grove.viewer.forest.canopy)
		if grove.viewer.oak_ok: _materials.append(grove.viewer.oaks.canopy)

func set_enabled(enabled: bool, daylight := 1.) -> void:
	var amount := clampf(daylight, 0., 1.) if enabled else 0.
	if amount == _weight: return
	if amount > 0. and not _mask:
		_mask = _sprays(spray) if spray>0 else _openings()
		for material in _materials:
			material.set_shader_parameter(&"cp16_openings", _mask)
	_weight = amount
	for material in _materials:
		material.set_shader_parameter(&"cp16_sun", amount)

var _garden:Dictionary={}
var _mode:=0
var variant:=130
func window(on:bool):
	var mode:=variant if on else 0
	if _mode==mode:return
	_mode=mode
	for key in ["bark","canopy","crown_tips"]:
		if _garden.has(key):_garden[key].set_shader_parameter(&"cp16_window",mode)
	for mat in _materials:mat.set_shader_parameter("cp16_window",mode)

# Estimate forest depth using the local terrain survey, not the capture
# location. Smooth at the boundary to prevent a pop when crossing a tile.
var _last_point:=Vector2i(1000000,0)
var _density:=0.
var _sent:=-1.
# Nearby trunks are a better measure of canopy closure than the ground
# category alone. Count standing wood on both sides of page boundaries.
func _closure(valley,cell:Vector2i) -> float:
	var total:=0.
	var center:=Vector2(cell)+Vector2(.5,.5)
	var extent:=Vector2(11.,11.)
	var lo:=Vector2i(((center-extent)*.02).floor())
	var hi:=Vector2i(((center+extent)*.02).floor())
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var page:=Vector2i(x,z)*50
			for tr:Transform3D in valley.flora.stands.get(page,[]):
				var dx:=tr.origin.x-center.x
				var dz:=tr.origin.z-center.y
				var square:=dx*dx+dz*dz
				if square<121.:
					total+=1.-smoothstep(49.,121.,square)
					if total>4.8:return 1.
	return smoothstep(1.23,4.72,total)

func trail(valley, at: Vector3):
	if _mode==0 or valley.land.is_empty():return
	var cell:=Vector2i(floori(at.x),floori(at.z))
	if cell!=_last_point:
		var woods:=0.
		for dz in range(-8,9,4):
			for dx in range(-8,9,4):
				if valley.kind(cell.x+dx,cell.y+dz)==1:woods+=1.
		_density=smoothstep(6.,22.,woods)
		if _mode>=8:_density=maxf(_density,_closure(valley,cell))
		if _sent<0. or cell.distance_squared_to(_last_point)>100:_sent=_density-2.
		_last_point=cell
	if _sent==_density:return
	_sent=_density if _sent<0. else move_toward(_sent,_density,.043)
	for mat in _materials:mat.set_shader_parameter(&"cp16_understory",_sent)

func clear() -> void:
	_last_point=Vector2i(1000000,0)
	_sent=-1.
	window(false)
	_garden={}
	set_enabled(false)
	if _mask:
		for material in _materials:
			material.set_shader_parameter(&"cp16_openings", null)
	_mask = null
	_materials.clear()

func _openings() -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 16078
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_L8)
	for i in 131:
		var x := rng.randi_range(0, SIZE-1)
		var y := rng.randi_range(0, SIZE-1)
		var density := rng.randf_range(.47, 1.)
		for j in rng.randi_range(1, 3):
			var rx := rng.randi_range(2, 3)
			var ry := 5 - rx
			for dx in range(-rx, rx+1):
				for dy in range(-ry, ry+1):
					var rim := absi(dx) + absi(dy)
					if rim > 3: continue
					var value := density * (1. - .09 * rim)
					var px := posmod(x+dx,SIZE)
					var py := posmod(y+dy,SIZE)
					if image.get_pixel(px,py).r < value:
						image.set_pixel(px,py,Color(value,value,value))
			x += rng.randi_range(-3, 3)
			y += rng.randi_range(-2, 2)
	return ImageTexture.create_from_image(image)

# Distribute openings in uneven sprays on the plane of the directional
# shadow. Every leaf layer looks up the same aperture. Bark is opaque.
func _pinholes(style:int)->ImageTexture:
	# One R8 sample shared with the broad spots. Seed fine sunbeams
	# around loose sprays and leave the shade between sprays intact.
	var rng:=RandomNumberGenerator.new()
	rng.seed=194115
	var side:=SIZE*2
	var image:=Image.create(side,side,false,Image.FORMAT_L8)
	var rings:=114 if style==4 else 138
	for i in rings:
		var origin:=Vector2i(rng.randi_range(0,side-1),rng.randi_range(0,side-1))
		var vector:=Vector2.from_angle(rng.randf()*TAU)
		var reach:=rng.randf_range(7.,17.)
		var dense:=rng.randf()>.59
		for piece in rng.randi_range(8,21):
			var offset:=vector*rng.randf_range(-reach,reach)+vector.orthogonal()*rng.randf_range(-6.5,6.5)
			var center:=origin+Vector2i(offset.round())
			var broad:=dense and piece<4
			var rx:=rng.randi_range(3,5) if broad else rng.randi_range(1,2)
			var ry:=rng.randi_range(2,4) if broad else rng.randi_range(1,2)
			var light:=rng.randf_range(.49,1.)
			for x in range(-rx,rx+1):
				for y in range(-ry,ry+1):
					if absi(x)==rx and absi(y)==ry and rng.randf()>.09:continue
					var value:=light-.028*(absi(x)+absi(y))
					var p:=Vector2i(posmod(x+center.x,side),posmod(y+center.y,side))
					if image.get_pixelv(p).r<value:image.set_pixelv(p,Color(value,value,value))
	return ImageTexture.create_from_image(image)

func _sprays(style:int)->ImageTexture:
	if style>3:return _pinholes(style)
	var rng:=RandomNumberGenerator.new()
	rng.seed=162914
	var image:=Image.create(SIZE,SIZE,false,Image.FORMAT_L8)
	var amount: int = [0,61,72,87][style]
	for i in amount:
		var origin:=Vector2i(rng.randi_range(0,SIZE-1),rng.randi_range(0,SIZE-1))
		var major:=rng.randf()
		var reach:=rng.randi_range(4,9)
		var branch:=Vector2.from_angle(rng.randf()*TAU)
		var count:=rng.randi_range(4,10)
		for piece in count:
			var tip:=branch*float(rng.randi_range(-reach,reach))+branch.orthogonal()*float(rng.randi_range(-3,3))
			var point:=origin+Vector2i(tip.round())
			var surge:=rng.randf()
			var width:=1 if surge<.36 else 2
			var depth:=2 if rng.randf()>.65 else 1
			if style==1:
				width+=int(major>.82 and piece<3)
			if style==2:
				width+=int(major>.54)
				depth+=int(major>.54)
			if style==3:
				width+=int(major>.74)
				depth+=int(major>.83)
			var value:=.5+.27*major+.23*rng.randf()
			for z in range(-depth,depth+1):
				for x in range(-width,width+1):
					if absi(x)==width and absi(z)==depth and rng.randf()>.26:continue
					var loc:=Vector2i(posmod(point.x+x,SIZE),posmod(point.y+z,SIZE))
					var level:=value-.06*float(absi(x)+absi(z))
					if image.get_pixelv(loc).r<level:image.set_pixelv(loc,Color(level,level,level))
	return ImageTexture.create_from_image(image)
