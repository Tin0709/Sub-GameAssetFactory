extends Node3D
var lighting=preload("../architecture/study_light.gd").new()
var street=preload("explore.gd").new()
var valley=preload("valley.gd").new()
var lots=preload("lot_finish.gd").new()
var mill={"paused":false}
var panel=Label.new()
var workbench=null
var args=OS.get_cmdline_user_args()
var mode="World"
var camera
var manual=false
var wading=preload("wading.gd").new()
var sparks=preload("fireflies.gd").new()
var wash=preload("washday.gd").new()
var started=Time.get_ticks_msec()
func on_focus(active:bool):
	if active or args.is_empty():Engine.max_fps=120 if active else 30

# Share the gameplay phase-finish interface without loading another level.
var look
var presentation
var grove=null
var view_mode="gameplay"
var biome_graphics=preload("res://assets/graphics/biomes/forest_reference.tres")
## Extra optical depth for the valley, independent of phase, zoom and ground cover.
@export_range(0.,1.,.01) var mist_lift:=.46
## Cool the added valley haze during the handoff to moonlight.
@export_range(0.,1.,.01) var dusk_sky_balance:=.72
@export_range(0.,1.,.01) var grass_shade:=.68
@export var grass_shade_enabled:=true
## Additional open-sky return on sheltered tips and woodland soil.
@export_range(0.,1.,.01) var understory_sky:=.65
## Project small, tree-relative gaps through overlapping layers of leaves.
@export_range(0.,.25,.01) var canopy_sun_gaps:=.11
## Flight only. Leave room for the fade before distant tree cards take over.
@export_range(100.,210.,1.) var flight_shadow_distance:=168.
## Compensate for larger shadow texels on low or distant gameplay views.
@export_range(0.,1.,.01) var shadow_span_compensation:=1.
## Narrow the high-sun filter on compact views, retaining the wide-view floor.
@export_range(0.,.3,.01) var high_sun_definition:=.18
## Ease long moving shadows across grass before moonrise.
@export_range(0.,.5,.01) var sunset_softness:=.4
## Smooth low morning shadows without widening the noon filter.
@export_range(0.,.5,.01) var sunrise_softness:=.35
const MeadowProfile=preload("res://scripts/meadow_cover_profile.gd")
@export var meadow_profile:MeadowProfile=preload("res://assets/graphics/biomes/creek_meadow.tres")
## Metres of render-only adjustment on stepped terrain. Zero opts out.
@export_range(0.,.65,.01) var step_fit:=.60
var step_support
func step_surface(x:float,z:float)->float:
	var kind=valley.kind(x,z)
	return valley.visible_ground(x,z) if kind<=2 or kind==15 else NAN

var meadow_opening:=0.
var grass_panel
var air_menu:OptionButton
func set_meadow_opening(amount:float):
	meadow_opening=clampf(amount,0.,1.)
	var viewer=valley.flora.viewer
	if not viewer or viewer.shade_receivers.is_empty():return
	var contrast=valley.cover_profile.clearing_contrast if valley.cover_profile else 0.
	for surface in viewer.shade_receivers+[valley.mat,valley.park]:
		if not surface.shader:continue
		surface.set_shader_parameter("meadow_opening",meadow_opening)
		surface.set_shader_parameter("meadow_contrast",contrast)
		surface.set_shader_parameter("block_planting",valley.cover_profile!=null and valley.cover_profile.block_planting)
	if viewer.print_flowers and viewer.tuft_map:
		for ground in [valley.mat,valley.park]:
			if ground.shader:
				ground.set_shader_parameter("flower_contact",valley.cover_profile.flower_contact)
				ground.set_shader_parameter("flower_cast",valley.cover_profile.flower_cast if valley.cover_profile.block_planting else 0.)

func air_choice(index:int):
	if not look or not look.phase:return
	if index==3 and grass_panel:
		air_menu.select(2 if not look.enabled else 1 if look.pockets.stronger else 0)
		grass_panel.open()
		return
	look.enabled=index!=2
	look.pockets.stronger=index==1
	if air_menu:air_menu.select(index)
	set_hour(lighting.minutes)
	tick=1.

var fly_fov=59.
var meter=preload("valley_meter.gd").new()
func _exit_tree():
	if look:look.close()
	meter.close()
	if camera:
		get_viewport().positional_shadow_atlas_size=street.old_atlas
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),false)

