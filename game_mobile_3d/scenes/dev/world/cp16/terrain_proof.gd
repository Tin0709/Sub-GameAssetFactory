extends RefCounted
## Optional height study, never mounted over res://. The collision reader
## and the render streamer use the same handle. Reject stale/torn files.
const SOURCE := "res://scenes/dev/world/cp14/land.bin"
const KEY := &"cp16_benches"
const RESTORE := &"cp16_reload"
static func local_path() -> String:
	return ProjectSettings.globalize_path("res://").path_join("../../bench16.bin").simplify_path()

static func read_local() -> FileAccess:
	var path := local_path()
	if not FileAccess.file_exists(path):return null
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<72 or f.get_length()>32*1024*1024:return null
	if f.get_buffer(32).hex_encode()!=FileAccess.get_sha256(SOURCE):return null
	var signature:=f.get_buffer(32)
	var hash_check:=HashingContext.new()
	hash_check.start(HashingContext.HASH_SHA256)
	while f.get_position()<f.get_length():
		var block:=f.get_buffer(mini(f.get_length()-f.get_position(),262144))
		if block.is_empty():return null
		hash_check.update(block)
	if hash_check.finish()!=signature:return null
	f.seek(64)
	return f

static func load_once(tree:SceneTree) -> FileAccess:
	var trial:bool=tree.get_meta(KEY,"cp16-benches" in OS.get_cmdline_user_args())
	if tree.has_meta(KEY):tree.remove_meta(KEY)
	if not trial:return null
	var f:=read_local()
	if f:print("CP16 benches: using verified local terrain study")
	else:push_warning("CP16 benches: missing or stale study. Keeping the original survey.")
	return f

static func queue_switch(review,trial:bool,preset:int,scenery:bool) -> void:
	var world=review.w
	var tree:SceneTree=world.get_tree()
	if tree.has_meta(RESTORE):return
	var actor=world.street.player
	var loc=Vector2(actor.position.x,actor.position.z)
	var view=Vector3(world.street.orbit,world.street.pitch,world.street.zoom)
	var toggles={}
	for id in ["vegetation","direct","shadows","atmosphere","fog","night_light","bloom","exposure","grade"]:
		toggles[id]=review.light.get(id)
	tree.set_meta(RESTORE,{"loc":loc,"view":view,"fixed":world.street.fixed_jade,
		"speed":world.speed_slider.value,"ui":world.get_node("Interface").visible,
		"quality":preset,"scenery":scenery,"preferred":review._quality_request,
		"effects":review.effects.duplicate(),"light":toggles,"debug":review.debug,
		"choice":review.prefer_terraces,"free":world.free_jade_view})
	tree.set_meta(KEY,trial)
	tree.set_meta("cp14",true)
	tree.set_meta("cp12_clock",[world.lighting.minutes,world.lighting.east_west,world.street.plan.market.aged])
	tree.reload_current_scene.call_deferred()

static func restore(review) -> void:
	var world=review.w
	var tree:SceneTree=world.get_tree()
	if not tree.has_meta(RESTORE):return
	var state:Dictionary=tree.get_meta(RESTORE)
	tree.remove_meta(RESTORE)
	world.teleport(state.loc.x,state.loc.y)
	world.set_fixed_jade(state.fixed)
	world.free_jade_view=state.free
	world.street.orbit=state.view.x
	world.street.pitch=state.view.y
	world.street.zoom=state.view.z
	world.speed_slider.value=state.speed
	world.get_node("Interface").visible=state.ui
	review.prefer_terraces=state.choice
	review._quality_request=state.preferred
	review.effects=state.effects
	review.debug=state.debug
	for id in state.light:review.light.set(id,state.light[id])
	review.choose(state.quality,state.scenery)
