extends "res://scenes/dev/greyford_v2/mira_blade.gd"
## Mira's one-handed combat layer. Keys are timed from the controller's
## contact event, in seconds. Angles in degrees, wrist relative to the shoulder.
# time / blade yaw, elevation, chest yaw, load / wrist target (right = -X)
const CUTS := [
	[ # Forehand, high on the right to low on the left
		[-.055,Vector4(-114,35,-46,.55),Vector3(-.34,.03,.13)],
		[.0,Vector4(-4,4,17,1),Vector3(.066,-.05,.4)],
		[.070,Vector4(92,-26,55,.57),Vector3(.29,-.18,.24)],
		[.18,Vector4(79,-24,39,.32),Vector3(.23,-.21,.27)]],
	[ # Backhand undercut
		[-.073,Vector4(114,-34,56,.84),Vector3(.28,-.18,.22)],
		[.0,Vector4(6,-2,15,1),Vector3(.07,-.12,.39)],
		[.079,Vector4(-92,32,-33,.37),Vector3(-.34,.02,.20)],
		[.132,Vector4(-106,42,-42,.25),Vector3(-.34,.07,.11)]],
	[ # A high windup into a long diagonal cleave
		[-.091,Vector4(-121,71,-41,.21),Vector3(-.22,.29,.12)],
		[-.051,Vector4(-51,69,-24,.49),Vector3(-.18,.27,.23)],
		[.0,Vector4(1,2,23,1.24),Vector3(.05,-.012,.404)],
		[.081,Vector4(52,-46,47,1.22),Vector3(.225,-.161,.243)],
		[.19,Vector4(60,-39,42,.94),Vector3(.204,-.195,.22)],
		[.37,Vector4(25,-26,18,.51),Vector3(.046,-.177,.317)],
		[.53,Vector4(-31,14,-7,.12),Vector3(-.172,-.116,.271)]],
	[ # Descending strike, held overhead until the landing signal
		[-.09,Vector4(-126,69,-27,.1),Vector3(-.26,.25,.12)],
		[.0,Vector4(-3,-6,21,1.19),Vector3(.048,-.02,.398)],
		[.075,Vector4(33,-48,41,1.14),Vector3(.13,-.17,.27)],
		[.226,Vector4(48,-42,32,.79),Vector3(.156,-.20,.239)],
		[.39,Vector4(-10,9,0,.27),Vector3(-.08,-.15,.29)]]
]

var rig: Skeleton3D
var upper: int
var lower: int
var hand: int
var left_arm: int
var left_elbow: int
var serial := -1
var strike := -1
var pose := Vector4.ZERO
var wrist := Vector3.ZERO
var entry := Vector4.ZERO
var entry_wrist := Vector3.ZERO
var contact := 0.0
var age := 0.0

var strength := 0.0
var guard_age := 0.0
var cutting := false
var leading := Vector3.ZERO

var old_sections := false
var old_buffer := 0.0
var was_visible := true

func setup(skeleton: Skeleton3D) -> void:
	rig = skeleton
	upper = rig.find_bone("Upper.R")
	lower = rig.find_bone("Lower.R")
	hand = rig.find_bone("Hand.R")
	left_arm = rig.find_bone("Upper.L")
	left_elbow = rig.find_bone("Lower.L")

func reset() -> void:
	clear()
	remove_target()
	serial = -1
	strike = -1
	guard_age = 0.
	strength = 0.
	cutting = false
	leading = Vector3.ZERO
	wrist = Vector3.ZERO
	pose = Vector4.ZERO

func equip(actor: CharacterBody3D, value: bool) -> void:
	visible = value
	reset()
	var combo = actor.combo
	combo.cancel()
	actor.effects.reset()
	if value:
		old_sections = combo.use_sabre_air_sections
		old_buffer = combo.native_tap_buffer_seconds
		was_visible = actor.effects.visible
		combo.use_sabre_air_sections = true
		combo.native_tap_buffer_seconds = .135
		actor.effects.hide()
	else:
		combo.use_sabre_air_sections = old_sections
		combo.native_tap_buffer_seconds = old_buffer
		actor.effects.visible = was_visible

func _sample(t: float, start: float) -> void:
	var prev := entry
	var prev_wrist := entry_wrist
	var earlier := start
	for key in CUTS[strike]:
		if t < key[0]:
			var u := clampf((t-earlier)/maxf(.001,key[0]-earlier),0.,1.)
			# Preserve speed through contact. The backswing and recovery ease out.
			var s := smoothstep(0.,1.,u)
			if key[0] == 0.: s = u*u*(2.-u)
			if earlier == 0.: s = 1.-(1.-u)*(1.-u)
			pose = prev.lerp(key[1],s)
			wrist = prev_wrist.lerp(key[2],s)
			return
		earlier = key[0]
		prev = key[1]
		prev_wrist = key[2]
	pose = prev
	wrist = prev_wrist