func _ready():
	Engine.max_fps=120
	# One-pixel canopy pans alternate coverage at 2x on Windows Vulkan.
	# Keep the phone and D3D12 budgets unchanged. Allow low-power PCs to opt out.
	var stable_edges:=OS.get_name()=="Windows" and RenderingServer.get_current_rendering_driver_name()=="vulkan" and "--creek-msaa2" not in args
	get_viewport().msaa_3d=Viewport.MSAA_4X if stable_edges else Viewport.MSAA_2X
	get_window().focus_entered.connect(on_focus.bind(true))
	get_window().focus_exited.connect(on_focus.bind(false))
	RenderingServer.directional_shadow_atlas_set_size(4096,false)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	lighting.setup($WorldEnvironment,$Daylight)
	lighting.east_west="--east-west" in args
	$Interface.add_child(panel)
	add_child(street)
	street.terrain=valley
	street.add_child(valley)
	for a in args:
		if a.begins_with("terrain="):mode=a.split("=")[1]
	if get_tree().has_meta("survey"):mode=get_tree().get_meta("survey")
	var path="res://scenes/dev/world/"
	var cells=valley.cell_path(mode)
	var rebuild=not FileAccess.file_exists(cells)
	if OS.has_feature("editor") and not rebuild:
		var stamp=FileAccess.get_modified_time(cells)
		for script in ["survey.py","tiles.py","parcels.py","alder_run.py","twin_ledges.py","pine_glade.py","oxbow.py","hemlock.py","west_pond.py"]:
			if FileAccess.get_modified_time(path+script)>stamp:rebuild=true
	if rebuild:
		var builder=ProjectSettings.globalize_path(path+"tiles.py")
		if not OS.has_feature("editor") or OS.execute("py",["-3",builder]+([] if mode=="World" else ["--trial"]))!=0:
			panel.text="CP12 · Build cache first. See scenes/dev/world/README.md"
			push_error(panel.text)
			return
	valley.cover_profile=meadow_profile if mode=="World" else null
	valley.setup(mode)
	street.prepare(self)
	if mode=="World" and street.player and step_fit>0. and "smooth_capsule" not in args:
		step_support=preload("res://scripts/stepped_pose_support.gd").new()
		step_support.setup(street.player,step_surface,step_fit)
	if valley.mat.get_shader_parameter("ground_motifs"):
		for key in ["ground_motifs","painted_ground"]:
			street.plan.clay.set_shader_parameter(key,valley.mat.get_shader_parameter(key))
	if street.plan.street_daylight:lots.collect(street.plan,valley.mat,valley.cover_profile)
	valley.flora.private_preview(street.player)
	if valley.cover_profile:set_meadow_opening(valley.cover_profile.opening)
	camera=street.view
	if mode=="World":
		meter.install(camera,args)
		meter.index_trees(valley)
		if meter.halo and not "legacy_meter" in args and not "--flat-air" in args and not "old_moon" in args and not "no_print" in args:
			look=preload("forest_finish.gd").new()
			presentation=look
			add_child(look)
			look.setup(self)
		valley.flora.canopy_mat.set_shader_parameter("low_boughs","high_lens" not in args)
		wash.setup(street.plan.yards,args)
		sparks.quality=2 if "still_air" in args else 1 if "few_flies" in args else 0
		wading.setup(valley,street.player,args)
	if "tight_walk" in args:
		for mat in [valley.flora.mat,valley.flora.canopy_mat]:mat.set_shader_parameter("tight_walk",true)
		if valley.flora.viewer and valley.flora.viewer.pine_ok:valley.flora.viewer.forest.canopy.set_shader_parameter("tight_walk",true)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
	DisplayServer.window_set_title("The Creek   ·   Sycamore Fork    /    1996    ·    CP13" if mode=="World" else "The Creek   ·   Terrain "+mode)
	var requested=get_tree().get_meta("cp12_lot","")
	get_tree().remove_meta("cp12_lot")
	if mode=="World":
		for lot in valley.survey.lots+preload("homestead.gd").BLOCKS+preload("homestead.gd").CIVIC_SITES:
			var spec=preload("homestead.gd").recipe(lot[0])
			var entry=Vector2(spec[13],10.5).rotated(-deg_to_rad(lot[3]))+Vector2(lot[1],lot[2])
			var title=lot[0]+" · "+spec[0]
			PLACES[title]=[entry.x,entry.y]
			fronts[title]=deg_to_rad(lot[3])
			if lot[0]==requested:initial=title
	ui()
	var spawn=PLACES[initial]
	teleport(spawn[0],spawn[1])
	var dial=get_tree().get_meta("cp12_clock",[])
	get_tree().remove_meta("cp12_clock")
	if dial.size()==3:
		lighting.east_west=dial[1]
		if street.plan.market.aged!=dial[2]:cycle_state()
	set_hour(dial[0] if dial.size()==3 else 930)
	print("READY ",Time.get_ticks_msec()-started)
	for a in args:
		if a.begins_with("review="):
			if "postcard" in args or "audit" in args or "gallery" in args or "perf" in args or "walk" in args:
				await preload("inspection.gd").new().run(self,a.substr(7))
				get_tree().quit()
				return
			manual=true
			$Interface.hide()
			await preload("proof.gd").new().run(self,a.substr(7))
			get_tree().quit()
var PLACES={
	"Holloway Farm":[157,14],"Red Barn · H-72":[176,-6],"Mill Road":[238,24],
	"Sandstone · Đỉnh đồi":[276.5,-80.5],"Sycamore Creek":[217,-120],"Cầu gỗ":[214,-123],
	"Mercer Barn":[364,-88],"Pine Ridge":[334,-69],"Đồng lúa":[256,13],"Ao Holloway":[266,75],
	"Main Street":[-43,28],"Alder Foods":[-22,2],"Red Finch":[48,15],"Creek Clinic":[-150,2],
	"Station 1":[-81,10],"Community Church":[14,30],"Pine Hollow Motel":[70,-31],
	"Nhà Miller":[55,32],"Elm Street":[-180,159],"Laurel":[-254,90],
	"Cầu Mill":[654,24],"Cầu County 6":[-46,-189],"High Meadow":[602,456],
	"Rừng thông":[-211,-420],"Bishop Trail":[-176,-314],"Bishop Overlook":[-243,-464],"West Ridge":[-399,-118],"Đường mòn phía tây":[-379,171],
	"Fork Field":[-159,-77],"Oxbow Lane":[405,283],"West Pond":[-478,305],
	"Đường ra phía đông":[1023,24],"Đồi phía bắc":[-105,-543],"Đồng cỏ phía nam":[249,576],"Mill Green":[-36,62],"Maple Street":[14,-21],"Oak Lane":[35,-49],"Alder · Giao hàng":[-27,-35],
	"Miller & Sons Hardware":[-34,30],"Hollow Creek Pharmacy":[-44,30],"Moonlight Video":[-54,30],
	"Alder Run":[-626.5,-217.5],"Twin Ledges":[-578.5,-279.5],"Deerlick Glade":[-374.,-493.],"Bến Reed":[655.43,50.33],
	"Khe Oxbow":[366.5,353.5],"Đồi Hemlock":[741.5,405.5],
	"Lạch West Pond":[-448.5,316.5],"Đá ven hồ":[-532.5,340.5],
	"Sân Sheriff":[-99.3,14.8],"June · Giao sữa":[-57.09,-6.7]}
