extends RefCounted
## 64 plots share one 576 KiB R8 atlas. Each footprint occupies a 32 m tile.
## Stamp only fixed outdoor solids before deferred furniture streams in.
const PITCH=3
const SIDE=32
const SIZE=SIDE*PITCH
var page=Image.create_empty(8*SIZE,8*SIZE,false,Image.FORMAT_R8)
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

func bake(district,land):
	plan=district
	var tile=0
	var saved=district.frame
	var pixels:PackedByteArray=land.land.duplicate()
	for row in district.yards:
		var b=row[2]
		var pos:Vector2=row[1]
		downtown=land.ground(pos.x,pos.y)<-.10 and absf(pos.x)<102. and absf(pos.y)<106.
		if not downtown:
			assert(tile<64)
			origin=pos.floor()-Vector2(16,16)
			corner=Vector2i(tile%8,tile>>3)*SIZE
			tile+=1
			for z in range(2,30):
				var idx:int=land.index(origin.x+2.,origin.y+z)*3
				for x in range(2,30):
					if pixels[idx]==13:
						# Render-only address; keep physical land classes untouched.
						pixels[idx]=20+roundi(pixels[idx+2]*7./255.)
						pixels[idx+1]=int(corner.x/PITCH)+x
						pixels[idx+2]=int(corner.y/PITCH)+z
					idx+=3
			rect(pos,Vector2(b.width,b.depth),b.rotation.y,1.32,.82)
		for item in b.furniture_rows:
			if item.room!="Sân sau" and item.id!="creek.firewood":continue
			for i in range(item.first,item.last):
				var part=b.solid.get_child(i)
				var tx:Transform3D=b.transform*part.transform
				var half:Vector3=part.shape.size*.5
				if tx.origin.y-half.y-b.position.y>.22:continue
				rect(Vector2(tx.origin.x,tx.origin.z),Vector2(half.x,half.z),tx.basis.get_euler().y,.64,.56)
	district.frame=saved
	land.mat.set_shader_parameter("plot_contact",ImageTexture.create_from_image(page))
	return pixels
