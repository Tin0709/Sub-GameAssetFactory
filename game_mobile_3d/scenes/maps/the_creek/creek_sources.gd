extends RefCounted
## Local preview assets stay outside the project and aren't available to exports.

const TerrainSources = preload("res://scripts/world_map_source_terrain.gd")
const CreekTerrain = preload("res://scenes/maps/the_creek/creek_terrain.gd")
const Grove = preload("res://scripts/world_map_grove.gd")
const Geography = preload("res://scenes/maps/the_creek/creek_geography.gd")
const OAK_MATERIAL := preload("res://materials/world_map_grove.gdshader")
const SOURCE_EDITION := "2026-10-25 19-26-25/Game/Spicewood/"
const WATER_FLOW := "Materials/Master/EnvironmentProps/Water/Textures/T_SpicewoodWaterFlow.png"
const FLOW_SHA := "ef15dc05d70b4241082fd33cfca624506f8e127556859bd43a9f230d649ee92d"
const WATER_NORMAL := "Materials/Common/T_WaterNormalShallow.png"
const NORMAL_SHA := "b06be72b9ac55780c713f51629f56a2f0116aa1d150a624443cdd50b0d3a134d"
const WATER_CAUSTICS := "Materials/Master/EnvironmentProps/Water/Textures/T_PixelCaustics.png"
const CAUSTICS_SHA := "4a0026ea45b440358f0046e8eb91cc252b33fcb8fec21e788face659ad0bb559"
const FENCE_MESH := "Art/Environment/PlainsA1/Props/Fence/SM_Fence_Straight.glb"
const FENCE_SHA := "b9d970918f988775c2b51d7b7dcda485297ccc97329f3c21703f7176fa8f3104"
const FENCE_ATLAS := "Materials/Master/Lovika/Overrides/Textures/Overworld/T_OverworldAtlas_D.png"
const FENCE_ATLAS_SHA := "4db8d16e986366be22626ae82e1a9af5382f6987eff0f782ab5a72805292f397"
const TOWN_HOUSE_MESH := "Art/Environment/Town/Architecture/Houses/SM_Town_GenericHouseD.glb"
const TOWN_HOUSE_SHA := "6fbfecd492721cec699183956505464c44268ca05450eddd1e3553ee731e2205"
const TOWN_HOUSE_ATLAS := "Art/Environment/Town/Architecture/VillageMerchant/T_VillageMerchantShop.png"
const TOWN_HOUSE_ATLAS_SHA := "7e856adc66908ab6847fb1c4fe0fb80b96ff9fbd16d4f41e07be1a03db87a1eb"
const AUDIO_EDITION := "extracted/2026-10-26 12-46-42/Game/Spicewood/Audio/Wwise/"
const WATERFALL_AUDIO := "sfx_prop_waterMill_waterfall_lp_Play_00.ogg"
const WATERFALL_SHA := "a1c2b68c3ec94e64db1ad3719ab7749b41c2c4bfd299d1f4880892e9918d7f29"

const TILE_LAYER := {&"grass":0, &"dirt":3, &"rock":4, &"road":4, &"sidewalk":4,
	&"farmland":2, &"gravel":4, &"streambed":4, &"ridge_stone":4, &"ridge_path":4,
	&"farm_track":3, &"farm_court":4, &"harvest":3}
const SURFACE_COLOR := {&"grass":Color("78914d"), &"dirt":Color("a87951"),
	&"rock":Color("807e75"), &"road":Color("393c43"), &"sidewalk":Color("b0a498"),
	&"farmland":Color("6e4731"), &"gravel":Color("8f8877"), &"streambed":Color("7b7770"),
	&"ridge_stone":Color("a19782"), &"ridge_path":Color("a58e6c"),
	&"farm_track":Color("9c7f58"), &"farm_court":Color("8b7e6e"), &"harvest":Color("a78956")}
const SURFACE_TINT := {&"grass":Color.WHITE, &"dirt":Color.WHITE, &"road":Color("77747a"),
	&"rock":Color("cbc5ba"), &"sidewalk":Color("d5cbc0"), &"farmland":Color("bd9b82"),
	&"gravel":Color("b4a89c"), &"streambed":Color("8a9391"), &"ridge_stone":Color.WHITE,
	&"ridge_path":Color("b8a581"), &"farm_track":Color.WHITE, &"farm_court":Color.WHITE,
	&"harvest":Color.WHITE}
