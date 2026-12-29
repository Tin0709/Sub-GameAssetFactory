extends "../world/cp14/garden.gd"
## Yard trees. Coordinates are in garden texels (16 per block).
## All trunks share one draw. Each crown can still be hidden independently.
var canopy_batch:Batch
var wood:=Batch.new()
var canopy:ShaderMaterial
var fringe:ShaderMaterial

func _bark():
	# Four blocks of non-stretched grain. Most pixels form long strips;
	# the few stepped knots break the vertical run without speckling it.
	var im=Image.create(64,64,false,Image.FORMAT_RGB8)
	var r=RandomNumberGenerator.new()
	r.seed=721
	for x in 64:
		var shade=r.randi_range(174,231)
		var y=r.randi_range(0,12)
		var stop=y+64
		while y<stop:
			var n=r.randi_range(4,15)
			var t=clampi(shade+r.randi_range(-22,22),140,252)
			for j in mini(n,stop-y):
				im.set_pixel(x,(y+j)%64,Color8(t, t-6, t-12))
			y+=n
	for i in 27:
		var x=r.randi()%64
		var y=r.randi()%64
		for j in r.randi_range(5,17):
			var v=(y+j)%64
			im.set_pixel(x,v,Color8(135,124,119))
			if j<5:im.set_pixel((x+1)%64,v,Color8(240,235,226))
			if j==5:x=(x+1)%64
	var knot=["..12.",".132.",".1322","13212","13112",".132.",".12.."]
	for pos in [Vector2i(2,21),Vector2i(28,4),Vector2i(48,30),Vector2i(19,50)]:
		for j in knot.size():
			for k in knot[j].length():
				var index=int(knot[j][k])
				if index==0:continue
				var t=[0,117,239,173][index]
				im.set_pixel(pos.x+k,pos.y+j,Color8(t,t-12,t-18))
	im.generate_mipmaps()
	var mat=ShaderMaterial.new()
	mat.shader=preload("yard_bark.gdshader")
	mat.set_shader_parameter("grain",ImageTexture.create_from_image(im))
	return mat

static func focus(cache,feet,follow):
	var mask=Vector4(feet.x,feet.y,feet.z,1.) if follow else Vector4.ZERO
	if cache.get("last_window")==mask:return
	cache.last_window=mask
	for key in ["bark","canopy","crown_tips"]:
		if cache.has(key):cache[key].set_shader_parameter("yard_walker",mask)

func _foliage():
	# Stamp short overlapping sprays into a seamless four-block sheet.
	# A hole in the sheet reveals the branches, garden or leaves behind it.
	var im=Image.create(64,64,false,Image.FORMAT_RGBA8)
	var mres=Image.create(64,64,false,Image.FORMAT_RGBA8)
	mres.fill(Color8(0,205,0,0))
	var r=RandomNumberGenerator.new()
	r.seed=4917
	for j in 11:
		for i in 10:
			var leaf=LEAVES[[0,1,2,3,6][r.randi_range(0,4)]]
			var x=roundi(i*64./10.)+r.randi_range(-1,1)+(j%2)*3
			var y=roundi(j*64./11.)+r.randi_range(-1,1)
			var tone=r.randi_range(180,250)
			for row in leaf.size():
				for col in leaf[row].length():
					var value=int(leaf[row][col])
					if not value:continue
					var t=mini(255,tone+[0,-26,0,12][value])
					var u=(x+col)&63
					var v=(y+row)&63
					im.set_pixel(u,v,Color8(t,mini(255,t+4),t-9))
					mres.set_pixel(u,v,Color8(0,244-roundi(t*.34),0,t-103))
	im.fix_alpha_edges()
	im.generate_mipmaps()
	mres.generate_mipmaps()
	var mat=ShaderMaterial.new()
	mat.shader=preload("bowen_canopy.gdshader")
	mat.set_shader_parameter("leaf_print",ImageTexture.create_from_image(im))
	mat.set_shader_parameter("mres",ImageTexture.create_from_image(mres))
	return mat

func _attach(p,label,mesh):
	var node=MeshInstance3D.new()
	node.name=label
	node.mesh=mesh
	node.visibility_range_end=172.
	p.add_child(node)
	return node

func _bough(a,b,thick):
	# Stepped forks, with small overlaps so no two exposed end faces coincide.
	var count=ceili(a.distance_to(b)/thick*1.68)
	for i in count:
		var pt=a.lerp(b,float(i+1)/count)
		var w=thick*(1.-.32*i/count)
		_mass(pt.x,pt.y-w*.5,pt.z,w,w*1.08,w,"7f5939","62442e")
		var low=_color("593d29")
		_face(pt-Vector3.ONE*(w*.5),Z*w,X*w,low,low,true)

