extends RefCounted
## Art switch for cultivated ground. Keep CP14's surveyed roots, wind,
## seasonal response, bale collisions and near / overview handoff intact.
const Kit = preload("../cp14/crops_kit.gd")
const Soy = preload("soy_rows.gd")
const Stubble = preload("stubble.gd")
const Berry = preload("berry_rows.gd")
const FLOWERS = {"berry":Vector2(1.10,1.14), "red":Vector2(.81,.55), "violet":Vector2(.83,.69)}
var _field
var _soil: Array[ShaderMaterial] = []
var _original := {}
var _plants := {}
var _patches := []
var _tall_rows := []
var _vigour := FastNoiseLite.new()
var _old_heads := false
var _blooms := 0
var _sun_sheet: Texture2D
var _petal_sheet: ImageTexture
var _old_hay := false
var _crop_feet := false
var _stubble_version := 0
var _berry_version := 0
var _clover_version := 0
var _soy_version := 0
var _windrow_version := 2 if OS.get_cmdline_user_args().has("cp16-windrow2") else 3
var _enabled := false
var _maize: ShaderMaterial
var _maize_sheet: Texture2D
var _high_sheet: ImageTexture
var _rosette := 3
var _maize_view := 3
var _drills: ImageTexture

func bind(w) -> void:
	clear()
	if not w.valley.compact_world or not w.street.plan or not w.street.plan.crops: return
	_field = w.street.plan.crops
	_maize = w.valley.flora.corn_mat
	for style in 5:
		if "cp16-corn-view-%d"%style in w.args: _maize_view = style
	for style in 4:
		if "cp16-rosette-%d"%style in w.args: _rosette = style
	if _maize and _rosette==3:
		_maize_sheet = _maize.get_shader_parameter(&"corn_sheet")
		if _maize_sheet: _high_sheet = _print_spray(_maize_sheet)
		else: _rosette=1
	_old_heads = "--cp16-crop50" in w.args
	_blooms = 0 if "cp16-blooms-0" in w.args else 1 if "cp16-blooms-1" in w.args else 2
	if _old_heads: _blooms = 0
	_berry_version = 2 if "cp16-berry-2" in w.args else 1 if "cp16-berry-1" in w.args else 0 if "cp16-berry-0" in w.args else 3
	_stubble_version = Stubble.version(w.args)
	if _blooms == 2 or _berry_version or _stubble_version:
		var sun: ShaderMaterial = _field.meshes.sun.surface_get_material(0)
		_sun_sheet = sun.get_shader_parameter(&"corn_sheet")
		if _sun_sheet: _petal_sheet = _field_print(_sun_sheet)
		else:
			_berry_version = 0
			_stubble_version = 0
	_old_hay = "--cp16-hay51" in w.args
	_crop_feet = "--cp16-old-berry" not in w.args
	# The pink field on the road is clover (P02), distinct from the dye flowers.
	_clover_version = 3
	for version in [0,1,2,3]:
		if "cp16-violet-%d"%version in w.args: _clover_version = version
	_soy_version = 0 if "cp16-soy-0" in w.args else 1 if "cp16-soy-1" in w.args else 2
	_vigour.seed = 8729
	_vigour.frequency = .113
	_vigour.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_vigour.fractal_octaves = 2
	_soil.append(w.valley.mat)
	if w.valley.park: _soil.append(w.valley.park)

# The study owns a copy of the 64px crop sheet. The empty patch between
# the tassel and leaf strips holds a top view of two maize leaf fans.
func _print_spray(sheet: Texture2D) -> ImageTexture:
	var atlas:=sheet.get_image()
	atlas.clear_mipmaps()
	var print_rows:=[
		"....dh.......",
		"....dmh......",
		"....dmh...mh.",
		".dd..mmh.mhh.",
		".dmm.dmhmhh..",
		"..dmhhmmh....",
		"..ddmhmm...dh",
		"....hmhddmmhh",
		"dmhhhhyhmhhd.",
		"dhmmhhhdm....",
		"...dmmmhmmh..",
		"..dmmhdh.mhh.",
		".mmhh.dmh..mh",
		".mh...dmhh...",
		"......ddmh...",
		".......dmh...",
		"........dh..."]
	var palette:={"d":Color("4c6a32"),"m":Color("79963c"),"h":Color("96b458"),"y":Color("cab55f")}
	for y in print_rows.size():
		for x in 13:
			var code:String=print_rows[y][x]
			if palette.has(code):atlas.set_pixel(49+x,14+y,palette[code])
	atlas.fix_alpha_edges()
	atlas.generate_mipmaps()
	return ImageTexture.create_from_image(atlas)

# Both crops share the same CP14 field material. Upload just one copy.
func _field_print(sheet: Texture2D) -> ImageTexture:
	var ink := sheet.get_image()
	ink.clear_mipmaps()
	if _blooms == 2: _print_petals(ink)
	if _berry_version: Berry.print_cane(ink,_berry_version)
	if _stubble_version: Stubble.print_straw(ink,_stubble_version)
	ink.fix_alpha_edges()
	ink.generate_mipmaps()
	return ImageTexture.create_from_image(ink)

