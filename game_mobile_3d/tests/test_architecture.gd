extends SceneTree
var lab
var errors:=0

func _initialize()->void:
	call_deferred("test")

func check(ok:bool,note:String)->void:
	if not ok:
		push_error(note)
		errors+=1

func press(key:Key)->void:
	var event:=InputEventKey.new()
	event.keycode=key
	event.pressed=true
	lab._unhandled_input(event)

func mouse(at:Vector2,down:bool)->void:
	var event:=InputEventMouseButton.new()
	event.position=at
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=down
	root.push_input(event,true)

func scrub_test()->void:
	var slider:HSlider=lab.panel.clock
	var light=lab.lighting
	check(slider.value==720 and light.minutes==720,"Opens at noon")
	lab.pick(lab.camera.unproject_position(lab.mill.to_global(Vector3(0,6.5,3.3))))
	var bar:=slider.get_global_rect()
	var point:=bar.get_center()
	# The slider measures drag deltas from the initial grab point.
	var start:=point-Vector2(lab.panel.TRACK.size.x*.5*lab.panel.ratio,0.)
	var end:=point+Vector2(bar.size.x*.5-1.,0.)
	mouse(start,true)
	check(light.minutes==0,"Slider left edge")
	var midnight:Basis=light.sun.basis
	var night:float=light.sun.light_energy
	var drag:=InputEventMouseMotion.new()
	drag.button_mask=MOUSE_BUTTON_MASK_LEFT
	drag.position=end
	drag.relative=end-start
	root.push_input(drag,true)
	check(light.minutes==1440 and light.sun.basis.is_equal_approx(midnight) and is_equal_approx(light.sun.light_energy,night),"Wrap midnight")
	drag.position=point
	drag.relative=point-end
	root.push_input(drag,true)
	mouse(point,false)
	check(absi(light.minutes-720)<10 and not lab.sample.is_empty(),"Drag back without disturbing UV pick")
	slider.value=593
	check(light.minutes==593 and light.phase==-1 and lab.panel.timestamp(light.minutes)=="09:53","Custom time")
	var key:=InputEventKey.new()
	key.keycode=KEY_RIGHT
	key.pressed=true
	root.push_input(key,true)
	check(light.minutes==594,"Fine adjustment with arrow key")
	key.pressed=false
	root.push_input(key,true)
	press(KEY_T)
	slider.value=597
	check(light.env.tonemap_exposure==1.,"Raw view stays neutral")
	press(KEY_L)
	check(light.minutes==720 and light.phase==1,"Next preset from custom time")
	for minute in range(0,1441,5):
		slider.value=minute
		check(light.sun.basis.is_finite() and light.sun.basis.z.y>0. and is_finite(light.sun.light_energy),"Lighting at "+str(minute))
	press(KEY_R)

func catalog_test()->void:
	var expected:=[1103,948,746,3240,2889,8734]
	lab.panel.clock.value=935
	press(KEY_T)
	var base_atlas:Texture2D=lab.atlas
	for index in range(1,6):
		press(KEY_E)
		await process_frame
		check(lab.building==index and lab.preview.visible and not lab.mill.visible,"Open reference %d"%index)
		if lab.building!=index:continue
		check(lab.ref_count==expected[index],"Source triangle count")
		check(lab.mode==1 and lab.lighting.minutes==935 and lab.lighting.env.tonemap_exposure==1.,"Retain light and material")
		check(is_zero_approx(lab.preview.to_global(lab.bounds.position).y),"Level base")
		check(lab.atlas.get_size()==Vector2(128,128) and lab.atlas==lab.material.get_shader_parameter("atlas"),"Bound atlas")
		check(lab.sample.is_empty() and not lab.match_tile,"Cleared last selection")
		var center:=root.get_visible_rect().get_center()
		lab.pick(center)
		check(not lab.sample.is_empty(),"Indexed hit on "+lab.title())
		if not lab.sample.is_empty():
			check(lab.sample.piece==lab.preview and lab.sample.triangle<lab.ref_count and lab.sample.density>0.,"Picked face")
			check(lab.reference_pixels.get_pixelv(Vector2i(lab.sample.pixel)).a>=.5,"Visible texel")
			press(KEY_A)
			check(lab.material.get_shader_parameter("highlight"),"Tile match")
			await process_frame
		for i in [1,2,3,0]:
			press(KEY_1+i)
			check(lab.sample.is_empty() and lab.camera.global_transform.is_finite(),"Frame preset")
			for vertex:Vector3 in lab.reference_arrays[Mesh.ARRAY_VERTEX]:
				var at:Vector3=lab.preview.to_global(vertex)
				if not root.get_visible_rect().has_point(lab.camera.unproject_position(at)) or lab.camera.is_position_behind(at):
					check(false,"Camera clipping "+lab.title())
					break
		press(KEY_G)
		check(not lab.ground.visible and lab.preview.visible,"Isolated model")
		press(KEY_G)
	press(KEY_E)
	check(lab.building==0 and lab.mill.visible and not lab.preview.visible and lab.atlas==base_atlas,"Return to rotor")
	lab.library.available[5]=false
	press(KEY_Q)
	check(lab.building==4,"Skip missing entry")
	lab.library.available[5]=true
	lab.command("item0")
	press(KEY_R)

