extends "town_kit.gd"
## Main Street survey, bounds (300,310)..(672,590).
## The established lot and building registries remain authoritative.
func dress(urban,plantings):
	a=urban
	p=a.p
	garden=plantings
	var saved=p.frame
	p.set_meta("walk_first",p.solid.get_child_count())
	# The hospital green remains open for the fair. A stand of shade
	# trees follows the bank and frames a rest off the public walk.
	grove([[244,342,9,4],[248,349,7,3],[252,346,6,2],[261,364,8,4],
		[270,368,9,3],[277,366,7,4],[287,347,8,2]])
	seat(269,371.6,0,0.)
	seat(273,371.6,0,0.)
	shrubs(271,369.8,4,false,"f0d794")
	begin_groves()
	ballpark()
	town_green()
	laurel()
	dispatch()
	market_square()
	motor_row()
	school()
	oak()
	motel()
	elm()
	park_lane()
	six()
	finish_groves()
	interrupted(446,398,90)
	interrupted(584.8,494,180)
	interrupted(330.23,554.96,0)
	p.set_meta("walk_last",p.solid.get_child_count())
	p.frame=saved

# A1. From the ball club counter to the picnic ground and the bleachers.
func ballpark():
	walk(304.83,323.8,332.55,334.3)
	walk(323.8,325.6,314.83,343.15)
	pad(309,323.8,326,332.55)
	pad(325.6,329.7,340.6,343.15,"b79771")
	pad(322.6,329.7,345.15,348.3,"b79771")
	picnic(312,328)
	picnic(318,331)
	picnic(327.13,341.8)
	picnic(326,346.8)
	bin_at(329.08,341.1,.018)
	racks(312,331.7)
	board(321.6,331.8)
	rail(309,326,12)
	rail(308.7,342,10,true)
	rail(309,352,9)
	shrubs(311,353,5,false,"f6dd99")
	grove([[311,340,9,3],[316,355,7,4],[325,356,8,2],[344,369,6,3],[385,371,6,4],[402,361,9,3],[410,369,7,4],[409,318,6,2]])
	signpost(337.8,369.4,"FORK FIELD")
	shrubs(309,354,4,true)
	flower(318,353.2,3.4)
	bin_at(349.8,370.2)
	bin_at(380.2,369.9)
	# The water works apron originally had only a foot trail.
	gravel(403.9,415.2,337.6,342.6)
	a._cut(417,340,5.)
	rail(411,322,13,true)
	rail(406.4,345,7)
	pad(403,410,328,334,"928976")
	_at(407.5,330.6,.018)
	for i in 3:
		for s in [-1,1]:p.box(s*1.24,.42,i*.55,.13,.85,.15,Steel)
		p.box(0,.3,i*.55,2.89,.485,.48,"939891")
		p.box(1.454,.3,i*.55,.03,.309,.302,"434c47")
	p.wall(0,.423,.55,2.96,.85,1.63)
	crossing(420,350,6)

