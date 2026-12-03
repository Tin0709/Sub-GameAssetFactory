extends "res://scripts/mechanic_lab_rigid_skin.gd"

const MODEL := "blender/hank_skin_v001/Hank_MechanicLab.glb"
const SHA256 := "ceaa079324c59f3cfeff473bc6f59078dffa011f1e67cf9da691109d0ea2ec5e"


static func source_available() -> bool:
	return _has_local_model(MODEL)


func setup(actor: CharacterBody3D) -> bool:
	return _setup_skin(actor, "Hank", MODEL, SHA256, true)