var fronts={"Lạch West Pond":-.91,"Đá ven hồ":.5072,"Khe Oxbow":-1.47,"Đồi Hemlock":-1.84,"Sân Sheriff":-1.08,"June · Giao sữa":2.05}
var initial="Holloway Farm"
var lens_id=0
var hud
var readout
var fly=Vector3.ZERO
var rate=14.
var minimap
var before_map=0
var map_origin=Vector3.ZERO
var map_pitch=0.
var map_zoom=1.
var atlas_zoom=1.
func atlas_span()->float:
	var screen=get_viewport().get_visible_rect().size
	return maxf(valley.span.y,valley.span.x/screen.aspect())*1.05/atlas_zoom

func move_chart(delta:Vector2):
	var screen=get_viewport().get_visible_rect().size
	var center=Vector2(valley.offset)+Vector2(valley.span)*.5
	var half=(Vector2(valley.span)*1.05-screen*atlas_span()/screen.y).max(Vector2.ZERO)*.5
	var point=(Vector2(fly.x,fly.z)+delta).clamp(center-half,center+half)
	fly=Vector3(point.x,0.,point.y)
	labels.active=""
	labels.queue_redraw()

func zoom_chart(mouse:Vector2,step:float):
	var prev=atlas_span()
	atlas_zoom=clampf(atlas_zoom*step,1.,16.)
	var screen=get_viewport().get_visible_rect().size
	move_chart((mouse-screen*.5)*(prev-atlas_span())/screen.y)

var labels
var focus=Vector3.ZERO
var marker=Vector3.INF
var waypoint=Vector2.INF
var waypoint_name=""

func mark_route(target:Vector2,title:=""):
	waypoint=target
	waypoint_name=title
	labels.queue_redraw()
	minimap.route_changed()
	tick=1.

# Lens menu bookmarks. Keep the chosen lighting model and outbreak
# state so I and N compare the exact same sightline. Air views leave
# Jade where she was. The walking views use real landing checks.
const VIEWS=[
	["Bến West Pond",390,[-470.,1.25,311.,-480.,-1.65,333.]],
	["Ven rừng",930,[331.,-69.,.64]],
	["Đồng cỏ",1050,[617.,422.,.64]],
	["Phố lên đèn",1180,[-68.,32.,14.,-1.,3.,-81.]],
	["Dãy nhà ven đồi",1180,[-85.,31.,26.,5.,4.,110.]],
	["Bến cạn",1210,[682.,390.,1.1]],
	["Rừng thông",1210,[-426.,-514.,1.44]],
	["Đêm ở Mill Road",0,[64.,46.,-89.,7.,1.,46.]],
	["Mạch nước Alder Run",930,[-648.,35.,-184.,-612.,0.,-232.]],
	["Bờ cạn Alder Run",930,[-626.5,-217.5,2.51]],
	["Phố chính từ nhà kho",930,[-69.,24.,-14.,-37.,1.,22.]],
	["Xưởng Pike và Red Finch",930,[98.,27.,37.,61.,.8,3.]],
	["Sân sau bưu điện",930,[53.,5.1,-18.7,37.,.9,-25.7]],
	["Sạp rau nhà Webb",930,[-15.8,149.85,2.51]],
	["Chiều trên phố Elm",1060,[-22.,31.,118.,-17.,1.,168.]],
	["Cổng nhà Sloan",930,[-143.4,1.59,146.61,-140.,1.45,167.]],
	["Nhà Wells phơi chăn",930,[-226.,5.,151.,-217.,1.,171.]],
	["Ghềnh Twin Ledges",930,[-554.,19.,-267.,-582.,-1.,-292.]],
	["Bãi sỏi Twin Ledges",930,[-578.5,-279.5,-.53]],
	["Trảng Deerlick",930,[-312.,57.,-486.,-379.,43.,-509.]],
	["Đường mòn Pine Knob",480,[-253.,50.6,-512.,-289.,47.,-506.]],
	["Hồ trên đèo",1050,[-373.,45.62,-493.,-388.,43.,-511.]],
	["Bãi lội Deerlick",930,[-362.5,-497.,2.51]],
	["Sân gỗ Briar Run",930,[-690.,21.,-42.,-666.,.8,-7.]],
	["Xuất hàng khoang 2",930,[-663.35,-15.8,2.51]],
	["Sân nghỉ Pine Hollow",1180,[96.,10.,-57.,76.,2.,-29.]],
	["Chuyến câu phòng 102",930,[78.27,-32.90,2.51]],
	["Tiệm câu Reed lên đèn",1180,[684.8,5.35,30.98,674.8,1.31,39.]],
	["Lối xuống bến Reed",930,[655.43,50.33,1.38]],
	["Vịnh Oxbow",930,[354.,12.,369.,370.,0.,343.]],
	["Doi sỏi Oxbow",930,[374.5,347.5,-.76]],
	["Bến cạn Hemlock",930,[614.,46.,437.,747.,0.,408.]],
	["Lối qua đồng Hemlock",930,[779.,5.14,415.,731.,1.5,432.]],
	["Station 1 · Dọc phố",930,[-109.,20.,36.,-84.,2.,0.]],
	["Xe tuần tra",930,[-93.86,1.61,16.55,-97.38,.96,11.35]],
	["June · Lối giao hàng",930,[-47.,1.54,-13.,-64.,1.,-9.]],
	["June · Xe sữa",480,[-66.,1.67,-9.,-62.,1.,-5.]],
	["West Pond · Sườn thông",1050,[-564.,11.,337.,-488.,2.,330.]],
	["West Pond · Lạch cạn",480,[-426.,1.8,311.,-463.,-1.,326.]],
	["West Pond · Nhìn từ đồng",930,[-375.,30.,293.,-458.,1.,331.]]
]
func choose_lens(index:int):
	if index<5:
		set_camera(index)
		return
	if index<6 or index>=VIEWS.size()+6:return
	var target=VIEWS[index-6]
	var v=target[2]
	if v.size()==3:
		teleport(v[0],v[1])
		street.zoom=1.
		street.pitch=asin(.6)
		street.orbit=v[2]
		street.frame_view()
	else:
		set_camera(2)
		fly=Vector3(v[0],v[1],v[2])
		var axis=Vector3(v[3],v[4],v[5])-fly
		street.orbit=atan2(-axis.x,-axis.z)
		street.pitch=-asin(axis.normalized().y)
		valley.refresh(fly,true)
	set_hour(target[1])

