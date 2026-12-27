extends "homestead.gd"
## Briar Run. Raised clerestory, open log deck to the west, grading to the east.
const SOURCE="../../world/hardwoods.gd::"
const OXIDE="96432f"
const TEAL="2e5552"
const CREAM_TRIM="eee2be"
const IRONWOOD="654431"
const SIGNAL="edb43e"
const BAND="313c3f"
var shipping=false

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Văn phòng",-7.6,8.81],["Phiếu cân",-6.34,3.58],["Máy xẻ",-.8,3.22],["Phân hạng",8.5,2.79],["Gỗ tròn",-9.,-3.28]]
	yaw_stops=[0.,98.,0.,55.,-28.]
	shots=[["Đón xe",11,6.7,23,0,2.62,1.],["Sổ cân",-5.32,1.62,3.48,-9.11,1.18,3.4],["Máy xẻ",-2.61,1.61,3.54,-.38,1.26,0.],["Bàn lăn",8.41,1.55,-3.95,1.,1.18,-.06],["Gỗ vào",-12.43,1.77,-2.66,-3.1,1.29,.52],["Gác sáng",6.42,1.59,4.,-.86,4.,.04]]

func build_plan():
	layer="walls"
	paper="d1b185"
	trim=CREAM_TRIM
	accent=TEAL
	facade(-7.6,depth,0.,3.,[[-1.79,1.62,1.04],[0.,1.54],[1.77,1.61,1.]])
	facade(-10.6,3.82,-90.,2.62,[])
	at(-10.84,0,3.82,-90.)
	box(0,2.048,0,1.42,.966,.16,TEAL,WOOD,.01)
	for i in 6:box(0,1.716+.137*i,.11,1.311,.076,.119,trim,WOOD,.007)
	facade(-7.6,1.2,180.,3.,[[0.,3.67,1.14]])
	facade(-4.6,3.82,90.,2.62,[[.24,1.56]])
	at(0,0,0)
	box(0,-.128,0,21.64,.265,13.289,"948775",BLOCK,.009)
	box(-7.6,.012,3.82,5.691,.024,4.91,HONEY,WOOD)
	for x in [-10.6,-4.6]:
		for z in [depth,1.2]:base(x,1.53,z,.377,3.06,.377,TEAL,WOOD)
	for z in [-depth,depth]:
		for x in [-10.6,-5.3,0.,5.3,10.6] if z<0 else [-4.6,3.1,10.6]:
			if z<0. or x>0:
				base(x,2.172,z,.324,4.344,.336,IRONWOOD,WOOD)
				box(x,.363,z,.495,.726,.511,"93897b",BLOCK,.017)
				box(x,.81,z,.364,.22,.359,BAND,METAL,.008)
			else:box(x,3.697,z,.331,1.277,.322,IRONWOOD,WOOD)
		box(0,4.174,z,21.58,.357,.373,HONEY,WOOD,.015)
		box(0,3.672,z,21.55,.792,.147,OXIDE,RIB)
		box(0,3.242,z,21.63,.094,.204,CREAM_TRIM,WOOD,.007)
	# Rear timber knee walls with an opening to reach the north loading lane.
	for x in [-7.96,0.,7.96]:
		var span=10.29 if x==0. else 4.93
		if shipping and x==0.:
			span=4.942
			x=-2.657
		base(x,.552,-depth,span,1.104,.234,TEAL,RIB)
		box(x,1.13,-depth,span,.109,.294,HONEY,WOOD,.014)
	if shipping:
		# The graded bundles rest against the end two screens. The next
		# bay aligns with the open floor behind the roller table.
		at(2.65,0,-depth,180.)
		for s in [-1.,1.]:
			box(s*2.438,1.797,.099,.097,2.71,.164,BAND,METAL,.018)
			for j in 3:box(s*2.438,.861+.32*j,.184,.099,.159,.018,SIGNAL,METAL)
		box(0,3.582,.137,3.01,.557,.162,TEAL,METAL,.02)
		word("BAY 2",0,3.58,.232,.054,CREAM_TRIM,0.)
		box(0,3.059,0,4.799,.263,.288,TEAL,RIB,.022)
		box(0,2.924,0,4.805,.064,.324,BAND,METAL,.006)
		for x in [-2.111,2.111]:box(x,.014,-2.679,.078,.008,4.987,SIGNAL,ROAD)
		at(0,0,0)
	for s in [-1,1]:
		for z in [-3.14,3.14]:
			if s<0. and z>0.:continue
			base(10.6*s,2.25,z,.279,4.5,.299,IRONWOOD,WOOD)
			box(10.6*s,.731,z,.303,.356,.34,SIGNAL,METAL,.014)
		for x in [-1.72,8.9]:
			box(x,.013,s*1.66,3.12,.009,.082,SIGNAL,ROAD)
	zone(-7.6,3.82,6.,5.24,"Văn phòng")
	rooms.append([Rect2(-width,-depth,10.6,12.88),0,"Bàn cấp gỗ"])
	rooms.append([Rect2(0,-depth,10.6,12.88),0,"Phân hạng ván"])

