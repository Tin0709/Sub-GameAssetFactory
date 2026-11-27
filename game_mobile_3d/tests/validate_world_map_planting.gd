extends SceneTree
const PlainsPlanting := preload("res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/plains_ground_planting.gd")

var failures:Array[String]=[]
func check(ok:bool,message:String)->void:
	if not ok:failures.append(message);push_error(message)

func check_shrub_atlas(plants: Node) -> void:
	var manifest_path: String = plants.bundle.root.path_join(PlainsPlanting.MANIFEST)
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
	var source_path: String = plants.bundle.root.path_join(manifest.source_directory).path_join(manifest.atlases.shrub.relative)
	var expected := Image.load_from_file(source_path)
	expected.convert(Image.FORMAT_RGBA8)
	expected.fix_alpha_edges()
	for material: ShaderMaterial in plants.materials:
		if material.has_meta("plains_shrub"):
			var atlas: Texture2D = material.get_shader_parameter("atlas")
			check(atlas.get_image().get_data() == expected.get_data(),
				"Shrub coverage samples use padded leaf RGB at fully transparent edges")
			return
	check(false, "Default Plains planting has a shrub atlas")

func check_flower_atlas(plants: Node) -> void:
	var root_path: String = plants.bundle.root
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root_path.path_join(PlainsPlanting.MANIFEST)))
	var source_path := root_path.path_join(manifest.source_directory).path_join(manifest.atlases.flowers.relative)
	var source := Image.load_from_file(source_path)
	source.convert(Image.FORMAT_RGBA8)
	var expected := source.duplicate() as Image
	expected.fix_alpha_edges()
	for material: ShaderMaterial in plants.materials:
		if not material.has_meta("plains_flower"):
			continue
		var atlas: Texture2D = material.get_shader_parameter("atlas")
		var actual := atlas.get_image()
		actual.convert(Image.FORMAT_RGBA8)
		var authored := source.get_data()
		var padded := expected.get_data()
		var runtime := actual.get_data()
		check(runtime.size() == authored.size(), "Flower atlas retains its original extent")
		if runtime.size() != authored.size():
			return
		var preserved_alpha := true
		var correct_rgb := true
		var changed_padding := false
		for i in range(0, authored.size(), 4):
			var transparent := authored[i + 3] == 0
			var expected_rgb := padded if transparent else authored
			preserved_alpha = preserved_alpha and runtime[i + 3] == authored[i + 3]
			for channel in 3:
				correct_rgb = correct_rgb and runtime[i + channel] == expected_rgb[i + channel]
				changed_padding = changed_padding or (transparent and runtime[i + channel] != authored[i + channel])
		check(preserved_alpha, "Flower edge padding keeps all source alpha values")
		check(correct_rgb and changed_padding, "Flower edge sampling pads transparent RGB and keeps visible texels")
		return
	check(false, "Default Plains planting has a flower atlas")

