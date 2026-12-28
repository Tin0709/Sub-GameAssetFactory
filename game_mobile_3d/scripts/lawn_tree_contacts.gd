extends RefCounted
## Compact pivot for mown ground, alongside forest 0..15, orchard 16..19,
## tracks 21..100 and ring/empty 254..255. Singles use 101..244. Shared
## cells use 245..253 to index pairs of offsets, without another texture.
## Apply after plot packing. RGB may hold a yard address and must survive.
const LIMIT:=9
var pairs:=PackedVector4Array()

static func address(tag:int)->Vector2:
	var idx:=tag-101
	return Vector2(idx%12-3,floori(idx/12.)-3)*.2

func combine(a:int,b:int)->int:
	if a==255 or a==b:return b
	if a<101 or a>244:return a
	var first:=address(mini(a,b))
	var second:=address(maxi(a,b))
	var pair:=Vector4(first.x,first.y,second.x,second.y)
	var slot:=pairs.find(pair)
	if slot<0:
		if pairs.size()==LIMIT:
			# More varied overlaps on another map keep the nearer pivot.
			var center:=Vector2(.5,.5)
			return mini(a,b) if first.distance_squared_to(center)<=second.distance_squared_to(center) else maxi(a,b)
		slot=pairs.size()
		pairs.append(pair)
	return 245+slot

func stamp(sheet:Image, offset:Vector2i, height:PackedFloat32Array, root:Vector3)->int:
	var size:=sheet.get_size()
	if sheet.get_format()!=Image.FORMAT_RGBA8 or height.size()!=size.x*size.y:return 0
	var pivot:=Vector2i(roundi(root.x*5.),roundi(root.z*5.))-offset*5
	var home:=Vector2i(floori(root.x),floori(root.z))-offset
	if not Rect2i(Vector2i.ZERO,size).has_point(home):return 0
	var level:=height[home.y*size.x+home.x]
	if absf(level-root.y)>.16:return 0
	var count:=0
	for z in range(maxi(0,home.y-1),mini(size.y,home.y+2)):
		for x in range(maxi(0,home.x-1),mini(size.x,home.x+2)):
			var local:=pivot-Vector2i(x,z)*5+Vector2i(3,3)
			if local.x<0 or local.x>=12 or local.y<0 or local.y>=12:continue
			if absf(height[z*size.x+x]-level)>.02:continue
			var c:=sheet.get_pixel(x,z)
			if c.r8!=13 and (c.r8<20 or c.r8>27):continue
			var before:=c.a8
			c.a8=combine(before,101+local.y*12+local.x)
			if before==c.a8:continue
			sheet.set_pixel(x,z,c)
			if before==255:count+=1
	return count
