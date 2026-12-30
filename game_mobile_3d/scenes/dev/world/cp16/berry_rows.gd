extends RefCounted
## Finley berries. Keep the two surveyed lanes per drill. Each variant
## replaces just the 15 px cane motif on CP16's copy of the field sheet.
const Kit = preload("../cp14/crops_kit.gd")

# Paint root first, leaving the surrounding gutter for the mip chain.
const TRAINED = [
	".......s.......",
	".......s.......",
	"......ss.......",
	"....ddss.......",
	"....s..s..ldd..",
	"...lds.s..mhhl.",
	".dlmld.s..dmlh.",
	".lmhd..sllll...",
	"..hh...ds..pbr.",
	"....hddss..br..",
	"...hmldssls....",
	"...llpbm.mld...",
	".....rbl.lmhl..",
	".......lh.hhm..",
	".......h......."]
const BUSH = [
	".......s.......",
	"......ds.......",
	".....lds.d.....",
	"..ddlm.sddld...",
	".dllmm.ssmlld..",
	".mlhh.ddlmmhhd.",
	"..hbdsss.mhhhl.",
	"...bbd.s.rbp...",
	"....d.lll.rb...",
	"..dlllmml..m...",
	".hmhlh.hllmmlh.",
	".lhhrb.m.hhhml.",
	"....bb.dl..hh..",
	".....lmlh......",
	"......hh......."]

static func print_cane(ink: Image, version: int) -> void:
	var origin := Vector2i(Kit.new().cell("berry").position)
	var rows := TRAINED if version != 2 else BUSH
	var tint := {".":Color.TRANSPARENT, "s":Color("715733"),
		"d":Color("385138"), "l":Color("567437"), "m":Color("7f9b40"), "h":Color("b3bc58"),
		"b":Color("633765"), "r":Color("a75d90"), "p":Color("cd8fb1")}
	if version == 2:
		tint.d = Color("365840")
		tint.l = Color("527b47")
		tint.m = Color("7d9c48")
		tint.h = Color("a5bc61")
		tint.b = Color("463961")
		tint.r = Color("876ab4")
		tint.p = Color("afa2e8")
	if version == 3:
		tint.b = Color("583048")
		tint.r = Color("983f62")
		tint.p = Color("bc7885")
		tint.d = Color("305340")
		tint.l = Color("50753d")
	for y in rows.size():
		for x in rows[y].length():
			ink.set_pixel(origin.x+x,origin.y+y,tint[rows[y][x]])

static func mesh(mat: Material, version: int) -> ArrayMesh:
	var kit := Kit.new()
	kit.st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tile := kit.cell("berry")
	var base := Vector3.DOWN*.036
	# Take the side leaf from the same stem at its native 5 x 4 pixels.
	var leaf := Rect2(tile.position+Vector2(9,10 if version != 2 else 9),Vector2(5,4))
	if version != 2:
		# A tall fruiting cane with two younger shoots tied into the row.
		var tip := Vector3(.174,1.05,-.09)
		var spur := Vector3(-.31,.76,.126)
		_cane(kit,tile,base,tip,Vector3(.46,0,.055),Color.WHITE)
		_cane(kit,tile,base,spur,Vector3(-.365,0,.205),Color("e2e8cf"))
		_cane(kit,tile,base,Vector3(-.06,.64,-.22),Vector3(.12,0,.324),Color("cadabc"))
		_lateral(kit,leaf,base.lerp(tip,.68),Vector3(-.08,.10,.268))
		_lateral(kit,leaf,base.lerp(spur,.59),Vector3(-.14,.14,-.224))
	else:
		# Staggered arches. Leave the middle open between the two high
		# shoots, with two shorter canes spilling away from the stool.
		var tip := Vector3(-.215,.86,.12)
		var spur := Vector3(.292,.701,-.104)
		_cane(kit,tile,base,tip,Vector3(.16,0,.395),Color("e7f0dc"))
		_cane(kit,tile,base,spur,Vector3(-.358,0,.174),Color.WHITE)
		_cane(kit,tile,base,Vector3(.181,.455,.42),Vector3(.313,0,-.138),Color("d7e3ba"))
		_cane(kit,tile,base,Vector3(-.27,.501,-.37),Vector3(-.255,0,.211),Color("bbd1bc"))
		_lateral(kit,leaf,base.lerp(tip,.80),Vector3(-.21,.116,-.105))
		_lateral(kit,leaf,base.lerp(spur,.81),Vector3(.08,.109,.246))
	kit.st.index()
	var result: ArrayMesh = kit.st.commit()
	result.surface_set_material(0,mat)
	return result

