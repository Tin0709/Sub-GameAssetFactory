extends Node3D
## An inspection mode of ArchitectureLab, sharing its sun, time tracks and UI.
const Plans=preload("res://scenes/dev/architecture/street_plans.gd")
const Hero=preload("res://scenes/dev/greyford_v2/jade_actor.gd")
const JadeSkin=preload("res://scripts/mechanic_lab_player_skin.gd")
const VIEWS:=["Từ trên","Góc ¾","Mặt phố","Gameplay"]
const ARM:=Vector3(12,15,16)
var lab
var saved:Dictionary={}
var view:=Camera3D.new()
var plan:Plans
var layout:=-1
var review:=preload("res://scenes/dev/architecture/creek/review_dock.gd").new()
var lens:=1
var lab_flight=preload("lab_flight.gd").new()
var flight_return:Dictionary={}
var covered:=true
var circuit:=0
const Pool=preload("res://scenes/dev/architecture/creek/practicals.gd")
var practicals:Pool
const CIRCUITS:=["Tất cả","Trần","Đèn bàn","Ngoài trời","Tắt"]
var player:Hero
var actor:JadeSkin
var presentation:=preload("res://scripts/world_map_presentation.gd").new()
var actors:=Node3D.new()
var orbit:=0.
var pitch:=0.
var zoom:=1.
var target:=Vector3.ZERO
var old_time:=0
var old_atlas:=0
var old_distance:=0.
var old_shadows:=Vector2.ONE
const StreetFinish=preload("../world/street_finish.gd")
var street_finish
var trail_light=preload("../world/walking_light.gd").new()
const ValleySky=preload("../world/creek_atmosphere.gd")
func use_valley_sky()->bool:
	return layout==3 and not "--cp11-light" in OS.get_cmdline_user_args()

func walk_lighting()->bool:
	return lens==3 and use_valley_sky()

func restore_sun():
	lab.lighting.sun.shadow_blur=old_shadows.x
	lab.lighting.sun.shadow_opacity=old_shadows.y

var paused:=false
var eyes:=false
var point:=-1
var settling:=false
const STOPS:=[Vector2(-9.9,5.75),Vector2(-2.36,1.8),Vector2(1.92,5.81),Vector2(9.,1.),Vector2(8.58,-5.12),Vector2(-10.8,-7.),Vector2(-10.8,-14.),Vector2(-6.,15.)]
const NAMES:=["Rau quả","Dãy kệ","Thu ngân","Đông lạnh","Nhân viên","Trong kho","Nhập hàng","Lối vào"]

var vista:=""
var wide_area:=false
var inspect_lower:=false
var residential:=-1
var location:=""
var cam_y:=0.
func home():
	return plan.homes[residential] if residential>=0 and residential<plan.homes.size() else null

func select_house(i:int)->void:
	vista=""
	if i>=plan.homes.size():return
	residential=i
	inspect_lower=false
	at_finch=false
	if not covered:command("roof")
	review.tab=review.DETAIL
	set_lens(1)

func farm_view()->void:
	vista=""
	select_house(10)
	wide_area=true
	target=Vector3(167.,2.,-3.)
	pitch=.637
	orbit=-.372
	zoom=2.318
	frame_view()

func shop_row(overhead:=false)->void:
	vista=""
	select_house(6)
	review.pair=true
	if overhead:set_lens(0)
	review.pair=true
	target=Vector3(-44.,1.7,35.8)
	orbit=PI+(.0 if overhead else .286)
	zoom=.155 if overhead else .866
	pitch=1.565 if overhead else .351
	frame_view()

func neighbourhood()->void:
	vista=""
	if plan.homes.size()<2:return
	select_house(1)
	review.pair=true
	target=Vector3(67.,1.5,33.)
	zoom=1.48
	orbit=deg_to_rad(202.)
	pitch=.564
	frame_view()

func focus_level(level:int)->void:
	if not home():return
	inspect_lower=level==0
	set_lens(1)
	if covered:command("roof")
	target=home().position+Vector3.UP*level*3.2
	pitch=1.363
	orbit=home().rotation.y if residential>=9 else 0. if residential==4 else PI
	if plan.campus_pad:
		fit_county_lot()
		frame_view()
		return
	zoom=1.036 if residential==10 else .864 if residential==9 else .959 if residential==8 else .734 if residential==4 else .803 if residential==3 else .572
	frame_view()

var at_finch:=false
const FINCH_POINTS:=[Vector2(3.44,18.96),Vector2(-3.21,10.21),Vector2(.04,4.95),Vector2(3.43,1.29),Vector2(-2.89,-1.584),Vector2(5.87,2.06),Vector2(9.96,3.06),Vector2(-.94,-5.88)]
const FINCH_NAMES:=["Trụ bơm","Sân xe","Cửa tiệm","Thu ngân","Tủ lạnh","Cà phê","Bơm hơi","Nhập hàng"]

func actor_house(loc:Vector3):
	for house in plan.homes:
		var fpos:Vector3=house.to_local(loc)
		if house.style>=5 and house.style<8 and absf(fpos.x)>5.:continue
		if absf(fpos.x)>maxf(10.4,house.width+1.) or absf(fpos.z)>maxf(11.2,house.depth+1. if house is CountyHome and plan.campus_pad else 0.):continue
		return house
	return null

