extends "res://scenes/dev/greyford_v2/mira_blade.gd"
## Mira's one-handed combat layer. Keys are timed from the controller's
## contact event, in seconds. Angles in degrees, wrist relative to the shoulder.
# time / blade yaw, elevation, chest yaw, load / wrist target (right = -X)
const CUTS := [
	[ # Outside draw, cross-body cut, open the trailing shoulder.
		[-.056,Vector4(-137,46,-37,.43),Vector3(-.29,-.108,-.108)],
		[-.028,Vector4(-107,37,-16,.73),Vector3(-.312,-.073,.144)],
		[.0,Vector4(-3,16,43,1.18),Vector3(-.024,-.156,.355)],
		[.061,Vector4(106,-14,109,1.03),Vector3(.322,-.162,.121)],
		[.137,Vector4(147,-18,115,.66),Vector3(.285,-.156,.087)],
		[.29,Vector4(141,-10,92,.38),Vector3(.259,-.168,.101)]],
	[ # Return from the left, lift across the chest into the high guard.
		[-.063,Vector4(154,-24,116,.74),Vector3(.298,-.171,.064)],
		[-.029,Vector4(109,-13,80,1.01),Vector3(.289,-.132,.205)],
		[.0,Vector4(6,23,10,.83),Vector3(.058,-.108,.359)],
		[.055,Vector4(-109,38,-48,.19),Vector3(-.371,-.055,-.035)],
		[.114,Vector4(-165,40,-60,.06),Vector3(-.213,.034,-.289)],
		[.19,Vector4(-157,32,-44,.34),Vector3(-.209,.025,-.284)]],
	[ # Wind back, pivot through one complete turn, then brake across the body.
		[-.090,Vector4(-165,32,-58,.80),Vector3(-.208,.018,-.28)],
		[-.036,Vector4(-121,22,-28,.93),Vector3(-.359,-.10,-.041)],
		[.0,Vector4(-71,15,4,1.11),Vector3(-.312,-.138,.196)],
		[.081,Vector4(-65,6,19,1.03),Vector3(-.263,-.17,.236)],
		[.185,Vector4(-81,-10,29,.78),Vector3(-.233,-.175,.237)],
		# Brake below the ribs, outside the target. Don't draw a second cut.
		[.273,Vector4(-57,-37,42,1.13),Vector3(-.118,-.202,.261)],
		[.387,Vector4(-46,-32,32,.87),Vector3(-.058,-.244,.216)],
		[.524,Vector4(-55,-12,6,.39),Vector3(-.06,-.269,.142)],
		[.65,Vector4(-31,4,-9,.22),Vector3(-.145,-.273,.04)]],
	[ # Lift outside the right shoulder, cock the point behind the head,
		# then drive the elbow through before rolling the edge down.
		[-.224,Vector4(-49,47,-22,.03),Vector3(-.293,-.044,.17)],
		[-.156,Vector4(15,158,-40,-.19),Vector3(-.177,.306,-.084)],
		[-.104,Vector4(10,169,-34,-.22),Vector3(-.145,.327,-.11)],
		[-.067,Vector4(6,146,-23,-.12),Vector3(-.132,.337,.073)],
		[.0,Vector4(2,-12,33,1.13),Vector3(-.039,-.29,.23)],
		[.042,Vector4(2,-13,39,1.19),Vector3(-.038,-.312,.205)],
		[.204,Vector4(2,-13,37,1.13),Vector3(-.04,-.311,.201)],
		[.276,Vector4(-4,-15,31,.99),Vector3(-.036,-.295,.193)],
		[.356,Vector4(-29,-22,13,.59),Vector3(-.059,-.254,.21)],
		[.426,Vector4(-48,-19,-5,.24),Vector3(-.138,-.258,.139)]]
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
var blade_follow := 0.
var entry := Vector4.ZERO
var entry_wrist := Vector3.ZERO
var return_time := 1.
var return_pose := Vector4.ZERO
var return_wrist := Vector3.ZERO
var upper_bind: Basis
var lower_bind: Basis
var contact := 0.0
var age := 0.0
var held_at := -1.
var held_since := -1.
var confirmed := -1

func confirm_hit(token: int, move_index: int, direction: Vector3) -> void:
	confirmed = token
	recoil_time = .008
	recoil_span = .145 if move_index < 2 else .21
	recoil = direction * float([.057,.048,.105,.135][move_index])
var source_age := 0.
var last_audio := -1
var saved_audio := false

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
var dive_time := 0.
var lift_start := 0.
var bracing := 0.
var floor_weight := 0.
var press := 0.
var pulse_pending := false
var plunge := false
var fall_time := INF

func predict_floor(actor: CharacterBody3D) -> void:
	# Physics tick only. A heavy attack doubles gravity even during ascent.
	var p := actor.global_position
	var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*.08,p+Vector3.DOWN*6.,1,[actor.get_rid()])
	var floor_hit := actor.get_world_3d().direct_space_state.intersect_ray(ray)
	fall_time = INF
	if floor_hit.is_empty(): return
	var g := 2.*float(actor.gravity)
	var v := actor.velocity.y
	var height := maxf(0.,p.y-floor_hit.position.y)
	fall_time = (v+sqrt(v*v+2.*g*height))/g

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
	if dust: dust.clear()
	impact_token = -1
	receiver = {}
	bracing = 0.
	fall_time = INF
	plunge = false
	pulse_pending = false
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
	blade_follow = 0.
	return_time = 1.
	held_at = -1.
	held_since = -1.
	confirmed = -1
	last_audio = -1
	reset_feedback()
	pose = Vector4.ZERO

