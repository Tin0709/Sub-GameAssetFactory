extends SceneTree
## Mobile renderer with The Creek's local vegetation archive. Never write
## the player's saved preferences. Exercise the real lighting menu.
var faults:Array[String]=[]

func _initialize():
	run.call_deferred()

func check(ok:bool, label:String):
	if not ok:
		faults.append(label)
		push_error(label)

func settle():
	for i in 5:await process_frame
	await RenderingServer.frame_post_draw

func check_paving(w):
	# Queries may straddle a bucket, rotated junction, or raised walkway.
	var grid=preload("res://scripts/paving_contact.gd").new()
	var center=Vector2(-8.,16.)
	var frame=Transform3D(Basis(Vector3.UP,PI*.25),Vector3(-8.,0.,16.))
	grid.add(frame,Vector2.ZERO,Vector2(6.,1.),-.03)
	grid.add(frame,Vector2.ZERO,Vector2(2.,2.),.04)
	grid.add(frame,Vector2.ZERO,Vector2(2.,2.),1.3)
	check(is_equal_approx(grid.height(center,0.,-.11),.04),"Top walkable slab")
	check(is_equal_approx(grid.height(center+Vector2(1.6,-1.6),0.,-.11),-.03),"Rotated street")
	check(is_equal_approx(grid.height(center+Vector2(1.6,1.6),0.,-.11),-.11),"Outside rotated street")
	check(is_equal_approx(grid.height(center,0.,.06),.06),"Never lower terrain")
	var profile=w.meadow_profile
	var plan=w.street.plan
	for surface in [w.valley.mat,w.valley.park,plan.clay]:
		var strength=surface.get_shader_parameter("asphalt_print")
		check(strength!=null and strength>0. and is_equal_approx(strength,profile.asphalt_print),"Road print profile")
	# Read the actual opaque batch after packing. Markings and sidewalk
	# slabs stay out of the asphalt pass, even across a rotated bridge.
	var roads=0
	var decks=[]
	for part in plan.get_children():
		if not part is MultiMeshInstance3D:continue
		var mesh=part.multimesh
		if not mesh or not mesh.mesh or mesh.mesh.material!=plan.clay:continue
		for i in mesh.instance_count:
			var tint=mesh.get_instance_color(i)
			var id=roundi(tint.a*255.)
			if id==231:
				roads+=1
				# Station Fuel prints asphalt through narrow tire tracks on its apron.
				var paint=tint.linear_to_srgb().to_html(false)
				var xf=mesh.get_instance_transform(i)
				var apron=Rect2(-845.,-153.,19.,57.).has_point(Vector2(xf.origin.x,xf.origin.z))
				var tire=apron and xf.basis.x.length()<=.304 and xf.basis.y.length()<.02 and paint in [
					"656463","615f5e","5c5b5a","605f5e","5f5e5d",
					"545353","595858","5b5a59","5e5d5d","605f5f","626160","61605f","636261","676665"]
				check(tire or paint in ["696867",plan.ROAD],"Road ink %s at %s"%[paint,xf.origin])
			if id==254:
				var pt=mesh.get_instance_transform(i).origin
				decks.append(Vector2(pt.x,pt.z))
	check(roads>0,"Street asphalt batch")
	for name in ["Cầu Mill","Cầu County 6"]:
		var site=w.PLACES[name]
		check(Vector2(site[0],site[1]) in decks,"Road deck "+name)
	check(Vector2(214,-138) not in decks,"Timber bridge remains unpainted")
	var street=plan.paving_contact
	if not plan.trial:
		for cross in [-46.,14.,60.]:
			for side in [-1.,1.]:
				for dx in [3.57,3.63]:
					var on_mill=Vector2(cross+dx*side,24.75)
					var y=street.height(on_mill,0.,-.11)
					check(is_equal_approx(y,-.022),"Mill asphalt at "+str(on_mill)+" was "+str(y))
					check(is_equal_approx(w.look.soles._floor_height(on_mill,0.),y),"Mill sole at "+str(on_mill))
	for name in ["Mill Green","Maple Street","Main Street"]:
		var coords=w.PLACES[name]
		var pt=Vector2(coords[0],coords[1])
		var soil=w.valley.visible_ground(pt.x,pt.y)
		var surface=street.height(pt,0.,soil)
		check(surface>soil and absf(surface)<.05,"Paving above survey "+name)
		check(is_equal_approx(w.look.soles._floor_height(pt,0.),surface),"Boot support "+name)

