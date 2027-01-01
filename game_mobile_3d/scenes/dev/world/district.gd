extends "res://scenes/dev/architecture/street_plans.gd"
var terrain
var tractor
var community
var clinic
var clinic_range
var clinic_lights={}
var clinic_footprint=Rect2(-22.,-36.,44.,36.)
func wire_clinic():
	var floor_grid=clinic.find_child("Clinic floor - functional finish grid",true,false)
	if floor_grid:
		var bounds=clinic.global_transform.affine_inverse()*floor_grid.global_transform*floor_grid.get_aabb()
		clinic_footprint=Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z)
	# One local copy of each powered material, reused on far and near geometry.
	var copies={}
	for n in clinic.find_children("*","MeshInstance3D",true,false):
		for i in n.mesh.get_surface_count():
			var original=n.get_active_material(i)
			if not original is StandardMaterial3D or not original.emission_enabled:continue
			if not copies.has(original):
				var local=original.duplicate()
				copies[original]=local
				clinic_lights[local]=local.emission_energy_multiplier
			n.set_surface_override_material(i,copies[original])

func clinic_power(on:bool):
	if not clinic:return
	var room_lights=clinic.get_node_or_null("RoomLighting")
	if room_lights:room_lights.visible=on
	for m in clinic_lights:m.emission_energy_multiplier=clinic_lights[m] if on else 0.
	if clinic_range:clinic_range.sync_power()

var yards=[]
var outbreak=Node3D.new()
var pool=[]
var ridge_kit
var street_pages
var lightning_oak
var honor_stand
var streetlamps=[]
var porch_strip:Image
var park_seats=[]
var path_lamps=[]
var camp_lamps:Array[OmniLight3D]=[]
var lamps
var trial=false
var field_screen
# Record the authored CP10 street segments and building footprints for the 2D map.
var map_roads=[]
var map_roofs=[]
var map_tracks=[]
var lane_print
var held_patches=[]

func finish_lanes():
	var start=Time.get_ticks_usec()
	var layout=lane_print.bake()
	if layout.is_empty():
		# A site beyond the small local texture budget keeps its original geometry.
		var saved=frame
		for row in held_patches:
			frame=row[0]
			super.patch(row[1],row[2],row[3],row[4],row[5],row[6])
		frame=saved
	else:
		for mat in [terrain.mat,terrain.park]:
			mat.set_shader_parameter("lane_chart",layout.texture)
			mat.set_shader_parameter("lane_uv",layout.uv)
		if "flat_lanes" not in OS.get_cmdline_user_args():
			terrain.lane_surface=preload("res://scripts/ground_lane_surface.gd").new()
			# tiles.py reserves the lower plane for lawns beneath paving.
			var corner=Vector2i(layout.uv.x,layout.uv.y)
			terrain.lane_surface.setup(terrain,layout.page,corner,lane_print.RATE,13,-.113,-.004)
		print("Ground lanes ",layout.texture.get_size()," boxes ",held_patches.size()," us ",Time.get_ticks_usec()-start)
	lane_print=null
	held_patches.clear()

func road(x,z,u,v,width:=8.5,kind:="main",lines:=true)->void:
	map_roads.append([Vector2(x,z),Vector2(u,v),width])
	super.road(x,z,u,v,width,kind,lines)

func tree(x:float,z:float,h:float,y:=0.,street:=true)->void:
	# The standalone CP09 field had no southbound Farm Lane.
	if not trial and z>=28 and z<61 and absf(x-119)<5.6:
		x+=6. if x>=119 else -6.
	# Split the old row of three trunks at 26 m along the church fence.
	if not trial and x==26 and z==53 and terrain.mode=="World" and "old_green" not in OS.get_cmdline_user_args():
		x=30.56
		z=56.6
	if not trial and x==-21 and z==70:
		# Park Street library occupies the former south lawn.
		x=-42.
		z=68.
	# The path is 1.84 m across. Keep roots off the paving and use
	# the lawn surface, which sits below the street collision plane.
	if not trial and street and street_canopy.is_valid() and frame==Transform3D.IDENTITY and terrain.mode=="World" and "old_green" not in OS.get_cmdline_user_args():
		if z>55 and z<80 and absf(x)<100 and y==0:
			if x==-37 and z==72:x=-38.32
			if terrain.kind(x,z)==13:y=terrain.ground(x,z)
	if not trial and x==211 and z==-11:
		# Keep the crown clear of the grain silo and its service ladder.
		x=215.
	if field_screen and not street:
		# Consume exactly the five draws of CP09's decorative tree. Leave
		# every subsequent crop, utility pole and approved building alone.
		var spread=rng.randf_range(.85,1.15)
		rng.randi()
		for j in 3:rng.randf_range(.48,.81)
		field_screen.place(self,x,z,h,spread)
		return
	super.tree(x,z,h,y,street)

