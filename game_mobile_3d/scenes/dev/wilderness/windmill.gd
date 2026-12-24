extends Node3D
## Non-persistent viewer for the user's local PlainsA1 references.
const Bundle = preload("res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/private_bundle.gd")
const Meadow = preload("res://scenes/dev/wilderness/meadow.gd")
const DIRECTORY := "extracted/2026-10-25 19-26-25/Game/Spicewood/Art/Environment/PlainsA1/Architecture"
const ATLAS := "T_PlainsA1_Buildings.png"
const FILES := {
	ATLAS:"8ab70381159ffdf11c1ce90591adb402b106c3022d5a612e3baf23f0eb9457d3",
	"SM_New_Windmill_Base.glb":"cbbc9833be630f2a663a366713814453954650aa5d6b64671604eee276ce44fe",
	"SM_New_Windmill_Top.glb":"d3012b98e6f34b34434a147ccf8effc674a2cbfa8e0e83c56180cd536dead224",
	"SM_New_Windmill_Fan.glb":"5232d3f788d3c9845cd518e8db589e90a8c45b2ce151b407df7fe3782c751d5f",
}
const PHOTO_ANGLE := .23
var fan:MeshInstance3D
var paused:=false
var surface:=StandardMaterial3D.new()

func setup()->bool:
	var source:=Bundle.new()
	source.root=OS.get_environment("MD2_RESEARCH_ROOT")
	if source.root.is_empty():source.root=OS.get_environment("USERPROFILE").path_join("Desktop/MD2 Research")
	source.root=source.root.simplify_path().replace("\\","/").trim_suffix("/")
	var folder:=source.root.path_join(DIRECTORY)
	for file:String in FILES:
		var path:=folder.path_join(file)
		if not source.permitted(path) or not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=FILES[file]:
			push_warning("Missing or changed local PlainsA1 reference: "+file)
			return false
	var atlas:=Image.load_from_file(folder.path_join(ATLAS))
	if atlas==null or atlas.get_size()!=Vector2i(128,128):return false
	atlas.generate_mipmaps()
	surface.albedo_texture=ImageTexture.create_from_image(atlas)
	surface.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	surface.texture_repeat=true
	surface.roughness=1.
	surface.metallic_specular=0.
	name="PlainsWindmill"
	position=Meadow.MILL
	scale=Vector3.ONE*Meadow.BLOCK
	for kind in ["Base","Top","Fan"]:
		var gltf:=GLTFDocument.new()
		var state:=GLTFState.new()
		if gltf.append_from_file(folder.path_join("SM_New_Windmill_"+kind+".glb"),state)!=OK:return false
		var tree:=gltf.generate_scene(state)
		if tree==null:return false
		var part:=tree as MeshInstance3D
		if part==null:
			var nodes:=tree.find_children("*","MeshInstance3D",true,false)
			if nodes.size()!=1:
				tree.free()
				return false
			part=nodes[0]
			part.get_parent().remove_child(part)
			tree.free()
		if part==null or part.mesh==null:return false
		part.name=kind
		part.material_override=surface
		add_child(part)
		if kind=="Fan":
			fan=part
			fan.position=Vector3(0,6.5,3.)
			fan.rotation.z=PHOTO_ANGLE
		else:
			# Shared modelling origin. Top already starts at Y=3. Axle ends at (-2,6.5,-1).
			part.rotation.y=PI
			part.position=Vector3(-2,0,2)
			part.create_trimesh_collision()
	return true

func _process(delta:float)->void:
	if not paused:fan.rotation.z=fposmod(fan.rotation.z-delta*TAU/18.,TAU)