# A2. Post office sorting bays, public green and library reading terrace.
func town_green():
	walk(424.82,477,333.9,336.1)
	walk(477,538.21,333.9,336.1)
	walk(481,483,314.83,333.9)
	walk(457.93,460.07,336.1,358.31)
	walk(493,495,336.1,364.77)
	walk(491.9,493,359.3,364.77)
	pad(471,481,325.9,333.9,Brick)
	pad(483,493,325.9,333.9,Brick)
	pad(471,493,336.1,342.6,Brick)
	for x in [473.5,490.5]:
		seat(x,328,0,.018)
		seat(x,341,180,.018)
		flower(x,326.65,4.,2)
		flower(x,342,4.,1)
	_at(482,339,.018)
	p.box(0,.166,0,2.1,.332,2.1,"917964")
	p.box(0,.434,0,1.83,.205,1.83,"e5c89c")
	p.box(0,1.05,0,1.38,1.12,1.38,"a18366")
	p.box(0,1.694,0,1.65,.189,1.65,"e8d5af")
	p.box(0,1.,.7,1.,.62,.043,"444a42")
	Letter.letter(p,"1891",Vector3(0,1.05,.736),.009,Paint)
	p.wall(0,.9,0,2.1,1.8,2.1)
	board(476,333.2)
	_tree(478.6,329.1,7.3,3)
	_tree(485.4,329.1,6.9,4)
	_tree(478.6,340.2,6.2,2)
	_tree(485.4,340.2,7.,3)
	shrubs(471.5,344.1,5,false,"e6cc8b")
	bin_at(489,336.9,.018)
	rail(475,324.3,14,false,true)
	pad(502,521,336.1,345.6,"b99470")
	picnic(505,339)
	picnic(513,342,90)
	racks(519,337.4)
	flower(505,344.75,5)
	board(502.5,337,180)
	# Van route opens to the west, separate from post-office customers.
	pad(424.82,448.8,339,350,"847f74")
	a._cut(423,344,6.4)
	a._car(437,341,.018,90,"dad6bd",1)
	crates(442,348.61,2)
	dumpster(447.4,340,0)
	rail(430,338.5,18)
	shrubs(453,340,6,true)
	shrubs(497,345,5,true,"fff1bf")
	grove([[439,328,7,2],[454,327,10,4],[467,328,7,3],[498,327,9,2],[514,329,6,4],[531,343,10,2],[525,349,6,4],[463,343,8,3],[487,345,6,3]])
	# Short missing links between the two civic walks.
	walk(452.5,457.7,365.2,366.73,.039)
	walk(458.9,460.9,366.73,373.18)
	walk(487,489,366.73,373.18)
	walk(493.6,495,365.17,366.73)
	flower(482,368,5,1)
	flower(466,368,4,2)
	racks(487,362.8,.018)
	crossing(460,378,6,true)
	crossing(488,378,6,true)

# A3. Keep the diagonal woodland trail. Gates lead into an orchard strip
# behind the fences, never through a private yard.
func laurel():
	walk(594.9,596.7,314.83,328.42)
	pad(570.2,621.2,328.42,330.14)
	pad(621.2,650.4,328.42,330.14)
	pad(638.5,650.4,330.14,333.2)
	picnic(645,331.6)
	seat(601.5,327.1,0,0.)
	board(593.8,326.5)
	rail(602,324.3,12)
	for x in [605,611,617,625]:
		plot(x,326.15,4.,["fab682","efcc62","ebe8cd"][int(x)%3])
	grove([[607,320,6,3],[616,323,5,4],[627,319,7,4],[647,322,6,2],[555,352,9,2],[555,365,7,3]])
	shrubs(622,331.4,5,false,"ffb794")
	signpost(560,342,"LAUREL",Green,90)
	rail(552,348,18,true)
	bin_at(558.5,341.7)
	shrubs(553,355,5,true)
	# Main road to the forest path, with a crosswalk south to the garage.
	crossing(650,378,6,true)

# B1. Keep the fire apron clear. Behind it the sheriff and store share a
# gated service court with its own approach from the north.
func dispatch():
	gravel(326,331,382.79,400.)
	a._cut(328.5,381,5.)
	pad(322,341,395.7,400.3,Asphalt,.022)
	pad(331,341,388,395.7,"888379",.012)
	a._bays(331.7,391.5,1)
	pad(335,338,388.1,390.9,Dust,.016)
	a._car(333.09,391.47,.012,0,"424d59")
	walk(314,322,396,397.81)
	walk(314,315.8,394.8,396)
	rail(341.8,390,6.45,true)
	dumpster(339.8,394.9,0,.012)
	# Receiving entrance from the east of the tree line.
	pad(341,353.5,397.,400.3,"928677",.016)
	pad(353.2,359,385.24,397,"858075",.021)
	_at(0,0)
	a._car(355.5,389.35,.021,0,"3f786d",2)
	crates(357.9,395.8,1,0,.021)
	shrubs(344,390,5,true)
	pad(344,348.6,400.3,402.1,"b4a28a")
	bin_at(346,401,.018)
	_walk_marks(355.5,393,4,0)
	dumpster(366,386.4,0,.012)
	dumpster(369,386.4,0,.012,"704b36")
	rail(363.8,385,7)
	walk(380,382,382.81,385.18)
	# Separate the firefighters' drill area from the entry and engine run.
	pad(308,315.6,407,425,"a69680")
	walk(304.82,308,422,423.8)
	rail(307.6,407,12,true)
	_at(311.8,409,.018)
	Walk.hydrant(p)
	for i in 4:
		_at(309.2+1.65*(i%2),417+i*1.15,.018)
		p.box(0,.048,0,.415,.096,.415,"454443")
		for j in 4:p.box(0,.159+.125*j,0,.32-.062*j,.126,.32-.062*j,"e5712e" if j!=2 else Paint)
	signpost(311,440.5,"STATION 1",Red)
	walk(304.82,307,434,435.88)
	pad(307,315,433,438,Brick)
	seat(308,435,90,.018)
	flower(311.5,437.48,4,1)
	rail(316,429,10,true)
	grove([[311,402,7,3],[313,430,6,3],[338,431,6,4],[410,388,8,3],[409,414,8,2]])
	shrubs(351,409,7,true)
	shrubs(407,428,7,true,"fff3db")
	# Bring the market's central walk all the way to Mill Road.
	walk(378.24,381.76,444.49,445,.044)
	walk(374,378.24,442.12,444.18,.036)
	flower(371,442.75,7,2)
	flower(389,442.75,7,1)
	crossing(375,450,8,true)