func equip(actor: CharacterBody3D, value: bool) -> void:
	visible = value
	reset()
	var combo = actor.combo
	combo.cancel()
	actor.effects.reset()
	if value:
		if actor.reference_audio:
			saved_audio = actor.reference_audio.enabled
			actor.reference_audio.enabled = true
		old_sections = combo.use_sabre_air_sections
		old_buffer = combo.native_tap_buffer_seconds
		was_visible = actor.effects.visible
		combo.use_sabre_air_sections = true
		combo.native_tap_buffer_seconds = .16
		actor.effects.hide()
	else:
		if actor.reference_audio: actor.reference_audio.enabled = saved_audio
		combo.use_sabre_air_sections = old_sections
		combo.native_tap_buffer_seconds = old_buffer
		actor.effects.visible = was_visible

func _sample(t: float, start: float) -> void:
	var prev := entry
	var prev_wrist := entry_wrist
	var earlier := start
	for key in CUTS[strike]:
		if strike == 3 and key[0] <= start: continue
		if t < key[0]:
			var u := clampf((t-earlier)/maxf(.001,key[0]-earlier),0.,1.)
			# Preserve speed through contact. The backswing and recovery ease out.
			var s := smoothstep(0.,1.,u)
			if strike < 2:
				var middle: float = CUTS[strike][2][0]
				if key[0] == middle: s = u*u*(1.68-u*.68)
				if earlier == middle: s = 1.-pow(1.-u,1.82)
				if key[0] == CUTS[strike][1][0]: s = u*u
			elif strike == 2 and earlier >= -.036 and key[0] <= .081:
				s = u
			elif strike == 3:
				# Carry momentum across the last two keys, with no pause at vertical.
				if key[0] == -.067: s = u*u
				if key[0] == 0.: s = u*(.51+u*(1.38-.89*u))
			pose = prev.lerp(key[1],s)
			# Lead with the elbow. The point takes an extra beat to catch up.
			var arm_s := s
			if strike == 0 and key[0] == CUTS[0][1][0]:
				arm_s = u*u*(1.65-.65*u)
			elif strike == 0 and key[0] == CUTS[0][2][0]:
				arm_s = u*(.78+.22*u)
			elif strike == 3 and key[0] == 0.:
				arm_s = 1.-pow(1.-u,1.28)
			wrist = prev_wrist.slerp(key[2],arm_s)
			if strike == 3 and key[0] == 0.:
				# The elbow leads the cut in front of the face. A direct slerp
				# between nearly opposite vectors sends the glove into the head.
				var high := Vector3(-.147,.065,.357)
				wrist = prev_wrist.lerp(high,arm_s).lerp(high.lerp(key[2],arm_s),arm_s)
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
	plunge = aerial
	floor_weight = 0.
	press = 0.
	pulse_pending = false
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
	# Sample the running arm before the sword IK replaces it. Keep its timing
	# through speed changes, but use a smaller arc for the loaded hand.
	var arm := rig.get_bone_global_pose(hand).origin - rig.get_bone_global_pose(upper).origin
	var pump := clampf((arm.z-.04)/.215,-1.,1.)
	var lift := clampf((arm.y+.18)/.12,-1.,1.)
	var run := pace*moving*(1.-float(m.air))
	var walk := moving*(1.-pace)
	blade_follow = lerpf(blade_follow,pump*run,1.-exp(-dt*18.))
	carry_hand.x += (.019*pump-.009*sin(stride))*run
	carry_hand.z += .015*sin(stride-.43)*walk + .079*pump*run
	carry_hand.y += .009*sin(2.*stride-.78)*walk + .051*lift*run
	carry.x += 1.4*sin(stride-.76)*walk + 4.6*blade_follow
	carry.y += 1.45*sin(2.*stride-1.18)*walk + 8.2*blade_follow - 2.6*cos(2.*stride-2.)*run
	guard_age = 1. if active else move_toward(guard_age,0.,dt*.79)
	var guard := smoothstep(0.,.65,guard_age) * (1.-moving*.65)
	carry = carry.lerp(Vector4(-31,4,-9,.22),guard)
	carry_hand = carry_hand.lerp(Vector3(-.145,-.273,.04),guard)
	carry.y += 1.7*sin(m.hand_time*3.1)*(1.-moving) + m.air*30.
	if not active:
		var arc := clampf(float(m.hang_time)/float(m.jump_length),0.,1.)
		var spring := float(m.spring_mix)
		var stride_air := spring * float(m.air) * float(m.jump_entry) * sin(PI*arc)
		var lead := 1.0 if m.strike_phase == 0.0 else -1.0
		carry_hand.z += .066 * lead * stride_air
		carry_hand.y += (.046 + .054 * lead) * stride_air + .009 * spring * run * sin(2.*stride-1.8)
		carry.y += 6.0 * stride_air * cos(PI*arc) - 4.0 * spring * float(m.recoil)
	if not active:
		var ease := 1.-exp(-dt*27.)
		if wrist == Vector3.ZERO: ease = 1.
		if return_time < .30:
			# When the chain ends, let the elbow drop before opening the
			# arm. Pass in front of the ribs on the way back to guard.
			return_time += dt
			var u := smoothstep(.0,.30,return_time)
			var mid := Vector3(.02,-.266,.125) if strike == 0 else Vector3(-.203,-.215,.226)
			wrist = return_wrist.slerp(mid,u).slerp(mid.slerp(carry_hand,u),u)
			pose = return_pose.lerp(carry,u)
			pose.y -= (36. if strike == 0 else 17.)*sin(PI*u)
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
			dive_time = 0.
			lift_start = -contact
			if aerial:
				# Skip the backswing when there is only time for a high guard.
				var air_left := 0. if combo.air_landing_started else fall_time
				if air_left < .083: lift_start = -.104
				elif air_left < .132: lift_start = -.156
				age = contact+lift_start
			spin = 0.
			held_at = -1.
			held_since = -1.
			trail_gate = Vector2(contact,contact) + [Vector2(-.034,.084),Vector2(-.034,.083),
				Vector2(-.052,.19),Vector2(-.088,.032)][strike]
			clear()
		# Effect clock resets independently on equip. Use the same fractional
		# physics tick as Mira's heading, even after a travel or skin change.
		var behind: float = (1.-m.actor.render_presenter.render_alpha)/Engine.physics_ticks_per_second
		var raw := maxf(0.,combo.time/combo.playback_rate()-behind)
		if aerial and not combo.air_landing_started:
			# The controller loops the airborne section on long drops. The arm
			# holds its load instead of rewinding through the lift every loop.
			dive_time += dt
			var prepare := 1.-smoothstep(.0,.115,fall_time)
			var apex := contact-lerpf(.156,.071,prepare)
			raw = maxf(age,minf(contact+lift_start+dive_time*lerpf(1.,1.7,prepare),apex))
		elif aerial and held_at < 0. and raw < contact:
			# A last-moment tap uses a shorter lift, never a one-frame teleport.
			raw = maxf(age,minf(raw,age+dt*maxf(1.,(contact-age)/maxf(contact-raw+dt,dt))))
		# Sample the contact pose even if a slow render frame spans the whole cut.
		# Only a confirmed overlap holds it. The input and movement clocks stay live.
		var crossed := age < contact and raw >= contact
		age = raw
		if held_at >= 0.:
			var since := raw-held_since
			# Let the edge pass through the practice target on its way down.
			# A full stop at chest height would desync the floor and its cue.
			var delay := .018 if aerial and held_at < contact else float(STOP[strike])
			var settle := float([.206,.142,.389,.285][strike])
			if aerial and held_at < contact: settle = maxf(delay+.002,contact-held_at)
			age = held_at if since < delay else raw-(held_since-held_at+delay)*(1.-smoothstep(delay,settle,since))
		elif confirmed == serial and raw >= contact:
			held_at = contact
			held_since = raw
			age = contact
		elif target and crossed and target.global_position.distance_squared_to(m.global_position)<3.24:
			age = contact
		source_age = raw
		var t := age-contact
		if last_audio != serial and t >= float([-.084,-.071,-.096,-.057][strike]):
			last_audio = serial
			# Use the native timed swing, reserving the generated cue for
			# installations without the corresponding local sound bank.
			var ref = m.actor.reference_audio
			var key := ["Attack1","Attack2","Attack3","AirAttack"][strike] as String
			if not ref or ref.groups.get(key,[]).is_empty(): sound.swing(strike)
		_sample(t,lift_start)
		var relax := smoothstep(.52,.66,t) if strike == 2 else smoothstep(.31,.52,t) if aerial else 0.
		pose = pose.lerp(carry,relax)
		# Lift the point first so the pommel clears the returning forearm.
		if aerial: pose.y += 23.*sin(PI*smoothstep(.365,.52,t))
		wrist = wrist.lerp(carry_hand,smoothstep(.386,.516,t) if aerial else relax)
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
		if aerial:
			cutting = cutting and combo.air_landing_started
			if combo.air_landing_started:
				press = smoothstep(-.044,-.003,t)*(1.-smoothstep(.229,.37,t))
				floor_weight = smoothstep(-.017,-.004,t)*(1.-smoothstep(.232,.306,t))
				pulse_pending = t >= -.005 and not shock.visible and t < .115
	carry_weight = moving*(1.-strength)*(1.-float(m.air))
	# Brief smear on the cutting edge only. Keep the hilt pinned in the hand.
	var stretch := 0.
	if active and strike < 2:
		var offset := age-contact
		stretch = (.13 if strike == 0 else .29)*smoothstep(-.042,.006,offset)*(1.-smoothstep(.006,.068,offset))
	edge_mesh.scale.z = 1.+stretch
	var twist := deg_to_rad(pose.z)
	var lean := pose.w*(.45 if aerial else .272)
	# Fold over the leading thigh. The locomotion clip already contributes
	# a variable landing dip. Blend to one shoulder height for runs and jumps.
	lean += .62*press
	# Lead with the supporting foot. Shift the pivot through contact while
	# retaining the same orbit for the free leg and the same fixed toe.
	turn_time = age+.052*smoothstep(0.,.153,age) if active and strike == 2 else -1.
	if turn_time >= 0.: spin = TAU*smoothstep(.151,.381,turn_time)
	var support := smoothstep(.012,.134,turn_time)*(1.-smoothstep(.413,.559,turn_time))
	# Wind up in the rib cage. The pelvis starts the pivot just ahead of
	# the shoulders and settles back under them as the free foot catches.
	var drive := 0.
	var load := 0.
	var brake := 0.
	if active:
		var t := age-contact
		load = smoothstep(-contact,-.049,t)*(1.-smoothstep(-.049,.012,t))
		drive = smoothstep(-.061,-.005,t)*(1.-smoothstep(.0,.085,t))
		brake = smoothstep(.004,.074,t)*(1.-smoothstep(.094,.204,t))
	var side := -1. if strike == 1 else 1.
	var bank := side*(.105*load-.116*drive-.14*brake)
	pivot_angle = (twist*(.12+.08*strength)+side*.17*drive)*(1.-moving)
	if turn_time >= 0.:
		pivot_angle += (TAU*smoothstep(TURN_START,TURN_END,turn_time)-spin)*(1.-moving)
	m.rotation.y += spin+pivot_angle
	var shoulders := twist-pivot_angle
	m.add_turn(m.joints.Spine,lean*.60,bank*.58,shoulders*.55)
	m.add_turn(m.joints.Chest,lean*.40,bank*.42,shoulders*.45)
	m.add_turn(m.joints.Head,-lean*.74+.21*press,-bank*.67,-twist*.74)
	m.add_turn(m.joints.Bag,-lean*.36,-bank*.53,-twist*.23-side*.13*(drive-brake))
	m.add_turn(m.joints.Tips,-lean*.37,-bank*.36,-twist*.35-side*.21*(drive-brake))
	# Release the counterweight with the cut, so the off hand doesn't
	# stay extended while the sword hand is already back at the hip.
	var balance := lerpf(guard*.26,1.,strength)*smoothstep(0.,.40,draw)
	if aerial:
		balance = smoothstep(0.,.089,age-contact-lift_start)*(1.-smoothstep(.216,.48,age-contact))
	_turn_arm(left_arm,Vector3(-.36+twist*.69,-.58-.28*pose.w-.24*drive,.1),balance)
	_turn_arm(left_elbow,Vector3(-.71+twist*.14-.34*load+.28*drive,.01,-.19),balance)
	var grounded := (1.-moving)*(1.-float(m.air))
	draw = move_toward(draw,float(active or guard_age>.44),dt*7.)
	plant_weight = smoothstep(0.,.55,draw)*grounded
	bracing = 0.
	if aerial:
		# Open into a staggered stance before landing. Keep the front boot
		# loaded through the follow-through, then step back into guard.
		var t := age-contact
		var catch := smoothstep(lift_start,-.079,t)*(1.-smoothstep(.255,.434,t))
		bracing = catch
		plant_weight = maxf(plant_weight,catch)
		var sink := smoothstep(-.086,.027,t)*(1.-smoothstep(.061,.287,t))
		var shift := Vector3(.038*catch,-.039*catch-.109*sink,.115*sink-.021*load)
		return shift.lerp(Vector3(.015,shift.y,.164),press)
	var shift := Vector3(.021*twist,-.061*pose.w-.031*draw,.044*pose.w)
	shift += Vector3(side*(.05*brake-.041*load),-.042*load-.025*brake,.035*drive-.034*load)
	if strike == 1: shift.y += .028*drive
	if turn_time >= 0.:
		# Compress to push off, rise over the ball, then load the catching knee.
		var push := sin(PI*smoothstep(.0,.162,turn_time))
		var catch := sin(PI*smoothstep(.344,.528,turn_time))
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
	if bracing > 0.:
		var slide := smoothstep(.0,1.,bracing)
		var tuck := 1.-smoothstep(-.157,-.077,age-contact)
		yaw = (.12 if left else -.35)*slide
		pos += Vector3(.071 if left else -.04,0.,.304 if left else -.491)*slide
		pos += (Vector3(0.,.195,-.06) if left else Vector3(0.,.103,-.154))*tuck
		if not left:
			pitch = .81*slide+.21*tuck
			pos += left_toe-Basis(Vector3.RIGHT,pitch)*left_toe
		if age > contact+.19: pos.y += .057*sin(PI*slide)
	elif t >= 0. and left:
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
	if press > 0.:
		var catch_wrist := Vector3(-.063,.249,.584).rotated(Vector3.UP,-pivot_angle)
		goal = goal.lerp(catch_wrist-shoulder.origin,press)
	# Let the elbow absorb most of the shoulder swing. Follow enough of
	# the vertical bounce for the grip to stay connected to the stride.
	var sway := shoulder.origin-rig.get_bone_global_rest(upper).origin
	sway.z -= .018+.045*pace
	sway.y += .07-.03*pace
	goal -= sway*Vector3(.42,.22+.11*pace,.72-.48*pace)*carry_weight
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
	# Allow the elbow to open to the outside of the knee. A strictly
	# sagittal hinge sends the forearm forwards and bends the wrist back.
	if press > 0.:
		hinge = hinge.rotated(axis,-.93*press)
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
	if press > 0.:
		# Lock the knuckles across the handle, with the thumb behind the guard.
		var handle := Basis(Vector3.UP,deg_to_rad(pose.x)-pivot_angle)*Basis(Vector3.RIGHT,-.22)
		grip = grip.slerp(handle,press)
	var fist := grip * rig.get_bone_global_rest(hand).basis
	rig.set_bone_pose_rotation(hand,(lower_basis.inverse()*fist).get_rotation_quaternion())
	var socket := rig.get_bone_global_pose(hand)*Vector3(-.012,-.003,-.079)
	if plunge:
		# Kestrel curves upwards. The belly touches first, before its tip.
		var limit := -PI*.5
		for edge: Vector2 in CONTACT_EDGE:
			limit = maxf(limit,asin(clampf((.008-socket.y)/edge.length(),-1.,0.))-edge.angle())
		pitch = lerpf(maxf(deg_to_rad(pose.y),limit),limit,floor_weight)
		blade = Basis(Vector3.UP,deg_to_rad(pose.x)-pivot_angle)*Basis(Vector3.RIGHT,-pitch)
	steel.global_transform = rig.global_transform * Transform3D(blade,socket)
	if pulse_pending:
		ground_pulse(tip_position(),serial)
	# Keep the arc at impact. Repeated identical samples during the hold
	# would collapse the ribbon into a translucent dot at the guard.
	if not (cutting and held_at >= 0. and age == held_at and not pulse_pending):
		sweep(dt,cutting,serial,strike)
	if target and held_at < 0. and target.last_serial == serial and serial >= 0:
		held_at = age
		held_since = source_age

