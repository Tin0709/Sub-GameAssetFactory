extends RefCounted
## Facing north. X increases to the west, z approaches Park Street.
static func build(county):
	var p=county.p
	p.patch(0,16.1,2.55,10.39,"c6b391",.012)
	p.patch(0,12.23,23.48,1.97,"cbb99c",.018)
	p.patch(17,17.14,1.94,8.32,"c6b391",.014)
	p.patch(14.86,12.23,6.24,1.97,"cbb99c",.017)
	# Changeable letter board clear of the two pedestrian desire lines.
	p.box(8.942,.279,16.993,4.686,.581,.834,"954935")
	p.box(8.942,.604,16.993,4.842,.114,.971,"d9c5a2")
	p.box(8.942,1.457,16.993,4.414,1.664,.363,"2c494b")
	p.box(8.942,1.261,17.193,4.192,.995,.092,"e4d5b9")
	p.wall(8.942,1.151,16.993,4.686,2.31,.83)
	county.road_label("SYCAMORE FORK ELEMENTARY",Vector3(8.942,1.987,17.206),.0061)
	county.road_label("FALL FAIR  SEPT 14\nGO HAWKS",Vector3(8.942,1.254,17.262),.0074).modulate=Color("2c393b")
	for s in [-1,1]:
		p.box(8.942+s*2.042,1.469,17.,.148,1.793,.439,"9b5940")
		p.box(8.942+s*2.042,2.371,17.,.229,.092,.519,"d5bf99")
	shuttle(p)
	staff(p)
	schoolyard(p)
	# Leave a clear sight triangle between pupil crossings and the road.
	var state=p.rng.state
	p.rng.seed=19361996
	for row in [[-15,14,9],[-21,13,7],[14.24,1.08,8],[14,-5,11],[25,-16,8],[31,-19,11],[-24,-8,9],[-27,-19,13],[-4,-24,9],[7,-23,8],[27,5,6]]:
		p.tree(row[0],row[1],row[2])
	p.rng.state=state
	for s in [-1,1]:
		p.patch(s*6.49,9.668,5.94,1.446,"80583f",.035)
		for i in 7:
			var x=(3.952+.859*i)*s
			p.box(x,.339,9.65,.851,.59,.971,"597239" if i%3 else "495e32")
			p.box(x+.061,.665,9.51,.751,.211-.107*cos(i),.726,"627e3e")
	# Bell pole and folded stripes at the street end of the school walk.
	p.box(-5.2,.166,15.3,1.024,.356,1.024,"a59479")
	p.wall(-5.2,.178,15.3,1.024,.356,1.024)
	p.box(-5.2,3.517,15.3,.113,6.72,.113,"aca89b")
	p.wall(-5.2,3.51,15.3,.146,6.72,.146)
	p.box(-5.2,6.904,15.3,.196,.191,.194,"dfa843")
	if "old_stripes" in OS.get_cmdline_user_args():
		for j in 13:
			for fold in 3:
				p.box(-5.575-.716*fold,6.677-.097*j-.097*fold,15.32-.147*(fold%2),.736,.099,.063,"ab4335" if j%2==0 else "e5decb",.204 if fold%2==0 else -.204)
		p.box(-5.623,6.38,15.321,.856,.732,.122,"334868",.204)

	if "old_hawks" not in OS.get_cmdline_user_args():preload("hawks_stop.gd").build(county)

static func shuttle(p):
	# Continuous one-way drop-off. Two entries west of the child crossing.
	if "old_hawks" not in OS.get_cmdline_user_args():
		# The packed front axle sweeps far outside the rear wheel on the
		# return. Leave a wider bulb than the parallel loading aisle.
		p.patch(26.115,-1.70,17.93,15.30,"73716a",.008)
		p.patch(21.453,12.475,5.244,13.05,"73716a",.008)
		p.patch(21.048,20.,6.054,2.,"73716a",.008)
		p.patch(32.029,12.475,6.102,13.05,"73716a",.008)
		p.patch(32.59,20.,7.224,2.,"73716a",.008)
		p.patch(26.52,2.878,4.821,6.144,"748344",.019)
		for x in [24.107,28.95]:
			p.box(x,.088,9.069,.185,.145,18.152,"c7b894")
		for z in [-.061,18.231]:
			p.box(26.526,.086,z,5.01,.146,.192,"c7b894")
		p.patch(17.922,9.545,1.762,7.19,"cbb99c",.024)
		p.box(18.801,.064,9.548,.232,.108,7.194,"eab23e")
	else:
		for x in [21.42,32.5]:p.patch(x,9.41,5.16,23.18,"73716a",.008)
		p.patch(26.96,-4.,16.26,9.9,"73716a",.013)
		p.patch(26.96,.417,5.816,3.801,"748344",.019)
		for s in [-1,1]:
			p.box(26.96+2.941*s,.088,10.,.219,.145,16.28,"c7b894")
		p.box(26.96,.08,1.509,6.021,.152,.236,"c7b894")
		p.patch(17.922,8.181,1.762,9.91,"cbb99c",.024)
		p.box(18.801,.064,8.195,.232,.108,9.93,"eab23e")
		for i in 6:p.box(21.41,.022,3.91+i*1.589,.106,.017,.812,"ddd7bb")
	# Small covered waiting seat, open to the kerb on the west side.
	p.patch(15.636,6.534,3.04,6.268,"c5b49b",.029)
	for i in 4:
		p.box(14.695+i*.66,2.712+.098*min(i,3-i),6.534,.678,.152,6.281,"394f4f")
	for x in [14.672,16.696]:
		for z in [3.82,9.228]:
			p.box(x,1.296,z,.162,2.619,.165,"74442e")
			p.wall(x,1.296,z,.162,2.619,.165)
			p.box(x,.268,z,.299,.534,.289,"a4927a")
		p.box(x,2.54,6.526,.169,.242,5.91,"87543b")
	for j in 3:
		p.box(15.192+.172*j,.506,6.526,.161,.106,3.96,"a4693c")
		p.box(15.104,.687+.163*j,6.526,.121,.152,3.96,"955432")
	for s in [-1,1]:p.box(15.345,.274,6.526+s*1.699,.534,.497,.146,"465150")
	p.wall(15.345,.485,6.526,.546,.97,3.96)
	var inbound=-1. if "old_hawks" not in OS.get_cmdline_user_args() else 1.
	for z in [8.,14.]:
		p.box(32.5,.029,z,.187,.02,1.744,"eae1c8")
		for s in [-1,1]:p.box(32.5+.273*s,.03,z+.546*inbound,.186,.022,.87,"eae1c8",-.749*s*inbound)