# B2. Saturday stalls on the western green and a quiet eastern grove.
func market_square():
	walk(459,463,382.8,384.16)
	walk(461.3,463,417.16,418.05)
	walk(487,488.7,417.16,418.05)
	crossing(462,420,4,true)
	crossing(488,420,4,true)
	walk(424.82,461.3,406.98,408.74)
	walk(488.7,538.2,401.6,403.45)
	pad(429,447,390,406.98,"ae8864")
	walk(435,437,382.81,390)
	for slot in [[432,394,0,Red],[443,394,0,Green],[432,404,180,"ad6836"],[443,404,180,Red]]:
		stall(slot[0],slot[1],slot[2],slot[3])
	apple_cart()
	crates(444,399,2)
	signpost(440,387.7,"MARKET",Green,180)
	bin_at(430,398,.018)
	racks(439,391)
	pad(454.25,461.3,402,406.98,"bd956d")
	picnic(456.1,404.7,90)
	flower(458,402.7,3.8)
	pad(451,459.6,408.74,412.1,"b0926e")
	seat(455,411.4,180,.018)
	bin_at(458.62,411.3,.018)
	flower(455,412.85,6,1)
	shrubs(445,412.4,4)
	shrubs(453.9,399.8,6,false,"e8c870")
	grove([[429,386,7,3],[440,414,8,4],[449,390,8,2],[459,396,6,4],[535,388,8,3],[522,414,8,2],[530,408,6,3]])
	walk(513,515,382.8,401.6)
	walk(513,515,403.45,418.)
	pad(500,513,403.45,408.1,"b79677")
	picnic(503,405.5)
	picnic(510,405.5)
	board(517.4,404.2)
	shrubs(516.5,406,6,true,"ffc786")
	flower(505,400.5,4.8)
	# The alley serves all shop backs, including the previously bare bins.
	dumpster(433,423.45,180,.014)
	dumpster(489,423.54,180,.014,"566052")
	bin_at(486.8,423.36,.014)
	crates(467,426,2,0,.014)
	_at(0,0)
	a._car(471.12,403.94,.016,180,"525e62")
	a._car(482.99,403.94,.016,180,"99412f",1)

# Handcart on the growers' side of the aisle. Leave the through route clear.
func apple_cart():
	_at(432.75,399.3,.018)
	p.wall(0,.49,0,2.18,.98,1.36)
	p.shade(0,0,2.05,1.25,.6,.76)
	p.box(0,.585,0,2.1,.129,1.06,Timber)
	for side in [-1,1]:
		for j in 2:
			p.box(0,.72+.164*j,side*.512,2.1,.138,.088,Birch)
			p.box(side,.72+.164*j,0,.09,.138,.956,Timber)
		p.box(-1.27,.536,side*.32,1.17,.094,.087,Timber)
		p.box(-.88,.256,side*.35,.08,.512,.084,Steel)
		p.box(.21,.335,side*.596,.665,.453,.148,"363330")
		p.box(.21,.335,side*.596,.458,.67,.147,"363330")
		p.box(.21,.335,side*.681,.261,.261,.062,Red)
		p.box(.21,.335,side*.731,.11,.11,.05,Steel)
	for j in 8:
		for i in 4:
			var tone=["9f3920","688332","c23c25","eaa84a"][(j*3+i*7)%4]
			p.box((j-3.5)*.223,.908+(.07 if i in [1,2] else 0.),(i-1.5)*.215,.208,.199,.208,tone)
	p.box(0,.786,.574,.767,.32,.055,Paint)
	Letter.letter(p,"APPLES",Vector3(0,.788,.61),.004,Timber)

