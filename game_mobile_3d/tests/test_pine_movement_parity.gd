extends SceneTree
## Run with --headless --fixed-fps 60. Compare both real scenes with the same
## Jade, weapon and inputs, away from mobs and uneven ground.
var reference: Array[Array] = []
var failures := 0
var max_position_error := 0.0
var max_pose_error := 0.0
var max_camera_error := 0.0

func _initialize() -> void:
	run.call_deferred()

func ticks(count: int) -> void:
	for i in count: await physics_frame

func run() -> void:
	for path in ["res://scenes/dev/MechanicLab.tscn", "res://scenes/dev/map_and_gameplay/MapAndGameplay.tscn"]:
		var lab = load(path).instantiate()
		root.add_child(lab)
		current_scene = lab
		var forest: bool = lab.has_method("_choose_weapon")
		if forest: lab.wave = 1
		await ticks(16)
		lab._set_combat_audio(false)
		var actor = lab.player
		if not forest: lab._select_skin(lab.PlayerSkin.JADE)
		var rig: Skeleton3D = actor.skeleton
		var bones := PackedInt32Array()
		for name in ["J_Hip", "J_Spine", "J_Head", "J_R_Arm", "J_L_Arm", "J_R_Leg", "J_L_Leg", "J_R_Foot", "J_L_Foot"]:
			bones.append(rig.find_bone(name))
			assert(bones[-1]>=0, name)
		var index := 0
		print("PROFILE ", path, " g=", actor.gravity, " air=", actor.jump_runtime_profile.normal_air_speed_m_s)
		for weapon in [lab.Weapon.COPPER, lab.Weapon.SABRE]:
			if forest: lab._choose_weapon(weapon)
			else: lab._select_weapon(weapon)
			await ticks(6)
			if lab._equipped_weapon != weapon or lab._selected_skin != lab.PlayerSkin.JADE:
				push_error("Could not equip the same Jade and weapon")
				quit(1)
				return
			for mode in ["idle", "walk", "run", "zoom"]:
				lab.reset_player()
				lab.camera.size = 5.0 if mode=="zoom" else 14.5
				if forest: lab.zoom = lab.camera.size
				actor._reset_map_actor_at(Vector3(0, .01, 0), 0.)
				await ticks(6)
				if mode != "idle": Input.action_press("move_right")
				if mode == "walk": Input.action_press("sprint")
				var peak := 0.0
				var landing := 0
				var apex := 0
				var diff := 0
				for tick in range(-11, 56):
					if tick == 1: Input.action_press("jump")
					if tick == 4: Input.action_release("jump")
					if tick == 44:
						Input.action_release("move_right")
						Input.action_release("sprint")
					await physics_frame
					if tick>0 and actor.position.y>peak:
						peak = actor.position.y
						apex = tick
					if tick>0 and landing==0 and actor._grounded: landing = tick
					var frame := [actor.position, actor.velocity, actor.active_clip,
						lab.camera.unproject_position(actor.position), actor.visual.rotation.y]
					for bone in bones: frame.append(rig.get_bone_pose(bone))
					if not forest:
						reference.append(frame)
						continue
					var ref: Array = reference[index]
					index += 1
					var pos: float = ref[0].distance_to(frame[0])
					var vel: float = ref[1].distance_to(frame[1])
					var camera: float = ref[3].distance_to(frame[3])
					var pose := absf(angle_difference(ref[4],frame[4]))
					for k in range(5,frame.size()):
						pose = maxf(pose,ref[k].origin.distance_to(frame[k].origin))
						for axis in 3: pose = maxf(pose,ref[k].basis[axis].distance_to(frame[k].basis[axis]))
					max_position_error = maxf(max_position_error,pos)
					max_pose_error = maxf(max_pose_error,pose)
					max_camera_error = maxf(max_camera_error,camera)
					# Allow submillimeter floor solver noise to propagate through the rig.
					if pos > .003 or vel > .005 or ref[2] != frame[2] or pose > .005 or camera > .3:
						if diff==0: print("MID ",mode," ",tick," clips ",ref[2]," ",frame[2]," pos ",pos," velocity ",vel," pose ",pose," camera ",camera)
						diff+=1
				print("JUMP ",weapon," ",mode," height=",peak," apex=",apex," landed=",landing," mismatches=",diff)
				if peak<.5 or landing<=apex or diff>0: failures+=1
		if forest and index != reference.size(): failures+=1
		lab.queue_free()
		await ticks(10)
	print("RESULT frames=",reference.size()," position=",max_position_error," pose=",max_pose_error," camera=",max_camera_error," failures=",failures)
	quit(1 if failures else 0)