# A few split rays and a smaller, flecked seed centre replace the round ring.
func _print_petals(ink: Image) -> void:
	var cell := Kit.new().cell("head")
	var origin := Vector2i(cell.position)
	var rays := [
		"......a.aa.....",
		"...aa.aaag..a..",
		"..aggaaggaaga..",
		"...gggoooggg.ga",
		".aaggocccoggga.",
		"..agocdddcogga.",
		"aggocddcdccogg.",
		".ggocdcdddcoagh",
		".agoccdddccogh.",
		"hgghoccdccoggh.",
		".hgggooooogghh.",
		"...hgggggggh.h.",
		"..hghgghggggh..",
		"....hgh.hg.hh..",
		".....h..h......"]
	var pigment := {".":Color.TRANSPARENT,"d":Color("57341b"),"c":Color("925523"),
		"o":Color("d9821f"),"a":Color("e9a02e"),"g":Color("ffcd40"),"h":Color("ffe87a")}
	for y in rays.size():
		for x in rays[y].length():
			ink.set_pixel(origin.x+x,origin.y+y,pigment[rays[y][x]])

func clear() -> void:
	apply(false)
	_enabled = false
	_maize_sheet=null
	_high_sheet=null
	_maize = null
	_sun_sheet = null
	_petal_sheet = null
	_field = null
	_drills = null
	_soil.clear()
	_original.clear()
	_plants.clear()
	_patches.clear()
	_tall_rows.clear()

func apply(on: bool) -> void:
	if _enabled == on or not is_instance_valid(_field): return
	_enabled = on
	if _high_sheet: _maize.set_shader_parameter(&"corn_sheet", _high_sheet if on else _maize_sheet)
	if _maize: _maize.set_shader_parameter(&"cp16_corn_view", _maize_view if on else 0)
	if _maize: _maize.set_shader_parameter(&"cp16_rosette", _rosette if on else 0)
	if _petal_sheet:
		var sun: ShaderMaterial = _field.meshes.sun.surface_get_material(0)
		sun.set_shader_parameter(&"corn_sheet", _petal_sheet if on else _sun_sheet)
	if on and _patches.is_empty(): _prepare()
	for mat in _soil:
		mat.set_shader_parameter(&"cp16_drills", _drills if on else null)
		mat.set_shader_parameter(&"cp16_cropland", on)
	for key in _plants:
		_field.meshes[key] = _plants[key] if on else _original[key]
	for patch in _patches:
		var plot: Dictionary = patch[0]
		var data: PackedFloat32Array = patch[2] if on else patch[1]
		# Only non-maize plots use one buffer for both dates. The crop
		# shader supplies their seasonal lodging from the original pigment.
		plot.drill = data
		plot.lodged = data
		if plot.near:
			var mm: MultiMesh = plot.near.multimesh
			mm.mesh = _field.meshes[plot.key]
			if not data.is_empty(): mm.buffer = data
	for row in _tall_rows:
		var plot: Dictionary = row[0]
		plot.drill = row[3] if on else row[1]
		plot.lodged = row[4] if on else row[2]
		if plot.near:
			var data: PackedFloat32Array = plot.lodged if _field.active_date else plot.drill
			var mm: MultiMesh = plot.near.multimesh
			if not data.is_empty() and mm.instance_count*16 == data.size(): mm.buffer = data

func _prepare() -> void:
	for key in FLOWERS:
		_original[key] = _field.meshes[key]
		var mat: Material = _original[key].surface_get_material(0)
		if key=="berry" and _berry_version:
			_plants[key] = Berry.mesh(mat,_berry_version)
		else:
			_plants[key] = _cane(key,mat,FLOWERS[key])
	var guides := PackedVector4Array()
	var sun_guides := _row_guides("sun") if _blooms == 2 else PackedVector4Array()
	if _clover_version:
		_original.clover = _field.meshes.clover
		var leaf: Material = _original.clover.surface_get_material(0)
		if _clover_version == 1:
			guides = _row_guides("clover")
			_plants.clover = _cane("clover", leaf, Vector2(1.15,.57))
		elif _clover_version == 2:
			_plants.clover = _clover_fan(leaf)
		else:
			_plants.clover = _clover_blossoms(leaf)
	if _soy_version:
		_original.soy = _field.meshes.soy
		_plants.soy = Soy.mesh(_original.soy.surface_get_material(0),_soy_version)
	_original.straw = _field.meshes.straw
	_plants.straw = Stubble.mesh(_original.straw.surface_get_material(0),_stubble_version) if _stubble_version else _stubble(_original.straw.surface_get_material(0))
	var feet := {}
	if not _old_hay:
		_original.hay = _field.meshes.hay
		var mat: ShaderMaterial = _original.hay.surface_get_material(0)
		_plants.hay = _windrow_mesh(mat) if _windrow_version==3 else _raked_hay(mat)
		# Only accepted CP14 bales get a flattened skirt. A failed bale
		# placement on a slope is just a break in the row.
		for rolls in _field.terrain.flora.harvest.rolls.values():
			for roll: Transform3D in rolls:
				var at := Vector2(roll.origin.x,roll.origin.z)
				for dz in range(-2,3):
					for dx in range(-2,3):
						feet[Vector2i(at.floor())+Vector2i(dx,dz)] = at
	for plot in _field.plots:
		if _clover_version and plot.key=="clover":
			_patches.append([plot,plot.drill,_clover_growth(plot.drill,guides)])
		elif _soy_version and plot.key=="soy":
			_patches.append([plot,plot.drill,Soy.grow(plot.drill,_field.terrain,_vigour,_soy_version)])
		elif _berry_version and plot.key=="berry":
			_patches.append([plot,plot.drill,Berry.grow(plot.drill,_field.terrain,_vigour,_berry_version,_crop_feet)])
		elif not _old_hay and plot.key=="hay":
			_patches.append([plot,plot.drill,_rake(plot.drill,feet)])
		elif _stubble_version and plot.key=="straw":
			_patches.append([plot,plot.drill,Stubble.grow(plot.drill,_field.terrain,_vigour,_stubble_version)])
		elif plot.key in FLOWERS or plot.key in ["hay", "straw", "fallow"]:
			_patches.append([plot, plot.drill, _growth(plot.drill,plot.key)])
		elif not _old_heads and plot.key in ["sun","corn"]:
			var drill := _ripening(plot.drill,plot.key=="sun",sun_guides)
			var lodged := _ripening(plot.lodged,false) if plot.key=="corn" else drill
			_tall_rows.append([plot,plot.drill,plot.lodged,drill,lodged])
	_drills = ImageTexture.create_from_image(_drill_ink())

