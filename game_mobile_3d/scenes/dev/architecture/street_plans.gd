extends "res://scenes/dev/architecture/street_kit.gd"
const TITLES:=["A    Mill Crossing","B    Chapel Row","C    Sycamore Fork"]
# Each route has its own street viewpoint and a playable starting point.
const FOOT:=[Vector2(-19,6),Vector2(-25,-4.7),Vector2(-12,8)]
const EYE:=[Vector2(6,25),Vector2(16,5.7),Vector2(-44,22)]
const LOOK:=[Vector2(-14,-5),Vector2(-55,0),Vector2(-7,6)]
const CENTER:=[Vector2(-4,5),Vector2(-12,0),Vector2(-2,6)]
const ORBIT:=[.68,.85,.56]
const SIZE:=[64.,59.,72.]
const HOMES:=["d6ba89","d6d0b7","9aaba3","ba8160","e2cfa9","9b5945"]
const SHINGLES:=["635047","4d5050","654339","88453c","484a52","645346"]

func build(index:int)->void:
	start(427+index)
	match index:
		0:crossing()
		1:row()
		2:fork()
	woodland()

func house(x,z,angle,k:int)->void:
	mass(x,z,10+k%3,9+k%4,6. if k%3==1 else 3.5,angle,"house",HOMES[k%6],SHINGLES[k%6],k%3)

func shops(x,z,angle,count:int)->void:
	var axis:=Vector2.from_angle(-deg_to_rad(angle))
	var base:=Vector2(x,z)
	for i in count:
		var p:=base+axis*(i-(count-1)*.5)*10.
		mass(p.x,p.y,9.95,14.,[7.6,4.7,8.3,7.,5.][i],angle,"shop",[BRICK,"c1976f","af6d4e","936155","d5ba8c"][i],[TEAL,RUST,"62473b","ba893f",TEAL][i],i%2)

func fuel(x,z,a)->void:
	mass(x,z,17,10,4.5,a,"gas","e4d9bd","355780")
	var p:=Vector2(x,z)+Vector2.DOWN.rotated(-deg_to_rad(a))*14.
	pumps(p.x,p.y,a)

func crossing()->void:
	# Two competing corners and an open forecourt; service loop behind the grocery.
	road(-115,16,3,16)
	road(3,16,15,16,8.5,"main",false)
	road(15,16,115,16)
	road(9,-116,9,116,7.5,"side")
	road(-77,16,-77,-53,6,"side")
	road(-77,-53,9,-53,5,"lane")
	road(9,-44,73,-44,6,"side")
	road(72,-44,72,16,6,"side")
	road(9,58,99,58,6,"side")
	road(-100,71,-50,65,6,"side")
	road(-50,65,9,65,6,"side")
	lot(-30,-15,65,55)
	mass(-27,-18,38,23,5.7,0,"market","d2b581","9d3e31",1)
	parking(-26,6,13)
	parking(-54,-13,9,90.)
	lot(-29,-40,43,24)
	lot(36,-8,45,43)
	fuel(33,-15,0)
	parking(52,-8,6,90.)
	lot(37,-32,42,19)
	mass(37,-32,21,12,5.,180,"garage","c1b69e",TEAL)
	lot(-29,39,69,32)
	shops(-35,34,180,4)
	mass(-4,38,12,21,5,90,"shop",BRICK,"784b40")
	lot(34,36,40,30)
	mass(35,37,19,11,4.5,180,"diner","efd4a6",RUST)
	parking(20,36,5,90.)
	road(-60,46,9,46,4,"lane")
	mass(-62,-43,12,17,6.5,90,"chapel","d1bd98",SLATE)
	for i in 4:
		house(-56+i*18,-68-i%2*5,0,i)
		house(-69+i*20,82-i%2*3,180,i+2)
		house(23+i*19,74+i%2*4,180,i+4)
	for i in 3:
		house(85,-32+18*i,-90,i+1)
		house(27+i*20,-63+i%2*4,0,i+3)
	house(-87,34,180,4)
	house(-68,38,180,3)
	house(70,34,180,4)
	poles([Vector2(-91,10.5),Vector2(-61,10.5),Vector2(-32,10.5),Vector2(2,10.5),Vector2(30,10.5),Vector2(61,10.5),Vector2(92,10.5)])
	poles([Vector2(3,-74),Vector2(3,-48),Vector2(3,-19),Vector2(3,10.5),Vector2(3,34),Vector2(3,60),Vector2(3,89)])

