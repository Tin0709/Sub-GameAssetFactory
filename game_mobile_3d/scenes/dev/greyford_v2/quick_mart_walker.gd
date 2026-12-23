extends Node3D
## Mira-sized, +Z forward. Travel is owned by the lab CharacterBody3D.
const Model := preload("res://scenes/dev/greyford_v2/walker_model.gd")
var hips := Node3D.new()
var chest: Node3D
var head: Node3D
var arms := []
var legs := []
var kind: int
var phase: float
var clock := 0.
var size_factor: float
var move := 0.
var run := 0.
var guard := 0.
var air := 0.
var compression := 0.
var down_speed := 0.
var plants := [Vector3.INF, Vector3.INF]
var mode := "idle"
var lead := 0
var swing := false
var pieces: Array[MeshInstance3D] = []

func setup(variant: int) -> void:
	kind = variant
	name = ["Clerk","RoadCrew","Hood"][kind]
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
	pieces.assign(find_children("*","MeshInstance3D",true,false))

func animate(dt: float, motion: Vector3, alert: bool, floor_contact: bool,
		attack_time: float, flinch: float, rise: float) -> void:
	clock += dt
	var speed := motion.slide(Vector3.UP).length()
	var moving := speed > .12 and floor_contact and attack_time < 0. and flinch < .01
	move = move_toward(move, float(moving), dt*8.)
	run = move_toward(run, smoothstep(1.55,2.85,speed) if moving else 0., dt*6.)
	guard = move_toward(guard,float(alert),dt*5.)
	if not floor_contact:
		down_speed = maxf(down_speed,-motion.y)
	else:
		compression = maxf(compression,clampf(down_speed*.17,0.,1.))
		down_speed = 0.
	compression = move_toward(compression,0.,dt*5.5)
	air = move_toward(air,float(not floor_contact),dt*8.)
	var attacking := attack_time >= 0.
	if attacking and not swing: lead = 1-lead
	swing = attacking
	mode = "idle"
	if moving: mode = "run" if run > .5 else "walk"
	elif alert: mode = "alert"
	if air > .3: mode = "fall"
	elif compression > .1: mode = "land"
	if rise > .02: mode = "rise"
	if swing: mode = "attack"
	if flinch > .01: mode = "stagger"
	# Sample the Lab notify clock, including its slower follow-through.
	var a := attack_time
	var wind := smoothstep(.0,.38,a)*(1.-smoothstep(.40,.56,a))
	var slash := smoothstep(.39,.57,a)*(1.-smoothstep(.66,.96,a))
	var drive := smoothstep(.43,.58,a)*(1.-smoothstep(.59,.84,a))
	var side_attack := 1. if lead == 1 else -1.
	var stride := lerpf(1.07,1.69,run)*size_factor
	if moving: phase = fposmod(phase+speed*dt/stride,1.)
	var t := TAU*phase
	var breath := sin(clock*2.57+kind*2.)
	var beat := 2.*t-.52
	var load := pow(.5+.5*cos(beat),1.22)
	var spring: float = [.102,.087,.111][kind]
	var bounce := (.043-(spring+.024*run)*load)*move
	var tilt: float = [.16,.23,.19][kind]
	var sway := sin(t+.20)*move
	var h := .714+bounce+.009*breath-.056*wind-.074*slash-.06*flinch-.155*rise-.13*compression+.023*air
	var push := .185*slash+.115*drive-.076*wind-.065*flinch
	hips.position = Vector3(-.036*sway+.034*side_attack*(wind-slash),h,push+.006*cos(beat))
	var lean := tilt+.10*run+.038*guard+.04*breath+.055*cos(beat-.38)*move
	lean += .27*slash-.18*wind-.43*flinch+.38*rise+.16*compression
	var twist := -.158*cos(t-.31)*move+side_attack*(.61*wind-.47*slash)+.25*flinch
	chest.rotation = Vector3(lean,twist,-.076*sway-.05+.12*side_attack*slash)
	head.rotation = Vector3(-lean*.69+.096+.052*sin(beat-.8)*move+.28*flinch+.16*rise,
		.24*sin(clock*1.56+kind)*(1.-guard)-.74*twist,.076*sin(t-.93)*move+.084)
	for i in 2:
		var side := -1. if i==0 else 1.
		var u := fposmod(phase+i*.5,1.)
		_step(i,u,stride,moving)
		# Loose, asymmetric hands. The shoulder on the support side swings
		# back while the opposite knee comes through. Wrist trails elbow.
		var upper:Node3D = arms[i][0]
		var lower:Node3D = arms[i][1]
		var hand:Node3D = arms[i][2]
		var wave := cos(t-.34)*side*move
		var lag := cos(t-.81)*side*move
		var lift := 1. if i==lead else 0.
		upper.position.y = .327+.012*sin(beat-.4)*move+.028*wind*lift
		upper.position.z = .011+.024*wave+.035*drive*lift
		var pitch := -lean+.045+.074*side-wave*(.41+.35*run)+.06*breath
		pitch += lift*(.77*wind-1.68*slash)+(1.-lift)*(-.52*wind+.76*slash)+.53*flinch
		upper.rotation = Vector3(pitch,side*(.08+.28*wind+.16*slash*lift),
			side*(.177+.086*run+.35*air+.45*wind*lift+.19*flinch))
		lower.rotation = Vector3(-.26-.65*run-.16*guard+.14*lag-.67*wind*lift+.34*drive*lift,
			-.06*side,-.068*side)
		hand.rotation = Vector3(.155+.15*sin(t-.97)*side*move+.058*breath-.25*wind,.04*side,.1*side)

func _step(i:int,u:float,stride:float,moving:bool) -> void:
	var side := -1. if i==0 else 1.
	var support := lerpf(.52,.366,run)
	var s := clampf((u-support)/(1.-support),0.,1.)
	var along := (.5*support-u+smoothstep(0.,1.,s))*stride/size_factor
	var lift := sin(PI*s)*move
	var foot := Vector3(side*(.117+.042*lift),.131+lift*(.108+.115*run),
		lerpf(.068*side,along,move))
	foot.z += air*side*.19
	foot.y += air*(.14+.06*side)
	# Anchor the stance boot through turns. Limit reach on abrupt reversals.
	if moving and move >= .99 and u < support:
		if not plants[i].is_finite(): plants[i] = to_global(foot)
		var lock := to_local(plants[i])
		lock.y = .131
		foot += (lock-foot).limit_length(.087)*(1.-smoothstep(support-.065,support,u))
	else:
		plants[i] = Vector3.INF
	var thigh:Node3D = legs[i][0]
	var shin:Node3D = legs[i][1]
	var boot:Node3D = legs[i][2]
	var delta := foot-hips.position-thigh.position
	var d := clampf(delta.length(),.10,.662)
	var down := delta.normalized()
	var along_leg := (.322*.322-.34*.34+d*d)/(2.*d)
	var knee := down*along_leg+Vector3.BACK.slide(down).normalized()*sqrt(maxf(0.,.322*.322-along_leg*along_leg))
	var upper := Basis(Quaternion(Vector3.DOWN,knee.normalized()))
	var lower := Basis(Quaternion(Vector3.DOWN,(delta-knee).normalized()))
	thigh.basis = upper
	shin.basis = upper.transposed()*lower
	boot.basis = lower.transposed()*Basis(Vector3.UP,.07*side)*Basis(Vector3.RIGHT,.46*lift*cos(s*PI)+.26*air)
