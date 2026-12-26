extends RefCounted
## Local vehicle rig. Axles are measured from the body centre, not the bumper.
const PAINT="be3328"
const DARK="681f1d"
const STEEL="86959a"
const CHROME="d6d8ca"
const MILK="fff1c6"
const GLASS="2a4149"
const BLACK="222127"
const BRASS="efa63c"
const M=4

func wheel(k,axle,side):
	k.layer="wheels"
	var saved=k.frame
	k.frame=saved.translated_local(Vector3(side*1.064,.528,axle)).rotated_local(Vector3.BACK,-side*PI*.5)
	k.box(0,0,0,1.056,.4,1.056,BLACK,14)
	k.box(0,.206,0,.687,.056,.687,STEEL,M)
	k.box(0,.242,0,.54,.038,.54,DARK,M)
	k.box(0,.284,0,.302,.066,.302,CHROME,M)
	k.frame=saved
	k.layer="engine"

func build(k):
	k.layer="engine"
	k.at(-7.45,0.,1.718)
	var root=k.frame
	k.tag_item("engine1","ENGINE 1 · Xe bơm cứu hỏa","utility","bay-a","SFVFD-86","pumper.gd::build","Khoang 1")
	k.part_name="Khung & bánh xe"
	k.hit(0,1.275,0,2.574,2.55,8.61)
	k.box(0,.68,-.08,1.716,.51,8.196,BLACK,M)
	k.box(0,1.047,0,2.394,.25,7.99,DARK,M)
	for side in [-1,1]:
		for axle in [-2.486,2.09]:wheel(k,axle,side)
		for seg in [[-3.62,.97],[-.208,3.25],[3.39,1.312]]:
			k.box(1.061*side,.885,seg[0],.344,.561,seg[1],PAINT,M)
			k.box(1.119*side,.582,seg[0],.365,.106,seg[1]-.04,STEEL,M)
		for axle in [-2.486,2.09]:k.box(1.177*side,1.136,axle,.276,.137,1.436,CHROME,M,.021)
	k.part_name="Cabin"
	k.box(0,1.494,2.713,2.464,.709,2.775,PAINT,M,.044)
	k.box(0,1.901,2.713,2.47,.149,2.777,MILK,M)
	k.box(0,2.382,2.713,2.413,.824,2.743,GLASS,M)
	k.box(0,2.847,2.713,2.539,.183,2.843,MILK,M,.042)
	k.box(0,2.382,4.102,.078,.831,.082,PAINT,M)
	for side in [-1,1]:
		k.box(side*.581,2.383,4.094,1.076,.76,.044,GLASS,k.ink(64,M))
		for z in [1.41,2.466,4.036]:k.box(side*1.17,2.38,z,.142,.837,.139,PAINT,M)
		k.box(side*1.34,2.238,3.769,.302,.046,.077,STEEL,M)
		k.box(side*1.481,2.36,3.764,.09,.346,.171,CHROME,M,.028)
		k.frame=root.rotated_local(Vector3.UP,side*PI*.5)
		k.box(-side*3.256,1.496,1.236,.508,.517,.036,PAINT,k.ink(60,M))
		for joint in [2.464,3.985]:k.box(-side*joint,1.519,1.235,.029,.602,.012,DARK,M)
		k.box(-side*3.23,1.217,1.238,1.518,.037,.019,DARK,M)
		k.box(-side*2.601,1.757,1.249,.17,.058,.049,CHROME,M)
		k.word("SFVFD",-side*1.851,1.57,1.242,.027,MILK,0.)
		k.frame=root
	k.box(0,2.986,2.995,2.022,.095,.356,BLACK,M)
	for i in 5:k.box((i-2)*.393,3.115,2.995,.387,.174,.33,"ed3425" if i!=2 else MILK,15,.026,.078)
	k.part_name="Đầu xe"
	k.box(0,1.189,4.119,1.137,1.06,.161,CHROME,k.ink(62,M),.025)
	k.box(0,.578,4.208,2.639,.274,.376,CHROME,M,.034)
	k.box(0,1.822,4.125,1.054,.194,.056,DARK,M)
	k.word("ENGINE 1",0,1.823,4.16,.02,MILK,.092)
	for side in [-1,1]:
		k.box(side*.902,1.213,4.11,.553,.478,.119,BLACK,M)
		for x in [.786,1.021]:k.box(side*x,1.27,4.19,.201,.184,.062,MILK,15,.016,.18)
		k.box(side*.9,1.076,4.187,.407,.093,.05,BRASS,15)
		k.box(side*.807,.578,4.409,.185,.154,.084,DARK,M)
	k.part_name="Bơm và khoang thiết bị"
	k.box(0,1.71,.6,2.332,1.116,1.449,STEEL,M)
	k.box(0,1.706,-2.113,2.4,1.137,3.966,PAINT,M)
	for side in [-1,1]:
		k.frame=root.rotated_local(Vector3.UP,side*PI*.5)
		k.box(-.601*side,1.757,1.18,1.326,.931,.089,STEEL,k.ink(61,M))
		for j in 3:
			k.box(-side*(.182+.405*j),.929,1.243,.273,.284,.18,CHROME,M,.038)
			k.box(-side*(.182+.405*j),.929,1.35,.162,.166,.062,BLACK,M)
		for j in 3:k.box((.812+j*1.296)*side,1.723,1.207,1.252,1.055,.066,PAINT,k.ink(63,M))
		k.box(side*2.116,1.906,1.253,3.94,.135,.049,MILK,M)
		k.frame=root
		k.box(side*1.09,2.463,-2.104,.214,.401,3.98,PAINT,M)
		k.box(side*.986,1.608,-4.118,.266,.651,.097,BLACK,M)
		for y in [1.482,1.736]:k.box(side*.986,y,-4.186,.191,.199,.051,BRASS if y<1.6 else PAINT,15)
	k.box(0,.558,-4.211,2.56,.167,.424,STEEL,M)
	k.frame=root.rotated_local(Vector3.UP,PI)
	k.box(0,1.627,4.119,1.574,.841,.105,PAINT,k.ink(63,M))
	k.word("ENGINE 1",0,1.8,4.18,.029,MILK,0.)
	k.frame=root
	k.part_name="Thang và vòi"
	for x in [-.581,.1,.698]:k.box(x,2.471,-2.126,.55,.408,3.811,"c8b185",k.ink(75,11),.027)
	for z in [-3.806,-.42]:k.box(1.057,2.656,z,.396,.436,.126,STEEL,M)
	for y in [2.437,2.878]:k.box(1.268,y,-1.953,.091,.081,4.538,CHROME,M)
	for j in 12:k.box(1.268,2.658,-4.054+j*.382,.065,.374,.056,STEEL,M)
	for j in 2:k.box(-1.151,2.45+j*.235,-2.141,.224,.224,3.815,BLACK,14,.048)
	for z in [-3.77,-.486]:k.box(-1.17,2.575,z,.24,.483,.136,STEEL,M)
	k.end_item()