func stall(x,z,turn,color):
	_at(x,z,.018,turn)
	p.wall(0,.46,0,3.44,.92,1.12)
	p.shade(0,0,3.64,1.36,.51,.81)
	p.box(0,.497,.51,1.31,.435,.054,Green)
	Letter.letter(p,["FRESH","LOCAL","FARM"][int(x+z)%3],Vector3(0,.5,.545),.006,Paint)
	for s in [-1,1]:
		p.box(s*1.63,1.27,0,.111,2.54,.111,Timber)
		p.box(0,.416,s*.45,3.2,.716,.09,Timber)
		p.box(0,.76,s*.45,3.33,.101,.118,Birch)
	p.box(0,.799,0,3.47,.134,1.08,"d6ac71")
	for k in 9:
		var cloth=color if k%2==0 else Paint
		p.box((k-4)*.44,2.444,0,.439,.089,2.24,cloth)
		p.box((k-4)*.44,2.308,1.077,.439,.185,.08,cloth)
	for k in 3:
		p.box(k-1,.956,0,.913,.18,.818,"9b683e")
		for j in 6:
			p.box(k-1+(j%3-1)*.245,1.116,(j/3-.5)*.31,.217,.191,.24,["c74729","eeb749","79a03c"][(k+int(x))%3])

# B3. The repair shop has a parts yard. The empty strip by the pumps is
# the forecourt for air and water, with a walking route to the diner side.
func motor_row():
	var Reclaim=preload("../pike_reclaim.gd")
	pad(597,627,388,408,"827d75",.016)
	pad(580,597,394,408,"a38458")
	rail(580,387,16.8)
	rail(607,387,17)
	rail(579.7,387,20,true)
	rail(581,407.6,9)
	rail(597,388,9,true)
	gravel(598,605,382.8,388)
	a._cut(601.5,381,7.)
	_at(593.45,395,.018)
	Reclaim.build(p)
	_at(585.1,401,.018,90)
	for i in 3:Reclaim.flat_tire(p,0,0,i,0.)
	p.wall(0,.34,0,.65,.68,.65)
	dumpster(582.3,396,90,.018,"973f32")
	crates(586,395,3)
	_at(0,0)
	a._car(591,402,.018,90,"815543",2)
	a._car(610,395,.016,180,"4c6963")
	a._car(617,395,.016,180,"bd9249",1)
	a._car(613.5,395,.016,180,"863d38")
	for j in 6:p.box(608.25+3.5*j,.022,395,.091,.01,6.1,Paint)
	# Material bins at the back, lanes to the workshop stay clear.
	for i in 3:
		_at(610+5*i,389,.016)
		p.box(0,.62,-1.2,4.38,1.24,.19,"8b8476")
		for s in [-1,1]:p.box(2.1*s,.62,.04,.18,1.24,2.51,"91897b")
		for j in 17:
			var h=.22+.18*((j*7+i)%5)
			p.box(-1.55+j%5*.74,h*.5,-.72+floorf(j/5.)*.55,.702,h,.535,["756454","996244","515a59","898479"][(i+j)%4])
		p.wall(0,.53,0,4.32,1.06,2.49)
	signpost(623,406.8,"USED PARTS",Red)
	grove([[557,391,8,2],[565,387,10,4],[571,399,7,2],[558,402,6,3],[633,386,6,4],[663,390,9,2],[664,402,6,3]])
	rail(558,395,10)
	shrubs(566,396,6,true)
	signpost(561,406.5,"PIKE TIRE",Red)
	# Air bay, hose, gauge, coiled return and grille.
	pad(612.7,634,421,431,"807d76")
	pad(614,621,431,440,"948c7c")
	walk(625,627,412,421)
	walk(625,627,431,444.21)
	_at(0,0)
	for j in 12:p.box(626,.024,421.5+.82*j,1.94,.009,.325,Paint)
	for x in [617.,621.]:p.box(x,.026,434.4,.099,.012,5.57,"e2b462")
	_walk_marks(622,424,5,90)
	shrubs(619,419,5)
	shrubs(629,433,4,false,"ffbb91")
	crossing(626,410,4,true)
	walk(621,625,436,437.65)
	_at(618,438,.018,180)
	p.box(0,.191,0,4.4,.38,1.1,"bdb49e")
	p.box(0,1.02,0,.84,1.29,.54,Red)
	p.box(0,1.743,0,1.06,.215,.69,Paint)
	p.box(0,1.433,.28,.624,.286,.043,Steel)
	p.box(-.114,1.434,.312,.21,.168,.043,"d7e8cc")
	for i in 5:p.box(0,.591+.069*i,.276,.467,.034,.044,Steel)
	for i in [-1,1]:
		p.box(.544*i,1.02,.034,.074,.9,.075,"272b28")
		p.box(.468*i,.561,.034,.226,.074,.075,"272b28")
		p.box(i*1.68,.74,0,.178,.924,.178,"deae44")
	p.wall(0,.605,0,4.31,1.17,1.)
	signpost(621,440.96,"AIR   WATER",Red)
	flower(631,441,5)
	grove([[617,416,7,4],[631,418,8,2],[631,436,7,3]])
	# An informal gravel pull-off for longer vehicles, accessed on two sides.
	gravel(640,661,419,426)
	pad(645,660,426,437,"998657")
	gravel(654,660,412,419)
	_at(0,0)
	a._car(649,433,.018,90,"43645b",2)
	rail(645,438,14)
	pad(646,652,414,419)
	picnic(649,416)
	bin_at(651.5,414.7,.018)
	grove([[646,415,8,4],[663,426,7,3],[665,436,9,2],[641,440,6,4]])
	shrubs(651,439,6,false,"fadcc8")
	crossing(626,450,8,true)

