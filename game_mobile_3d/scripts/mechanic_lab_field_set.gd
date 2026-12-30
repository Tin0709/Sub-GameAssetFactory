extends RefCounted
## Verified private mod data. No media or game archive goes into the project.
const Source := preload("res://scripts/mechanic_lab_weapon_source.gd")
const Reflections := preload("res://scripts/mechanic_lab_early_reflections.gd")
const HASH := "c2d0428f391a24a01c4b12fd2b7566115252c3605e21dfa5abe26274ec461a5b"
const SOUND_PREFIX := "rifle_"
# Local, level-matched renders of the existing cues. Trim splits the difference
# between single and repeated playback in the PESTBOUND B listening test.
const SHOT_MIX := {
	"Flint": {
		"onset": "570dd9d849c542251c2bb39276c0624b5ef0d3738de2edb2d8a266430cd9be0c",
		"space": "379f11a14c34b2dd9347efe8eaf44575d1ad1d71708a86ea33cae00f442f3a89",
		"trim_db": 4.0,
		# Space out coincident onsets only when the mixer falls behind.
		"burst_pad": 0.066,
	},
	"Birch": {
		"onset": "fb9532b4490c35bb75a4473aa755dbf91e87c1fc96d089f09322ea50da4d5736",
		"space": "590d4a406aa62c7633471bc454334a327523bd46a9361475ae5828c65229fb7d",
		"trim_db": 4.0,
		"burst_pad": 0.066,
	},
	"Copper": {
		"sha256": "ebbf7808795c0e022565716c94a061dde31daa6776abaad4dc16c5302e2985ba",
		"onset": "51a27a1031de14fb21b9d2f529a19d55bd48831eb5244f405fce1298612243d5",
		"space": "729659e880e2fb2afff877dcf63414254386666fe55ba7149f7ea52b15121379",
		"trim_db": 4.0,
	},
	"Moss": {
		"sha256": "2b58d91be573cf7eed6c6d9ed408146bf65239f78b133aa5383314b775744a9f",
		"onset": "4fd1979fce7e5372893b31ca0035ea48de4e5829711d6d2d39ef4f1ead0026ae",
		"space": "6c289cdbb361cdd19676e2f875bf94eee10efa0671f0cc7d236ed281eacf12bc",
		"trim_db": 3.5,
	},
	"Slate": {
		"onset": "5c7a1c43324f8a15a2e78ec3fad231cf764a19497f4c3cb15531753a4f53105d",
		"space": "36f125ee6475698b7e3980e2c12805ec1a68db0005d603761abc95bc992b1ebd",
		"trim_db": 5.5,
		# Two 30 ms gaps leave room for the next auto shot after a hitch.
		"burst_pad": 0.060,
	},
}
# Room for three launches submitted before the next mixer block. The
# ordinary shot seeks straight to the original sample on all three stems.
const BURST_PAD := 0.042

static func _prepare_burst(head: AudioStreamWAV, space: AudioStreamWAV, pad := BURST_PAD) -> void:
	var layers: Array[AudioStreamWAV] = [head, space]
	if head.has_meta(&"lab_wall_pulse"):
		layers.append(head.get_meta(&"lab_wall_pulse"))
	for layer in layers:
		if layer.format != AudioStreamWAV.FORMAT_16_BITS:
			return
	for layer in layers:
		var padded := PackedByteArray()
		padded.resize(roundi(layer.mix_rate * pad) * (4 if layer.stereo else 2))
		padded.fill(0)
		padded.append_array(layer.data)
		layer.data = padded
	# Godot converts the seek to float32, then truncates to a source
	# frame. Nudge just inside the first frame after the silent prefix.
	head.set_meta(&"lab_burst_pad", pad + 1e-8)

var profiles: Dictionary
var _folder: String
var _streams := {}

func load_catalog(folder: String) -> bool:
	var path := Source.verified_path(folder, "field_set.json", HASH)
	if path.is_empty():
		return false
	_folder = folder
	profiles = JSON.parse_string(FileAccess.get_file_as_string(path)).profiles
	return true

static func sound_group(label: String, cue: String) -> StringName:
	return StringName(SOUND_PREFIX + label + "_" + cue)