func update_cover()->void:
	if not plan.market:return
	if player and trail_light.visible:trail_light.follow(player.showcase_display_position())
	var follow:=lens==3 and not eyes
	plan.clay.set_shader_parameter("following",follow)
	var distance:=view.position.distance_to(target)
	if plan.country:
		var land=plan.country
		land.gear.mat.set_shader_parameter("cutaway",follow)
		land.gear.mat.set_shader_parameter("eye_distance",distance)
		land.field.look(view,target,follow,player.global_position if player and lens==3 else Vector3(-999.,0.,0.))
		for props in [land.props,land.wear]:
			props.clay.set_shader_parameter("following",follow)
			props.clay.set_shader_parameter("preserve_shadows",true)
			props.clay.set_shader_parameter("eye_distance",distance)
	plan.clay.set_shader_parameter("eye_distance",distance)
	settling=false
	for m in [plan.market,plan.station]:
		m.plants.mat.set_shader_parameter("following",follow)
		var foot:Vector3=m.to_local(target)
		var within:bool=m.cover.crosses(foot)
		m.open_roof(not covered or (follow and within))
		settling=settling or (not m.opened and m.cover.amount>0.)
		var visible_room:bool=m.opened or m.cover.amount>0. or lens==2 or eyes or pitch<.42
		# Subpixel fixtures behind a closed roof don't warrant a full interior pass.
		var distant:=lens==0 or (lens==1 and view.size>=39.) or (lens==2 and view.position.distance_to(m.position)>58.)
		m.layers.fit.visible=visible_room or not distant
		if distant and not m.opened and m.cover.amount<=0. and lens==2:
			visible_room=false
			m.layers.fit.visible=false
		for key in ["staff","fresh","goods","reserve"]:
			m.layers[key].visible=visible_room and (key not in ["fresh","reserve"] or not m.aged)
		if m.glass_mat:
			m.glass_mat.set_shader_parameter("following",follow)
			m.glass_mat.set_shader_parameter("eye_distance",distance)
		m.mat.set_shader_parameter("cutaway",follow)
		m.mat.set_shader_parameter("eye_distance",distance)
	for house in plan.homes:
		house.observe(target,follow,not covered and (residential<5 or (review.pair and house.style>=5 and house.style<8) or home()==house),inspect_lower,distance,view.position.distance_to(house.position)<31. or (lens==1 and view.size<32. and target.distance_to(house.position)<25.),view.position)
		if house.has_method("sun_patch"):
			house.sun_patch(target,view.position,lens,lab.lighting.sun.global_basis.z)
		settling=settling or house.transitioning()
	var gas=plan.station
	var f:Vector3=gas.to_local(target)
	practicals.focus(target,lens>=2 and not gas.aged,circuit,gas.mat.get_shader_parameter("night"))
	# Include the projection of the high pump roof for oblique gameplay views.
	var offset:=Vector3(sin(orbit),0.,cos(orbit))*4.23/maxf(.15,tan(minf(pitch,1.56)))
	var blocks:bool=gas.canopy.footprint.has_point(Vector2(f.x+offset.x,f.z+offset.z))
	gas.canopy_open=not covered or (follow and (gas.canopy.crosses(f) or blocks))
	if actor:
		var loc:Vector3=player.global_position
		var place:=""
		var house=actor_house(loc)
		if house:
			var fpos:Vector3=house.to_local(loc)
			var field=house.high_field if house.floor_index==1 and house.high_field else house.field
			plan.market.ambient.shade(fpos,house.dusk,not house.aged and circuit in [0,1],field,house is CountyHome,trail_light.bounce)
			place=house.name+"   /   T"+str(house.floor_index+1)+"   ·   "+house.room(fpos)
		if location!=place:
			location=place
			lab.panel.queue_redraw()
		if not place.is_empty():return
		var near_station:=loc.distance_squared_to(gas.position)<loc.distance_squared_to(plan.market.position)
		var b=gas if near_station else plan.market
		plan.market.ambient.shade(b.to_local(loc),b.mat.get_shader_parameter("night"),not b.aged and circuit in [0,1],gas.field if near_station else null,false,trail_light.bounce)

func next_stop(index:=-1)->void:
	if vista!="":
		var keys=plan.country.LOOKS.keys()
		vista=keys[index if index>=0 else (keys.find(vista)+1)%keys.size()]
		set_lens(3)
		return
	if not plan.market:
		set_lens(3,true)
		return
	if not player:return
	if lens!=3:set_lens(3)
	var count:int=home().stops.size() if home() else STOPS.size()
	point=index if index>=0 and index<count else (point+1)%count
	if home():
		var stop:Array=home().stops[point]
		cam_y=stop[3] if stop.size()>3 else 0.
		target=home().to_global(Vector3(stop[1],cam_y+.01,stop[2]))
		cam_y=target.y
		player._reset_map_actor_at(target,PI)
		orbit=home_yaw() if eyes else home().rotation.y+.42 if residential>=9 else .42 if residential==4 else PI+(0. if residential==2 and point==4 else .55)
		pitch=.269 if eyes else .862
		zoom=1. if eyes else .635
		frame_view()
		return
	var p:Vector2=FINCH_POINTS[point] if at_finch else STOPS[point]
	var b=plan.station if at_finch else plan.market
	target=b.to_global(Vector3(p.x,.01,p.y))
	player._reset_map_actor_at(target,.54)
	if not eyes:
		orbit=atan2(ARM.x,ARM.z)+(PI if point in [5,6] else 0.)
	if eyes:
		orbit=deg_to_rad([70.,31.,-14.,-40.,31.,211.,211.,31.][point])
		if at_finch:orbit=deg_to_rad([73.,-18.,0.,-43.,0.,-90.,90.,180.][point])
		pitch=.065
	frame_view()