func _spray(at,span,rise,light):
	# Each tier is open underneath. Offset the upper shelf so the outline
	# breaks into blocks, and leave space between neighbouring branches.
	batch=canopy_batch
	offset=Vector2(rng.randi()%64,rng.randi()%64)
	# Sub-texel separation between aligned sheets at overlapping forks.
	at+=Vector3(.026,.029,.031)*(batch.points.size()/40.)
	var mid=roundi(rise*rng.randf_range(.42,.63))
	var step=roundi(span*.14)*(-1 if rng.randi()%2 else 1)
	var top=roundi(span*.71)
	var depth=roundi(span*rng.randf_range(.76,.99))
	var hue=rng.randi()%4
	_mass(at.x,at.y,at.z,span,mid,depth,MID[hue],"224523")
	_mass(at.x+step,at.y+mid,at.z,top,rise-mid,top,TIPS[hue] if light else MID[(hue+2)%4],"395e24")
	for edge in [X,Z,-X,-Z]:
		var along=Y.cross(edge)
		for layer in 3:
			var w=top if layer==2 else span
			var radius=(w if edge.x!=0 or layer==2 else depth)*.5
			var level=[1.,mid-.45,rise-.5][layer]
			var base_pt=at+Y*level+edge*(radius-1.54)+(X*step if layer==2 else Vector3.ZERO)
			var shades=[DEEP,MID,TIPS if light else MID][layer]
			var run=depth if layer!=2 and edge.x!=0 else w
			for i in range(2,run-1,7):
				var lift=rng.randf_range(-1.43,1.67)
				if layer==0:lift=absf(lift)*2.35
				if layer==1:lift*=1.84
				var pt=base_pt+along*(i-run*.5)+Y*lift
				_card(pt,edge,rng.randf_range(-.82,-.24)+.43*layer,rng.randi_range(0,3),shades[rng.randi()%4],.48)
	for i in maxi(2,top/5):
		var pt=at+Y*(rise-.6)+X*(step+rng.randf_range(-.38,.38)*top)+Z*rng.randf_range(-.38,.38)*top
		_card(pt,Z.rotated(Y,rng.randf()*TAU),rng.randf_range(.34,.84),2,TIPS[(hue+i)%4])

# In lot space. Grow each fork out toward daylight, retaining the trunk,
# open canopy, leaf texel scale and seed. Only forks facing the house need
# to turn. Allow for the 49 cm roof projection, trim and loose leaf cards.
var house_half:=Vector2.ZERO
func _clear_eaves(at:Vector3,span:int)->Vector3:
	if house_half==Vector2.ZERO:return at
	var centre=Vector2(base.origin.x,base.origin.z)/PX+Vector2(at.x,at.z)
	var margin=house_half/PX+Vector2.ONE*(span*.5+21.)
	var into=margin-centre.abs()
	if into.x<=0. or into.y<=0.:return at
	if into.x<into.y:at.x+=signf(centre.x)*ceilf(into.x)
	else:at.z+=signf(centre.y)*ceilf(into.y)
	return at

func tree(p,trees,x,z,h):
	if not canopy:
		if not surfaces.has("canopy"):surfaces.canopy=_foliage()
		if not surfaces.has("tips"):surfaces.tips=_cutouts()
		canopy=surfaces.canopy
		if not surfaces.has("crown_tips"):
			var mat=ShaderMaterial.new()
			mat.shader=preload("yard_fringe.gdshader")
			mat.set_shader_parameter("leaves",surfaces.tips.get_shader_parameter("leaves"))
			surfaces.crown_tips=mat
		fringe=surfaces.crown_tips
	base=p.frame.translated_local(Vector3(x,0,z))
	rng.seed=roundi(x/PX)*9176+roundi(z/PX)*193
	offset=Vector2(rng.randi()%64,rng.randi()%64)
	p.shade(x,z,.83,.83,1.39,.79)
	p.wall(x,1.71,z,.52,3.42,.52)
	var size=h/PX
	batch=wood
	_mass(0,0,0,14,6,14,"855636","533621")
	_mass(0,6,0,11,24,11,"ae7b4e","815736")
	_mass(0,30,0,9,19,9,"926642","956443")
	_mass(0,49,0,6,size*.73-49,6,"88603e","70462c")
	cards=Batch.new()
	canopy_batch=Batch.new()
	var turn=rng.randf_range(-.36,.36)
	for i in 7:
		var direction=X.rotated(Y,turn+TAU*i/7.)
		var at=(direction*size*.262+Y*(2.12/PX+size*(.126+.084*cos(i*2.94)))).round()
		var span=roundi(size*(.268+.041*sin(i*8.)))
		at=_clear_eaves(at,span)
		batch=wood
		_bough(Y*(35+i*.89),at+Y*4.,6.5)
		_spray(at,span,roundi(size*(.24+.033*cos(i*1.7))),false)
	for i in 5:
		var direction=X.rotated(Y,turn+TAU*i/5.+.52)
		var at=(direction*size*.172+Y*size*(.61+.062*sin(i*5.))).round()
		at=_clear_eaves(at,roundi(size*.253))
		batch=wood
		_bough(Y*size*.54,at+Y*4.,5.)
		_spray(at,roundi(size*.253),roundi(size*.233),true)
	var tip=_clear_eaves(Vector3(-.043*size,.723*size,.036*size).round(),roundi(size*.253))
	_spray(tip,roundi(size*.253),roundi(size*.231),true)
	var mesh=ArrayMesh.new()
	_surface(mesh,canopy_batch,canopy,.03)
	_surface(mesh,cards,fringe,.035)
	trees.append([Vector3(x,h*.65,z),h*.36,_attach(p,"Bowen_Crown_%d"%trees.size(),mesh),surfaces])

func finish(plan):
	var mesh=ArrayMesh.new()
	if not surfaces.has("bark"):surfaces.bark=_bark()
	_surface(mesh,wood,surfaces.bark,.03)
	_attach(plan,"Bowen_Bark",mesh)