func build_roofs():
	layer="roof"
	at(0,0,0)
	box(-7.6,3.023,3.82,6.32,.115,5.5,trim,WOOD)
	for s in [-1,1]:
		for j in 10:
			var z=s*(6.8-j*.57)
			box(0,4.393+j*.149,z,22.759,.179,.572,"485959",RIB,.012)
		for x in [-10.6,10.6]:
			for i in 10:
				box(x,4.32+i*.149,s*(3.95-.29*i),.264,.168,5.61-.571*i,OXIDE,WOOD,.009)
		box(0,6.22,s*1.385,21.712,.976,.11,"6f8c8c",CHINA)
		for x in range(-10,11,2):box(x,6.18,s*1.458,.123,1.02,.113,trim,WOOD)
		for i in 3:box(0,6.686+i*.163,s*(1.62-.654*i),22.14,.181,.666,"455959",RIB,.008)
		box(s*10.764,6.28,0,.187,1.149,2.85,OXIDE,RIB)
		box(s*10.764,6.936,0,.187,.256,1.58,OXIDE,RIB)
	for x in [-10.6,-5.3,0.,5.3,10.6]:
		box(x,4.14,0,.24,.272,13.026,IRONWOOD,WOOD,.016)
		for s in [-1,1]:
			box(x,5.,s*1.34,.183,1.626,.183,IRONWOOD,WOOD,.009)
			box(x,4.615,s*3.497,.153,.967,.169,IRONWOOD,WOOD,.007)
	for x in [-7.95,-2.65,2.65,7.95]:
		var z=2.43 if x> -6 else -2.43
		lamps_at[0].append(Vector2(x,z))
		tag_item("saw_strip","Đèn công nghiệp","light",str(x),"tube",SOURCE+"build_roofs")
		for side in [-1,1]:
			box(x+side*.697,4.512,z,.037,1.636,.037,IRON,METAL)
			box(x,3.626,z+side*.1,1.911,.076,.095,BULB,CHINA,.015,1.55)
		box(x,3.73,z,2.032,.149,.414,TEAL,METAL,.014)
		emitter(x,3.105,z,5.6,1.17,1)
		end_item()

func illumination(x:float,z:float,level:int)->Color:
	var lit=super.illumination(x,z,level)
	if x< -4.55 and z>1.18:return lit
	lit.r=maxf(lit.r,.32+.46*smoothstep(2.,6.42,absf(z))+.18*exp(-z*z*.21))
	lit.b=maxf(lit.b,.38+.46*smoothstep(3.,6.37,absf(z)))
	return lit

