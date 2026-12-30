extends RefCounted
## CP16 environment control. These compositions use surveyed CP14 world
## coordinates, in metres. No changes to the survey, Flora RNG or catalog.
## UVs reuse the existing 16 px/m stone, broadleaf and fern conventions.
const Garden = preload("../cp14/garden.gd")
const Ecology = preload("../ecology.gd")
const ROCK := -.75
const LEAF := -.25
const SOLID := 0.
var footprints := PackedVector4Array() # x,z,half width,half depth; world space
var stems: Array[Transform3D] = [] # world-space survey for the light pass
var _layer: Node3D
var _small: Array[MeshInstance3D] = []
var _bodies: Array[StaticBody3D] = []
var _valley
var _body: StaticBody3D
var _surface: SurfaceTool
var _stone: SurfaceTool
var _box: Array
var _plants: Garden
var _leaves: Material

func build(w) -> void:
	if is_instance_valid(_layer) or not w.compact or w.mode != "World":
		return
	stems.clear()
	_valley = w.valley
	_layer = Node3D.new()
	_layer.name = "CP16GroundStudies"
	_layer.hide()
	# Inherit V / bare ground and the lifetime of the world, but keep
	# the geometry out of the procedural stand / streaming registries.
	_valley.flora.add_child(_layer)
	_plants = Garden.new()
	_leaves = w.street.plan.garden_surfaces.get("tips")
	if not _leaves: _leaves = _plants._cutouts()
	_box = BoxMesh.new().get_mesh_arrays()
	_begin("PineKnob", -310, -345)
	_pine()
	_finish()
	_begin("WestPond", -289, 355)
	_pond()
	_finish()
	_begin("PriceMeadow", 131, 284)
	_meadow()
	_finish()
	var copse := 0 if "cp16-copse-0" in w.args else 1 if "cp16-copse-1" in w.args else 2
	if copse and w.street.plan.settlement.at.has("SF-12"):
		_begin("Holloway",366,-100)
		_holloway(copse)
		_finish()
	_plants = null
	_leaves = null
	_box.clear()
	_valley = null
	_stone = null
	_surface = null
	_body = null

func set_enabled(enabled: bool) -> void:
	if not is_instance_valid(_layer) or _layer.visible == enabled:
		return
	_layer.visible = enabled
	for body in _bodies:
		body.collision_layer = 1 if enabled else 0

func _begin(label: String, x: float, z: float) -> void:
	_body = StaticBody3D.new()
	_body.name = label
	_body.position = _ground(x,z)
	_body.collision_layer = 0
	_body.collision_mask = 0
	_layer.add_child(_body)
	_bodies.append(_body)
	_plants.cards = Garden.Batch.new()
	_surface = SurfaceTool.new()
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Reserve the broadleaf seam channel even if a chip or tuft is first.
	_surface.set_uv2(Vector2.ZERO)
	_surface.set_material(_valley.flora.mat)
	_stone = SurfaceTool.new()
	_stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	_stone.set_material(_valley.flora.mat)

func _finish() -> void:
	_surface.index()
	_stone.index()
	_place(_stone.commit(), Vector3.ZERO, 1.)
	# Grove shrinks a herb at 58 m about its single stem. A batch has
	# multiple roots, so retire only the understory before that range.
	_place(_surface.commit(), Vector3.ZERO, 1., 54.)
	_small.append(_body.get_child(-1))

	if not _plants.cards.indices.is_empty():
		var mesh := ArrayMesh.new()
		_plants.cards.distant.clear() # Keep every flower head attached to its stem.
		_plants._surface(mesh,_plants.cards,_leaves,.038)
		_place(mesh,Vector3.ZERO,1.,54.)
		_small.append(_body.get_child(-1))

func small_shadows(value: bool) -> void:
	# Small shrubs span both hemispheres of nearby lamps. Keep the
	# directional silhouettes in daylight, use the root map after dark.
	# Rock and trunk bases retain their solid relief and contact.
	for mesh in _small:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if value else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _place(mesh: Mesh, offset: Vector3, size: float, distance := 125.) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size), offset)
	instance.visibility_range_end = distance
	instance.visibility_range_end_margin = 1.5
	_body.add_child(instance)

