extends RefCounted
## Cut wheat only. Keep every surveyed stubble root on its existing tread.
## Both near meshes use four quads, just like the original CP16 clump.
const Kit = preload("../cp14/crops_kit.gd")
const PX := 1./16.

# The short stalks occupy the first six rows. The longer, bent ends on
# the same print also supply the straw lying across the ground up close.
const CUT = [
	"dm.dmd.d..dm.dd",
	"mg.mdg.md.gd.mm",
	"gg.hg..gh.g..hg",
	"h..gm..h..h...h",
	"...h...g..mg...",
	"..gh...h...h...",
	".g.m...h.g.hm..",
	".g.m...g.gg.h..",
	".m.g..hm.mg.g..",
	".h.g...m.dh.gg.",
	"..gh...g..m..h.",
	"..h....h..h..g.",
	"..g..........h.",
	"..h............",
	"..............."]
const PRESSED = [
	"dm.dd.mdd.dm.dm",
	"md.mm.gmm.mg..g",
	"hg..gm.hg.hg..h",
	".h..hh..h..g...",
	".....g.....h...",
	".....h.....g...",
	"..gm.gg.dh.g.g.",
	".mgd.mh.mggh.h.",
	".hmggmm.ghmh.gm",
	"..hmm.g.gmggdg.",
	".g.hh.ggmh..gm.",
	".h..h.mh.m.gmh.",
	"....g..h.g.hh..",
	"....h....h..g..",
	".........h..h.."]

static func version(args) -> int:
	if "cp16-stubble-2" in args: return 2
	if "cp16-stubble-0" in args: return 0
	return 1

static func print_straw(ink: Image, style: int) -> void:
	var tile := Vector2i(Kit.new().cell("straw").position)
	var rows := CUT if style == 1 else PRESSED
	var colors := {".":Color.TRANSPARENT,"d":Color("8b5b30"),"m":Color("c28a3e"),
		"g":Color("ebbd65"),"h":Color("ffe4a0")}
	if style == 2:
		colors.d = Color("977139")
		colors.m = Color("c49d54")
		colors.g = Color("e4bd70")
		colors.h = Color("f9df94")
	for y in rows.size():
		for x in rows[y].length():
			ink.set_pixel(tile.x+x,tile.y+y,colors[rows[y][x]])

static func mesh(mat: Material, style: int) -> ArrayMesh:
	var kit := Kit.new()
	kit.st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Coordinates in field pixels. Every upright patch extends into the
	# soil. The thin strays taper down to a fraction of a pixel above it.
	if style == 1:
		# Short cut ends of unequal heights. Separate their feet instead
		# of crossing four copies of the same stamp through one point.
		_face(kit,Rect2(0,0,8,6),Vector3(-5,-.6,.4),Vector3(3,-.6,1.2),
			Vector3(4,4.5,2.5),Vector3(-4,5.5,2.2))
		_face(kit,Rect2(8,0,7,6),Vector3(2,-.5,-4),Vector3(4,-.5,2),
			Vector3(5,4.1,2),Vector3(3,4.5,-5),Color("f9eed2"))
		_face(kit,Rect2(2,0,6,5),Vector3(-4,-.5,-2),Vector3(1,-.5,-2),
			Vector3(.2,2.6,-5),Vector3(-5,3.3,-4),Color("e6cc96"))
		_face(kit,Rect2(6,6,9,8),Vector3(-2,.4,4),Vector3(-3,.28,-4),
			Vector3(5,.12,-4),Vector3(6,.08,3),Color("eedcaa"))
	else:
		# Straw dragged in the direction of travel. The butt and tip
		# overlap at the crown of the fold. One upright clump remains.
		_face(kit,Rect2(0,6,8,9),Vector3(-7,.13,3),Vector3(-6,.11,-4),
			Vector3(2,1.03,-3),Vector3(2,.77,4),Color("f7e3b4"))
		_face(kit,Rect2(7,6,8,9),Vector3(-1,.65,3),Vector3(-2,.86,-5),
			Vector3(7,.14,-4),Vector3(6,.09,2))
		_face(kit,Rect2(1,6,6,7),Vector3(-5,.21,5),Vector3(1,.13,6),
			Vector3(3,.87,-1),Vector3(-2,1.34,-2),Color("efcd8b"))
		_face(kit,Rect2(3,0,10,5),Vector3(-5,-.6,-1),Vector3(4,-.6,1),
			Vector3(5,2.4,-1),Vector3(-4,3.5,-3))
	kit.st.index()
	var result: ArrayMesh = kit.st.commit()
	result.surface_set_material(0,mat)
	return result