const FARM_SURFACES: Array[StringName] = [&"farm_track",&"farm_court",&"farmland",&"harvest"]
const SHORE_SURFACES: Array[StringName] = [&"dirt",&"gravel",&"rock",&"streambed"]

var _assets: Dictionary[String, Node3D] = {}
var _embedded_color_textures: Dictionary[PackedByteArray, Texture2D] = {}
var missing: PackedStringArray
var refined_assets: PackedStringArray
var shared_color_textures := 0
var terrain_verified := false
var oak_variants := 0
var water_verified := false
var caustics_verified := false
var fence_verified := false


func _external_directory(key: String, defaults: String) -> String:
	if not OS.has_feature("editor"):
		return ""
	var configured := OS.get_environment(key)
	var folder := (OS.get_environment("USERPROFILE").path_join(defaults) if configured.is_empty()
		else configured).replace("\\", "/").simplify_path().trim_suffix("/")
	var project := ProjectSettings.globalize_path("res://").simplify_path().replace("\\", "/").trim_suffix("/")
	if not folder.is_absolute_path() or folder.begins_with("res://") or folder.begins_with("user://"):
		return ""
	if folder.to_lower() == project.to_lower() or folder.to_lower().begins_with(project.to_lower() + "/"):
		return ""
	return folder if DirAccess.dir_exists_absolute(folder) else ""


func _verified_texture(path: String, digest: String) -> ImageTexture:
	if not _matches_digest(path,digest):
		return null
	var image := Image.load_from_file(path)
	if image == null or image.is_empty():
		return null
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _matches_digest(path: String, digest: String) -> bool:
	return FileAccess.file_exists(path) and FileAccess.get_sha256(path) == digest


func landscape_materials(terrain: CreekTerrain) -> Dictionary:
	var tiles := TerrainSources.load_tiles()
	terrain_verified = tiles != null and tiles.get_layers() >= 5
	var textures: Array[ImageTexture] = []
	var shoreline: ImageTexture
	var ridge_tread: ImageTexture
	var ridge_bounds := CreekTerrain.ridge_tread_bounds()
	if terrain_verified:
		for index: int in range(5):
			var tile := tiles.get_layer_data(index)
			if tile == null or tile.is_empty():
				terrain_verified = false
				break
			textures.append(ImageTexture.create_from_image(tile))
	if terrain_verified:
		shoreline = ImageTexture.create_from_image(terrain.shoreline_image())
		if OS.get_environment("GAF_THE_CREEK_RIDGE_FINISH") != "baseline":
			ridge_tread = ImageTexture.create_from_image(CreekTerrain.ridge_tread_image())
	var result := {}
	for surface: StringName in SURFACE_COLOR:
		var material := StandardMaterial3D.new()
		material.roughness = .94
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		material.albedo_color = SURFACE_COLOR[surface]
		if terrain_verified and TILE_LAYER.has(surface):
			material.albedo_texture = textures[TILE_LAYER[surface]]
			material.albedo_color = SURFACE_TINT[surface]
		if surface == &"grass" and material.albedo_texture != null:
			var meadow := ShaderMaterial.new()
			meadow.shader = preload("res://scenes/maps/the_creek/creek_meadow.gdshader")
			meadow.set_shader_parameter("source_tile",material.albedo_texture)
			meadow.set_shader_parameter("source_side",textures[1])
			result[surface] = meadow
		elif surface in [&"road",&"sidewalk"] and material.albedo_texture != null:
			var paving := ShaderMaterial.new()
			paving.shader = preload("res://scenes/maps/the_creek/creek_paving.gdshader")
			paving.set_shader_parameter("source_tile",material.albedo_texture)
			paving.set_shader_parameter("road",surface == &"road")
			paving.set_shader_parameter("street_center_z",Geography.ROAD_Z)
			var lot_start := Geography.site_to_world(Geography.MOTEL_LOT.position)
			var lot_end := Geography.site_to_world(Geography.MOTEL_LOT.end)
			paving.set_shader_parameter("motel_lot",Vector4(lot_start.x,lot_start.y,lot_end.x,lot_end.y))
			if surface == &"sidewalk" and OS.get_environment("GAF_THE_CREEK_CIVIC_PAVERS") != "baseline":
				var entry := _site_segment(Geography.CIVIC_PASSAGE[0], Geography.CIVIC_PASSAGE[3])
				var turn := _site_segment(Geography.CIVIC_PASSAGE[3], Geography.CIVIC_PASSAGE[5])
				var yard := Geography.CIVIC_SERVICE_YARD
				var court := Geography.CIVIC_REST_COURT
				paving.set_shader_parameter("civic_refinement", true)
				paving.set_shader_parameter("civic_lane", entry)
				paving.set_shader_parameter("civic_turn", turn)
				paving.set_shader_parameter("civic_yard", _site_segment(yard.position, yard.end))
				paving.set_shader_parameter("civic_court", _site_segment(court.position, court.end))
			result[surface] = paving
		elif FARM_SURFACES.has(surface) and material.albedo_texture != null:
			var farm_ground := ShaderMaterial.new()
			farm_ground.shader = preload("res://scenes/maps/the_creek/creek_farm_ground.gdshader")
			farm_ground.set_shader_parameter("source_tile",material.albedo_texture)
			farm_ground.set_shader_parameter("ground_kind",FARM_SURFACES.find(surface))
			result[surface] = farm_ground
		elif SHORE_SURFACES.has(surface) and material.albedo_texture != null:
			var bank := ShaderMaterial.new()
			bank.shader = preload("res://scenes/maps/the_creek/creek_ground_finish.gdshader")
			bank.set_shader_parameter("source_tile",material.albedo_texture)
			bank.set_shader_parameter("soil_tile",textures[2])
			bank.set_shader_parameter("shoreline",shoreline)
			bank.set_shader_parameter("grid_origin",Vector2(CreekTerrain.X_MIN,CreekTerrain.Z_MIN-0.5))
			bank.set_shader_parameter("grid_size",Vector2(shoreline.get_size()))
			bank.set_shader_parameter("surface_kind",SHORE_SURFACES.find(surface))
			result[surface] = bank
		elif surface in [&"ridge_stone",&"ridge_path"] and material.albedo_texture != null:
			var bedrock := ShaderMaterial.new()
			bedrock.shader = preload("res://scenes/maps/the_creek/creek_bedrock.gdshader")
			bedrock.set_shader_parameter("source_tile",material.albedo_texture)
			if ridge_tread != null:
				bedrock.set_shader_parameter("ridge_detail", true)
				bedrock.set_shader_parameter("ridge_domain", Vector4(ridge_bounds.position.x,
					ridge_bounds.position.y,ridge_bounds.size.x,ridge_bounds.size.y))
			if surface == &"ridge_path":
				bedrock.set_shader_parameter("worn_path",true)
				bedrock.set_shader_parameter("source_dirt",textures[TILE_LAYER[&"dirt"]])
				if ridge_tread != null:
					bedrock.set_shader_parameter("ridge_tread",ridge_tread)
					bedrock.set_shader_parameter("ridge_tread_range",CreekTerrain.RIDGE_TREAD_RANGE)
			result[surface] = bedrock
		else:
			result[surface] = material
	return result


