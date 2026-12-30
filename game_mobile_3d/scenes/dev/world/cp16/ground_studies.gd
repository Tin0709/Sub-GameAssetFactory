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
var _bodies: Array[StaticBody3D] = []
var _valley
var _body: StaticBody3D
var _surface: SurfaceTool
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
	_surface.set_material(_valley.flora.mat)

func _finish() -> void:
	_surface.index()
	_place(_surface.commit(), Vector3.ZERO, 1.)

func _place(mesh: Mesh, offset: Vector3, size: float, turn := 0) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.transform = Transform3D(Basis(Vector3.UP, turn*PI*.5).scaled(Vector3.ONE*size), offset)
	instance.visibility_range_end = 125.
	instance.visibility_range_end_margin = 6.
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

# Split sandstone. Ground steps stay at half or whole metres. A thinner
# overhanging cap, darker bed and tufts of lichen break up straight seams.
func _ledge(x: float, z: float, width: float, depth: float, height: float, pattern: int) -> void:
	var p := _ground(x,z)
	var upper := Color(["a6a79a","a29e8e","949e94","b3b19a"][pattern%4])
	var side := Color(["777874","817970","707975","878273"][pattern%4])
	var lip := .1875 if height <= .5 else .3125
	var shift := .0625 if pattern%2 else -.0625
	var y := p.y+height
	_foot(p, width*.5+.12, depth*.5+.12)
	_solid(p,Vector3(width-.09,height,depth-.09))
	_piece(p+Vector3(0,(height-lip-.125)*.5,0),Vector3(width-.075,height-lip+.125,depth-.075),side,side,ROCK)
	_piece(Vector3(x+shift,y-.5*lip,z),Vector3(width,lip,depth),side.lightened(.09),upper,ROCK)
	var tip := Vector3(x+width*.26,y,z+depth*.25)
	if pattern%3 != 1:
		_piece(tip+Vector3(0,.027,0),Vector3(width*.39,.056,depth*.47),Color("68743d"),Color("84944d"))
		_piece(tip+Vector3(-width*.19,.02,-depth*.1),Vector3(.25,.043,.25),Color("798444"),Color("93a952"))
	if pattern%2 == 0 and height >= 1.:
		_piece(Vector3(x-width*.28,y-lip-.08,z+depth*.5),Vector3(.375,.13,.106),side,upper,ROCK)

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
	var green := Color(["587633","66823a","496e3d","778c3b"][variant%4])
	var rise := size * [1.,.77,1.28,.67][variant%4] as float
	var shift := .19 if variant%2 else -.19
	_foot(p,.6*size,.49*size)
	_piece(p+Vector3.UP*.22*rise,Vector3(.18*size,.5*rise,.16*size),Color("59432a"),Color("725432"))
	for tier in [Vector4(.02,.32,0,.85),Vector4(shift,.61,-.08,.68),Vector4(-shift*1.8,.42,.18,.53),Vector4(shift*.82,.79,.05,.42)]:
		var crown := p+Vector3(tier.x*size,tier.y*rise,tier.z*size)
		var tint := green.lightened((tier.y-.32)*.24)
		_piece(crown,Vector3(tier.w*size,.45*rise,tier.w*.88*size),tint.darkened(.1),tint,LEAF)
	for i in 4:
		var angle := i*PI*.5 + variant*.3
		var tip := p + Vector3(-sin(angle)*.15*size,(.72+.10*(i%2))*rise,cos(angle)*.15*size)
		Ecology.frond(_surface,tip-_body.position,angle,size*.71,size*.49,green.lightened(.16))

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
	_scatter(-313.61,-349.63,.92)
	_deadwood(-302.77,-350.78,1.32,true)
	_laurel(-301.17,-351.74,1.51,0)
	_laurel(-302.39,-351.55,.93,2)
	_ledge(-301.75,-349.5,1.5,1.,.5,3)
	_scatter(-303.22,-349.35,.87,-1)
	_deadwood(-308.31,-339.35,1.45,false)
	_laurel(-309.3,-339.32,.94,1)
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
	_scatter(-295.44,355.96,1.)
	# Club-side thicket frames the window. Leave the stair and fishing
	# approach open, and preserve the wildflowers by the near fork.
	_tree(-281.74,343.62,3,.72)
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
	_tree(122.54,288.61,4,.81)
	_laurel(121.66,288.39,1.52,2)
	_laurel(121.48,289.55,1.04,0)
	_scatter(123.05,289.42,.92)
	_ledge(122.,282.,2.,2.,1.,3)
	_ledge(123.75,282.25,1.5,1.5,.5,0)
	_ledge(123.,283.5,2.,1.,.5,1)
	_laurel(120.74,281.82,1.08,3)
	_scatter(124.93,282.41,1.05)
	_ledge(132.,277.5,2.,1.,1.,0)
	_ledge(132.5,278.5,1.,1.,.5,1)
	_ledge(133.75,278.75,1.5,1.5,.5,2)
	_laurel(132.82,276.53,1.75,0)
	_laurel(134.36,277.51,1.03,1)
	_laurel(135.18,277.82,.86,3)
	_scatter(134.5,279.92,1.1)
	_scatter(132.38,280.26,.67,-1)
	# A smaller outlier in the foreground gives the gap between banks
	# a direction, without a second tree or a wall of brush.
	_ledge(137.5,286.75,1.,1.5,.5,3)
	_laurel(138.34,286.36,1.25,1)
	_scatter(136.65,287.11,.86,-1)
