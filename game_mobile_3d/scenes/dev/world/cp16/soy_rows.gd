extends RefCounted
## Two near-field shapes, both on the existing crop sheet. Plant roots, row
## headings and the seasonal seed come from the CP14 sowing pass.
const Kit = preload("../cp14/crops_kit.gd")

static func mesh(mat: Material, version: int) -> ArrayMesh:
	var kit := Kit.new()
	kit.st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foot := Vector3.DOWN*.042
	if version == 1:
		# A narrow upright branch and three broad leaves at the shoulder.
		# Drop the flat overhead copy of the entire plant.
		var main := Vector3(.46,0.,.052)
		var side := Vector3(-.095,0.,.34)
		var tip := Vector3(.075,.83,-.046)
		var spur := Vector3(-.084,.59,.08)
		kit.face(foot-main,foot+main,tip+main,tip-main,kit.cell("soy"),2,Color("fff09c"))
		kit.face(foot-side,foot+side,spur+side,spur-side,kit.cell("sun"),2,Color("caedda"))
		var fork := foot.lerp(tip,.53)
		_leaf(kit,fork,Vector3(-.43,.18,-.09),.35,Color("c4dfc0"))
		_leaf(kit,fork,Vector3(.22,.28,-.34),.31,Color("d8f4cd"))
		_leaf(kit,fork,Vector3(.13,.11,.39),.38,Color("bcdaba"))
	else:
		# Two staggered trifoliate fans. The lower leaves angle out across
		# the bed and the brighter upper three rise above the stem.
		var tip := Vector3(-.048,.536,.065)
		var stem := Rect2(kit.cell("sun").position+Vector2(5,0),Vector2(5,15))
		var arm := Vector3(.108,0.,-.036)
		kit.face(foot-arm,foot+arm,tip+arm,tip-arm,stem,2)
		arm = Vector3(.06,0.,.261)
		kit.face(foot-arm,foot+arm,tip+arm,tip-arm,kit.cell("soy"),2,Color("e4df9e"))
		var fork := foot.lerp(tip,.47)
		_leaf(kit,fork,Vector3(.48,.138,.09),.42,Color("b6d5b4"))
		_leaf(kit,fork,Vector3(-.29,.079,.34),.4,Color("a6ccaf"))
		_leaf(kit,fork,Vector3(-.14,.164,-.475),.43,Color("bdddb3"))
		_leaf(kit,tip,Vector3(-.376,.127,-.095),.356,Color("cfeccb"))
		_leaf(kit,tip,Vector3(.249,.26,-.305),.344,Color("effacd"))
		_leaf(kit,tip,Vector3(.151,.094,.365),.374,Color("c2e8c2"))
	kit.st.index()
	var result: ArrayMesh = kit.st.commit()
	result.surface_set_material(0,mat)
	return result

static func _leaf(kit: Kit, joint: Vector3, reach: Vector3, width: float, tint: Color) -> void:
	var half := reach.cross(Vector3.UP).normalized()*width*.5
	var tip := joint+reach
	kit.face(joint-half*.64,joint+half*.64,tip+half,tip-half,kit.cell("vine"),1,tint)

static func grow(source: PackedFloat32Array, land, vigour: FastNoiseLite, version: int) -> PackedFloat32Array:
	var data := source.duplicate()
	var plots: PackedByteArray = land.plot_index
	var heights: PackedFloat32Array = land.top
	var stride: int = land.span.x
	for i in range(0,data.size(),16):
		var x := data[i+3]
		var z := data[i+11]
		var cell: int = land.index(x,z)
		# Sample only the three adjoining metres the crown can reach.
		# Back off at the lane, a ditch or the end of a terrace.
		var dx := 1 if x-floorf(x)>.5 else -1
		var dz := stride if z-floorf(z)>.5 else -stride
		var rim := 0.
		for j in 3:
			var n := cell + (dx if j==0 else dz if j==1 else dx+dz)
			if n<0 or n>=plots.size() or plots[n]!=plots[cell] or absf(heights[n]-heights[cell])>.24:
				rim = 1.
				break
		# Continuous wet / dry patches cross the 32 m streaming boundaries.
		# Small late starts are more likely on thin ground. The root never
		# moves, and both dates keep their original lodging factor.
		var growth := smoothstep(-.34,.35,vigour.get_noise_2d(x,z))
		var bits := hash(Vector2i(roundi(x*8.),roundi(z*8.)))
		var late := float(bits&255)/255. < .025+.155*(1.-growth)*(1.-growth)
		var width := (.84+.23*growth)*(1.-.29*rim)
		var height := (.79+.26*growth)*(1.-.16*rim)
		if version==2:
			width *= 1.075
			height *= 1.065
		if late:
			width *= .69
			height *= .57
		# Turn the asymmetric leaf groups by quarter turns around the
		# surveyed stem. Keep the row spacing and the planting angle.
		if bits&256: width = -width
		for axis in [i,i+8]:
			var a := data[axis]*width
			var b := data[axis+2]*width
			data[axis] = -b if bits&512 else a
			data[axis+2] = a if bits&512 else b
		data[i+5] *= height
		data[i+13] = minf(.55,data[i+13]+.21*(1.-growth)+.055*rim)
		data[i+15] = .25 # Reuse the berry canes' camera-only boot clearance.
	return data