# Keep the original maize ears and missing stalks. A low-frequency field
# is shared across pages. Individual variation follows each planted root.
func _ripening(source: PackedFloat32Array, sunflower: bool, sun_guides := PackedVector4Array()) -> PackedFloat32Array:
	var data := source.duplicate()
	for i in range(0,data.size(),16):
		var x := data[i+3]
		var z := data[i+11]
		var bits := hash(Vector2i(roundi(x*8.),roundi(z*8.)))
		var age := float(bits&255)/255.
		var tip := float((bits>>8)&255)/255.
		var lean := float((bits>>16)&255)/255.
		var growth := smoothstep(-.34,.35,_vigour.get_noise_2d(x,z))
		if sunflower:
			# Smaller, later heads interrupt long runs of open discs.
			# Rotate about the planted axis. The top of the stalk and
			# the centre of the bloom remain a single shared point.
			var bud := age < .036+.19*(1.-growth)*(1.-growth)
			if _blooms:
				# .3125 .. .4375 is local to these near sunflower buffers.
				# CP14 uses 0 / 1 and the berry/soy boot window uses .25.
				var opened := .30+.41*age+.18*tip+.11*growth
				if _blooms == 2:
					opened = _flower_flush(Vector2(x,z),sun_guides,growth,tip)
				if bud: opened *= .28
				data[i+15] = .3125+.125*opened
			var wide := .57+.15*tip if bud else .75+.13*growth+.095*tip
			var deep := .66+.13*lean if bud else .76+.18*lean
			var turn := .38*(growth-.5)+.26*(lean-.5)
			var side := Vector2(data[i],data[i+8]).rotated(turn)*wide
			var front := Vector2(data[i+2],data[i+10]).rotated(turn)*deep
			data[i] = side.x
			data[i+8] = side.y
			data[i+2] = front.x
			data[i+10] = front.y
			data[i+5] *= .65+.13*lean if bud else .80+.18*growth+.039*age
			data[i+13] = minf(.51,data[i+13]+.24*(1.-growth)+.097*tip)
			# The flower sits at 1.60 m with its lowest petal at 1.36 m.
			# Let it lodge fully unless that petal can strike a raised
			# survey cell. The existing seasonal shader controls the bend.
			var stage := data[i+14]
			var lodged := smoothstep(.34,.94,stage)*(.51+.49*data[i+12])
			var bottom := 1.36*data[i+5]*(1.04-.14*stage-.68*lodged)
			if bottom < .54 and _beside_rise(x,data[i+7],z):
				data[i+14] = minf(stage,.52)
		else:
			# The abandoned maize has a different root count and leans
			# in patches. Scale all three components of each local axis
			# so that changing seasons retains each plant's original tilt.
			var tall := .82+.17*growth+.025*(age-.5)
			var canopy := .84+.12*growth+.04*tip
			for row in 3:
				var p := i+4*row
				data[p] *= canopy
				data[p+1] *= tall
				data[p+2] *= canopy
			if _maize_view>=3:
				# Undo just the individual whorl rotation from CornRows.arrange.
				# The root axis was fitted to the local segment of the drill.
				# Its projection into XZ is independent of instance scale.
				var seedling:int=hash(Vector2i(floori(x),floori(z))) & 0xffffffff
				var phase:=PI*.25*(seedling&7)+.017*float(((seedling>>20)&15)-8)
				var phi:=atan2(data[i+8],data[i])+phase
				var across:=Vector2(-sin(phi),cos(phi))
				if across.y<0.:across=-across
				# In the near CP16 buffer only, alpha < .5 means stalk.
				# Store the signed X of the cross-drill axis for the breeze.
				data[i+15]=.2375+.2375*across.x
				var rain:=_vigour.get_noise_2d(x*1.37+24.,z*1.37-33.)
				var late:=1.-smoothstep(-.28,.03,rain+.16*(growth-.5)+.21*(age-.5))
				var width:=lerpf(.94,.78,late)
				var depth:=lerpf(.74,.41,late)
				var rise:=lerpf(.989,.68,late)
				if _maize_view==4:
					width=lerpf(.97,.63,late)
					depth=lerpf(.87,.38,late)
					rise=lerpf(1.,.56,late)
				for c in [0,2]:
					var wing:=Vector2(data[i+c],data[i+8+c])
					wing=wing*width+across*((depth-width)*wing.dot(across))
					data[i+c]=wing.x
					data[i+8+c]=wing.y
				data[i+1]*=rise
				data[i+5]*=rise
				data[i+9]*=rise
				# Slightly cooler starts distinguish contiguous stands;
				# a young stalk doesn't carry a fully ripe ear.
				data[i+14]*=1.-.21*late
				data[i+13]*=1.-.39*late
			var stress := .19*(1.-growth)-.073*growth+.068*(age-.5)
			data[i+13] = clampf(data[i+13]+stress,.015,1.)
	return data