func _site_segment(from: Vector2, to: Vector2) -> Vector4:
	var start := Geography.site_to_world(from)
	var end := Geography.site_to_world(to)
	return Vector4(start.x, start.y, end.x, end.y)


func waterfall_audio() -> AudioStreamOggVorbis:
	var root := _external_directory("MD2_RESEARCH_ROOT", "Desktop/MD2 Research")
	if root.is_empty():
		return null
	var file := root.path_join(AUDIO_EDITION).path_join(WATERFALL_AUDIO)
	if not FileAccess.file_exists(file) or FileAccess.get_sha256(file) != WATERFALL_SHA:
		return null
	var stream := AudioStreamOggVorbis.load_from_file(file)
	if stream != null:
		stream.loop = true
	return stream


func water_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://scenes/maps/the_creek/creek_water.gdshader")
	var root := _external_directory("MD2_RESEARCH_ROOT", "Desktop/MD2 Research")
	if not root.is_empty():
		var art := root.path_join("extracted").path_join(SOURCE_EDITION)
		var flow := _verified_texture(art.path_join(WATER_FLOW), FLOW_SHA)
		var normals := _verified_texture(art.path_join(WATER_NORMAL), NORMAL_SHA)
		var caustics := _verified_texture(art.path_join(WATER_CAUSTICS), CAUSTICS_SHA)
		water_verified = flow != null and normals != null
		caustics_verified = caustics != null
		if water_verified:
			material.set_shader_parameter("flow_map", flow)
			material.set_shader_parameter("water_normals", normals)
		if caustics_verified:
			material.set_shader_parameter("caustics_map", caustics)
			material.set_shader_parameter("caustics_ready", true)
	material.set_shader_parameter("source_ready", water_verified)
	return material


