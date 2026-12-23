extends Node
## Three original, short mono cues. Synthesise once, then vary pitch per swing.
const RATE := 24000
var wind := AudioStreamPlayer.new()
var knock := AudioStreamPlayer.new()
var ring := AudioStreamPlayer.new()

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 81291
	var gust := PackedFloat32Array()
	var wood := PackedFloat32Array()
	var steel := PackedFloat32Array()
	var low := 0.
	var high := 0.
	var band := 0.
	for i in int(.38*RATE):
		var t := float(i)/RATE
		var n := rng.randf_range(-1.,1.)
		var env := smoothstep(0.,.074,t)*(1.-smoothstep(.078,.249,t))
		low += .043*(n-low)
		high += (.16+env*.32)*(n-high)
		band += .18*(high-low-band)
		gust.append(env*(1.23*band+.28*(high-low)+.074*sin(TAU*(304.-394.*t)*t)))
		var thump := .44*sin(TAU*(96.*t+.95*(1.-exp(-65.*t))))*exp(-20.*t)
		var crack := (.36*sin(TAU*447.*t)+.21*sin(TAU*873.*t)+n*.58)*exp(-69.*t)
		wood.append(tanh(1.43*(thump+crack+.19*sin(TAU*193.*t)*exp(-28.*t))))
		steel.append((.29*sin(TAU*1891.*t)+.18*sin(TAU*3034.*t)+.11*sin(TAU*3760.*t))*exp(-14.*t))
	_voice(wind,gust)
	_voice(knock,wood)
	_voice(ring,steel)

func _voice(player: AudioStreamPlayer, samples: PackedFloat32Array) -> void:
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	var bytes := PackedByteArray()
	bytes.resize(samples.size()*2)
	for i in samples.size():
		var tail := minf(1.,(samples.size()-i)/180.)
		bytes.encode_s16(i*2,roundi(32000.*clampf(samples[i]*tail,-1.,1.)))
	wave.data = bytes
	player.stream = wave
	add_child(player)

func swing(which: int) -> void:
	wind.pitch_scale = [1.,1.13,.81,1.22][which]
	wind.volume_db = -8. if which<2 else -5.
	wind.play()

func impact(which: int) -> void:
	knock.pitch_scale = [1.02,1.14,.81,.73][which]
	knock.volume_db = -6. if which<2 else -3.
	knock.play()
	ring.pitch_scale = [1.,1.08,.91,.84][which]
	ring.volume_db = -15. if which<2 else -12.
	ring.play()

func reset() -> void:
	for player in [wind,knock,ring]:
		player.stop()

func _exit_tree() -> void:
	reset()
	for player in [wind,knock,ring]:
		player.stream = null