func animate(m, dt: float) -> Vector3:
	var combo = m.actor.combo
	var aerial: bool = combo.phase == &"air_attack"
	var active: bool = aerial or combo.phase == &"attack"
	var moving: float = m.moving
	var beat := float(sin(TAU * m.phase))
	var carry := Vector4(-28.,-24.,-5.,.0).lerp(Vector4(-40.,-15.+beat*9.,0.,0.),moving)
	var carry_hand := Vector3(-.131,-.29,.184).lerp(Vector3(-.166,-.21,.163+beat*.092),moving)
	guard_age = 1. if active else move_toward(guard_age,0.,dt*.79)
	var guard := smoothstep(0.,.65,guard_age) * (1.-moving*.65)
	carry = carry.lerp(Vector4(-21,26,-13,.36),guard)
	carry_hand = carry_hand.lerp(Vector3(-.084,-.19,.289),guard)
	carry.y += 2.7*sin(m.hand_time*3.1) + m.air*23.
	if not active:
		strength = move_toward(strength,0.,dt*5.4)
		pose = pose.lerp(carry,1.-strength)
		wrist = wrist.lerp(carry_hand,1.-strength)
		cutting = false
	else:
		if serial != combo.serial:
			serial = combo.serial
			strike = 3 if aerial else combo.index
			entry = pose if wrist != Vector3.ZERO else carry
			entry_wrist = wrist if wrist != Vector3.ZERO else carry_hand
			contact = combo.SABRE_AIR_DAMAGE if aerial else combo.windup_seconds_left() + combo.time/combo.playback_rate()
			if not aerial and combo.native_enabled:
				contact = float(combo.native_windows[strike].melee)/combo.playback_rate()
			age = 0.
			clear()
		strength = 1.
		var behind: float = m.actor.simulation_clock - m.actor.render_presenter.display_clock
		age = maxf(0.,combo.time/combo.playback_rate()-clampf(behind,0.,.033))
		var t := age-contact
		if aerial and not combo.air_landing_started:
			t = minf(t,-.09)
		_sample(t,-contact)
		var relax := smoothstep(.39,.65,t) if strike == 2 else smoothstep(.28,.52,t) if aerial else 0.
		pose = pose.lerp(carry,relax)
		wrist = wrist.lerp(carry_hand,relax)
		strength = 1.-relax
		cutting = t > -.055 and t < (.109 if strike>=2 else .086)
	var twist := deg_to_rad(pose.z)
	var lean := pose.w*.182
	m.add_turn(m.joints.Spine,lean*.63,0.,twist*.52)
	m.add_turn(m.joints.Chest,lean*.37,.035*strength,twist*.48)
	m.add_turn(m.joints.Head,-lean*.74,0.,-twist*.81)
	m.add_turn(m.joints.Bag,-lean*.36,0.,-twist*.23)
	m.add_turn(m.joints.Tips,-lean*.37,0.,-twist*.35)
	var balance := maxf(strength,guard*.78)
	_turn_arm(left_arm,Vector3(.18+twist*.61,-.37-.26*pose.w,.1),balance)
	_turn_arm(left_elbow,Vector3(-1.03+twist*.42,.01,-.19),balance)
	var grounded := (1.-moving)*(1.-float(m.air))
	leading = Vector3(-.03*twist,-.095*pose.w,.103*pose.w)*grounded
	return leading

func _turn_arm(id: int, radians: Vector3, amount: float) -> void:
	rig.set_bone_pose_rotation(id,rig.get_bone_pose_rotation(id).slerp(Quaternion.from_euler(radians),amount))

# Solve the two arm links against the grip target without stretching the rig.
func place(dt: float) -> void:
	var shoulder := rig.get_bone_global_pose(upper)
	var elbow := rig.get_bone_global_pose(lower)
	var palm := rig.get_bone_global_pose(hand)
	var a := elbow.origin - shoulder.origin
	var b := palm.origin - elbow.origin
	var d := clampf(wrist.length(),.092,a.length()+b.length()-.0003)
	var axis := wrist.normalized()
	var pole := Vector3(-.95,-.84,-.55).slide(axis).normalized()
	var k := (a.length_squared()-b.length_squared()+d*d)/(2.*d)
	var bend := axis*k+pole*sqrt(maxf(.0,a.length_squared()-k*k))
	var upper_basis := Basis(Quaternion(a.normalized(),bend.normalized()))*shoulder.basis
	var lower_basis := Basis(Quaternion(b.normalized(),(axis*d-bend).normalized()))*elbow.basis
	var chest := rig.get_bone_global_pose(rig.get_bone_parent(upper))
	rig.set_bone_pose_rotation(upper,(chest.basis.inverse()*upper_basis).get_rotation_quaternion())
	rig.set_bone_pose_rotation(lower,(upper_basis.inverse()*lower_basis).get_rotation_quaternion())
	# Leave clearance for the knuckles and the point during a deep catch.
	var height := shoulder.origin.y + axis.y*d
	var pitch := maxf(deg_to_rad(pose.y),asin(clampf((.125-height)/TIP,-1.,0.)))
	var blade := Basis(Vector3.UP,deg_to_rad(pose.x))*Basis(Vector3.RIGHT,-pitch)
	var grip := blade * Basis(Vector3.BACK,deg_to_rad(-17.))
	var fist := grip * rig.get_bone_global_rest(hand).basis
	rig.set_bone_pose_rotation(hand,(lower_basis.inverse()*fist).get_rotation_quaternion())
	var socket := rig.get_bone_global_pose(hand)*Vector3(-.017,-.006,-.076)
	steel.global_transform = rig.global_transform * Transform3D(blade,socket)
	sweep(dt,cutting,serial,strike)