var utility=preload("pole_line.gd").new()

func poles(points:Array)->void:
	if not trial and points.has(Vector2(116,29.25)):
		points=points.duplicate()
		points[points.find(Vector2(116,29.25))]=Vector2(112.,29.25)
	# Both adjoining runs must meet the same post beside Bell's awning.
	if not trial and points.has(Vector2(-87,29.25)):
		points=points.duplicate()
		points[points.find(Vector2(-87,29.25))]=Vector2(-89.38,29.25)
	if trial:super.poles(points)
	else:utility.place(self,points)

func mass(x,z,w,d,h,angle,kind:String,paint,accent,style:=0)->void:
	if not trial and (kind in ["diner","garage"] or (kind=="shop" and x==-18 and z==39)):return
	map_roofs.append([Vector2(x,z),Vector2(w,d),-deg_to_rad(angle)])
	super.mass(x,z,w,d,h,angle,kind,paint,accent,style)

# The CP10 sample keeps its diagonal. World has a two-block loop north of Mill.
func north_streets()->void:
	road(-46,-92,-46,24,7.,"side")
	road(-46,-49,86.1,-49,6.4,"side")
	road(86.1,-49,86.1,-46,6.8,"lane")
	road(14,-49,14,24,6.8,"side")
	road(60,-49,60,24,6.,"side")
	for x in [-46,14,60]:
		for z in [-49,24]:
			# Mill's 8.5 m surface already spans the entire 7.6 m apron.
			# Its redundant 3 mm lip showed as a broken line under the lamp.
			# Retain the caps at the equal-height side road joins to the north.
			if z<0 or trial:patch(x,z,7.2,7.6,ROAD,-.019)
			var side=1 if z<0 else -1
			# World stop bars follow posted approaches in roadside.gd.
			if trial:box(x+side*1.48,-.006,z+side*5.8,2.67,.011,.3,"eee4c8")
		for z in range(-41,16,7):
			if oak_walk and x==60 and z==-27:
				box(x,-.018,z-.31,.102,.012,2.24,"dfb14d")
			else:box(x,-.018,z,.102,.012,2.86,"dfb14d")

func market_site()->void:
	place(-16,-14,0)

func market_delivery()->void:
	# Separate receiving traffic from the pair of public driveways.
	road(-46,-29,-34,-29,6.,"lane")
	road(-27,-49,-27,-31,6.4,"lane")
	road(-46,2,-36,2,5.6,"lane")
	road(4,2,14,2,5.6,"lane")
	road(-37.3,2,-37.3,20,4.45,"lane")
	road(3.5,10,3.5,20,5.6,"lane")
	if not mill_block:
		patch(-16,15.2,25,1.92,"ccbfa9",-.046)
		patch(-22,17.8,2.45,4.04,"ccbfa9",-.044)
		patch(-22,12.61,2.64,3.29,"817d76",-.04)
		for i in 5:
			box(-22,-.007,11.87+i*.5,2.32,.012,.235,"e9e2cc")
		for x in [-28,-12,-5]:
			patch(x,12.94,3.27,1.17,"80694b",-.052)
			for j in 5:box(x-1.2+j*.6,.28,12.94,.595,.59+.14*cos(j),.96,"608345")
	for x in [-42.,8.]:
		for z in [-22.,-10.,9.]:tree(x,z,6.6)
	for x in [-38,4]:tree(x,-39,8.)
	frame=Transform3D.IDENTITY

func house(x,z,angle,k:int)->void:
	if trial:super.house(x,z,angle,k)
	# On the full map County builds and reserves these lots via BLOCKS.