func fence_mesh() -> Mesh:
	var root := _external_directory("MD2_RESEARCH_ROOT", "Desktop/MD2 Research")
	if not root.is_empty():
		var art := root.path_join("extracted").path_join(SOURCE_EDITION)
		var file := art.path_join(FENCE_MESH)
		var atlas := art.path_join(FENCE_ATLAS)
		if _matches_digest(file,FENCE_SHA) and _matches_digest(atlas,FENCE_ATLAS_SHA):
			var imported := _extract_fence_mesh(_read_glb(file))
			if imported != null:
				var material := imported.surface_get_material(0) as StandardMaterial3D
				if material != null and material.albedo_texture != null:
					material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
					fence_verified = true
					return imported
	return _extract_fence_mesh(model("kit","fence"))


func town_house_scale_reference() -> Node3D:
	var root := _external_directory("MD2_RESEARCH_ROOT", "Desktop/MD2 Research")
	if root.is_empty():
		return null
	var edition := root.path_join("extracted").path_join(SOURCE_EDITION)
	var file := edition.path_join(TOWN_HOUSE_MESH)
	if not _matches_digest(file, TOWN_HOUSE_SHA) \
			or not _matches_digest(edition.path_join(TOWN_HOUSE_ATLAS), TOWN_HOUSE_ATLAS_SHA):
		return null
	return _read_glb(file)


func _extract_fence_mesh(object: Node3D) -> Mesh:
	if object == null:
		return null
	var mesh: Mesh
	if object is MeshInstance3D:
		mesh = object.mesh
	else:
		for child: MeshInstance3D in object.find_children("*","MeshInstance3D",true,false):
			mesh = child.mesh
			if mesh != null:
				break
	object.free()
	return mesh


