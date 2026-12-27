extends RefCounted
## Conform only the walking surface of painted lanes to a recessed lot.
## Keep the survey, collision, minimap and plant roots at authored heights.
var area:Rect2i
var lift:=PackedFloat32Array()
var bed:float

func setup(terrain,chart:Image,origin:Vector2i,rate:int,kind:int,base:float,walk:float):
	bed=base
	area=Rect2i(origin,chart.get_size()/rate)
	lift.resize(area.size.x*area.size.y)
	# The four adjoining cells must share a horizontal pad. Leave its
	# perimeter fixed so retaining walls and road lips remain sealed.
	for z in range(1,area.size.y):
		for x in range(1,area.size.x):
			var u=x*rate
			var v=z*rate
			var edge=maxf(maxf(chart.get_pixel(u,v).r,chart.get_pixel(u-1,v).r),
					maxf(chart.get_pixel(u,v-1).r,chart.get_pixel(u-1,v-1).r))
			if edge<=0.:continue
			var pos=origin+Vector2i(x,z)
			var shared=true
			for d in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.UP,Vector2i(-1,-1)]:
				var q=pos+d
				if terrain.kind(q.x,q.y)!=kind or not is_equal_approx(terrain.ground(q.x,q.y),base):
					shared=false
					break
			if shared:
				lift[z*area.size.x+x]=(walk-base)*smoothstep(0.,.46,edge)

func rise(x:int,z:int)->float:
	if not area.has_point(Vector2i(x,z)):return 0.
	return lift[(z-area.position.y)*area.size.x+x-area.position.x]

func height(x:float,z:float,base:float)->float:
	if not is_equal_approx(base,bed):return base
	var i=floori(x)
	var j=floori(z)
	var u=x-i
	var v=z-j
	# Same A-C diagonal as the indexed panels, including shoulder triangles.
	var mid=rise(i+1,j) if u>v else rise(i,j+1)
	return base+rise(i,j)*(1.-maxf(u,v))+mid*absf(u-v)+rise(i+1,j+1)*minf(u,v)

func fit(src:PackedVector3Array,skirt_count:int)->PackedVector3Array:
	var dst:=PackedVector3Array()
	var limit=src.size()-skirt_count
	for i in range(0,limit,4):
		var a=src[i]
		var c=src[i+2]
		if c.z-a.z!=1. or c.x<=a.x or not is_equal_approx(a.y,bed) or c.y!=a.y or src[i+1].y!=a.y or src[i+3].y!=a.y:
			dst.append_array(src.slice(i,i+4))
			continue
		# Only split the exported row where its cross-section changes.
		var z=int(a.z)
		var start=int(a.x)
		var lo=rise(start,z)
		var hi=rise(start,z+1)
		for x in range(start+1,int(c.x)+1):
			var next_lo=rise(x,z)
			var next_hi=rise(x,z+1)
			if lo!=next_lo or hi!=next_hi:
				if start<x-1:
					quad(dst,start,x-1,z,lo,lo,hi,hi)
				quad(dst,x-1,x,z,lo,next_lo,next_hi,hi)
				start=x
				lo=next_lo
				hi=next_hi
		if start<c.x:quad(dst,start,int(c.x),z,lo,lo,hi,hi)
	# Extend just the upper pair of the mixed detail skirt.
	for i in range(limit,src.size()):
		var p=src[i]
		if i%4<2:
			var dy=rise(int(p.x),int(p.z))
			if dy>0.:p.y=maxf(p.y,bed+dy)
		dst.append(p)
	return dst

func quad(dst:PackedVector3Array,x:int,end:int,z:int,a:float,b:float,c:float,d:float):
	dst.append(Vector3(x,bed+a,z))
	dst.append(Vector3(end,bed+b,z))
	dst.append(Vector3(end,bed+c,z+1))
	dst.append(Vector3(x,bed+d,z+1))