func check_infill(woods):
	# Compare both layouts in one run. Only the cover weight may change,
	# even when a tile is streamed five rows at a time.
	var viewer=woods.viewer
	var current=viewer.cover_profile
	var legacy=current.duplicate()
	legacy.understory_response=0.
	var changed=0
	var flowers=0
	for key in [Vector2i(600,400),Vector2i(600,450),Vector2i(200,-150)]:
		var before=[{},0,0]
		var after=[{},0,0]
		viewer.cover_profile=legacy
		woods.seed_strip(key,before,50)
		viewer.cover_profile=current
		while after[1]<50:woods.seed_strip(key,after,5)
		check(before[2]==after[2] and hash(before[0])==hash(after[0]),"Placement stream changed")
		if before.size()!=4 or after.size()!=4:
			check(false,"Missing meadow")
			continue
		check(before[3].size()==after[3].size(),"Species changed")
		for kind in before[3]:
			var a:PackedFloat32Array=before[3][kind]
			var b:PackedFloat32Array=after[3].get(kind,PackedFloat32Array())
			if kind>=viewer.FIRST_FLOWER and kind<viewer.FIRST_FLOWER+4:flowers+=a.size()/16
			if kind>=3 and kind<=8 and a.size()==b.size():
				for i in range(15,a.size(),16):
					if a[i]==b[i]:continue
					check(a[i]==1. and b[i]>=0. and b[i]<1.,"Invalid infill weight")
					changed+=1
					b[i]=a[i]
			check(a==b,"Infill moved a root or changed a flower")
	check(changed>0 and flowers>0,"Missing infill or flower controls")
	print("MEADOW short fans ",changed," unchanged flowers ",flowers)

