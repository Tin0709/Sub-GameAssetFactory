extends RefCounted
## A local union of oriented rectangles. Build from a site's path layout
## once at load, never from the player's view or the world map bounds.
## Red stores edge distance and green stores distance to the tyre grooves.
const RATE:=4
const PAD:=1.
const MAX_TEXELS:=262144
var bounds:=Rect2()
var strokes:Array=[]
var beds:=0

func add(center:Vector2,along:Vector2,size:Vector2,rut:=false):
	var axis:=along.normalized()
	var half:=size*.5
	var reach:=axis.abs()*half.x+axis.orthogonal().abs()*half.y+Vector2.ONE*PAD
	var rect:=Rect2(center-reach,reach*2.)
	bounds=rect if strokes.is_empty() else bounds.merge(rect)
	strokes.append([center,axis,half,rect,int(rut)])
	if not rut:beds+=1

func bake()->Dictionary:
	if beds==0:return {}
	var low:=bounds.position.floor()
	var dims:=Vector2i(bounds.end.ceil()-low)*RATE
	if dims.x>1024 or dims.y>1024 or dims.x*dims.y>MAX_TEXELS:return {}
	var data:=PackedByteArray()
	data.resize(2*dims.x*dims.y)
	for stroke in strokes:
		var pivot:Vector2=stroke[0]
		var u:Vector2=stroke[1]
		var v:=u.orthogonal()
		var half:Vector2=stroke[2]
		var rect:Rect2=stroke[3]
		var channel:int=stroke[4]
		var scale:=255. if channel==1 else 153.
		var first:=Vector2i((rect.position-low)*RATE)
		var end:=Vector2i(((rect.end-low)*RATE).ceil())
		for y in range(first.y,end.y):
			var pos:=low+Vector2(first.x+.5,y+.5)/RATE-pivot
			var dx:=pos.dot(u)
			var dy:=pos.dot(v)
			var idx:=2*(y*dims.x+first.x)+channel
			for x in range(first.x,end.x):
				var inside:=minf(half.x-absf(dx),half.y-absf(dy))
				data[idx]=maxi(data[idx],clampi(roundi(128.+inside*scale),0,255))
				idx+=2
				dx+=u.x/RATE
				dy+=v.x/RATE
	var page:=Image.create_from_data(dims.x,dims.y,false,Image.FORMAT_RG8,data)
	return {"page":page,"texture":ImageTexture.create_from_image(page),"uv":Vector4(low.x,low.y,float(RATE)/dims.x,float(RATE)/dims.y)}
