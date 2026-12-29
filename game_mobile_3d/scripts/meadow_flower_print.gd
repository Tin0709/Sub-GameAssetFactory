extends RefCounted
## Bake four small, normalized root silhouettes once. A page lives beside
## the 49 streamed grass slots and uses the same nearest sampler as the soil.
const PAGE:=50
const KINDS:=4

static func stamp(mesh:Mesh)->Image:
	var bounds:=mesh.get_aabb()
	var center:=bounds.get_center()
	var radius:=maxf(bounds.size.y,.001)
	var seeds:=PackedVector2Array()
	var petals:=PackedVector2Array()
	for surface in mesh.get_surface_count():
		var vertices:PackedVector3Array=mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for v in vertices:
			var h:float=(v.y-bounds.position.y)/radius
			if h>.07 and h<.78:continue
			var pos:=Vector2(v.x-center.x,v.z-center.z)/radius
			# Ignore duplicates from seams and the two sides of a leaf.
			pos=pos.snapped(Vector2(.04,.04))
			if h>=.78:
				if not petals.has(pos):petals.append(pos)
			elif not seeds.has(pos):seeds.append(pos)
	var image:=Image.create_empty(PAGE,PAGE,false,Image.FORMAT_RGBA8)
	for y in PAGE:
		for x in PAGE:
			var p:=(Vector2(x+.5,y+.5)/PAGE-.5*Vector2.ONE)*2.
			var d:=1.
			for point in seeds:d=minf(d,p.distance_squared_to(point))
			var r:=sqrt(d)
			# A soft upper silhouette shares the existing RGBA page.
			var head:=1.
			for point in petals:head=minf(head,p.distance_squared_to(point))
			image.set_pixel(x,y,Color(1.-smoothstep(.029,.21,r),1.-smoothstep(.029,.36,r),1.-smoothstep(.02,.19,sqrt(head)),0.))
	return image

## One plant assembly per square on the regular meadow layout. The first
## byte is the root (0 reserved for empty), then yaw, height and species.
static func write(pixels:PackedByteArray,key:Vector2i,buf:PackedFloat32Array,bounds:AABB,kind:int,owner:=0):
	var pivot:=bounds.get_center()
	for i in range(0,buf.size(),16):
		var x:=buf[i+3]+buf[i]*pivot.x+buf[i+2]*pivot.z-key.x
		var z:=buf[i+11]+buf[i+8]*pivot.x+buf[i+10]*pivot.z-key.y
		var u:=floori(x)
		var v:=floori(z)
		if u<0 or v<0 or u>=PAGE or v>=PAGE:continue
		var slot:=4*(u+PAGE*v)
		var at:=floori((x-u)*16.)+16*floori((z-v)*16.)
		var turn:=roundi(atan2(buf[i+2],buf[i])*16./TAU)&15
		var height:=clampi(roundi((buf[i+5]*bounds.size.y-.48)/.14),0,3)
		# An exclusive flower cell no longer has a second grass fan
		# underneath it to supply the contact coordinates and page ID.
		if owner>0:
			pixels[slot]=at
			pixels[slot+1]=owner
		pixels[slot+2]=maxi(1,at)
		pixels[slot+3]=turn|(height<<4)|(kind<<6)
