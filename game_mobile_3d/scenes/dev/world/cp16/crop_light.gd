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
var _enabled := false

func bind(w) -> void:
	clear()
	if not w.valley.compact_world or not w.street.plan or not w.street.plan.crops: return
	_field = w.street.plan.crops
	_soil.append(w.valley.mat)
	if w.valley.park: _soil.append(w.valley.park)

func clear() -> void:
	apply(false)
	_enabled = false
	_field = null
	_soil.clear()
	_original.clear()
	_plants.clear()
	_patches.clear()

func apply(on: bool) -> void:
	if _enabled == on or not is_instance_valid(_field): return
	_enabled = on
	if on and _patches.is_empty(): _prepare()
	for mat in _soil: mat.set_shader_parameter(&"cp16_cropland", on)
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

func _prepare() -> void:
	for key in FLOWERS:
		_original[key] = _field.meshes[key]
		_plants[key] = _cane(key, _original[key].surface_get_material(0))
	_original.straw = _field.meshes.straw
	_plants.straw = _stubble(_original.straw.surface_get_material(0))
	for plot in _field.plots:
		if plot.key in FLOWERS or plot.key in ["hay", "straw", "fallow"]:
			_patches.append([plot, plot.drill, _growth(plot.drill,plot.key)])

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

# A narrow standing tuft, a shorter broken fan and a small hank pressed
# against the soil. Different cuts of the same 16px cell keep their roots.
func _stubble(mat: Material) -> ArrayMesh:
	var kit := Kit.new()
	kit.st.begin(Mesh.PRIMITIVE_TRIANGLES)
	kit.face(Vector3(-.32,-.026,-.066),Vector3(.33,-.026,-.066),
		Vector3(.39,.31,-.13),Vector3(-.26,.31,-.13),kit.cell("straw"),2)
	kit.face(Vector3(.024,-.023,-.22),Vector3(.14,-.023,.18),
		Vector3(.09,.235,.25),Vector3(-.026,.235,-.15),Rect2(6,0,8,15),2,Color("f4e8cc"))
	kit.face(Vector3(-.24,-.022,-.12),Vector3(-.12,-.022,.24),
		Vector3(-.26,.15,.25),Vector3(-.38,.15,-.11),Rect2(0,0,8,13),2)
	kit.face(Vector3(-.18,-.009,.045),Vector3(.23,-.009,.018),
		Vector3(.39,.053,.34),Vector3(-.02,.053,.367),Rect2(1,0,10,12),1,Color("e1d1b4"))
	kit.st.index()
	var mesh: ArrayMesh = kit.st.commit()
	mesh.surface_set_material(0,mat)
	return mesh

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
				# Keep the drawn swath connected along the drill, but
				# taper its shoulders and leave the separate rolls alone.
				width = .64 + .43*patch + .12*seed
				height = .54 + .58*patch + .15*seed
				length = _support(data,i,width)
				width *= length
				height *= sqrt(length)
			"straw":
				var cut := seed < .06+.24*(1.-patch)
				height = .36 if cut else .62+.51*patch+.27*seed
				width = .55 if cut else .76+.44*patch
				length = .72 if cut else .83+.29*seed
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
		# independently without changing the measured yaw or the root.
		data[i] *= length
		data[i+8] *= length
		data[i+2] *= width
		data[i+10] *= width
		data[i+5] *= height
	return data
