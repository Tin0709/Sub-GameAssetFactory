extends SceneTree
## No electrical restoration, frame-lagged position or lighting in map views.
func _initialize():
	check.call_deferred()

func check():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	for i in 4:await process_frame
	var w=current_scene
	var s=w.street
	var lamp=s.trail_light
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=KEY_Y
	var runs=0
	var lamps=s.plan.lamps
	var fixtures=20 if s.plan.mill_block else 19
	assert(s.plan.streetlamps.size()==fixtures and lamps.multimesh.instance_count>fixtures)
	if s.plan.mill_block:assert(s.plan.streetlamps.back().position==Vector3(-58.,6.5,27.25))
	var grid=lamps.receivers[0].get_shader_parameter("fixture_grid").get_image()
	var post=s.plan.mill_block and "old_east" not in w.args and "bare_link" not in w.args
	assert(s.plan.path_lamps.size()==(7 if post else 6))
	if post:assert(s.plan.path_lamps.back().position==Vector3(54.79,2.553,-25.68))
	for bulb in s.plan.path_lamps:
		var q=(Vector2(bulb.position.x,bulb.position.z)+Vector2(352.,64.))*.25
		for dx in [-1,0,1]:
			for dz in [-1,0,1]:
				var cell=Vector2i(q)+Vector2i(dx,dz)
				var c=grid.get_pixel(cell.x,cell.y)
				var offset=(Vector2(c.r8,c.g8)-Vector2.ONE*128.)*.125
				assert(c.b8==255 and (((Vector2(cell)+Vector2.ONE*.5)-q)*4.-offset).length()<.09)
	for bulb in s.plan.streetlamps:
		assert(bulb is SpotLight3D and bulb.spot_angle<90.)
		assert((-bulb.global_basis.z).dot(Vector3.DOWN)>.999)
		assert(bulb.distance_fade_begin==52. and bulb.distance_fade_length==15.)
		var q=(Vector2(bulb.position.x,bulb.position.z)+Vector2(352.,64.))*.25
		var cell=Vector2i(q)
		var c=grid.get_pixel(cell.x,cell.y)
		var offset=(Vector2(c.r8,c.g8)-Vector2.ONE*128.)*.125
		assert((((Vector2(cell)+Vector2.ONE*.5)-q)*4.-offset).length()<.09)
	for aged in [false,true]:
		if aged:w.cycle_state()
		for mode in [0,1,2,3,4,0]:
			w.set_camera(mode)
			for m in [0,390,720,1050,1140,1260,1440]:
				w.set_hour(m)
				await process_frame
				var live=not aged and m in [0,390,1140,1260,1440]
				assert(lamps.visible==live)
				for hood in [lamps.pike_light,lamps.reed_light,lamps.dispatch_light]:
					if hood:
						assert(hood.visible==live and (hood.light_energy>0.)==live)
						assert(hood.distance_fade_enabled and not hood.shadow_enabled)
				if lamps.court:
					# The rebuilt clinic shares the street shader. The legacy
					# imported site has five independently shaded surfaces.
					if s.plan.community:
						assert(lamps.court.receivers==[s.plan.clay])
						assert(lamps.court.power_uniform=="care_watts")
						assert(s.plan.clay.get_shader_parameter("care_pool")!=null)
					else:
						assert(lamps.court.receivers.size()==5)
						assert(lamps.court.power_uniform=="strength")
					for receiver in lamps.court.receivers:
						assert((receiver.get_shader_parameter(lamps.court.power_uniform)>0.)==live)
					for row in lamps.court.spill:
						assert(row[0].visible==live and (row[0].light_energy>0.)==live)
						assert(not row[0].shadow_enabled and row[0].distance_fade_enabled)
				for material in lamps.receivers:
					assert((material.get_shader_parameter("grid_energy")>0.)==live)
					assert((material.get_shader_parameter("path_energy")>0.)==live)
				for bulb in s.plan.streetlamps+s.plan.path_lamps+s.plan.camp_lamps:assert(bulb.visible==live)
				var on=mode<2 and m in [0,390,1140,1260,1440]
				if w.look and w.look.active:
					# The captured lamp is already off at 06:30. Street lamps
					# and household circuits run on the town clock instead.
					on=mode<2 and m in [0,1140,1260,1440]
					if on:assert(is_equal_approx(lamp.light_energy,w.look.row.light[2][0]))
				assert(lamp.visible==on)
				assert((lamp.light_energy>0.)==on and (lamp.bounce>0.)==on)
				assert(s.plan.market.aged==aged)
				for mesh in lamp.skin_masks:
					assert(mesh.layers==(2 if on else lamp.skin_masks[mesh]))
				runs+=1
		for loc in [Vector2(-20.,24.),Vector2(-666.,-9.),Vector2(34.,-35.)]:
			w.teleport(loc.x,loc.y)
			for i in 8:await process_frame
			assert(lamp.visible and (lamp.global_position-s.player.position-Vector3.UP*1.39).length()<.45)
			var env=s.view.environment
			w._unhandled_input(e)
			await process_frame
			assert(not lamp.visible and s.plan.market.ambient.previous_bounce==0.)
			w._unhandled_input(e)
			await process_frame
			assert(lamp.visible and env==s.view.environment and s.plan.market.ambient.previous_bounce>0.)
			assert(not aged or s.practicals.owners.is_empty())
	if s.plan.pool.size()>0:
		await check_homes(w)
	s.creek_light=false
	w.set_hour(1260)
	assert(not lamp.visible)
	print("WALK LIGHT ",runs," clock/camera states and 6 on/off pairs")
	quit()

