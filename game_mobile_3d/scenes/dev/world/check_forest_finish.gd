extends SceneTree
## GPU-only round trip. Compare the player camera after the phase finish
## has taken ownership, then leave and re-enter through the other lenses.
const Clock=preload("forest_clock.gd")
const Track=Clock.Track
var faults=[]
func _initialize():
	run.call_deferred()
func check_value(label,a,b):
	if is_same(a,b) or a==b:return
	if typeof(a)==typeof(b):
		if a is float and abs(a-b)<.00001:return
		if (a is Vector3 or a is Vector2 or a is Basis or a is Color) and a.is_equal_approx(b):return
	if faults.size()<10:print("PROOF mismatch ",label," ",a," vs ",b)
	faults.append(label)
func check_keys(source,keys,values):
	for i in keys.size():check_value(keys[i],source.get(keys[i]),values[i])
func frames(n):
	for i in n:await process_frame
	await RenderingServer.frame_post_draw
func check_clouds(w,row):
	var drift=w.look.drift
	if "clear_county" in w.args:
		check_value("clear",drift.running,false)
		return
	check_value("cloud receivers",drift.recipients.size()>=2,true)
	for mat in drift.recipients:
		check_value("shared field",mat.get_shader_parameter("cloud_field"),drift.field)
		check_value("moving field",mat.get_shader_parameter("clouds_enabled"),row.clouds[0])
		check_value("weather",mat.get_shader_parameter("cloud_shape"),row.clouds[1])
		check_value("synchronized",mat.get_shader_parameter("cloud_time"),drift.elapsed)
	if w.valley and w.valley.flora.deadwood and drift.harvest.has(w.valley.flora.canopy_mat):
		var bark=w.valley.flora.deadwood
		check_value("fallen timber under shared sky",drift.harvest.has(bark),true)
		check_value("fallen timber daylight",bark.get_shader_parameter("field_sun"),w.valley.flora.canopy_mat.get_shader_parameter("field_sun"))
	var sun=drift.projector
	if sun.available() and "moving_only" not in w.args:
		check_value("sun patch",sun._weight,row.clouds[2])
		check_value("patch offset",sun._shift,row.clouds[3])
		check_value("softness",sun._softness,row.clouds[4])
		check_value("mips",sun._mip_bias,row.clouds[5])
		check_value("openings",sun._opening_recovery,row.clouds[6])
		check_value("contrast",sun._contrast.w,row.clouds[7].w)
	if w.lighting.minutes==930:
		print("PROOF clouds ",drift.recipients.size()," ",sun._weight," ",sun._opening_recovery," ",drift.elapsed)

func check_crossing(look):
	var bank=look.pockets
	var before=0.
	var far=0.
	var delta=0.
	var frame=look.row.duplicate()
	frame.scatter=1.
	for k in 1201:
		var point=Vector2(-429.+(k-600)*.05,-517.)
		bank.follow(point,look.mist,frame,k==0)
		var now=look.mist._profile.near_scatter.z
		if k>0:delta=maxf(delta,maxf(absf(now-before),absf(bank.mix-far)))
		if k==600:check_value("at bank",now,1.)
		before=now
		far=bank.mix
	check_value("50mm bank continuity",delta<.026,true)
	print("PROOF bank step ",delta)
	look.last_y=INF
	look.update_fog()

func check_mask(look):
	var bank=look.pockets
	var first=bank.blockers(Vector3(682.,2.,390.),.86)
	var original=first.duplicate()
	var samples=0
	for target in [Vector2(-426.,-514.),Vector2(-465.,205.),Vector2(682.,390.)]:
		var x=target.x
		var z=target.y
		var lamp=Vector3(x,bank.valley.ground(x,z)+1.4,z)
		var mask=bank.blockers(lamp,.86)
		check_value("voxel length",mask.size(),592)
		check_value("shadow",is_equal_approx(mask.decode_float(12),.86),true)
		var base=lamp.round()-Vector3.ONE*6.
		for i in 3:check_value("origin",mask.decode_float(i*4),base[i])
		for k in 144:
			var bits=mask.decode_u32(16+k*4)
			var soil=bank.valley.ground(base.x+k%12+.5,base.z+floori(k/12.)+.5)
			for j in 24:
				check_value("solid",bool(bits&(1<<j)),base.y+.25+j*.5<soil)
				samples+=1
	check_value("mask immutable",first,original)
	check_value("no shadow",bank.blockers(Vector3.ZERO,0.).size(),0)
	print("PROOF solid samples ",samples)

