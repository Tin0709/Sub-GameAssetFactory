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
var jaw:Node3D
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
	center = Vector3(path[0],.022,path[1])
	radius = path[2]
	angle = path[3]
	stride = path[4]
	speed = path[5]
	direction = -1. if kind==1 else 1.
	phase = [.15,.51,.82][kind]
	size_factor = [1.,1.08,.94][kind]
	scale = Vector3.ONE*size_factor
	add_child(hips)
	var model := Model.new(kind)
	chest = model.torso(hips)
	head = model.face(chest)
	jaw = head.get_node("Jaw")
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
	var swing := sin(t)
	# Load the landing knee before springing up over the planted boot.
	var rise := -cos(2.*t-.56)
	var spring:float = [.044,.036,.051][kind]
	hips.position = Vector3(.026*cos(t),.629+spring*rise-.012*swing,0.)
	for i in 2: _step(i,fposmod(phase+i*.5,1.))
	# Fold on contact, then recover through the shoulders, head and loose jaw.
	chest.rotation = Vector3(.26-.088*rise+.04*swing,.21*swing,-.105*cos(t)-drag*.55)
	head.rotation = Vector3(-.24+.103*cos(2.*t-1.19),.29*sin(clock*1.7+kind)-.16*swing,.097*sin(t-.92)+.085)
	jaw.rotation.x = .18+.17*sin(2.*t-1.73)
	for i in 2:
		var side := -1. if i==0 else 1.
		var high:bool = i == kind%2
		var reach := -1.46 if high else -.86
		if kind==1 and not high: reach = -.38
		var wave := side*sin(t-.31)
		arms[i][0].rotation = Vector3(reach-.36*wave-.105*cos(2.*t-.93),-.11*side,side*(.11+.08*wave))
		arms[i][1].rotation = Vector3(-.47-.22*side*sin(t-.81)+.19*cos(2.*t-1.62),0.,-.12*side)

# Signed offset along the path to a sole's planted location, in root space.
func _plant(offset:float, side:float) -> Vector3:
	var a := direction*offset/radius
	var r := radius/size_factor
	return Vector3(.103*side,0,0).rotated(Vector3.UP,-a) + Vector3(direction*r*(cos(a)-1.),0.,direction*r*sin(a))

func _step(i:int,u:float) -> void:
	var side := -1. if i==0 else 1.
	var old := (.25-u)*stride
	var s := clampf((u-.5)*2.,0.,1.)
	var transfer := smoothstep(0.,1.,s)
	var foot := _plant(old,side).lerp(_plant(old+stride,side),transfer)
	var lift := sin(PI*s)
	# Swing outside the stance leg instead of cutting across the curve.
	foot.x += side*.046*lift
	foot.y = .095+lift*(.151 if i==kind%2 else .105)
	var thigh:Node3D = legs[i][0]
	var shin:Node3D = legs[i][1]
	var boot:Node3D = legs[i][2]
	var delta := foot-hips.position-thigh.position
	var d := clampf(delta.length(),.10,.636)
	var down := delta.normalized()
	var along := (.322*.322-.314*.314+d*d)/(2.*d)
	var knee := down*along+Vector3.BACK.slide(down).normalized()*sqrt(maxf(0.,.322*.322-along*along))
	var upper := Basis(Quaternion(Vector3.DOWN,knee.normalized()))
	var lower := Basis(Quaternion(Vector3.DOWN,(delta-knee).normalized()))
	thigh.basis = upper
	shin.basis = upper.transposed()*lower
	var roll := .37*lift*cos(s*PI)
	boot.basis = lower.transposed()*Basis(Vector3.UP,-direction*(old+stride*transfer)/radius)*Basis(Vector3.RIGHT,roll)
