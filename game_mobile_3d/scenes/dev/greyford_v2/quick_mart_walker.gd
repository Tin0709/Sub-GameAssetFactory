extends Node3D
## A closed walking circuit in the level Quick Mart parking lot. One cycle
## is two steps. Plant each foot at a fixed world point, even on a bend.
const Model := preload("res://scenes/dev/greyford_v2/walker_model.gd")
const ROUTES := [
	# Centre XZ, radius, starting angle, metres per cycle, metres per second
	[13.85,6.58,1.42,-.55,1.04,1.04],
	[20.65,5.68,1.50,2.05,1.13,.92],
	[17.58,10.06,1.32,3.55,1.18,1.51]]
var hips := Node3D.new()
var chest:Node3D
var head:Node3D
var arms := []
var legs := []
var kind:int
var center:Vector3
var radius:float
var stride:float
var speed:float
var direction:float
var angle:float
var phase:float
var clock:=0.
var size_factor:float

func setup(variant:int) -> void:
	kind = variant
	name = ["Clerk","RoadCrew","Hood"][kind]
	var path:Array = ROUTES[kind]
	center = Vector3(path[0],.004,path[1])
	radius = path[2]
	angle = path[3]
	stride = path[4]
	speed = path[5]
	direction = -1. if kind==1 else 1.
	phase = [.15,.51,.82][kind]
	size_factor = [1.,1.065,.96][kind]
	scale = Vector3.ONE*size_factor
	add_child(hips)
	var model := Model.new(kind)
	chest = model.torso(hips)
	head = model.face(chest)
	for s in [-1,1]:
		arms.append(model.arm(chest,s))
		legs.append(model.leg(hips,s))
	advance(0.)

func _process(dt:float) -> void:
	if visible: advance(dt)

func advance(dt:float) -> void:
	clock += dt
	# Slow briefly on the loaded side, then push off with the other leg.
	var drag:float = [.13,.23,.08][kind]
	var distance := dt*speed*(1.-drag*cos(TAU*(phase-.32)))
	phase = fposmod(phase+distance/stride,1.)
	angle = wrapf(angle+direction*distance/radius,-PI,PI)
	position = center+Vector3(cos(angle),0,sin(angle))*radius
	rotation.y = -angle+(PI if direction<0. else 0.)
	var t := TAU*phase
	# Mira's BounceWalk catch and release, retimed by distance. The work
	# boots take more weight on one leg, the hoodie has a quicker rebound.
	var beat := 2.*t-.52
	var load := pow(.5+.5*cos(beat),1.22)
	var spring:float = [.113,.096,.122][kind]
	hips.position = Vector3(-.039*sin(t+.219),.761-spring*load-.007*sin(t),.007*cos(beat))
	for i in 2: _step(i,fposmod(phase+i*.5,1.))
	var lean:float = [.235,.305,.26][kind]
	var stagger := sin(clock*1.58+kind)
	var weight:float = [1.,1.22,.85][kind]
	chest.rotation = Vector3(lean+.065*cos(beat-.38)+.039*sin(t)*weight,-.14*cos(t-.313),-.077*sin(t+.57)*weight-drag*.37)
	head.rotation = Vector3(-lean+.07+.064*sin(beat-.82),.24*stagger+.11*cos(t),.083*sin(t-.92)+.089)
	for i in 2:
		var side := -1. if i==0 else 1.
		# Both arms reach forward. One long lateral sway per stride, two
		# smaller vertical impulses. Let the elbow and the heavy hand trail.
		var upper:Node3D = arms[i][0]
		var lower:Node3D = arms[i][1]
		var hand:Node3D = arms[i][2]
		var pulse := beat-.32*weight+side*.18
		var wave := cos(t-.46)*side
		upper.position.y = .327+.011*sin(pulse)-.013*wave
		upper.position.z = .017+.023*wave
		upper.rotation = Vector3(-PI*.5-lean+.118-.107*sin(pulse)/weight-.093*wave+side*.053,
			side*.066+.099*sin(t-.44)+.032*stagger,.041*side)
		lower.rotation = Vector3(-.182-.085*sin(pulse-.55*weight)-.048*side*cos(t-.82),-.036*side,.042*side)
		hand.rotation = Vector3(.48+.19*cos(pulse-.83*weight)+side*.093*sin(t-.9),-.085*side,.09*sin(t-.8))

# Signed offset along the path to a sole's planted location, in root space.
func _plant(offset:float, side:float) -> Vector3:
	var a := direction*offset/radius
	var r := radius/size_factor
	return Vector3(.098*side,0,0).rotated(Vector3.UP,-a) + Vector3(direction*r*(cos(a)-1.),0.,direction*r*sin(a))

func _step(i:int,u:float) -> void:
	var side := -1. if i==0 else 1.
	var old := (.25-u)*stride
	var s := clampf((u-.5)*2.,0.,1.)
	var transfer := smoothstep(0.,1.,s)
	var along_path := old+stride*transfer
	var foot := _plant(along_path,side)
	var lift := sin(PI*s)
	# Swing outside the stance leg instead of cutting across the curve.
	foot.x += side*.046*lift
	foot.y = .131+lift*(.144 if i==kind%2 else .097)
	var thigh:Node3D = legs[i][0]
	var shin:Node3D = legs[i][1]
	var boot:Node3D = legs[i][2]
	var delta := foot-hips.position-thigh.position
	var d := clampf(delta.length(),.10,.662)
	var down := delta.normalized()
	var along := (.322*.322-.34*.34+d*d)/(2.*d)
	var knee := down*along+Vector3.BACK.slide(down).normalized()*sqrt(maxf(0.,.322*.322-along*along))
	var upper := Basis(Quaternion(Vector3.DOWN,knee.normalized()))
	var lower := Basis(Quaternion(Vector3.DOWN,(delta-knee).normalized()))
	thigh.basis = upper
	shin.basis = upper.transposed()*lower
	var roll := .37*lift*cos(s*PI)
	boot.basis = lower.transposed()*Basis(Vector3.UP,-direction*along_path/radius)*Basis(Vector3.RIGHT,roll)
