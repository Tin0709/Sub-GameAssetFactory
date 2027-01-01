extends "../world/cp14/garden.gd"
## Trimmed hedges for the isolated Bowen lot. The rest of the planting uses
## Garden as before. One opaque surface for the lot, including the leaf cards.
const CROWN = ["a3ba43", "95ae39", "b2c94b", "859e36"]
const SHOOTS = ["bbd350", "a3bc3b", "94b438", "afc844"]
const SIDE = ["759336", "58782e", "64862b", "86a232"]
var clipped := Batch.new()

# The two maps use the same 16 texels per block. A mature leaf group spans
# 2–3 texels. Bright young clusters are smoother and transmit more light.
func _privet_material():
	var paint=Image.create(64,64,false,Image.FORMAT_RGB8)
	var mres=Image.create(64,64,false,Image.FORMAT_RGBA8)
	var pattern=RandomNumberGenerator.new()
	pattern.seed=49017
	for y in range(0,64,2):
		var x=pattern.randi_range(0,2)
		var end=x+64
		while x<end:
			var span=pattern.randi_range(2,3)
			var age=pattern.randi_range(0,4)
			var value=[254,235,213,191,169][age]
			for j in 2:
				for i in mini(span,end-x):
					var t=value-(5 if j==1 else 0)
					paint.set_pixel((x+i)%64,y+j,Color8(t,mini(t+1,255),t-6))
					mres.set_pixel((x+i)%64,y+j,Color8(0,146+age*19,0,144-age*27))
			x+=span
	for im in [paint,mres]:im.generate_mipmaps()
	var mat=ShaderMaterial.new()
	mat.resource_name="Bowen • clipped privet MRES"
	mat.shader=preload("bowen_privet.gdshader")
	mat.set_shader_parameter("paint",ImageTexture.create_from_image(paint))
	mat.set_shader_parameter("mres",ImageTexture.create_from_image(mres))
	return mat

func finish(plan):
	super.finish(plan)
	if clipped.indices.is_empty():return
	var mesh=ArrayMesh.new()
	if not surfaces.has("privet"):surfaces.privet=_privet_material()
	_surface(mesh,clipped,surfaces.privet,.027)
	var node=MeshInstance3D.new()
	node.name="Bowen_ClippedPrivet"
	node.mesh=mesh
	node.visibility_range_end=172.
	plan.add_child(node)
	clipped=Batch.new()

# Vertex alpha selects wood (0), a projecting square leaf (.5) or mass (1).
# The cards share a point with their parent, with the edge free to lift or curl.
func _tile(origin,u,v,tone,keep=false):
	var c=Color(_color(tone),.5)
	_face(origin,u,v,c.darkened(.12),c,keep)
	var start=batch.uv.size()-4
	for i in 4:
		batch.uv[start+i]=[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN][i]

func _tip(pos):
	var turn=rng.randf_range(-.21,.21)
	for i in 4:
		var out=X.rotated(Y,turn+PI*.5*i)
		var width=Y.cross(out)*2.45
		var lift=rng.randf_range(1.32,3.04)
		var root=pos-width*.5-Y*.1
		var stem=out*1.37+Y*lift
		_tile(root,width,stem,SIDE[i])
		_tile(root+stem,width,out*2.35+Y*rng.randf_range(-.83,.66),SHOOTS[i],false)
	var sprout=X.rotated(Y,turn+.6)
	_tile(pos-sprout*.84-Y*.15,sprout*1.68,Y*3.44+Z*.56,"b3ca44")

func _branch(pos,along,out):
	var bark=Color(_color("432d1a"),0.)
	var light=Color(_color("654124"),0.)
	var forks=[Y*2.75-out*.92,along*2.48+Y*3.22-out*.55,-along*1.98+Y*2.83-out*.53]
	for i in forks.size():
		var delta=forks[i]
		var root=pos if i==0 else pos+Y*1.21-out*.39
		_face(root-along*.56,along*1.12,delta,bark,light,false)
		_face(root-along*.56-out*.68,out*.68,delta,bark.darkened(.35),bark,false)
		_face(root+along*.56,-out*.68,delta,bark,bark.darkened(.3),false)

