extends RefCounted
## X east, Z south, metres. Shared by the terrain, road builder, buildings and Tab map.
const RIM := [
	Vector2(100,-17),Vector2(104,-39),Vector2(114,-55),Vector2(144,-58),
	Vector2(169,-54),Vector2(198,-57),Vector2(225,-52),Vector2(243,-43),
	Vector2(249,-26),Vector2(252,-12),Vector2(254,4),Vector2(248,26),
	Vector2(235,43),Vector2(211,49),Vector2(189,47),Vector2(166,55),
	Vector2(143,51),Vector2(120,55),Vector2(106,48),Vector2(102,30),Vector2(106,16)]
const HIGHWAY := [Vector2(62,-1),Vector2(73,-3),Vector2(85,-6),Vector2(98,-5),Vector2(112,0),Vector2(130,0),Vector2(180,0),Vector2(214,0),Vector2(238,-3),Vector2(246,-9)]
const TRAIL := [Vector2(54,29),Vector2(65,28),Vector2(77,32),Vector2(90,37),Vector2(105,38),Vector2(119,36),Vector2(141,36),Vector2(180,36),Vector2(209,33),Vector2(233,30),Vector2(239,20),Vector2(238,-3)]
const CROSS := [Vector2(176,-49),Vector2(180,-31),Vector2(180,0),Vector2(180,36),Vector2(176,44)]
const UPPER := [Vector2(112,-36),Vector2(133,-39),Vector2(155,-38),Vector2(180,-39),Vector2(208,-35),Vector2(235,-29),Vector2(239,-16),Vector2(238,-3)]
const LINK := [Vector2(136,-39),Vector2(134,-17),Vector2(130,0)]
const LANE := [Vector2(143,0),Vector2(143,36)]
const ROADS := [HIGHWAY,TRAIL,CROSS,UPPER,LINK,LANE]
const WIDTHS := [7.2,5.,6.8,4.6,4.,4.]
const ARRIVAL := Vector3(133.,.03,1.)
const CENTER := Vector3(85.,0.,0.)
# Building name, footprint, style, facade colour, roof colour, entrance faces north.
const LOTS := [
	["Hollow Market",Rect2(142,-33,28,13),"market","dbbc85","7e7976",false],
	["Pine Fuel",Rect2(121,20,17,9),"fuel","eee2c4","3557a9",true],
	["East Garage",Rect2(114,-23,14,10),"garage","d9d3bd","ab4034",false],
	["Pine Chapel",Rect2(118,-48,10,19),"chapel","98513b","454349",false],
	["Valley Motel",Rect2(148,19,24,10),"motel","c69361","724d39",true],
	["June Diner",Rect2(189,-21,15,9),"diner","efdab3","ae3734",false],
	["Pine Supply",Rect2(209,-22,14,12),"store","a85236","523e3a",false],
	["Post Office",Rect2(227,-21,8,11),"post","dac192","535663",false],
	["Birch",Rect2(188,10,11,8),"home","bf966c","994034",true],
	["Maple",Rect2(207,12,11,8),"home","94a99b","71503c",true],
	["Hickory",Rect2(226,10,11,8),"home","bf704e","455060",true],
	["Laurel",Rect2(189,-49,11,8),"home","dbc9a1","695044",false],
	["Cedar",Rect2(210,-47,12,8),"home","859192","484450",false]]
const TREES := [Vector2(110,-30),Vector2(131,-26),Vector2(130,-49),Vector2(112,30),Vector2(139,15),Vector2(152,32),Vector2(186,24),Vector2(202,21),Vector2(221,10),Vector2(227,25),Vector2(220,-33),Vector2(204,-43),Vector2(195,-31),Vector2(165,-45),Vector2(144,-47),Vector2(121,46),Vector2(213,40),Vector2(163,45),Vector2(232,36),Vector2(243,12),Vector2(206,28),Vector2(185,-28),Vector2(236,-37),Vector2(110,20),Vector2(108,-12),Vector2(104,-15)]
const YARDS := [Rect2(136,-35,40,32),Rect2(111,-25,19,22),Rect2(112,3,29,28),Rect2(146,3,29,28),Rect2(185,-24,51,21),Rect2(116,-51,14,24)]
static func on_paving(p:Vector2)->bool:
	if p.x<62.:return false
	for a:Rect2 in YARDS:
		if a.grow(.38).has_point(p):return true
	for item in LOTS:
		var site:Rect2=item[1]
		if site.grow(1.1).has_point(p):return true
		if item[2]=="home" and absf(p.x-site.get_center().x)<1.2 and absf(p.y-site.get_center().y)<14.:return true
	for i in ROADS.size():
		var route:Array=ROADS[i]
		var width:float=WIDTHS[i]*.5+1.98
		if i==1 and p.x<104.:width=2.
		for j in range(1,route.size()):
			if Geometry2D.get_closest_point_to_segment(p,route[j-1],route[j]).distance_squared_to(p)<width*width:return true
	return false
