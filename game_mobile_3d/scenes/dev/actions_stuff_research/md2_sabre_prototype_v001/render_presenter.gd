extends Node
## Render-only snapshots. Authoritative capsule, source skeleton, markers and
## gameplay clocks remain at the latest physics pose. Matches the legacy lab's
## display architecture, adapted to the original multi-mesh32-joint GLB.
var actor:CharacterBody3D
var rig:Skeleton3D
var meshes:Array[MeshInstance3D]=[]
var bindings:Array[Dictionary]=[]
var parents:Array[int]=[]
var head_bone:=-1
var face_branches:Array[Array]=[]
var previous:Dictionary={}
var current:Dictionary={}
var display_world:Array=[]
var display_meshes:Array[Transform3D]=[]
## Optional map adapter. Apply a common translation to render snapshots
## before interpolation, leaving gameplay coordinates and markers intact.
var support_shift:Callable
var display_actor:=Vector3.ZERO
var display_clock:=0.
var render_alpha:=1.
var enabled:=true
var presented_frames:=0
var last_uploaded_actor:=Vector3.ZERO
var mesh_followers: Dictionary[int, RID] = {}
var attached_meshes: Dictionary[int, int] = {}

func track_bone_mesh(mesh: MeshInstance3D, socket: BoneAttachment3D, pivot := Vector3.ZERO) -> void:
	attached_meshes[meshes.size()] = socket.bone_idx
	meshes.append(mesh)
	bindings.append({"skin": null, "bone": socket.bone_idx, "pivot": pivot})
	reset_history()

func add_mesh_follower(source: MeshInstance3D, follower: MeshInstance3D) -> void:
	var index := meshes.find(source)
	if index >= 0:
		mesh_followers[index] = follower.get_instance()

func setup(body:CharacterBody3D)->void:
	actor=body;rig=actor.skeleton;actor._refresh_markers()
	for bone in rig.get_bone_count():parents.append(rig.get_bone_parent(bone))
	if actor.using_original_source and actor.body_stability!=null:
		head_bone=rig.find_bone("J_Head")
		for face:int in actor.body_stability.face_roots:face_branches.append(_branch(face))
	for mesh:MeshInstance3D in actor.model.find_children("*","MeshInstance3D",true,false):
		meshes.append(mesh)
		var record:={"skin":null,"bones":[],"bone":-1,"offset":Transform3D.IDENTITY}
		if mesh.skin!=null:
			record.skin=rig.register_skin(mesh.skin)
			for index in mesh.skin.get_bind_count():
				var name:StringName=mesh.skin.get_bind_name(index)
				var bone:=rig.find_bone(name) if name!=&"" else mesh.skin.get_bind_bone(index)
				assert(bone>=0 and bone<rig.get_bone_count());record.bones.append(bone)
		elif actor._weapon_attachment.is_ancestor_of(mesh):
			record.bone=actor._weapon_attachment.bone_idx
			record.offset=actor._weapon_attachment.global_transform.affine_inverse()*mesh.global_transform
		bindings.append(record)
	actor.physics_pose_ready.connect(capture);actor.presentation_reset.connect(reset_history)
	reset_history();RenderingServer.frame_pre_draw.connect(_upload)

func _exit_tree()->void:
	if RenderingServer.frame_pre_draw.is_connected(_upload):RenderingServer.frame_pre_draw.disconnect(_upload)

func capture()->void:
	if not is_instance_valid(actor):return
	actor._refresh_markers()
	var poses:Array[Transform3D]=[];var world:Array[Transform3D]=[];var transforms:Array[Transform3D]=[]
	for bone in rig.get_bone_count():
		poses.append(rig.get_bone_pose(bone));world.append(rig.global_transform*rig.get_bone_global_pose(bone))
	for mesh:MeshInstance3D in meshes:transforms.append(mesh.global_transform)
	var offsets: Dictionary[int, Transform3D] = {}
	for index: int in attached_meshes:
		offsets[index] = meshes[index].transform
	var shown_rig:=rig.global_transform
	if support_shift.is_valid():
		var shift:Vector3=support_shift.call(actor,world,current.is_empty())
		if shift!=Vector3.ZERO and shift.is_finite():
			shown_rig.origin+=shift
			for i in world.size():world[i].origin+=shift
			for i in transforms.size():transforms[i].origin+=shift
	previous=current
	current={"poses":poses,"world":world,"rig":shown_rig,"meshes":transforms,"offsets":offsets,"actor":actor.global_position,"clock":actor.effects.clock if actor.effects!=null else actor.simulation_clock}
	if previous.is_empty():previous=current

func reset_history()->void:
	current={};capture();previous=current;prepare(1.)

func _global_pose(bone:int,locals:Array,globals:Array)->Transform3D:
	if globals[bone]!=null:return globals[bone]
	var result:Transform3D=locals[bone]
	if parents[bone]>=0:result=_global_pose(parents[bone],locals,globals)*result
	globals[bone]=result;return result
