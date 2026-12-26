extends RefCounted
## A clear 2.12 × 4.89 m vehicle envelope between the tracks.
const SOURCE="../../world/motor_bay.gd::"
const RIDGES={"Mill-2":[1.63,0.],"Oak-2":[1.08,.72],"Laurel-4":[1.49,.0]}

static func cover_bay(k,run,w):
	var mid=k.depth-run*.5
	var cx=k.width+w*.5
	var roof=k.spec[12]
	k.layer="roof"
	# Continuous deck closes the old line of daylight at the rear and jambs.
	k.box(w*.5,2.637,0,w+.012,.21,run+.311,k.trim,k.WOOD,.012)
	k.box(w*.5,2.52,-run*.5,w,.08,.18,k.trim,k.WOOD)
	if k.address=="Elm-4":
		# The continuous street ridge is built with the residential shell.
		k.box(w*.5,2.79,run*.5+.174,w+.189,.202,.215,k.trim,k.WOOD,.011)
	elif k.address in RIDGES:
		var args=RIDGES[k.address]
		k.gable(cx,mid,run*.5+.32,w*.5+.209,2.885,args[0],roof,6,args[1],90.)
		k.at(cx,0,k.depth+.321)
		k.box(0,2.689,0,w+.317,.224,.178,k.trim,k.WOOD,.014)
		if k.address=="Oak-2":
			# Stepped hip. Pull the low fascia out over the opening.
			k.box(0,2.836,0,w+.376,.176,.211,roof,k.TAR,.014)
		else:
			k.box(0,3.211,-.049,1.166,.674,.167,k.trim,k.WOOD,.013)
			for j in 4:k.box(0,3.016+j*.128,.04,.935,.081,.083,k.accent,k.WOOD,.007)
			if k.address=="Laurel-4":
				k.box(0,3.183,.047,.093,.587,.111,k.trim,k.WOOD,.009)
				for s in [-1,1]:k.box(s*1.127,2.853,-.099,.18,.295,.208,k.accent,k.WOOD,.011)
	else:
		k.at(cx,0,mid)
		k.box(0,2.761,0,w+.49,.168,run+.74,roof,k.RIB,.012)
		if k.address=="Laurel-1":
			# Raised row of transom lights, a flat projecting brow.
			k.box(0,3.049,0,w+.13,.401,run+.33,k.paint,k.BRICK)
			k.box(0,3.308,0,w+.42,.142,run+.69,k.accent,k.METAL,.012)
			for i in 5:
				k.box((i-2)*.652,3.04,run*.5+.181,.589,.32,.064,k.trim,k.WOOD,.009)
				k.box((i-2)*.652,3.04,run*.5+.224,.513,.237,.046,"3b5455",k.GLAZE)
		else:
			for s in [-1,1]:
				k.box(0,2.826,s*(run*.5+.335),w+.531,.366,.16,k.accent,k.RIB,.012)
				k.box(0,3.019,s*(run*.5+.335),w+.593,.082,.202,k.trim,k.METAL,.009)
				k.box(s*(w*.5+.164),2.835,0,.134,.324,run+.5,k.accent,k.RIB,.008)
	k.at(cx,0,mid)
	k.tag_item("shop_light","Đèn tuýp garage","light","motor","double",SOURCE+"cover_bay","Garage")
	k.box(0,2.477,-.97,1.37,.112,.339,k.IRON,k.METAL,.009)
	for s in [-1,1]:k.box(0,2.386,-.97+s*.086,1.24,.071,.081,k.BULB,k.CHINA,.014,1.36)
	k.emitter(0,2.22,-.97,4.21,1.41,1)
	k.end_item()

