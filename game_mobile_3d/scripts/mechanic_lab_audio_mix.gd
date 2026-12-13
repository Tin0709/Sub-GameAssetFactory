extends Node

enum Layer { MASTER, WEAPON, ZOMBIE, SURFACE }

# Relative to the authored levels, before the user's live sliders.
const CUE_TRIM_DB := {
	&"hit": -2.5, # bright Sabre contact
	&"rifle_Birch_shoot": -1.75,
	&"rifle_Flint_shoot": -2.5,
	&"zombie_step": -3.0,
	&"zombie_step_dirt": -2.0,
	&"mossy_step": -2.0,
}

class MovementAudio extends "res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/environment_audio.gd":
	const STEP_DB := {"grass": -3.5, "dirt": -7.0, "stone": -7.0}
	const LAND_DB := {"land_grass": -6.5, "land_dirt": -3.5, "land_stone": -5.0}

	func _play(key: String, voice: AudioStreamPlayer3D, point: Vector3, db: float, pitch: float) -> void:
		# Follow actual motion through acceleration and braking. A touchdown is
		# independent of horizontal speed, including a jump from rest.
		if STEP_DB.has(key):
			var stride := smoothstep(actor.walk_speed, actor.run_speed, actor.current_speed)
			db += float(STEP_DB[key]) + lerpf(-2.5, 0.0, stride)
		else:
			db += float(LAND_DB.get(key, 0.0))
		super._play(key, voice, point, db, pitch)

var _buses: Array[StringName] = []

func cue_trim_db(group: StringName) -> float:
	if group.begins_with("rifle_") and group.ends_with("_fire_select"):
		return -2.0
	return CUE_TRIM_DB.get(group, 0.0)

func _ready() -> void:
	for layer in Layer.size():
		var bus := StringName("MechanicLab_%d_%d" % [get_instance_id(), layer])
		AudioServer.add_bus()
		var index := AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(index, bus)
		AudioServer.set_bus_send(index, &"Master" if layer == Layer.MASTER else _buses[Layer.MASTER])
		if layer == Layer.SURFACE:
			# Soften the repeated grass hiss without dulling warning sounds.
			var eq := AudioEffectHighShelfFilter.new()
			eq.cutoff_hz = 3500.0
			eq.gain = db_to_linear(-2.5)
			eq.resonance = 0.5
			AudioServer.add_bus_effect(index, eq)
		_buses.append(bus)

func bus_name(layer: int) -> StringName:
	return _buses[layer]

func set_level(layer: int, percent: float) -> void:
	var index := AudioServer.get_bus_index(bus_name(layer))
	if index < 0:
		return
	if percent > 0.0:
		AudioServer.set_bus_volume_db(index, linear_to_db(percent * 0.01))
	AudioServer.set_bus_mute(index, percent <= 0.0)

func _exit_tree() -> void:
	for layer in range(_buses.size() - 1, -1, -1):
		var index := AudioServer.get_bus_index(_buses[layer])
		if index >= 0:
			AudioServer.remove_bus(index)
	_buses.clear()
