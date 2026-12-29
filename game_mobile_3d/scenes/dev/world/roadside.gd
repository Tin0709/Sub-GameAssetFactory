extends RefCounted
## Coordinate system for an approach: +Z faces the incoming driver.
## Reuse the street kit's 32 m batches, only text is distance limited.
var p
var county
const PATROL_MARKS=[
	[-380.5,-496.5,72,"FIRE WATCH"],[-394.5,-488.5,140,""],
	[-420.5,-481.5,90,""],[-499.5,-470.5,90,""],[-535.5,-474.5,90,""]
]

func build(owner):
	county=owner
	p=owner.p
	if owner.land.brow:
		preload("bishop_brow.gd").monument(county)
		for mark in preload("bishop_brow.gd").BLAZES:waymark(mark[0],mark[1],mark[2],mark[3])
	if owner.land.survey.has("bishop_trail"):
		waymark(667.5,39.5,170,"BANK ACCESS")
		waymark(-175.5,-318.5,17,"BISHOP TRAIL")
		waymark(-211.5,-417.5,-24,"")
		waymark(-245.5,-465.5,5,"OVERLOOK")
		waymark(-241.5,-511.5,-36,"PINE KNOB")
	if owner.land.survey.has("glade_trail"):
		waymark(-248.5,-512.5,27,"DEERLICK")
		waymark(-289.5,-506.5,90,"")
	if owner.land.survey.has("ledge_trail"):
		waymark(-571.5,-269.5,-56,"PINE KNOB")
		waymark(-532.5,-338.5,-43,"")
		waymark(-608.5,-376.5,68,"")
		waymark(-534.5,-419.5,-55,"")
		waymark(-595.5,-458.5,43,"")
		waymark(-573.5,-485.5,150,"TWIN LEDGES")
	if owner.land.survey.has("radio_track"):
		waymark(-615.5,394.5,28,"WINDING GAP")
	if owner.land.survey.has("lookout_trail") and "bare_patrol" not in OS.get_cmdline_user_args():
		for m in PATROL_MARKS:waymark(m[0],m[1],m[2],m[3])
		preload("patrol_tools.gd").new().install(p)
	for a in [
		[-323,24,0,"MILL RD"],[-75,24,0,"MILL RD"],[-46,24,180,"MILL RD"],
		[14,24,180,"MILL RD"],[37,24,0,"MILL RD"],[60,24,180,"MILL RD"],
		[119,24,0,"MILL RD"],[-46,-126,-90,"COUNTY 6"],[-46,-49,90,"COUNTY 6"],[14,-49,0,"OAK LN"],
		[60,-49,0,"OAK LN"],[-75,84,-90,"PARK ST"],[-75,84,90,"PARK ST"],[-323,84,90,"WEST END"],[37,84,-90,"COUNTY 6"],
		[37,84,90,"COUNTY 6"],[119,84,-90,"FARM LN"],[-75,143,180,"ELM ST"],
		[37,143,-90,"COUNTY 6"],[37,143,90,"COUNTY 6"]]:
		p.place(a[0],a[1],a[2])
		var span=6.25 if a[1]==24 else 5.55
		if a[1] in [84,143] and a[0] in [-75,37] and abs(a[2])==90:span=7.47
		# Set signs behind the sidewalk, leaving the stop bar in its lane.
		stop(a[3],span,5.623 if a[0]==-46 else 0.)
	for a in [[-362,24,-90],[257,24,90],[-46,-145,180],[37,205,0]]:
		p.place(a[0],a[1],a[2])
		speed()
	p.frame=Transform3D.IDENTITY
	# Walks follow the occupied side of each block, broken at side roads.
	for segment in [
		[-316,-78.21,88.08],[-71.8,33.12,88.08],[40.87,99,88.08],
		[-312,33.12,147.08],[40.87,111,147.08],
		[-42.5,78,-53.26],
		[-39,9.42,-44.83],[19,55,-44.83],[65,81,-44.83]]:
		walk(segment[0],segment[1],segment[2])
	# All six north-side homes face T intersections, not crossroads.
	# Link Oak's uninterrupted north walk to the four County 6 houses.
	p.place(-50.63,-46.75,90.)
	if p.station_lane() and "bare_june" not in OS.get_cmdline_user_args():
		# End the high walk before the kitchen vehicle crossing, z -13.6.
		walk(-33.15,40.25,0.)
	else:walk(-40.25,40.25,0.)
	# The original June sits almost at the curb. Pass its east windows
	# on a narrower path and connect the entrance along the shop windows.
	p.place(-49.704,7.775,90.)
	walk(-12.05,12.05,0.,1.297)
	p.frame=Transform3D.IDENTITY
	p.patch(-50.242,-5.389,2.309,2.222,"c6b6a0",.042)
	walk(-57.57,-50.352,10.117)
	p.patch(-57.654,10.117,.244,1.536,"c6b6a0",.041)
	zebra(-46.,-53.26,90.,7.)
	p.patch(-49.682,-53.26,.364,1.611,"bcae99",.043)
	# Two connecting walks along the through streets. Route pedestrians
	# across Elm at the T instead of emptying a crossing into a back lawn.
	for x in [-80.16,31.28]:
		var runs=[[x,30.15,80.65],[x,87.31,139.74]]
		if x>0:
			# Retain the church's shade trees, passing east of the first trunk
			# and west of the second. Two broad landing slabs make the turn.
			runs=[[33.15,30.15,38.],[x,39.71,80.65],[x,87.31,139.74]]
			p.patch(32.215,38.855,3.42,1.71,"bcae99",.044)
		for run in runs:
			p.place(run[0],(run[1]+run[2])*.5,90.)
			var span=(run[2]-run[1])*.5
			walk(-span,span,0.)
		p.frame=Transform3D.IDENTITY
		for z in [84.,143.]:
			zebra(x,z,0.,6.)
			p.patch(x,z-3.71,1.846,1.41,"bfb19c",.035)
	# Crossings meet the actual park, library and post office walks.
	for x in [-36.,4.,81.,64.]:
		zebra(x,84.,0.,6.)
		p.patch(x,80.36,1.85,1.42,"c2b49e",.042)
	for x in [-75.,37.]:zebra(x,88.08,90.,6. if x<0 else 7.)
	zebra(37.,147.08,90.,7.)
	for x in [14.,60.]:
		zebra(x,-44.83,90.,6.8 if x==14. else 6.)
		for side in [-1,1]:
			p.patch(x+side*4.16,-44.83,1.846,1.57,"c1b39f",.037)
	for x in [-36.,51.]:
		zebra(x,-49.,0.,6.4)
		for side in [-1,1]:
			p.patch(x,-49.+side*3.6,1.78,.891,"c7bdab",.035)
	for x in [-62.,-9.,29.,69.]:
		drain(x,86.65)
		drain(x,145.65)
	for x in [-288.,-214.,-127.]:
		drain(x,145.65)
		drain(x,86.65)

