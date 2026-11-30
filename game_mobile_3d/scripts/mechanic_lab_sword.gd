extends RefCounted
## Private Sword equipment and timing for MechanicLab.

const SourceFilePath := preload("res://scripts/source_file_path.gd")
const EffectSource := preload("res://scripts/mechanic_lab_effect_source.gd")
const ASSET_DIR := "extracted/2026-10-25 19-26-25/Game/Spicewood/Art/Characters/Player/Equipment/Weapons/Sword/"
const MESH_HASH := "edfc3fb347433f2d7280be333662eb98c42c16249ff53a0392f71f60c40c1686"
const TEXTURE_HASH := "54ffa5916a618407d5b50faecce35c01c8626ffa3537c7078d0b5d9ea463c737"
const STAB_MASK := "extracted/2026-10-25 19-26-25/Game/Spicewood/FX/Combat/Materials/T_Combat_Stab_Grayscale.png"
const STAB_MASK_HASH := "365eea41fff95371e6c091e4d452cbd7d6af7770aab19844e2e60b5412260140"
const BLADE_BASE := Vector3(0.0, -0.3094, 0.0)
const BLADE_TIP := Vector3(0.0, -1.104854, 0.0)
const SWING_RIBBON_LIFETIME := 0.11
const MEDIA_MANIFEST := "reports/prototype_sabre/private_sword_media_manifest.json"
const AUDIO_ALIASES := {
	"Attack1": "SwordAttack1", "Attack2": "SwordAttack2", "Attack3": "SwordAttack3",
	"AirAttack": "SwordAirAttack",
}

static func load_mesh(actor: CharacterBody3D, research_root: String) -> Mesh:
	return load_verified_mesh(actor, research_root, ASSET_DIR, "Sword", MESH_HASH, TEXTURE_HASH)

static func load_stab_mask() -> ImageTexture:
	var image := EffectSource.load_image(STAB_MASK, STAB_MASK_HASH, Vector2i(128, 128))
	return ImageTexture.create_from_image(image) if image != null else null

static func load_verified_mesh(actor: CharacterBody3D, research_root: String, directory: String,
		weapon_name: String, mesh_hash: String, texture_hash: String) -> Mesh:
	var mesh_name := "SM_" + weapon_name
	var path := SourceFilePath.resolve_private_file(research_root, directory + mesh_name + ".glb")
	var texture := SourceFilePath.resolve_private_file(research_root, directory + "T_" + weapon_name + ".png")
	if path.is_empty() or texture.is_empty() or not FileAccess.file_exists(path) or not FileAccess.file_exists(texture):
		return null
	if FileAccess.get_sha256(path) != mesh_hash or FileAccess.get_sha256(texture) != texture_hash:
		return null
	var model: Node3D = actor.load_private_model(path)
	if model == null:
		return null
	var node := model.find_child(mesh_name, true, false) as MeshInstance3D
	var mesh := node.mesh if node != null else null
	model.free()
	if mesh == null or mesh.get_surface_count() != 1:
		return null
	var material := mesh.surface_get_material(0) as BaseMaterial3D
	if material == null or material.albedo_texture == null:
		return null
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return mesh

static func combat_profile(sabre: Dictionary, clips: Dictionary) -> Dictionary:
	var result := sabre.duplicate(true)
	# The first two clips are shared by both weapon montages. The Sword's
	# thrust reaches its furthest visible extension at source frame 12.
	for index in 2:
		var window: Dictionary = result.windows[index]
		window.rate = 1.0
		var style: Dictionary = window.get("trail_style", {})
		style["sword_amber_tail"] = true
		style["lifetime"] = SWING_RIBBON_LIFETIME
		window.trail_style = style
	result.windows[2] = {
		"rate": 1.4, "resume": 13.0 / 30.0, "chain": 19.0 / 30.0,
		"melee": 12.0 / 30.0, "trail_window": [11.0 / 30.0, 15.0 / 30.0],
		"trail_style": {"thrust_glint": true},
		"attack_duration": clips.Attack3.duration, "recovery_duration": clips.Recovery3.duration,
		"attack_source": clips.Attack3.source_name, "recovery_source": clips.Recovery3.source_name,
		"attack_key": "Attack3", "recovery_key": "Recovery3",
	}
	return result
