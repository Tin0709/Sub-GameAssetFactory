extends Node3D
## Optional local wardrobe for Greyford. Keeps the existing movement controller.
var rig:Skeleton3D
var joints:Dictionary={}
var breath:=0.0
var gait:=0.0
var moving:=0.0
var running:=0.0
var hip_rest:Vector3

func setup() -> bool:
	var file:=OS.get_environment("GREYFORD_FORAGER_GLB")
	if file.is_empty():
		file=OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP).path_join("Dev/Blender BackUp/The Forager/Rebuild/The Forager.glb")
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	if not FileAccess.file_exists(file) or doc.append_from_file(file,state)!=OK:return false
	var model:=doc.generate_scene(state)
	if not model:return false
	add_child(model)
	var rigs:=model.find_children("*","Skeleton3D",true,false)
	if rigs.size()!=1:return false
	rig=rigs[0]
	for key in ["Hips","Chest","Head","Leg.L","Leg.R","Shin.L","Shin.R","UpperArm.L","UpperArm.R","ForeArm.L","ForeArm.R","Braid","Feather","Cloak","Herbs","Staff","Lantern"]:
		var index:=rig.find_bone(key)
		if index<0:return false
		joints[key]=index
	hip_rest=rig.get_bone_rest(joints.Hips).origin
	for piece in model.find_children("*","MeshInstance3D",true,false):
		piece.set_layer_mask_value(2,true)
		for i in piece.mesh.get_surface_count():
			var mat:Material=piece.mesh.surface_get_material(i)
			if mat is StandardMaterial3D:
				mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
				mat.metallic_specular=.16
	var hook:=BoneAttachment3D.new()
	rig.add_child(hook)
	hook.bone_name="Lantern"
	var lamp:=OmniLight3D.new()
	hook.add_child(lamp)
	lamp.position=Vector3(.012,-.013,-.185)
	lamp.light_color=Color("ffad58")
	lamp.light_energy=.36
	lamp.omni_range=1.12
	lamp.light_specular=0.
	advance(0.,0.,false)
	return true

func turn(key:String,x:float,y:=0.,z:=0.) -> void:
	rig.set_bone_pose_rotation(joints[key],Quaternion.from_euler(Vector3(x,y,z)))

# The local bone frame is Blender Z-up. Measure the lower of toe and heel.
func stride(side:String,a:float,phase:float,air:float) -> float:
	var swing:=sin(phase)
	var passing:=maxf(0.,cos(phase))
	var bend:=moving*(.075+(.45+.62*running)*passing*passing)+air*(.41+.20*a)
	var thigh:=-moving*(.40+.28*running)*swing-bend*.47-air*(.22+.22*a)
	turn("Leg."+side,thigh,-a*.047,a*.09)
	turn("Shin."+side,bend)
	# Pivot-to-sole distances in the rebuilt model's 660-unit design grid.
	var leg:=Basis.from_euler(Vector3(thigh,-a*.047,a*.09))
	var foot:=leg*Basis(Vector3.RIGHT,bend)
	var knee:=272.+(leg*Vector3(16.*a,0,-127)).z
	var center:=Vector3(9. if a>0 else -18.,-10. if a>0 else -27.,-145.)
	var low:=knee+(foot*center).z-44.5*absf(foot.x.z)-51.*absf(foot.y.z)
	return -low*(1.7/660.)

func advance(dt:float,speed:float,airborne:bool) -> void:
	breath=fmod(breath+dt*2.25,TAU)
	moving=move_toward(moving,smoothstep(.06,1.35,speed),dt*8.)
	running=move_toward(running,smoothstep(2.45,4.8,speed),dt*5.)
	gait=fmod(gait+dt*TAU*clampf(speed/(1.28+1.56*running),.85,2.15)*moving,TAU)
	var air:=float(airborne)
	var swing:=sin(gait)*moving
	var sway:=sin(breath)*(1.-moving)
	var lag:=sin(gait-.59)*moving
	var lift:=maxf(stride("L",1.,gait,air),stride("R",-1.,gait+PI,air))
	rig.set_bone_pose_position(joints.Hips,hip_rest+Vector3(.019*lag,0.,.002+lift*(1.-air)))
	var lean:=.065*moving+.117*running+.016*sway
	turn("Chest",lean,-.026*lag,.094*swing)
	turn("Head",-lean*.6-.024+.012*sway,.012*lag,-.02-.058*swing)
	turn("UpperArm.R",-.04-swing*(.42+.23*running),.06,.025)
	turn("ForeArm.R",-.055-.39*running-.071*lag)
	turn("UpperArm.L",-.008+.19*swing,-.025,.012)
	turn("ForeArm.L",0.016-lean-.19*swing-.265*moving-.175*running+.032*lag,.02)
	turn("Staff",-.046*moving-.043*lag,0.)
	turn("Lantern",.045+.35*moving+.09*running+.14*lag,.065)
	turn("Cloak",.012+.018*sway+.16*moving+.21*running+.075*lag,-.05*lag)
	turn("Feather",.029*sway+.07*lag)
	turn("Braid",-.042-.055*lag,.065*lag)
	turn("Herbs",-.07-.143*lag,.071*lag)