func _branch(root:int)->Array[int]:
	var result:Array[int]=[root]
	for bone in parents.size():
		if parents[bone]==root:result.append_array(_branch(bone))
	return result

func _prepare_face_groups(alpha:float,locals:Array)->void:
	if head_bone<0:return
	for branch:Array in face_branches:
		var root:int=branch[0]
		var before:Transform3D=Transform3D(previous.world[head_bone]).affine_inverse()*Transform3D(previous.world[root])
		var after:Transform3D=Transform3D(current.world[head_bone]).affine_inverse()*Transform3D(current.world[root])
		# Sibling facial roots must follow the displayed head's arc, rather than
		# the straight chord between their independent neck-local positions.
		display_world[root]=Transform3D(display_world[head_bone])*before.interpolate_with(after,alpha)
		for index in range(1,branch.size()):
			var bone:int=branch[index]
			display_world[bone]=Transform3D(display_world[parents[bone]])*Transform3D(locals[bone])

func prepare(alpha:float)->void:
	if current.is_empty():return
	render_alpha=clampf(alpha,0.,1.) if enabled else 1.
	display_actor=Vector3(previous.actor).lerp(current.actor,render_alpha)
	display_clock=lerpf(previous.clock,current.clock,render_alpha)
	if render_alpha<=0. or render_alpha>=1.:
		var source:Dictionary=previous if render_alpha<=0. else current
		display_world=source.world.duplicate();display_meshes.assign(source.meshes)
		for index: int in attached_meshes:
			display_meshes[index] = Transform3D(display_world[attached_meshes[index]]) * Transform3D(source.offsets[index])
		return
	var locals:Array=[];var globals:Array=[];globals.resize(rig.get_bone_count())
	for bone in rig.get_bone_count():locals.append(Transform3D(previous.poses[bone]).interpolate_with(current.poses[bone],render_alpha))
	var rig_transform:=Transform3D(previous.rig).interpolate_with(current.rig,render_alpha)
	display_world.clear()
	for bone in rig.get_bone_count():display_world.append(rig_transform*_global_pose(bone,locals,globals))
	_prepare_face_groups(render_alpha,locals)
	display_meshes.clear()
	for index in meshes.size():
		var record:Dictionary=bindings[index]
		if attached_meshes.has(index):
			var before: Transform3D = previous.offsets[index]
			var after: Transform3D = current.offsets[index]
			var offset := before.interpolate_with(after, render_alpha)
			var pivot: Vector3 = record.pivot
			offset.origin = (before * pivot).lerp(after * pivot, render_alpha) - offset.basis * pivot
			display_meshes.append(Transform3D(display_world[record.bone]) * offset)
		else:
			display_meshes.append(display_world[record.bone]*Transform3D(record.offset) if record.bone>=0 else Transform3D(previous.meshes[index]).interpolate_with(current.meshes[index],render_alpha))

func marker_offset(marker: Node3D) -> Transform3D:
	var anchor:BoneAttachment3D=actor._weapon_attachment
	return marker.transform if marker.get_parent() == anchor else anchor.global_transform.affine_inverse() * marker.global_transform

func display_marker(marker:Node3D)->Transform3D:
	return Transform3D(display_world[actor._weapon_attachment.bone_idx]) * marker_offset(marker)

func attachment_pose_at(bone: int, sample_time: float) -> Transform3D:
	if current.is_empty():
		return rig.global_transform * rig.get_bone_global_pose(bone)
	if not enabled or previous.is_empty() or sample_time >= float(current.clock) or current.clock <= previous.clock:
		return current.world[bone]
	if sample_time <= float(previous.clock):
		return previous.world[bone]
	# Match prepare() along this attachment's ancestor chain, without changing
	# the displayed pose or recalculating the rest of the skeleton.
	var alpha := inverse_lerp(float(previous.clock), float(current.clock), sample_time)
	var pose := Transform3D.IDENTITY
	while bone >= 0:
		pose = Transform3D(previous.poses[bone]).interpolate_with(current.poses[bone], alpha) * pose
		bone = parents[bone]
	return Transform3D(previous.rig).interpolate_with(current.rig, alpha) * pose

func _upload()->void:
	if current.is_empty() or not is_instance_valid(rig):return
	for index in meshes.size():
		var mesh:=meshes[index];var record:Dictionary=bindings[index]
		RenderingServer.instance_set_transform(mesh.get_instance(),display_meshes[index])
		if mesh_followers.has(index):
			RenderingServer.instance_set_transform(mesh_followers[index], display_meshes[index])
		if record.skin==null:continue
		var inverse:=display_meshes[index].affine_inverse()
		var skin_reference:SkinReference=record.skin
		for bind in record.bones.size():
			RenderingServer.skeleton_bone_set_transform(skin_reference.get_skeleton(),bind,inverse*Transform3D(display_world[record.bones[bind]])*mesh.skin.get_bind_pose(bind))
	presented_frames+=1
	last_uploaded_actor=display_actor