# Look from each visit marker towards the activity, not always due north.
func home_yaw()->float:
	if point<0:return home().rotation.y
	var angles:Array=[[0.,-112.,-43.,27.,151.,7.,4.,92.],[0.,51.,42.,-19.,-148.,1.,0.,61.],[0.,46.,-45.,62.,0.,148.,23.,-141.]]
	if residential>=9:return home().rotation.y+deg_to_rad(home().yaw_stops[point])
	if residential==8:return PI+deg_to_rad([0.,0.,0.,92.,180.,0.,-90.,0.][point])
	if residential>=5:return PI+deg_to_rad([0.,70.,-70.,12.,0.,-90.,180.,0.][point])
	if residential==4:return deg_to_rad([23.,70.,0.,-35.,-27.,-33.,180.,0.][point])
	if residential==3:return PI+deg_to_rad([0.,25.,-60.,-76.,-48.,0.,-34.,-86.][point])
	return PI+deg_to_rad(angles[residential][point])

func pov()->void:
	if not plan.market or not player:return
	if lens!=3:set_lens(3)
	eyes=not eyes
	if street_finish:lighting()
	actor.visible=not eyes
	zoom=1.
	orbit=(home_yaw() if eyes else home().rotation.y+.42 if residential>=9 else .42 if residential==4 else PI+.49) if home() else (deg_to_rad(31.) if eyes else atan2(ARM.x,ARM.z))
	if vista!="":orbit=0. if vista in ["corn","brook"] else -PI*.5 if vista=="blades" else plan.country.LOOKS[vista][5]
	if home() and not eyes:zoom=.66
	pitch=(.269 if home() and point>=0 else .067) if eyes else asin(ARM.y/ARM.length())
	frame_view()

func prepare(owner_lab)->void:
	name="MainStreet"
	lab=owner_lab
	for node in lab.get_children():
		if node is Node3D and node!=self and node!=lab.lighting.sun:
			saved[node]=node.visible
			node.hide()
	paused=lab.mill.paused
	lab.mill.paused=true
	# This inspection mode has three room shadow slots and an optional walking light. Respect a
	# smaller platform budget, and restore the caller's viewport on exit.
	old_atlas=get_viewport().positional_shadow_atlas_size
	get_viewport().positional_shadow_atlas_size=mini(old_atlas,2048)
	old_distance=lab.lighting.sun.directional_shadow_max_distance
	old_time=lab.lighting.minutes
	old_shadows=Vector2(lab.lighting.sun.shadow_blur,lab.lighting.sun.shadow_opacity)
	lab.lighting.set_display(true,true)
	lab.lighting.set_minutes(810)
	add_child(actors)
	actors.add_child(trail_light)
	trail_light.enabled=false
	add_child(presentation)
	add_child(view)
	view.make_current()
	view.near=.075
	view.far=620.
	if JadeSkin.source_available("Jade"):
		player=Hero.new()
		player.name="Jade"
		actors.add_child(player)
		player.run_speed=4.35
		player.walk_speed=1.55
		player.set_process_input(false)
		player.set_process_unhandled_input(false)
		for m in player.find_children("*","MeshInstance3D",true,false):m.hide()
		actor=JadeSkin.new()
		if player.primary_ready and actor.setup(player,"Jade"):
			presentation.begin(self)
			presentation.setup()
			trail_light.bind_skin(actor)
			actor.show_skin(true)
		else:
			actor.free()
			player.free()
			player=null
	show_layout(3)

func restore()->void:
	if street_finish:street_finish.reset()
	for node in saved:node.visible=saved[node]
	get_viewport().positional_shadow_atlas_size=old_atlas
	lab.mill.paused=paused
	lab.lighting.sun.directional_shadow_max_distance=old_distance
	restore_sun()
	lab.lighting.east_west=false
	lab.lighting.set_minutes(old_time)
	DisplayServer.window_set_title("Architecture Lab   /   "+lab.title())