func check_finish(piece:MeshInstance3D)->void:
	var source:=piece.mesh.surface_get_material(0) as BaseMaterial3D
	var shader:=piece.material_override as ShaderMaterial
	check(source.ao_enabled and source.ao_on_uv2 and source.ao_texture!=null,"Embedded contact layer")
	check(shader.get_shader_parameter("has_joinery")==true and shader.get_shader_parameter("joinery_map")==source.ao_texture,"Detail map binding")
	var arrays:=piece.mesh.surface_get_arrays(0)
	var detail:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	check(detail.size()==arrays[Mesh.ARRAY_VERTEX].size(),"UV2 coverage")
	for point in detail:
		if not Rect2(0,0,1,1).has_point(point):
			check(false,"Out-of-bounds detail address")
			break

func meadow_test()->void:
	var f=lab.furniture
	press(KEY_7)
	check(f.group==f.ORIGINAL and f.pieces.size()==6,"Meadow shortcut")
	if f.group!=f.ORIGINAL:return
	var top:float=(f.pieces[1].global_transform*f.pieces[1].mesh.get_aabb()).end.y
	check(is_equal_approx(top,(f.pieces[5].global_transform*f.pieces[5].mesh.get_aabb()).position.y),"Lamp on cabinet")
	for i in 6:
		lab.command("prop"+str(i+1))
		check(f.solo==i and lab.atlas==f.textures[i],"Original single")
		check_finish(f.pieces[i])
		press(KEY_4)
		lab.pick(root.get_visible_rect().get_center())
		check(lab.sample.get("index",-1)==i and absf(lab.sample.get("density",0.)-16.)<.02,"Meadow UV "+str(i))
		press(KEY_ESCAPE)
		press(KEY_C)
		if i==5:
			check(f.pair_row.is_empty(),"Lamp has no peer")
			continue
		check(f.pieces.size()==7 and not f.pair_row.is_empty(),"Comparison loaded")
		check(not f.pieces[-1].material_override.get_shader_parameter("has_joinery"),"Reference stays unchanged")
		for j in 4:
			press(KEY_1+j)
			var left:MeshInstance3D=f.pieces[i]
			var right:MeshInstance3D=f.pieces[-1]
			var axis:Vector3=lab.camera.basis.x
			var gap:=axis.dot(right.to_global(right.mesh.get_aabb().get_center())-left.to_global(left.mesh.get_aabb().get_center()))
			for p:MeshInstance3D in [left,right]:
				check(p.visible and p.scale.is_equal_approx(lab.mill.scale),"Equal scales")
				gap-=p.mesh.get_aabb().size.dot((p.basis.transposed()*axis).abs())*.5
			check(gap>0,"Comparison side order")
		press(KEY_C)
		check(f.pieces.size()==6 and f.arrays.size()==6 and f.textures.size()==6 and f.pixels.size()==6,"Detach peer")
	lab.command("prop0")
	press(KEY_C)
	lab.command("prop4")
	check(f.solo==3 and f.pieces.size()==7 and f.item(6).atlas==1,"Keep comparison when changing item")
	check(lab.mode==1 and lab.lighting.minutes==861,"Meadow preserves clock / mode")
	print("Meadow checked=6 pairs=5")