# C1. Schoolyard, painted games and chalk grids. Two independent exits.
func school():
	walk(304.82,349.1,480.35,482.65)
	pad(338,348,474,480.35,"a98664")
	seat(339,477,90,.018)
	board(345.5,474.6)
	bin_at(347.3,474.75,.018)
	flower(342,473.47,7,1)
	walk(343,345,482.65,511)
	walk(345,374,509,511)
	walk(374,376,502.9,519.17)
	pad(308,330,458.3,480.35,"687975")
	court(319,469,16,18,true)
	walk(322,324,455.79,458.3)
	rail(307.6,458,20,true)
	rail(330.4,458,20,true)
	board(328,479.6,0)
	bin_at(309,479.65,.018)
	pad(310,330,486.4,497,"ac9268")
	walk(318,320,482.65,486.4)
	# Recess swings and a climbing frame on a separate soft surface.
	for x in [314.,317.,320.]:
		for side in [-1,1]:
			_at(x,490+side*.83,.018)
			p.frame=p.frame.rotated_local(Vector3.RIGHT,-side*.31)
			p.box(0,1.37,0,.154,2.74,.165,Green)
	_at(314,490,.018)
	p.box(3,2.62,0,6.46,.18,.188,Red)
	for i in [1.5,4.5]:
		for side in [-1,1]:p.box(i+.37*side,1.56,0,.046,2.01,.052,"544d46")
		p.box(i,.554,0,.88,.111,.412,"e3a139")
	p.wall(3,.93,0,6.18,1.86,1.61)
	_at(326,492,.018)
	for side in [-1,1]:
		for x in [-1.6,1.6]:p.box(x,.99,side*.61,.121,1.98,.13,Green)
		p.box(0,1.97,side*.61,3.44,.16,.126,Green)
	for j in 9:p.box(-1.6+j*.4,1.953,0,.063,.081,1.21,"d7ae4a")
	p.wall(0,.982,0,3.36,1.961,1.32)
	rail(310,497,20,false,true)
	_at(311.7,491,.018)
	for j in 7:
		var pair=j in [2,4]
		for side in ([-.31,.31] if pair else [0.]):
			for sign in [-1,1]:
				p.box(side+sign*.28,.006,j*.624,.034,.008,.59,Paint)
				p.box(side,.006,j*.624+sign*.28,.541,.008,.037,Paint)
			p.box(side,.006,j*.624,.118,.008,.11,"df9853" if pair else "b8cdd0")
	pad(346,361,489,501,"9d8263")
	walk(345,346,493,495)
	walk(330,343,493,495)
	for x in [349,354,359]:
		picnic(x,492,90)
		picnic(x,498,90)
	grove([[342,466,9,3],[347,487,7,2],[351,503,7,4],[360,504,9,3],[385,511,10,2],[400,504,8,4],[310,514,7,3],[342,515,7,2]])
	# Drop-off at the school and bicycle storage beyond the parking aisle.
	pad(389,401,484,490,"b6aa96")
	racks(394,489)
	racks(397,489)
	bin_at(400,489,.018)
	signpost(364,458,"ELEMENTARY",Green,180)
	flower(386,458,7,1)
	plot(395,511,8,garden.IVORY)
	plot(395,514,8,garden.CORAL)
	walk(376,396,506.5,508.5)
	walk(390,391.7,508.5,516)
	shrubs(365,512,6)