var lens_menu
var dropdown
var arrival_slot=-1
var arrival_point=Vector2.ZERO
var clock
var outbreak_button
var hour_label
var stats=false
var tick=0.
var last_ok=Vector3.ZERO

func spawn_height(x,z):
	var y=valley.ground(x,z)
	if mode=="World":
		if (abs(x-654)<14 and abs(z-24)<4) or (abs(x+46)<4 and abs(z+189)<14):y=0.
		if abs(x-214)<1.9 and abs(z+138)<16:y=1.55
		if abs(x+150)<36 and abs(z+16)<35:y=.28
		if absf(x+474.)<3.:y=preload("pond_walk.gd").deck_height(x,z,y)
	return y

func submerged(x,z):
	if valley.kind(x,z)!=4:return false
	if mode=="World":
		if absf(x-682.)<10. and absf(z-390.)<2.:return false
		if spawn_height(x,z)>valley.ground(x,z)+.5:return false
	return true

func landing(x,z):
	var at=Vector2(x,z)
	var query=PhysicsShapeQueryParameters3D.new()
	var capsule=CapsuleShape3D.new()
	capsule.radius=.34
	capsule.height=1.65
	query.shape=capsule
	query.collision_mask=1
	query.exclude=[street.player.get_rid()]
	# Keep arbitrary clicks and fly-to-Jade landings on the nearest bank.
	# Bridge decks and the intentionally shallow ford remain valid.
	var radius=46. if submerged(x,z) else 10.6
	for i in ceili(radius*radius/1.1449):
		var step=at+Vector2.from_angle(i*2.4)*sqrt(float(i))*1.07
		if submerged(step.x,step.y):continue
		if radius>11.:
			# Leave room to turn without one foot over the wet edge.
			if submerged(step.x-1.,step.y) or submerged(step.x+1.,step.y):continue
			if submerged(step.x,step.y-1.) or submerged(step.x,step.y+1.):continue
		var g=spawn_height(step.x,step.y)
		var pos=Vector3(step.x,g+.31,step.y)
		if not safe(pos):continue
		var key=Vector2i((step/50.).floor())*50
		if not valley.hits.has(key):continue
		var blocked=false
		for t in valley.flora.stands[key]:
			if step.distance_squared_to(Vector2(t.origin.x,t.origin.z))<1.65:
				blocked=true
				break
		if blocked:continue
		query.transform=Transform3D(Basis.IDENTITY,pos+Vector3.UP*.86)
		if get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():return pos
	return last_ok

func teleport(x,z):
	wading.reset()
	if dropdown:
		arrival_point=Vector2(x,z)
		arrival_slot=PLACES.values().slice(0,dropdown.item_count).find_custom(func(v):return Vector2(v[0],v[1])==arrival_point)
	var pos=Vector3(x,spawn_height(x,z),z)
	valley.refresh(pos,true)
	street.plan.update_houses(pos,pos,false)
	pos=landing(x,z)
	street.player._reset_map_actor_at(pos,.19)
	street.target=pos
	street.cam_y=pos.y
	var place=dropdown.get_item_text(arrival_slot) if arrival_slot>=0 else ""
	street.orbit=fronts.get(place,PI if place in labels.ROW else 0.)+.54
	street.pitch=.65
	street.zoom=.88
	last_ok=pos
	set_camera(0)
	street.plan.update_houses(pos,camera.position,true)
	street.frame_view()
	tick=1.

# The destination belongs to Jade. The minimap follows the lens independently.
func sync_destination():
	if not dropdown:return
	var slot=arrival_slot if lens_id<2 else -1
	dropdown.select(slot)
	if slot<0:dropdown.text="Đến địa điểm"

func set_camera(which):
	shadow_height_anchor=INF
	if which==4 and lens_id!=4:
		atlas_zoom=1.
		labels.active=""
		before_map=lens_id
		map_origin=fly if lens_id>=2 else street.player.position
		map_pitch=street.pitch
		map_zoom=street.zoom
	lens_id=which
	sync_destination()
	if air_menu:air_menu.visible=which<3
	tick=1.
	if minimap:minimap.visible=which!=4
	if lens_menu:lens_menu.select(which)
	street.player.set_physics_process(which<2)
	street.actor.visible=which==0
	street.eyes=which==1
	valley.flora.canopy_mat.set_shader_parameter("clear_lens",mode=="World" and which==2 and "fly_grid" not in args)
	var viewer=valley.flora.viewer
	if viewer:
		for source in [viewer.forest if viewer.pine_ok else null,viewer.oaks if viewer.oak_ok else null]:
			if source:source.canopy.set_shader_parameter("eye_level",street.eyes and "fly_dither" not in args)
	street.lens=[3,3,2,0,0][which]
	street.pitch=[.65,.061,.20,PI*.5,PI*.5][which]
	street.zoom=.726 if which==0 else 1.
	street.target=street.player.position
	if which==2:fly=street.target+Vector3.UP*5
	if which==3:fly=street.target
	if which==4:
		fly=Vector3(valley.offset.x+valley.span.x*.5,0,valley.offset.y+valley.span.y*.5)
	# Walking uses the local stands. The overview is for long lenses.
	valley.flora.overview.visible=which!=0
	if valley.backdrop and valley.backdrop.visible!=(which<3):
		valley.backdrop.visible=which<3
		valley.rim_dirty=true
		valley.refresh_rim()
	valley.flora.skyline.set_shader_parameter("atlas",which==4)
	if labels:labels.visible=which==4
	street.lighting()
	if which==4 or which==3:camera.environment.fog_enabled=false
	for material in [valley.flora.mat,valley.flora.canopy_mat]:material.set_shader_parameter("follow",which==0)
	street.update_cover()

