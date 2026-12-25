extends SceneTree
## Run with the local Forest assets, --audio-driver Dummy --fixed-fps 60.
## Compare actual runtime values. A serialized profile alone misses day/night transitions.
const HOURS:=[12.,0.,1.,2.,2.5,3.,4.,5.,5.5,6.,7.,8.,9.,10.,11.,13.,14.,15.,16.,16.5,17.,18.,18.75,19.,19.5,20.,21.,22.,23.,12.]
var errors:=0
var expected:Dictionary={}
var controls:Dictionary={}
var sliders:Dictionary={}
var snapshots:Dictionary={}
var available:Array=[]
var review:=OS.get_environment("PINE_GRAPHICS_REVIEW")

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,label:String)->void:
	if ok:return
	errors+=1
	printerr("FAIL ",label)

func frame_state(app:Node)->Dictionary:
	var sun:DirectionalLight3D=app.get_node("Sun")
	var env:Environment=app.get_node("WorldEnvironment").environment
	var camera:Camera3D=app.get_node("Camera3D")
	var sc=app.showcase
	var sky=app.get_node_or_null("SpruceSkyVisibility")
	var canopy:Vector4
	var fill:Vector2
	var tree:float
	if sky:
		canopy=Vector4(sky.applied_strength,sky.applied_edge_fill,sky.applied_sky_color,sky.applied_edge_return)
		fill=sky.applied_ground_fill
		tree=sky.applied_tree_strength
	else:
		var current:Dictionary=sc.details._old
		canopy=Vector4(current.gaf_spruce_sky_region.w,current.gaf_canopy_edge_fill,current.gaf_canopy_sky_color,current.gaf_canopy_edge_return)
		fill=current.gaf_canopy_ground_fill
		tree=current.gaf_grove_sky_strength
	return {"energy":sun.light_energy,"color":sun.light_color,"direction":sun.global_basis.z,
		"canopy":canopy,"fill":fill,"tree":tree,
		"shadow":sun.shadow_opacity,"bias":sun.shadow_bias,"normal":sun.shadow_normal_bias,
		"reach":sun.directional_shadow_max_distance,"ambient":env.ambient_light_energy,
		"sky":env.ambient_light_color,"exposure":env.tonemap_exposure,"contrast":env.adjustment_contrast,
		"saturation":env.adjustment_saturation,"fog":env.fog_density,"lamp":sc._player_light.light_energy,
		"grass":sc.plants.grass_light._ground_sky_state,"projection":Vector2(camera.near,camera.far)}

