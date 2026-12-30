extends RefCounted
## Art switch for cultivated ground. Keep CP14's surveyed roots, wind,
## seasonal response, bale collisions and near / overview handoff intact.
const Kit = preload("../cp14/crops_kit.gd")
const FLOWERS = {"berry":Vector2(1.10,1.14), "red":Vector2(.81,.55), "violet":Vector2(.83,.69)}
var _field
var _soil: Array[ShaderMaterial] = []
var _original := {}
var _plants := {}
var _patches := []
var _tall_rows := []
var _vigour := FastNoiseLite.new()
var _old_heads := false
var _old_hay := false
var _enabled := false
var _drills: ImageTexture

func bind(w) -> void:
	clear()
	if not w.valley.compact_world or not w.street.plan or not w.street.plan.crops: return
	_field = w.street.plan.crops
	_old_heads = "--cp16-crop50" in w.args
	_old_hay = "--cp16-hay51" in w.args
	_vigour.seed = 8729
	_vigour.frequency = .113
	_vigour.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_vigour.fractal_octaves = 2
	_soil.append(w.valley.mat)
	if w.valley.park: _soil.append(w.valley.park)

func clear() -> void:
	apply(false)
	_enabled = false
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
		_plants[key] = _cane(key, _original[key].surface_get_material(0))
	_original.straw = _field.meshes.straw
	_plants.straw = _stubble(_original.straw.surface_get_material(0))
	var feet := {}
	if not _old_hay:
		_original.hay = _field.meshes.hay
		_plants.hay = _raked_hay(_original.hay.surface_get_material(0))
		# Only accepted CP14 bales get a flattened skirt. A failed bale
		# placement on a slope is just a break in the row.
		for rolls in _field.terrain.flora.harvest.rolls.values():
			for roll: Transform3D in rolls:
				var at := Vector2(roll.origin.x,roll.origin.z)
				for dz in range(-2,3):
					for dx in range(-2,3):
						feet[Vector2i(at.floor())+Vector2i(dx,dz)] = at
	for plot in _field.plots:
		if not _old_hay and plot.key=="hay":
			_patches.append([plot,plot.drill,_rake(plot.drill,feet)])
		elif plot.key in FLOWERS or plot.key in ["hay", "straw", "fallow"]:
			_patches.append([plot, plot.drill, _growth(plot.drill,plot.key)])
		elif not _old_heads and plot.key in ["sun","corn"]:
			var drill := _ripening(plot.drill,plot.key=="sun")
			var lodged := _ripening(plot.lodged,false) if plot.key=="corn" else drill
			_tall_rows.append([plot,plot.drill,plot.lodged,drill,lodged])
	_drills = ImageTexture.create_from_image(_drill_ink())

# Keep the original maize ears and missing stalks. A low-frequency field
# is shared across pages. Individual variation follows each planted root.
func _ripening(source: PackedFloat32Array, sunflower: bool) -> PackedFloat32Array:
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
			var stress := .19*(1.-growth)-.073*growth+.068*(age-.5)
			data[i+13] = clampf(data[i+13]+stress,.015,1.)
	return data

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
func _cane(key: String, mat: Material) -> ArrayMesh:
	var kit := Kit.new()
	kit.st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size: Vector2 = FLOWERS[key]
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

# A loose fan with a folded crown. Both ends run into the ground, so
# overlapping fans can part at a terrace without showing a cut cylinder.
# UV.x = 5/16 selects CP14's still, cloud-lit straw on the leaf material.
func _raked_hay(mat: Material) -> ArrayMesh:
	var points := PackedVector3Array([
		Vector3(-.44,-.018,-.17), Vector3(-.63,-.01,-.12), Vector3(-.49,-.01,.08), Vector3(-.51,-.018,.23),
		Vector3(-.31,-.02,-.42), Vector3(-.23,.146,-.11), Vector3(-.27,.09,.13), Vector3(-.19,-.02,.31),
		Vector3(.06,-.02,-.36), Vector3(.02,.23,-.16), Vector3(-.04,.273,.058), Vector3(-.03,-.02,.47),
		Vector3(.23,-.02,-.29), Vector3(.27,.104,.01), Vector3(.33,.161,.15), Vector3(.29,-.02,.39),
		Vector3(.41,-.02,-.19), Vector3(.55,-.01,-.07), Vector3(.63,-.01,.19), Vector3(.46,-.02,.31),
		# Loose handfuls caught in the skirt, attached at one end.
		Vector3(-.30,.068,-.23), Vector3(-.17,.114,-.24), Vector3(-.10,-.008,-.59),
		Vector3(.10,.122,-.12), Vector3(.24,.09,-.09), Vector3(.41,-.006,-.39),
		Vector3(.04,.142,.19), Vector3(.19,.112,.20), Vector3(.24,-.008,.57),
		Vector3(-.14,.166,.14), Vector3(.03,.19,.21), Vector3(-.25,-.009,.46)
	])
	var mesh := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := Color("a48240").srgb_to_linear()
	var crest := Color("f1cd78").srgb_to_linear()
	for i in points.size():
		var p := points[i]
		var steep := -.51 if p.z<0. else .51
		if i<20: steep = [-.72,-.19,.14,.64][i%4]
		var grade := smoothstep(-.035,.265,p.y)
		if i>=20: grade = .24 if p.y<0. else (.81 if i<26 else .67)
		st.set_color(base.lerp(crest,grade))
		st.set_normal(Vector3(.38*p.x,1.,steep).normalized())
		st.set_uv(Vector2(.3125,0.))
		st.add_vertex(p)
	var lod := PackedInt32Array()
	for step: int in [1,2]:
		for ring in range(0,4,step):
			for j in 3:
				var a := ring*4+j
				var b := a+step*4
				for index in [a,b,a+1,a+1,b,b+1]:
					if step==1: st.add_index(index)
					else: lod.append(index)
	for i in range(20,points.size()): st.add_index(i)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,st.commit_to_arrays(),[],{.059:lod})
	mesh.surface_set_material(0,mat)
	return mesh

# Every tip lies within |x| <= .63, |z| <= .59 and |x|+|z| <= .82.
# Project that clipped rectangle. Pull toward the level side before
# shortening a fan, so a single loose tip cannot pinch the whole row.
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
		var move := cross_row*(.48*sweep+.24*(tuft-.5))+along*(seed-.5)*.24
		along *= .56+.54*amount+.19*tuft
		cross_row *= .61+.44*gather+.32*seed+.16*foot
		var radius := (along.abs()*.63+cross_row.abs()*.19).max(along.abs()*.23+cross_row.abs()*.59)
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
		var scale := fit if bits&65536 else -fit
		data[i] = along.x*scale
		data[i+8] = along.y*scale
		data[i+2] = cross_row.x*scale
		data[i+10] = cross_row.y*scale
		data[i+3] = center.x+local.x
		data[i+11] = center.y+local.y
		data[i+5] *= (.12+.102*tuft+amount*(.61+.34*seed))*fit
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
	for i in range(0,data.size(),16):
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