func run():
	var w=preload("World.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	await settle()
	for ground in [w.valley.mat,w.valley.park]:
		var shore=ground.get_shader_parameter("shore_print")
		check(shore!=null and shore>0. and is_equal_approx(shore,w.meadow_profile.shore_print),"Shore profile")
		var field=ground.get_shader_parameter("field_print")
		check(field!=null and field>0. and is_equal_approx(field,w.meadow_profile.field_print),"Field profile")
		var rock=ground.get_shader_parameter("stone_print")
		check(rock!=null and rock>0. and is_equal_approx(rock,w.meadow_profile.stone_finish),"Rock profile")
		var bank=ground.get_shader_parameter("meadow_bank")
		check(bank!=null and bank>0. and is_equal_approx(bank,w.meadow_profile.bank_finish),"Grass bank profile")
	var panel=w.grass_panel
	if not panel or not w.look.active:
		push_error("Needs Creek lighting and planted grass")
		quit(1)
		return
	w.teleport(217.,-120.)
	w.set_hour(720)
	await settle()
	if "bare" in OS.get_cmdline_user_args():
		w.air_choice(3)
		await settle()
		check(panel.visible and not panel.slider.visible and not panel.gap.visible and not panel.lantern.visible and panel.paint.visible,"Ground without local plants")
		panel.paint.value=0.
		check(w.street.plan.clay.get_shader_parameter("painted_ground")==0.,"Path without local plants")
		print("BARE faults ",faults)
		quit(0 if faults.is_empty() else 1)
		return
	check_infill(w.valley.flora)
	var blades=[]
	for p in w.valley.flora.viewer._plants:
		if p.get_shader_parameter("tinted_grass")==true:
			blades.append(p)
		else:
			check(not p.shader.code.contains("#define GAF_GRASS_SELF_SHADE"),"Flower uses grass variant")
	check(not blades.is_empty(),"No grass receivers")
	w.air_choice(3)
	await settle()
	check(panel.visible and w.air_menu.selected==0,"Opening the panel changed lighting")
	panel.action("Mặc định")
	check(w.grass_shade_enabled and w.grass_shade>0.,"Missing daylight default")
	var page=w.valley.mat.get_shader_parameter("ground_motifs")
	check(page is Texture2D and page.get_size()==Vector2(128,128) and page.get_image().has_mipmaps(),"Missing print")
	check(page==w.valley.park.get_shader_parameter("ground_motifs"),"Duplicate print")
	check(page==w.street.plan.clay.get_shader_parameter("ground_motifs"),"Path print")
	check_paving(w)
	var lots=w.lots.surfaces
	check(lots.has(w.street.plan.market.mat) and lots.has(w.street.plan.station.mat),"Forecourt finishes")
	for house in w.street.plan.pool:
		check(lots.has(house.mat),"Missing house finish "+house.name)
		if house.get("upper"):check(lots.has(house.upper),"Missing loft finish "+house.name)
	for lot in lots:
		check(lot.get_shader_parameter("ground_motifs")==page,"Separate lot pattern")
		check(lot.get_shader_parameter("painted_ground")==panel.paint.value,"Lot paint default")
	var street=w.street.plan.clay
	check(panel.sky.visible and street.shader.code.contains("#define GAF_STREET_DAYLIGHT"),"Street daylight")
	check(is_equal_approx(street.get_shader_parameter("paving_print"),w.meadow_profile.paving_print),"Street pigment")
	check(panel.sky.value==w.meadow_profile.paving_clouds,"Street shadow default")
	var canopy=w.valley.flora.canopy_mat
	var plain=preload("res://scripts/meadow_cover_profile.gd").new()
	check(not plain.crown_clouds and plain.crown_wind==0. and plain.crown_wrap==0.,"Tree effects opt in")
	check(w.meadow_profile.crown_clouds and w.meadow_profile.crown_wrap>0. and w.meadow_profile.crown_wind>0.,"Creek tree defaults")
	check(canopy.get_shader_parameter("stepped_crowns")==w.meadow_profile.block_planting,"Tree block rest shape")
	for prop in ["crown_wrap","crown_wind"]:
		check(canopy.get_shader_parameter(prop)==w.meadow_profile.get(prop),"Tree profile "+prop)
	check(plain.rock_clouds==0.,"Rock cloud response opt in")
	check(plain.blade_tip_sun==0.,"Neutral meadow tips on other maps")
	for blade in w.valley.flora.viewer.shade_receivers:
		check(is_equal_approx(blade.get_shader_parameter("blade_tip_sun"),w.meadow_profile.blade_tip_sun),"Creek daylight tip profile")
	check(plain.leaf_gain(12.)==Vector3.ONE,"Neutral canopy on other maps")
	check(w.meadow_profile.leaf_gain(12.).x<w.meadow_profile.leaf_gain(12.).y,"Cooler Creek leaf highlights")
	for h in [0.,6.,18.,19.5,22.]:
		check(w.meadow_profile.leaf_gain(h).is_equal_approx(Vector3.ONE),"No night leaf shift")
	if w.look.drift.running:
		var rock_gain=w.valley.flora.mat.get_shader_parameter("rock_clouds")
		check(rock_gain!=null and rock_gain>0. and is_equal_approx(rock_gain,w.meadow_profile.rock_clouds),"Creek outcrop cloud response")
	var crops=[w.valley.flora.mat,w.valley.flora.harvest.straw,canopy]
	panel.sky.value=0.
	if w.look.drift.running:
		for crop in crops:check(crop.get_shader_parameter("field_sun").w==0.,"Harvest shade off")
	for lot in lots:
		if w.look.drift.running:check(lot.get_shader_parameter("exterior_sun").w==0.,"Lot shade off")
	check(street.get_shader_parameter("paving_clouds")==0. and panel.paint.value==1.,"Clouds independent of pigment")
	check(panel.paint.visible and panel.paint.value==1.,"Ground default")
	for surface in [w.valley.mat,w.valley.park]+blades:
		check(surface.get_shader_parameter("broad_shoots")==w.meadow_profile.broad_shoots,"Shared meadow strokes")
	var taper=w.meadow_profile.grass_grazing
	check(taper>0. and preload("res://scripts/meadow_cover_profile.gd").new().grass_grazing==0.,"Creek opt-in for grazing cards")
	var pigment=w.meadow_profile.root_pigment
	check(pigment>0.,"Missing pigment default")
	for blade in blades:
		if blade.shader.code.contains("#define GAF_GRASS_COVERAGE_MIPS"):
			check(is_equal_approx(float(blade.get_shader_parameter("grass_grazing")),taper),"Grass coverage default")
			if "raw_coverage" not in w.args:
				check(blade.get_shader_parameter("grass_samples")==float(1<<root.msaa_3d),"Grass matches viewport coverage")
		check(blade.get_shader_parameter("meadow_pigment")==page,"Blade must share ground texture")
		check(is_equal_approx(blade.get_shader_parameter("meadow_tint"),pigment),"Root pigment default")
	check(panel.gap.visible and is_equal_approx(panel.gap.value,w.meadow_profile.opening),"Meadow default")
	check(panel.lantern.visible and is_equal_approx(panel.lantern.value,w.meadow_profile.lantern_fill),"Lantern default")
	panel.lantern.value=0.
	panel.gap.value=0.
	for m in blades+[w.valley.mat,w.valley.park]:
		check(m.get_shader_parameter("meadow_opening")==0.,"Fan/footprint off")
		check(is_equal_approx(m.get_shader_parameter("meadow_contrast"),w.meadow_profile.clearing_contrast),"Fan/contact contrast")
	panel.paint.value=0.
	check(w.valley.mat.get_shader_parameter("painted_ground")==0. and w.valley.park.get_shader_parameter("painted_ground")==0.,"Ground off")
	check(w.street.plan.clay.get_shader_parameter("painted_ground")==0.,"Path off")
	for lot in lots:check(lot.get_shader_parameter("painted_ground")==0.,"Lot paint off")
	for blade in blades:check(blade.get_shader_parameter("meadow_tint")==0.,"Root pigment off")
	panel.action("Hoàn tác")
	var restored=panel.snapshot()
	for key in panel.previous:
		check(is_equal_approx(float(restored[key]),float(panel.previous[key])),"Ground undo "+key)
	panel.action("Mặc định")
	var temp=FileAccess.create_temp(FileAccess.WRITE_READ,"creek_meadow","cfg")
	if not temp:
		quit(1)
		return
	var file=temp.get_path_absolute()
	panel.slider.value=.42
	panel.paint.value=.57
	panel.gap.value=.33
	panel.lantern.value=.28
	panel.sky.value=.41
	check(panel.save_preset(file)==OK,"Preset save")
	panel.toggle.button_pressed=false
	check(w.valley.mat.get_shader_parameter("grass_bed_shade")==0.,"Soil switch")
	panel.slider.value=.83
	panel.paint.value=.1
	panel.gap.value=.91
	panel.lantern.value=.86
	panel.sky.value=.84
	check(panel.load_preset(file)==OK and panel.toggle.button_pressed and is_equal_approx(w.grass_shade,.42),"Preset load")
	check(is_equal_approx(w.valley.mat.get_shader_parameter("painted_ground"),.57),"Ground preset")
	check(is_equal_approx(w.valley.park.get_shader_parameter("painted_ground"),.57),"Park preset")
	for blade in blades:
		check(is_equal_approx(blade.get_shader_parameter("meadow_tint"),.57*pigment),"Root pigment preset")
	for m in blades+[w.valley.mat,w.valley.park]:
		check(is_equal_approx(m.get_shader_parameter("meadow_opening"),.33),"Fan/footprint preset")
	check(is_equal_approx(w.meadow_profile.opening,panel.defaults.opening),"Shared preset mutated")
	var legacy=ConfigFile.new()
	legacy.load(file)
	check(is_equal_approx(w.look.grass_lamp_fill,.28),"Lantern preset")
	check(is_equal_approx(street.get_shader_parameter("paving_clouds"),.41),"Street cloud preset")
	for lot in lots:
		check(is_equal_approx(lot.get_shader_parameter("painted_ground"),.57),"Lot pigment preset")
		if w.look.drift.running:
			var expected=street.get_shader_parameter("street_day")*.41*w.meadow_profile.exterior_clouds
			check(is_equal_approx(lot.get_shader_parameter("exterior_sun").w,expected),"Lot sky preset")
	legacy.erase_section_key("ground","paving_clouds")
	legacy.erase_section_key("grass","lantern_fill")
	legacy.erase_section_key("grass","opening")
	legacy.save(file)
	check(panel.load_preset(file)==OK and is_equal_approx(panel.gap.value,panel.defaults.opening),"Previous preset format")
	check(is_equal_approx(w.look.grass_lamp_fill,panel.defaults.lantern_fill),"Legacy lamp default")
	check(is_equal_approx(panel.sky.value,panel.defaults.paving_clouds),"Legacy cloud default")
	legacy.set_value("grass","opening",1.1)
	legacy.save(file)
	var before=panel.snapshot()
	check(panel.load_preset(file)==ERR_INVALID_DATA and panel.snapshot()==before,"Corrupt preset applied")
	panel.action("Xong")
	for mode in [0,1,2,0]:
		w.air_choice(mode)
		for minute in [0,360,420,630,720,840,990,1110,1170,1320,1439]:
			w.set_hour(minute)
			await settle()
			for key in ["clouds_enabled","cloud_field","cloud_shape","cloud_time"]:
				check(street.get_shader_parameter(key)==w.valley.mat.get_shader_parameter(key),"Sky mismatch "+key)
			check(street.get_shader_parameter("street_day")==w.valley.mat.get_shader_parameter("day"),"Street day phase")
			var dry=w.valley.mat.get_shader_parameter("dry_turf")
			check(dry==w.valley.park.get_shader_parameter("dry_turf"),"Dry grass by lens")
			for blade in w.valley.flora.viewer.shade_receivers:
				check(blade.get_shader_parameter("dry_turf")==dry,"Dry grass and bank pigment")
			if minute<=360 or minute>=1080:
				check(dry==Vector3(.78,.636,.248),"Preserve dusk and moon pigment")
			if minute==720 and mode==0:
				check(dry.x<.78 and dry.z>.248,"Midday pasture balance")
			var drift=w.look.drift
			for crop in crops:
				check(bool(crop.get_shader_parameter("clouds_enabled"))==drift.running,"Harvest sky enabled")
				check(crop.get_shader_parameter("cloud_field")==drift.field,"Harvest field")
				if drift.running:
					check(crop.get_shader_parameter("cloud_time")==drift.elapsed,"Harvest time")
					check(crop.get_shader_parameter("cloud_shape")==street.get_shader_parameter("cloud_shape"),"Plants and street sky")
					var expected=street.get_shader_parameter("street_day")*panel.sky.value*w.meadow_profile.field_clouds
					check(is_equal_approx(crop.get_shader_parameter("field_sun").w,expected),"Harvest day phase")
			for lot in [w.street.plan.market.mat,w.street.plan.station.mat,w.street.plan.pool[0].mat]:
				check(bool(lot.get_shader_parameter("clouds_enabled"))==drift.running,"Lot sky enabled")
				check(lot.get_shader_parameter("cloud_field")==drift.field,"Lot field")
				if drift.running:
					check(lot.get_shader_parameter("cloud_shape")==street.get_shader_parameter("cloud_shape"),"Lot clouds")
					var expected=street.get_shader_parameter("street_day")*panel.sky.value*w.meadow_profile.exterior_clouds
					check(is_equal_approx(lot.get_shader_parameter("exterior_sun").w,expected),"Lot day phase")
			var weight:float=w.valley.mat.get_shader_parameter("grass_bed_shade")
			var on=mode!=2 and minute>360 and minute<1110
			check(is_equal_approx(w.valley.mat.get_shader_parameter("meadow_opening"),panel.defaults.opening),"Changing time altered coverage")
			check((weight>0.)==on,"Daylight interval %d %d"%[mode,minute])
			var shift:Vector3=w.valley.mat.get_shader_parameter("grass_cast_offset")
			check(shift.is_equal_approx(w.valley.park.get_shader_parameter("grass_cast_offset")),"Grass projection mismatch")
			check(is_equal_approx(shift.z,weight*w.meadow_profile.grass_cast),"Grass projection gain")
			if on:
				var axis:Vector3=w.lighting.sun.global_basis.z
				check(Vector2(shift.x,shift.y).dot(Vector2(axis.x,axis.z))>0.,"Grass projection sign")
			else:check(shift==Vector3.ZERO,"Residual grass projection")
			check(is_equal_approx(weight,w.valley.park.get_shader_parameter("grass_bed_shade")),"Terrain mismatch")
			for p in blades:
				var rim=p.get_shader_parameter("margin_fill")
				var expected_rim=1.-smoothstep(294.,390.,minute)+smoothstep(1050.,1179.,minute)
				if mode==2 or "dark_margin" in w.args:expected_rim=0.
				check(rim!=null and absf(rim-expected_rim)<.0001,"Headland %d %d"%[mode,minute])
				var lamp=p.get_shader_parameter("meadow_lamp")
				var source=w.street.trail_light
				var lit=mode!=2 and source.visible and source.light_energy>0.
				check(lamp is Vector4 and is_equal_approx(lamp.w,panel.defaults.lantern_fill if lit else 0.),"Lamp response %d %d"%[mode,minute])
				if lit:check(Vector3(lamp.x,lamp.y,lamp.z).is_equal_approx(source.global_position),"Wrong light position")
				var key=p.get_shader_parameter("grass_self_shade")
				check(key is Vector4 and is_equal_approx(key.w,weight),"Grass/soil mismatch")
			if minute==720 and on:check(is_equal_approx(weight,.42),"Noon strength")
	w.set_hour(1320)
	await settle()
	var y:=InputEventKey.new()
	y.keycode=KEY_Y
	y.pressed=true
	for on in [false,true]:
		w._unhandled_input(y)
		await settle()
		var state:Vector4=blades[0].get_shader_parameter("meadow_lamp")
		check(w.street.trail_light.enabled==on and (state.w>0.)==on,"Y did not update blade light")
	for lens in [1,2,3,4,0]:
		w.set_camera(lens)
		await settle()
		var state:Vector4=blades[0].get_shader_parameter("meadow_lamp")
		check((state.w>0.)==(lens==0),"Lantern lens handoff %d"%lens)
	w.set_hour(720)
	w.sunpath()
	for lens in [1,2,3,4,0]:
		w.set_camera(lens)
		await settle()
		var key:Vector4=blades[0].get_shader_parameter("grass_self_shade")
		check((key.w>0.)==(lens<3),"Lens handoff %d"%lens)
		if key.w>0.:check(Vector3(key.x,key.y,key.z).is_equal_approx(w.lighting.sun.global_basis.z),"Solar axis")
	check(w.look._exposure_effect.failure()=="","Compositor failure")
	print("MEADOW receivers ",blades.size()," faults ",faults)
	quit(0 if faults.is_empty() else 1)