func ridge_house(i:int)->void:
	house(27+20*i,-67 if i==1 else -64,0,i+2)

func south_grove()->void:
	tree(31,13,8)
	tree(26,15,7)
	tree(22,4,10)
	tree(-11.,-39.,6.)
	tree(-4.,-39.,7.)

func market_grove()->void:
	for z in [-37,-23,-9,5]:
		if z==-9 and not trial:
			# Keep the original two maples framing the public lawn.
			tree(20.7,-1.54,8.)
			tree(30.7,-.46,6.)
			continue
		tree(21.,z,8.)
		if z>=-9 or trial:tree(30.,z+2.,6.)

func mill_pole_x()->float:
	return -29.6

func market_line()->void:
	poles([Vector2(-40,-44),Vector2(-17,-44),Vector2(8,-44),Vector2(21,-44),Vector2(43,-44),Vector2(55,-44)])
	var spur=[Vector2(8,-44),Vector2(8,-28),Vector2(8,-15),Vector2(8,16)]
	if not trial:spur.append(Vector2(4,29.25))
	poles(spur)

func brook_reserve()->void:
	if trial:
		super.brook_reserve()
		return
	# Keep the open easement behind Church Hill without the prototype water walls.
	reserve(0,62,200,14,0.)

var mill_block:=false
var rural_contacts

func shade(x,z,w,d,fade:float,strength:float)->void:
	super.shade(x,z,w,d,fade,strength)
	# The canopy and larger foundations already have their own light maps.
	if rural_contacts and fade<=1.1 and maxf(w,d)<=8.:
		rural_contacts.stamp(frame,x,z,w,d,fade,strength)


func station_lane()->bool:
	return mill_block and "original_apron" not in OS.get_cmdline_user_args()

func create_firehouse():
	if station_lane():return preload("engine_house.gd").new()
	return super.create_firehouse()

func parking(x,z,n:int,angle:=0.)->void:
	if mill_block and x==-63 and z==42:return
	super.parking(x,z,n,angle)

func build(_index:int)->void:
	street_daylight=not trial and terrain.cover_profile!=null and "plain_street" not in OS.get_cmdline_user_args()
	var options=OS.get_cmdline_user_args()
	mill_block=not trial and terrain.mode=="World" and not ("old_mill_block" in options or "--cp06" in options or "--cp07" in options)
	if street_daylight and mill_block and "flat_pads" not in options and terrain.mat.shader.code.contains("#define REFINED_SOIL"):
		rural_contacts=preload("outlying_contacts.gd").new()
	if not trial and not "--legacy-trees" in OS.get_cmdline_user_args():
		street_canopy=terrain.flora.street_tree
	east_exit=true
	rural_exit=true
	rng.seed=429
	add_child(solid)
	# Relocate the original trunk together with its shade, collider and
	# reserved crown. Leave the Architecture Lab survey unchanged.
	oak_walk=mill_block and "old_east" not in options and "bare_link" not in options
	fork(true)
	street_lights=true
	var active=not trial and terrain.mode=="World" and street_canopy.is_valid() and "block_row" not in OS.get_cmdline_user_args()
	if active:field_screen=preload("windrows.gd").new()
	if not trial and terrain.mat.shader.code.contains("#define PRINTED_LANES"):
		lane_print=preload("res://scripts/ground_lane_print.gd").new()
	preload("../architecture/creek/holloway_site.gd").new().build(self,not trial)
	if lane_print:finish_lanes()
	if active:
		field_screen.finish(terrain)
		field_screen=null
	var mercer=preload("../architecture/creek/mercer.gd").new()
	add_child(mercer)
	mercer.position=Vector3(364,6,-98)
	mercer.build(homes.size())
	homes.append(mercer)
	buildings+=1
	tractor=preload("../architecture/creek/farm_kit.gd").new()
	add_child(tractor)
	tractor.position=Vector3(181.6,0,-8)
	tractor.joint_span=24
	tractor.joint_origin=Vector3(12,1,12)
	tractor.add_child(tractor.glass_above)
	tractor.begin()
	preload("../architecture/creek/fieldmaster.gd").new().build(tractor)
	tractor.finish()
	tractor.mat.set_shader_parameter("tenant",6)
	tractor.rotation.y=.36
	for i in 36:
		var x=223.+2.6*i
		if i in [11,12,13]:continue
		var y=terrain.ground(x,13.)
		box(x,y+.576,13.,.18,1.34,.18,"684626")
		if i not in [10,35]:
			for h in [.45,.94]:box(x+1.3,y+h,13.,2.61,.16,.098,"91683f")
	if trial:
		add_child(outbreak)
		# Non-playable underlay for the retained CP10 district behind the west edge.
		box(-20,-1.116,0,240,2,300,"667944")
		for i in 26:tree(-116+8*i,114,9.+rng.randf()*8.,0.,false)
	if not trial:
		# Bridge the gap between the old town pad and Laurel.
		road(-101,84,-75,84,6.,"side")
		# Transition from raised street modules to the county survey.
		road(-75,84,-75,106,6.,"side")
		road(-46,-96,-46,-92,7.,"side")
		road(37,104,37,106,7.,"side")
		preload("county.gd").new().build(self)
		if mill_block:
			preload("main_paving.gd").new().build(self)
			preload("main_delivery.gd").build(self)
			preload("mill_sidewalk.gd").build(self)
			preload("mill_cars.gd").build(self)
			preload("mill_beds.gd").build(self)
			preload("alder_exchange.gd").build(self)
			if station_lane():preload("engine_lane.gd").new().build(self)
			if "old_east" not in options:preload("east_mill.gd").build(self)
	if not trial and "open_gardens" not in OS.get_cmdline_user_args():
		terrain.flora.borders.arrange(self)
	finish_county(options)