const CountyHome=preload("../world/homestead.gd")
const Campus=preload("campus_pad.gd")
func preview_lot(lot:String)->void:
	var large=Campus.applies(lot)
	var aged=plan.market.aged
	if not plan.review_pad or plan.campus_pad!=large:
		show_layout(3,true,large)
		if plan.market.aged!=aged:command("aged" if aged else "fresh")
	if plan.homes.back() is CountyHome:
		var previous=plan.homes.pop_back()
		previous.free()
	var source=preload("../world/lot_factory.gd")
	# Only the temporary Inspector opened from CP14 supplies the associated
	# garden. Standalone county previews keep the original source.
	var gardens=lab.get_meta("review_gardens") if lab.has_meta("review_gardens") else null
	var sample=gardens.create_home(lot) if gardens and lot in gardens.SITES else source.create(lot)
	plan.add_child(sample)
	sample.position=Campus.CENTER if large else plan.REVIEW_CENTER
	sample.rotation.y=PI
	sample.build_lot(lot)
	if large:Campus.landscape(plan,sample)
	else:preload("../world/plot_shade.gd").new().review_floor(sample)
	sample.condition(aged)
	sample.param("finish_mode",plan.market.finish_mode)
	sample.param("reveal_mode",plan.market.cover.mode)
	plan.homes.append(sample)
	var shadows=practicals.shadows
	var enabled=practicals.enabled
	practicals.free()
	practicals=Pool.new()
	plan.add_child(practicals)
	practicals.register([plan.market,plan.station]+plan.homes)
	practicals.shadows=shadows
	practicals.enabled=enabled
	select_house(plan.homes.size()-1)
	lighting()

func show_layout(index:int,review_pad:=false,campus:=false)->void:
	if street_finish:
		street_finish.reset()
		street_finish.look.reset_plot()
	if index!=3 and lab.lighting.east_west:
		lab.lighting.east_west=false
		lab.lighting.set_minutes(lab.lighting.minutes)
	vista=""
	if plan:
		if plan.market:plan.market.ambient.detach()
		plan.free()
	plan=Plans.new()
	plan.review_pad=review_pad
	plan.campus_pad=campus
	residential=-1
	inspect_lower=false
	layout=index
	review.clear_pin()
	at_finch=false
	point=-1
	add_child(plan)
	if campus:Campus.deck(plan)
	plan.build(index)
	if plan.market:
		practicals=Pool.new()
		plan.add_child(practicals)
		practicals.register([plan.market,plan.station]+plan.homes)
		plan.clay.set_shader_parameter("preserve_shadows",true)
		if actor:plan.market.ambient.attach(actor)

	for part in plan.roofs:part.visible=covered
	DisplayServer.window_set_title("Architecture Lab   /   The Creek   •   "+Plans.TITLES[index])
	set_lens(lens)

func lighting()->void:
	var walk:=use_valley_sky() and lens==3 and is_instance_valid(player)
	if walk and not street_finish and "creek_air" not in OS.get_cmdline_user_args() and StreetFinish.supported(view):
		street_finish=StreetFinish.new()
		add_child(street_finish)
		street_finish.bind(self)
		if street_finish.look.phase:trail_light.enabled="--no-lamp" not in OS.get_cmdline_user_args()
	if street_finish:street_finish.prepare(walk)
	var env:Environment=lab.lighting.env.duplicate()
	view.environment=env
	var day:=smoothstep(330.,460.,lab.lighting.minutes)*(1.-smoothstep(1000.,1230.,lab.lighting.minutes))
	if plan.market:
		practicals.last=Vector3.INF
		for shop in [plan.market,plan.station]:
			shop.mat.set_shader_parameter("night",1.-day)
			shop.mat.set_shader_parameter("circuit",circuit)
			for bulb in shop.lamps:
				var exterior:bool=absf(bulb.position.z)>10. or bulb.position.y>5.
				bulb.visible=not shop.aged and circuit in [0,3 if exterior else 1]
		for house in plan.homes:house.param("circuit",circuit)
		practicals.focus(target,lens>=2 and not plan.market.aged,circuit,1.-day)
		for house in plan.homes:house.param("night",1.-day)
		if plan.homes.size()>10:plan.homes[10].sun_patch(target,view.position,lens,lab.lighting.sun.global_basis.z)
		if plan.homes.size()>8:plan.homes[8].sunlight(lab.lighting.sun.global_basis.z)
		plan.clay.set_shader_parameter("lamp_power",0. if plan.market.aged or circuit not in [0,3] else 1.-day)
	env.background_color=Color("19243e").lerp(Color("b5d4e6"),day)
	env.fog_light_color=Color("223050").lerp(Color("b3c3ce"),day)
	env.fog_enabled=lens!=0
	var valley_sky:=use_valley_sky()
	trail_light.sync(lab.lighting,walk_lighting())
	if not valley_sky and plan.country and (lens==2 or eyes):
		var sky_color=ProceduralSkyMaterial.new()
		sky_color.sky_top_color=Color("0a1026").lerp(Color("5589b7"),day)
		var dusk=smoothstep(1000.,1100.,lab.lighting.minutes)*(1.-smoothstep(1110.,1220.,lab.lighting.minutes))
		sky_color.sky_horizon_color=Color("20304a").lerp(Color("d8e6e5"),day).lerp(Color("ffb173"),dusk)
		sky_color.sky_curve=.336
		sky_color.sun_angle_max=4.
		sky_color.ground_horizon_color=sky_color.sky_horizon_color
		env.sky=Sky.new()
		env.sky.radiance_size=Sky.RADIANCE_SIZE_32
		env.sky.sky_material=sky_color
		env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("7488ab").lerp(Color("bac6d2"),day)
	env.ambient_light_energy=lerpf(.19,.54,day)
	env.tonemap_exposure*=1.07
	env.adjustment_contrast=1.09
	env.adjustment_saturation=.88
	env.fog_depth_begin=[0.,193.,46.,25.][lens]
	env.fog_depth_end=[600.,385.,270.,200.][lens]
	env.fog_depth_curve=1.7
	env.fog_density=.65
	if plan.country and lens==1:
		env.fog_depth_begin=252.
		env.fog_depth_end=526.
	if valley_sky:
		ValleySky.landscape(lab.lighting,env,true,ARM.length() if lens==3 and not eyes else 0.)
		# Overhead plan and estate overview need long sightlines for review.
		if lens==0:env.fog_enabled=false
		elif lens==1:
			env.fog_depth_begin=193.
			env.fog_depth_end=maxf(526.,env.fog_depth_end)
	else:restore_sun()
	lab.lighting.sun.directional_shadow_max_distance=[390.,300.,114.,46.][lens]
	if walk and street_finish:street_finish.apply()