static func _cane(kit: Kit, tile: Rect2, base: Vector3, tip: Vector3, half: Vector3, tint: Color) -> void:
	kit.face(base-half,base+half,tip+half,tip-half,tile,2,tint)

static func _lateral(kit: Kit, tile: Rect2, at: Vector3, reach: Vector3) -> void:
	var half := reach.cross(Vector3.UP).normalized()*.151
	kit.face(at-half,at+half,at+reach+half,at+reach-half,tile,1)

static func grow(source: PackedFloat32Array, land, vigour: FastNoiseLite, version: int, boots: bool) -> PackedFloat32Array:
	var data := source.duplicate()
	var plots: PackedByteArray = land.plot_index
	var top: PackedFloat32Array = land.top
	for i in range(0,data.size(),16):
		var x := data[i+3]
		var z := data[i+11]
		var root := Vector2(x,z)
		var cell: int = land.index(x,z)
		var bits := hash(Vector2i(roundi(x*16.),roundi(z*16.)))
		var seed := float(bits&255)/255.
		var side := float((bits>>8)&255)/255.
		# A few metres of strong growth, interrupted by short new starts.
		# Use world noise so both lanes and neighbouring pages agree.
		var flush := smoothstep(-.36,.38,vigour.get_noise_2dv(root))
		var run := vigour.get_noise_2dv(root*1.61+Vector2(23.,-27.))
		var older := smoothstep(.05,.89,flush+.53*run+.33*(seed-.5))
		var height := .78+.25*older+.13*(side-.5)
		var length := .88+.25*older+.09*(seed-.5)
		var width := .79+.16*flush+.10*side
		if version == 2:
			height = .83+.28*older+.14*(seed-.5)
			length = .81+.31*older+.16*(side-.5)
			width = .81+.19*older+.11*seed
		if seed < .04+.16*(1.-older):
			height *= .58
			length *= .69
			width *= .74
		# Pull in the canes next to a lane or a half-block terrace. The
		# survey owns the exact root and the full height of the terrace.
		var dx := 1 if x-floorf(x)>.5 else -1
		var dz: int = land.span.x if z-floorf(z)>.5 else -land.span.x
		var rim := 0.
		for other in [cell+dx,cell+dz,cell+dx+dz]:
			if other<0 or other>=top.size() or plots[other]!=plots[cell] or top[other]!=top[cell]:
				rim = 1.
				break
		if version == 3:
			# Vigorous tips occur in groups and at the end of the row.
			var growth := smoothstep(.32,.79,older+.19*side+.26*rim-.09)
			height += .17*growth
			width += .23*growth
			length += .09*growth
		# Local X follows the planted line. Trained canes run along it.
		# The round bushes also admit quarter turns about the same root.
		var along := Vector2(data[i],data[i+8])
		if (version == 2 or (version == 3 and seed > .61 and older>.40)) and bits&65536: along = Vector2(-along.y,along.x)
		if bits&131072: along = -along
		var across := Vector2(-along.y,along.x)
		var lean := (along*(seed-.5)*.26+across*(run*.18+.11*(side-.5)))*(1.-rim)
		along *= length*(1.-.22*rim)
		across *= width*(1.-.23*rim)
		data[i] = along.x
		data[i+8] = along.y
		data[i+2] = across.x
		data[i+10] = across.y
		data[i+1] = lean.x
		data[i+9] = lean.y
		data[i+5] *= height
		data[i+13] = minf(.51,data[i+13]+.17*(1.-flush)+.063*rim+.065*side)
		if boots: data[i+15] = .25
	return data
