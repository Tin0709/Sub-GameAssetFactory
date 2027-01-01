extends RefCounted
## Buried vertical strips, not render geometry. Each strip follows a line
## shared by both the one-metre walk surface and the five-metre far mesh.
static func install(v):
	var start=Time.get_ticks_usec()
	var interval=25 if "close_ridge" in OS.get_cmdline_user_args() else 50
	var vertices=PackedVector3Array()
	var triangles=PackedInt32Array()
	for axis in 2:
		var across:int=v.span[axis]
		var along:int=v.span[1-axis]
		var cross_stride:int=1 if axis==0 else v.span.x
		var stride:int=v.span.x if axis==0 else 1
		for line in range(interval,across,interval):
			for t in range(10,along-10,10):
				var height=INF
				var index:int=line*cross_stride+(t-1)*stride
				for j in 12:
					height=minf(height,minf(v.top[index],v.top[index-cross_stride]))
					index+=stride
				if height< -3.:continue
				var x=v.offset.x+(line if axis==0 else t)
				var z=v.offset.y+(t if axis==0 else line)
				var a=Vector3(x,height-.37,z)
				var b=a+(Vector3.BACK if axis==0 else Vector3.RIGHT)*10.
				var k=vertices.size()
				vertices.append(a)
				vertices.append(b)
				vertices.append(Vector3(b.x,-8.,b.z))
				vertices.append(Vector3(a.x,-8.,a.z))
				triangles.append_array(PackedInt32Array([k,k+1,k+2,k+2,k+3,k]))
	var proxy=OccluderInstance3D.new()
	var mesh=ArrayOccluder3D.new()
	mesh.set_arrays(vertices,triangles)
	proxy.occluder=mesh
	v.add_child(proxy)
	print("RIDGE ",vertices.size()/4," strips ",Time.get_ticks_usec()-start," us")