func start_flight():
	if not flight_return.is_empty():return
	lab.wake_camera()
	flight_return={"lens":lens,"eyes":eyes,"target":target,"pitch":pitch,"orbit":orbit,"zoom":zoom,"shot":review.shot}
	# Fly by translating the active view. Preserve its projection, scale,
	# camera arm and lighting, even when starting overhead or following Jade.
	if view.projection==Camera3D.PROJECTION_ORTHOGONAL:
		flight_return.arm=view.position.distance_to(target)
	if player:player.set_physics_process(false)
	review.shot=-1

func stop_flight(keep_view:=false):
	if flight_return.is_empty():return
	lab.wake_camera()
	lens=flight_return.lens
	eyes=flight_return.eyes
	if not keep_view or lens==3:
		target=flight_return.target
		pitch=flight_return.pitch
		orbit=flight_return.orbit
		zoom=flight_return.zoom
		review.shot=flight_return.shot
	flight_return={}
	if player:player.set_physics_process(lens==3)
	if actor:actor.visible=not eyes
	if not keep_view or lens==3:frame_view()

func set_lens(index:int,extra:=false)->void:
	flight_return={}
	wide_area=false
	review.shot=-1
	review.pair=false
	lens=index
	eyes=false
	point=-1
	if is_instance_valid(actor):actor.show()
	plan.clay.set_shader_parameter("following",lens==3)
	zoom=1.
	orbit=0.
	pitch=0.
	var pos:Vector2=Plans.EXTRA[layout] if extra else Plans.FOOT[layout]
	cam_y=0.
	if home():pos=Vector2(home().position.x-home().entrance,32.71)
	if residential>=5:pos=Vector2(home().position.x-home().entrance,29.45)
	if residential>=9:
		cam_y=home().position.y
		var door=home().to_global(Vector3(home().entrance if home() is CountyHome else 0.,0,home().depth+4.))
		pos=Vector2(door.x,door.z)
	if residential==8:pos=Vector2(14.,29.64)
	if residential==4:pos=Vector2(-81.37,9.)
	if residential==3:pos=Vector2(69.95,-31.1)
	if at_finch:pos=Vector2(48.31,15.7)
	if player:
		player._reset_map_actor_at(Vector3(pos.x,cam_y+.01,pos.y),.15)
		player.set_physics_process(lens==3)
	if lens==0:
		target=Vector3.ZERO
		pitch=PI*.5
	elif lens==1:
		var center:Vector2=Plans.CENTER[layout]
		target=Vector3(center.x,2.,center.y)
		orbit=Plans.ORBIT[layout]
		pitch=[.35,.36,.49,.42][layout]
	elif lens==2:
		var eye:Vector2=Plans.EYE[layout]
		var back:Vector2=eye-Plans.LOOK[layout]
		target=Vector3(eye.x,1.65,eye.y)
		orbit=atan2(back.x,back.y)
		pitch=-.087
	else:
		orbit=atan2(ARM.x,ARM.z)
		pitch=asin(ARM.y/ARM.length())
		target=Vector3(pos.x,cam_y,pos.y)
	if at_finch:
		if lens==1:
			target=plan.station.position+Vector3(0.,2.26,10.)
			orbit=deg_to_rad(31.)
			pitch=.448
			zoom=.871
		elif lens==2:
			target=Vector3(48.31,1.675,19.5)
			orbit=.16
			pitch=-.061
		elif lens==3:
			orbit=0.
			pitch=.717
	if home():
		orbit=PI
		if lens==0:
			target=home().position
			zoom=.093
		if lens==1:
			orbit=PI+.45
			target=home().position+Vector3(0.,1.653,-1.)
			zoom=.613
			pitch=.483
		if lens==2:
			target=home().to_global(Vector3(4.,1.672,15.85))
			orbit=PI+.378
			pitch=-.105
		if lens==3:
			zoom=.721
			pitch=.814
		if residential>=5:
			target=home().to_global(Vector3(0,1.88,5.1))
			if lens==0:target=home().position
			if lens==1:
				orbit=PI+.195
				pitch=.328
				zoom=.39
			if lens==2:
				target=home().to_global(Vector3(-1.8,1.68,17.45))
				orbit=PI-.154
				pitch=-.104
		if residential>=9:
			orbit=home().rotation.y
			if lens==0:
				target=home().position
				zoom=.18
			if lens==1:
				orbit+=-.54 if home() is CountyHome else .47
				pitch=.567
				target=home().position+Vector3.UP*3.52
				zoom=1.09 if residential==10 else .822
				if home() is CountyHome and home().address=="Farm-S":
					pitch=.412
				if home() is CountyHome and home().address=="Six-W":
					pitch=.416
			if lens==2:
				target=home().to_global(Vector3(3.,1.59,home().depth+16.))
				orbit+=.167
				pitch=-.18
				if plan.campus_pad and home() is CountyHome and home().address in ["SV-T","SV-B"]:
					target=home().to_global(Vector3(3.5,1.59,home().depth+29.))
					pitch=-.369
					orbit=home().rotation.y+.094
			if lens==3:target=Vector3(pos.x,cam_y,pos.y)
		if residential==8:
			target=home().to_global(Vector3(.3,4.71,1.92))
			if lens==0:
				target=home().position
				zoom=.177
			if lens==1:
				orbit=PI+.578
				pitch=.36
				zoom=.944
			if lens==2:
				target=home().to_global(Vector3(7.8,1.32,25.))
				orbit=PI+.382
				pitch=-.292
		if residential==4:
			orbit=.186 if lens!=0 else 0.
			target=home().to_global(Vector3(0,1.87,3.75))
			if lens==0:zoom=.157
			if lens==1:
				zoom=.776
				pitch=.608
			if lens==2:
				target=home().to_global(Vector3(12.,1.72,23.))
				orbit=.555
				pitch=-.057
		if residential==3:
			if lens==0:zoom=.14
			if lens==1:
				orbit=PI+.33
				target=home().to_global(Vector3(0,1.6,5.3))
				zoom=.918
				pitch=.518
			if lens==2:
				target=home().to_global(Vector3(16.,1.75,11.))
				orbit=PI+.935
				pitch=-.103
	if home() is CountyHome and lens in [0,1]:fit_county_lot()
	if plan.country and vista!="":plan.country.frame(self,vista)
	lighting()
	frame_view()

