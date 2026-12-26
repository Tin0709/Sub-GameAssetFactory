extends RefCounted
## A local 16 px/m leaf spray. Mipmapped alpha test is shared by every tree,
## no external atlas or additional material batch per species.
static func spray() -> ImageTexture:
	var tex=Image.create_empty(32,32,false,Image.FORMAT_R8)
	var rng=RandomNumberGenerator.new()
	rng.seed=197905
	for s in [-1,1]:
		for j in 5:
			var length=12-j*2
			for i in length:
				var x=15+s*i
				var y=1+5*j+int(i*.47)
				for a in 4:
					var at=Vector2i(x+rng.randi_range(-2,2),y+rng.randi_range(-2,4))
					var shade=rng.randf_range(.62,1.)
					for u in 2:
						for v in 3:
							if at.y+v>=0:tex.set_pixel(at.x+u,at.y+v,Color(shade,0,0))
	tex.generate_mipmaps()
	return ImageTexture.create_from_image(tex)

static func frond(st:SurfaceTool,root:Vector3,angle:float,width:float,reach:float,c:Color):
	var tangent=Vector3(cos(angle),0,sin(angle))
	var outward=Vector3(-sin(angle),0,cos(angle))
	var normal=(Vector3.UP+outward*.7).normalized()
	for i in [0,1,2,2,3,0]:
		var tip=i>=2
		var right=i==1 or i==2
		st.set_uv(Vector2(2.+float(right),float(tip)))
		st.set_normal(normal)
		st.set_color(c.srgb_to_linear()*(1.18 if tip else .84))
		st.add_vertex(root+tangent*width*(.5 if right else -.5)+(outward-Vector3.UP*.68)*reach*float(tip))

## Blocky sandstone, clipped corners and a narrow sun-facing bevel.
static func stone(st:SurfaceTool,center:Vector3,extent:Vector3,paint:Color,cap:Color):
	var ring=[Vector2(-.5,-.36),Vector2(-.31,-.5),Vector2(.39,-.5),Vector2(.5,-.24),
		Vector2(.5,.36),Vector2(.32,.5),Vector2(-.42,.5),Vector2(-.5,.41)]
	var base=paint.srgb_to_linear()
	var crown=cap.srgb_to_linear()
	st.set_uv(Vector2.ZERO)
	for j in 8:
		var a=Vector3(ring[j].x,0,ring[j].y)*extent
		var b=Vector3(ring[(j+1)%8].x,0,ring[(j+1)%8].y)*extent
		var normal=(b-a).cross(Vector3.UP).normalized()
		for layer in 2:
			st.set_normal(normal if layer==0 else (normal+Vector3.UP).normalized())
			for i in [0,1,2,2,3,0]:
				var point=a if i in [0,3] else b
				var row=layer+int(i>=2)
				st.set_color([base*.42,base,base.lerp(crown,.6)*1.17][row])
				st.add_vertex(center+point*[1.,.96,.83][row]+Vector3.UP*extent.y*[-.67,.39,.5][row])
		st.set_normal(Vector3.UP)
		st.set_color(crown)
		for v in [a,b,Vector3.ZERO]:
			st.add_vertex(center+v*.83+Vector3.UP*extent.y*.5)