func hearth_test()->void:
	var f=lab.furniture
	press(KEY_8)
	check(f.group==f.HEARTH and f.pieces.size()==16,"Hearth shortcut")
	if f.group!=f.HEARTH:return
	check(lab.ref_count==10896,"Hearth geometry")
	press(KEY_J)
	check(f.solo==4 and lab.jade.visible,"Jade starts beside double bed")
	press(KEY_J)
	check(not lab.jade.visible and f.solo==4,"Hide scale without changing item")
	press(KEY_J)
	press(KEY_2)
	var zoom:float=lab.camera.size
	lab.command("prop6")
	check(lab.part==1 and is_equal_approx(lab.camera.size,zoom),"Keep front scale")
	var pairs:=0
	for i in 16:
		lab.command("prop"+str(i+1))
		check(f.solo==i and lab.atlas==f.textures[i],"Hearth solo "+str(i))
		check_finish(f.pieces[i])
		var piece:MeshInstance3D=f.pieces[i]
		check(piece.scale.is_equal_approx(lab.mill.scale),"Block units")
		check(piece.material_override.get_shader_parameter("lit_shade")== (i in [6,15]),"Only lamps glow")
		for j in 4:
			press(KEY_1+j)
			check(lab.jade.visible and is_zero_approx(lab.jade.global_position.y),"Jade on floor")
			var box:AABB=piece.global_transform*piece.mesh.get_aabb()
			var axis:Vector3=lab.camera.basis.x
			check(axis.dot(lab.jade.global_position-box.get_center())>box.size.dot(axis.abs())*.5+.55,"Jade clearance")
			for y in [0.,1.74]:
				check(root.get_visible_rect().has_point(lab.camera.unproject_position(lab.jade.global_position+Vector3.UP*y)),"Jade in frame")
			for vertex:Vector3 in f.arrays[i][Mesh.ARRAY_VERTEX]:
				var pos:=piece.to_global(vertex)
				if lab.camera.is_position_behind(pos) or not root.get_visible_rect().has_point(lab.camera.unproject_position(pos)):
					check(false,"Hearth clipping "+piece.name)
					break
		lab.pick(lab.camera.unproject_position(piece.to_global(piece.mesh.get_aabb().get_center())))
		check(lab.sample.get("index",-1)==i and absf(lab.sample.get("density",0.)-16.)<.02,"Hearth UV "+str(i))
		press(KEY_ESCAPE)
		press(KEY_C)
		if i in [2,4,5,6,8,9,10]:
			check(not f.pair_row.is_empty() and f.pieces.size()==17 and not lab.jade.visible,"Hearth peer")
			check(not f.pieces[-1].material_override.get_shader_parameter("has_joinery"),"Hearth peer stays unchanged")
			press(KEY_C)
			pairs+=1
		check(f.pieces.size()==16 and f.pair_row.is_empty(),"Restore Hearth")
	lab.command("prop0")
	check(not lab.jade.visible,"Hide Jade in full set")
	press(KEY_C)
	check(f.solo==5 and f.pieces.size()==17,"Hearth default pair")
	print("Hearth checked=16 pairs=",pairs)