# Both lanes of the drill share a flowering wave, even across 32 m pages.
# CP14 sows the pair at +/-.435 m plus jitter, well within the same guide.
func _flower_flush(root: Vector2, guides: PackedVector4Array, growth: float, tip: float) -> float:
	var center := root
	var best := .75*.75
	for line in guides:
		if root.x<minf(line.x,line.z)-.75 or root.x>maxf(line.x,line.z)+.75: continue
		var foot := Geometry2D.get_closest_point_to_segment(root,Vector2(line.x,line.y),Vector2(line.z,line.w))
		var d := root.distance_squared_to(foot)
		if d < best:
			center = foot
			best = d
	var wave := _vigour.get_noise_2dv(center*1.28+Vector2(37.,-14.))
	return smoothstep(-.29,.33,wave+.29*(growth-.45)+.56*(tip-.36))

func _beside_rise(x: float, y: float, z: float) -> bool:
	for dz in range(-1,2):
		for dx in range(-1,2):
			if _field.terrain.ground(x+dx,z+dz)>y+.25:return true
	return false

# A single byte per surveyed metre, filtered across the four nearest
# soil samples. The mask follows real plant roots even across stream cells.
func _drill_ink() -> Image:
	var size: Vector2i = _field.terrain.span
	var start: Vector2i = _field.terrain.offset
	var ink := PackedByteArray()
	ink.resize(size.x*size.y)
	for patch in _patches:
		var clover: bool = patch[0].key=="clover"
		if clover and _clover_version!=3: continue
		var rows: PackedFloat32Array = patch[2]
		for i in range(0,rows.size(),16):
			var x := rows[i+3]-start.x-.5
			var z := rows[i+11]-start.y-.5
			var col := floori(x)
			var row := floori(z)
			if col<0 or row<0 or col+1>=size.x or row+1>=size.y: continue
			x -= col
			z -= row
			var strength := minf(255.,95.+154.*rows[i+5])
			# A light soil contact under full clumps. Keep the open turf
			# between starts clear of the heavier cane and berry mulch.
			if clover: strength = 28.+127.*rows[i+5]
			var a := 1.-x*x
			var b := 1.-(1.-x)*(1.-x)
			var at := row*size.x+col
			ink[at] = maxi(ink[at],roundi(strength*(a-z*z)))
			ink[at+1] = maxi(ink[at+1],roundi(strength*(b-z*z)))
			at += size.x
			z = 1.-z
			ink[at] = maxi(ink[at],roundi(strength*(a-z*z)))
			ink[at+1] = maxi(ink[at+1],roundi(strength*(b-z*z)))
	return Image.create_from_data(size.x,size.y,false,Image.FORMAT_R8,ink)

# Keep the berry clusters / flower heads on stems. The old third horizontal
# stamp repeated across every pair of rows, obscuring both stalk and soil.
func _cane(key: String, mat: Material, size: Vector2) -> ArrayMesh:
	var kit := Kit.new()
	kit.st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rect := kit.cell(key)
	var base := Vector3.DOWN*.042
	var along := Vector3.RIGHT*size.x*.51
	var cross_row := Vector3.BACK*size.x*.414
	var tall := Vector3(.045,size.y,-.076)
	var short := Vector3(-.088,size.y*.81,.053)
	kit.face(base-along,base+along,tall+along,tall-along,rect,2)
	kit.face(base-cross_row,base+cross_row,short+cross_row,short-cross_row,rect,2,Color("eff6db"))
	kit.rosette(base,size.x*.345,size.y*.36,Color("c1d188"))
	kit.st.index()
	var mesh: ArrayMesh = kit.st.commit()
	mesh.surface_set_material(0,mat)
	return mesh

# Clover and sunflower yaw are independent of the surveyed row direction.
func _row_guides(crop: String) -> PackedVector4Array:
	var land = _field.terrain
	var lines := PackedVector4Array()
	for i in land.layout.fieldsOrder.size():
		var id: String = land.layout.fieldsOrder[i]
		if land.layout.plots[id].crop!=crop: continue
		for row in land.layout.rowGuides[i]:
			var pts: Array = row.coordinates
			for j in range(1,pts.size()):
				var a := Vector2(pts[j-1][0],pts[j-1][1])+Vector2(land.offset)
				var b := Vector2(pts[j][0],pts[j][1])+Vector2(land.offset)
				lines.append(Vector4(a.x,a.y,b.x,b.y))
	return lines

func _clover_growth(source: PackedFloat32Array, guides: PackedVector4Array) -> PackedFloat32Array:
	var data := source.duplicate()
	for i in range(0,data.size(),16):
		var root := Vector2(data[i+3],data[i+11])
		var seed := data[i+12]
		var growth := smoothstep(-.34,.35,_vigour.get_noise_2dv(root))
		var spread: float
		var height: float
		if _clover_version == 1:
			# A full middle lane with short, fine growth in the wheelways.
			var dist := 1.48
			for line in guides:
				if root.x<minf(line.x,line.z)-dist or root.x>maxf(line.x,line.z)+dist: continue
				var foot := Geometry2D.get_closest_point_to_segment(root,Vector2(line.x,line.y),Vector2(line.z,line.w))
				dist = minf(dist,root.distance_to(foot))
			var ridge := 1.-smoothstep(.26,1.48,dist)
			spread = .48+.43*ridge+.13*growth+.065*seed
			height = .31+.44*ridge+.20*growth+.10*seed
		else:
			# The same roots carry broad drifts of open flowers interspersed
			# with low starts. The noise remains continuous across stream cells.
			var patch := _vigour.get_noise_2dv(root*2.43+Vector2(19.,-31.))
			var bloom := smoothstep(.17,.84,growth+.42*patch+.28*(seed-.5))
			spread = .54+.53*bloom+.09*seed
			height = .27+.64*bloom+.14*seed
			if _clover_version == 3:
				# The crop shader opens the whole flower stalk at .827.
				# Follow the same drifts as the leaves, leaving short starts
				# green. Retain the seasonal bend on both sides of the cut.
				var stage := data[i+14]
				data[i+14] = maxf(stage,.835) if bloom>.44 else minf(stage,.815)
		# Preserve the surveyed heading, root and dye.
		# Replace the old sinusoidal spread rather than multiplying its peaks.
		var scale := spread/Vector2(data[i],data[i+8]).length()
		data[i] *= scale
		data[i+8] *= scale
		data[i+2] *= scale
		data[i+10] *= scale
		data[i+5] = height
	return data

