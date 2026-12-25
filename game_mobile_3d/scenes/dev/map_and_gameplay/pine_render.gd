extends "res://scripts/mechanic_lab.gd"
## Bind the WorldMap lighting services to the live lab viewport and combat actor.
## No second map, camera, simulation or reference geometry is rendered.
var graphics_hud:=CanvasLayer.new()
var live_graphics:=false
var ambient:Node
var geometry
var terrain_sky:Node
var terrain_light:Node
var actor_fill:Node
var player_light:Node
var far_shadow_review:Node
var canopy_player_cue:Node
var heavy_landing_audio:Node
var runtime:Dictionary
var columns:Dictionary={}
var solid_intervals:Dictionary={}
var map_ready:=false
var vegetation_visible:=true
var _graphics_properties:Dictionary={}

func _get(key:StringName)->Variant:
	return _graphics_properties.get(key)

func _uses_portable_biome()->bool:return false
func is_device_review()->bool:return false
func validated_stone_shelf_corners()->Texture2D:return null

func _load_graphics_profile()->void:
	var defaults:=preload("res://scripts/world_map.gd").new()
	var source:=preload("res://scenes/WorldMap.tscn").instantiate()
	$WorldEnvironment.environment=source.get_node("WorldEnvironment").environment.duplicate()
	for key:String in WorldLook.PRESET.sun_settings:
		$Sun.set(key,source.get_node("Sun").get(key))
	# Keep empty defaults for baked grids, SHA-locked terrain and authored positions.
	for prop in defaults.get_property_list():
		if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and prop.usage & PROPERTY_USAGE_STORAGE:
			_graphics_properties[prop.name]=defaults.get(prop.name)
	for id in [&"biome_graphics",&"scene_lighting_mix",&"additional_lighting_mixes",&"local_mist_region",&"alternate_mist_region",&"night_mist_region",&"additional_mist_region",&"regional_sky_region",&"local_diffuse_region",&"additional_local_diffuse_region"]:
		_graphics_properties[id]=source.get(id)
	for id in [&"projected_sun_shift",&"projected_sun_local_region",&"projected_sun_local_shift",&"projected_path_recovery_region",&"afternoon_lighting_profile",&"afternoon_lighting_sha256"]:
		_graphics_properties[id]=source.get(id)
	_graphics_properties[&"map_layout_path"]="res://scenes/dev/map_and_gameplay/layout.gd"
	_graphics_properties[&"forest_replay_site"]=Vector2(-12.5,-3.5)
	_graphics_properties[&"forest_replay_steps_site"]=Vector2(8.5,-11.5)
	_graphics_properties[&"sculk_surface_sites"]=PackedVector2Array([Vector2(-13,-6),Vector2(10,-11),Vector2(43,17)])
	defaults.free()
	source.free()

func _setup_world_look()->void:
	if not PlayerFactory.uses_private_player() or not get("cover")._field:
		super._setup_world_look()
		return
	live_graphics=true
	_load_graphics_profile()
	_previous_msaa=get_viewport().msaa_3d
	get_viewport().msaa_3d=Viewport.MSAA_2X
	graphics_hud.name="GraphicsHUD"
	graphics_hud.layer=8
	add_child(graphics_hud)
	geometry=preload("res://scripts/world_map_geometry.gd").new()
	add_child(geometry)
	var east_bound:=302 if get("land").include_town else 130
	runtime={"source_bounds":{"min":[-130,0,-130],"max":[east_bound,30,130]},"cells":[],"palette":[],"offset":[0,0,0]}
	$Ground/Mesh.material_override=ShaderMaterial.new()
	$Ground/Mesh.material_override.shader=WorldLook.PRESET.ground_shader
	showcase=preload("pine_showcase.gd").new()
	showcase.name="WorldTime"
	showcase.private_primary=true
	add_child(showcase)
	look=WorldLook.new()
	look.name="WorldLook"
	add_child(look)
	look.materials[&"grass_block"]=get("land").surface
	look.materials[&"pine_needles"]=get("forest").canopy
	look.setup(self)
	if look.atmosphere_review_available():look.toggle_day_composition()
	if look.day_palette_available():look.toggle_day_finish()
	ambient=WorldAmbient.new()
	ambient.name="DirectionalAmbient"
	add_child(ambient)
	ambient.setup(self)
	terrain_sky=preload("res://scripts/world_map_terrain_sky.gd").new()
	add_child(terrain_sky)
	terrain_sky.level=self
	terrain_light=preload("res://scripts/world_map_terrain_transport.gd").new()
	add_child(terrain_light)
	terrain_light.level=self
	canopy_player_cue=preload("res://scripts/world_map_canopy_player_cue.gd").new()
	canopy_player_cue.tree_receiver=get("forest")
	add_child(canopy_player_cue)
	map_ready=true
	showcase.afternoon_lighting=preload("pine_sun.gd").new()
	showcase.setup(self)
	showcase.afternoon_lighting.use_forest_course(self)
	player_light=preload("pine_actor.gd").new()
	add_child(player_light)
	player_light.setup(self)
	for m:ShaderMaterial in look.materials.values():
		m.set_shader_parameter("clouds_enabled",look.direct_clouds_active())
	_update_time_label()

func surface_height(x:float,z:float)->float:
	var basin=get("land")
	return basin.height(x/basin.B,z/basin.B)

func refresh_terrain_cutaway(_focus:Vector3,_delta:=0.,_jumping:=false)->void:
	if map_ready:geometry.reset_cutaway_materials()

func set_grove_visible(value:bool,_point:Vector3)->bool:
	vegetation_visible=value
	return true

func sync_canopy_player_cue()->void:
	if canopy_player_cue:
		canopy_player_cue.sync(self,showcase._lighting_scale(&"canopy_player_cue"),
			showcase.canopy_cue_day_tone_weight(),showcase.canopy_cue_clarity_weight(),
			showcase.canopy_cue_opacity_scale(camera.size),showcase.canopy_cue_shape_weight(),
			showcase.canopy_cue_shape_weight(true))
