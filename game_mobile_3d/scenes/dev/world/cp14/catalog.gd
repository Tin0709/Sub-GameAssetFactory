extends RefCounted
## CP14 -> the real Architecture Lab -> the same world. Inspector's
## catalogue expects the Lab's full-resolution preview pad, not a streamed
## distant shell. Keep its instance/review keys and Studio selection logic.
const LAB="res://scenes/dev/architecture/ArchitectureLab.tscn"
const WORLD="res://scenes/dev/world/World.tscn"

static func destination(id:String)->String:
	if id=="SF-14":return "alder"
	if id=="SF-15":return "finch"
	if id.begins_with("SF-"):return "house"+str(id.trim_prefix("SF-").to_int()-1)
	return "cp12:"+id

static func nearest(w)->String:
	var point=w.fly if w.lens_id in [2,3] else w.street.player.global_position
	var sites=w.street.plan.settlement.at
	var best=INF
	var chosen=""
	for r in w.valley.layout.buildings:
		var b=sites[r.id]
		var local=b.to_local(point)
		var over=(Vector2(local.x,local.z).abs()-Vector2(r.w,r.d)*.5).max(Vector2.ZERO)
		var threshold=b.to_local(w.street.plan.settlement.entry(r.id))
		var door=Vector2(local.x-threshold.x,local.z-threshold.z).length()
		var distance=minf(door,over.length())+door*.015
		if distance<best:
			best=distance
			chosen=r.id
	return chosen

static func install(w):
	var button=w.tool(w.hud,Button.new())
	button.name="CP14Furniture"
	button.text="Nội thất"
	button.tooltip_text="Mở Inspector và Studio của công trình gần nhất. Đóng để quay lại CP14."
	button.mouse_entered.connect(func():
		var id=nearest(w)
		for r in w.valley.layout.buildings:
			if r.id==id:
				button.tooltip_text=r.name+"  ·  Inspector / Studio\nĐóng để trở lại vị trí hiện tại."
				break)
	button.pressed.connect(func():open(w,nearest(w)))

static func open(w,id:String):
	if not w.street.plan.settlement.at.has(id):return
	var s=w.street
	var tree=w.get_tree()
	var mark={
		"id":id,"player":s.player.global_position,"fly":w.fly,"lens":w.lens_id,
		"orbit":s.orbit,"pitch":s.pitch,"zoom":s.zoom,"covered":s.covered,
		"fixed_jade":s.fixed_jade,"free_jade_view":w.free_jade_view,"speed":w.speed_slider.value,
		"minutes":w.lighting.minutes,"east":w.lighting.east_west,"aged":s.plan.market.aged,
		"marker":w.marker,"map_origin":w.map_origin,"map_pitch":w.map_pitch,
		"map_zoom":w.map_zoom,"before_map":w.before_map,"atlas_zoom":w.atlas_zoom
	}
	# Test harnesses can isolate their Inspector state exactly as in the Lab.
	if w.has_meta("review_dir"):mark.directory=w.get_meta("review_dir")
	tree.scene_changed.connect(_inspect.bind(tree,mark),CONNECT_ONE_SHOT)
	w.back_to_lab()

static func _match_source(s,id:String):
	# The four historic houses keep their original house0/1/2/9 keys.
	# Only the temporary CP14 Inspector uses these furnished versions.
	# CP09 also lacks the mill_east rail on the county tool shed.
	var garden=preload("garden_sites.gd")
	var shed=id=="SF-12"
	if not shed and (not id.begins_with("SF-") or not garden.SITES.has(id)):return
	var index=id.trim_prefix("SF-").to_int()-1
	var p=s.plan
	var old=p.homes[index]
	if old.get_meta("cp14_preview","")==id or (shed and old.county_access):return
	var placement=old.transform
	var shadows=s.practicals.shadows
	var enabled=s.practicals.enabled
	s.practicals.free()
	old.free()
	var sample
	if shed:
		sample=preload("../../architecture/creek/tool_shed.gd").new()
		sample.county_access=true
	else:
		sample=garden.create_home(id)
	p.add_child(sample)
	sample.set_meta("cp14_preview",id)
	sample.transform=placement
	sample.build(index)
	sample.condition(p.market.aged)
	sample.param("finish_mode",p.market.finish_mode)
	sample.param("reveal_mode",p.market.cover.mode)
	p.homes[index]=sample
	s.practicals=preload("../../architecture/creek/practicals.gd").new()
	p.add_child(s.practicals)
	s.practicals.register([p.market,p.station]+p.homes)
	s.practicals.shadows=shadows
	s.practicals.enabled=enabled
	s.select_house(index)
	s.lighting()