# A single taller flowering stem and a shorter side shoot share the same
# collar as three unequal leaflets. All UVs stay on the CP14 field sheet.
func _clover_fan(mat: Material) -> ArrayMesh:
	var kit := Kit.new()
	kit.st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := Vector3.DOWN*.032
	var rect := kit.cell("clover")
	var arm := Vector3(.45,0.,.10)
	var tip := Vector3(.075,.56,-.07)
	kit.face(base-arm,base+arm,tip+arm,tip-arm,rect,2)
	rect.size.y = 10.
	arm = Vector3(-.09,0.,.38)
	tip = Vector3(-.14,.32,.055)
	kit.face(base-arm,base+arm,tip+arm,tip-arm,rect,2,Color("e9f0d1"))
	for end: Vector3 in [Vector3(.57,.14,.18),Vector3(-.47,.205,.41),Vector3(-.06,.17,-.68)]:
		var side := end.cross(Vector3.UP)*.39
		kit.face(base-side,base+side,end+side,end-side,kit.cell("vine"),1,Color("c9dba3"))
	kit.st.index()
	var mesh: ArrayMesh = kit.st.commit()
	mesh.surface_set_material(0,mat)
	return mesh

# Fold three broad leaves up from a shaded collar. Each ridge shares
# its positions and atlas seam with both slopes of the same leaflet.
func _clover_blossoms(mat: Material) -> ArrayMesh:
	var kit := Kit.new()
	kit.st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := Vector3.DOWN*.058
	var leaf := kit.cell("vine")
	for tip: Vector3 in [Vector3(.58,.32,.19),Vector3(-.44,.46,.38),Vector3(-.1,.37,-.63)]:
		var wing := tip.cross(Vector3.UP)*.45
		for side: float in [-1.,1.]:
			var outer := wing*side
			var tint := Color("b9cf92") if side<0. else Color("e3efba")
			var corners := [base,base+outer*.61,tip+outer-Vector3.UP*.145,tip]
			for j in [0,1,2,2,3,0]:
				var u := 7.5 if j==0 or j==3 else 7.5+7.38*side
				var v := .12 if j<2 else 14.88
				kit.st.set_uv((leaf.position+Vector2(u,v))/64.)
				kit.st.set_uv2(Vector2(1.,0.))
				kit.st.set_color((Color("6a834d") if j<2 else tint).srgb_to_linear())
				kit.st.set_normal(Vector3.UP)
				kit.st.add_vertex(corners[j])
	# Only mature clumps carry the two flowering stems. The shared crop
	# shader bends their stems and heads together in wind and in year two.
	kit.ear_band = true
	_clover_stalk(kit,Vector3(.13,.79,-.088),.122,Color("ffb69f"))
	_clover_stalk(kit,Vector3(-.19,.60,.12),.097,Color("f6eeff"))
	kit.st.index()
	var mesh: ArrayMesh = kit.st.commit()
	mesh.surface_set_material(0,mat)
	return mesh

func _clover_stalk(kit: Kit, tip: Vector3, radius: float, tint: Color) -> void:
	# The middle three columns of the field flower carry a continuous
	# stem and one 3x4 bloom. Its top face meets the two sides at row 13.
	var base := Vector3.DOWN*.13
	var cell := kit.cell("violet").position+Vector2(6.,0.)
	var rect := Rect2(cell,Vector2(3.,15.))
	for arm in [Vector3.RIGHT*radius,Vector3.BACK*radius]:
		kit.face(base-arm,base+arm,tip+arm,tip-arm,rect,2,tint)
	var cap := base.lerp(tip,13./15.)
	var a := Vector3.RIGHT*radius
	var b := Vector3.BACK*radius
	kit.face(cap-a-b,cap+a-b,cap+a+b,cap-a+b,Rect2(cell+Vector2(1.,12.),Vector2(2.,2.)),2,tint)

# Leaning sheaves radiate from a single collar. The two half-cells show
# individual broken tips, never two parallel rows of rectangular cut ends.
func _stubble(mat: Material) -> ArrayMesh:
	var kit := Kit.new()
	kit.st.begin(Mesh.PRIMITIVE_TRIANGLES)
	kit.face(Vector3(-.18,-.034,.14),Vector3(.18,-.034,-.14),
		Vector3(.34,.30,.02),Vector3(-.12,.31,.26),kit.cell("straw"),2)
	kit.face(Vector3(.22,-.036,.15),Vector3(-.10,-.036,-.16),
		Vector3(-.26,.23,-.22),Vector3(.03,.23,.13),Rect2(6,0,8,15),2,Color("ead7ad"))
	kit.face(Vector3(-.20,-.029,-.08),Vector3(.01,-.029,.13),
		Vector3(-.18,.19,.24),Vector3(-.39,.135,.04),Rect2(0,0,8,13),1)
	kit.face(Vector3(-.04,-.024,-.10),Vector3(.23,-.024,-.02),
		Vector3(.11,.12,-.35),Vector3(-.20,.105,-.41),Rect2(1,0,10,12),1,Color("dabe92"))
	kit.st.index()
	var mesh: ArrayMesh = kit.st.commit()
	mesh.surface_set_material(0,mat)
	return mesh