func model(folder: String, id: String, optional := false) -> Node3D:
	var key := folder.path_join(id)
	if not _assets.has(key):
		var root := _external_directory("GAF_THE_CREEK_ASSETS", "Desktop/Dev/Blender BackUp/The Creek/exports")
		if root.is_empty():
			if not optional and not missing.has(key):
				missing.append(key)
			return null
		var object: Node3D
		if OS.get_environment("GAF_THE_CREEK_MATERIALS") != "original":
			var trail_scale := key in ["buildings/east_trail_storehouse","kit/east_trail_notice"] \
				and OS.get_environment("GAF_THE_CREEK_TRAIL_SCALE") != "baseline"
			if (trail_scale or key in ["kit/lamppost","kit/park_notice","kit/motel_sign",
					"kit/orchard_wayfinding","buildings/farm_wagon","buildings/hay_bales"]) \
					and OS.get_environment("GAF_THE_CREEK_TOWN_SCALE") != "baseline":
				object = _read_glb(root.path_join("town_scale").path_join(key + ".glb"),true)
				if object != null:
					object.set_meta(&"town_scale_calibrated",true)
			if folder == "kit" and id in ["footbridge", "culvert", "picnic"] \
					and OS.get_environment("GAF_THE_CREEK_CROSSINGS") != "baseline":
				object = _read_pigmented_glb(root.path_join("crossing_materials").path_join(key + ".glb"),"The Creek - ")
			if folder == "buildings" and id in ["greenhouse","silo","pasture_shelter"] \
					and OS.get_environment("GAF_THE_CREEK_FARM_UTILITIES") != "baseline":
				object = _read_pigmented_glb(root.path_join("farm_utilities").path_join(key + ".glb"),"Farm Utilities - ")
				if object != null and id == "silo":
					object.set_meta(&"calibrated_scale",true)
			if folder == "fire_clearances/buildings" and id == "fire_station" \
					and OS.get_environment("GAF_THE_CREEK_FIRE_MATERIALS") != "baseline":
				var exterior := root.path_join("fire_materials/buildings/fire_station.glb")
				object = _read_pigmented_glb(exterior,"Fire Exterior - ")
			if folder == "buildings" and id == "shops" \
					and OS.get_environment("GAF_THE_CREEK_SHOPS") != "baseline":
				if OS.get_environment("GAF_THE_CREEK_SHOPS_ROOMS") != "baseline":
					object = _read_glb(root.path_join("shops_rooms").path_join(key + ".glb"),true)
					if object != null:
						object.set_meta(&"shops_rooms",true)
						if OS.get_environment("GAF_THE_CREEK_SHOPS_WALLS") != "baseline":
							var walls := root.path_join("shops_wall_finish").path_join(key + ".glb")
							_replace_building_mesh(object,walls,"Shell_Interior_Walls",&"wall_source_glb")
				if object == null:
					object = _read_glb(root.path_join("retail_materials").path_join(key + ".glb"),true)
			if folder == "buildings" and id in ["barn","workshop"] \
					and OS.get_environment("GAF_THE_CREEK_FARM_MATERIALS") != "baseline":
				if id == "workshop" and OS.get_environment("GAF_THE_CREEK_WORKSHOP") != "baseline":
					object = _read_pigmented_glb(root.path_join("workshop_layout").path_join(key + ".glb"),"Workshop - ")
					if object != null:
						object.set_meta(&"workshop_layout",true)
				if object == null:
					object = _read_glb(root.path_join("farm_materials").path_join(key + ".glb"),true)
				if object != null:
					object.set_meta(&"farm_materials",true)
					if id == "barn":
						object.set_meta(&"calibrated_scale",true)
			if object == null and folder in ["kit","buildings"]:
				object = _read_glb(root.path_join("calibrated").path_join(key + ".glb"),true)
				if object != null:
					object.set_meta(&"calibrated_scale",true)
			if object == null:
				object = _read_glb(root.path_join("refined").path_join(key + ".glb"),true)
			if object != null and not refined_assets.has(key):
				refined_assets.append(key)
		if object == null:
			var file := root.path_join(key + ".glb")
			if folder == "cottage_frontages/buildings":
				if id == "house_terracotta" and OS.get_environment("GAF_THE_CREEK_TERRACOTTA_EAVES") != "baseline":
					var roof_variant := root.path_join("terracotta_eaves/buildings").path_join(id + ".glb")
					object = _read_pigmented_glb(roof_variant,"Cottages - ")
				if object == null:
					object = _read_pigmented_glb(file,"Cottages - ")
				if object != null and id in ["house_gray", "house_charcoal", "house_red"] \
						and OS.get_environment("GAF_THE_CREEK_COTTAGE_EAVES") != "baseline":
					var roof := root.path_join("cottage_eaves/buildings").path_join(id + ".glb")
					_replace_building_mesh(object,roof,"Roof_*",&"roof_source_glb","Cottages - ")
			elif folder == "gas_forecourt/buildings":
				object = _read_pigmented_glb(file,"Gas Forecourt - ")
			elif folder == "clinic_approach/kit":
				object = _read_pigmented_glb(file, "Clinic Approach - ")
			else:
				object = _read_glb(file,true)
			if object != null and key == "motel_guest_rooms/buildings/small_motel" \
					and OS.get_environment("GAF_THE_CREEK_MOTEL_ROOF") != "baseline":
				var roof := root.path_join("motel_roof/buildings/small_motel.glb")
				_replace_building_mesh(object,roof,"Roof_*",&"roof_source_glb","Small Motel - ")
		if object == null:
			if not optional and not missing.has(key):
				missing.append(key)
			return null
		_assets[key] = object
	return _assets[key].duplicate() as Node3D


func _replace_building_mesh(building: Node3D, file: String, mesh_pattern: String,
		source_key: StringName, material_prefix := "") -> void:
	var matches := building.find_children(mesh_pattern,"MeshInstance3D",true,false)
	if matches.size() != 1:
		return
	var variant := _read_glb(file,true) if material_prefix.is_empty() else _read_pigmented_glb(file,material_prefix)
	if variant == null:
		return
	var replacement := variant as MeshInstance3D
	if replacement == null:
		var meshes := variant.find_children(mesh_pattern,"MeshInstance3D",true,false)
		if meshes.size() == 1:
			replacement = meshes[0] as MeshInstance3D
	var visual := matches[0] as MeshInstance3D
	if replacement != null and replacement.mesh != null and visual.transform.is_equal_approx(replacement.transform):
		visual.mesh = replacement.mesh
		visual.set_meta(source_key,file)
	variant.free()


func _read_pigmented_glb(file: String, material_prefix: String) -> Node3D:
	var scene := _read_glb(file, true)
	if scene == null:
		return null
	# The imported first material can have COLOR_0 data with the albedo flag off.
	var instances := scene.find_children("*", "MeshInstance3D", true, false)
	if scene is MeshInstance3D:
		instances.append(scene)
	for mesh: MeshInstance3D in instances:
		if mesh.mesh == null:
			continue
		for index in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(index) as StandardMaterial3D
			if material != null and material.resource_name.begins_with(material_prefix):
				material.vertex_color_use_as_albedo = true
	return scene


