extends RefCounted
## Briar Run. Local +Z faces Mill Road. Keep a drive-through one-way
## truck circuit and the level gravel apron on the existing survey.
const GOLD="e3ac42"
const IRON="323c38"
const TEAL="2e5552"
const WOOD="745038"
const PALE="e1d1aa"

static func build(county):
	var p=county.p
	var lot=p.frame
	weigh_walk(p)
	for west in [true,false]:
		var center=-11.2 if west else 11.01
		var depth=18.4525 if west else 15.7575
		p.frame=lot.translated_local(Vector3(center,0,depth)).rotated_local(Vector3.UP,-PI*.5 if west else PI*.5)
		# Contact proxy outside the town's shade atlas. A recess beneath
		# both wheel tracks avoids painting through open arches.
		p.box(0,.003,0,1.679,.006,3.86,"665c50")
		p.box(0,.009,0,1.495,.007,3.63,"51473e")
		for s in [-1,1]:
			for end in [-1.,1.]:
				p.box(s*.764,.008,end*(1.39 if not west else 1.36),.302,.016,.382,"332e2a")
		if west:
			preload("mill_cars.gd").wagon(p,"648084",true)
		else:
			preload("mill_pickup.gd").pickup(p,"994436")
			# Canvas roll and wood handled maul in the short box.
			p.box(-.19,.845,-1.66,.57,.282,.706,"65613c")
			for z in [-1.88,-1.47]:p.box(-.19,.859,z,.589,.301,.058,"59402c")
			p.box(.265,.761,-1.576,.053,.115,1.087,"c29053")
			p.box(.265,.806,-1.119,.305,.178,.137,IRON)
		p.frame=lot
	# Two short cast-in-place pads, only under the stacked boards
	# and the scale approach. Leave the rest of the yard permeable.
	for z in [-8.28,-10.76]:
		for x in [5.42,8.28]:
			p.patch(x,z,2.829,2.451,"a49883" if z> -9 else "a59988",.002)
	# The new slab returns to the open bay alongside the lift.
	for i in 3:
		p.patch(2.322,-7.506-i*1.78,3.305,1.75,"ada08b" if i==1 else "a69784",.009)
	for x in [.55,3.85]:p.patch(x,-9.285,.081,5.221,GOLD,.016)
	for side in [-1,1]:
		p.patch(6.85+side*2.741,-9.49,.084,4.69,GOLD,.013)
		p.patch(6.85+side*2.19,-11.798,1.01,.078,GOLD,.013)
	preload("briar_dispatch.gd").build(p)
	p.frame=lot
	for s in [-1.,1.]:
		# Gate notices point towards approaching traffic. The exit has
		# two different faces as seen by arriving and leaving drivers.
		p.frame=lot.translated_local(Vector3(s*17.78,0,26.29))
		board(county,s<0.)
		p.frame=lot
		bumpers(p,s)
	p.frame=lot
	# Two surviving shade trees inside the old pasture fence, clear of
	# both sight triangles. The sign stands in the wide sunnier gap.
	for row in [[-680.36,14.71,9.89,3],[-653.51,14.55,7.84,2]]:
		var pt=Vector3(row[0],-.06,row[1])
		p.terrain.flora.street_tree(pt,row[2],.95,false,row[3])
		var local=lot.affine_inverse()*pt
		p.wall(local.x,1.98,local.z,.48,4.05,.48)
	# Scale guide on the inbound side. Driver reads it through the gap.
	p.box(-3.26,.596,10.51,.107,1.26,.137,WOOD)
	p.box(-3.26,1.229,10.51,1.127,.398,.125,TEAL)
	p.box(-3.26,1.025,10.51,1.126,.044,.124,GOLD)
	notice(county,"SCALE",Vector3(-3.26,1.238,10.585),.0067)
	p.wall(-3.26,.711,10.51,.309,1.46,.214)

