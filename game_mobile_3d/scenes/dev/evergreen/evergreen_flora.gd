## Optional species use the same private manifest and materials as Forest.
## Indices 0..2 remain reserved for MedGrass, MedGrass2 and TallGrass.
extends RefCounted
const Cover := preload("res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/forest_cover_grass.gd")
const Plains := preload("res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/plains_ground_planting.gd")
const NAMES := ["ForestA1 | SM_FA1_MedGrass_Cover", "ForestA1 | SM_FA1_MedGrass2_Cover",
		"ForestA1 | SM_FA1_TallGrass_Cover", "PlainsA1 | SM_AzureBluetFlower_A",
		"PlainsA1 | SM_CornflowerBlue_A", "PlainsA1 | SM_OxeyeDaisy_A",
		"PlainsA1 | SM_Dandelion_A", "PlainsA1 | SM_TulipOrange_A", "PlainsA1 | SM_TulipPink_A",
		"CampA1 | SM_CA1_TulipRed", "MD2 | SM_TPT_Purpleflower_S",
		"MD2 | SM_Fern_02_Small", "MD2 | SM_Fern_01_Large", "PRIVATE COMPOSITE | Native grass fan 00"]
const FERN := 11
const LARGE := 12
const FAN := 13
# The red cup is a colour match for the small red field poppy.
const SPRITES := {"azure_bluet": 3, "cornflower": 4, "oxeye_daisy": 5, "dandelion": 6,
		"orange_tulip": 7, "pink_tulip": 8, "red_tulip": 9, "poppy": 9, "allium": 10,
		"fern": FERN, "large_fern_bottom": LARGE, "large_fern_top": LARGE}
const CAMP := "CampA1/Nature/Foliage"
const RED := {"file":"SM_CA1_TulipRed.glb",
		"sha256":"a0f15fd2c5b30aba1cd8331777c36a95d65e561f902b5b140e4f43919cb1b199"}
const ATLAS := {"file":"T_CampFoliage.png",
		"sha256":"f603e0fc04a1f79b653d1158c424d4d378271b090e6c8e7048d2a91542fb5e5a"}


static func load_into(bundle: RefCounted, source: RefCounted) -> void:
	var ids := PackedStringArray()
	for i in range(3, 9):
		ids.append(NAMES[i].get_slice(" | ", 1))
	Plains.load_species(bundle, ids)
	Cover.load_fern_variants(bundle, false)
	# Reuse the arena's four verified cards and captured inclinations, but
	# keep its wind, combat stencil and material bindings out of this scene.
	var fan: Mesh = source.meshes.get(NAMES[FAN])
	if fan and fan.get_surface_count() == 1:
		var patch := fan.duplicate() as ArrayMesh
		var turf := ShaderMaterial.new()
		turf.shader = Cover.PlantShader
		var ref := fan.surface_get_material(0) as ShaderMaterial
		for param in ["atlas", "cutoff", "base_tint", "tip_tint", "wind_direction", "frequency"]:
			turf.set_shader_parameter(param, ref.get_shader_parameter(param))
		turf.set_shader_parameter("wind_intensity", float(bundle.data.motion.intensity))
		turf.set_shader_parameter("tinted_grass", true)
		turf.set_shader_parameter("splayed_rest_motion", true)
		patch.surface_set_material(0, turf)
		bundle.meshes[NAMES[FAN]] = patch
		bundle.materials.append(turf)
	var directory: String = bundle.root.path_join(Cover.ENVIRONMENT).path_join(CAMP)
	var path := Cover.checked_file(bundle, directory, RED, "glb")
	var bitmap := Cover.checked_file(bundle, directory, ATLAS, "png")
	if not path.is_empty() and not bitmap.is_empty():
		var image := Image.load_from_file(bitmap)
		if image and not image.is_empty():
			image.fix_alpha_edges()
			var mat := Cover.plant_material(bundle, image)
			var red := Cover.load_mesh(path, mat, true, Vector2(.4, 1.2))
			if red:
				_register(bundle, 9, red, mat)
	# The arena owns its original surface, wind clock and interaction textures.
	var purple: Mesh = source.meshes.get(NAMES[10])
	if purple and purple.get_surface_count() == 1:
		var original := purple.surface_get_material(0) as ShaderMaterial
		if original and original.shader == Cover.PlantShader:
			var copy := purple.duplicate() as ArrayMesh
			var mat := original.duplicate() as ShaderMaterial
			copy.surface_set_material(0, mat)
			_register(bundle, 10, copy, mat)


static func _register(bundle: RefCounted, index: int, mesh: Mesh, mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("tinted_grass", false)
	mat.set_meta("plains_flower", true)
	mat.set_meta("plains_foliage_transmission", .10)
	bundle.meshes[NAMES[index]] = mesh
	bundle.materials.append(mat)