# The third study keeps a narrow ribbon of compressed hay underneath
# dry, splayed stems. The four printed fans read existing, bloom-free
# patches of woodland_floor.gd. UV.y=0 keeps their cut ends out of the wind.
func _windrow_mesh(mat: ShaderMaterial) -> ArrayMesh:
	var bed := PackedVector3Array([
		Vector3(-.475,-.008,-.175),Vector3(-.611,-.005,-.105),Vector3(-.57,-.006,.035),Vector3(-.47,-.01,.15),
		Vector3(-.27,-.01,-.266),Vector3(-.36,.128,-.103),Vector3(-.32,.094,.035),Vector3(-.37,-.009,.167),
		Vector3(.29,-.009,-.205),Vector3(.335,.097,-.058),Vector3(.233,.157,.133),Vector3(.31,-.01,.274),
		Vector3(.49,-.009,-.10),Vector3(.63,-.005,-.031),Vector3(.577,-.007,.156),Vector3(.475,-.012,.25)
	])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var indices := PackedInt32Array()
	var ochre := Color("b58d48").srgb_to_linear()
	var sun := Color("edc46c").srgb_to_linear()
	for i in bed.size():
		var p := bed[i]
		st.set_normal(Vector3(.075*p.x,1.,.69*p.z).normalized())
		st.set_uv2(Vector2.ZERO)
		st.set_uv(Vector2(.3125,0.))
		st.set_color(ochre.lerp(sun,smoothstep(-.065,.165,p.y)))
		st.add_vertex(p)
	for row in 3:
		for rib in 3:
			var a := row*4+rib
			indices.append_array(PackedInt32Array([a,a+4,a+1,a+1,a+4,a+5]))
	# Base corners first, tips second. The deep cutouts at the skirt
	# also leave crumbs of straw where a terrace stops the central fold.
	if mat.get_shader_parameter(&"meadow") != null:
		_straw_print(st,indices,Vector3(.30,.053,-.05),Vector3(-.40,.072,-.07),
			Vector3(.412,.009,-.481),Vector3(-.53,.006,-.515),Vector2(36,72))
		_straw_print(st,indices,Vector3(-.28,.048,.015),Vector3(.345,.083,.092),
			Vector3(-.44,.004,.502),Vector3(.57,.008,.417),Vector2(68,136))
		_straw_print(st,indices,Vector3(-.26,.062,-.185),Vector3(-.225,.087,.114),
			Vector3(-.742,.009,-.187),Vector3(-.69,.005,.314),Vector2(4,136))
		_straw_print(st,indices,Vector3(.18,.078,.205),Vector3(.24,.045,-.164),
			Vector3(.735,.007,.228),Vector3(.686,.011,-.295),Vector2(36,136))
	var lod := indices.slice(0,mini(66,indices.size()))
	# Short rectangular cut ends catch the sky between and beyond
	# the folds. Each strip is embedded in the bed at its thicker end.
	var pale := Color("f7d889").srgb_to_linear()
	var ripe := Color("e6b354").srgb_to_linear()
	_straw_slip(st,indices,Vector3(-.304,.102,-.089),Vector3(-.66,.002,-.274),.069,ripe)
	_straw_slip(st,indices,Vector3(.04,.113,-.032),Vector3(.41,.006,-.359),.053,pale)
	_straw_slip(st,indices,Vector3(-.26,.077,.038),Vector3(-.54,.003,.33),.061,pale)
	_straw_slip(st,indices,Vector3(.147,.121,.089),Vector3(.59,.012,.363),.083,ripe)
	_straw_slip(st,indices,Vector3(.293,.093,.058),Vector3(.712,.005,.032),.063,pale)
	_straw_slip(st,indices,Vector3(-.14,.115,.022),Vector3(.214,.011,.398),.052,ripe)
	for index in indices: st.add_index(index)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,st.commit_to_arrays(),[],{.09:lod})
	mesh.surface_set_material(0,mat)
	return mesh

func _straw_print(st: SurfaceTool, indices: PackedInt32Array, a: Vector3, b: Vector3,
		c: Vector3, d: Vector3, origin: Vector2) -> void:
	var start := indices[-1]+1
	for i in 4:
		var sample := Vector2(1.+22.*(i%2),2.+14.*(i>>1))
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(1.375,0.))
		st.set_uv2((origin+sample)/Vector2(128.,192.))
		st.set_color(Color(1.,.893,1.))
		st.add_vertex([a,b,c,d][i])
	for j in [0,1,2,2,1,3]: indices.append(start+j)

func _straw_slip(st: SurfaceTool, indices: PackedInt32Array, from: Vector3, to: Vector3,
		width: float, tint: Color) -> void:
	var start := indices[-1]+1
	var across := Vector3.UP.cross(to-from).normalized()*(.5*width)
	for i in 4:
		var at := from if i<2 else to
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(.3125,0.))
		st.set_uv2(Vector2.ZERO)
		st.set_color(tint if i<2 else tint.darkened(.135))
		st.add_vertex(at+across*(1. if i%2 else -1.)*(1. if i<2 else .76))
	for j in [0,1,2,2,1,3]: indices.append(start+j)