func furniture_test()->void:
	var f=lab.furniture
	var expected:=[304,356,432,680,972,350]
	var inspected:=0
	lab.panel.clock.value=861
	press(KEY_T)
	press(KEY_F)
	for group in expected.size():
		await process_frame
		check(f.group==group and not lab.mill.visible and not lab.preview.visible,"Set "+str(group))
		if f.group!=group:return
		check(lab.ref_count==expected[group] and lab.sample.is_empty(),"Set triangles / clean state")
		check(lab.mode==1 and lab.lighting.minutes==861,"Keep display and clock")
		for i in f.pieces.size():
			var piece:MeshInstance3D=f.pieces[i]
			check(is_equal_approx(piece.scale.x,lab.mill.scale.x),"Native scale")
			var box:=piece.global_transform*piece.mesh.get_aabb()
			check(absf(box.position.y-f.item(i).pos.y*lab.mill.scale.x)<.0001,"Display height")
			for j in i:
				var other:MeshInstance3D=f.pieces[j]
				check(not box.grow(-.001).intersects(other.global_transform*other.mesh.get_aabb()),"Separate props")
		if group==1:
			var cup:MeshInstance3D=f.pieces[3]
			lab.pick(lab.camera.unproject_position(cup.to_global(cup.mesh.get_aabb().get_center())))
			check(lab.sample.get("index",-1)==3 and lab.atlas==f.textures[3],"Cup above table")
			press(KEY_A)
			check(cup.material_override.get_shader_parameter("highlight") and not f.pieces[0].material_override.get_shader_parameter("highlight"),"Only the matching atlas")
			press(KEY_I)
			check(f.solo==3 and lab.sample.is_empty(),"Isolate hit")
			press(KEY_I)
			check(f.solo==-1,"Return to set")
		for i in f.pieces.size():
			lab.command("prop"+str(i+1))
			check(f.solo==i and lab.atlas==f.textures[i],"Atlas and solo")
			for j in f.pieces.size():check(f.pieces[j].visible==(j==i),"Single visible item")
			var piece:MeshInstance3D=f.pieces[i]
			var hit:=false
			for view in 4:
				press(KEY_1+view)
				for vertex:Vector3 in f.arrays[i][Mesh.ARRAY_VERTEX]:
					var pos:=piece.to_global(vertex)
					if not root.get_visible_rect().has_point(lab.camera.unproject_position(pos)) or lab.camera.is_position_behind(pos):
						check(false,"Prop clipping "+piece.name)
						break
				if not hit:
					lab.pick(root.get_visible_rect().get_center())
					if not lab.sample.is_empty():
						check(lab.sample.piece==piece and lab.sample.triangle<lab.ref_count and lab.sample.density>0.,"Valid prop triangle")
						hit=true
						inspected+=1
			check(hit,"UV hit "+str(f.item(i).title))
		lab.command("prop0")
		press(KEY_E)
	if f.available[f.ORIGINAL]:
		meadow_test()
		press(KEY_E)
	if f.available[f.HEARTH]:
		hearth_test()
		press(KEY_E)
	check(inspected==27 and f.group==0 and f.pair_row.is_empty(),"Every prop / wrap")
	f.available[1]=false
	press(KEY_E)
	check(f.group==2,"Skip missing furniture")
	f.available[1]=true
	press(KEY_F)
	check(f.group==-1 and f.pieces.is_empty() and lab.mill.visible,"Release set")
	lab.command("item3")
	press(KEY_F)
	check(f.group==2,"Recall set")
	press(KEY_R)
	check(f.solo==-1 and lab.mode==0 and lab.lighting.minutes==720,"Reset furniture")
	press(KEY_F)
	check(lab.building==3 and lab.preview.visible and lab.ref_count==3240,"Restore building")
	lab.command("item0")
	print("Furniture checked=",inspected)

func test_frame_budget()->void:
	if DisplayServer.get_name()=="headless":
		check(lab.saved_fps==-1,"No render cap in headless tests")
		return
	root.focus_entered.emit()
	check(Engine.max_fps==15 and OS.low_processor_usage_mode,"Static viewer draws on change")
	check(lab.panel.targets.has("fps"),"FPS switch")
	press(KEY_P)
	lab.apply_budget()
	check(Engine.max_fps==30,"Rotor animation")
	press(KEY_P)
	var drag:=InputEventMouseMotion.new()
	drag.button_mask=MOUSE_BUTTON_MASK_RIGHT
	lab._input(drag)
	lab.apply_budget()
	check(Engine.max_fps==48,"Drag respects lower initial frame cap")
	var initial:int=lab.active_fps
	lab.toggle_fps()
	check(lab.frame_budget()==(120 if initial==60 else 60) and Engine.max_fps==48,"Fast mode respects external cap")
	lab.toggle_fps()
	root.focus_exited.emit()
	check(Engine.max_fps==10,"Focus loss overrides active drag")
	root.focus_entered.emit()
	check(Engine.max_fps==15,"Idle on return")