func build_entry():
	layer="outside"
	at(0,0,depth+.269)
	box(0,3.799,0,8.08,1.137,.145,IRONWOOD,WOOD,.014)
	box(0,3.801,.084,7.905,.995,.044,TEAL,METAL,.011)
	word("BRIAR RUN",0,3.973,.118,.081,CREAM_TRIM,0.)
	word("HARDWOODS",0,3.485,.118,.044,SIGNAL,0.)
	for s in [-1,1]:
		box(s*3.294,3.8,.136,.743,.062,.045,SIGNAL,METAL)
		box(s*2.81,4.511,.234,.084,.071,.876,IRON,METAL)
		box(s*2.81,4.46,.61,.7,.153,.243,BAND,METAL,.014)
		box(s*2.81,4.369,.61,.603,.066,.193,BULB,CHINA,.008,1.21)
		emitter(s*2.81,3.76,1.04,5.2,.97,3)
	layer="roof"
	at(-7.6,0,depth)
	for i in 4:box(0,3.198-.098*i,.28+.56*i,6.715,.138,.561,TEAL,RIB,.009)
	layer="outside"
	box(0,-.039,1.178,6.74,.146,2.34,"a59783",BLOCK,.021)
	for s in [-1,1]:
		base(2.94*s,1.368,1.923,.212,2.746,.22,IRONWOOD,WOOD)
		box(2.94*s,.341,1.923,.361,.682,.397,"998978",BLOCK,.013)
	box(0,2.696,1.923,6.53,.372,.249,TEAL,WOOD,.017)
	word("WEIGH OFFICE",0,2.692,2.061,.039,CREAM_TRIM,0.)
	for x in [4.3,9.44]:
		base(x,.492,.48,.229,.984,.229,SIGNAL,METAL,.029)
		box(x,.738,.48,.234,.186,.241,BAND,METAL)

func build_wing():
	layer="outside"
	cyclone()
	# Mill equipment is visible through the open sides even before the office streams.
	at(-.414,0,0)
	band_saw()
	at(-5.476,0,0)
	carriage()
	at(4.442,0,0)
	rollers()
	for x in [-7.72,6.76]:
		at(x,0,-5.58)
		tag_item("sawmill_stock","Ván kê hong gió","utility",str(x),"rough",SOURCE+"build_wing")
		hit(0,.681,0,4.611,1.362,1.051)
		for j in 6:
			for s in [-1,1]:
				box(s*1.638,.066+.222*j,0,.164,.132,1.136,IRONWOOD,WOOD,.008)
				box(.036*sin(j*4.),.177+.222*j,s*.256,4.595+.106*cos(j+s),.093,.503,HONEY if j%3 else OAK,WOOD,.006)
		end_item()

func cyclone():
	# Coarse and fine sawdust are collected outside the working aisle.
	at(12.36,0,-4.41)
	tag_item("saw_filter","Bộ tách mùn cưa","utility","east","galvanized",SOURCE+"cyclone")
	hit(0,2.44,0,1.936,4.88,1.985)
	for s in [-1,1]:
		for j in [-1,1]:
			box(.881*s,2.136,.881*j,.161,4.272,.161,BAND,METAL,.013)
			box(.881*s,.169,.881*j,.289,.338,.283,"978d7c",BLOCK,.014)
		box(0,4.193,.881*s,1.91,.154,.172,OXIDE,METAL,.009)
		box(.881*s,4.004,0,.154,.168,1.91,OXIDE,METAL,.009)
	# Swaged horizontal courses and a visible inspection hatch.
	for i in 8:
		var span=.638+i*.199
		box(0,2.013+i*.292,0,span,.303,span,"989d98",METAL,.078)
	box(0,5.611,0,2.064,2.874,2.064,"a6aca6",METAL,.173)
	for y in [4.24,4.92,5.62,6.3,7.01]:
		box(0,y,0,2.132,.087,2.132,"697879",METAL,.039)
	for i in 4:
		var span=2.189-.438*i
		box(0,7.159+i*.186,0,span,.189,span,TEAL,METAL,.035)
	box(0,8.17,0,.647,.967,.647,"9faaa4",METAL,.055)
	box(0,8.686,0,1.08,.141,1.08,BAND,METAL,.029)
	box(0,5.618,1.058,.851,.871,.115,TEAL,METAL,.029)
	word("02",0,5.62,1.13,.053,CREAM_TRIM,0.)
	box(0,.792,0,1.469,1.49,1.459,OXIDE,RIB,.048)
	box(0,1.524,0,1.563,.111,1.543,IRON,METAL,.012)
	box(0,1.743,0,.409,.359,.41,BAND,METAL,.014)
	for s in [-1,1]:box(.493*s,.229,.731,.222,.151,.055,BAND,METAL,.013)
	box(.03,4.878,-1.372,.417,3.596,.431,SILVER,METAL,.034)
	box(.023,6.681,-1.166,.414,.411,.821,SILVER,METAL,.038)
	end_item()
	# The trunk is roof-mounted so that cutaway hides it along with the trusses.
	layer="roof"
	at(0,0,0)
	box(6.,3.218,-5.768,13.13,.406,.413,"889596",METAL,.032)
	box(-.414,3.218,-3.307,.416,.405,4.836,"899596",METAL,.031)
	for j in 6:
		box(.226+j*2.36,3.218,-5.768,.069,.452,.446,BAND,METAL,.011)
		if j<5:box(.226+j*2.36,3.938,-5.768,.047,1.169,.065,BAND,METAL,.009)
	layer="outside"