# Orthographic presets only. Project the authored pieces instead of a
# rectangular volume that includes empty space over a sloped roof. No
# per-frame bounds pass and no readjustment of the user's orbit / zoom.
func fit_county_lot()->void:
	var b=home()
	if not b is CountyHome or not lens in [0,1]:return
	var camera_axes:=Basis(Vector3.UP,orbit)*Basis(Vector3.RIGHT,-pitch)
	var basis_local:=Transform3D(camera_axes.inverse()*b.basis,Vector3.ZERO)
	var unit:=AABB(-Vector3.ONE*.5,Vector3.ONE)
	var bounds:=AABB()
	for key in b.shared_batches:
		if String(key).get_slice("/",0) not in CountyHome.SHELL_GROUPS:continue
		var mm:MultiMesh=b.shared_batches[key]
		for i in mm.instance_count:
			var projected: AABB=(basis_local*mm.get_instance_transform(i))*unit
			bounds=projected if not bounds.has_surface() else bounds.merge(projected)
	if not bounds.has_surface():return
	var aspect:=get_viewport().get_visible_rect().size.aspect()
	# Reserve the header and review bar even if they are currently folded.
	var vertical=maxf(bounds.size.y/.716,bounds.size.x/(.858*aspect))
	target=b.position+camera_axes*bounds.get_center()
	var fixed_span:float=212. if lens==0 else Plans.SIZE[layout]
	zoom=maxf(.09,vertical/(fixed_span*maxf(1.,1./aspect)))

func frame_view()->void:
	var basis_view:=Basis(Vector3.UP,orbit)*Basis(Vector3.RIGHT,-pitch)
	if eyes:
		view.set_perspective(68.*zoom,.049,490.)
		view.transform=Transform3D(basis_view,target+Vector3.UP*1.58)
	elif lens==2:
		view.set_perspective(57.*zoom,.06,500.)
		view.transform=Transform3D(basis_view,target)
	else:
		var span:float=[212.,Plans.SIZE[layout],0.,14.5][lens]
		var distance:float=[240.,175.,0.,ARM.length()][lens]
		if flight_return.has("arm"):distance=flight_return.arm
		elif plan.country and lens==1 and zoom>8.:distance=221.
		elif lens==1 and home() is CountyHome and plan.campus_pad:
			# Include the vertical extent of tall gable ends in oblique
			# views, and keep the near plane in front of every roof.
			var half_y=19. if home().address=="SV-B" else 14. if home().address=="SV-T" else 6.
			var axis:Vector3=home().basis.inverse()*basis_view.z
			distance=axis.dot(home().basis.inverse()*(home().position-target))
			distance+=axis.abs().dot(Vector3(home().width+1.1,half_y,home().depth+1.1))+axis.y*half_y+4.
		elif lens==1 and home() is CountyHome and target.distance_to(home().position)<21.:
			# Keep terrain and tree crowns behind the orthographic eye on
			# low elevations. The scale stays unchanged as the eye moves.
			var yaw:float=orbit-home().rotation.y
			var reach:float=(home().width+3.8)*absf(sin(yaw))+(home().depth+3.8)*absf(cos(yaw))
			distance=clampf(reach+4.,16.,21.)
			if home().address=="Six-W":distance=22.
		var aspect:=get_viewport().get_visible_rect().size.aspect()
		# At low pitch an orthographic eye just outside the facade
		# clips the ground in the lower third. Keep the existing eye
		# and lighting but include the apron in the visible interval.
		var near_clip=-8. if lens==3 else .08
		if lens==1 and plan.campus_pad and pitch<.44:
			near_clip=-minf(78.,span*zoom*maxf(1.,1./aspect)*1.72)
		view.set_orthogonal(span*zoom*maxf(1.,1./aspect),near_clip,72. if lens==3 else 600.)
		view.transform=Transform3D(basis_view,target+basis_view.z*distance)
	update_cover()