static func _inspect(tree,mark):
	var lab=tree.current_scene
	if not lab or lab.scene_file_path!=LAB or not lab.workbench:return
	lab.set_meta("review_gardens",preload("garden_sites.gd"))
	var ui=lab.workbench
	# A temporary detour should not overwrite the user's last Lab view.
	ui.sticky=false
	if mark.has("directory"):ui.nav.directory=mark.directory
	var place=destination(mark.id)
	if not ui.nav.entries().has(place):
		ui.toast("Không có công trình "+mark.id+" trong chế độ Lab này.")
		return
	ui.nav.go(place)
	_match_source(lab.street,mark.id)
	lab.lighting.east_west=mark.east
	lab.lighting.set_minutes(mark.minutes)
	if lab.street.plan.market.aged!=mark.aged:lab.street.command("age")
	lab.street.lighting()
	ui.inspect_furniture()
	var panel=ui.inspector
	if not panel:return
	# A prior global Studio selection or filter can point to a different
	# building. Scope this visit to the original address, not its CP14 alias.
	var target=""
	for uid in panel.catalog.ordered:
		var item=panel.catalog.items[uid]
		if item.place!=place:continue
		if target.is_empty():target=uid
		if item.uid==panel.r.uid:
			target=uid
			break
	if not target.is_empty():
		panel.anchor=target
		panel.scope=1
		panel.query=""
		panel.category=""
		panel.filter=0
		panel.browse=2
		panel.rebuild()
		panel.pick(target)
	panel.tree_exiting.connect(_leaving.bind(ui,mark),CONNECT_ONE_SHOT)

static func _leaving(ui,mark):
	# Inspector.leave() clears ui.inspector before removing the panel.
	# Ignore unrelated tree teardown, including application shutdown.
	if not ui.is_inside_tree() or ui.inspector!=null:return
	ui.get_tree().process_frame.connect(_return.bind(ui,mark),CONNECT_ONE_SHOT)

static func _return(ui,mark):
	if not is_instance_valid(ui) or not ui.is_inside_tree():return
	var tree=ui.get_tree()
	tree.set_meta("cp12_lot",mark.id)
	tree.set_meta("cp12_clock",[mark.minutes,mark.east,mark.aged])
	tree.set_meta("cp14",true)
	tree.scene_changed.connect(_restore.bind(tree,mark),CONNECT_ONE_SHOT)
	if tree.change_scene_to_file(WORLD)!=OK:
		push_error("Không thể quay lại CP14")

static func _restore(tree,mark):
	var w=tree.current_scene
	if not w or w.scene_file_path!=WORLD or not w.compact or not w.camera:return
	if mark.has("directory"):w.set_meta("review_dir",mark.directory)
	var s=w.street
	w.teleport(mark.player.x,mark.player.z)
	# Entrances share X/Z with upstairs rooms. Preserve Jade's actual floor
	# when returning to the same scene, after refreshing the local collision.
	s.player._reset_map_actor_at(mark.player,.19)
	s.cam_y=mark.player.y
	w.last_ok=mark.player
	s.fixed_jade=mark.fixed_jade
	w.free_jade_view=mark.free_jade_view
	w.speed_slider.value=mark.speed
	w.set_camera(mark.lens)
	w.fly=mark.fly
	w.marker=mark.marker
	w.map_origin=mark.map_origin
	w.map_pitch=mark.map_pitch
	w.map_zoom=mark.map_zoom
	w.before_map=mark.before_map
	w.atlas_zoom=mark.atlas_zoom
	s.orbit=mark.orbit
	s.pitch=mark.pitch
	s.zoom=mark.zoom
	s.covered=mark.covered
	s.update_cover()
