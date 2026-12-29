extends RefCounted
## Pumpkin leaves are folded along the midrib. Two stepped profiles share
## a 16 px sheet, with a solid green swatch below for the petioles.
const SHAPES=[
	["..ggvgg.","..glvgl.",".gglvgg.","ggsgvggg","sggvlggs",".glgvlg.","ggggvggg","sg.gl.gs","...gv...","....l..."],
	["...gvg..",".gggvgg.",".sglvgg.","ggglvlgg","sglgvglg",".gsgvgg.",".gglvlg.",".sggvgs.","..ggvg..","...lv..."]]
const INK={"s":"526f35","g":"709442","l":"88a948","v":"a4b84f"}
var st=SurfaceTool.new()

func _init():
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func sheet():
	var image=Image.create(16,16,false,Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	for k in 2:
		for y in 10:
			for x in 8:
				var mark=SHAPES[k][y][x]
				if mark!=".":image.set_pixel(x+8*k,y,Color(INK[mark]))
	image.fill_rect(Rect2i(0,12,16,4),Color("72913b"))
	image.fix_alpha_edges()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func quad(a,b,c,d,x0,y0,x1,y1,tint):
	var corners=[a,b,c,d]
	var uv=[Vector2(x0,y0),Vector2(x0,y1),Vector2(x1,y1),Vector2(x1,y0)]
	for i in [0,1,2,2,3,0]:
		st.set_uv(uv[i]/16.)
		st.set_normal(Vector3.UP)
		st.set_color(tint)
		st.add_vertex(corners[i])

func add(x:float,z:float,n:int):
	var rng=RandomNumberGenerator.new()
	rng.seed=197207+n*127
	var away=Vector3.LEFT if n%2 else Vector3.RIGHT
	var root=Vector3(x,.015,z)+away*.124
	# The runner leaves the crown at soil level and disappears under the fruit.
	var stem=Vector3(x,.042,z)+away*.124
	var joint=Vector3(x,.049,z+.087)
	var under=Vector3(x,.056,z+.081)-away*.21
	for ends in [[stem,joint],[joint,under]]:
		var width=Vector3(0.,0.,.033)
		quad(ends[0]-width,ends[1]-width,ends[1]+width,ends[0]+width,2,13,6,15,Color(.81,.89,.74))
	var count=3+n%3
	for j in count:
		var angle=lerpf(-1.81,1.95,float(j)/(count-1))+rng.randf_range(-.13,.13)
		var axis=away.rotated(Vector3.UP,angle)
		var side=axis.cross(Vector3.UP)
		var high=rng.randf_range(.145,.273)
		var elbow=root+axis*rng.randf_range(.19,.258)+Vector3.UP*high
		var end=elbow+axis*rng.randf_range(.345,.449)+Vector3.UP*rng.randf_range(-.073,.101)
		var value=rng.randf_range(.58,.97)
		var dye=Color(value,value,value*.96)
		# Crossed strips read in profile and from the overhead camera.
		for span in [side*.024,Vector3.UP*.024]:
			quad(root-span,elbow-span,elbow+span,root+span,2,13,6,15,dye)
		var width=side*rng.randf_range(.164,.216)
		var dip=Vector3.DOWN*rng.randf_range(.041,.079)
		var u=8*((j+n)%2)
		quad(elbow-width+dip,end-width+dip,end,elbow,u+.07,.08,u+4.,9.92,dye.darkened(.08))
		quad(elbow,end,end+width+dip,elbow+width+dip,u+4.,.08,u+7.93,9.92,dye)

func finish(parent):
	var mat=StandardMaterial3D.new()
	mat.albedo_texture=sheet()
	mat.vertex_color_use_as_albedo=true
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold=.42
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=1.
	st.index()
	var foliage=MeshInstance3D.new()
	foliage.name="Pumpkin leaves"
	foliage.mesh=st.commit()
	foliage.material_override=mat
	parent.add_child(foliage)
	return foliage