func moving()->bool:
	return not flight_return.is_empty() or (player and player.current_speed>.01) or not Input.get_vector("move_left","move_right","move_forward","move_backward").is_zero_approx()

func _process(dt:float)->void:
	if not plan:return
	if settling:update_cover()
	if lab.workbench and lab.workbench.pause_motion:return
	if not flight_return.is_empty():
		if not lab.foreground:return
		var delta:Vector3=lab_flight.step(dt,orbit)
		if delta.is_zero_approx():return
		target+=delta
		target.x=clampf(target.x,-240.,470.)
		target.z=clampf(target.z,-220.,220.)
		var floor_y:=0.
		if plan.country and target.x>100.:
			var local=plan.country.to_local(target)
			floor_y=plan.country.v.elevation(local.x,local.z)
		# Clamp the eye, not the point being inspected on the ground.
		var lift:float=flight_return.get("arm",0.)*sin(pitch) if not eyes else 1.58
		target.y=clampf(target.y,floor_y+.24-lift,240.)
		frame_view()
		return
	if lens==3:
		if player:
			target=player.showcase_display_position()
			cam_y=lerpf(cam_y,maxf(0.,target.y),1.-exp(-dt*17.))
			target.y=cam_y if not eyes else target.y
			frame_view()
			if street_finish:street_finish.look.update_fog(dt)
		return
	var input:=Input.get_vector("move_left","move_right","move_forward","move_backward")
	if input.is_zero_approx():return
	var move:=Vector3(input.x,0,input.y).rotated(Vector3.UP,orbit)
	var speed:=6. if lens==2 else view.size*.49
	if lab.workbench and home():speed=lab_flight.travel_speed()
	target+=move*dt*speed
	target.x=clampf(target.x,-210. if plan.campus_pad else -113. if plan.review_pad else -98.,418. if plan.country else 218. if plan.east_exit else 98.)
	target.z=clampf(target.z,-138. if plan.country else -98.,127. if plan.country else 98.)
	if lens==2 and plan.country and target.x>100.:
		var a=plan.country.to_local(target)
		target.y=plan.country.v.elevation(a.x,a.z)+1.58
	frame_view()

func option(key:String,index:=-1)->void:
	if not plan.market:return
	for h in plan.homes:
		if key=="leaves" and h.plants.variant!=index:h.plants.grow((plan.market.plants.variant+1)%3 if index<0 else index)
		if key=="edges":h.param("finish_mode",(plan.market.finish_mode+1)%4 if index<0 else index)
		if key=="reveal":h.param("reveal_mode",(plan.market.cover.mode+1)%3 if index<0 else index)
	for m in [plan.market,plan.station]:
		match key:
			"edges":
				m.finish_mode=(m.finish_mode+1)%4 if index<0 else index
				m.mat.set_shader_parameter("finish_mode",m.finish_mode)
			"leaves":
				if index!=m.plants.variant:m.plants.grow((m.plants.variant+1)%3 if index<0 else index)
			"reveal":
				m.cover.mode=(m.cover.mode+1)%3 if index<0 else index
				m.mat.set_shader_parameter("reveal_mode",m.cover.mode)

func toggle_lamp():
	if not walk_lighting():return
	trail_light.enabled=not trail_light.enabled
	trail_light.sync(lab.lighting,true)
	if street_finish and street_finish.look.active:street_finish.look.light_guide()
	update_cover()

