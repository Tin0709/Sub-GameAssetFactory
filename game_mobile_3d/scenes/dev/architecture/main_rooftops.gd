extends RefCounted
## Fixed services on the three Main Street roofs. All fittings belong to the
## tenant's existing roof batch, including their contact stamps and shadows.
const Kit=preload("creek/kit.gd")
const DECK:=3.58

static func build(shop)->void:
	var saved:Transform3D=shop.frame
	match shop.tenant:
		0:
			# Miller's original boiler flue survives beside a newer package unit.
			shop.at(3.78,DECK,-3.41)
			shop.box(0,.04,0,1.14,.08,.94,Kit.IRON,Kit.METAL)
			shop.box(0,.62,0,.84,1.08,.64,"8d4936",Kit.BRICK)
			shop.box(0,1.24,0,1.02,.16,.82,"bea887",Kit.STONE,.022)
			shop.box(0,1.41,0,.45,.18,.41,"a65b3d",Kit.BRICK)
			shop.box(0,1.54,0,.55,.08,.51,Kit.IRON,Kit.METAL)
			shop.at(.78,DECK,-1.52)
			_package(shop,"aca28c")
			# Closed hatch above the clear part of the stockroom aisle.
			shop.at(-2.83,DECK,-4.99)
			shop.box(0,.035,0,1.39,.07,1.67,"363837",Kit.TAR)
			shop.box(0,.165,0,1.03,.19,1.31,Kit.IRON,Kit.METAL)
			shop.box(0,.32,0,1.17,.12,1.45,"90948b",Kit.METAL,.018)
			for z in [-.43,.43]:
				shop.box(-.48,.412,z,.17,.064,.18,Kit.IRON,Kit.METAL)
			shop.box(.585,.18,0,.14,.16,.18,"685342",Kit.METAL)
		1:
			# The pharmacy's wider cooling cabinet has two discharge grilles.
			shop.at(-1.03,DECK,-3.73)
			_package(shop,"bbc1b8",true)
			shop.at(2.87,DECK,-1.44)
			shop.box(0,.04,0,1.02,.08,1.02,Kit.IRON,Kit.METAL)
			shop.box(0,.25,0,.61,.34,.61,Kit.SILVER,Kit.METAL)
			shop.box(0,.515,0,.54,.19,.54,Kit.INK,Kit.RIB)
			shop.box(0,.68,0,.92,.14,.92,"c1c7bb",Kit.METAL,.022)
		2:
			# Moonlight's refit reuses a supply opening further down the roof.
			shop.at(1.72,DECK,-3.58,-90)
			_package(shop,"8b9697")
			# Local +X is now towards the sign. The trunk meets the flat end
			# of the cabinet at .93 and bears on a flashed drop at 3.15.
			shop.box(2.04,.51,0,2.22,.44,.74,"97a3a4",Kit.METAL)
			shop.box(3.58,.51,0,.86,.44,.8,Kit.SILVER,Kit.METAL)
			shop.box(3.58,.18,0,.76,.22,.72,Kit.IRON,Kit.METAL)
			shop.box(3.58,.035,0,1.18,.07,1.12,"313637",Kit.TAR)
			shop.at(-2.6,DECK,-4.26)
			shop.box(0,.03,0,1.36,.06,1.71,"393d3b",Kit.TAR)
	shop.frame=saved

static func _package(shop,paint:String,twin:=false)->void:
	var width:=2.92 if twin else 1.86
	shop.box(0,.03,0,width+.3,.06,1.66,"343836",Kit.TAR)
	shop.box(0,.13,0,width-.14,.14,1.18,Kit.IRON,Kit.METAL)
	shop.box(0,.54,0,width,.68,1.4,paint,Kit.METAL,.032)
	shop.box(0,.94,0,width+.12,.12,1.52,"c8c8b9",Kit.METAL,.02)
	# One ribbed panel per coil. Keep the printed service face on the front.
	shop.box(0,.54,-.73,width-.23,.47,.06,Kit.IRON,Kit.RIB)
	shop.box(0,.54,.73,1.46,.52,.06,paint,shop.ink(56,Kit.METAL))
	for x in ([-.65,.65] if twin else [0.]):
		shop.box(x,1.05,0,1.1,.1,1.1,Kit.IRON,Kit.METAL)
		shop.box(x,1.126,0,.94,.052,.94,"303a3c",Kit.RIB)
		shop.box(x,1.182,0,.29,.06,.29,"829091",Kit.METAL)
