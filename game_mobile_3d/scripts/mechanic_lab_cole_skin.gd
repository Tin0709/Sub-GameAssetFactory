extends "res://scripts/mechanic_lab_rigid_skin.gd"

const MODEL := "blender/cole_skin_v001/Cole_MechanicLab.glb"
const SHA256 := "5c4b6a5e0599c1fd05abd621b7bbf4fbab72f4e60a917b8b055b7d4f063223ff"


static func source_available() -> bool:
	return _has_local_model(MODEL)


func setup(actor: CharacterBody3D) -> bool:
	return _setup_skin(actor, "Cole", MODEL, SHA256, false)
