extends RefCounted
## 64 plots share one 576 KiB R8 atlas. Each footprint occupies a 32 m tile.
## Stamp only fixed outdoor solids before deferred furniture streams in.
const PITCH=3
const SIDE=32
const SIZE=SIDE*PITCH
var page:Image
var corner:Vector2i
var origin:Vector2
var plan
var downtown:bool

func rect(center:Vector2,half:Vector2,angle:float,fade:float,value:float):
	if downtown:
		plan.frame=Transform3D(Basis(Vector3.UP,angle),Vector3(center.x,0.,center.y))
		plan.shade(0.,0.,2.*half.x,2.*half.y,fade,value)
		return
	var c:Vector2=(center-origin)*PITCH
	var extent=absf(cos(angle))*half+absf(sin(angle))*Vector2(half.y,half.x)
	var r:Vector2=(extent+Vector2.ONE*fade)*PITCH
	var axes=Transform2D(angle,Vector2.ZERO)
	for y in range(maxi(0,floori(c.y-r.y)),mini(SIZE,ceili(c.y+r.y))):
		for x in range(maxi(0,floori(c.x-r.x)),mini(SIZE,ceili(c.x+r.x))):
			var delta:Vector2=(axes*(Vector2(x+.5,y+.5)-c)).abs()-half*PITCH
			var d:float=delta.max(Vector2.ZERO).length()
			var opacity:float=value*(1.-smoothstep(0.,fade*PITCH,d))
			if opacity>page.get_pixel(corner.x+x,corner.y+y).r:
				page.set_pixel(corner.x+x,corner.y+y,Color(opacity,0.,0.))

# Lab only. A single pad follows the active sample, so rebuilding the
# selection also releases the last contact texture (9 KiB, no extra light).
func review_floor(b):
	page=Image.create_empty(SIZE,SIZE,false,Image.FORMAT_R8)
	origin=-Vector2.ONE*16.
	rect(Vector2.ZERO,Vector2(b.width,b.depth),0.,1.32,.82)
	for part in b.solid.get_children():
		var tx:Transform3D=part.transform
		var half:Vector3=part.shape.size*.5
		if tx.origin.y-half.y>.18:continue
		if absf(tx.origin.x)+half.x<b.width and absf(tx.origin.z)+half.z<b.depth:continue
		rect(Vector2(tx.origin.x,tx.origin.z),Vector2(half.x,half.z),tx.basis.get_euler().y,.59,.51)
	var pad=MeshInstance3D.new()
	pad.name="ReviewLawn"
	pad.mesh=BoxMesh.new()
	pad.mesh.size=Vector3(34.32,.19,28.6)
	pad.position.y=-.121
	pad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var turf=ShaderMaterial.new()
	turf.shader=preload("review_lawn.gdshader")
	turf.set_shader_parameter("contact",ImageTexture.create_from_image(page))
	pad.material_override=turf
	b.add_child(pad)

func stamp_tile(base:Vector2,tile:int,pixels:PackedByteArray,land):
	assert(tile<64)
	origin=base
	corner=Vector2i(tile%8,tile>>3)*SIZE
	for z in range(2,30):
		var idx:int=land.index(origin.x+2.,origin.y+z)*3
		for x in range(2,30):
			if pixels[idx]==13:
				# Render-only address; keep physical land classes untouched.
				pixels[idx]=20+roundi(pixels[idx+2]*7./255.)
				pixels[idx+1]=int(corner.x/PITCH)+x
				pixels[idx+2]=int(corner.y/PITCH)+z
			idx+=3

func bake(district,land):
	page=Image.create_empty(8*SIZE,8*SIZE,false,Image.FORMAT_R8)
	plan=district
	var tile=0
	var saved=district.frame
	var pixels:PackedByteArray=land.land.duplicate()
	for row in district.yards:
		var b=row[2]
		var pos:Vector2=row[1]
		downtown=land.ground(pos.x,pos.y)<-.10 and absf(pos.x)<102. and absf(pos.y)<106.
		if not downtown:
			stamp_tile(pos.floor()-Vector2(16,16),tile,pixels,land)
			tile+=1
			rect(pos,Vector2(b.width,b.depth),b.rotation.y,1.32,.82)
		land.flora.borders.contact(b,self)
		for item in b.furniture_rows:
			if item.room!="Sân sau" and item.id!="creek.firewood":continue
			for i in range(item.first,item.last):
				var part=b.solid.get_child(i)
				var tx:Transform3D=b.transform*part.transform
				var half:Vector3=part.shape.size*.5
				if tx.origin.y-half.y-b.position.y>.22:continue
				rect(Vector2(tx.origin.x,tx.origin.z),Vector2(half.x,half.z),tx.basis.get_euler().y,.64,.56)
	# The farm lots share the existing 8x8 atlas. Tile only occupied
	# segments of the two verges, with two extra border metres per edge.
	var shelter=land.flora.borders.windbreak
	if not shelter.is_empty():
		downtown=false
		for z in [-62.,28.]:
			for x in [106.,134.,162.,190.]:
				var base=Vector2(x,z)
				var area=Rect2(base,Vector2(28.,28.)).grow(2.35)
				var hits=false
				for root in shelter:
					var pos=Vector2(root.x,root.z)
					if not area.has_point(pos):continue
					if not hits:
						stamp_tile(base-Vector2(2.,2.),tile,pixels,land)
						tile+=1
						hits=true
					rect(pos,Vector2(.28,.28),0.,1.88,.86)
	district.frame=saved
	land.mat.set_shader_parameter("plot_contact",ImageTexture.create_from_image(page))
	return pixels
