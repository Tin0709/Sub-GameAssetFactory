extends RefCounted
## Local cloth Foley. Each 400 ms slot contains fabric, strap and a soft contact.
const Source := preload("res://scripts/mechanic_lab_weapon_source.gd")
const Mix := preload("res://scripts/mechanic_lab_audio_mix.gd")
const HASH := "43953bc0254d43391f7cd2a85b50f2bab46a5e07efc7e7625f99134cb5352473"
const SLOT_BYTES := 9600 * 2
const BRUSH_REARM_SECONDS := 0.08
const PITCH := [1.0, 0.96, 1.035, 0.985, 1.02]
enum Cue { BRUSH_A, BRUSH_B, SWAY_A, SWAY_B, LIFT, SETTLE }

var _clips: Array[AudioStreamWAV] = []
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _variation := 0
var _cooldown := 0.0
var _rest_time := BRUSH_REARM_SECONDS
var _air_time := 0.0
var _enabled := false

func setup(owner: Node, folder: String, mix: Mix) -> void:
	var path := Source.verified_path(folder, "MechanicLab/natural_duffel_v1.wav", HASH)
	if path.is_empty():
		return
	var bank := AudioStreamWAV.load_from_file(path)
	if bank == null:
		return
	var pcm := bank.data
	if pcm.size() != Cue.size() * SLOT_BYTES:
		return
	for i in Cue.size():
		var clip := AudioStreamWAV.new()
		clip.mix_rate = bank.mix_rate
		clip.format = bank.format
		clip.data = pcm.slice(i * SLOT_BYTES, (i + 1) * SLOT_BYTES)
		_clips.append(clip)
	# Worn locally at the listener. Do not borrow any terrain or combat voices.
	for i in 2:
		var voice := AudioStreamPlayer.new()
		voice.bus = mix.bus_name(Mix.Layer.SURFACE)
		owner.add_child(voice)
		_voices.append(voice)

func reset() -> void:
	for voice in _voices:
		voice.stop()
	_enabled = false
	_rest_time = BRUSH_REARM_SECONDS
	_cooldown = 0.0
	_air_time = 0.0

func _play(index: int, db: float) -> void:
	var voice := _voices[_next]
	_next = 1 - _next
	voice.stream = _clips[index]
	# Keep the close fabric layer behind the quieter strides and landings.
	voice.volume_db = db - 3.5
	voice.pitch_scale = PITCH[_variation]
	_variation = (_variation + 1) % PITCH.size()
	voice.play()
	_cooldown = 0.19

func update(enabled: bool, dt: float, phase: float, previous: float, moving: bool,
		running: bool, grounded: bool, rising: bool) -> void:
	if not enabled or _clips.is_empty():
		if _enabled:
			reset()
		return
	_enabled = true
	if dt <= 0.0:
		return
	_cooldown -= dt
	if not grounded:
		if _air_time == 0.0 and rising:
			_play(Cue.LIFT, -31.0)
		_air_time += dt
		_rest_time = BRUSH_REARM_SECONDS
		return
	if _air_time > 0.10:
		_play(Cue.SETTLE, -28.0)
	_air_time = 0.0
	# Silence a blocked step immediately. A momentary collision stall within
	# a stride must not retrigger the first brush when motion resumes.
	if not moving:
		_rest_time = minf(_rest_time + dt, BRUSH_REARM_SECONDS)
		return
	var starting := _rest_time >= BRUSH_REARM_SECONDS
	_rest_time = 0.0
	if _cooldown > 0.0:
		return
	# Precede the two fast sweeps near frames 3 and 15 of the 30-frame stride.
	# Walking only needs the outward brush. Ignore phase resets on clip changes.
	var advance := fposmod(phase - previous, 1.0)
	var lead := 0.93 if running else 0.99
	var outward := advance < 0.35 and fposmod(phase - lead, 1.0) < advance
	var returning := advance < 0.35 and fposmod(phase - 0.35, 1.0) < advance
	# The close cloth layer bypasses 3D attenuation. Running needs less gain
	# per accent because both swings play in each cycle.
	if starting:
		_play(Cue.BRUSH_A, -31.0)
	elif running and (outward or returning):
		_play(Cue.SWAY_A if outward else Cue.SWAY_B, -32.5 if outward else -34.5)
	elif outward:
		_play(Cue.BRUSH_A if _variation % 2 == 0 else Cue.BRUSH_B, -31.0)