func age_lot():
	layer="wear"
	at(-9.39,0,depth+.309)
	for j in 3:box(0,1.239+.438*j,0,1.977,.203,.071,CEDAR,WOOD,.013)
	layer="greenery"
	at(10.82,0,depth)
	for j in 8:box(.103*cos(j),.176+.282*j,.169+.121*sin(j),.359,.328,.331,MOSS,CLOTH,.036)
	layer="story"
	at(6.83,0,depth+.33)
	box(0,1.124,0,3.716,.298,.096,OXIDE,WOOD,.012)
	word("ROAD CLOSED",0,1.124,.06,.034,CREAM_TRIM,0.)
	for s in [-1,1]:
		box(s*1.346,.552,0,.113,1.104,.144,HONEY,WOOD,.008)
		box(s*1.346,.069,0,.167,.138,.883,HONEY,WOOD,.009)
	hit(0,.621,0,3.71,1.242,.23)
	storm_shapes.append(solid.get_child(solid.get_child_count()-1))

func fit():
	fitted=true
	layer="decor"
	at(-9.884,.025,3.802,90.)
	desk()
	at(-5.647,.025,1.967,0.)
	furnishing_slot="tally"
	chest(1.417,3)

func band_saw():
	tag_item("headrig","Máy cưa vòng đứng","utility","cut","oxide",SOURCE+"band_saw")
	hit(0,1.636,.109,2.06,3.272,2.589)
	box(0,.151,0,2.18,.302,2.427,"696561",BLOCK,.024)
	for s in [-1,1]:
		box(s*.59,.521,0,.171,.57,2.236,BAND,METAL,.008)
		box(s*.495,.854,0,.953,.182,2.09,TEAL,METAL,.012)
	box(0,1.89,-.922,.662,3.312,.413,TEAL,METAL,.027)
	box(0,3.214,-.151,.608,.453,1.569,TEAL,METAL,.024)
	box(0,2.848,.347,.55,1.091,.653,OXIDE,METAL,.039)
	box(0,1.563,.319,.052,1.727,.166,SILVER,METAL,.007)
	box(0,2.253,.344,.318,.323,.428,SIGNAL,METAL,.014)
	box(0,.591,1.08,1.653,.42,.176,OXIDE,METAL,.016)
	for j in 8:box(-.573+j*.161,.584,1.178,.069,.249,.034,BAND,METAL)
	box(0,2.818,.685,.361,.327,.04,SIGNAL,METAL,.011)
	box(0,2.811,.714,.056,.213,.024,BAND,METAL)
	box(-.408,.53,1.221,.147,1.06,.201,BAND,METAL,.011)
	box(-.408,1.16,1.221,.481,.437,.251,TEAL,METAL,.017)
	box(-.408,1.167,1.361,.395,.337,.046,SILVER,METAL,.008)
	box(-.408,1.241,1.395,.314,.122,.025,BAND,METAL)
	for i in 3:box(-.529+i*.117,1.094,1.407,.081,.081,.059,[OXIDE,SIGNAL,TEAL][i],METAL,.013)
	end_item()

func carriage():
	tag_item("saw_carriage","Xe kẹp gỗ","utility","feed","oak",SOURCE+"carriage")
	hit(0,.724,0,7.736,1.448,1.77)
	for s in [-1,1]:
		box(0,.153,s*.644,7.711,.306,.228,BAND,METAL,.012)
		box(0,.341,s*.644,7.72,.077,.167,SILVER,METAL,.006)
	for i in 4:
		var x=-2.83+i*1.818
		box(x,.572,0,.41,.384,1.696,TEAL,METAL,.012)
		box(x,1.056,-.461,.154,1.12,.233,TEAL,METAL,.012)
		box(x,1.537,-.278,.117,.143,.514,SIGNAL,METAL,.011)
		box(x,.824,.225,.382,.147,.909,IRON,METAL,.009)
	box(.888,1.182,.149,5.658,.602,.62,"704731",WOOD,.123)
	for s in [-1,1]:box(.888+s*2.833,1.182,.149,.02,.475,.488,HONEY,WOOD,.008)
	end_item()

