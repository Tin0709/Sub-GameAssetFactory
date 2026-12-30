extends RefCounted
## CP16 environment control. The three compositions use surveyed CP14 world
## coordinates, in metres. No changes to the survey, Flora RNG or catalog.
## UVs reuse the existing 16 px/m stone, broadleaf and fern conventions.
const Ecology = preload("../ecology.gd")
const ROCK := -.75
const LEAF := -.25
const SOLID := 0.
var footprints := PackedVector4Array() # x,z,half width,half depth; world space
var _layer: Node3D
var _small: Array[MeshInstance3D] = []
var _bodies: Array[StaticBody3D] = []
var _valley
var _body: StaticBody3D
var _surface: SurfaceTool
var _stone: SurfaceTool
var _box: Array

func build(w) -> void:
	if is_instance_valid(_layer) or not w.compact or w.mode != "World":
		return
	_valley = w.valley
	_layer = Node3D.new()
	_layer.name = "CP16GroundStudies"
	_layer.hide()
	# Inherit V / bare ground and the lifetime of the world, but keep
	# the geometry out of the procedural stand / streaming registries.
	_valley.flora.add_child(_layer)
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
func _ledge(x: float, z: float, width: float, depth: float, height: float, pattern: int) -> void:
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
		var tip := center+side+Vector3.UP*(height*.29)
		Ecology.stone(_stone,tip,Vector3(width*.36,height*.5,depth*.47),stone.darkened(.12),Color("617042"),-.12)
		for i in 3:
			var root := tip + Vector3.UP*(height*.26)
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
	_place(_valley.flora.variants[species],p-_body.position,size)
	_small.append(_body.get_child(-1))
	_foot(p,.69*size,.69*size)
	_solid(p,Vector3(.61,4.,.61)*size)

func _pine() -> void:
	# A short broken ridge under the pines, with a cleft toward Jade.
	_ledge(-315.75,-342.75,2.,1.5,1.,0)
	_ledge(-314.,-342.75,1.5,1.,.5,1)
	_ledge(-315.5,-341.5,1.5,1.,.5,2)
	_ledge(-313.5,-341.25,1.,1.,.5,0)
	_scatter(-312.68,-342.42,.85)
	_laurel(-316.93,-342.5,1.47,2)
	_laurel(-316.76,-341.25,1.21,1)
	# A cut on the uphill side, away from the stairs and their footings.
	_ledge(-314.75,-350.,1.5,1.,.5,2)
	_laurel(-315.96,-350.39,1.22,0)
	_laurel(-315.41,-351.38,1.58,2)
	_laurel(-314.23,-350.94,.95,1)
	_scatter(-313.61,-349.63,.92)
	_deadwood(-302.77,-350.78,1.32,true)
	_laurel(-301.17,-351.74,1.51,0)
	_laurel(-302.39,-351.55,.93,2)
	_ledge(-301.75,-349.5,1.5,1.,.5,3)
	_scatter(-303.22,-349.35,.87,-1)
	_deadwood(-308.31,-339.35,1.45,false)
	_laurel(-309.3,-339.32,.94,1)
	_laurel(-309.81,-338.44,1.24,0)
	_scatter(-307.39,-338.96,.68)

func _pond() -> void:
	# Broken shale at the waterline. Don't touch the bridge or the dry
	# gravel handoff to the club. Sedge sits slightly above the mud.
	_ledge(-297.,361.25,2.,1.5,1.,2)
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

func _meadow() -> void:
	# A lone hardwood where the contour bends. Two detached fragments
	# align with the natural half-step rather than filling the meadow.
	_tree(122.54,288.61,3,.92)
	_tree(118.12,288.94,2,.66)
	_laurel(120.26,288.13,1.42,0)
	_laurel(122.86,287.44,1.01,1)
	_laurel(119.24,286.95,1.13,3)
	_laurel(121.66,288.39,1.52,2)
	_laurel(121.48,289.55,1.04,0)
	_scatter(123.05,289.42,.92)
	_ledge(122.,282.,2.,2.,1.,3)
	_ledge(120.,281.,2.,2.,.5,1)
	_ledge(122.25,280.,2.5,2.,.5,2)
	_laurel(121.83,278.51,1.55,0)
	_ledge(123.75,282.25,1.5,1.5,.5,0)
	_ledge(123.,283.5,2.,1.,.5,1)
	_laurel(120.45,282.48,1.08,3)
	_scatter(125.11,281.52,.89)
	_ledge(132.,277.5,2.,1.,1.,0)
	_ledge(130.25,277.,1.5,2.,.5,2)
	_laurel(128.99,277.57,1.47,2)
	_laurel(130.47,278.79,.89,3)
	_ledge(132.5,278.5,1.,1.,.5,1)
	_ledge(133.75,278.75,1.5,1.5,.5,2)
	_laurel(132.82,276.53,1.75,0)
	_laurel(134.43,276.37,1.03,1)
	_laurel(135.18,277.82,.86,3)
	_scatter(134.5,279.92,1.1)
	_scatter(132.38,280.26,.67,-1)
	# A smaller outlier in the foreground gives the gap between banks
	# a direction, without a second tree or a wall of brush.
	_ledge(137.5,286.75,1.,1.5,.5,3)
	_laurel(138.59,286.36,1.25,1)
	_laurel(138.49,285.25,.98,0)
	_deadwood(139.49,286.82,1.22,false)
	_scatter(136.65,287.11,.86,-1)
