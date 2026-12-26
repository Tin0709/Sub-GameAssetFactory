extends "res://scenes/dev/architecture/creek/retail.gd"
## Shared lifecycle for independently lit, independently covered shops.
var aged:=false
var opened:=false
var plants:=preload("res://scenes/dev/architecture/creek/foliage.gd").new()
var cover:=preload("res://scenes/dev/architecture/creek/cover.gd").new()
var ambient:=preload("res://scenes/dev/architecture/creek/daylight.gd").new()

func _process(dt:float)->void:
	cover.advance(opened,dt)

func condition(value:bool)->void:
	aged=value
	for key in ["wear","story","greenery"]:
		if layers.has(key):layers[key].visible=value
	layers.fresh.visible=not value
	layers.reserve.visible=not value
	for lamp in lamps:lamp.visible=not value
	mat.set_shader_parameter("power",not value)

func open_roof(value:bool)->void:
	if opened==value:return
	opened=value
	for key in ["goods","reserve"]:
		for batch in layers[key].get_children():batch.visibility_range_end=0. if value else 68.