func command(action:String)->void:
	if action.begins_with("r10") and plan.country:
		var prefs=plan.country.settings()
		prefs[int(action[3])]=int(action[4])
		plan.country.change(prefs)
		if street_finish and street_finish.look.active:street_finish.look.restore_materials()
		if lens==3 and player and target.x>100.:
			var a=plan.country.to_local(target)
			if not plan.country.v.old(a.x,a.z):
				player.position.y=plan.country.v.elevation(a.x,a.z)+.04
		frame_view()
		return
	match action:
		"lamps":
			circuit=(circuit+1)%CIRCUITS.size()
			lighting()
			update_cover()
		"block":neighbourhood()
		"pair":
			vista=""
			if not plan.station:return
			residential=-1
			at_finch=false
			set_lens(1)
			review.pair=true
			target=plan.station.to_global(Vector3(-28.,2.,5.))
			orbit=deg_to_rad(38.)
			pitch=deg_to_rad(27.)
			zoom=2.
			frame_view()
		"fuel":
			vista=""
			if plan.station:
				residential=-1
				at_finch=not at_finch
				set_lens(1 if lens==0 else lens)
		"edges","leaves","reveal":option(action)
		"fresh","aged":
			if plan.market:
				for m in [plan.market,plan.station]+plan.homes:m.condition(action=="aged")
				if plan.country:plan.country.state(plan.market.aged)
				lighting()
				update_cover()
		"age":
			if plan.market:
				for m in [plan.market,plan.station]+plan.homes:m.condition(not m.aged)
				if plan.country:plan.country.state(plan.market.aged)
				lighting()
				update_cover()
		"greenery","wear","story":
			if plan.market:
				var group:Node3D=plan.market.layers[action]
				group.visible=not group.visible
				if plan.country:
					if action=="greenery":plan.country.encroach(group.visible)
					if action=="wear":plan.country.damage(group.visible)
				plan.station.layers[action].visible=group.visible
				for h in plan.homes:
					if action=="wear" and h.has_method("damage"):h.damage(group.visible)
					if action=="story" and h.has_method("set_refuge"):h.set_refuge(group.visible)
					else:h.layers[action].visible=group.visible
		"pov":pov()
		"roof":
			covered=not covered
			for part in plan.roofs:part.visible=covered
			update_cover()
		"torch":toggle_lamp()
		"sky_mode":
			if street_finish:
				street_finish.select((street_finish.choice+1)%3)
				lighting()
				update_cover()
		"sunpath":
			if use_valley_sky():
				lab.lighting.east_west=not lab.lighting.east_west
				lab.lighting.set_minutes(lab.lighting.minutes)
				lighting()
		"light":
			lab.lighting.next_phase()
			lighting()
		"hide":lab.get_node("Interface").visible=not lab.get_node("Interface").visible
		"reset":set_lens(lens)
		"stop":next_stop()
		_:
			if action.begins_with("house"):select_house(action.trim_prefix("house").to_int())
			elif action.begins_with("level"):focus_level(action.right(1).to_int())
			elif action.begins_with("lens"):set_lens(action.right(1).to_int())
			elif action.begins_with("layout"):
				if layout!=action.right(1).to_int():show_layout(action.right(1).to_int())
			else:review.action(self,action)

func handle(event:InputEvent)->void:
	if not flight_return.is_empty():
		if event is InputEventKey and event.pressed and event.keycode in [KEY_F,KEY_J]:stop_flight()
		if lab_flight.scroll(event):
			lab.workbench.toast("Bay tự do  ·  %.1f m/s"%lab_flight.speed)
			return
		if event is InputEventMouseMotion:
			if not event.button_mask&MOUSE_BUTTON_MASK_RIGHT:return
			var angles=lab_flight.look(event,orbit,pitch)
			orbit=angles.x
			pitch=maxf(.015,angles.y) if flight_return.has("arm") else angles.y
			frame_view()
			return
		if event is InputEventKey and event.keycode in [KEY_Q,KEY_E]:return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_BRACKETLEFT:lab.command("prev")
			KEY_BRACKETRIGHT:lab.command("next")
			KEY_X:lab.command("swap")
			KEY_Y:toggle_lamp()
			KEY_Q:lab.command("pair")
			KEY_U:lab.command("block")
			KEY_5,KEY_6,KEY_7:lab.command("house"+str(event.keycode-KEY_5))
			KEY_K:lab.command("fuel")
			KEY_E:lab.command("edges")
			KEY_P:lab.command("leaves")
			KEY_O:lab.command("reveal")
			KEY_F:lab.command("pov")
			KEY_N:lab.command("age")
			KEY_I:lab.command("lamps")
			KEY_1,KEY_2,KEY_3,KEY_4:lab.command("layout"+str(event.keycode-KEY_1))
			KEY_ESCAPE,KEY_M:lab.command("back")
			KEY_V:lab.command("lens"+str((lens+1)%4))
			KEY_H:lab.command("hide")
			KEY_J:lab.command("stop")
			KEY_B:lab.command("roof")
			KEY_L:lab.command("light")
			KEY_R:lab.command("reset")
	elif event is InputEventMouseMotion:
		if event.button_mask&MOUSE_BUTTON_MASK_RIGHT:
			orbit-=event.relative.x*.005
			pitch=clampf(pitch+event.relative.y*.004,-1. if eyes or lens==2 else .16,1.4 if eyes or lens==2 else PI*.5)
			frame_view()
		elif lab.get_node("Interface").visible:lab.panel.hover(event.position)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom=clampf(zoom*(.88 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1./.88),.5 if lens>=2 else .09,1.55 if lens>=2 else (8. if wide_area else 4. if plan.campus_pad else 2.))
			frame_view()
		elif event.button_index==MOUSE_BUTTON_LEFT and lab.get_node("Interface").visible:
			lab.panel.press(event.position)