static func staff(p):
	# Access from Farm Lane; no cars cross the school gate.
	for j in 7:
		var t=j*.736
		p.box(-14.117,.264,-1.58+t,.626,.546,.713,"526731" if j%2 else "6b7b37")
	p.patch(-21.34,1.036,13.71,14.86,"85817a",.011)
	if "old_hawks" in OS.get_cmdline_user_args():
		p.patch(-32.152,3.769,8.02,5.487,"88837c",.013)
	else:
		p.patch(-31.598,3.769,6.806,5.487,"72716c",.013)
		p.patch(-34.356,3.769,1.288,6.401,"aaa08b",.017)
	p.patch(-13.36,12.243,3.261,1.956,"cbb99c",.018)
	p.patch(-15.132,10.096,1.884,5.862,"cbb99c",.023)
	for j in 6:
		var x=-14.821-j*2.617
		p.box(x,.027,-3.472,.103,.021,5.35,"e4dcc5")
		if j==5:break
		p.box(x-1.279,.081,-5.617,1.872,.173,.254,"cabda3")
		p.wall(x-1.279,.081,-5.617,1.872,.173,.254)

static func schoolyard(p):
	p.patch(0,-14.18,2.386,8.311,"cfb992",.018)
	p.patch(-1.63,-17.238,5.39,2.048,"cfb992",.02)
	# One half court. Lines are grouped with the pavement in static cells.
	p.patch(-11.85,-17.344,15.3,11.794,"7a776f",.014)
	for s in [-1,1]:
		p.box(-11.85+s*7.116,.028,-17.34,.093,.014,10.81,"ddd7be")
		p.box(-11.85,.027,-17.34+s*5.36,14.235,.014,.092,"ddd7be")
		p.box(-11.85+1.791*s,.026,-20.07,.103,.013,5.22,"dccbaa")
	p.box(-11.85,.026,-17.47,3.642,.014,.103,"dccbaa")
	for j in 18:
		var a=PI*(j+.5)/18.
		p.box(-11.85+1.79*cos(a),.029,-17.47+1.79*sin(a),.328,.019,.093,"dccbaa",-a-PI*.5)
	p.box(-11.85,1.766,-22.96,.184,3.531,.194,"505d5b")
	p.wall(-11.85,1.766,-22.96,.221,3.531,.221)
	p.box(-11.85,3.387,-22.289,.151,.179,1.517,"596361")
	p.box(-11.85,3.41,-21.511,1.81,1.09,.131,"eeebd6")
	for side in [-1,1]:
		p.box(-11.85+.353*side,3.264,-21.431,.067,.541,.034,"aa4839")
		p.box(-11.85,3.264+.246*side,-21.431,.76,.067,.034,"aa4839")
		p.box(-11.85+.27*side,3.051,-21.107,.062,.061,.564,"c8562e")
		p.box(-11.85,3.051,-21.107+.259*side,.574,.062,.061,"c8562e")
	for j in 8:
		var a=j*PI*.25
		p.box(-11.85+.24*cos(a),2.877,-21.107+.24*sin(a),.026,.339,.026,"ddd3ad")
	for j in 4:
		var a=j*PI*.5
		p.box(-11.85+.219*cos(a),2.704,-21.107+.219*sin(a),.033,.034,.457,"c4c0aa",-a)
	# Playground facing the classroom windows.
	p.patch(8.6,-16.434,11.913,8.821,"b69665",.011)
	for end in [4.87,12.26]:
		for s in [-1,1]:
			var prev=p.frame
			p.frame=prev*Transform3D(Basis(Vector3.RIGHT,-.403*s),Vector3(end,1.414,-16.343+.6*s))
			p.box(0,0,0,.144,3.106,.147,"944d39")
			p.wall(0,0,0,.144,3.106,.147)
			p.frame=prev
		p.box(end,1.3,-16.343,.101,.093,1.389,"ab5039")
	p.box(8.565,2.823,-16.343,7.74,.19,.19,"be633e")
	for j in 4:
		var x=5.964+j*1.742
		p.box(x,.568,-16.343,.716,.083,.346,"30434b")
		p.wall(x,.568,-16.343,.716,.083,.346)
		for side in [-1,1]:p.box(x+.31*side,1.713,-16.343,.041,2.238,.044,"726b56")
	for j in 19:
		var x=-21.+j*2.423
		p.box(x,.718,-26.69,.159,1.437,.156,"817668")
		if j==18:break
		for y in [.396,1.183]:p.box(x+1.2115,y,-26.69,2.428,.143,.129,"928674")
	p.wall(.807,.681,-26.69,43.731,1.372,.176)