func row()->void:
	# A short enclosed shopping street terminating on the chapel. Offset side streets.
	road(-60,1,-20,1)
	road(-20,1,-10,1,8.5,"main",false)
	road(-10,1,18,1)
	road(18,1,28,1,8.5,"main",false)
	road(28,1,65,1)
	road(65,1,115,-11)
	road(-60,-76,-60,63,7.,"side")
	road(-60,62,-85,108,7.,"side")
	road(-15,1,-15,107,7.,"side")
	road(23,-108,23,1,7.,"side")
	road(-60,-29,23,-29,4.6,"lane")
	road(-60,28,-15,28,4.5,"lane")
	road(-15,46,105,46,6.,"side")
	road(-60,-63,87,-63,6.,"side")
	lot(-19,-16,76,24)
	shops(-30,-14.,0,5)
	shops(7,-14.,0,2)
	lot(-36,16,37,22)
	shops(-37,16.,180,3)
	mass(-76,1,13,21,6.,90,"chapel","ede1b9",SLATE)
	lot(-73,2,23,34)
	lot(-18,-45,70,34)
	mass(-31,-44,34,21,5.4,0,"market","d1af74",TEAL)
	parking(5,-40,7,90.)
	parking(-23,-58,11)
	lot(53,-29,53,48)
	fuel(48,-26,0)
	mass(53,-44,22,13,5.,0,"garage","b9af98",RUST)
	parking(71,-24,8,90.)
	lot(12,23,45,33)
	mass(6,16,18,10,4.3,180,"diner",TRIM,"ab392b")
	parking(24,19,6,90.)
	parking(6,34,9)
	for i in 4:
		house(-79,-21-i*17,90,i)
		house(-47+i*19,-81+i%2*4,0,i+2)
		house(43+i*16,22+i%2*3,180,i+4)
		house(6+i*21,65-i%2*4,180,i+1)
	for i in 3:
		house(-76,25+16*i,90,i+3)
		house(-34,42+21*i,90,i+1)
	house(54,-79,0,0)
	house(76,-80,0,1)
	poles([Vector2(-85,6.1),Vector2(-56,6.1),Vector2(-22,6.1),Vector2(10,6.1),Vector2(37,6.1),Vector2(65,6.1),Vector2(96,-1.5)])
	poles([Vector2(18,-90),Vector2(18,-58),Vector2(18,-24),Vector2(18,6)])

func fork()->void:
	# Mill road bends up the valley. The old alignment follows the creek.
	road(-114,24,-41,24)
	road(-41,24,-25,24,8.5,"main",false)
	road(-25,24,116,24)
	road(-38,24,98,-58,7.5,"side")
	road(-46,-92,-46,24,6.5,"side")
	road(-46,-49,38,-49,5,"lane")
	road(38,-49,47,-27,5,"lane")
	road(60,-35,60,24,6,"side")
	road(-75,24,-75,84,6,"side")
	road(37,24,37,104,7.,"side")
	road(-75,84,103,84,6,"side")
	# Low banks and two bridge decks. Massing proxy, no water simulation.
	for i in range(-120,120,4):
		var z:=62.+roundf(3*sin(i*.084))
		patch(i+2,z,4,15,"a19b75",-.095)
		patch(i+2,z,4,11,"497475",-.082)
		reserve(i+2,z,4,16,0.)
		if absf(i+2-37)>6 and absf(i+2+75)>6:wall(i+2,1,z,4,3,10.)
	for x in [-75,37]:
		for s in [-1,1]:
			box(x+4*s,.48,62,.4,1,23,PAVING)
			wall(x+4*s,.5,62,.4,1,23)
	lot(-14,-21,51,40,31.)
	mass(-14,-20,34,20,5.6,31,"market","ddc391",RUST)
	parking(-7,-7,10,31.)
	lot(47,1,24,38)
	fuel(46,-7,0)
	lot(79,2,30,37)
	mass(79,-3,23,15,5.,0,"garage","c5b292",TEAL)
	lot(-68,1,35,36)
	mass(-65,5,18,11,4.4,180,"diner",TRIM,RUST)
	parking(-63,15,7)
	lot(-40,41,56,24)
	shops(-38,39,180,4)
	parking(-63,42,5,90.)
	mass(12,40,11,17,6.,180,"chapel","dec798",SLATE)
	for i in 4:
		house(-31+i*19,-66-i%2*4,0,i)
		house(-60+i*22,96,180,i+4)
		house(-63-i%2*4,-28-17*i,90,i+3)
	for i in 3:
		house(53+17*i,41,180,i+1)
		house(19+15*i,-31-9*i,31,i+2)
	tree(-9,14,10)
	tree(5,11,8)
	tree(25,6,12)
	poles([Vector2(-87,29.25),Vector2(-58,29.25),Vector2(-27,29.25),Vector2(4,29.25),Vector2(31,29.25),Vector2(63,29.25),Vector2(92,29.25)])
	poles([Vector2(-41,19),Vector2(-17,5),Vector2(6,-9),Vector2(29,-23),Vector2(57,-40),Vector2(81,-54)])

