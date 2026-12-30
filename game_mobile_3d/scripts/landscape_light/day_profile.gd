extends Resource
## Art-directed daylight, independent of a captured scene or editor state.
## Biome presets can override these properties or the existing climate resource.
@export var schema_version := 1
@export var climate: Resource
@export_group("Surface light")
@export_range(0.,2.,.01) var key_gain := 1.
@export_range(0.,2.,.01) var skylight_gain := 1.
@export_range(0.,1.,.01) var room_skylight := .52
@export_range(0.,2.,.01) var exposure := 1.
@export var moon := Color("b9d6ff")
@export var night_fill := Color("638eff")
@export var lantern := Color("ffc183")
@export_range(1.,15.) var lantern_range := 7.5
@export_range(0.,2.,.01) var lantern_energy := .69
@export_range(0.,1.,.01) var contact_floor := .31
@export_range(0.,1.,.01) var lamp_shadow_strength := .65
@export_range(0.,2.,.01) var lamp_warmth := .65
@export_group("Air")
@export var night_air := Color("476797")
@export_range(0.,2.,.01) var haze := 1.
@export_range(0.,1.,.01) var interior_haze := .08
@export_range(1.,60.,.5) var depth_falloff := 24.
@export_group("Camera and cost")
@export_range(1.,100.,.5) var minimum_shadow_distance := 29.
@export_range(1.,250.,.5) var maximum_shadow_distance := 84.
@export_range(0.,10.,.25) var receiver_margin := 1.5
@export_range(.5,.99,.01) var fade_start := .8
@export_enum("Economy", "Standard", "Fine") var quality := 1
@export_range(0.,2.,.01) var shadow_softness := 1.
@export_range(0.,1.,.01) var bloom := .28

const Palette = preload("res://scripts/world_map_showcase_palette.gd")
var _base := Palette.new()

## Separate illumination from colour and from the lamp's handoff. No assumption
## about the capture time of the reference pair. Keep midnight continuous.
func sample(minutes: float, indoors := 0.) -> Dictionary:
	var h := fposmod(minutes / 60., 24.) if is_finite(minutes) else 12.
	var p := _base.sample(h, {}, true)
	var room := clampf(indoors, 0., 1.)
	var night := smoothstep(17.65, 19.96, h) + 1. - smoothstep(4.92, 6.95, h)
	var noon := smoothstep(6., 10.7, h) * (1. - smoothstep(13.1, 18.4, h))
	var sun := smoothstep(5.4, 7.93, h) * (1. - smoothstep(17., 19.37, h))
	var lamp_hour := h
	if climate and climate.has_method("lantern_sample_hour"):
		lamp_hour = climate.lantern_sample_hour(h, 1.)
	p.lamp = smoothstep(17.8,19.6,lamp_hour) + 1. - smoothstep(4.89,6.7,lamp_hour)
	p.key = Color(p.key).lerp(Color("fffce0"), noon * .72).lerp(moon, night)
	p.energy = lerpf(.05, 2.02, sun) * key_gain
	p.ambient = Color(p.ambient).lerp(Color("75acff"), noon).lerp(night_fill, night)
	p.ambient_energy = lerpf(.095, .234, 1. - night) * skylight_gain * lerpf(1.,room_skylight,room)
	p.fog = Color(p.fog).lerp(night_air,night)
	p.air = haze * lerpf(1.,interior_haze,room)
	p.night = night
	p.exposure *= exposure
	return p