func roadside(w):
	var look=w.look
	var lights=w.street.plan.streetlamps
	w.teleport(130,32)
	w.set_hour(1260)
	await frames(22)
	var provider=look.mist.path_light_provider
	var original=w.street.player.position
	var closest=INF
	for lamp in lights:
		var at=lamp.global_position
		for other in lights:
			if lamp==other:continue
			var diff=at-other.global_position
			closest=minf(closest,Vector2(diff.x,diff.z).length())
		w.street.player.global_position=at-Vector3.UP*6.5
		var source=provider.call()
		check_value("position",source.slice(0,3),PackedFloat32Array([at.x,at.y,at.z]))
		check_value("road response",source.slice(3),look.row.road_air)
	check_value("pole clearance",closest>=40.,true)
	print("PROOF street posts ",lights.size()," closest ",closest)
	var peak=0.
	var last=0.
	for i in 801:
		w.street.player.global_position=Vector3(107.+i*.05,0.,28.)
		var source=provider.call()
		var value=0. if source.is_empty() else source[7]
		peak=maxf(peak,absf(last-value))
		last=value
	w.street.player.position=original
	check_value("lamp transition",peak>0. and peak<.0011,true)
	for h in [0,390,720,1140,1180,1260]:
		w.set_hour(h)
		await frames(7)
		check_value("road light clock",provider.call().slice(3),look.row.road_air)
	w.cycle_state()
	await frames(9)
	check_value("outage",provider.call().is_empty(),true)
	w.cycle_state()
	await frames(9)
	check_value("power restored",provider.call().size(),12)
	for mode in [0,1,2,0]:
		w.air_choice(mode)
		for t in [720,1260]:
			w.set_hour(t)
			await frames(6)
			var haze=w.street.plan.lamps.halo.get_shader_parameter("vapor")
			var lamps=w.street.plan.lamps
			var warm=mode==1 and "old_sodium" not in w.args
			for lamp in lights:
				check_value("road colour follows menu",lamp.light_color.is_equal_approx(lamps.STOCK),not warm)
			for mat in lamps.receivers:
				var hue=mat.get_shader_parameter("street_spectrum")
				check_value("same street lighting near and far",hue.is_equal_approx(Vector3(.485,.246,.058)),not warm)
			check_value("haze only in optional night",haze>0.,mode==1 and t==1260)
	print("PROOF lamp response per 5 cm ",peak," failures ",faults.size())
	w.queue_free()
	await frames(4)
	quit(1 if faults else 0)

func transitions(w):
	var look=w.look
	if "maple" in OS.get_cmdline_user_args():w.teleport(-177,167)
	else:w.teleport(-426,-514)
	w.set_hour(1260)
	await frames(30)
	var times=[]
	var cold=0
	var gaps=0
	var rebuilt=0
	for pass_id in 7:
		for lens in [2,0,1,0]:
			var old=look.phase._native
			var start=Time.get_ticks_usec()
			w.set_camera(lens)
			if old!=look.phase._native:rebuilt+=1
			for k in 14:
				await process_frame
				await RenderingServer.frame_post_draw
				var end=Time.get_ticks_usec()
				if pass_id>0:
					if not look.phase.active:gaps+=1
					times.append((end-start)*.001)
					if k<4:cold=maxf(cold,times.back())
				start=end
			check_value("settled",look.phase.active,true)
			var chain=w.camera.compositor.compositor_effects
			check_value("chain",chain,[look.phase._native,look._exposure_effect,look.mist.effect])
			check_value("receiver field",look.mist.effect.enabled,lens==0)
			check_value("shadow atlas",look.gameplay_atlas,lens==0 and not look.pockets.stronger and "hi_atlas" not in w.args)
			check_value("material",look.receivers.is_empty(),lens!=0)
			if pass_id==6:
				preload("review_color.gd").capture(root).save_jpg(OS.get_cmdline_user_args()[0]+"/switch-%s.jpg"%lens,.94)
	times.sort()
	check_value("grade gaps",gaps,0)
	check_value("exposure rebuilds",rebuilt,0)
	print("PROOF lens ",times.size()," P50 ",times[168]," P95 ",times[319]," P99 ",times[332]," cold ",cold," gaps ",gaps," rebuilt ",rebuilt)
	w.queue_free()
	await frames(4)
	quit(1 if faults else 0)

func district(w):
	var look=w.look
	w.teleport(-177,167)
	w.set_hour(1260)
	await frames(30)
	var lots=w.street.plan.pool
	var initial=look.seen_lots.size()
	check_value("near density",initial>0 and initial<lots.size(),true)
	var address_count=0
	for home in lots:
		var entry=home.global_transform*Vector3(0.,0.,6.)
		w.teleport(entry.x,entry.z)
		w.street.pitch=.24 if address_count%2 else 1.12
		w.street.orbit=address_count*1.47
		w.street.zoom=2.7 if address_count%3==0 else .41
		await frames(3)
		check_value(home.name,look.seen_lots.has(home),true)
		for mat in [home.mat,home.glass_mat]:
			if mat is ShaderMaterial and mat.shader and not mat.shader.code.contains("fog_disabled"):
				check_value(home.name,look.receivers.has(mat),true)
		address_count+=1
	check_value("all lots",look.seen_lots.size(),lots.size())
	print("PROOF visible houses ",initial," / ",lots.size()," cumulative ",look.seen_lots.size()," receivers ",look.receivers.size())
	w.set_camera(2)
	await frames(10)
	check_value("released materials",look.receivers.is_empty(),true)
	check_value("released lots",look.seen_lots.is_empty(),true)
	print("PROOF addresses ",address_count," failures ",faults.size())
	w.queue_free()
	await frames(3)
	quit(1 if faults else 0)