func _read_glb(file: String, share_color_textures := false) -> Node3D:
	if not FileAccess.file_exists(file):
		return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(file, state) != OK:
		return null
	if share_color_textures:
		_share_color_textures(state)
	var scene := doc.generate_scene(state) as Node3D
	if scene != null:
		scene.set_meta(&"source_glb",file)
	return scene


## Identical embedded color images can share a texture while their material
## parameters, UVs and filtering remain independent. Hash the PNG data rather
## than reading the decoded image back from the rendering device.
func _share_color_textures(state: GLTFState) -> void:
	var json := state.get_json()
	var embedded: Array = json.get("images",[])
	var views: Array = json.get("bufferViews",[])
	var buffers := state.get_buffers()
	var textures := state.get_images()
	var materials := state.get_materials()
	var color_images: Dictionary[Texture2D, bool] = {}
	for resource: Material in materials:
		if resource is StandardMaterial3D:
			for texture: Texture2D in [resource.albedo_texture,resource.emission_texture]:
				if texture != null:
					color_images[texture] = true
	var aliases: Dictionary[Texture2D, Texture2D] = {}
	var hasher := HashingContext.new()
	for i in mini(embedded.size(),textures.size()):
		var image: Dictionary = embedded[i]
		var texture := textures[i]
		if not color_images.has(texture) or image.get("mimeType") != "image/png" or not image.has("bufferView"):
			continue
		var view: Dictionary = views[int(image.bufferView)]
		var start := int(view.get("byteOffset",0))
		var length := int(view.byteLength)
		hasher.start(HashingContext.HASH_SHA256)
		hasher.update(buffers[int(view.buffer)].slice(start,start+length))
		var digest := hasher.finish()
		var shared := _embedded_color_textures.get(digest) as Texture2D
		if shared == null:
			_embedded_color_textures[digest] = texture
		elif shared != texture:
			aliases[texture] = shared
	if aliases.is_empty():
		return
	for resource: Material in materials:
		if resource is StandardMaterial3D:
			if aliases.has(resource.albedo_texture):
				resource.albedo_texture = aliases[resource.albedo_texture]
			if aliases.has(resource.emission_texture):
				resource.emission_texture = aliases[resource.emission_texture]
	shared_color_textures += aliases.size()


func source_oaks() -> Array[Array]:
	var variants: Array[Array] = []
	var root := _external_directory("MD2_RESEARCH_ROOT", "Desktop/MD2 Research")
	if root.is_empty():
		return variants
	var file := root.path_join(Grove.SOURCE_MANIFEST)
	if not FileAccess.file_exists(file):
		return variants
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	if not manifest is Dictionary or manifest.get("schema") != "private_world_map_oaks_v1":
		return variants
	var verify := Grove.new()
	var atlas_path := verify._checked_source_path(root, manifest.get("atlas"), "png")
	if atlas_path.is_empty():
		verify.free()
		return variants
	var atlas := _verified_texture(atlas_path, manifest.atlas.sha256)
	if atlas == null:
		verify.free()
		return variants
	var leaf := ShaderMaterial.new()
	leaf.shader = OAK_MATERIAL
	leaf.set_shader_parameter("use_source_atlas", true)
	leaf.set_shader_parameter("source_atlas", atlas)
	for row: Variant in manifest.get("meshes", []):
		var path := verify._checked_source_path(root, row, "glb")
		var tree := _read_glb(path) if not path.is_empty() else null
		if tree == null:
			continue
		var pieces: Array[Dictionary] = []
		for visual: MeshInstance3D in tree.find_children("*", "MeshInstance3D", true, false):
			if visual.mesh == null:
				continue
			var offset := Transform3D(Basis.IDENTITY, Vector3(.5, 0., .5))
			var local := visual.transform
			var parent := visual.get_parent()
			while parent is Node3D:
				local = parent.transform * local
				parent = parent.get_parent()
			pieces.append({"mesh":visual.mesh, "transform":offset * local, "material":leaf,
				"source_name":path.get_file().get_basename()})
		tree.free()
		if not pieces.is_empty():
			variants.append(pieces)
	verify.free()
	oak_variants = variants.size()
	return variants


func release() -> void:
	for object: Node3D in _assets.values():
		object.free()
	_assets.clear()
	_embedded_color_textures.clear()
