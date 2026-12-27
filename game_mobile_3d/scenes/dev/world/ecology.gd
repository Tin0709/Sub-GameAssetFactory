extends RefCounted
# Two tileable 8 m leaf swatches: red broadleaf clusters, green needle
# combs. Both channels share the same sampler and mip chain.
static func canopy_print(bark:=false):
	var sheet=Image.create_empty(128,128,false,Image.FORMAT_RGBA8 if bark else Image.FORMAT_RG8)
	sheet.fill(Color(.095,.082,.5,0.))
	var rng=RandomNumberGenerator.new()
	rng.seed=195807
	for i in 1356:
		var x=rng.randi_range(0,127)
		var y=rng.randi_range(0,127)
		var direction=1 if i%2 else -1
		var tone=rng.randf_range(.32,.93)
		# A stepped lozenge, rooted in the darker, overlapping lower pair.
		for j in 4:
			var breadth=[2,4,3,1][j]
			for k in breadth:
				var u=(x+direction*(k+int(j*.74)))&127
				var v=(y+j)&127
				var c=sheet.get_pixel(u,v)
				c.r=tone*[.62,.89,1.,1.08][j]
				sheet.set_pixel(u,v,c)
		var height=rng.randi_range(2,4)
		for j in height:
			for k in 5-j:
				var u=(x+k*direction)&127
				var v=(y+j+int(k*.56))&127
				var c=sheet.get_pixel(u,v)
				c.g=tone*(.61+.129*k)
				sheet.set_pixel(u,v,c)
	if bark:woodcut(sheet)
	sheet.generate_mipmaps()
	return ImageTexture.create_from_image(sheet)

# B follows the grain. A holds little clusters of lichen. All four
# inks share a mip chain with the same physical 16 px/m density.
const FURROWS=[
	["120","120","120","120","012","012","012","010"],
	["010","210","210","200","200","200","200","230","230","030"],
	["0200","1200","1200","1230","1200","1200","1200","2000"],
	["010","021","021","021","020"],
	["0010","0121","1202","1202","0121","0120","0100"]]
const LICHEN=[
	["00110","01221","12210","11000"],
	["0010","0121","0200","1100","0010"],
	["10010","01221","12210"]]
static func woodcut(sheet:Image):
	var gen:=RandomNumberGenerator.new()
	gen.seed=2904
	# Long strips of slightly different cambium, laid under the short
	# incisions. Keep a broad value rhythm through the shaded faces.
	for i in 416:
		var x0=gen.randi()&127
		var y0=gen.randi()&127
		var breadth=gen.randi_range(1,3)
		var length=gen.randi_range(7,21)
		var value=gen.randf_range(-.144,.16)
		for j in length:
			for k in breadth:
				if (j==0 or j==length-1) and k==0:continue
				var x=(x0+k)&127
				var y=(y0+j)&127
				var c=sheet.get_pixel(x,y)
				c.b=.5+value
				sheet.set_pixel(x,y,c)
	gen.seed=2904
	for patches in [false,true]:
		var stamps=LICHEN if patches else FURROWS
		for i in (96 if patches else 364):
			var form=stamps[gen.randi()%stamps.size()]
			var x0=gen.randi()&127
			var y0=gen.randi()&127
			var dx=1 if i%3 else -1
			var gain=gen.randf_range(.52,1.)
			for j in form.size():
				var line:String=form[j]
				for k in line.length():
					var ink=line.unicode_at(k)-48
					if ink==0:continue
					var x=(x0+k*dx)&127
					var y=(y0+j)&127
					var c=sheet.get_pixel(x,y)
					if patches:c.a=gain*(.53 if ink==1 else 1.)
					else:c.b=clampf(c.b+gain*[0.,-.199,.156,.31][ink],.08,.98)
					sheet.set_pixel(x,y,c)

## A local 16 px/m leaf spray shared by every tree.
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
	# Only the spray needs two faces. Solid canopy boxes use backface culling.
	for i in [0,1,2,2,3,0,2,1,0,0,3,2]:
		var tip=i>=2
		var right=i==1 or i==2
		st.set_uv(Vector2(2.+float(right),float(tip)))
		st.set_normal(normal)
		st.set_color(c.srgb_to_linear()*(1.18 if tip else .84))
		st.add_vertex(root+tangent*width*(.5 if right else -.5)+(outward-Vector3.UP*.68)*reach*float(tip))

## Blocky sandstone, clipped corners and a narrow sun-facing bevel.
static func stone(st:SurfaceTool,center:Vector3,extent:Vector3,paint:Color,cap:Color,seat:=0.,split:=false):
	var foot=seat-center.y if seat<0. else -.67*extent.y
	var ring=[Vector2(-.5,-.36),Vector2(-.31,-.5),Vector2(.39,-.5),Vector2(.5,-.24),
		Vector2(.5,.36),Vector2(.32,.5),Vector2(-.42,.5),Vector2(-.5,.41)]
	var base=paint.srgb_to_linear()
	var crown=cap.srgb_to_linear()
	# Reserve -0.75 for persistent outcrops. Loose scree uses -1 or -2.
	st.set_uv(Vector2(-.75,1. if split else 0.))
	for j in 8:
		var a=Vector3(ring[j].x,0,ring[j].y)*extent
		var b=Vector3(ring[(j+1)%8].x,0,ring[(j+1)%8].y)*extent
		var normal=Vector3.UP.cross(b-a).normalized()
		for layer in 2:
			st.set_normal(normal if layer==0 else (normal+Vector3.UP).normalized())
			for i in [0,1,2,2,3,0]:
				var point=a if i in [0,3] else b
				var row=layer+int(i>=2)
				st.set_color([base*.42,base,base.lerp(crown,.6)*1.17][row])
				st.add_vertex(center+point*[1.,.96,.83][row]+Vector3.UP*[foot,.39*extent.y,.5*extent.y][row])
		# Seal the bottom where the rock projects over a steep drop.
		st.set_normal(Vector3.DOWN)
		st.set_color(base*.36)
		for v in [b,a,Vector3.ZERO]:
			st.add_vertex(center+v+Vector3.UP*foot)
		st.set_normal(Vector3.UP)
		st.set_color(crown)
		for v in [a,b,Vector3.ZERO]:
			st.add_vertex(center+v*.83+Vector3.UP*extent.y*.5)

# Small scree stays under one cell across any rotation. Low, truncated
# faces read differently from the sandstone beds and take no collision.
static func chip(st:SurfaceTool,origin:Vector3,span:Vector3,rock:Color,top:Color,wet:=false):
	var ring=[Vector3(-.51,0.,-.28),Vector3(.15,0.,-.47),Vector3(.55,0.,-.23),
		Vector3(.45,0.,.38),Vector3(-.13,0.,.51),Vector3(-.48,0.,.22)]
	st.set_uv(Vector2(-2. if wet else -1.,0.))
	for j in 6:
		var a=ring[j]*span
		var b=ring[(j+1)%6]*span
		var base=rock.srgb_to_linear()
		var crown=top.srgb_to_linear()
		st.set_normal((Vector3.UP.cross(b-a).normalized()+Vector3.UP*.47).normalized())
		for i in [0,1,2,2,3,0]:
			var v=a if i in [0,3] else b
			st.set_color(base*.47 if i<2 else base.lerp(crown,.55))
			st.add_vertex(origin+v*(1. if i<2 else .68)+Vector3.UP*span.y*(-.44 if i<2 else .8))
		st.set_normal(Vector3.UP)
		st.set_color(crown)
		for v in [a,b,Vector3.ZERO]:
			st.add_vertex(origin+v*.68+Vector3.UP*span.y*.8)