func check_beam(w):
	var beam=w.look.sun_air
	var valley=w.valley
	w.teleport(-426.,-514.)
	w.set_hour(390)
	await frames(24)
	var sun=w.lighting.sun.global_basis.z
	var home=valley.sky_start
	var before=beam.uploads
	await frames(20)
	check_value("stationary",before,beam.uploads)
	var whole=[]
	var fringe=[]
	var tested=0
	var rid=beam.texture.get_rid()
	for step in [Vector2i(4,0),Vector2i(0,-4),Vector2i(-3,-5),Vector2i(-6,3),Vector2i(1,-1),Vector2i.ZERO,Vector2i(40,50),Vector2i(-45,3)]:
		var at=home+step
		beam.project(at,valley.span,valley.top,valley.sky_plane,sun)
		fringe.append(beam.upload_us)
		var candidate=beam.cache.duplicate()
		beam.cache.clear()
		beam.project(at,valley.span,valley.top,valley.sky_plane,sun)
		whole.append(beam.upload_us)
		for i in beam.WIDTH:
			var pixels=candidate[i].get_data()
			check_value("air overlap",pixels==beam.cache[i].get_data(),true)
			tested+=pixels.size()
		check_value("persistent grid",rid,beam.texture.get_rid())
	beam.revision=-1
	for t in [390,480,720,930,1050,1140,1260]:
		w.set_hour(t)
		await frames(7)
		check_value("beam response",beam.parameters.slice(0,4),w.look.row.sunlight)
		if t==930:
			w.sunpath()
			await frames(7)
			check_value("sun moved",beam.previous.is_equal_approx(w.lighting.sun.global_basis.z),true)
			w.sunpath()
			await frames(7)
			for layer in [0,1,2,0]:
				valley.show_nature(layer)
				await frames(7)
				check_value("beam live",beam.parameters[3]>0.,layer!=2)
	print("PROOF sun transport ",tested," recast ",whole," fringe ",fringe," failures ",faults.size())
	w.queue_free()
	await frames(4)
	quit(1 if faults else 0)

func follow_mist(w):
	var valley=w.valley
	var viewer=valley.flora.viewer
	if viewer and viewer.blades:
		for plant in viewer._plants:
			plant.set_shader_parameter("wind_intensity",0.)
	w.set_hour(990)
	w.teleport(-426.,-514.)
	await frames(40)
	Engine.time_scale=0.
	await frames(12)
	var depth=valley.SKY_SPAN
	var tex=valley.sky_air.texture
	var serial=tex.get_rid()
	var home=valley.sky_start
	w.look.follow_sky=false
	var peak=0.
	var mean=0.
	var copies=[]
	for j in 13:
		var next=home+[Vector2i.ZERO,Vector2i(-4,0),Vector2i(0,-4),Vector2i(4,0),Vector2i(0,4)][j%5]
		valley.sky_window(next,depth,depth)
		check_value("shared rid",tex.get_rid(),serial)
		copies.append(valley.sky_us)
		for i in 3:
			await RenderingServer.frame_post_draw
			var frame=root.get_texture().get_image()
			frame.convert(Image.FORMAT_RGB8)
			if j==0 and i==0:
				reference=frame
				continue
			var delta=reference.compute_image_metrics(frame,false)
			peak=maxf(peak,delta.max)
			mean=maxf(mean,delta.mean)
	Engine.time_scale=1.
	var revision=valley.sky_revision
	for i in range(520):
		var x=-471.+i*.25
		var p=Vector3(x,0.,-515.)
		var prev=valley.sky_revision
		valley.follow_cover(p)
		if prev!=valley.sky_revision:copies.append(valley.sky_us)
		var offset=p-valley.sky_air.origin
		check_value("inner",minf(offset.x,offset.z)>42. and maxf(offset.x,offset.z)<86.,true)
		if i%8==0:await process_frame
	check_value("paging",valley.sky_revision-revision in range(7,13),true)
	for p in [Vector3(-899.,0.,-749.),Vector3(1099.,0.,749.)]:
		valley.follow_cover(p)
		var before=valley.sky_revision
		for i in 100:valley.follow_cover(p)
		check_value("clamped border",valley.sky_revision,before)
	# RGB8 levels, mean over the complete 720p image. Isolated animated
	# pixels may jump by more when a silhouette crosses the cutaway.
	check_value("page continuity",is_finite(peak) and mean<.03,true)
	copies.sort()
	print("PROOF scrolling field, max ",peak," mean ",mean," samples ",copies," failures ",faults.size())
	w.queue_free()
	await frames(4)
	quit(1 if faults else 0)

