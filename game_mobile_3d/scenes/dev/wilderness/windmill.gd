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
const PHOTO_ANGLE := .33
const HAY := "Props/Vegetables/SM_PlainsA1_HayBale.glb"
const FARM := "Props/Vegetables/T_PlainsA1_FarmVeggies.png"
const Yard=preload("res://scenes/dev/wilderness/mill_yard.gd")
var fan:MeshInstance3D
var paused:=false
var surface:=ShaderMaterial.new()
var clay:=StandardMaterial3D.new()
var parts:Array[MeshInstance3D]=[]
var mode:=0

func toggle_texture()->void:
	mode=(mode+1)%3
	surface.set_shader_parameter("raw",mode==1)
	for part in parts:part.material_override=clay if mode==2 else surface

# MSAA shades samples just outside some narrow atlas islands. Pass their bounds
# with each triangle so the shader never fetches the adjacent tile at a seam.
func atlas_mesh(mesh:Mesh)->ArrayMesh:
	var arrays:=mesh.surface_get_arrays(0)
	var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var ids:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0,SurfaceTool.CUSTOM_RGBA_FLOAT)
	for i in range(0,ids.size(),3):
		var a:=uv[ids[i]]
		var b:=uv[ids[i+1]]
		var c:=uv[ids[i+2]]
		var lo:=a.min(b).min(c)
		var hi:=a.max(b).max(c)
		for j in 3:
			var v:=ids[i+j]
			st.set_custom(0,Color(lo.x,lo.y,hi.x,hi.y))
			st.set_uv(uv[v])
			st.set_normal(normals[v])
			st.add_vertex(points[v])
	return st.commit()

func read_mesh(path:String)->Mesh:
	var gltf:=GLTFDocument.new()
	var state:=GLTFState.new()
	if gltf.append_from_file(path,state)!=OK:return null
	var tree:=gltf.generate_scene(state)
	if tree==null:return null
	var nodes:=tree.find_children("*","MeshInstance3D",true,false)
	if tree is MeshInstance3D:nodes.append(tree)
	var mesh:Mesh=nodes[0].mesh if nodes.size()==1 else null
	tree.free()
	return mesh

static func private_source()->Bundle:
	var source:=Bundle.new()
	source.root=OS.get_environment("MD2_RESEARCH_ROOT")
	if source.root.is_empty():source.root=OS.get_environment("USERPROFILE").path_join("Desktop/MD2 Research")
	source.root=source.root.simplify_path().replace("\\","/").trim_suffix("/")
	return source

func setup(with_bank:=true)->bool:
	var source:=private_source()
	var folder:=source.root.path_join(DIRECTORY)
	for file:String in FILES:
		var path:=folder.path_join(file)
		if not source.permitted(path) or not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=FILES[file]:
			push_warning("Missing or changed local PlainsA1 reference: "+file)
			return false
	var atlas:=Image.load_from_file(folder.path_join(ATLAS))
	if atlas==null or atlas.get_size()!=Vector2i(128,128):return false
	clay.albedo_color=Color("b8ac9c")
	clay.roughness=1.
	surface.shader=preload("res://scenes/dev/wilderness/mill.gdshader")
	surface.set_shader_parameter("atlas",ImageTexture.create_from_image(atlas))
	name="PlainsWindmill"
	position=Meadow.MILL
	scale=Vector3.ONE*Meadow.BLOCK
	for kind in ["Base","Top","Fan"]:
		var mesh:=read_mesh(folder.path_join("SM_New_Windmill_"+kind+".glb"))
		if not mesh:return false
		var part:=MeshInstance3D.new()
		part.mesh=atlas_mesh(mesh)
		parts.append(part)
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
	var plains:=folder.get_base_dir()
	var hay:Mesh
	if (FileAccess.file_exists(plains.path_join(HAY)) and FileAccess.file_exists(plains.path_join(FARM))
			and FileAccess.get_sha256(plains.path_join(HAY))=="37a0c023dce72f40cec9097ac3cc842dc14f77206707b495be6c580078077b34"
			and FileAccess.get_sha256(plains.path_join(FARM))=="5354674413a019082447df8e79692577fe032d763afbbc5394efbe2d7e07a313"):
		hay=read_mesh(plains.path_join(HAY))
	add_child(Yard.new().build(hay,with_bank))
	return true

func _process(delta:float)->void:
	if not paused:fan.rotation.z=fposmod(fan.rotation.z-delta*TAU/18.,TAU)