func _ground(x: float, z: float) -> Vector3:
	return Vector3(x,_valley.visible_ground(x,z),z)

func _foot(p: Vector3, rx: float, rz: float) -> void:
	footprints.append(Vector4(p.x,p.z,rx,rz))

func _solid(base: Vector3, size: Vector3) -> void:
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	hit.shape = shape
	hit.position = base - _body.position + Vector3.UP * size.y * .5
	_body.add_child(hit)

# A dark lower face and a sunlit cap are part of the material, no fake
# ground shadows. Terrain contact is evaluated by the graphics control.
func _piece(p: Vector3, size: Vector3, side: Color, top: Color, ink := SOLID) -> void:
	var low := side.srgb_to_linear()
	var high := top.srgb_to_linear()
	var center := p - _body.position
	var foot := .53 if ink == LEAF else .69
	_surface.set_uv(Vector2(ink,0.))
	for i in _box[Mesh.ARRAY_INDEX]:
		var n: Vector3 = _box[Mesh.ARRAY_NORMAL][i]
		var q: Vector3 = _box[Mesh.ARRAY_VERTEX][i]
		_surface.set_normal(n)
		_surface.set_uv2(Vector2(q.x,q.z) if absf(n.y) > .5 else Vector2(q.z if absf(n.x) > .5 else q.x,q.y))
		_surface.set_color(high if n.y > .5 else (low * foot if q.y < 0. else low))
		_surface.add_vertex(center + size * q)

# Eroded beds have a darker foot, a narrow broken rim and an off-centre
# high point. The 0.5 m tread remains level under the crown. Keep every
# profile axis-aligned and choose which end of the bed fractured.
func _ledge(x: float, z: float, width: float, depth: float, height: float, pattern: int, trailing := false) -> void:
	var p := _ground(x,z)
	var stone := Color(["6b655c","796856","5d625b","746551"][pattern%4])
	var upper := Color(["878271","8f7b60","717864","887552"][pattern%4])
	_foot(p, width*.5+.12, depth*.5+.12)
	_solid(p,Vector3(width*.9,height-.025,depth*.89))
	var center := p - _body.position
	var rim := PackedVector2Array([
		Vector2(-.5,-.42),Vector2(-.32,-.5),Vector2(.46,-.5),Vector2(.5,-.43),
		Vector2(.5,.24),Vector2(.31,.24),Vector2(.31,.5),Vector2(-.41,.5),Vector2(-.5,.39)])
	if pattern%2:
		rim[4]=Vector2(.5,.38)
		rim[5]=Vector2(.44,.46)
		rim[6]=Vector2(.24,.5)
	var cut := Basis(Vector3.UP,PI*.5*pattern)
	var span := Vector3(width,1.,depth)
	var cap := Vector3.UP*height
	var low := stone.srgb_to_linear()
	var high := upper.srgb_to_linear()
	_stone.set_uv(Vector2(ROCK,0.))
	for j in rim.size():
		var a := (cut * Vector3(rim[j].x,0.,rim[j].y)) * span
		var q := rim[(j+1)%rim.size()]
		var b := (cut * Vector3(q.x,0.,q.y)) * span
		var n := Vector3.UP.cross(b-a).normalized()
		var roll := .92 if pattern%2 else .86
		for band in 2:
			_stone.set_normal(n if band==0 else (n+Vector3.UP*.76).normalized())
			for k in [0,1,2,2,3,0]:
				var row := band + int(k>=2)
				var v := a if k in [0,3] else b
				var point: Vector3 = v * [1.,.96,roll][row] + Vector3.UP * [-.125,height-.105,height][row]
				_stone.set_color([low*.48,low,high*1.03][row])
				_stone.add_vertex(center + point)
		_stone.set_normal(Vector3.UP)
		# Fan centre inside the star-shaped profile. Lichen clings to the
		# recessed corner rather than sitting like a decal on every cap.
		for v in [a,b,Vector3.ZERO]:
			var moss: bool = pattern%3==0 and v.dot(cut*Vector3(1,0,1))>.19
			_stone.set_color(high.lerp(Color("637039").srgb_to_linear(),.69) if moss else high)
			_stone.add_vertex(center+v*roll+cap)
	if height>=1.:
		var side := (cut * Vector3(.39,0.,.4))*span
		# The lower piece fills only the broken corner, so its top can
		# catch a patch of moss without repeating the outline of the bed.
		var tip := center+side+Vector3.UP*.29
		Ecology.stone(_stone,tip,Vector3(width*.36,.5,depth*.47),stone.darkened(.12),Color("617042"),-.12)
		if trailing:
			for i in 3:
				var root := tip + Vector3.UP*.26
				Ecology.frond(_surface,root,(.5*i+pattern)*PI*.5,.45,.42,Color("516531"))