func _shot_mix(label: String) -> AudioStreamWAV:
	if not SHOT_MIX.has(label):
		return null
	var mix: Dictionary = SHOT_MIX[label]
	var base := "PESTBOUND B/" + label
	# Complementary stems share sample zero and have a baked crossfade.
	# A partial installation must never play the short onset by itself.
	var head := Source.verified_path(_folder, base + " Onset.wav", mix.onset)
	var tail := Source.verified_path(_folder, base + " Space.wav", mix.space)
	var stream: AudioStreamWAV
	if not head.is_empty() and not tail.is_empty():
		var space := AudioStreamWAV.load_from_file(tail)
		if space != null:
			stream = AudioStreamWAV.load_from_file(head)
			if stream != null:
				# Slate fires faster in auto, Moss in burst. Release the old
				# reflection before a third shot reuses its voice in either mode.
				var bpm := maxf(profiles[label].rpm, profiles[label].get("burst", {}).get("bpm", 0.0))
				if bpm > 0.0:
					space.set_meta(&"lab_release_seconds", minf(0.070, 0.75 * 60.0 / bpm))
				stream.set_meta(&"lab_space", space)
				Reflections.prepare(stream)
				_prepare_burst(stream, space, mix.get("burst_pad", BURST_PAD))
	# Only older mixes have a combined WAV. Others fall back to the verified Ogg.
	if stream == null and mix.has("sha256"):
		var file := Source.verified_path(_folder, base + ".wav", mix.sha256)
		if not file.is_empty():
			stream = AudioStreamWAV.load_from_file(file)
	if stream != null:
		stream.set_meta(&"lab_trim_db", mix.trim_db)
	return stream

func load_sounds(label: String, audio) -> bool:
	var bank := {}
	prepare_sounds(label, bank)
	if bank.is_empty():
		return false
	audio._groups.merge(bank, true)
	return true

# Called by one equip at a time. Only publish a complete verified bank.
func prepare_sounds(label: String, bank: Dictionary) -> void:
	var groups := {}
	for key: String in profiles[label].sounds:
		var record: Array = profiles[label].sounds[key]
		var digest: String = record[1]
		if not _streams.has(digest):
			var file := Source.verified_path(_folder, record[0], digest)
			if file.is_empty():
				return
			var mix := _shot_mix(label) if key == "shoot" else null
			if mix != null:
				_streams[digest] = mix
			else:
				var stream := AudioStreamOggVorbis.load_from_file(file)
				if stream == null:
					return
				stream.loop = false
				if key == "shoot":
					Reflections.prepare_combined(stream)
				_streams[digest] = stream
		groups[sound_group(label, key)] = [_streams[digest]]
	bank.merge(groups)

static func _append_events(events: Array, cues: Array, start: float, duration: float) -> void:
	for cue: Array in cues:
		events.append([start + float(cue[0]) * duration, cue[1]])

## The HUD changes at feed time. The remaining animation still owns the action.
static func reload_plan(stats: Dictionary, ammo: int) -> Dictionary:
	var events := []
	var feeds := []
	var duration := 0.0
	if stats.has("incremental"):
		var step: Dictionary = stats.incremental
		var missing := int(stats.capacity) - ammo
		duration = step.intro if ammo > 0 else step.intro_empty
		var intro := "reload_intro" if ammo > 0 else "reload_intro_empty"
		_append_events(events, stats.sequences[intro], 0.0, duration)
		if ammo == 0:
			feeds.append([step.intro_empty_feed, 1])
			missing -= 1
		for i in missing:
			_append_events(events, stats.sequences.reload_loop, duration, step.loop)
			feeds.append([duration + step.loop_feed, int(stats.capacity) - missing + i + 1])
			duration += step.loop
		_append_events(events, stats.sequences.reload_end, duration, step.ending)
		duration += step.ending
	else:
		var kind := "empty" if ammo == 0 else "tactical"
		var timing: Dictionary = stats.mag[kind]
		duration = timing.cooldown
		feeds.append([timing.feed, int(stats.capacity)])
		_append_events(events, stats.sequences["reload_" + kind], 0.0, duration)
	return {"events": events, "feeds": feeds, "duration": duration}

static func damage_at(stats: Dictionary, distance: float) -> float:
	for band: Dictionary in stats.falloff:
		if band.distance is String or distance <= float(band.distance):
			return band.damage
	return stats.damage

## A reproducible game-space pattern avoids consuming the AI or ragdoll RNG.
## Multi-sample attacks distribute the listed total damage across the fan.
static func direction(base: Vector3, spread: float, shot: int, index: int, count: int) -> Vector3:
	var radius := sqrt(float(index) / float(count - 1)) if count > 1 else sqrt(fposmod(shot * 0.754877666, 1.0))
	var phase := (shot + index) * 2.39996323
	var side := base.cross(Vector3.UP).normalized()
	var offset := side * cos(phase) + side.cross(base) * sin(phase)
	return (base + offset * (radius * tan(deg_to_rad(spread)))).normalized()