func court(x,z,width,depth,hoops):
	_at(x,z,.018)
	var u=width*.5
	var v=depth*.5
	p.patch(0,0,width,depth,"95614b" if hoops else "46716b",.007)
	for s in [-1,1]:
		p.box(s*u,.014,0,.102,.01,depth,Paint)
		p.box(0,.014,s*v,width,.01,.105,Paint)
		if hoops:
			p.box(0,.014,s*(v-5),4.2,.01,.115,Paint)
			for k in [-1,1]:p.box(k*2.07,.014,s*(v-2.5),.102,.01,4.9,Paint)
			p.box(0,1.621,s*(v+.67),.189,3.25,.185,Steel)
			p.box(0,3.29,s*v,.117,.131,1.44,Steel)
			p.box(0,3.371,s*(v-.67),1.9,1.18,.143,Paint)
			for k in [-1,1]:
				p.box(k*.27,3.055,s*(v-1.),.066,.069,.55,Red)
				p.box(0,3.055,s*(v-1.)+k*.25,.514,.069,.072,Red)
			for k in [-1,1]:
				for j in [-1,1]:
					p.box(k*.2,2.879,s*(v-1.)+j*.212,.028,.317,.028,Paint)
				p.box(k*.2,2.73,s*(v-1.),.026,.029,.445,Paint)
				p.box(0,2.73,s*(v-1.)+k*.21,.414,.029,.028,Paint)
			p.wall(0,1.62,s*(v+.67),.21,3.24,.21)
		else:
			p.box(s*(u-1.4),.014,0,.082,.01,depth,Paint)
			p.box(0,.014,s*6.3,width-2.8,.01,.089,Paint)
			p.box(s*(u+.4),.573,0,.11,1.146,.132,Steel)
	if hoops:
		p.box(0,.014,0,width,.01,.099,Paint)
		for i in 12:p.box(sin(i*PI/6)*1.91,.015,cos(i*PI/6)*1.91,1.04,.009,.112,Paint,i*PI/6)
	else:
		p.box(0,.014,0,.084,.01,12.6,Paint)
		for j in 6:p.box(0,.15+j*.149,0,width+.81,.036,.039,Steel)
		for j in 37:p.box((j-18)*width/36.,.51,0,.033,.901,.041,Steel)
		p.box(0,.978,0,width+.84,.088,.057,Paint)
		p.wall(0,.49,0,width+.89,.98,.161)

# C2. Oak's east entrance is a meeting point on the existing dirt shortcut.
func oak():
	walk(524,526,462.86,488.1)
	pad(524,526,488.1,491.)
	pad(522,524,491.94,493)
	walk(526,538.18,473.2,475.2)
	pad(517,524,471,478,Brick)
	seat(518,474.5,90,.018)
	board(521.6,471.8)
	flower(520,477,4,1)
	pad(526,531.2,484,488.1)
	seat(528.65,485.1,0,.018)
	bin_at(530.45,485,.018)
	rail(532.7,471,15,true)
	shrubs(534,477,6,true,"ffb785")
	# The block beyond the path has a shared garden with a south entrance.
	walk(522,524,493,519.17)
	pad(518,522,493,496.5)
	pad(524,528,493,496.5)
	for z in [499.,502.5,506.,509.5]:
		plot(519,z,4,"ffc471" if z==499. else garden.IVORY)
		if z!=499.:plot(529,z,6,garden.CORAL)
	bin_at(526.8,495,.018)
	rail(533.4,496,17,true,true)
	rail(525.2,513,8,false,true)
	grove([[534,515,7,4],[535,466,7,3],[481,467,6,4],[454,474,6,3],[456,509,7,2],[507,511,7,4]])
	crossing(523,524,6,true)