# Loose talus clusters, seated individually even along a half-block edge.
# No obstacles for the small stones, only for the load-bearing shelf.
func _scatter(x: float, z: float, size: float, direction := 1) -> void:
	for chip in [Vector3(0,.62,0),Vector3(.38,.34,.28),Vector3(.83,.22,.38),Vector3(.51,.17,-.11)]:
		var at := _ground(x+size*chip.x*direction,z+size*chip.z)
		var span := minf(size*chip.y,.73)
		Ecology.chip(_surface,at-_body.position,Vector3(span,span*.51,span*.77),Color("7a7361"),Color("a59d7e"))

# Low mountain laurel. The small stencilled leaf planes can bend out from
# the square, world-aligned bulk. Side light still reaches the woody core.
func _laurel(x: float, z: float, size: float, variant: int) -> void:
	var p := _ground(x,z)
	var green := Color(["465f29","53682d","365d39","586e35"][variant%4])
	var rise: float = size * [1.,.82,1.23,.71][variant%4]
	var shift := .19 if variant%2 else -.19
	_foot(p,.6*size,.49*size)
	_piece(p+Vector3.UP*.22*rise,Vector3(.18*size,.5*rise,.16*size),Color("59432a"),Color("725432"))
	for tier in [Vector4(.02,.32,0,.85),Vector4(shift,.61,-.08,.68),Vector4(-shift*1.8,.42,.18,.53),Vector4(shift*.82,.79,.05,.42)]:
		var crown := p+Vector3(tier.x*size,tier.y*rise,tier.z*size)
		var tint := green.lightened((tier.y-.32)*.13)
		_piece(crown,Vector3(tier.w*size,.45*rise,tier.w*.88*size),tint.darkened(.04),tint,LEAF)
	for i in 4:
		var angle := i*PI*.5 + variant*.3
		var tip := p + Vector3(-sin(angle)*.15*size,(.72+.10*(i%2))*rise,cos(angle)*.15*size)
		Ecology.frond(_surface,tip-_body.position,angle,size*.78,size*.55,green.lightened(.07))

func _deadwood(x: float, z: float, size: float, fallen: bool) -> void:
	var p := _ground(x,z)
	var kind := 13 if fallen else 16
	var grove = _valley.flora
	var mesh: Mesh = grove.fallen[kind][1] if grove.fallen.has(kind) else grove.herbs[kind]
	_place(mesh,p-_body.position,size)
	_foot(p,(1.27 if fallen else .44)*size,.4*size)
	_solid(p,Vector3(2.35 if fallen else .47,.38,.44)*size)

func _tree(x: float, z: float, species: int, size: float) -> void:
	var p := _ground(x,z)
	stems.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),p))
	_place(_valley.flora.variants[species],p-_body.position,size)
	_small.append(_body.get_child(-1))
	if species >= 8:
		# Pruned fruit trees are less than half the height of a shade oak.
		_small[-1].set_instance_shader_parameter(&"cp16_tip",_small[-1].mesh.get_aabb().end.y)
	_foot(p,.69*size,.69*size)
	_solid(p,Vector3(.61,4.,.61)*size)