func _initialize()->void:call_deferred("run")
func run()->void:
	var w=load("res://scenes/WorldMap.tscn").instantiate();root.add_child(w)
	for i in 24:await physics_frame
	var plants=w.showcase.get("plants")
	check(plants!=null,"Primary map has the private grass and flower planting")
	if plants==null:w.free();await process_frame;quit(1);return
	check(plants.error.is_empty(),"Existing external Blender bundle loads without extraction")
	var grove_visible: bool = w.grove != null and w.grove.visible
	var canopy_contact: bool = w.look.canopy_contact_active()
	check(plants.get("dense_grass_review")==true,"Dense meadow review is the current default")
	if plants.get("dense_grass_review")==true:
		check(plants.flower_colors == {"pink":79, "blue":62, "white":21, "yellow":34, "orange":21},
			"Default dense meadow includes the five authored flower groups")
		var shrub_support: Dictionary = plants.plains_planting.reserved
		check(plants.placements.size()+plants.fern_reserved_cells.size()+shrub_support.size()==plants.eligible_grass_cells,
			"Every eligible block has a plant or supports a wide fern or shrub")
		var roots:Dictionary={};var full_scale:=true;var supported:=true
		var plains_species := {}
		var plains_count := 0
		var shrub_count := 0
		for row:Dictionary in plants.placements:
			check(not roots.has(row.cell),"One dense patch root per block")
			check(not shrub_support.has(row.cell),"Shrub support cells have clear roots")
			roots[row.cell]=true
			var native_height:float=plants.bundle.meshes[plants.MEDIUM[1]].get_aabb().size.y
			var height_ok:bool=row.bounds.size.y>0. and row.bounds.size.y<=native_height+.001 if plants.grass_splay_active() else absf(row.bounds.size.y-native_height)<.001
			if row.get("plains_plant", false):
				plains_species[row.asset] = true
				plains_count += 1
				if plants.plains_planting.shrub_roots.has(row.cell):
					shrub_count += 1
					var native_shrub_height: float = plants.bundle.meshes[row.asset].get_aabb().size.y
					check(is_equal_approx(row.scale,.85) and is_equal_approx(row.bounds.size.y,.85*native_shrub_height),
						"Shrubs retain their relative native heights at the calibrated uniform scale")
				else:
					check(maxf(row.bounds.size.x,row.bounds.size.z) <= .881,"Flowers and grasses fit their root cell")
			elif not row.get("forest_cover", false) and not row.get("forest_fern", false):
				full_scale=full_scale and is_equal_approx(row.scale,1.) and height_ok
			supported=supported and row.ground_kind.begins_with("grass_") and absf(row.bounds.position.y-w.surface_height(row.root.x,row.root.z))<.002
		check(plains_count == 455 and plains_species.size() == 22 and shrub_count == 14,
			"All authored Plains variants are planted on the current layout")
		check_shrub_atlas(plants)
		check_flower_atlas(plants)
		for cell: Vector2i in shrub_support:
			check(not plants.fern_reserved_cells.has(cell),"Ferns and shrubs reserve different support cells")
		check(full_scale,"Source-scale patches preserve upright height or its pitched projection")
		check(supported,"Dense grass is grounded and never rooted on dirt paths")
		for material:ShaderMaterial in plants.materials:
			check(material.get_shader_parameter("cell_limited_motion")==false,"Native canopy is not clipped to individual cells")
			check(material.get_shader_parameter("ground_mask_enabled")==true,"Canopy clipped away from dirt path surfaces")
		plants.wind_enabled=false
		await process_frame;await process_frame
		plants.set_dense_review(false)
		plants.wind_enabled=true
		var wind_restored:=true
		for strength:float in plants._wind_intensities:wind_restored=wind_restored and strength>0.
		check(wind_restored,"Wind intensity survives a profile switch while wind is disabled")
		check(not plants.dense_grass_review,"Previous clustered flower study remains selectable")
	check(plants.placements.size()>800,"Large meadow carpets and scattered patches exist")
	var occupied:Dictionary={};var bounds_ok:=true;var ground_ok:=true
	for row:Dictionary in plants.placements:
		check(not occupied.has(row.cell),"Each block has only one plant asset")
		occupied[row.cell]=true
		var bounds:AABB=row.bounds
		bounds_ok=bounds_ok and bounds.position.x>=row.cell.x+.01 and bounds.end.x<=row.cell.x+.99 and bounds.position.z>=row.cell.y+.01 and bounds.end.z<=row.cell.y+.99
		ground_ok=ground_ok and absf(bounds.position.y-w.surface_height(row.cell.x+.5,row.cell.y+.5))<.002
	check(bounds_ok,"Every static plant footprint stays inside its own block")
	check(ground_ok,"Plants sit on the actual terrain elevation")
	for color:String in ["pink","yellow","white","purple"]:check(plants.flower_colors.get(color,0)>0,"Flower cluster color "+color)
	check((w.grove != null and w.grove.visible) == grove_visible and w.look.canopy_contact_active() == canopy_contact,
		"Ground planting mode preserves the independent tree and canopy settings")
	check(AudioServer.is_bus_mute(0),"Test remains muted")
	check(w.player.active_clip=="Idle" and w.player.is_on_floor(),"Startup Idle preserved")
	check(plants.materials.size()>0 and plants.interaction.texture!=null,"Shared animated materials and interaction field")
	for material:ShaderMaterial in plants.materials:check(material.get_shader_parameter("cell_limited_motion")==true,"Animated tips bounded to their assigned block")
	var wind_toggle := w.find_child("GrassWind", true, false) as CheckButton
	var contact_toggle := w.find_child("GrassContact", true, false) as CheckButton
	check(wind_toggle!=null and contact_toggle!=null,"Wind/contact controls available")
	if wind_toggle!=null and contact_toggle!=null:
		wind_toggle.button_pressed=false
		check(not plants.wind_enabled and plants.interactions_enabled,"Wind control targets only wind")
		contact_toggle.button_pressed=false
		check(not plants.interactions_enabled,"Contact control targets interaction")
		wind_toggle.button_pressed=true;contact_toggle.button_pressed=true
	plants.interaction.reset();plants.interaction.advance(.1,w.player.global_position,Vector3(7,0,0))
	check(not plants.interaction.active.is_empty(),"Player passage activates recoverable grass field")
	plants.interaction.reset()
	var cliff=plants.interaction.get_script().new()
	check(cliff.get("surface_height_provider")!=null,"Interaction field supports stepped terrain")
	if cliff.get("surface_height_provider")!=null:
		cliff.surface_height_provider=func(x:float,_z:float)->float:return 3. if x>=0. else 0.
		for i in 30:cliff.advance(1./60.,Vector3(-.5,0,0),Vector3(7,0,0))
		check(cliff.sample_at(Vector2(-.8,0)).length()>.01,"Contact bends same-level grass")
		check(cliff.sample_at(Vector2(.8,0)).length()<.0001,"No contact on a cliff three meters above the player")
	print("WORLD_MAP_PLANTING_RESULT ",JSON.stringify({"failures":failures,"planting":plants.snapshot()}))
	w.free();await process_frame;await create_timer(.2).timeout
	quit(0 if failures.is_empty() else 1)
