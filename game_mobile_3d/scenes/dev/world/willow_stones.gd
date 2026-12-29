extends RefCounted
## Family plot. The caller supplies a ground frame with +Z facing the path.
static func place(b,index:int):
	var ground=b.frame
	var layer=b.layer
	var stamp=b.stamp
	match index:
		0,1:
			# Matching stepped shoulders and a small cross cut above the ruling.
			var top:=.89 if index==0 else .79
			var tint:="ada99c" if index==0 else "bab6a9"
			b.box(0,.046,0,.842,.164,.437,"827f74",b.STONE,.018)
			b.box(0,.166,0,.721,.084,.328,"99968b",b.STONE,.009)
			b.box(0,(top+.20)*.5,0,.622,top-.20,.226,tint,b.STONE,.014)
			b.box(0,top+.042,0,.478,.091,.212,tint,b.STONE,.01)
			b.box(0,top+.114,0,.306,.061,.206,tint,b.STONE,.009)
			b.hit(0,(top+.12)*.5,0,.682,top+.12,.31)
			b.stamp=false
			_cross(b,top-.138,.114,"555750")
			b.box(0,top-.267,.114,.442,.013,.005,"747468",b.STONE)
			if index==0:
				_hale(b,top-.385)
			else:
				# A paired leaf below the rule.
				for side in [-1,1]:
					b.frame=ground*Transform3D(Basis(Vector3.BACK,side*.52),Vector3(side*.056,top-.354,.114))
					b.box(0,0,0,.121,.033,.005,"66695a",b.STONE)
				b.frame=ground
				_moss(b,-.233,.206,.113)
		2:
			# A split slab has settled sideways, exposing its thicker heel.
			b.frame=ground*Transform3D(Basis(Vector3.BACK,.106),Vector3.ZERO)
			b.box(0,.118,0,.558,.36,.278,"736e60",b.STONE,.026)
			b.box(.019,.377,0,.451,.184,.242,"827c6d",b.STONE,.023)
			b.box(.066,.503,-.006,.281,.093,.209,"8b8473",b.STONE,.018)
			b.hit(0,.253,0,.493,.526,.269)
			b.stamp=false
			_moss(b,.126,.298,.121)
			_moss(b,-.181,.033,-.139)
		3:
			b.box(0,.426,0,.398,.962,.151,"c7bea6",b.STONE,.016)
			b.box(0,.94,0,.455,.078,.208,"afa995",b.STONE,.011)
			b.box(0,1.004,0,.357,.056,.168,"c8bea9",b.STONE,.009)
			b.hit(0,.507,0,.415,1.014,.19)
			b.stamp=false
			_cross(b,.694,.076,"827b6c")
			_moss(b,.112,.015,.076)
		4:
			b.box(0,.042,0,.874,.146,.469,"626662",b.STONE,.013)
			b.box(0,.367,0,.745,.515,.281,"474e50",b.STONE,.018)
			b.hit(0,.31,0,.776,.62,.329)
			b.stamp=false
			_cross(b,.393,.141,"d4d2c6")
			for side in [-1,1]:
				b.box(.211*side,.424,.141,.171,.012,.005,"aaaead",b.STONE)
	b.frame=ground
	b.layer=layer
	b.stamp=stamp

static func _cross(b,y,z,tint):
	b.box(0,y,z,.032,.19,.005,tint,b.STONE)
	for side in [-1,1]:
		b.box(.041*side,y+.031,z,.05,.032,.005,tint,b.STONE)

static func _moss(b,x,y,z):
	b.box(x,y+.024,z,.113,.048,.008,"666c46",b.STONE)
	b.box(x-.022,y+.065,z,.044,.034,.008,"858454",b.STONE)
	b.box(x+.044,y+.057,z,.024,.018,.008,"999562",b.STONE)

static func _hale(b,y):
	# Thirteen straight cuts share the stone batch instead of one box per glyph row.
	for x in [-.19,-.119,-.082,-.011,.026,.134]:
		b.box(x,y,.114,.018,.115,.005,"494b46",b.STONE)
	for cut in [Vector2(-.1545,0),Vector2(-.0465,0),Vector2(-.0465,.048),
			Vector2(.0615,-.048),Vector2(.1695,-.048),Vector2(.1695,0),Vector2(.1695,.048)]:
		b.box(cut.x,y+cut.y,.114,.053,.018,.005,"494b46",b.STONE)