# C3. Pine Hollow roadside court, guest barbecue and overflow parking.
func motel():
	pad(555,575,465,495,"977a62")
	court(565,480,11,23.8,false)
	rail(555.4,465,30,true)
	rail(575,465,13,true)
	rail(575,482,13,true)
	rail(556,495,18.8)
	rail(556,465,18.8)
	walk(575,595.37,479,481)
	walk(581,583,461.6,479)
	walk(583,595.37,461.6,463.6)
	pad(583,589,473,479,Brick)
	seat(586,478,180,.018)
	bin_at(584,478,.018)
	board(577.7,477.8)
	flower(579,482.2,5)
	pad(580,594,487,496)
	walk(585,587,481,487)
	picnic(583,490)
	picnic(590,492,90)
	shrubs(592.6,490,6,true)
	flower(586,495.4,5.6,3)
	shrubs(577.3,484,5,true)
	flower(588.38,475.52,.95)
	grove([[590,485,6,4],[584,468,7,2]])
	_at(592,488,.018)
	for s in [-1,1]:
		p.box(.52*s,.42,0,.105,.84,.109,Steel)
		p.box(.52*s,.88,0,.409,.079,.691,"444845")
	p.box(0,.801,0,.761,.352,.621,Red)
	for i in 6:p.box((i-2.5)*.115,1.012,0,.058,.058,.557,Steel)
	p.wall(0,.49,0,1.41,1.,.7)
	gravel(595.36,599.58,497.,505)
	pad(599.58,613,500,505,"8d897c")
	dumpster(604,503.67,180)
	crates(609,503,2)
	rail(600,505.4,13)
	shrubs(603,506.6,6,true)
	# Quiet service verge and a second parking pocket accessed from the east.
	gravel(653,667.17,486,491.4)
	a._cut(669,488.7,5.4)
	pad(638,653,477,499,Asphalt,.012)
	a._bays(639.7,480.6,4)
	a._car(641.09,480.6,.012,0,"635843")
	a._car(649.43,480.6,.012,0,"406064",1)
	walk(629,638,482,483.68)
	walk(625,627,455.8,474)
	flower(629,466.46,3.1)
	shrubs(622.5,460,6,true,"ffc7a8")
	rail(638,499.4,14)
	signpost(654,483,"GUESTS",Green,90)
	grove([[552,461,8,4],[576,468,7,3],[578,493,9,4],[589,472,6,3],[563,505,10,3],[585,507,9,2],[596,511,7,3],[613,511,9,4],[620,507,8,3],[643,467,9,4],[650,460,7,3],[649,507,8,3],[657,512,7,4]])
	shrubs(580,498,6)
	rail(558,502,16)
	rail(642,470,11,false,true)

# D1. Elm service alley has a narrow pedestrian exit and a hammerhead,
# not an unexplained end of blacktop. Keep driveways across it accessible.
func elm():
	pad(313.8,326,553.7,562.3,"817d70")
	walk(304.83,313.8,557.1,558.9)
	rail(313.4,553.8,3,true)
	rail(313.4,559.2,3,true)
	_at(0,0)
	for z in [557.27,558.73]:
		_at(314.15,z,.018)
		_bollard()
	pad(326,333,554.35,556,"b2a58c")
	dumpster(328.6,555,0,.018)
	bin_at(331,555,.018,"315c78")
	rail(326,554.1,7)
	shrubs(310,554,3)
	# Recessed verge details at rear gates between Elm homes.
	shrubs(339,560.96,5,false,"edf3cc")
	pad(361,367,560,562.7)
	crates(362.4,561.8,1)
	rail(365,554.4,7)
	grove([[309,540,7,3],[310,563,7,2],[333,550,7,4],[356,545,7,3],[359.1,566,6,3],[381,551,7,4],[384,571,7,3],[409,549,7,2],[408,568,6,4]])
	shrubs(412,532,6,true)
	shrubs(309,569,5,true,"ffc698")
	rail(408,560.8,6)
	_walk_marks(320.5,556.76,5,90)
	flower(311,560.6,3.1,1)

