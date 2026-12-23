extends "res://scenes/dev/greyford_v2/mira_blade.gd"
## Mira's one-handed combat layer. Keys are timed from the controller's
## contact event, in seconds. Angles in degrees, wrist relative to the shoulder.
# time / blade yaw, elevation, chest yaw, load / wrist target (right = -X)
const CUTS := [
	[ # Outside draw, cross-body cut, open the trailing shoulder.
		[-.042,Vector4(-134,6,-24,.21),Vector3(-.34,.068,-.16)],
		[.001,Vector4(-96,-7,-10,.36),Vector3(-.38,.092,.08)],
		[.029,Vector4(-2,-12,46,1.12),Vector3(.043,-.04,.39)],
		[.074,Vector4(95,2,108,.78),Vector3(.367,.018,.112)],
		[.161,Vector4(111,5,105,.43),Vector3(.338,.0,.085)],
		[.29,Vector4(97,5,89,.34),Vector3(.31,.0,.125)]],
	[ # Return from the left, lift across the chest into the high guard.
		[-.054,Vector4(122,11,112,.32),Vector3(.32,.03,.04)],
		[.001,Vector4(73,7,76,.66),Vector3(.29,.015,.24)],
		[.029,Vector4(0,4,14,.82),Vector3(.085,.074,.38)],
		[.083,Vector4(-119,16,-42,.29),Vector3(-.35,.092,-.124)],
		[.137,Vector4(-146,18,-46,.17),Vector3(-.29,.123,-.219)]],
	[ # Wind back, pivot through one complete turn, then brake across the body.
		[-.069,Vector4(-151,21,-43,.25),Vector3(-.273,.13,-.241)],
		[.018,Vector4(-105,-1,-23,.70),Vector3(-.384,.042,-.088)],
		[.072,Vector4(-79,-11,7,.98),Vector3(-.369,-.035,.121)],
		[.146,Vector4(-76,1,10,.61),Vector3(-.375,.028,.126)],
		[.224,Vector4(-77,10,0,.20),Vector3(-.369,.068,.121)],
		[.30,Vector4(-48,4,26,.46),Vector3(-.26,.01,.285)],
		[.384,Vector4(66,-17,82,1.04),Vector3(.308,-.122,.184)],
		[.49,Vector4(68,-34,69,.70),Vector3(.213,-.167,.194)],
		[.63,Vector4(-29,-14,1,.08),Vector3(-.191,-.254,-.128)]],
	[ # Diving cut. Keep the sword lifted until a real floor contact.
		[-.093,Vector4(-139,31,-42,.11),Vector3(-.295,.199,-.189)],
		[-.054,Vector4(-116,56,-30,.23),Vector3(-.273,.249,.09)],
		[.0,Vector4(-1,-22,32,1.15),Vector3(.048,-.043,.382)],
		[.063,Vector4(6,-41,48,1.32),Vector3(.131,-.14,.32)],
		[.215,Vector4(9,-40,47,1.27),Vector3(.142,-.16,.309)],
		[.386,Vector4(22,-24,24,.27),Vector3(.017,-.171,.277)]]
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

