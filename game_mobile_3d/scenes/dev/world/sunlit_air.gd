extends RefCounted
## Single local sun field for the native gameplay medium. Rebuild in
## world coordinates when the coverage page moves or the sun turns.
const WIDTH=33
const LAYERS=21
var unlit=PackedFloat32Array([0.,0.,0.,0., 0.,0.,0.,1., 0.,0.,0.,4., 33.,21.,33.,0.])
var texture:ImageTexture3D
var parameters=unlit
var response=Vector2.ZERO
var revision=-1
var previous=Vector3.ZERO
var origin=Vector2i.ZERO
var cache:Array[Image]=[]
var last_light=PackedFloat32Array()
var upload_us=0
var uploads=0

func attach(effect):
	var planes:Array[Image]=[]
	for i in WIDTH:planes.append(Image.create_empty(WIDTH,LAYERS,false,Image.FORMAT_R8))
	texture=ImageTexture3D.new()
	if texture.create(Image.FORMAT_R8,WIDTH,LAYERS,WIDTH,false,planes)!=OK:
		texture=null
		return
	effect.directional_grid=texture
	effect.directional_provider=read
	effect.directional_response_provider=limit

func read():return parameters
func limit():return response
func bind(valley,row,axis:Vector3,enabled:bool):
	if not texture:return
	if not enabled or not row.has("sunlight") or row.sunlight[3]<=0. or axis.y<=0.:
		last_light=PackedFloat32Array()
		parameters=unlit
		response=Vector2.ZERO
		return
	if revision!=valley.sky_revision or previous!=axis:
		if previous!=axis:cache.clear()
		revision=valley.sky_revision
		previous=axis
		project(valley.sky_start,valley.span,valley.top,valley.sky_plane,axis)
	elif last_light==row.sunlight and response==row.response:return
	last_light=row.sunlight
	var pos:Vector3=valley.sky_air.origin
	var light:PackedFloat32Array=row.sunlight
	parameters=PackedFloat32Array([light[0],light[1],light[2],light[3],0.,0.,0.,1.,
		pos.x,pos.y,pos.z,4.,WIDTH,LAYERS,WIDTH,0.])
	response=row.response

# Project coverage from the sunward side up to 24 metres. Empty fields
# transmit light. Ground stops the shaft and overlapping crowns attenuate
# it progressively. Sample from the full county even at page boundaries.
func project(first:Vector2i,span:Vector2i,ground:PackedFloat32Array,shade:PackedByteArray,axis:Vector3):
	var start=Time.get_ticks_usec()
	var planes:Array[Image]=[]
	var stride=span.x/4
	var rows=span.y/4
	var march=axis/maxf(.35,Vector2(axis.x,axis.z).length())
	var samples=clampi(ceili(5./maxf(.1,march.y)),2,7)
	var steps:Array[Vector3]=[]
	for i in samples:
		steps.append(Vector3(roundf(march.x*i),-march.y*i,roundf(march.z*i)))
	# Fixed sun during traversal. Transfer the unchanged overlap row by
	# row in native code, tracing only the newly exposed strip.
	var shift=first-origin
	for z in WIDTH:
		var old=z+shift.y
		var match_z=old>=0 and old<cache.size() and absi(shift.x)<WIDTH
		if match_z and shift.x==0:
			planes.append(cache[old])
			continue
		var data=PackedByteArray()
		data.resize(WIDTH*LAYERS)
		data.fill(255)
		var x0=WIDTH-shift.x if match_z and shift.x>0 else 0
		var x1=-shift.x if match_z and shift.x<0 else WIDTH
		for x in range(x0,x1):
			var cut:float=-1.
			for step:Vector3 in steps:
				var i:int=first.x+x+int(step.x)
				var j:int=first.y+z+int(step.z)
				if i<0 or j<0 or i>=stride or j>=rows:continue
				var height:float=(ground[(j*4+2)*span.x+i*4+2]+12.)*.25+step.y
				cut=maxf(cut,height)
				var cover:int=shade[j*stride+i]
				if cover<3 or height+3.<=cut:continue
				for y in range(maxi(0,ceili(cut)),mini(LAYERS,ceili(height+3.))):
					var at:int=y*WIDTH+x
					var amount:float=(1.-smoothstep(1.,3.,y-height))*minf(.92,.007*cover)
					data[at]=roundi(data[at]*(1.-amount))
			for y in range(mini(LAYERS,ceili(cut))):data[y*WIDTH+x]=0
		var plane=Image.create_from_data(WIDTH,LAYERS,false,Image.FORMAT_R8,data)
		if match_z:
			var part=Rect2i(maxi(0,shift.x),0,WIDTH-absi(shift.x),LAYERS)
			plane.blit_rect(cache[old],part,Vector2i(maxi(0,-shift.x),0))
		planes.append(plane)
	origin=first
	cache=planes
	texture.update(planes)
	upload_us=Time.get_ticks_usec()-start
	uploads+=1