# D2. The short public walk reaches the opposite neighbourhood from Elm.
func park_lane():
	crossing(420,558,6)
	walk(424.83,465.18,557.1,558.9)
	walk(474.82,481.5,557.1,558.9)
	crossing(470,558,6)
	pad(427,432,551.9,557.1,Brick)
	board(430,552.6)
	seat(428,554.8,90,.018)
	bin_at(431.55,556,.018)
	flower(447,555.5,6)
	grove([[429,539,6,2],[440,554,7,4],[458,563,7,3],[478,543,7,4],[480,565,8,2],[506,549,7,3],[509,566,6,4]])
	rail(437,561,14,false,true)
	rail(476,562,12,true)
	pad(476.2,483,553,557.1)
	racks(479.5,554.4)
	seat(481.1,558.3,-90,.034)
	shrubs(507,539,7,true,"f9edcc")
	rail(506,561,12,true,true)

# D3. An old fruit stand in the gap on Six, and a shortcut to the gardens.
func six():
	walk(633,635,559,585.16)
	walk(635,667.17,557,559)
	walk(608.85,635,557,559)
	walk(608.85,610,555.72,557)
	pad(603.2,604.42,555.74,558.66,Dust)

	shrubs(614,554.92,5,false,"e8af92")
	pad(628,633,570,580)
	stall(630.4,576,0,Green)
	crates(629,572,2)
	rail(627,573,3.6,true)
	board(629.4,580.86)
	shrubs(623,581,5,false,"fff1d7")
	pad(614,622,574.5,580)
	picnic(617.8,577)
	walk(622,628,577,578.8)
	bin_at(620.6,575.6,.018)
	rail(611.6,581,9)
	grove([[554,538,8,2],[583,544,8,4],[611,538,6,3],[639,562,7,4],[663,544,8,3],[664,565,7,3],[578,577,6,4]])
	rail(662,535,12,true)
	shrubs(662,573,6,true,"ffd397")
	flower(655,560.3,4.6)

# A short worn oil trail in a bay rather than a second road surface.
func _walk_marks(x,z,n,turn):
	_at(x,z,.029,turn)
	for i in n:
		for side in [-1,1]:
			p.box(side*.757,.0,i*.56,.17,.006,.38,"776e5f" if i%2 else "7f7667")

# Local, non-blocking spill after evacuation. Batch each stop independently
# so the alley across town doesn't remain visible. The gate list is unchanged.
func interrupted(x,z,heading):
	var prop=MultiMeshInstance3D.new()
	prop.name="WalkSpill_%d_%d"%[x,z]
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.mesh=BoxMesh.new()
	batch.mesh.material=p.clay
	var bits=[
		[0,.092,0,.728,.184,.49,"ae7546"],[0,.187,0,.677,.024,.439,"5d4532"],
		[.41,.172,0,.124,.051,.481,Birch],[-.41,.172,0,.124,.051,.481,Birch],
		[-.16,.214,.02,.141,.088,.171,Red],[.204,.231,0,.126,.118,.21,Green],
		[.36,.053,.664,.152,.106,.117,Green],[.54,.051,.77,.118,.102,.131,Red],
		[-.41,.006,.526,.188,.009,.241,Paint],[-.43,.014,.488,.114,.01,.04,Steel],
		[-.68,.007,.9,.248,.011,.14,"bba883"]]
	batch.instance_count=bits.size()
	for i in bits.size():
		var part=bits[i]
		batch.set_instance_transform(i,Transform3D(Basis().scaled(Vector3(part[3],part[4],part[5])),Vector3(part[0],part[1],part[2])))
		batch.set_instance_color(i,Color(part[6]).srgb_to_linear())
	prop.multimesh=batch
	_at(x,z,.018,heading)
	prop.transform=p.frame
	prop.visibility_range_end=52.
	p.add_child(prop)
	prop.visible=p.outbreak.visible
	var phase=p.outbreak
	phase.visibility_changed.connect(func():prop.visible=phase.visible)