func toggle_map():
	if lens_id!=4:
		set_camera(4)
		return
	set_camera(before_map)
	if before_map in [2,3]:fly=map_origin
	street.pitch=map_pitch
	street.zoom=map_zoom

func back_to_lab():
	var tree=get_tree()
	tree.remove_meta("survey")
	if tree.change_scene_to_file("res://scenes/dev/architecture/ArchitectureLab.tscn")!=OK:
		push_error("Không mở được Architecture Lab")

func cycle_state():
	street.command("age")
	var aged=street.plan.market.aged
	street.plan.outbreak.visible=aged
	street.plan.clinic_power(not aged)
	valley.mat.set_shader_parameter("aged",aged)
	if valley.backdrop:valley.backdrop.ground_material.set_shader_parameter("aged",aged)
	if valley.park.shader:valley.park.set_shader_parameter("aged",aged)
	for material in [valley.flora.mat,valley.flora.canopy_mat]:material.set_shader_parameter("aged",aged)
	outbreak_button.text="Hậu dịch" if aged else "1996"
	set_hour(lighting.minutes)
func sunpath():
	lighting.east_west=not lighting.east_west
	set_hour(lighting.minutes)
func set_hour(value):
	var mins=int(value)
	lighting.set_minutes(mins)
	street.lighting()
	if lens_id>=3:camera.environment.fog_enabled=false
	hour_label.text="%02d:%02d  ·  %s"%[mins/60,mins%60,"Đông–Tây" if lighting.east_west else "Trục F5"]
	clock.set_value_no_signal(value)
func field():
	var f=StyleBoxFlat.new()
	f.bg_color=Color("102729ed")
	f.set_corner_radius_all(10)
	f.content_margin_left=13
	f.content_margin_right=13
	f.content_margin_top=9
	f.content_margin_bottom=9
	return f
func tool(row,control):
	row.add_child(control)
	control.focus_mode=Control.FOCUS_NONE
	return control
func ui():
	var wrap=PanelContainer.new()
	$Interface.add_child(wrap)
	wrap.position=Vector2(14,12)
	wrap.add_theme_stylebox_override("panel",field())
	hud=HBoxContainer.new()
	hud.add_theme_constant_override("separation",9)
	wrap.add_child(hud)
	var back=tool(hud,Button.new())
	back.text="‹  Architecture Lab"
	back.tooltip_text="Quay lại góc xem đã lưu"
	back.add_theme_color_override("font_color",Color("a6e4b9"))
	back.pressed.connect(back_to_lab)
	dropdown=tool(hud,OptionButton.new())
	for k in PLACES.keys().slice(0,PLACES.size() if mode=="World" else 10):dropdown.add_item(k)
	dropdown.tooltip_text="Đưa Jade tới một địa điểm"
	dropdown.item_selected.connect(func(i):
		var loc=PLACES.values()[i]
		teleport(loc[0],loc[1]))
	lens_menu=tool(hud,OptionButton.new())
	for n in ["Jade","Tầm mắt","Bay tự do","Từ trên","Bản đồ"]:lens_menu.add_item(n)
	if mode=="World":
		lens_menu.fit_to_longest_item=false
		lens_menu.custom_minimum_size.x=110
		lens_menu.add_separator("Góc ngắm · giữ chế độ ánh sáng")
		for spot in VIEWS:
			lens_menu.add_item("%02d:%02d   %s"%[spot[1]/60,spot[1]%60,spot[0]])
			lens_menu.set_item_tooltip(lens_menu.item_count-1,"Đưa Jade tới đây" if spot[2].size()==3 else "Bay tự do · Esc về Jade")
		lens_menu.tooltip_text="Máy quay và góc ngắm theo giờ · I đổi ánh sáng"
	lens_menu.item_selected.connect(choose_lens)
	if look and look.phase:
		air_menu=tool(hud,OptionButton.new())
		for nameplate in ["WorldMap","Sương đêm +","Creek cũ"]:air_menu.add_item("I · "+nameplate)
		air_menu.tooltip_text="I · Ánh sáng Jade, góc mắt và bay. WorldMap dùng hệ thống gameplay. Sương đêm + nhấn mạnh sương thấp ở rừng và bờ suối. Creek cũ để đối chiếu."
		if not look.baseline.get("current",false):
			air_menu.set_item_text(0,"I · WorldMap · cũ")
			air_menu.tooltip_text+="\nBản lưu chưa đối chiếu với WorldMap hiện tại. Chạy check_worldmap.gd với -- sample để cập nhật."
		air_menu.select(2 if not look.enabled else 1 if look.pockets.stronger else 0)
		var blades=valley.flora.viewer and not valley.flora.viewer.shade_receivers.is_empty()
		if blades or valley.mat.get_shader_parameter("ground_motifs")!=null:
			grass_panel=preload("meadow_controls.gd").new()
			$Interface.add_child(grass_panel)
			grass_panel.setup(self,blades)
			air_menu.add_item("Mặt đất · F6")
			air_menu.tooltip_text+="\nF6 · Họa tiết nền, độ thưa, bóng cỏ và ánh đèn."
		air_menu.item_selected.connect(air_choice)
	outbreak_button=tool(hud,Button.new())
	outbreak_button.text="1996"
	outbreak_button.pressed.connect(cycle_state)
	clock=tool(hud,HSlider.new())
	clock.custom_minimum_size.x=121
	clock.max_value=1439
	clock.value_changed.connect(set_hour)
	hour_label=tool(hud,Button.new())
	hour_label.custom_minimum_size.x=156
	hour_label.tooltip_text="G · Đổi hướng nắng WorldMap / Đông → Tây"
	hour_label.pressed.connect(sunpath)
	var terrain_menu=tool(hud,OptionButton.new())
	for n in ["World · 3 km²","A · Classic","B · Detailed","C · Hybrid"]:terrain_menu.add_item(n)
	terrain_menu.select(["World","A","B","C"].find(mode))
	terrain_menu.item_selected.connect(func(i):
		get_tree().set_meta("survey",["World","A","B","C"][i])
		get_tree().call_deferred("reload_current_scene"))
	readout=Label.new()
	$Interface.add_child(readout)
	readout.add_theme_stylebox_override("normal",field())
	readout.position=Vector2(14,73)
	readout.add_theme_font_size_override("font_size",14)
	readout.modulate=Color("d6ecdb")
	labels=preload("atlas.gd").new()
	labels.w=self
	labels.mouse_filter=Control.MOUSE_FILTER_IGNORE
	$Interface.add_child(labels)
	$Interface.move_child(labels,0)
	labels.hide()
	minimap=preload("minimap.gd").new()
	$Interface.add_child(minimap)
	minimap.setup(self)
	get_viewport().size_changed.connect(fit_hud)
	fit_hud()