# A broad raked fold with a shallow spread of straw on the soil. Both
# shoulders are part of the same surface as the crest. The long, low
# tails overlap on level ground and disappear into the bed at a step.
# UV.x = 5/16 selects CP14's still, cloud-lit straw on the leaf material.
func _raked_hay(mat: Material) -> ArrayMesh:
	var points := PackedVector3Array([
		Vector3(-.50,-.012,-.34), Vector3(-.54,-.008,-.25), Vector3(-.67,-.006,-.13),
		Vector3(-.59,-.006,.105), Vector3(-.55,-.008,.17), Vector3(-.48,-.012,.28),
		Vector3(-.36,-.012,-.42), Vector3(-.41,.035,-.32), Vector3(-.37,.136,-.095),
		Vector3(-.42,.151,.095), Vector3(-.41,.043,.233), Vector3(-.31,-.012,.388),
		Vector3(.10,-.012,-.48), Vector3(-.04,.024,-.276), Vector3(.01,.23,-.147),
		Vector3(-.07,.202,.034), Vector3(.062,.049,.307), Vector3(.00,-.012,.431),
		Vector3(.36,-.012,-.381), Vector3(.34,.022,-.319), Vector3(.42,.139,-.064),
		Vector3(.375,.181,.137), Vector3(.43,.052,.32), Vector3(.34,-.012,.42),
		Vector3(.49,-.012,-.22), Vector3(.54,-.008,-.171), Vector3(.61,-.006,-.02),
		Vector3(.65,-.006,.164), Vector3(.56,-.008,.273), Vector3(.52,-.012,.32)
	])
	var mesh := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := Color("ab8847").srgb_to_linear()
	var crest := Color("edc875").srgb_to_linear()
	var slope := PackedFloat32Array([-.16,-.48,-.21,.14,.47,.19])
	for i in points.size():
		var p := points[i]
		st.set_color(base.lerp(crest,smoothstep(-.066,.218,p.y)))
		st.set_normal(Vector3(.26*p.x,1.,slope[i%6]).normalized())
		st.set_uv(Vector2(.3125,0.))
		st.add_vertex(p)
	var lod := PackedInt32Array()
	for step: int in [1,2]:
		var ribs := [0,1,2,3,4,5] if step==1 else [0,2,3,5]
		for ring in range(0,4,step):
			for j in ribs.size()-1:
				var a: int = ring*6+ribs[j]
				var b: int = ring*6+ribs[j+1]
				var stride := step*6
				for index in [a,a+stride,b,b,a+stride,b+stride]:
					if step==1: st.add_index(index)
					else: lod.append(index)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,st.commit_to_arrays(),[],{.059:lod})
	mesh.surface_set_material(0,mat)
	return mesh

# All shoulders lie within |x| <= .67, |z| <= .48 and |x|+|z| <= .84.
# Project that clipped rectangle and pull toward the level side before
# shortening a fold at the field edge.
func _rake(source: PackedFloat32Array, feet: Dictionary) -> PackedFloat32Array:
	var data := source.duplicate()
	var land = _field.terrain
	for i in range(0,data.size(),16):
		var root := Vector2(data[i+3],data[i+11])
		var tile := Vector2i(root.floor())
		var along := Vector2(data[i],data[i+8])
		var cross_row := Vector2(data[i+2],data[i+10])
		var bits := hash(Vector2i((root*13.).round()))
		var seed := float(bits&255)/255.
		var tuft := float((bits>>8)&255)/255.
		# Alternate full forks with thin, partly collected runs. Offset
		# the cut across several consecutive roots, even across pages.
		var gather := smoothstep(-.39,.31,_vigour.get_noise_2dv(root*1.43)+.26*(seed-.5))
		var sweep := _vigour.get_noise_2dv(root*1.81+Vector2(53.,-19.))
		var foot := 0.
		if feet.has(tile): foot = 1.-smoothstep(.64,1.91,root.distance_to(feet[tile]))
		var amount := gather*(1.-.86*foot)
		var move := cross_row*(.41*sweep+.126*(tuft-.5))+along*(seed-.5)*.118
		var lift := .21+.11*tuft+amount*(.58+.27*seed)
		var radius: Vector2
		if _windrow_version==3:
			# A fork leaves a broad, low stroke. Let thinner passages
			# split into scraps just before the next full handful.
			var patch := smoothstep(-.35,.34,_vigour.get_noise_2dv(root*.94+Vector2(-4.,31.)))
			var load := (.65*patch+.35*gather)*(1.-.82*foot)
			var loose := smoothstep(.45,.88,1.-load+.31*(seed-.5))
			move += cross_row*(.32*loose*(seed-.5)+.18*sweep)
			along *= (.99+.13*tuft+.135*patch)*(1.-.33*loose*tuft)
			cross_row *= .86+.41*load+.22*seed+.15*foot
			lift = .21+.91*load+.165*tuft
			# Bound the entire print, including its transparent corners.
			radius = (along.abs()*.75+cross_row.abs()*.30).max(along.abs()*.53+cross_row.abs()*.52)
		else:
			along *= 1.09+.135*amount+.156*tuft
			cross_row *= .58+.41*gather+.21*seed+.17*foot
			radius = (along.abs()*.67+cross_row.abs()*.17).max(along.abs()*.36+cross_row.abs()*.48)
		var center := Vector2(tile)+Vector2(.5,.5)
		var local := (root+move-center).clampf(-.485,.485)
		var lo := Vector2(-1.49,-1.49)
		var hi := -lo
		var idx: int = land.index(root.x,root.y)
		for dir in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN,
				Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(1,1)]:
			var near_idx: int = land.index(tile.x+dir.x,tile.y+dir.y)
			if land.top[near_idx]==data[i+7] and land.plot_index[near_idx]==land.plot_index[idx]: continue
			# At a diagonal corner one supported axis is sufficient.
			if dir.x and dir.y:
				if (hi.x if dir.x>0 else -lo.x)<.5 or (hi.y if dir.y>0 else -lo.y)<.5: continue
				if (.5-local.x*dir.x)*radius.y>(.5-local.y*dir.y)*radius.x: dir.y = 0
				else: dir.x = 0
			if dir.x<0: lo.x = -.493
			if dir.x>0: hi.x = .493
			if dir.y<0: lo.y = -.493
			if dir.y>0: hi.y = .493
		local = local.clamp((lo+.83*radius).min(Vector2.ZERO),(hi-.83*radius).max(Vector2.ZERO))
		var room := (local-lo).min(hi-local)/radius
		var fit := minf(1.,minf(room.x,room.y))
		if _windrow_version==3:
			# The rake releases before an exposed step. Carry the thinnest
			# straw almost up to the edge but keep its ridge low.
			lift *= .49+.51*smoothstep(.79,1.28,minf(room.x,room.y))
		var scale := fit if bits&65536 else -fit
		data[i] = along.x*scale
		data[i+8] = along.y*scale
		data[i+2] = cross_row.x*scale
		data[i+10] = cross_row.y*scale
		data[i+3] = center.x+local.x
		data[i+11] = center.y+local.y
		data[i+5] *= lift*fit
	return data