func check_homes(w):
	var viewer=w.valley.flora.viewer
	var sills=[]
	if viewer and viewer.blades and "dry_stalks" not in w.args:
		sills=viewer.sill_plants
		print("WALK meadow materials ",sills.size())
		assert(not sills.is_empty())
		for receiver in sills:
			assert(receiver.get_shader_parameter("sill_page")==w.valley.mat.get_shader_parameter("plot_contact"))
			assert(receiver.get_shader_parameter("sill_edge")==w.valley.mat.get_shader_parameter("park_back"))
	var s=w.street
	w.set_camera(2)
	w.fly=Vector3(-161.,47.,140.)
	var count=0
	var atlas=w.valley.mat.get_shader_parameter("plot_contact").get_image()
	assert(atlas.get_format()==Image.FORMAT_RG8)
	# Street ground and lawns read separate atlases. Verify actual lawn
	# texels around each rotated foundation, across tile joins as well.
	var survey=w.valley.mat.get_shader_parameter("survey").get_image()
	var supports=0
	var swing_feet=0
	var contacts=0
	for row in s.plan.yards:
		var house=row[2]
		var half=Vector2(house.width,house.depth)
		for side in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
			var tangent=side.orthogonal()
			var span=int(absf(tangent.dot(half)))
			for step in range(-span,span+1):
				var local=side*(absf(side.dot(half))+.22)+tangent*step
				var pos=house.transform*Vector3(local.x,0.,local.y)
				var point=Vector2(pos.x,pos.z)
				var cell=survey.get_pixelv(Vector2i(point.floor())-w.valley.offset)
				if cell.r8<20 or cell.r8>27:continue
				var uv=(Vector2(cell.g8,cell.b8)+point-point.floor())*preload("plot_shade.gd").PITCH
				assert(atlas.get_pixelv(Vector2i(uv)).r>.2,house.address+" missing foundation shade")
				contacts+=1
		# Splayed swing posts touch the lawn well outside their midpoints.
		for item in house.furniture_rows:
			if item.id!="creek.swing_frame":continue
			for index in range(item.first,item.last):
				var post=house.solid.get_child(index)
				if post.shape.size.y<2.:continue
				var base:Vector3=house.transform*post.transform*(Vector3.DOWN*(post.shape.size.y*.5))
				var ground=Vector2(base.x,base.z)
				var plot=survey.get_pixelv(Vector2i(ground.floor())-w.valley.offset)
				var chart=Vector2(plot.g8,plot.b8)+ground-ground.floor()
				if plot.r8<20 or plot.r8>27:
					var park:Vector4=w.valley.mat.get_shader_parameter("park_back")
					var local=ground-Vector2(park.x,park.y)
					assert(park.z>=0. and ground.y>=park.w and local.y<28. and local.x>=0. and local.x<112.)
					assert(plot.r8 in [0,2])
					var slot=int(park.z)+floori(local.x/28.)
					chart=Vector2(slot%8,floori(slot/8.))*32.+Vector2(2.+fmod(local.x,28.),2.+local.y)
				var sample_uv=chart*preload("plot_shade.gd").PITCH
				assert(atlas.get_pixelv(Vector2i(sample_uv)).r>.45,house.address+" missing swing foot shade")
				swing_feet+=1
		if house.address not in house.LOTS:continue
		for part in house.solid.get_children():
			if not part.shape is BoxShape3D:continue
			var extent:Vector3=part.shape.size
			if maxf(extent.x,extent.z)>.64 or extent.y<.5:continue
			if part.position.y-.5*extent.y>.08 or part.position.y+.5*extent.y<.1:continue
			if part.position.z<=house.depth+.1 or part.position.z>house.depth+house.spec[6][2]+.1:continue
			var anchor:Vector3=house.transform*part.position
			var foot=Vector2(anchor.x,anchor.z)
			var tile=survey.get_pixelv(Vector2i(foot.floor())-w.valley.offset)
			if tile.r8<20 or tile.r8>27:continue
			var texel=(Vector2(tile.g8,tile.b8)+foot-foot.floor())*preload("plot_shade.gd").PITCH
			assert(atlas.get_pixelv(Vector2i(texel)).r>.48,house.address+" missing post shade")
			supports+=1
	print("WALK swing feet ",swing_feet)
	assert(swing_feet==4*preload("backyard.gd").SWINGS.size())
	print("WALK porch supports ",supports)
	assert(supports>0)
	assert(contacts>0)
	print("WALK foundation contacts ",contacts)
	var values=atlas.get_data()
	var warm=0
	for i in range(1,values.size(),2):
		if values[i]>0:warm+=1
	assert(warm>1000)
	var shop=s.plan.clay.get_shader_parameter("storefront").get_image()
	assert(shop.get_size()==Vector2i(416,448))
	assert(shop.get_pixel(104,244).r>.35)
	var lanes=0
	var yards=0
	var lit=0
	var lamps=preload("lamps.gd")
	for home in s.plan.pool:
		if home.porch_panes.is_empty() or not home.address.get_slice("-",0) in ["Oak","Park","Six"]:continue
		var peak=0.
		yards+=1
		for pane in home.porch_panes:
			var at=Vector2(pane.origin.x,pane.origin.z)
			var out=Vector2(pane.basis.z.x,pane.basis.z.z).normalized()
			if (at-Vector2(home.position.x,home.position.z)).dot(out)<0.:out=-out
			var px=Vector2i((at+out+lamps.OFFSET)*2.)
			var level=shop.get_pixelv(px).r
			peak=maxf(peak,level)
			if preload("plot_shade.gd").bulb(pane).a>.66:
				assert(level>.21)
				lit+=1
		if peak>.05:lanes+=1
	print("WALK lawns ",lanes,"/",yards," bright panes ",lit)
	assert(lanes==14 and lit>0)
	var panes=0
	var toward={}
	for home in s.plan.pool:
		if home.porch_panes.is_empty():continue
		var batch=home.layers.glass.get_child(0).multimesh
		assert(batch.use_custom_data and batch.instance_count==home.porch_panes.size())
		for i in batch.instance_count:
			var pane=home.porch_panes[i]
			var expected=preload("plot_shade.gd").bulb(pane)
			var actual=batch.get_instance_custom_data(i)
			assert(absf(actual.a-expected.a)<.005)
			assert((home.transform*batch.get_instance_transform(i)).origin.distance_to(pane.origin)<.001)
			toward[roundi(actual.a*100.)]=true
			panes+=1
	assert(toward.size()==5)
	print("WALK bulbs ",panes," settings ",toward.size())
	var fronts=0
	for b in s.plan.pool:
		if not b.counter_front:continue
		var count_warm=0
		for j in b.field.get_height():
			for i in b.field.get_width():
				var p=Vector3((i+.5)*.5-24.,0.,(j+.5)*.5-20.)
				if absf(p.x)<b.width and absf(p.z)<b.depth:continue
				var power=b.field.get_pixel(i,j).b
				if power<.05:continue
				var at=b.transform*p
				assert(shop.get_pixel(floori((at.x+104.)*2.),floori((at.z+112.)*2.)).r>=power-.01)
				count_warm+=1
		print("FRONT ",b.name," ",count_warm)
		assert(count_warm>0)
		fronts+=1
	assert(fronts==7)
	for blackout in [true,false,true]:
		if s.plan.market.aged!=blackout:w.cycle_state()
		for circuit in [0,1,2,3,4,0]:
			s.circuit=circuit
			for minute in [0,720,1180]:
				w.set_hour(minute)
				for i in 2:await process_frame
				var shining=not blackout and minute!=720 and circuit in [0,1]
				assert((w.valley.mat.get_shader_parameter("house_power")>0.)==shining)
				assert((s.plan.clay.get_shader_parameter("counter_watts")>0.)==shining)
				for receiver in sills:
					assert(receiver.get_shader_parameter("sill_power")==w.valley.mat.get_shader_parameter("house_power"))
				var grid_lit=not blackout and minute!=720 and circuit in [0,3]
				for bulb in s.plan.path_lamps+s.plan.camp_lamps:
					assert(bulb.visible==grid_lit)
				if s.plan.mill_block and "bare_landing" not in w.args:
					var wash=s.plan.lamps.reed_light
					assert(wash and wash.visible==grid_lit and (wash.light_energy>0.)==grid_lit)
					assert(not wash.shadow_enabled and wash.distance_fade_enabled)
					assert(wash.position.distance_to(Vector3(673.35,3.69,39.55))<.01)
				var houses=0
				for house in s.plan.pool:
					if house.porch_panes.is_empty():continue
					houses+=1
					assert(house.mat.get_shader_parameter("circuit")==circuit)
					assert((house.glass_mat.get_shader_parameter("room_glow")>0.)==(shining and house.window_exposed))
					count+=1
				assert(houses==42)
	print("WALK windows ",count," yard samples ",warm)