func _trim(origin,along,out,length,h):
	# Fold some crown tiles over the clipped edge. Irregular intervals leave
	# room between the projecting tips, preserving a straight silhouette.
	var x=rng.randi_range(1,3)
	while x<length-1:
		var lip=origin+along*x+Y*(h+.26)+out*.38
		_tile(lip,along*2.,-out*2.45-Y*.31,CROWN[rng.randi()%4])
		_tile(lip,along*2.,-Y*rng.randf_range(1.48,2.24)-out*.08,CROWN[rng.randi()%4])
		x+=rng.randi_range(4,9)
	x=rng.randi_range(3,7)
	while x<length-3:
		var y=rng.randi_range(3,h-4)
		var mid=origin+along*x+Y*y+out*.47
		# A short folded bridge grounds every sprig, including the low ones.
		_tile(mid-along,along*2.,-out*.6+Y*.31,"486224")
		var shade=rng.randi()%4
		var palette=SIDE if y>h*.38 else ["56752e","456223","67832f","668d32"]
		_tile(mid-along-Y,along*2.,Y*2.,palette[shade])
		for sign_x in [-1,1]:
			_tile(mid+along*sign_x-Y,Y*2.,along*sign_x*2.+out*.54-Y*.22,palette[(shade+1)%4])
		_tile(mid-Y-along,along*2.,out*1.17-Y*1.82,palette[(shade+2)%4])
		if rng.randf()<.64:
			_tile(mid+Y-along,along*2.,Y*1.8-out*.78,palette[(shade+3)%4])
		if h>=17 and x+7<length:
			var relief=origin+along*(x+5)+Y*(h-4 if y<h*.5 else 4)
			_tile(relief-out*.08,along*2.,out*.84-Y*2.13,"53742a")
			_tile(relief+along*2.-out*.06,along*2.,out*.64-Y*1.94,"405e22")
		x+=rng.randi_range(11,19)
	x=rng.randi_range(1,4)
	while x<length-2:
		var foot=origin+along*x
		if (rng.randf()<.17 or x==4) and x>2 and x<length-4:
			_branch(foot+out*.85,along,out)
			x+=5
		else:
			_tile(foot+Y*2.36-out*.08,along*2.,out*.67-Y*2.32,"334a20")
		x+=rng.randi_range(3,6)

func hedge(p,x,z,width,depth,height,across=false,flower="",soil=0.):
	if "--classic-hedges" in OS.get_cmdline_user_args() or minf(height,minf(depth,width))<8.*PX:
		super.hedge(p,x,z,width,depth,height,across,flower,soil)
		return
	base=p.frame.translated_local(Vector3(x,soil,z))
	if across:base=base.rotated_local(Y,-PI*.5)
	batch=clipped
	rng.seed=roundi(x/PX)*9176+roundi(z/PX)*193
	offset=Vector2(rng.randi_range(0,63),rng.randi_range(0,63))
	var w=roundi(width/PX)
	var h=roundi(height/PX)
	var d=roundi(depth/PX)
	p.shade(x,z,depth if across else width,width if across else depth,.56,.85)
	_mass(0,0,0,w-1,1.6,d-1,"364b23","1f3218")
	_mass(0,1.6,0,w,h-3.6,d,"57732e","253c1a")
	_mass(0,h-2,0,w,2,d,"97ae39","4a6926")
	var start=Vector3(-w*.5,0,-d*.5)
	for side in [-1,1]:
		_trim(Vector3(-w*.5,0,side*d*.5),X,Z*side,w,h)
		_trim(Vector3(side*w*.5,0,-d*.5),Z,X*side,d,h)
	for i in range(1,w-2,3):
		var patch=start+X*i+Y*(h-.04)+Z*rng.randi_range(3,d-5)
		_tile(patch,X*2.,Z*2.+Y*rng.randf_range(.28,.55),CROWN[rng.randi()%4],i%2==0)
	var n=rng.randi_range(5,11)
	while n<w-3:
		_tip(start+X*n+Y*h+Z*rng.randi_range(2,d-2))
		n+=rng.randi_range(18,30)
