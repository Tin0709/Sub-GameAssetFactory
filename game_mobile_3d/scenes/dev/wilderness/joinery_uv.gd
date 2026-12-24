extends "res://scenes/dev/art_direction/blockwork.gd"
## UV is measured in 16-texel repeats, UV2 is the tile origin in image pixels.
## Keep each projection in the builder's local frame, including rotated braces.
const BLOCK:=preload("res://scenes/dev/wilderness/meadow.gd").BLOCK
const PLAIN:=Vector2(-1,-1)
const TIMBER:=Vector2(32,16)
const RINGS:=Vector2(32,0)
const STONE_TILE:=Vector2(0,0)
const PLASTER:=Vector2(16,0)
const FIRED:=Vector2(16,16)
const THATCH:=Vector2(80,64)
var tile_map:Dictionary={}
var tile_override:=PLAIN
var _tile:=PLAIN
var _axes:=Basis.IDENTITY
var _pivot:=Vector3.ZERO
var _size:=Vector3.ONE
var _along:=0
var _phase:=Vector2.ZERO

func block(p:Vector3,s:Vector3,col:Color,rot:=Basis.IDENTITY,edge:=0.)->void:
	_tile=tile_map.get(col.to_html(false),PLAIN) if tile_override==PLAIN else tile_override
	_axes=rot
	_pivot=p
	_size=s
	_along=s.max_axis_index()
	# Give adjacent boards different cuts without consuming the builder's RNG.
	_phase=Vector2(roundf(11.*p.x+7.*p.y),roundf(5.*p.z-9.*p.y))/16.
	super.block(p,s,col,rot,edge)
	_tile=PLAIN

func tri(a:Vector3,b:Vector3,c:Vector3,col:Color)->void:
	var n:=(b-a).cross(c-a).normalized()
	var origin:=_tile
	var uv_origin:=Vector2.ZERO
	var u:=Vector3.ZERO
	var v:=Vector3.ZERO
	if origin!=PLAIN:
		var normal_axis:=(_axes.transposed()*n).abs().max_axis_index()
		var timber:=origin==TIMBER or origin==THATCH
		if origin==TIMBER and normal_axis==_along:origin=RINGS
		if origin==RINGS:
			# Centre the pith on cut ends. Small pegs and beam caps are accent islands.
			var i:=(normal_axis+1)%3
			var j:=(normal_axis+2)%3
			var span:=maxf(_size[i],_size[j])
			var density:=maxf(1./BLOCK,minf(1./span,6./BLOCK))
			u=_axes[i]*density
			v=_axes[j]*density
			uv_origin=Vector2(.5,.5)
		elif timber:
			var length_axis:=_along if normal_axis!=_along else (_along+1)%3
			var grain:=_axes[length_axis]
			u=n.cross(grain).normalized()/BLOCK
			v=u.cross(n)/BLOCK
			uv_origin=_phase
		else:
			# Keep masonry courses level across independent blocks on each facade.
			u=n.cross(UP).normalized() if absf(n.y)<.99 else _axes.x
			v=n.cross(u).normalized()
			u/=BLOCK
			v/=BLOCK
			uv_origin=Vector2(_pivot.dot(u),_pivot.dot(v))
	geo.set_uv2(origin)
	for p:Vector3 in [a,c,b]:
		var d:=p-_pivot
		geo.set_uv(uv_origin+Vector2(d.dot(u),d.dot(v)))
		pt(p,n,col)
	count+=1
