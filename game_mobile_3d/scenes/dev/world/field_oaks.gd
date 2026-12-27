extends "res://scripts/world_map_grove.gd"
## Read-only adapter to WorldMap's local authoring viewer. Intercept only
## its placement callback. Creek owns the stands and their collision.
var meshes:Array[Mesh]=[]
var offsets:Array[Transform3D]=[]
var canopy:=ShaderMaterial.new()

func open()->bool:
	_canopy_appearance.shader=REVEAL_SHADER
	_canopy_shadow.shader=REVEAL_SHADER
	if not _build_source_oaks(self) or meshes.size()!=4:return false
	canopy.shader=preload("field_spruce.gdshader")
	canopy.set_shader_parameter("atlas",_source_atlas)
	canopy.set_shader_parameter("broadleaf",true)
	var flags=OS.get_cmdline_user_args()
	var base=0. if "oak_raw" in flags or "oak_low" in flags else .245 if "oak_mid" in flags else .325
	canopy.set_shader_parameter("oak_lift",base)
	canopy.set_shader_parameter("tight_walk","tight_walk" in flags)
	if _oak_leaf_mips:
		canopy.set_shader_parameter("oak_tips",_oak_leaf_mips)
		canopy.set_shader_parameter("has_tips",true)
	canopy.set_shader_parameter("sunlit_needles","oak_raw" not in flags)
	return true

func _place_tree(_level:Node3D, tree:Node3D, _placement:Vector4)->bool:
	if meshes.size()<4:
		var shapes=tree.find_children("*","MeshInstance3D",true,false)
		if shapes.size()!=1:
			tree.free()
			return false
		var shape=shapes[0]
		var local=shape.transform
		var parent=shape.get_parent()
		while parent!=tree:
			local=parent.transform*local
			parent=parent.get_parent()
		meshes.append(shape.mesh)
		offsets.append(local)
	tree.free()
	return true

func _build_source_spruce(_level:Node3D,_root:String)->void:
	# The First Morning viewer already handles these.
	pass