static func lean_to(k,run,w):
	# Timber and corrugated variants. Close the back to the stepped roof.
	var wood=k.address in ["Ridge-7","Oak-6"]
	var shade=k.accent if wood else k.trim
	var material=k.WOOD if wood else k.METAL
	var pitch=(w+.4)/6.
	for j in 6:
		var top=2.93-.064*j
		var x=(j+.5)*pitch
		k.box(x,top,0,pitch,.147,run+.6,k.spec[12],k.RIB,.015)
		k.box(x,(top+2.23)*.5,-run*.5,pitch,top-2.38,.149,k.paint,k.WOOD)
		k.box(x,top-.084,run*.5+.243,pitch,.21,.129,shade,material,.009)
	k.box(w*.5,2.337,-run*.5,w,.105,.187,shade,material,.008)
	for s in [-1,1]:
		k.box(w-.14,2.51,s*(run*.5-.14),.29,.097,.25,shade,material)
		if wood:
			for j in 3:
				k.box(w-.14,2.075+j*.136,s*(run*.5-.331-j*.118),.162,.166,.302,shade,k.WOOD,.009)
		elif k.address=="Elm-6":
			k.box(w-.14,2.227,s*(run*.5-.14),.32,.118,.303,k.accent,k.METAL,.009)
	if k.address in ["Elm-1","Ridge-2"]:
		k.box(w+.398,2.533,0,.107,.143,run+.624,shade,material,.012)
		for j in 4:k.box(w+.189,2.489,(j-1.5)*1.83,.446,.066,.075,shade,material)

static func equip(k,run,w):
	var finish=k.address in ["Oak-2","Elm-6","Laurel-1","Ridge-7"]
	var center=k.width+w*.5
	var z=k.depth-run+.428
	k.layer="outside"
	k.at(center,0,z)
	k.tag_item("motor_storage","Tủ dụng cụ gara" if finish else "Kệ đồ nhà xe","utility","motor","drawers" if finish else "rack",SOURCE+"equip","Garage" if k.address in k.Frontage.ENCLOSED else "Hiên xe")
	k.hit(0,.491,0,2.438,.982,.55)
	var steel="4a5550" if finish else k.WALNUT
	var color="9d3e30" if k.address in ["Oak-2","Elm-6"] else "47646a"
	for s in [-1,1]:
		for side in [-1,1]:k.box(s*1.143,.465,side*.204,.103,.929,.104,steel,k.METAL if finish else k.WOOD,.007)
	k.box(0,.947,0,2.464,.099,.572,k.HONEY,k.WOOD,.01)
	k.box(0,.181,0,2.25,.076,.491,steel,k.METAL)
	if finish:
		k.box(0,.558,0,2.144,.673,.438,color,k.METAL,.011)
		for s in [-1,1]:
			for i in 3:
				k.box(s*.534,.332+i*.219,.221,1.022,.191,.057,color,k.METAL,.008)
				k.box(s*.534,.363+i*.219,.259,.693,.034,.036,"ada99e",k.METAL,.005)
	else:
		for i in 3:
			var x=(i-1)*.644
			k.box(x,.448,0,.516,.456,.406,["997044","726148","ac8358"][i],k.WOOD,.006)
			k.box(x,.56,.209,.188,.063,.023,"e4d7bb",k.CLOTH)
			k.box(x,.689,0,.544,.066,.433,k.CEDAR,k.WOOD,.005)
	k.box(0,1.568,-.286,2.357,1.147,.126,k.CEDAR,k.WOOD,.011)
	for i in 5:
		var x=-.878+i*.214
		k.box(x,1.685,-.183,.047,.096,.103,k.IRON,k.METAL,.008)
		k.box(x,1.493+i*.026,-.111,.043,.433-i*.042,.042,"b4aea3",k.METAL)
		k.box(x,1.696,-.102,.133,.052,.053,"8d9794",k.METAL)
		for s in [-1,1]:k.box(x+s*.048,1.74,-.104,.03,.081,.051,k.SILVER,k.METAL)
	for j in 3:
		var x=.332+j*.278
		k.box(x,1.178,.028,.202,.363,.229,[color,k.IRON,k.HONEY][j],k.METAL,.016)
		k.box(x,1.389,.028,.129,.071,.162,k.IRON,k.METAL,.007)
		k.box(x,1.192,.151,.152,.141,.023,k.LINEN,k.CLOTH)
	k.end_item()