# Eight cutouts share the CP14 leaf sheet. Grow upwards from a common
# crown at soil level. Only shoots at the outside of a clump bear flowers.
func _fern(x: float, z: float, size: float, tone: int, bloom := "", bed := 0.) -> void:
	var p := _ground(x,z)+Vector3.UP*bed
	var shade: String = ["517629","698632","437945","537c35"][tone]
	var sun: String = ["88a836","a8b346","78a34a","95ae46"][tone]
	_plants.base = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),p-_body.position)
	_plants.rng.seed = roundi(x*103.)*9176+roundi(z*103.)*193
	if bed==0. and size>=1.2: _foot(p,.32*size,.33*size)
	for j in 12:
		var ray := Vector3.BACK.rotated(Vector3.UP,j*2.4+tone)
		var low := j<6
		var tilt := _plants.rng.randf_range(.32,.73) if low else _plants.rng.randf_range(.78,1.4)
		var leaf := 4 if (low and j%2==0) or tone==2 else (0 if j%2 else 5)
		_plants._card(ray*(1.8 if low else .41),ray,tilt,leaf,shade if low else sun)
	if not bloom.is_empty():
		for i in 3:
			var dir := Vector3.RIGHT.rotated(Vector3.UP,2.1*i+tone)
			var foot := dir*4.
			var height := 6.+i*1.7
			_piece(p+(foot+Vector3.UP*height*.46)*Garden.PX*size,Vector3(.7,height*1.06,.7)*Garden.PX*size,Color("60752d"),Color("a1b248"))
			_plants._card(foot+Vector3.UP*(height-1.),dir,.56,6,bloom)

# Broken end grain and curled bark fragments against the roots. Each
# sliver sits just inside its own ground sample, even near a trail edge.
func _litter(x: float, z: float, axis: int) -> void:
	var cut := Basis(Vector3.UP,axis*PI*.5)
	for chip in [Vector3(0,.26,0),Vector3(.24,.12,-.17),Vector3(.48,.19,-.22),Vector3(.88,.08,.08)]:
		var at := cut*Vector3(chip.x,0.,chip.z)
		var p := _ground(x+at.x,z+at.z)
		var span := (cut*Vector3(chip.y,.046,chip.y*.49)).abs()
		var top := Color("b17c43") if chip.y>.2 else Color("966635")
		_piece(p+Vector3.UP*.008,span,Color("573b28"),top)

func _pine() -> void:
	# A short broken ridge under the pines, with a cleft toward Jade.
	_ledge(-315.75,-342.75,2.,1.5,1.,0)
	_ledge(-314.25,-342.25,1.,1.5,.5,2)
	_scatter(-313.26,-341.82,.86)
	_fern(-316.93,-342.5,1.54,2)
	_fern(-316.76,-341.25,1.4,0)
	_fern(-315.75,-341.63,1.3,2)
	_fern(-314.97,-342.15,.66,1,"",.54)
	_fern(-313.92,-341.31,1.01,3,"d9bc54")
	# Three surveyed pines, between the trail and the ridge.
	_fern(-317.11,-340.32,1.18,1)
	_fern(-318.28,-337.99,1.43,2)
	_fern(-317.97,-338.7,.84,0)
	_fern(-315.8,-335.26,1.31,2)
	_fern(-315.,-335.64,1.32,0)
	_scatter(-315.28,-335.,.45)
	_litter(-315.26,-335.,0)
	_litter(-318.18,-337.69,3)
	# A cut on the uphill side, away from the stairs and their footings.
	_ledge(-314.75,-350.,1.5,1.,.5,2)
	_fern(-315.96,-350.39,1.22,0)
	_fern(-315.41,-351.38,1.58,2)
	_fern(-314.23,-350.94,.95,1)
	_scatter(-313.61,-349.63,.92)
	_deadwood(-302.77,-350.78,1.32,true)
	_fern(-301.17,-351.38,1.58,2)
	_fern(-302.39,-351.55,1.36,1)
	_fern(-302.31,-350.32,.87,2)
	_fern(-303.93,-350.16,1.17,0)
	_fern(-301.27,-350.21,.89,3,"e7bd53")
	_litter(-302.77,-350.25,0)
	_litter(-301.05,-350.75,3)
	_scatter(-301.93,-349.92,.61)
	_scatter(-303.22,-349.35,.49,-1)
	_deadwood(-308.31,-339.35,1.45,false)
	_fern(-308.97,-339.14,1.37,2)
	_fern(-309.81,-338.44,1.04,0)
	_fern(-308.15,-338.75,.98,1)
	_litter(-308.02,-338.75,0)
	_litter(-308.81,-339.62,1)
	_scatter(-307.53,-339.09,.51)