func test()->void:
	var saved:=Engine.max_fps
	var previous_low_power:=OS.low_processor_usage_mode
	if DisplayServer.get_name()!="headless":Engine.max_fps=48
	lab=load("res://scenes/dev/architecture/ArchitectureLab.tscn").instantiate()
	lab.set_meta("legacy_inspector",true) # Coordinate fixtures for the original inspector.
	root.add_child(lab)
	current_scene=lab
	for i in 10:await process_frame
	if not is_instance_valid(lab.mill):
		check(OS.get_cmdline_user_args().has("missing"),"Expected private references")
		check(not lab.is_processing_unhandled_input(),"No controls without a source")
		print("MISSING SOURCE errors=",errors)
		quit(errors)
		return
	test_frame_budget()
	check(lab.grass_ready and lab.counts==[1103,240,531,332],"Verified mill and turf")
	check(lab.ground.mesh is PlaneMesh and lab.ground.position==lab.mill.position,"Flat ground")
	check(not lab.mill.has_node("Yard/Bank") and lab.mill.has_node("Yard/GrainBins"),"Level yard")
	var floor_mat:StandardMaterial3D=lab.ground.material_override
	check(floor_mat.albedo_texture.get_size()==Vector2.ONE*16*lab.PATCH and floor_mat.texture_repeat,"Grass patch")
	check(is_equal_approx(lab.ground.mesh.size.x/floor_mat.uv1_scale.x/lab.PATCH,lab.mill.scale.x),"Grass block scale")
	check(lab.atlas.get_size()==Vector2(128,128),"Private atlas")
	check(lab.lighting.key.available() and lab.lighting.fill.available() and lab.lighting.direction.available(),"Capture tracks")
	if DisplayServer.get_name()!="headless":check(lab.lighting.active,"Mobile profile")
	scrub_test()
	await process_frame
	var initial:Transform3D=lab.camera.global_transform
	var positions:=[Vector3(0,6.5,3.3),Vector3(0,1.,1.6),Vector3(0,6.,1.7),Vector3(0,6.5,3.3)]
	for i in 4:
		lab.command("part"+str(i))
		for j in 3:check(lab.mill.parts[j].visible==(i==0 or i==j+1),"Isolated mesh")
		var target:Vector2=lab.camera.unproject_position(lab.mill.to_global(positions[i]))
		lab.pick(target)
		check(not lab.sample.is_empty() and lab.sample.index==(2 if i==0 else i-1),"Pick part "+str(i))
		if lab.sample.is_empty():continue
		var uv:Vector2=lab.sample.pixel
		check(Rect2(0,0,128,128).has_point(uv) and lab.sample.density>0.,"UV address")
		press(KEY_A)
		check(lab.material.get_shader_parameter("highlight"),"Highlight related texels")
		press(KEY_ESCAPE)
		check(not lab.match_tile and lab.sample.is_empty(),"Clear pick")
	press(KEY_R)
	var keys:=[]
	for j in 4:
		press(KEY_T)
		press(KEY_L)
		check(lab.mode==(j+1)%4 and lab.lighting.phase==(j+2)%4,"Phase and display mode")
		keys.append(lab.lighting.sun.light_energy)
		check(initial.is_equal_approx(lab.camera.global_transform),"Stable comparison framing")
		await process_frame
	check(keys.max()>keys.min(),"Sun response")
	press(KEY_G)
	check(not lab.ground.visible and not lab.mill.get_node("Yard").visible,"Studio background")
	press(KEY_P)
	for i in 10:await process_frame
	check(not is_equal_approx(lab.mill.fan.rotation.z,lab.Mill.PHOTO_ANGLE),"Rotor movement")
	lab.pick(lab.camera.unproject_position(lab.mill.fan.to_global(Vector3(.25,2.1,.27))))
	check(lab.mill.paused and lab.sample.index==2,"Moving rotor inspection")
	press(KEY_R)
	check(lab.part==0 and lab.outdoors and lab.mill.paused and lab.sample.is_empty(),"Restore scene")
	await catalog_test()
	await furniture_test()
	lab.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		check(Engine.max_fps==48,"Restore incoming cap after leaving lab")
		check(OS.low_processor_usage_mode==previous_low_power,"Restore redraw mode after leaving lab")
		Engine.max_fps=saved
	print("ARCHITECTURE TEST errors=",errors," energy=",keys)
	quit(errors)
