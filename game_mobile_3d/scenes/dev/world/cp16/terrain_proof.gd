extends RefCounted
## Optional height study, never mounted over res://. The collision reader
## and the render streamer use the same handle. Reject stale/torn files.
const SOURCE := "res://scenes/dev/world/cp14/land.bin"
const KEY := &"cp16_benches"
const RESTORE := &"cp16_reload"
# The Studio worktree was nested inside the archive. Main lives beside it.
# Keep local captures and binary studies outside the project and exports.
static func archive_dir() -> String:
	if not OS.has_feature("editor"):return "user://cp16"
	var override:=OS.get_environment("CREEK_CP16_ARCHIVE").strip_edges()
	if override.is_absolute_path() and DirAccess.dir_exists_absolute(override):return override
	var legacy:=ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	if FileAccess.file_exists(legacy.path_join("cove16.bin")):return legacy
	var folder:=OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP).path_join("Dev/Blender BackUp/The Creek/CP16 Graphics")
	return folder if DirAccess.dir_exists_absolute(folder) else legacy

static func local_path(id:=1) -> String:
	var name:String=["","bench16.bin","outcrop16.bin","folds16.bin","ridge16.bin","cutbank16.bin","saddle16.bin","copse16.bin","cove16.bin"][id]
	return archive_dir().path_join(name)

static func selected(valley)->int:
	# Historical CP15 surveys predate mounted terrain variants.
	if not valley.get("terrain_proof"):return 0
	var name:String=valley.file.get_path().get_file()
	for id in range(1,9):
		if local_path(id).get_file()==name:return id
	return 0

static func read_local(id:=1) -> FileAccess:
	var path := local_path(id)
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
	var args:=OS.get_cmdline_user_args()
	var trial:int=tree.get_meta(KEY,8 if "cp16-cove-proof" in args else 7 if "cp16-copse" in args else 6 if "cp16-saddle" in args else 5 if "cp16-cutbank" in args else 4 if "cp16-ridge" in args else 3 if "cp16-folds" in args else 2 if "cp16-outcrop" in args else int("cp16-benches" in args))
	if tree.has_meta(KEY):tree.remove_meta(KEY)
	if trial not in [1,2,3,4,5,6,7,8]:return null
	var f:=read_local(trial)
	if f:print("CP16 terrain study ",trial," (verified)")
	else:push_warning("CP16 benches: missing or stale study. Keeping the original survey.")
	return f

static func queue_switch(review,trial:int,preset:int,scenery:bool) -> void:
	var world=review.w
	var tree:SceneTree=world.get_tree()
	if tree.has_meta(RESTORE):return
	var actor=world.street.player
	var loc=Vector2(actor.position.x,actor.position.z)
	var view=Vector3(world.street.orbit,world.street.pitch,world.street.zoom)
	var toggles={}
	for id in ["vegetation","direct","shadows","atmosphere","fog","night_light","bloom","exposure","grade","balance","night_fill","lamp_profile"]:
		toggles[id]=review.light.get(id)
	tree.set_meta(RESTORE,{"loc":loc,"view":view,"fixed":world.street.fixed_jade,
		"speed":world.speed_slider.value,"ui":world.get_node("Interface").visible,
		"quality":preset,"scenery":scenery,"preferred":review._quality_request,
		"effects":review.effects.duplicate(),"light":toggles,"debug":review.debug,
		"bank_choice":review.bed,"before_trial":review.before_trial.duplicate(),
		"before_night":review.before_night.duplicate(),
		"slate_choice":review.outcrop,"tree_choice":review.crown.variant,"choice":review.prefer_terraces,"free":world.free_jade_view})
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
	review.bed=state.get("bank_choice",review.bed)
	review.before_trial=state.get("before_trial",{})
	review.before_night=state.get("before_night",{})
	review.outcrop=state.get("slate_choice",review.outcrop)
	review.crown.variant=state.get("tree_choice",review.crown.variant)
	review.prefer_terraces=state.choice
	review._quality_request=state.preferred
	review.effects=state.effects
	review.debug=state.debug
	for id in state.light:review.light.set(id,state.light[id])
	review.choose(state.quality,state.scenery)