func _pond() -> void:
	# Broken shale at the waterline. Don't touch the bridge or the dry
	# gravel handoff to the club. Sedge sits slightly above the mud.
	_ledge(-297.,361.25,2.,1.5,1.,2,true)
	_ledge(-298.75,361.75,1.5,1.5,.5,0)
	_ledge(-296.25,362.5,1.5,1.,.5,1)
	_ledge(-295.25,361.5,1.5,1.,.5,2)
	_scatter(-294.08,361.61,1.04)
	_scatter(-297.56,363.04,.92,-1)
	_laurel(-296.74,359.9,1.15,2)
	_laurel(-297.79,359.38,1.59,0)
	_laurel(-296.32,357.14,1.13,3)
	_laurel(-298.22,357.83,1.52,2)
	_laurel(-299.34,358.55,.97,0)
	_scatter(-295.44,355.96,1.)
	# Club-side thicket frames the window. Leave the stair and fishing
	# approach open, and preserve the wildflowers by the near fork.
	_tree(-281.74,343.62,3,.72)
	_laurel(-281.19,344.16,1.12,0)
	_laurel(-282.73,344.55,1.53,2)
	_laurel(-284.61,347.12,1.13,2)
	_laurel(-283.59,347.62,1.37,0)
	_laurel(-282.44,347.3,.82,1)
	_scatter(-283.12,348.43,.64)
	_ledge(-282.,357.5,1.,1.,.5,0)
	_scatter(-281.18,357.73,.75)
	_laurel(-280.75,357.13,.75,1)

# Retain a small clearing at the head of each tumble of stones. Leave
# the scattered tail among the grass blades.
func _scree(x: float, z: float, size: float, direction := 1) -> void:
	_foot(_ground(x+.18*size*direction,z),.57*size,.45*size)
	_scatter(x,z,size,direction)

# A few loose fieldstones in the turf. Even the largest sits less than
# .23 m above the soil. Only tree trunks require a new collision shape.
func _fieldstone(x: float, z: float, width: float, moss := false) -> void:
	var p := _ground(x,z)
	var cap := Color("80814e") if moss else Color("b1a181")
	_foot(p,.49*width,.34*width)
	Ecology.stone(_stone,p-_body.position,Vector3(width,.47*width,.68*width),Color("786853"),cap)

# South of the SF-12 fence at z=-113. The machine apron and both bays
# stay north of it. Leave a continuous walk between the old windbreak at
# (356.5,-102.5) and the worn path bending SE to the farmhouse.
func _holloway(copse: int) -> void:
	# The bramble stops short of the pump handle and the two steps at
	# the tank. Low pale heads pick up the fence against the shed shadow.
	_laurel(361.31,-111.99,1.12,1)
	_fern(360.16,-111.38,1.07,2)
	_fern(362.58,-111.97,1.34,0,"f6e5ab")
	_fieldstone(363.61,-111.69,.78,true)
	_scatter(364.22,-111.86,.56)
	_fern(372.82,-111.83,1.15,3,"dbac43")
	_fern(373.56,-112.31,.89,2)
	# The existing light-barked tree has no understory at its base.
	_fern(356.76,-101.62,1.16,2)
	_fern(355.41,-102.21,1.25,0,"e6c977")
	_fern(357.65,-102.41,.91,3)
	_litter(356.94,-102.03,0)
	if copse == 1:
		# One mature oak anchors the east end. Keep the whole crown
		# south of the trough and clear of the north-south crop track.
		_tree(375.03,-100.19,3,1.03)
		_laurel(375.94,-101.66,1.19,3)
		_fern(374.24,-101.42,1.33,2)
		_fern(373.61,-100.33,1.38,0,"f6d976")
		_fern(373.03,-101.25,.91,3)
		_fern(375.34,-99.03,1.17,2)
		_fieldstone(376.36,-100.23,.91,true)
		_fieldstone(377.14,-100.52,.54)
		_litter(375.76,-99.54,3)
		_scree(376.64,-99.45,.62)
		# Unequal drifts of butter-yellow flowers, one on either side
		# of the grazed strip. The middle remains open down to the soil.
		_fern(361.24,-99.69,1.41,1,"ecb731")
		_fern(362.18,-99.44,1.11,0,"ffd966")
		_fern(360.59,-100.44,.92,3)
		_fern(364.27,-92.25,1.29,0,"fff0ba")
		_fern(363.44,-91.83,.84,1,"e6c351")
		return

	# A lighter windbreak and a retained cider apple on the western
	# shoulder, toward the H10 orchard. Keep its low limbs off the trail.
	_tree(375.91,-101.47,4,.78)
	_fern(374.82,-101.27,1.27,2)
	_fern(375.68,-102.45,1.02,3,"e1b45a")
	_fieldstone(376.98,-101.35,.84)
	_litter(375.94,-100.58,0)
	_laurel(373.41,-102.06,1.34,0)
	_fern(372.15,-101.74,1.12,0,"f9e6b3")
	_fern(373.28,-100.77,1.23,1,"efb55d")
	_tree(356.31,-90.44,8,1.17)
	_fern(355.04,-90.93,1.13,2)
	_fern(355.49,-91.76,1.18,0,"fff1c9")
	_fieldstone(357.05,-91.51,.68,true)
	_scree(357.76,-91.64,.42)
	_litter(355.84,-89.52,2)
	for fruit: Vector3 in [Vector3(357.46,.18,-90.11),Vector3(357.99,.15,-90.53),Vector3(355.28,.16,-89.92)]:
		var at := _ground(fruit.x,fruit.z)
		var span:float = fruit.y
		_piece(at+Vector3.UP*span*.36,Vector3.ONE*span,Color("9f3522"),Color("de5c27"))
		_foot(at,.15,.15)
	_fern(367.75,-92.89,1.21,0,"f6e5ba")
	_fern(368.54,-93.37,.91,3,"efd297")
	_fern(369.33,-93.17,1.1,1)

