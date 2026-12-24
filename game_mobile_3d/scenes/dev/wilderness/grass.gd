extends "res://scenes/dev/greyford_v2/cover.gd"
## ForestA1 cards, wind and the Evergreen reaction field remain shared.
## Lower the tall shoots near the path for the eye-level camera.
func _scatter(x:float,z:float,h:float,tall:bool)->void:
	var verge:=smoothstep(.85,3.45,town.track(x,z))
	var drift:=sin(.43*x+.8*sin(z*.52))*cos(.54*z)
	var blade:=clampf(h*.89+.053*drift,.153,.371)
	var keep_tall:=tall and drift>.24 and verge>.95 and Vector2(x,z).length()>17.
	super._scatter(x,z,blade*(.65+.35*verge),keep_tall)