# The raked swath is 1.068 x .795 m in local space. Project that footprint
# onto the grid and taper the end against exposed lower neighbours only.
# At corners a single diagonal drop must clear at least one of the axes.
func _support(data: PackedFloat32Array, i: int, width: float) -> float:
	var x := data[i+3]
	var y := data[i+7]
	var z := data[i+11]
	var dx := absf(data[i])*.534 + absf(data[i+2])*.40*width
	var dz := absf(data[i+8])*.534 + absf(data[i+10])*.40*width
	var fit := 1.
	var land = _field.terrain
	for sx: float in [-1.,1.]:
		var fx := (.5-sx*(x-floorf(x)-.5))/dx
		if fx >= fit: continue
		if land.ground(x+dx*sx,z)<y:
			fit = fx
			continue
		for sz: float in [-1.,1.]:
			var fz := (.5-sz*(z-floorf(z)-.5))/dz
			if fz<fit and land.ground(x+dx*sx,z+dz*sz)<y:
				fit = minf(fit,maxf(fx,fz))
	for sz: float in [-1.,1.]:
		var fz := (.5-sz*(z-floorf(z)-.5))/dz
		if fz<fit and land.ground(x,z+dz*sz)<y: fit = fz
	return maxf(.001,fit*.997) if fit<1. else 1.

# A fixed stand contains several metres of strong growth, thin starts and
# short stubble. Use the seeded survey pigment so seasons and reloads agree.
func _growth(source: PackedFloat32Array, key: String) -> PackedFloat32Array:
	var data := source.duplicate()
	var clear_boots := _crop_feet and key == "berry"
	for i in range(0,data.size(),16):
		# The shared crop material treats alpha < .5 as near growth. Only the
		# trial buffer marks berry canes, so apply(false) restores the old rows.
		if clear_boots: data[i+15] = .25
		var x := data[i+3]
		var z := data[i+11]
		var seed := data[i+12]
		var patch := .5 + .27*sin(.54*x+.32*z) + .23*cos(.65*z-.21*x)
		var width := 1.
		var height := 1.
		var length := 1.
		match key:
			"hay":
				# Gather the hay in uneven runs with low, partly collected
				# tails. A slumped ridge stays inside its supported width.
				var gathered := smoothstep(.015,.75,patch+.105*(seed-.5))
				var lean := .35*sin(x*.88-z*.67)+.15*(seed-.5)
				width = .56 + .44*gathered + .11*seed
				height = .39 + .56*gathered + .16*seed
				var fit := _support(data,i,width)
				length = fit
				width *= fit
				height *= sqrt(fit)
				data[i+1] = data[i+2]*width*lean
				data[i+9] = data[i+10]*width*lean
			"straw":
				# Turn the little fan in quarter steps around each fixed
				# collar. Row direction and the nominal spacing stay intact.
				var turns := floori(fposmod(seed*13.27,1.)*4.)
				if turns & 1:
					var xx := data[i]
					var zx := data[i+8]
					data[i] = data[i+2]
					data[i+8] = data[i+10]
					data[i+2] = -xx
					data[i+10] = -zx
				var cut := seed < .055+.20*(1.-patch)
				height = .40 if cut else .69+.42*patch+.22*seed
				width = .72 if cut else .85+.35*patch
				length = .72 if cut else .87+.28*seed
				if turns & 2:
					width = -width
					length = -length
			"fallow":
				height = .49+.65*patch+.28*seed
				width = .66+.56*patch
				length = width
			_:
				var late := seed < .06+.21*(1.-patch)
				width = .56 if late else .86+.21*patch
				height = .48 if late else .74+.28*patch+.16*seed
				length = .64 if late else .89+.23*seed
		# Multimesh rows store the transposed basis. Scale local X/Z
		# independently and leave the root on the surveyed plane.
		data[i] *= length
		data[i+8] *= length
		data[i+2] *= width
		data[i+10] *= width
		data[i+5] *= height
	return data
