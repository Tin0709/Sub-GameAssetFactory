extends RefCounted
## The survey stops at a metre grid. The perspective backdrop starts on
## a five-metre lattice. Match the last block of each live 50 m page,
## then taper its tread into the old lattice. No new walkable geometry.
var slots={}
var raster=Image.create(160,1,false,Image.FORMAT_R8)
var pages=ImageTexture.create_from_image(raster)
var dirty=false
var last=-1
var length=2.4
var compact="split_treads" not in OS.get_cmdline_user_args()
var saved=0

func open(material):
	material.set_shader_parameter("lip_pages",pages)

func select(key,on):
	if not slots.has(key):return
	raster.set_pixel(slots[key],0,Color.WHITE if on else Color.BLACK)
	dirty=true

func sync():
	if dirty:
		pages.update(raster)
		dirty=false

# Every page tapers to the unmodified profile at either end, including
# corners where two outer slopes meet. A shared step can never split.
func fill(world,key:Vector2i,side:int,points:PackedVector3Array,uv:PackedVector2Array,
		cover:PackedVector2Array,indices:PackedInt32Array,heights:PackedFloat32Array,first:int):
	if not slots.has(key):slots[key]=slots.size()
	var slot=slots[key]
	var strip=indices.slice(first)
	indices.resize(first)
	heights.resize(points.size())
	var vertical=side<2
	for j in range(0,strip.size(),6):
		var a=strip[j]
		var b=strip[j+1]
		var c=strip[j+2]
		var d=strip[j+5]
		var start=roundi(points[a].z if vertical else points[a].x)
		var width=roundi(points[b].z-points[a].z if vertical else points[b].x-points[a].x)
		var i=0
		while i<width:
			var site=points[a].lerp(points[b],(i+.5)/width)
			var level=world.ground(site.x,site.z)
			var wet=world.kind(site.x,site.z)==4
			# A constant run inside one original chord needs only two
			# transverse profiles. Never interpolate over a step, a wet
			# cell or the slanted metre adjoining a page boundary.
			var run=1
			if compact and not wet and (start+i)%50:
				while i+run<width and (start+i+run+1)%50:
					var next=points[a].lerp(points[b],(i+run+.5)/width)
					if world.kind(next.x,next.z)==4 or world.ground(next.x,next.z)!=level:break
					run+=1
				saved+=run-1
			var q=points.size()
			for end in [0,run]:
				var t=float(i+end)/width
				var base=points[a].lerp(points[b],t)
				var outer=points[d].lerp(points[c],t)
				var edge=(start+i+end)%50==0
				var texel=cover[a].lerp(cover[b],t)
				var final=cover[d].lerp(cover[c],t)
				for dist in [0.,length,6.]:
					var portion=dist/6.
					var v=base.lerp(outer,portion)
					heights.append(v.y)
					if not edge and not wet and dist<6.:v.y=level
					points.append(v)
					uv.append(Vector2(dist,side+4*(slot+1)))
					cover.append(texel.lerp(final,portion))
			indices.append_array(PackedInt32Array([q,q+3,q+4,q,q+4,q+1,q+1,q+4,q+5,q+1,q+5,q+2]))
			if (start+i)%50 and last>=0 and absf(points[last].y-points[q].y)>.001:
				indices.append_array(PackedInt32Array([last,q,q+1,last,q+1,last+1,last+1,q+1,q+2]))
			last=q+3
			i+=run

# Keep each trunk buried in both versions of its supporting triangle.
var rooted=0
var unmatched=0
var worst=0.
func seat(trees,points:PackedVector3Array,indices:PackedInt32Array,heights:PackedFloat32Array,first):
	for row in trees:
		var t:Transform3D=row[0][row[1]]
		var found=false
		for j in range(first,indices.size(),3):
			var a=indices[j]
			var b=indices[j+1]
			var c=indices[j+2]
			var ab=points[b]-points[a]
			var ac=points[c]-points[a]
			var ap=t.origin-points[a]
			var det=ab.x*ac.z-ab.z*ac.x
			if absf(det)<.001:continue
			var u=(ap.x*ac.z-ap.z*ac.x)/det
			var v=(ap.z*ab.x-ap.x*ab.z)/det
			if u<-.0001 or v<-.0001 or u+v>1.0001:continue
			var y=points[a].y+u*ab.y+v*ac.y
			var far_y=heights[a]*(1.-u-v)+heights[b]*u+heights[c]*v
			var sink=maxf(0.,t.origin.y+.12-minf(y,far_y))
			worst=maxf(worst,sink)
			t.origin.y-=sink
			row[0][row[1]]=t
			rooted+=1
			found=true
			break
		if not found:unmatched+=1