func run()->void:
	var cap:=Engine.max_fps
	var mute:=AudioServer.is_bus_mute(0)
	for pine in [false,true]:
		var file:="dev/map_and_gameplay/MapAndGameplay" if pine else "WorldMap"
		var app=load("res://scenes/"+file+".tscn").instantiate()
		if pine and "--with-town" in OS.get_cmdline_user_args():app.include_town=true
		root.add_child(app)
		current_scene=app
		for i in 14:await process_frame
		var sc=app.showcase
		if not sc or not sc.get("_settings") or not sc.plants:
			printerr("Forest graphics and verified assets required")
			quit(2)
			return
		var menu=sc._settings
		var types:Dictionary={}
		var ranges:Dictionary={}
		for key in menu._widgets:types[key]=menu._widgets[key].get_class()
		for key in sc._lighting_sliders:
			var s:HSlider=sc._lighting_sliders[key]
			ranges[key]=Vector3(s.min_value,s.max_value,s.step)
		if not pine:
			controls=types
			sliders=ranges
			for key in sc._lighting_sliders:
				if sc._lighting_sliders[key].editable:available.append(key)
		else:
			for key in available:
				check(sc._lighting_sliders.has(key) and sc._lighting_sliders[key].editable,"missing control %s"%key)
			check(app.live_graphics,"WorldMap renderer")
			check(controls==types and controls.size()>350,"all settings and types")
			check(sliders==ranges and sliders.size()>270,"lighting control ranges")
			check(sc._preset_path(0).contains("pine_valley"),"separate preset paths")
			check(app.land.surface.get_shader_parameter("source_terrain_tiles")==sc._source_terrain_tiles and sc._source_terrain_tiles!=null,"live terrain atlas")
			check(app.player_light.is_active() and app.player_light._sky.size()==18,"actor probe coverage")
			check(sc.details.field_ready and app.forest.canopy.get_shader_parameter("filtered_atlas"),"local shade field and filtered leaves")
			check_grass(app.cover,true)
			app.cover.set_grass_lighting(false)
			check_grass(app.cover,false)
			app.cover.set_grass_lighting(true)
			check_grass(app.cover,true)
		if not review.is_empty():
			app.get_node("HUD").hide()
			if pine:
				app.graphics_hud.hide()
				app.get_node("MapHUD").hide()
				app.get_node("CombatHUD").hide()
		for h in HOURS:
			sc.set_hour(h)
			for j in 4:await process_frame
			var measured:=frame_state(app)
			if not pine:expected[h]=measured
			else:
				for k in measured:
					var a=measured[k]
					var b=expected[h][k]
					var same:bool=is_equal_approx(a,b) if a is float else a.is_equal_approx(b)
					check(same,"%s %s %s vs %s"%[h,k,a,b])
			if not review.is_empty() and h in [12.,7.,22.]:
				await RenderingServer.frame_post_draw
				var img:=root.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				if root.use_hdr_2d:img.linear_to_srgb()
				img.resize(640,386,Image.INTERPOLATE_LANCZOS)
				if pine:
					var pair:=Image.create_empty(1280,386,false,Image.FORMAT_RGB8)
					pair.blit_rect(snapshots[h],Rect2i(0,0,640,386),Vector2i.ZERO)
					pair.blit_rect(img,Rect2i(0,0,640,386),Vector2i(640,0))
					pair.save_webp(review.path_join("pine-compare-%d.webp"%int(h)),false,.93)
				else:snapshots[h]=img
		if pine:
			app.get_node("HUD").show()
			app._sync_hud()
			menu.gear.pressed.emit()
			await process_frame
			check(menu.panel.is_visible_in_tree(),"open gear")
			for k in [0,2]:
				menu._widgets["compare-original-combined-graphics-b"].pressed.emit()
				await process_frame
				check(app.look.stage==k,"graphics comparison")
			var gain:HSlider=sc._lighting_sliders["daylight_bounce"]
			var saved:=gain.value
			gain.value=1. if saved<.5 else 0.
			for j in 2:await process_frame
			check(is_equal_approx(app.land.surface.get_shader_parameter("daylight_bounce"),gain.value),"terrain receives edits")
			gain.value=saved
			menu.search.grab_focus()
			check(app.player.scripted_input,"no movement during search")
			menu.search.text="cỏ"
			await process_frame
			menu.search.text=""
			menu.search.release_focus()
			check(not app.player.scripted_input,"release movement after search")
			var tree:CheckButton=sc._spruce_toggle
			sc.set_hour(16.5)
			for j in 4:await process_frame
			tree.button_pressed=false
			for j in 2:await process_frame
			check(not app.forest.visible,"hide trees")
			check(frame_state(app).canopy==Vector4.ZERO,"no residual canopy shading")
			tree.button_pressed=true
			for j in 2:await process_frame
			check(frame_state(app).canopy.x>0.,"restore canopy shading")
			var location:Vector3=app.player.position
			Input.action_press("move_forward")
			for j in 18:
				await process_frame
				var published:Vector3=sc.details._old.gaf_spruce_sky_camera
				check(published.distance_to(app.camera.global_position)<.01,"canopy camera while walking")
			Input.action_release("move_forward")
			check(app.player.position.distance_to(location)>.1,"camera movement exercised")
			check(app.forest.visible,"restore trees")
			for idx in [0,1,2,3,2]:
				sc._skin_picker.select(idx)
				sc._skin_picker.item_selected.emit(idx)
				await process_frame
				check(sc._skin_picker.selected==idx,"skin %d"%idx)
			menu._widgets["night"].pressed.emit()
			for j in 30:await process_frame
			check(sc.hour>=20. or sc.hour<5.,"night control %s"%sc.hour)
			check(absf(app.clock.slider.value-sc.hour*60.)<=1.,"clock sync")
			app.player_light.set_source_field(true)
			check(app.player_light.source_field_active,"dynamic sky on Jade")
			app.player_light.set_source_field(false)
			app._visit_town()
			for j in 6:await process_frame
			if app.include_town:
				check(app.town.ready and app.town.mat.get_shader_parameter("clouds_enabled")==app.look.direct_clouds_active(),"Pine Hollow illumination")
			else:
				check(app.town==null and not menu._widgets["keys-help"].text.contains("thị trấn"),"Forest only")
			menu.handle_escape()
			check(not menu.panel.visible,"escape")
		app.queue_free()
		for j in 5:await process_frame
		AudioServer.set_bus_mute(0,mute)
		Engine.max_fps=cap
	print("PINE GRAPHICS | controls ",controls.size()," sliders ",sliders.size()," moments ",HOURS.size()," errors ",errors)
	quit(1 if errors else 0)

func check_grass(cover:Node,lit:bool)->void:
	var fans:=0
	var casting:=0
	for tile in cover.live.values():
		for plant in tile.get_children():
			var kind:int=plant.get_meta("kind")
			if kind<3 or kind>=cover.FIRST_FLOWER:continue
			fans+=plant.multimesh.instance_count
			if plant.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
				casting+=plant.multimesh.instance_count
	check(fans>0 and casting==(fans if lit else 0),"dense fan shadows %d of %d"%[casting,fans])
	print("PINE CARPET | roots ",fans," casting ",casting)