var reference:Image
func boot_light(w):
	var dir=OS.get_cmdline_user_args()[0]
	var probes=w.look.soles
	w.set_camera(0)
	if "level_boots" in w.args:w.teleport(617.5,424.5)
	else:w.teleport(617,422)
	w.get_node("Interface").hide()
	w.street.orbit=PI*.5
	w.street.pitch=.73
	w.street.zoom=.4
	if "bare" in w.args:w.valley.show_nature(2)
	await frames(30)
	for h in [390,720,930,1050,1260]:
		w.set_hour(h)
		await frames(10)
		var light=w.lighting.sun
		await frames(5)
		print("SOLES ",h," bias ",light.shadow_bias," normal ",light.shadow_normal_bias," axis ",light.global_basis.z," probes ",probes.feet if probes else [])
		if probes:
			if h==1050:
				var actor=w.street.player
				print("SOLES player ",actor.position," visible ",actor.showcase_display_position()," floor ",actor.is_on_floor()," motion ",actor.movement_meter.sole_height)
				for side in 2:
					var box=AABB()
					var first=true
					for tuple in probes._soles[side]:
						var point=Transform3D(probes._presenter.display_world[tuple[0]])*Vector3(tuple[1])
						box=AABB(point,Vector3.ZERO) if first else box.expand(point)
						first=false
					print("SOLES shoe ",side," ",box)
			check_value("sole owner",probes.available(),true)
			if "level_boots" in w.args:
				if h==720 and w.valley.cover_profile and w.valley.cover_profile.daylight_sole_contact>0. and "game_boots" not in w.args:
					check_value("midday sole active",probes._strength()>0.,true)
				for shoe in probes.feet:check_value("flat support",shoe.w,probes._strength())
		var file=dir+"/jade-%04d.jpg"%h
		check_value("save",preload("review_color.gd").capture(root).save_jpg(file,.978),OK)
	if probes:
		if "stride" in w.args:await follow_shoes(w,probes,dir)
		for lens in [1,2,3,4]:
			w.set_camera(lens)
			await frames(5)
			check_value("reset sole "+str(lens),probes.feet,[Vector4.ZERO,Vector4.ZERO])
	print("SOLES failures ",faults)
	quit(0 if faults.is_empty() else 1)

func follow_shoes(w,probes,dir):
	w.teleport(145.,24.1)
	w.street.zoom=.47
	w.street.orbit=.52
	w.set_hour(990)
	await frames(25)
	var p=w.street.player
	p.scripted_input=true
	p.requested_run=true
	p.requested_direction=Vector2.RIGHT
	var start=p.position
	var flight=0
	var landing=0
	var peak=0.
	var placed=0
	var shots={}
	for i in 190:
		p.requested_jump=i>=40 and i<45
		await frames(1)
		var shown=p.showcase_display_position()
		var above=shown.y-w.valley.ground(shown.x,shown.z)
		peak=maxf(peak,above)
		var weight=maxf(probes.feet[0].w,probes.feet[1].w)
		if above>.6:
			flight+=1
			check_value("airborne",weight,0.)
		for shoe in probes.feet:
			if shoe.w<=0.:continue
			check_value("power",shoe.w<=probes._strength()+.00001,true)
			check_value("support",shoe.y,w.valley.ground(shoe.x,shoe.z))
			placed+=1
		var label=""
		if i>9 and i<39 and weight>0.:label="run"
		if above>.3 and flight==0:label="rise"
		if flight==4:label="air"
		if flight>0 and weight>0.:
			landing+=1
			label="touch" if landing==1 else "runout"
		if label!="" and not shots.has(label):
			shots[label]=i
			check_value("save gait",preload("review_color.gd").capture(root).save_jpg(dir+"/"+label+".jpg",.978),OK)
	p.requested_direction=Vector2.ZERO
	p.requested_run=false
	p.scripted_input=false
	print("SOLES stride ",p.position-start," peak ",peak," flight ",flight," landing ",landing," contacts ",placed," shots ",shots)
	check_value("running",p.position.x-start.x>2.,true)
	check_value("jump",flight>=3,true)
	if probes._strength()>0.:check_value("recovery",landing>2,true)

func turn_crown(w):
	var dir=OS.get_cmdline_user_args()[0]
	w.set_camera(0)
	w.teleport(-426.,-514.)
	w.get_node("Interface").hide()
	w.street.zoom=2.7
	for i in range(5):
		w.street.pitch=[.23,.38,.54,.65,1.05][i]
		for h in [420,930,1260]:
			w.street.orbit=atan2(12.,16.)+(1.6 if h==930 else 0.)
			w.set_hour(h)
			await frames(14)
			print("PROOF crown ",i," ",h," near ",w.camera.near," size ",w.camera.size)
			if "short_near" not in w.args:
				var bottom=(25.-w.camera.near)*sin(w.street.pitch)-w.camera.size*.5*cos(w.street.pitch)
				check_value("foreground covered",bottom>15.,true)
			if "clear_sky_edge" not in w.args and w.look.fog_on and i==0:
				check_value("ridge fog",w.look.horizon and w.look.horizon.visible,true)
			var file=dir+"/low%d-%04d.jpg"%[i,h]
			check_value("save",preload("review_color.gd").capture(root).save_jpg(file,.962),OK)
	for lens in [1,2,3,4,0]:
		w.set_camera(lens)
		await frames(5)
		check_value("no mist sheet outside low angle",not w.look.horizon or not w.look.horizon.visible,true)
		if lens==0:check_value("original game plane",w.camera.near,-8.)
	print("PROOF corners ",faults.size())
	quit(0 if faults.is_empty() else 1)