func rollers():
	tag_item("grading_table","Bàn lăn phân hạng","utility","grade","steel",SOURCE+"rollers")
	hit(0,.51,0,7.236,1.022,1.763)
	for s in [-1,1]:
		box(0,.773,.797*s,7.228,.212,.158,TEAL,METAL,.012)
		for x in [-3.,-.72,1.65,3.]:box(x,.363,.797*s,.144,.726,.144,TEAL,METAL,.012)
	for j in 19:
		box(-3.382+.376*j,.867,0,.197,.196,1.421,SILVER,METAL,.052)
	box(.58,1.051,.225,4.962,.177,.536,"d9a562",WOOD,.009)
	end_item()

func extend_yard(p,west_bay:=10.87):
	# Kept out of the isolated Lab footprint, like the school bus loop.
	for s in [-1,1]:
		for j in 3:
			var x=s*(14.79+(j%2)*.45)
			var z=-7.32+j*6.53
			var partial=shipping and s>0 and j==2
			var rise=1.418 if partial else (1.689+.469*(j%2)) if s<0 else (1.803+.31*(j%2))
			p.wall(x,rise*.5,z,5.63,rise,3.44)
			for a in [-1,1]:p.box(x+a*1.89,.116,z,.26,.232,3.62,IRONWOOD)
			if s<0:
				for i in 3+j%2:
					for t in 6-i:
						var zz=z+.571*(t-(5-i)*.5)
						var length=5.336+.198*cos(t*1.37-j+i)
						var h=.487+.469*i
						p.box(x,h,zz,length,.528,.528,["6a442f","875334","664937"][(t+j+i)%3])
						for d in [-1,1]:
							p.box(x+d*(length*.5+.011),h,zz,.022,.409,.416,"c08a4f")
			else:
				for i in (3 if partial else 5+j%2):
					p.box(x,.424+i*.31,z,5.629,.277,3.383,["b6804a","d59d5e","c59053"][(i+j)%3])
					for t in [-1,1]:p.box(x+1.88*t,.424+i*.31,z,.064,.314,3.427,BAND)
				if partial:
					for t in [-1,1]:p.box(x+1.88*t,1.211,z,.196,.087,3.281,HONEY)
					for t in 4:p.box(x+.183*cos(t),1.336,z+.161+.378*t,5.491,.173,.357,["c68d54","d6a56b"][t%2])
		for j in 3:
			p.box(-west_bay if s<0 else 10.87,.013,14.41+j*2.695,5.44,.026,.092,"e6d4ad")
	for segment in [[-16.35,-8.89],[-6.31,16.35]]:
		var span=segment[1]-segment[0]
		var center=(segment[0]+segment[1])*.5
		var n=ceili(span/2.36)
		for j in n+1:p.box(segment[0]+j*span/n,.752,26.34,.173,1.505,.173,IRONWOOD)
		for y in [.612,1.119]:p.box(center,y,26.288,span,.182,.095,HONEY)
		p.wall(center,.752,26.32,span,1.504,.32)
	# Leave sixteen metres from the truck lane to the outer house driveway.
	p.box(0,1.81,26.348,5.724,1.454,.258,TEAL)
	for s in [-1,1]:p.box(s*2.257,1.022,26.17,.224,2.044,.226,IRONWOOD)
	p.wall(0,1.81,26.02,5.72,1.455,.31)
	road_word(p,"BRIAR RUN",2.074,.078,CREAM_TRIM)
	road_word(p,"LUMBER",1.478,.044,SIGNAL)

func road_word(p,text,y,pitch,c):
	var start=-pitch*(6*text.length()-1)*.5
	for i in text.length():
		if not TYPE.has(text[i]):continue
		for j in 7:
			var bits=TYPE[text[i]][j]
			var run=0
			for k in 6:
				if k<5 and (bits & (16>>k)):run+=1
				elif run:
					p.box(start+(i*6+k-run*.5)*pitch,y+(3-j)*pitch,26.496,run*pitch,pitch,.042,c)
					run=0