func zebra(x,z,yaw,width):
	p.place(x,z,yaw)
	var count=roundi(width/.85)
	var step=width/count
	for j in count:
		p.box(0,.021,(j-(count-1)*.5)*step,1.81,.016,.352,"e2debf")
	p.frame=Transform3D.IDENTITY

func waymark(x,z,yaw,title):
	p.place(x,z,yaw)
	p.frame.origin.y=county.land.ground(x,z)
	p.box(0,.64,0,.146,1.46,.146,"634633")
	p.box(0,1.384,0,.165,.043,.165,"ae8b5e")
	for sign in [-1,1]:
		p.box(0,.81,.075*sign,.085,.182,.012,"e9c160")
	if title.is_empty():return
	for row in 2:
		p.box(0,1.04+.135*row,.12,1.22,.131,.1,["553825","67442a"][row])
	for side in [-.54,.54]:
		p.box(side,1.105,.173,.031,.031,.013,"aea082")
	var words=county.road_label(title,Vector3(0,1.105,.18),.00355)
	if title=="FIRE WATCH":
		# The path hooks left behind a stone spur when approaching from the spring.
		p.box(0,1.389,.116,.574,.257,.091,"543925")
		p.box(.070,1.389,.171,.298,.052,.017,"ffcf6d")
		for i in 3:p.box(-.203+i*.048,1.389,.171,.048,.048+.064*i,.017,"ffcf6d")
	if title in ["PINE KNOB","TWIN LEDGES","BISHOP BROW","COUNTY 6"] or (title=="BANK ACCESS" and p.mill_block):
		words.shaded=true
		words.modulate=Color("f4e6c2")

func stop(street,offset,setback:=0.):
	var x=setback if setback>0. else 6.78 if street=="ELM ST" else 5.64 if offset>7. else 4.64
	p.box(x,1.439,offset,.094,3.02,.083,"767971")
	for i in 5:
		var width=[.46,.739,.8,.739,.46][i]
		p.box(x,1.88+i*.161,offset+.075,width,.161,.054,"ede6ce")
		p.box(x,1.88+i*.161,offset+.11,width-.06,.13 if i in [0,4] else .161,.032,"af3223")
	county.road_label("STOP",Vector3(x,2.21,offset+.131),.0056)
	p.box(x,2.87,offset+.06,1.81,.327,.096,"ede6ce")
	p.box(x,2.87,offset+.12,1.764,.293,.046,"20504a")
	county.road_label(street,Vector3(x,2.87,offset+.15),.0054)
	p.box(x,.055,offset,.235,.198,.237,"827b70")
	p.box(1.56,.013,offset-.14,2.71,.014,.237,"e1dbbf")

func speed():
	p.box(5.42,1.28,0,.09,2.74,.088,"777970")
	p.box(5.42,2.05,.07,.74,1.02,.065,"363c38")
	p.box(5.42,2.05,.11,.68,.96,.046,"e7e2d1")
	county.road_label("SPEED\nLIMIT",Vector3(5.42,2.26,.141),.0045).modulate=Color("272922")
	county.road_label("25",Vector3(5.42,1.88,.141),.009).modulate=Color("272922")

func walk(start,end,z,width:=1.55):
	var n=ceili((end-start)/2.25)
	var span=float(end-start)/n
	p.patch((start+end)*.5,z,end-start,width,"827767",.015)
	for i in n:
		p.patch(start+(i+.5)*span,z,span-.035,width-.03,["b9ae9d","c0b6a4","c4b9a8"][(i+int(abs(z)))%3],.047)

func drain(x,z):
	p.patch(x,z,.91,.545,"565552",.008)
	for i in 7:p.box(x-.355+.118*i,.023,z,.061,.023,.48,"2e3130")