func finish_county(options):
	if not trial:
		var flags=OS.get_cmdline_user_args()
		var edge=0. if "round_hole" in flags else .724
		for m in [market,station]:m.mat.set_shader_parameter("player_edge",edge)
		for m in homes+pool:m.param("player_edge",edge)
	terrain.flora.finish_street_trees()
	terrain.upload_survey(self)
	var street_start=get_child_count()
	if not trial and terrain.compact_world and terrain.mode=="World":preload("cp16/alley.gd").capture(self,street_start)
	if not trial and terrain.compact_world and terrain.mode=="World":preload("cp16/walkway_study.gd").capture(self,street_start)
	finish()
	# Experimental: fewer distant draws, but no consistent PC frame-time gain.
	if not trial and "street_pages" in OS.get_cmdline_user_args():
		street_pages=preload("street_pages.gd").new()
		street_pages.build(self,street_start)
	if not trial and DisplayServer.get_name()!="headless" and "ridge_kit" in options:
		ridge_kit=preload("ridge_kit.gd").new()
		ridge_kit.build(self)
	clay.set_shader_parameter("rural_finish",true)
	if not trial and not terrain.compact_world and "--old-lamps" not in OS.get_cmdline_user_args():
		lamps=preload("lamps.gd").new()
		add_child(lamps)
		lamps.build(self)
	if street_daylight:
		if terrain.mat.shader.code.contains("#define REFINED_SOIL"):
			# Only the per-world daylight shader is mutable. Lab keeps its shared resource.
			var modes=OS.get_cmdline_user_args()
			var wire="" if "wire_dots" in modes else "#define TAPER_WIRE\n"
			if "wide_span" not in modes:wire+="#define TIGHT_SPAN\n"
			if "broad_street_cut" not in modes:wire+="#define CLOSE_STREET_CUT\n"
			if rural_contacts:wire+="#define RURAL_CONTACTS\n"
			clay.shader.code=wire+"#define WORLD_TILES\n"+clay.shader.code
			if "wire_dots" not in modes:clay.set_shader_parameter("fine_wire","long_wire" not in modes)
			if rural_contacts:
				clay.set_shader_parameter("rural_atlas",ImageTexture.create_from_image(rural_contacts.bake()))
				rural_contacts=null
			clay.set_shader_parameter("soil_tiles",terrain.mat.get_shader_parameter("soil_tiles"))
		clay.set_shader_parameter("paving_clouds",terrain.cover_profile.paving_clouds)
		clay.set_shader_parameter("paving_print",terrain.cover_profile.paving_print)
		clay.set_shader_parameter("asphalt_print",terrain.cover_profile.asphalt_print)