func fit_hud():
	if lens_id==4:move_chart(Vector2.ZERO)
	var ratio=clampf((get_viewport().get_visible_rect().size.x-28.)/maxf(1.,hud.get_parent().get_combined_minimum_size().x),.5,1.)
	hud.get_parent().scale=Vector2.ONE*ratio
	readout.scale=Vector2.ONE*ratio
	readout.position.y=12.+61.*ratio

func _unhandled_input(e):
	if manual:return
	if e is InputEventKey and e.pressed and not e.echo:
		if lens_id==4 and e.keycode>=KEY_1 and e.keycode<=KEY_8:
			labels.chapter(e.keycode-KEY_1)
			return
		match e.keycode:
			KEY_HOME:
				if lens_id==4:
					atlas_zoom=1.
					move_chart(Vector2.ZERO)
			KEY_F6:
				if grass_panel and lens_id<3:grass_panel.open()
			KEY_I:
				if air_menu and lens_id<3:air_choice((air_menu.selected+1)%3)
			KEY_Y:
				if lens_id<2:
					street.trail_light.enabled=not street.trail_light.enabled
					street.trail_light.sync(lighting,street.walk_lighting())
					if look and look.active:look.light_guide()
					tick=1.
			KEY_H:$Interface.visible=not $Interface.visible
			KEY_TAB:set_camera((lens_id+1)%5)
			KEY_F:set_camera(0 if lens_id==2 else 2)
			KEY_M:toggle_map()
			KEY_L:
				if lens_id==4:
					labels.layer=(labels.layer+1)%3
					labels.queue_redraw()
			KEY_N:cycle_state()
			KEY_G:sunpath()
			KEY_V:
				if mode=="World" and lens_id!=4:
					valley.show_nature(valley.nature_layer+1)
					tick=1.
			KEY_U:
				if wading.nearby:
					wading.quality=(wading.quality+1)%3
					tick=1.
			KEY_O:
				if sparks.nearby:
					sparks.quality=(sparks.quality+1)%3
					tick=1.
			KEY_K:
				if mode=="World":wash.quality=(wash.quality+1)%3
			KEY_P:stats=not stats
			KEY_T:set_hour((lighting.minutes+90)%1440)
			KEY_X:mark_route(Vector2.INF)
			KEY_R:marker=focus if marker==Vector3.INF else Vector3.INF
			KEY_J:
				if lens_id in [2,3]:teleport(fly.x,fly.z)
			KEY_B:
				street.covered=not street.covered
				street.update_cover()
			KEY_ESCAPE:set_camera(0)
	if e is InputEventMouseMotion and lens_id==4:
		labels.hover_chapter(e.position)
	if e is InputEventMouseMotion and lens_id==4 and e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		move_chart(-e.relative*atlas_span()/get_viewport().get_visible_rect().size.y)
	if e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and lens_id<3:
		street.orbit-=e.relative.x*.005
		street.pitch=clamp(street.pitch+e.relative.y*.005,.23 if lens_id==0 else -1.38,1.48)
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT and lens_id==4:
			var pos=camera.project_position(e.position,840)
			if labels.is_visible_in_tree():
				for rect in labels.regions:
					if rect.has_point(e.position):
						labels.chapter(labels.regions.keys().find(rect))
						return
				for rect in labels.targets:
					if rect.has_point(e.position):
						var pin=labels.targets[rect]
						if e.shift_pressed:mark_route(pin,labels.names[rect])
						else:teleport(pin.x,pin.y)
						return
			if safe(pos):
				if e.shift_pressed:mark_route(Vector2(pos.x,pos.z),"Điểm ghim")
				else:teleport(pos.x,pos.z)
		if e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			var factor=1.13 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else .89
			if lens_id==4:zoom_chart(e.position,1.28 if factor<1. else 1./1.28)
			elif lens_id==2:rate=clampf(rate/factor,2.,150.)
			else:street.zoom=clampf(street.zoom*factor,.34,2.7)
func safe(v):
	return Rect2(Vector2(valley.offset),Vector2(valley.span)).grow(-.73).has_point(Vector2(v.x,v.z))
func _physics_process(_dt):
	if not camera or manual:return
	var p=street.player
	if safe(p.position) and p.position.y> -9:
		if p.is_on_floor():last_ok=p.position
	else:p._reset_map_actor_at(last_ok,.19)

