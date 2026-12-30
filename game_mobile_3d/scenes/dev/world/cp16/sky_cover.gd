extends RefCounted
## Bake a low-frequency canopy closure estimate from the standing tree
## survey. The coverage field is immutable across camera and cell changes.
## Coordinates are world metres. A single R8 supports grass and hard ground.
var pixels:ImageTexture
var _bytes:=0
var rect:=Vector4.ZERO
var trial:=1
var _receivers:Array=[]
const STRIDE:=2

var _sites:ImageTexture
var _source:ImageTexture
func bind(w,stems:Array):
	for i in [0,1,2,3,4,5]:
		if "cp16-grove-%d"%i in w.args:trial=i
	if not trial:return
	var v=w.valley
	var t0:=Time.get_ticks_usec()
	var bins:Dictionary=v.flora.stands
	if bins.is_empty():return
	bake(bins,v.offset,v.span,stems)
	_receivers=[v.mat,v.park]
	if v.flora.viewer:
		_receivers.append_array(v.flora.viewer.shade_receivers)
	for mat in _receivers:
		mat.set_shader_parameter("cp16_shelter_map",pixels)
		mat.set_shader_parameter("cp16_shelter_bounds",rect)
	print("GROVE ",trial," us ",Time.get_ticks_usec()-t0," bytes ",2*_bytes," ",rect," receivers ",_receivers.size())

func _build(size:Vector2i,cells:PackedByteArray)->ImageTexture:
	var mask:=Image.create_from_data(size.x,size.y,false,Image.FORMAT_R8,cells)
	if trial>=4:mask.generate_mipmaps()
	_bytes=mask.get_data_size()
	return ImageTexture.create_from_image(mask)

func bake(bins:Dictionary,origin:Vector2i,span:Vector2i,stems:Array):
	var size:Vector2i=(span+Vector2i.ONE*(STRIDE-1))/STRIDE
	rect=Vector4(origin.x,origin.y,1./(size.x*STRIDE),1./(size.y*STRIDE))
	var cells:=PackedByteArray()
	cells.resize(size.x*size.y)
	var start:=Vector2(origin)+Vector2.ONE*(STRIDE*.5)
	var groves:=bins.values()
	groves.append(stems)
	for stand in groves:
		if is_same(stand,stems):
			_source=_build(size,cells)
		for tr:Transform3D in stand:
			var c:=(Vector2(tr.origin.x,tr.origin.z)-start)/STRIDE
			var width:=clampf(tr.basis.y.length(),.67,1.48)
			var radius:=(4.+width*3.)/STRIDE
			var gain:=1./(radius*radius)
			for z in range(maxi(0,ceili(c.y-radius)),mini(size.y,floori(c.y+radius)+1)):
				var dz:=(c.y-z)*(c.y-z)
				for x in range(maxi(0,ceili(c.x-radius)),mini(size.x,floori(c.x+radius)+1)):
					var f:=1.-((c.x-x)*(c.x-x)+dz)*gain
					if f<=0.:continue
					# Fractional sky coverage. Overlapping trees fill the
					# remaining sky rather than summing black discs.
					var i:=z*size.x+x
					cells[i]+=roundi((255-cells[i])*.58*f*f)
	pixels=_build(size,cells)

func light(on:bool,day:float=0.,sites:=false,sun:=Vector3.UP):
	if not pixels:return
	if not _sites:_sites=pixels
	var next:=_sites if sites else _source
	if next and next!=pixels:
		pixels=next
		for mat in _receivers:mat.set_shader_parameter("cp16_shelter_map",pixels)
	var weight:=Vector2(day if on else 0.,float(trial))
	var canopy:=Vector2(sun.x,sun.z)*(4.6+3.2*(1.-maxf(0.,sun.y)))
	for mat in _receivers:
		mat.set_shader_parameter("cp16_shelter_gain",weight)
		if trial>=4:mat.set_shader_parameter("cp16_bough_dir",canopy)

func clear():
	light(false)
	for mat in _receivers:mat.set_shader_parameter("cp16_shelter_map",null)
	_receivers.clear()
	pixels=null
	_sites=null
	_source=null