static func weigh_walk(p):
	# Align the 1.56 m slab joints with the existing apron and flare
	# just past the two parking spaces. Keep the grass-side path dirt.
	p.patch(-7.6,13.25,1.56,8.91,"796952",.006)
	for i in 5:
		p.patch(-7.6,9.686+i*1.782,1.558,1.752,["b8ad98","b1a794","b4a994"][i%3],.023)
	p.patch(-7.6,18.315,1.56,1.218,"b7ab94",.021)
	p.patch(-7.6,19.562,1.557,1.237,"b1a794",.021)
	# The grate drains towards the yard, clear of the scale house threshold.
	p.patch(-7.61,9.54,1.332,.289,"43423a",.029)
	for i in 11:p.patch(-8.21+.12*i,9.54,.041,.286,"7c7669",.035)
	for x in [-8.18,-7.02]:
		p.patch(x,12.48,.063,4.925,"dac482",.029)
	# Split a strip of concrete off the trolley apron. The handling lane
	# crosses the threshold beside the office without a raised kerb.
	for i in 3:
		p.patch(-2.77+i*2.36,8.68,2.331,4.035,["a79987","ad9e89","aa9e8c"][i],.012)
	for x in [-3.81,2.971]:p.patch(x,8.66,.104,3.92,GOLD,.019)

static func bumpers(p,s):
	var x=-8.74 if s<0 else 8.47
	for z in [15.7575,18.4525]:
		p.box(x,.075,z,.243,.15,1.676,"a49780")
		for d in [-.51,.51]:
			p.box(x,.153,z+d,.242,.015,.244,"ddbd69")
			p.box(x,.164,z+d,.056,.01,.058,IRON)

static func board(county,inbound):
	var p=county.p
	for s in [-1.,1.]:
		p.box(s*.641,.861,0,.138,1.865,.153,WOOD)
		p.box(s*.641,.189,0,.201,.38,.213,"958976")
		p.box(s*.641,1.803,0,.155,.038,.179,"967457")
	p.wall(0,.931,0,1.516,1.865,.243)
	p.box(0,1.392,.115,1.791,.711,.109,PALE)
	p.box(0,1.392,.18,1.735,.652,.028,TEAL if inbound else "8d3a30")
	notice(county,"TRUCKS IN" if inbound else "EXIT ONLY",Vector3(0,1.463,.207),.00668)
	p.box(0,1.216,.204,1.48,.041,.019,GOLD)
	if inbound:
		# Turn toward the office after entering. In the reverse frame
		# (northbound driver's view) east is to the driver's right.
		p.box(0,.809,.118,1.601,.355,.104,WOOD)
		p.box(0,.807,.179,1.546,.309,.032,TEAL)
		notice(county,"OFFICE  >",Vector3(0,.813,.203),.00567)
		if "--old-lamps" not in OS.get_cmdline_user_args():
			# A hooded sign light only on the receiving side of the drive.
			for s in [-1.,1.]:
				p.box(s*.641,1.805,.37,.067,.066,.75,IRON)
			p.box(0,1.834,.754,1.593,.105,.214,TEAL)
			p.box(0,1.774,.731,1.412,.025,.116,PALE)
			p.box(0,1.785,.868,1.609,.091,.027,IRON)
			var bulb=SpotLight3D.new()
			bulb.name="Briar dispatch sign"
			bulb.visible=false
			bulb.light_color=Color("ffdfaa")
			bulb.spot_range=1.63
			bulb.spot_angle=59.
			bulb.spot_angle_attenuation=.54
			bulb.shadow_enabled=false
			bulb.distance_fade_enabled=true
			bulb.distance_fade_begin=19.
			bulb.distance_fade_length=9.
			bulb.transform=p.frame.translated_local(Vector3(0,1.73,.726)).rotated_local(Vector3.RIGHT,-.89)
			p.add_child(bulb)
	else:
		p.box(0,1.365,-.119,1.789,.632,.1,"8d3a30")
		p.frame=p.frame.rotated_local(Vector3.UP,PI)
		notice(county,"STOP",Vector3(0,1.37,.18),.0099)

# Paint follows ambient and sun. Unlit white glyphs were visible at night
# even after the office circuit and mill lights had been switched off.
static func notice(county,caption,position,pitch):
	var label=county.road_label(caption,position,pitch)
	label.shaded=true
	label.modulate=Color("f8ecd3")
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