func track_walk(pos):
	var show=lens_id==0 and valley.nature_layer!=2
	meter.track(pos,sight_lead,show)
	if look and look.active and look.canopy_filter:
		look.canopy_filter.follow(camera,pos,sight_lead,show and meter.tracking,look.pockets.stronger)

# Keep the shadow projection stable over small changes in walk height.
# The maximum lag uses 1.25 m of the existing 4 m ground clearance.
func low_sun_filter(hour:float)->float:
	var morning:=smoothstep(4.5,5.5,hour)*(1.-smoothstep(7.,8.5,hour))
	var evening:=smoothstep(17.,18.5,hour)*(1.-smoothstep(19.,20.5,hour))
	return 1.+sunrise_softness*morning+sunset_softness*evening

var shadow_height_anchor:=INF

# Ignore small gait motion. On slopes slide the anchor by the excess only,
# so a threshold crossing cannot resize the entire directional shadow map.
func follow_shadow_height(height:float)->float:
	if is_inf(shadow_height_anchor):return height
	return clampf(shadow_height_anchor,height-.35,height+.35)

var shadow_floors:Dictionary[Vector2i,float]={}
@export var local_shadow_floor:=true

# In an orthographic view, once the entire slice is below solid ground,
# nothing behind it is visible. Never shorten a view over an open drop.
func shadow_depth(full:float,dip:float)->float:
	if not local_shadow_floor or full<=56. or dip<.48 or camera.size>24.:return full
	var cam:Camera3D=camera
	var rect:=cam.get_viewport().get_visible_rect().size
	if rect.y<=0.:return full
	var aspect:=rect.x/rect.y
	if aspect<.5 or aspect>3.:return full
	var half_y:=.5*cam.size
	if cam.keep_aspect==Camera3D.KEEP_WIDTH:half_y/=aspect
	var axes:=cam.global_basis
	var extent:=axes.x.abs()*half_y*aspect+axes.y.abs()*half_y
	var mid:=cam.global_position-axes.z*56.
	var threshold:=mid.y+extent.y+3.
	var weight:=smoothstep(.48,.57,dip)*(1.-smoothstep(19.,24.,cam.size))
	# Include a feathered guard band so entering a new tile cannot pop shadows.
	var pad:=11.
	var lo:=Vector2(mid.x-extent.x,mid.z-extent.z)-Vector2(valley.offset)-Vector2.ONE*pad
	var hi:=Vector2(mid.x+extent.x,mid.z+extent.z)-Vector2(valley.offset)+Vector2.ONE*pad
	var first:=Vector2i((lo/8.).floor())
	var last:=Vector2i((hi/8.).floor())
	var size:Vector2i=valley.span
	# Treat unknown terrain like a drop. Return to the full projection
	# before the padded footprint leaves the last complete survey tile.
	var end:=Vector2(size/8*8)
	var border:=minf(minf(lo.x,lo.y),minf(end.x-hi.x,end.y-hi.y))
	if border<=0.:return full
	weight=minf(weight,smoothstep(0.,8.,border))
	var top:PackedFloat32Array=valley.top
	for z in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var tile:=Vector2i(x,z)
			if not shadow_floors.has(tile):
				var low:=INF
				for row in range(z*8,z*8+8):
					var start:=row*size.x+x*8
					for at in range(start,start+8):low=minf(low,top[at])
				shadow_floors[tile]=low
			var clearance:=shadow_floors[tile]-threshold
			if clearance>=5.:continue
			var margin:=minf(minf(hi.x-x*8.,hi.y-z*8.),minf(x*8.+8.-lo.x,z*8.+8.-lo.y))
			weight=minf(weight,maxf(smoothstep(0.,5.,clearance),1.-smoothstep(0.,8.,margin)))
			if weight<=0.:return full
	return lerpf(full,56.,weight)