func ridge_walk(w):
	# Test the final Environment on the mobile renderer, including a switch
	# back to the original WorldMap transfer from the alternative blue hour.
	for lens in [1,2]:
		w.set_camera(lens)
		for h in [720,1110,1170,1220,1260,0]:
			w.set_hour(h)
			var baseline=[]
			for i in [0,1,0]:
				w.air_choice(i)
				await frames(4)
				var env=w.camera.environment
				var sky=env.sky.sky_material
				var values=[env.fog_depth_curve,env.fog_light_color,sky.get_shader_parameter("center"),env.fog_height_density]
				if baseline.is_empty():baseline=values
				elif i==0:
					for k in values.size():check_value("wide restore",values[k],baseline[k])
				else:
					check_value("ridge ramp",values[0]>baseline[0],h in [1170,1220])
					check_value("sky changed",values[2]!=baseline[2],h!=720)
				check_value("one fog source",w.look.mist.visible,false)
				check_value("clear receivers",w.look.receivers.is_empty(),true)
	print("PROOF ridge switches 36 failures ",faults.size())
	quit(0 if faults.is_empty() else 1)

func zoom_walk(w):
	var look=w.look
	var dir=OS.get_cmdline_user_args()[0]
	var tested=0
	var changes=0
	var fixed="fixed_kernel" in w.args
	w.set_camera(0)
	w.teleport(-426.,-514.)
	w.street.orbit=atan2(12.,16.)
	w.street.pitch=asin(.6)
	w.get_node("Interface").hide()
	for h in [420,480,720,930,1180,1260]:
		w.street.orbit=atan2(12.,16.)+(.96 if h==480 else 0.)
		w.set_hour(h)
		await frames(10)
		for span in [14.5,18.,21.,24.,26.,27.5,29.,31.,35.,39.15,26.,14.5]:
			w.street.zoom=span/14.5
			await frames(5)
			var actual=w.camera.size
			check_value("span",actual,float(span))
			var nominal:float=look.row.light[0][Track.LIGHT.find("shadow_blur")]
			var actual_blur:float=w.lighting.sun.shadow_blur
			nominal*=w.low_sun_filter(look.hour)
			var depth:float=w.camera.far-w.camera.near
			check_value("shadow filter bounded",actual_blur>=nominal*.68-.0001 and actual_blur<=nominal+.0001,true)
			if depth>90. and w.shadow_span_compensation>0.:
				check_value("wide shadow correction",actual_blur<nominal,true)
			check_value("phase weight",look.phase.active,look.phase.phase_weight(h/60.)>0.)
			for mat in [w.valley.flora.mat,w.valley.flora.canopy_mat,w.valley.flora.deadwood]:
				if mat and "clear_branches" not in w.args:check_value("branch air",look.receivers.has(mat),true)
			if not look.phase.active:continue
			var observed=look.phase._native._statistics_blur_scale()
			var expected=1. if fixed else Clock.zoom_response(look.row.signals.zoom_kernel,actual)
			check_value("zoom response",observed,expected)
			tested+=1
			if observed<.999:changes+=1
			if span in [14.5,26.,31.,39.15] and "shots" in w.args:
				var file=dir+"/size%d-%04d.jpg"%[roundi(span*10.),h]
				check_value("save",preload("review_color.gd").capture(root).save_jpg(file,.969),OK)
		print("PROOF zoom ",h," active ",look.phase.active," kernel ",look.row.signals.zoom_kernel)
	check_value("zoom active",tested>0,true)
	check_value("zoom variable",changes>0,not fixed)
	print("PROOF zoom count ",tested," varied ",changes," faults ",faults.size())
	quit(0 if faults.is_empty() else 1)

