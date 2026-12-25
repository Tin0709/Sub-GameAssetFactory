extends "res://scenes/dev/architecture/creek/kit.gd"

func pallet(x,y,z)->void:
	for i in [-1,0,1]:box(x+i*.54,y+.06,z,.14,.12,1.21,OAK,WOOD)
	for i in 6:box(x,y+.14,z-.51+i*.207,1.31,.064,.17,"bc9060",WOOD,.008)

func interior()->void:
	layer="goods"
	box(0,1,0,1,2,1,RED)
func age()->void:
	pass
