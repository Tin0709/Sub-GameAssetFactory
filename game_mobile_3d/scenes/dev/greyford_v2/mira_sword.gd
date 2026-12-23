extends "res://scenes/dev/greyford_v2/mira_blade.gd"
## Mira's one-handed combat layer. Keys are timed from the controller's
## contact event, in seconds. Angles in degrees, wrist relative to the shoulder.
# time / blade yaw, elevation, chest yaw, load / wrist target (right = -X)
const CUTS := [
	[ # Outside draw, cross-body cut, open the trailing shoulder.
		[-.052,Vector4(-133,29,-29,.21),Vector3(-.296,-.177,-.078)],
		[-.022,Vector4(-95,18,-9,.53),Vector3(-.314,-.134,.148)],
		[.009,Vector4(0,17,46,1.12),Vector3(-.021,-.15,.351)],
		[.052,Vector4(103,7,106,.78),Vector3(.345,-.122,.126)],
		[.161,Vector4(138,-2,105,.43),Vector3(.313,-.085,.072)],
		[.29,Vector4(144,0,94,.34),Vector3(.283,-.103,.081)]],
	[ # Return from the left, lift across the chest into the high guard.
		[-.049,Vector4(155,1,108,.32),Vector3(.32,.03,-.04)],
		[-.015,Vector4(104,5,76,.66),Vector3(.29,.015,.24)],
		[.014,Vector4(4,17,14,.82),Vector3(.085,.074,.38)],
		[.061,Vector4(-124,8,-42,.29),Vector3(-.35,.092,-.124)],
		[.137,Vector4(-173,3,-48,.17),Vector3(-.15,.111,-.36)]],
	[ # Wind back, pivot through one complete turn, then brake across the body.
		[-.081,Vector4(-168,23,-45,.25),Vector3(-.173,.13,-.341)],
		[.012,Vector4(-108,-8,-23,.70),Vector3(-.384,.042,-.088)],
		[.069,Vector4(-66,-6,7,.98),Vector3(-.369,-.035,.121)],
		[.146,Vector4(-73,15,10,.61),Vector3(-.325,.028,.156)],
		[.224,Vector4(-87,19,0,.20),Vector3(-.24,.068,.171)],
		[.30,Vector4(-48,4,26,.46),Vector3(-.26,.01,.285)],
		[.384,Vector4(66,-17,82,1.04),Vector3(.308,-.122,.184)],
		[.49,Vector4(68,-34,69,.70),Vector3(.213,-.167,.194)],
		[.63,Vector4(-29,-14,1,.08),Vector3(-.191,-.254,-.128)]],
	[ # Diving cut. Keep the sword lifted until a real floor contact.
		[-.093,Vector4(-139,31,-42,.11),Vector3(-.295,.199,-.189)],
		[-.054,Vector4(-116,56,-30,.23),Vector3(-.273,.249,.09)],
		[.0,Vector4(-1,-10,32,1.02),Vector3(.048,.061,.382)],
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
var carry_weight := 0.
var pace := 0.
var point_pace := 0.
var entry := Vector4.ZERO
var entry_wrist := Vector3.ZERO
var return_time := 1.
var return_pose := Vector4.ZERO
var return_wrist := Vector3.ZERO
var upper_bind: Basis
var lower_bind: Basis
var contact := 0.0
var age := 0.0

var strength := 0.0
var guard_age := 0.0
var cutting := false
var pivot_angle := 0.
var spin := 0.
var plant_weight := 0.
var left_toe := Vector3.ZERO
const TURN_CENTER := Vector3(.076,0.,.052)
const TURN_START := .128
const TURN_END := .403
var turn_time := -1.
var draw := 0.
var trail_gate := Vector2.ZERO

var old_sections := false
var old_buffer := 0.0
var was_visible := true

func setup(skeleton: Skeleton3D, soles: Dictionary) -> void:
	rig = skeleton
	var ankle := rig.find_bone("Foot.L")
	var rest := rig.get_bone_global_rest(ankle)
	left_toe = Vector3(0.,-rest.origin.y,0.)
	for v: Vector3 in soles[ankle]:
		left_toe.z = maxf(left_toe.z,(rest.basis*v).z)
	upper = rig.find_bone("Upper.R")
	lower = rig.find_bone("Lower.R")
	hand = rig.find_bone("Hand.R")
	upper_bind = _bind_frame(upper,lower)
	lower_bind = _bind_frame(lower,hand)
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
	pivot_angle = 0.
	spin = 0.
	plant_weight = 0.
	turn_time = -1.
	draw = 0.
	wrist = Vector3.ZERO
	carry_weight = 0.
	pace = 0.
	point_pace = 0.
	return_time = 1.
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
		combo.native_tap_buffer_seconds = .16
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
			if strike < 2:
				var middle: float = CUTS[strike][2][0]
				if key[0] == middle: s = u*u*(1.68-u*.68)
				if earlier == middle: s = 1.-pow(1.-u,1.82)
				if key[0] == CUTS[strike][1][0]: s = u*u
			elif strike == 3:
				if key[0] == 0.: s = u*u*(2.-u)
				if earlier == 0.: s = 1.-(1.-u)*(1.-u)
			pose = prev.lerp(key[1],s)
			# Lead with the elbow. The point takes an extra beat to catch up.
			var arm_s := s
			if strike == 0 and key[0] == CUTS[0][1][0]:
				arm_s = u*u*(1.65-.65*u)
			elif strike == 0 and key[0] == CUTS[0][2][0]:
				arm_s = u*(.78+.22*u)
			wrist = prev_wrist.slerp(key[2],arm_s)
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
	# Raise the hand first, then let the point follow as the stride opens.
	# On braking the hand drops back to the hip ahead of the blade.
	pace = lerpf(pace,smoothstep(.0,1.,m.running)*moving,1.-exp(-dt*11.))
	point_pace = lerpf(point_pace,pace,1.-exp(-dt*15.))
	var stride := TAU*float(m.phase)
	var carry := Vector4(-33.,-29.,-8.,.0).lerp(Vector4(-24.,-26.,-5.,0.),moving)
	carry = carry.lerp(Vector4(-20.,27.,-6.,0.),lerpf(point_pace,pace,.33))
	var carry_hand := Vector3(-.145,-.324,-.066).lerp(Vector3(-.14,-.33,-.031),moving)
	carry_hand = carry_hand.lerp(Vector3(-.135,-.241,.118),pace)
	carry_hand.x -= .007*cos(stride-.3)*pace
	carry_hand.z += (.015-.005*pace)*sin(stride-.43)*moving
	carry_hand.y += .009*sin(2.*stride-.78)*moving+.009*sin(stride-1.1)*pace
	carry.x += (1.4+1.35*pace)*sin(stride-.76)*moving
	carry.y += lerpf(1.45*sin(2.*stride-1.18),2.1*sin(2.*stride+.62)+1.3*sin(stride-1.4),pace)*moving
	guard_age = 1. if active else move_toward(guard_age,0.,dt*.79)
	var guard := smoothstep(0.,.65,guard_age) * (1.-moving*.65)
	carry = carry.lerp(Vector4(-31,4,-9,.22),guard)
	carry_hand = carry_hand.lerp(Vector3(-.145,-.273,.04),guard)
	carry.y += 1.7*sin(m.hand_time*3.1)*(1.-moving) + m.air*30.
	if not active:
		var ease := 1.-exp(-dt*27.)
		if wrist == Vector3.ZERO: ease = 1.
		if return_time < .30:
			# When the chain ends, let the elbow drop before opening the
			# arm. Pass in front of the ribs on the way back to guard.
			return_time += dt
			var u := smoothstep(.0,.30,return_time)
			var mid := Vector3(.02 if strike == 0 else -.203,-.215,.226)
			wrist = return_wrist.slerp(mid,u).slerp(mid.slerp(carry_hand,u),u)
			pose = return_pose.lerp(carry,u)
			pose.y -= 17.*sin(PI*u)
			strength = 1.-u
		else:
			strength = move_toward(strength,0.,dt*5.4)
			pose = pose.lerp(carry,ease)
			wrist = wrist.lerp(carry_hand,ease)
		spin = lerp_angle(spin,0.,ease)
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
			spin = 0.
			trail_gate = Vector2(contact-.04,contact+.11)
			if not aerial and combo.native_enabled:
				var window: Array = combo.native_windows[strike].trail_window
				trail_gate = Vector2(window[0],window[1])/combo.playback_rate()
			clear()
		# Effect clock resets independently on equip. Use the same fractional
		# physics tick as Mira's heading, even after a travel or skin change.
		var behind: float = (1.-m.actor.render_presenter.render_alpha)/Engine.physics_ticks_per_second
		age = maxf(0.,combo.time/combo.playback_rate()-behind)
		var t := age-contact
		if aerial and not combo.air_landing_started:
			t = minf(t,-.09)
		_sample(t,-contact)
		var relax := smoothstep(.52,.66,t) if strike == 2 else smoothstep(.31,.52,t) if aerial else 0.
		pose = pose.lerp(carry,relax)
		wrist = wrist.lerp(carry_hand,relax)
		if strike < 2:
			return_pose = pose
			return_wrist = wrist
			return_time = 0.
		else:
			return_time = 1.
		strength = 1.-relax
		if strike == 0:
			strength *= smoothstep(0.,.046,age)
		cutting = age >= trail_gate.x and age <= trail_gate.y
		if strike == 2: spin = TAU*smoothstep(.151,.381,age)
		if aerial:
			cutting = combo.air_landing_started and t > -.038 and t < .046
			if combo.air_landing_started and t >= -.009 and t < .095 and not shock.visible:
				ground_pulse(m.actor.global_position + m.actor.visual.global_basis.z.normalized()*1.28)
	carry_weight = moving*(1.-strength)*(1.-float(m.air))
	# Brief smear on the cutting edge only. Keep the hilt pinned in the hand.
	var stretch := 0.
	if active and strike < 2:
		var offset := age-contact
		stretch = (.13 if strike == 0 else .29)*smoothstep(-.042,.006,offset)*(1.-smoothstep(.006,.068,offset))
	edge_mesh.scale.z = 1.+stretch
	var twist := deg_to_rad(pose.z)
	var lean := pose.w*(.50 if strike==3 and active else .196)
	turn_time = age if active and strike == 2 else -1.
	var support := smoothstep(.012,.134,turn_time)*(1.-smoothstep(.413,.559,turn_time))
	# Wind up in the rib cage. The pelvis starts the pivot just ahead of
	# the shoulders and settles back under them as the free foot catches.
	pivot_angle = twist*.12*(1.-moving)
	if turn_time >= 0.:
		pivot_angle += (TAU*smoothstep(TURN_START,TURN_END,age)-spin)*(1.-moving)
	m.rotation.y += spin+pivot_angle
	var shoulders := twist-pivot_angle
	m.add_turn(m.joints.Spine,lean*.63,0.,shoulders*.52)
	m.add_turn(m.joints.Chest,lean*.37,.035*strength,shoulders*.48)
	m.add_turn(m.joints.Head,-lean*.74,0.,-twist*.69)
	m.add_turn(m.joints.Bag,-lean*.36,0.,-twist*.23)
	m.add_turn(m.joints.Tips,-lean*.37,0.,-twist*.35)
	# Release the counterweight with the cut, so the off hand doesn't
	# stay extended while the sword hand is already back at the hip.
	var balance := lerpf(guard*.26,1.,strength)*smoothstep(0.,.40,draw)
	_turn_arm(left_arm,Vector3(-.45+twist*.88,-.84-.32*pose.w,.1),balance)
	_turn_arm(left_elbow,Vector3(-.47+twist*.17,.01,-.19),balance)
	var grounded := (1.-moving)*(1.-float(m.air))
	draw = move_toward(draw,float(active or guard_age>.44),dt*7.)
	plant_weight = smoothstep(0.,1.,draw)*grounded
	var shift := Vector3(.021*twist,-.061*pose.w-.031*draw,.044*pose.w)
	if turn_time >= 0.:
		# Compress to push off, rise over the ball, then load the catching knee.
		var push := sin(PI*smoothstep(.0,.162,age))
		var catch := sin(PI*smoothstep(.344,.528,age))
		shift.x += -.043*push-.061*catch
		shift.y -= .043*push+.062*catch
		shift += TURN_CENTER.rotated(Vector3.UP,-spin-pivot_angle)*(.72*support)
	return shift*grounded

# Ankle targets in the rig frame. Counter the body's yaw about a planted
# sole, rather than rotating both ankle positions with the sword.
func foot_target(id: int, left: bool) -> Transform3D:
	var rest := rig.get_bone_global_rest(id)
	var pos := rest.origin
	var pitch := 0.
	var yaw := 0.
	var t := turn_time
	if t >= 0. and left:
		# Step in before rotating. Pin the front edge to one point on the
		# ground as the heel lifts, then step back after the other foot lands.
		var enter := smoothstep(.006,.121,t)
		var exit := smoothstep(.414,.561,t)
		var support := enter-exit
		yaw = TAU*smoothstep(TURN_START,TURN_END,t)
		pitch = .33*(smoothstep(.093,.19,t)-smoothstep(.329,.417,t))
		var foot := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
		pos = pos.lerp(TURN_CENTER-foot*left_toe,support)
		pos.y += .048*sin(PI*support)
	elif t >= 0.:
		var flight := smoothstep(.124,.41,t)
		var lift := sin(PI*flight)
		yaw = TAU*smoothstep(.144,.398,t)
		pitch = .37*lift
		# Both feet turn about the same point. The free knee follows the
		# pelvis, with a slight delay at the boot, clear of the planted shin.
		var orbit := TAU*smoothstep(TURN_START,TURN_END,t)
		pos += Vector3(-.062,.145,.052)*lift
		pos = TURN_CENTER+(pos-TURN_CENTER).rotated(Vector3.UP,orbit)
	var unturn := Basis(Vector3.UP,-spin-pivot_angle)
	var facing := unturn*Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
	return Transform3D(facing*rest.basis,unturn*pos)

func _turn_arm(id: int, radians: Vector3, amount: float) -> void:
	rig.set_bone_pose_rotation(id,rig.get_bone_pose_rotation(id).slerp(Quaternion.from_euler(radians),amount))

# Build both links around a single hinge. The authored rest axes slope
# outwards, so the bone's local Z alone isn't the direction of the link.
func _arm_frame(direction: Vector3, side: Vector3) -> Basis:
	return Basis(side,-direction,direction.cross(side))

func _bind_frame(id: int, child: int) -> Basis:
	var rest := rig.get_bone_global_rest(id)
	var link := (rig.get_bone_global_rest(child).origin-rest.origin).normalized()
	return _arm_frame(link,Vector3.RIGHT.slide(link).normalized()).inverse()*rest.basis

func place(dt: float) -> void:
	var shoulder := rig.get_bone_global_pose(upper)
	var elbow := rig.get_bone_global_pose(lower)
	var palm := rig.get_bone_global_pose(hand)
	var a := elbow.origin - shoulder.origin
	var b := palm.origin - elbow.origin
	var goal := wrist.rotated(Vector3.UP,-pivot_angle)
	# Let the elbow absorb most of the shoulder swing. Follow enough of
	# the vertical bounce for the grip to stay connected to the stride.
	var sway := shoulder.origin-rig.get_bone_global_rest(upper).origin
	sway.z -= .018+.045*pace
	sway.y += .07-.03*pace
	goal -= sway*Vector3(.42,.22+.29*pace,.72)*carry_weight
	# Preserve a soft bend even on the fastest part of a swing. Compensate
	# for the stride with the arm direction instead of straightening the elbow.
	var reach := lerpf(goal.length(),wrist.length(),carry_weight*(.88-.36*pace))
	var d := clampf(reach,.241,(a.length()+b.length())*.973)
	var axis := goal.normalized()
	# Transport the elbow hinge with the chest from a neutral, bent arm.
	# Projecting a fixed pole onto the wrist axis used to flip near guard.
	var heading := Basis(Vector3.UP,deg_to_rad(pose.z)*.8-pivot_angle-.35+.19*pace*carry_weight)
	var neutral := heading*Vector3(0,-.70710678,.70710678)
	var hinge := (Quaternion(neutral,axis)*heading.x).normalized()
	var pole := hinge.cross(axis)
	var k := (a.length_squared()-b.length_squared()+d*d)/(2.*d)
	var bend := axis*k+pole*sqrt(maxf(.0,a.length_squared()-k*k))
	var forearm := (axis*d-bend).normalized()
	var upper_basis := _arm_frame(bend.normalized(),hinge)*upper_bind
	var forearm_frame := _arm_frame(forearm,hinge)
	var lower_basis := forearm_frame*lower_bind
	var chest := rig.get_bone_global_pose(rig.get_bone_parent(upper))
	rig.set_bone_pose_rotation(upper,(chest.basis.inverse()*upper_basis).get_rotation_quaternion())
	rig.set_bone_pose_rotation(lower,(upper_basis.inverse()*lower_basis).get_rotation_quaternion())
	# Leave clearance for the knuckles and the point during a deep catch.
	var height := shoulder.origin.y + axis.y*d
	var pitch := maxf(deg_to_rad(pose.y),asin(clampf((.125-height)/TIP,-1.,0.)))
	var blade := Basis(Vector3.UP,deg_to_rad(pose.x)-pivot_angle)*Basis(Vector3.RIGHT,-pitch)
	# Tilt the hilt in the palm. Forcing the hand perpendicular to the
	# blade bends the wrist backwards when the point leads the arm.
	var local_point := forearm_frame.transposed()*blade.z
	var flex := .175+.40*local_point.z
	var deviation := -.39*local_point.x
	var grip := forearm_frame * Basis.from_euler(Vector3(flex,.29*local_point.x,deviation))
	var fist := grip * rig.get_bone_global_rest(hand).basis
	rig.set_bone_pose_rotation(hand,(lower_basis.inverse()*fist).get_rotation_quaternion())
	var socket := rig.get_bone_global_pose(hand)*Vector3(-.012,-.003,-.079)
	steel.global_transform = rig.global_transform * Transform3D(blade,socket)
	sweep(dt,cutting,serial,strike)