func run():
	var old=root.use_hdr_2d
	var w=preload("World.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	await frames(16)
	if not w.look or not w.look.active:
		print("PROOF no gameplay lighting")
		quit(1)
		return
	for h in [0.,4.5,8.5,12.,17.,20.5,23.]:
		check_value("unchanged shadow filter",w.low_sun_filter(h),1.)
	check_value("sunrise edge",w.low_sun_filter(6.),1.+w.sunrise_softness)
	check_value("sunset edge",w.low_sun_filter(19.),1.+w.sunset_softness)
	if "fireflies" in OS.get_cmdline_user_args():
		await visit_banks(w)
		return
	if "boot_light" in OS.get_cmdline_user_args():
		await boot_light(w)
		return
	if "turn_crown" in OS.get_cmdline_user_args():
		await turn_crown(w)
		return
	if "ridge_walk" in OS.get_cmdline_user_args():
		await ridge_walk(w)
		return
	if "zoom_walk" in OS.get_cmdline_user_args():
		await zoom_walk(w)
		return
	if "roadside" in OS.get_cmdline_user_args():
		await roadside(w)
		return
	if "sun_grid" in OS.get_cmdline_user_args():
		await check_beam(w)
		return
	if "sky_steps" in OS.get_cmdline_user_args():
		await follow_mist(w)
		return
	if "district" in OS.get_cmdline_user_args():
		await district(w)
		return
	if "switches" in OS.get_cmdline_user_args():
		await transitions(w)
		return
	var look=w.look
	check_value("current gameplay inputs",look.baseline.get("current",false),true)
	var src=Clock.local()
	var count=0
	for loc in [[-426,-514],[682,390],[-52,10]]:
		w.teleport(loc[0],loc[1])
		for h in [0,390,720,721,930,1050,1140,1180,1260,1320,1440]:
			w.set_hour(h)
			await frames(9)
			var row=Clock.unpack(src,h%1440)[h%Clock.STEP]
			check_clouds(w,row)
			var env=w.camera.environment
			check_value("clock",look.hour,(h%1440)/60.)
			var visitor=w.valley.flora.viewer
			if visitor and visitor.blades and "flat_roots" not in w.args:
				var attached=0
				for plant in visitor._plants:
					if not plant.get_shader_parameter("tinted_grass") or not plant.get_shader_parameter("pasture"):continue
					check_value("local sky",plant.get_shader_parameter("rooted_sky"),true)
					check_value("root palette",plant.get_shader_parameter("study_grass_root_palette"),row.roots[6])
					check_value("ground mix",plant.get_shader_parameter("study_ground_sky_mix"),row.roots[0].w)
					check_value("twilight",plant.get_shader_parameter("study_twilight_ground_ambient"),row.roots[8])
					attached+=1
				check_value("ground coverage",attached>0,true)
			var expected_light=row.light[0].duplicate()
			if w.lens_id==0:
				var scale=clampf(72./(w.camera.far-w.camera.near),.68,1.)
				var noon=smoothstep(7.,11.,look.hour)*(1.-smoothstep(14.,17.,look.hour))
				scale=maxf(.68,scale*(1.-w.high_sun_definition*noon))
				expected_light[Track.LIGHT.find("shadow_blur")]*=lerpf(1.,scale,w.shadow_span_compensation)
				expected_light[Track.LIGHT.find("shadow_blur")]*=w.low_sun_filter(look.hour)
			check_keys(w.lighting.sun,Track.LIGHT,expected_light)
			check_keys(w.lighting.sun,Clock.SHADOW,row.sun)
			check_keys(env,Track.SKY,row.light[1])
			check_keys(look._player_light,Track.LAMP,row.light[2])
			check_keys(look._player_light,Clock.TORCH+["shadow_opacity"],row.torch)
			check_value("mist grid",look.mist._lantern_grid().size(),592 if row.torch[3] and row.light[2][4] and row.mist.player_light_weight>0. else 0)
			check_value("sky",env.sky.sky_material.get_shader_parameter("center"),row.sky_rgb)
			check_value("lut",env.adjustment_color_correction.resource_path,row.lut)
			check_value("mist",look.mist.effect.snapshot().ready,true)
			check_value("shader",look._exposure_effect.failure(),"")
			check_value("phase",look.phase.active,look.phase.phase_weight(look.hour)>0.)
			check_value("curve",env.tonemap_mode,Environment.TONE_MAPPER_LINEAR if look.phase.active else Environment.TONE_MAPPER_FILMIC)
			check_value("fog",env.fog_density,0.)
			check_value("edges",look._exposure_effect.snapshot().get("reference_failure",""),"")
			check_value("receiver",look.receivers.has(w.valley.mat),true)
			check_value("caster",look.receivers.has(w.street.plan.clay),true)
			check_value("shadow",w.valley.mat.get_shader_parameter("night_return"),Vector3.ZERO)
			count+=1
		print("PROOF ",loc," count ",count," failures ",faults.size()," programs ",look.compiled.size()," air ",look.mist.effect.snapshot().bytes)
	for lens in [2,1,3,4,0,1,0]:
		w.set_camera(lens)
		await frames(12)
		if w.street.actor and "plain_jade" not in w.args:
			check_value("Jade materials",look.walker.surfaces.size(),5)
			for pair in look.walker.suit._rows:
				check_value("Jade override",pair[0].get_surface_override_material(pair[1]),pair[3] if lens<3 else pair[2])
		check_value("restore",look.active,lens<3)
		check_value("release sky",look.drift.running,lens<3 and "clear_county" not in w.args)
		check_value("restore HDR",root.use_hdr_2d,true if lens<3 else old)
		check_value("restore shader",look.receivers.is_empty(),lens!=0)
		check_value("restore compositor",w.camera.compositor==look._exposure_compositor,lens<3)
		check_value("air menu",w.air_menu.visible,lens<3)
		check_value("mist volume",look.mist.visible,lens==0)
		if lens in [1,2]:
			check_value("wide lamp",look._player_light.visible,lens==1)
			check_value("wide phase",look.phase.active,true)
			check_value("far",w.camera.environment.fog_depth_end>200.,true)
			check_value("wide light",w.camera.environment.sky.sky_material.get_shader_parameter("center"),look.row.sky_rgb)
		if lens!=0:check_value("perspective sky",w.camera.environment.sky.sky_material.shader,preload("horizon.gdshader"))
	w.set_hour(1260)
	for i in [1,2,0]:
		var key=InputEventKey.new()
		key.pressed=true
		key.keycode=KEY_I
		w._unhandled_input(key)
		await frames(9)
		check_value("menu",w.air_menu.selected,i)
		check_value("grade",look.active,i!=2)
		check_value("fog plus",look.pockets.stronger,i==1)
		check_value("hdr",root.use_hdr_2d,i!=2 or old)
		if i!=2:check_value("phase ready",look.phase.active,true)
	# Switch between the portable, calibrated and optional evening finishes.
	# The height layer belongs only to the low floodplain in wide views.
	for lens in [2,1,0]:
		w.set_camera(lens)
		for h in [1260,720]:
			w.set_hour(h)
			for i in [1,0,1,2,0]:
				w.air_choice(i)
				await frames(5)
				var evening=i==1 and h==1260
				var low=evening and lens!=0
				var plan=w.street.plan
				for mat in [plan.clay,plan.market.mat,plan.station.mat]:
					check_value("paving",mat.get_shader_parameter("stone_sky")>0.,evening)
				if lens==0 and h==1260 and i!=2:
					var ratio=look._player_light.omni_range/look.row.light[2][2]
					check_value("lamp reach",ratio<.9 if evening else is_equal_approx(ratio,1.),true)
					check_value("scatter reach",is_equal_approx(look.mist._radius,look.row.radius*ratio),true)
				if lens==2 and i!=2:
					var env=w.camera.environment
					var old_pitch=w.street.pitch
					w.street.pitch=.5
					var last=-1.
					for y in range(0,591,10):
						var shift=w.street.flight_air(y)
						var dip=env.sky.sky_material.get_shader_parameter("horizon_dip")
						check_value("rim slope",dip>=last and dip<.25,true)
						check_value("far line",env.fog_depth_end<710.+shift*1.43,true)
						last=dip
					w.street.pitch=old_pitch
					w.street.flight_air(1.)
					check_value("eye density",env.fog_density,w.street.valley_density)
					check_value("eye range",env.fog_depth_end,w.street.valley_end)
				check_value("shallow",w.camera.environment.fog_height_density>0.,low)
				if lens!=0:
					var basin=w.camera.environment.sky.sky_material.get_shader_parameter("basin")
					check_value("distant canopy",basin!=null and basin>0.,low)
				for mat in [w.valley.mat,w.valley.park,w.valley.backdrop.ground_material]:
					var wind=i==1 and lens!=0 and "smooth_pool" not in w.args
					check_value("wind angle",mat.get_shader_parameter("wave_angle")>0.,wind)
					check_value("tint",mat.get_shader_parameter("stream_mist")>0.,evening)
					check_value("moon",mat.get_shader_parameter("moon_return")>0.,low)
	w.set_hour(1260)
	await frames(9)
	check_crossing(look)
	check_mask(look)
	w.set_hour(420)
	await frames(8)
	check_value("canopy field",look.mist.has_sky_field(),true)
	for visibility in [0,1,2,0]:
		w.valley.show_nature(visibility)
		await frames(4)
		var sky=look.mist._sky_parameters()
		check_value("canopy grid",sky.size(),12)
		if sky.size()==12:
			check_value("sky scatter",sky[3]>0.,visibility!=2)
			check_value("ambient shade",sky[7]>0.,visibility!=2)
	w.set_hour(1180)
	for i in [1,0,1,2,0]:
		w.air_choice(i)
		await frames(6)
		if i==2:continue
		var c=w.camera.environment.sky.sky_material.get_shader_parameter("center")
		check_value("blue hour center",c==look.row.sky_rgb,i==0)
		var expected:Vector3=look.row.mist.linear_scatter_rgb
		if w.mode=="World" and w.mist_lift>0.:
			var amount:float=(1.-smoothstep(19.5,21.,1180./60.))*w.dusk_sky_balance*minf(w.mist_lift/.46,1.)
			expected*=Vector3.ONE.lerp(Vector3(.48,1.18,1.10),amount)
		check_value("blue hour scattering",look.mist._profile.linear_scatter_rgb.is_equal_approx(expected),i==0)
	w.set_hour(1260)
	await frames(6)
	for on in [false,true]:
		var key=InputEventKey.new()
		key.pressed=true
		key.keycode=KEY_Y
		w._unhandled_input(key)
		await frames(6)
		check_value("lamp",look._player_light.visible,on)
		if look.walker.enabled:
			for mat in look.walker.copies:
				var native_copy=look.walker.copies[mat]
				check_value("floor",mat.get_shader_parameter("glow_energy"),native_copy.emission_energy_multiplier)
				check_value("shade",mat.get_shader_parameter("albedo_tint"),native_copy.albedo_color)
				check_value("wrapped",mat.get_shader_parameter("survivor_lamp_return").x>0.,on)
				check_value("no duplicate lamp",mat.get_shader_parameter("portable_night_return"),Vector3.ZERO)
		check_value("lantern grid Y",look.mist._lantern_grid().size(),592 if on else 0)
		check_value("air",look.mist._profile.player_light_weight>0.,on)
	if "hud" in OS.get_cmdline_user_args():
		preload("review_color.gd").capture(root).save_jpg(OS.get_cmdline_user_args()[0]+"/hud.jpg",.94)
	w.cycle_state()
	w.set_hour(0)
	await frames(12)
	check_value("grid",w.street.plan.market.aged,true)
	check_value("light",look._player_light.visible,true)
	w.queue_free()
	await frames(3)
	check_value("root HDR",root.use_hdr_2d,old)
	print("PROOF checks ",count," failures ",faults.size()," HDR ",root.use_hdr_2d)
	quit(0 if faults.is_empty() else 1)

func visit_banks(w):
	var bugs=w.sparks
	w.air_choice(0)
	w.teleport(682.,390.)
	w.set_hour(1210)
	await frames(6)
	check_value("standard WorldMap",bugs.group,null)
	var source=w.street.trail_light
	var original=source.shadow_blur
	check_value("base torch",original,w.look.row.torch[2])
	w.air_choice(1)
	await frames(6)
	if not bugs.group:
		print("PROOF no swarm")
		quit(1)
		return
	var rim=w.look.canopy_filter
	if rim:
		check_value("band program",rim.snapshot().get("forest_rim",false),true)
		check_value("dusk fade",w.valley.flora.canopy_mat.get_shader_parameter("brush_rim"),1.)
	if source.enabled and w.look.soles and "hard_pool" not in w.args and "game_boots" not in w.args:
		var toggle=InputEventKey.new()
		toggle.keycode=KEY_Y
		toggle.pressed=true
		for lit in [true,false,true]:
			if source.enabled!=lit:w._unhandled_input(toggle)
			await frames(3)
			check_value("night edge",source.shadow_blur,2.9 if lit else original)
			check_value("night soles",w.look.soles.fill_gain,.52 if lit else .16)
			check_value("night opacity",source.shadow_opacity,w.look.row.torch[4])
		w.air_choice(0)
		check_value("restore torch",source.shadow_blur,original)
		check_value("restore soles",w.look.soles.fill_gain,0.)
		w.air_choice(1)
	var swarm=bugs.group.multimesh
	var count=swarm.instance_count
	check_value("resident",count>0 and bugs.group.visible,true)
	var key=InputEventKey.new()
	key.keycode=KEY_O
	key.pressed=true
	for level in [1,2,0]:
		w._unhandled_input(key)
		await frames(3)
		check_value("quality",bugs.quality,level)
		check_value("switch",bugs.group.visible,level!=2)
		if level==1:check_value("light",swarm.instance_count<count and swarm.instance_count>0,true)
	for lens in [1,2,3,4,0]:
		w.set_camera(lens)
		await frames(4)
		check_value("lens "+str(lens),bugs.group.visible,lens<3)
	for m in [720,1140,1170,1200,1260,1340,0,1210]:
		w.set_hour(m)
		await frames(4)
		check_value("time "+str(m),bugs.group.visible,m>1140 and m<1340)
	for layer in [1,2,0]:
		w.valley.show_nature(layer)
		await frames(3)
		check_value("nature",bugs.group.visible,layer==0)
	for option in [2,0,1]:
		w.air_choice(option)
		await frames(3)
		check_value("atmosphere",bugs.group.visible,option==1)
		if rim:check_value("restore canopy",w.valley.flora.canopy_mat.get_shader_parameter("brush_rim"),1. if option==1 else 0.)
	if rim:
		w.teleport(-426.,-514.)
		await frames(8)
		check_value("trunk mask",rim.window.w<0.,true)
		w.air_choice(0)
		await frames(4)
		check_value("standard canopy only",rim.window.w<0. and rim.extension<0.,true)
		check_value("night aperture",w.valley.flora.canopy_mat.get_shader_parameter("lantern_rim"),0. if "round_lens" in w.args else 1.)
		check_value("standard aperture",w.valley.flora.canopy_mat.get_shader_parameter("brush_rim"),0.)
		w.set_camera(1)
		await frames(4)
		check_value("release night aperture",w.valley.flora.canopy_mat.get_shader_parameter("lantern_rim"),0.)
		check_value("no rim in perspective",rim.window,Vector4.ZERO)
		w.set_camera(0)
		await frames(4)
		w.air_choice(1)
		w.set_hour(720)
		await frames(4)
		check_value("noon canopy",w.valley.flora.canopy_mat.get_shader_parameter("brush_rim"),0.)
	var pockets=w.look.pockets
	var n=0
	var high=0
	var costs=[]
	# Sweep across bin edges. Every flashing individual inside the
	# visible radius must keep the same position and animation data.
	for place in pockets.main.slice(0,180):
		var a=Vector2(place.x,place.z)
		var b=a+Vector2(5.,-3.)
		var start=Time.get_ticks_usec()
		var one=bugs.scatter(pockets,a,0)
		costs.append(Time.get_ticks_usec()-start)
		high=maxi(high,one.size()/16)
		var two=bugs.scatter(pockets,b,0)
		var live={}
		for i in range(0,two.size(),16):
			live[Vector2(two[i+3],two[i+11])]=two.slice(i+12,i+16)
		for i in range(0,one.size(),16):
			var root_pos=Vector2(one[i+3],one[i+11])
			if root_pos.distance_to(b)>=26.:continue
			n+=1
			check_value("phase",live.get(root_pos),one.slice(i+12,i+16))
	costs.sort()
	print("PROOF fireflies ",count," continuity ",n," worst group ",high," P95 us ",costs[floori(costs.size()*.95)]," faults ",faults)
	quit(0 if faults.is_empty() else 1)
