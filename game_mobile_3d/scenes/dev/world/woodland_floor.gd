extends RefCounted
## Original 24-pixel silhouettes. Three variants share each biome's plane
## footprint. Atlas padding keeps mips out of neighbouring plants.
const SHAPES={
	0:[0,1.37,.735], 1:[1,1.35,.77], 2:[2,1.41,.84],
	4:[3,1.42,.686], 5:[4,1.03,.47], 14:[5,1.49,.96]}
const HUES=[
	["526b22","9fbe38"],["27452b","659529"],["756b23","d3b646"],
	["446622","92bb32"],["695b32","c9b052"],["566a21","b5c83b"]]
const BLOOMS=["fff5cf","edc859","a5baf3","c7a2e9","ffeeb3","ef9853"]
var image=Image.create_empty(128,192,false,Image.FORMAT_RGBA8)
var rng=RandomNumberGenerator.new()
var origin:Vector2i

func paint(x:int,y:int,tone:Color):
	if x<0 or x>=24 or y<0 or y>=16:return
	tone.a=1.
	image.set_pixel(origin.x+x,origin.y+y,tone)

func leaves(kind):
	var root=Color(HUES[kind][0])
	var tip=Color(HUES[kind][1])
	# Work from the back to the front, breaking the crest and the root line.
	for j in 23:
		var x=rng.randi_range(2,21)
		var bias=float(x-12)/12.
		var high=roundi((.87-.39*absf(bias))*rng.randf_range(8.,17.)-(2. if j>14 else 0.))
		var slant=rng.randf_range(-2.,2.)+bias*2.
		var shade=rng.randf_range(.82,1.09)
		for y in high:
			var t=float(y)/high
			var hue=root.lerp(tip,snappedf(sqrt(t)*shade,.2))
			var u=x+roundi(slant*floorf(y*.5)*2./high*t)
			paint(u,y,hue)
			if y<high-1 or j%3!=0:paint(u+1,y,hue*.94)
			if y<high/2 and j%2==0:paint(u-1,y,hue*.82)
			if y==high-1 and (kind in [2,5]) and j%6==0:
				for v in 3:paint(u,y+v,Color("efcb71"))

func fern(variant):
	for i in 6:
		var sign=1 if (i+variant)%2 else -1
		var x=rng.randi_range(9,14)
		var length=9+i%3*2
		for t in range(length):
			var u=x+sign*roundi(t*(.54+.13*(i%3)))
			var v=roundi(t*1.24-t*t*(.036 if i%3!=1 else .056))
			var hue=Color("254321").lerp(Color("90b142"),float(t)/length)
			paint(u,v,hue)
			if t<2:continue
			paint(u-sign,v+1,hue*1.06)
			if t%2==0:
				paint(u-sign,v+2,hue*1.09)
				paint(u+sign,v-1,hue*.91)
				paint(u+sign*2,v-1,hue*.89)

func blooms(kind,variant):
	var x=8+variant*4
	var h=13-variant%2
	for y in h:
		paint(x,y,Color("648539"))
		if y==7 or y==9:
			var side=1 if y==7 else -1
			paint(x+side,y+1,Color("81ae38"))
			paint(x+side*2,y+1,Color("7ea338"))
	var hue=Color(BLOOMS[variant+(3 if kind==2 else 0)])
	for offset in [Vector2i(0,1),Vector2i(1,0),Vector2i(-1,0),Vector2i(0,-1)]:
		paint(x+offset.x,h+offset.y,hue)
	paint(x,h,Color("ffbf34") if variant!=1 else Color("d67b27"))

func bake():
	rng.seed=19890823
	for kind in 6:
		for v in 3:
			origin=Vector2i(v*32+4,kind*32+8)
			leaves(kind)
			if kind==1:fern(v)
			if kind in [0,2] and v!=1:blooms(kind,v)
	image.fix_alpha_edges()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

static func clump(id):
	var spec=SHAPES[id]
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var across=Vector3.RIGHT.rotated(Vector3.UP,[0.,1.32,2.26][i])
		var fall=across.cross(Vector3.UP)*(-1. if i%2==0 else 1.)
		for j in [0,1,2,2,3,0]:
			var x=1. if j in [1,2] else 0.
			var y=1. if j>=2 else 0.
			var uv=Vector2(i*32+4+24*x,spec[0]*32+8+16*y)/Vector2(128,192)
			st.set_uv2(uv)
			st.set_uv(Vector2(1.375,y*.81))
			st.set_normal(Vector3.UP)
			st.set_color(Color.WHITE)
			var bottom=across*((x-.5)*spec[1]*(.73+.52*y))
			bottom+=fall*(.142-.432*y)
			# Fan the tips away from a narrower root. Avoid dark straight
			# lines radiating from the plant at Jade's viewing angle.
			st.add_vertex(bottom+Vector3.UP*(spec[2]*(1.-.072*i)*y-.042))
	st.index()
	return st.commit()