static func _face(kit: Kit, rect: Rect2, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint := Color.WHITE) -> void:
	rect.position += kit.cell("straw").position
	kit.face(a*PX,b*PX,c*PX,d*PX,rect,1,tint)

# Check only metres the footprint can reach. A diagonal neighbour can
# stay clear as long as the straw stops short on at least one axis.
static func _support(land, root: Vector2, reach: Vector2) -> float:
	var cell: int = land.index(root.x,root.y)
	var rows: PackedByteArray = land.plot_index
	var top: PackedFloat32Array = land.top
	var stride: int = land.span.x
	var offset := root-root.floor()-Vector2(.5,.5)
	var fit := 1.
	for dz: int in range(-1,2):
		var tz := 0. if dz==0 else (.5-dz*offset.y)/reach.y
		if tz >= fit: continue
		for dx: int in range(-1,2):
			if dx==0 and dz==0: continue
			var tx := 0. if dx==0 else (.5-dx*offset.x)/reach.x
			if tx >= fit: continue
			var other := cell+dz*stride+dx
			if other<0 or other>=rows.size() or rows[cell]!=rows[other] or top[cell]!=top[other]:
				fit = maxf(tx,tz)
	# Exact metre boundaries can produce zero. Keep the transform
	# invertible while collapsing such a stem to a sub-pixel trace.
	return maxf(.000001,.98*fit) if fit<1. else 1.

static func grow(source: PackedFloat32Array, land, vigour: FastNoiseLite, style: int) -> PackedFloat32Array:
	var data := source.duplicate()
	var extent := Vector2(6.,5.)*PX if style == 1 else Vector2(7.,6.)*PX
	for i in range(0,data.size(),16):
		var root := Vector2(data[i+3],data[i+11])
		# CP14's dry pigment covers a metre, sometimes shared by a pair.
		# Pick broken stems at the individual root and larger drifts in
		# world space so they continue through the 32 m streaming seams.
		var bits := hash(Vector2i((root*16.).round()))
		var seed := float(bits&255)/255.
		var tuft := float((bits>>8)&255)/255.
		var field := vigour.get_noise_2dv(root*.87+Vector2(-11.,39.))
		var fleck := vigour.get_noise_2dv(root*2.17)
		var gather := smoothstep(-.32,.34,field+.51*fleck+.29*(seed-.5))
		var short := seed<.045+.22*(1.-gather)
		var along := Vector2(data[i],data[i+8])
		var across := Vector2(data[i+2],data[i+10])
		if bits&65536:
			along = -along
			across = -across
		var rise: float
		if style == 1:
			if bits&131072:
				var axis := along
				along = across
				across = -axis
			along *= .83+.26*gather+.14*seed
			across *= .72+.34*gather+.18*tuft
			rise = .54+.39*gather+.17*tuft
		else:
			# Preserve the original cut direction for the dragged straw.
			along *= .69+.50*gather+.19*tuft
			across *= .51+.53*gather+.22*seed
			rise = .56+.44*gather+.24*tuft
		if short:
			along *= .61
			across *= .55
			rise *= .56
		var reach := along.abs()*extent.x+across.abs()*extent.y
		var fit := _support(land,root,reach)
		data[i] = along.x*fit
		data[i+8] = along.y*fit
		data[i+2] = across.x*fit
		data[i+10] = across.y*fit
		data[i+5] *= rise*sqrt(fit)
		data[i+13] = minf(.52,data[i+13]+.17*(1.-gather)+.087*tuft)
	return data