func patch(x,z,w,d,color,level:float)->void:
	if color is String and color=="869449" and w==118:return
	if color is String and color=="ac9268" and d>=1.5:
		var left=frame*Vector3(x-w*.5,0,z)
		var right=frame*Vector3(x+w*.5,0,z)
		map_tracks.append([Vector2(left.x,left.z),Vector2(right.x,right.z),d])
	if lane_print and color is String and color in ["ac9268","a38458","937a54","998657"]:
		held_patches.append([frame,x,z,w,d,color,level])
		# The edge is painted from the unified footprint. Separate verge
		# boxes would stamp grass across adjacent lanes at junctions.
		if color!="998657":
			var center=frame*Vector3(x,0,z)
			var axis=frame.basis.x
			lane_print.add(Vector2(center.x,center.z),Vector2(axis.x,axis.z),Vector2(w,d),color=="937a54")
		return
	# Match survey asphalt at the four boundaries of the authored street kit.
	if not trial and color is String and color==ROAD:color="696867"
	# The legacy kit drew driveway and collector surfaces on the same
	# plane. Tuck the apron under asphalt, still above the concrete gutter.
	if not trial and color is String and color==LOT and is_equal_approx(level,-.03):level=-.037
	super.patch(x,z,w,d,color,level)


var preparing
var wire_open:=-1.
var warm_furniture=not "--immediate-homes" in OS.get_cmdline_user_args()
func update_houses(point:Vector3,eye:Vector3,follow:bool,overview:=false,warm:=false,sight:=Vector3.ZERO):
	if trial:return
	clay.set_shader_parameter("walk_height",point.y if follow else 0.)
	var p=Vector2(point.x,point.z)
	if street_pages:street_pages.update(p)
	if ridge_kit:ridge_kit.update(eye,sight)
	if lightning_oak:lightning_oak.observe(point,eye,follow)
	if honor_stand:honor_stand.observe(point if follow else eye)
	if clinic:
		var inside=clinic.to_local(point)
		var cut=follow and clinic_footprint.grow_individual(2.,4.,2.,3.).has_point(Vector2(inside.x,inside.z))
		clinic.set_cutaway(cut)
		if clinic_range:clinic_range.observe(point if follow else eye,cut,follow)
	var night=market.mat.get_shader_parameter("night")
	var reveal_wire:=0.
	var can_prepare=warm and warm_furniture and not overview
	var candidate
	var limit=39.*39.
	for row in yards:
		var b=row[2]
		# Panning the atlas should never furnish houses or enable their bodies.
		# For flight use height above the local roof, not world elevation.
		var distance=p.distance_squared_to(row[1])
		if row[0] in ["SV-T","SV-B"]:
			# Measure from the nearest aisle rather than the hall centre.
			var q=(p-row[1]).abs()-Vector2(b.width-10.,b.depth-9.)
			distance=q.max(Vector2.ZERO).length_squared()
		if not follow:
			var above=maxf(0.,point.y-b.position.y-10.)
			distance+=above*above
		# Separate activation/deactivation radii avoid LOD churn at lot boundaries.
		var nearby=not overview and distance<(1444. if b.active else 1024.)
		if nearby!=b.active:
			if nearby and not b.fitted:can_prepare=false
			b.stream(nearby)
		elif can_prepare and not nearby and not b.fitted and distance<limit:
			limit=distance
			candidate=b
		if not b.shell_counts.is_empty():b.range_shell(b.position-eye,sight)
		if b.aged!=market.aged:b.condition(market.aged)
		if b.dusk!=night:b.param("night",night)
		if b.active:
			b.observe(point,follow,false,false,point.distance_to(eye),true,eye)
			if follow:reveal_wire=maxf(reveal_wire,b.cover.amount)
	if wire_open!=reveal_wire:
		wire_open=reveal_wire
		clay.set_shader_parameter("wire_open",wire_open)
	# Limit speculative work to one lot and one phase per moving frame.
	if preparing and preparing.fitted:preparing=null
	if not can_prepare:return
	if preparing:
		preparing.finish_furniture()
		preparing=null
	elif candidate:
		candidate.stage_furniture()
		preparing=candidate