func _meadow() -> void:
	_tree(122.54,288.61,3,.92)
	_tree(118.12,288.94,2,.66)
	_fern(120.26,288.13,1.42,0)
	_fern(122.86,287.44,1.16,1)
	_fern(119.24,286.95,1.13,3)
	_fern(121.66,288.39,1.52,2)
	_fern(122.94,288.98,1.32,2)
	_scree(123.05,289.42,.73)
	# West of the hollow the shelf runs low, beneath the shade line.
	_ledge(121.5,282.,3.,1.5,.5,0)
	_ledge(122.25,280.75,1.5,1.,1.,2)
	_fern(121.83,279.61,1.35,0)
	_fern(123.56,282.18,1.42,2)
	_fern(124.44,282.43,1.14,1)
	_fern(122.31,282.17,.8,2,"",.5)
	_fern(123.4,283.49,1.2,1)
	_fern(120.45,282.48,1.08,3,"",.5)
	_scree(124.71,281.52,.89)
	_scree(122.52,283.38,.91,-1)
	_scree(124.74,283.16,.6)
	# A narrow, fractured summit flanked by successively lower treads.
	# The soil itself drops half a block just east of the final ledge.
	_ledge(131.25,277.25,1.5,1.5,1.5,2)
	_ledge(132.75,277.5,1.5,1.,1.,0)
	_ledge(132.,278.5,2.,1.,.5,2)
	_fern(130.04,277.57,1.61,2)
	_fern(130.41,278.54,1.13,3,"f4e7a4")
	_fern(132.62,278.52,.76,0,"",.5)
	_fern(133.34,277.9,.58,1,"",.54)
	_fern(132.45,276.46,1.54,0)
	_fern(134.11,277.55,1.34,1)
	_fern(133.59,278.45,1.5,2)
	_scree(133.74,279.8,1.07)
	_scree(132.37,279.45,.87,-1)
	_scree(131.18,280.33,.57,-1)
	_scree(130.01,278.82,.71,-1)
	# A near bank of wildflowers at the eastern end of the hollow.
	_fern(137.68,286.75,1.58,2)
	_fern(138.59,286.36,1.22,1,"f0c447")
	_fern(138.29,287.77,1.32,3,"ffebbd")
	_fern(137.35,287.75,.86,0)
	_fern(139.48,286.17,1.08,3)
	_fern(139.18,285.36,.94,1,"ebc743")
	_scree(137.44,285.75,.83,-1)
	_scree(139.14,287.13,.57)
	_scree(138.1,285.27,.45,-1)