var sight_lead:=Vector3.ZERO
func _process(dt):
	if manual or not camera:return
	var pos=street.player.showcase_display_position()
	if lens_id<2:
		focus=pos
		street.target=pos
		street.cam_y=lerpf(street.cam_y,pos.y,1.-exp(-dt*17.))
		if lens_id==0:street.target.y=street.cam_y
		street.frame_view()
		if lens_id==0 and "short_near" not in args:
			# Watch the lower edge of the orthographic frame. An elevated
			# bank can put tree tops behind the eye without occluding Jade.
			var height=15.65+2.6*smoothstep(11.,24.,camera.size)
			var run=height+.5*camera.size*cos(street.pitch)
			camera.near=clampf(25.-run/maxf(.21,sin(street.pitch)),-132.,-8.)
	else:
		if lens_id!=4:
			var v=Input.get_vector("move_left","move_right","move_forward","move_backward")
			var up=Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_E)
			var down=Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_Q)
			var axis=Vector3(v.x,0,v.y)
			if lens_id==2:
				axis=axis.rotated(Vector3.UP,street.orbit)
				axis.y=float(up)-float(down)
			var next=fly+axis*rate*dt*(4. if Input.is_key_pressed(KEY_CTRL) else 1.)
			# Slide along the playable boundary without losing altitude control.
			next.x=clampf(next.x,valley.offset.x+.75,valley.offset.x+valley.span.x-.75)
			next.z=clampf(next.z,valley.offset.y+.75,valley.offset.y+valley.span.y-.75)
			next.y=clampf(next.y,valley.ground(next.x,next.z)+.62,590.) if lens_id==2 else 0.
			fly=next
		focus=fly
		street.target=fly
		if lens_id==2:
			var rise=street.flight_air(fly.y)
			camera.set_perspective(fly_fov,.065+rise*.0013,710.+rise*(1.43 if street.lift_horizon and mode=="World" else .76))
			camera.transform=Transform3D(Basis(Vector3.UP,street.orbit)*Basis(Vector3.RIGHT,-street.pitch),fly)
		else:
			var scale=atlas_span() if lens_id==4 else street.zoom*168.
			camera.set_orthogonal(scale,.2,1200.)
			camera.transform=Transform3D(Basis(Vector3.RIGHT,-PI/2.),fly+Vector3.UP*(840. if lens_id==4 else 175.))
			if lens_id==4:labels.sync()
		street.update_cover()
	if lens_id!=4:
		valley.refresh(focus)
		if minimap.is_visible_in_tree():minimap.track(focus,camera.global_basis.z)
	if lens_id==0:
		var motion:Vector3=street.player.velocity
		motion.y=0.
		# A reversal can move the leading edge by two metres. Bound only
		# the extension, leaving the spine mask locked to the visible pose.
		var next_lead:=sight_lead.lerp((motion*.29).limit_length(1.06),1.-exp(-dt*10.))
		sight_lead=sight_lead.move_toward(next_lead,6.*dt)
	else:sight_lead=Vector3.ZERO
	if look and look.active:
		if lens_id==0:
			# Orthographic directional shadows cover the camera depth span.
			# Fit the upper screen edge below the lowest surveyed ground,
			# keeping the original long view for shallow ridge shots.
			var dip:=maxf(.01,camera.global_basis.z.y)
			var height_now:float=street.cam_y
			shadow_height_anchor=follow_shadow_height(height_now)
			var eye_height:float=shadow_height_anchor+snappedf(camera.global_position.y-height_now,.001)
			var drop:float=eye_height-float(valley.survey.heights[0])+4.
			var rim:float=.5*camera.size*absf(camera.global_basis.y.y)
			camera.far=shadow_depth(clampf((drop+rim)/dip,56.,180.),dip)
			# Always start from the clock sample, never last frame's filtered value.
			# Keep the existing wide-view floor to protect fine foliage.
			var span:float=camera.far-camera.near
			var daylight:=smoothstep(7.,11.,look.hour)*(1.-smoothstep(14.,17.,look.hour))
			var scale:=clampf(72./span,.68,1.)
			var factor:=lerpf(1.,maxf(.68,scale*(1.-high_sun_definition*daylight)),shadow_span_compensation)
			var blur:float=look.clock_shadow_blur*factor
			blur*=low_sun_filter(look.hour)
			if not is_equal_approx(lighting.sun.shadow_blur,blur):lighting.sun.shadow_blur=blur
		look.update_fog(dt)
	track_walk(pos)
	if valley.flora.viewer:valley.flora.viewer.sync_camera(pos,lens_id==0,sight_lead)
	var sight=Vector3.ZERO
	if lens_id==2:
		var screen=get_viewport().get_visible_rect().size
		var pixel=2.*tan(deg_to_rad(camera.fov)*.5)/screen.y
		# At the corners a receding segment is enlarged by sec(ray).
		# Use the most conservative footprint across the whole viewport.
		var slope_sq=screen.length_squared()*.25*pixel*pixel
		sight=-camera.global_basis.z*(pixel/sqrt(1.+slope_sq))
	street.plan.update_houses(focus,camera.position,lens_id==0,lens_id>=3,true,sight)
	wading.update(pos,lens_id<2,dt)
	if look:sparks.update(self,dt)
	if not wash.lines.is_empty():wash.update(dt,camera.position,-camera.global_basis.z,lens_id>=3)
	for material in [valley.flora.mat,valley.flora.canopy_mat]:
		material.set_shader_parameter("hero",pos)
		material.set_shader_parameter("sight_lead",sight_lead)
	tick+=dt
	if tick>.2:
		meter.inspect()
		if arrival_slot>=0 and Vector2(pos.x,pos.z).distance_squared_to(arrival_point)>25.*25.:
			arrival_slot=-1
			sync_destination()
		tick=0.
		var suffix="" if marker==Vector3.INF else "    Δ %.1f m"%focus.distance_to(marker)
		var hint="WASD · Shift   /   Chuột phải xoay   /   F Bay   M Bản đồ   R Đo   P FPS   H Ẩn"
		if lens_id<2 and street.trail_light.strength>.001:
			hint+="   Y Đèn · "+("bật" if street.trail_light.enabled else "tắt")
		if lens_id==2:
			hint="WASD   Ctrl tăng tốc   Space lên   Shift xuống   /   J đưa Jade tới đây   F về Jade   M bản đồ   ·   %.0f m/s"%(rate*(4. if Input.is_key_pressed(KEY_CTRL) else 1.))
		elif lens_id==3:hint="WASD   Ctrl tăng tốc   /   J đưa Jade tới đây   M bản đồ   Esc về Jade"
		elif lens_id==4:
			hint="Vàng · Jade   /   Xanh · Camera" if before_map in [2,3] else "Vàng · Jade"
			hint+="   /   Lăn zoom · Kéo phải · 1–8 khu · Home toàn vùng · L %s · Nhấp đến · Shift + nhấp ghim · X xóa · M về"%["tất cả","địa danh","ẩn nhãn"][labels.layer]
		if lens_id!=4 and minimap.is_visible_in_tree():minimap.area_name()
		if mode=="World" and lens_id!=4:
			hint+="   /   V "+["Thiên nhiên","Ẩn lớp sát đất","Nền trống · vẫn có va chạm"][valley.nature_layer]
		if wading.nearby:hint+="    U Gợn nước · "+["theo bước","nhẹ","tắt"][wading.quality]
		if sparks.nearby:hint+="    O Đom đóm · "+["đầy đủ","ít","tắt"][sparks.quality]
		if wash.nearby:hint+="    K Vải · "+["gió","nhẹ","tĩnh"][wash.quality]
		readout.text=hint+suffix
		if stats:
			readout.text+="\nX %.1f    Y %.1f    Z %.1f     ·     %d FPS    %d ô gần / %d chờ    %d draws    %d tris"%[focus.x,focus.y,focus.z,Engine.get_frames_per_second(),valley.near.size(),valley.queue.size(),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)]
