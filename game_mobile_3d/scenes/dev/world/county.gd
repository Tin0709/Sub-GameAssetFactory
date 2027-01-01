extends RefCounted
## County extensions to the existing CP10.6 street and farm modules.
var p
var land
func build(plan):
	p=plan
	land=plan.terrain
	p.add_child(p.outbreak)
	p.frame=Transform3D.IDENTITY
	for lot in land.survey.lots:lot_home(lot)
	for parcel in preload("homestead.gd").BLOCKS:lot_home(parcel,true)
	# A/B keeps the graded terrain and camera coordinates identical.
	var flags=OS.get_cmdline_user_args()
	var vacant="perf" in flags and "valley_cost" in flags and "vacant_site" in flags
	for parcel in preload("homestead.gd").CIVIC_SITES:
		if vacant and parcel[0].begins_with("SV-"):continue
		lot_home(parcel,true)
	if preload("homestead.gd").rebuilt():
		lot_home(preload("homestead.gd").MEDICAL_SITE,true)
		p.community=p.yards.back()[2]
		preload("clinic_court.gd").new().build(p)
		preload("clinic_green.gd").new().build(p)
	else:
		legacy_clinic()
	if not vacant:preload("station_yard.gd").new().build(p)
	if land.mode=="World" and "bare_den" not in flags:preload("pond_den.gd").new().install(p)
	if land.mode=="World" and "bare_gauge" not in flags:preload("flood_record.gd").new().install(p)
	if land.mode=="World" and "bare_hale" not in flags:preload("willow_rest.gd").new().install(p)
	if land.mode=="World" and "bare_pickup" not in flags:preload("ridge_pickup.gd").new().install(p)
	if land.mode=="World" and "bare_intake" not in flags:preload("holloway_intake.gd").new().install(p)
	if land.bolt_ridge:preload("bolt_ridge.gd").new().install(p)
	if land.mercer_turn:preload("mercer_turn.gd").new().install(p)
	if land.fern_stop:preload("fern_stop.gd").new().install(p)
	bridge(-46,-189,90,false)
	bridge(654,24,0,false)
	if land.mode=="World" and "bare_grist" not in flags:preload("grist.gd").new().install(p)
	if land.survey.has("ledge_trail"):preload("ledge_span.gd").build(p)
	if land.split_walk:preload("willow_split.gd").new().install(p)
	if land.redbud:preload("swing.gd").build(p)
	if land.rested_pasture:preload("willow_trough.gd").new().install(p)
	if land.mode=="World" and "bare_drill" not in flags:preload("bishop_drill.gd").new().install(p)
	if land.mode=="World" and "bare_rake" not in flags:preload("meadow_rake.gd").new().install(p)
	if land.survey.has("quarry"):
		preload("slate_gate.gd").build(p)
		if "bare_tank" not in flags:preload("slate_wagon.gd").build(p)
		preload("slate_belt.gd").build(p)
		preload("slate_digger.gd").build(p)
		preload("slate_spoil.gd").build(p)
		preload("slate_slip.gd").build(p)
		if "bare_sump" not in flags:preload("slate_sump.gd").new().install(p)
		if "bare_ring" not in flags:preload("slate_ring.gd").new().install(p)
		preload("slate_margin.gd").build(p)
		preload("slate_weigh.gd").build(p)
		preload("slate_wash.gd").new().install(p)
	bridge(214,-138,90,true)
	if land.survey.has("radio_track"):
		preload("radio_yard.gd").build(p)
		preload("laurel_bend.gd").new().install(p)
	preload("roadside.gd").new().build(self)
	preload("fork_field.gd").new().build(self)
	if land.mode=="World" and "bare_stand" not in flags:preload("oakes_honor.gd").new().install(p)
	if land.mode=="World" and "bare_gourd" not in flags:preload("oakes_patch.gd").new().install(p)
	if land.mode=="World":preload("willow_rise.gd").build(p)
	if land.survey.has("canoe_trail"):
		preload("hemlock_pier.gd").build(p)
		preload("paddle_sign.gd").build(p)
	if land.survey.has("camp_trail"):preload("hemlock_camp.gd").build(p)
	for pair in [[-890,-115],[242,623],[678,1095]]:
		var line=[]
		for i in range(pair[0],pair[1],33):
			var pole=i
			for off in range(-5,6):
				if land.kind(i+off,30) in [9,10]:
					pole=i+(-6 if off>=0 else 6)
					break
			line.append(Vector2(pole,30))
		if pair[0]<0:line.append(Vector2(-87,29.25))
		elif pair[0]==242:
			line.push_front(Vector2(217,29.25))
			# Set back from the creek cut, span the channel in one pull.
			line.append_array([Vector2(636,30),Vector2(678,30)])
		# The same service pole terminates the bridge span and starts
		# the east run. Keep it in the grass return, outside both stalls.
		if p.mill_block and "bare_landing" not in OS.get_cmdline_user_args():
			var tap=line.find(Vector2(678,30))
			if tap>=0:line[tap]=Vector2(672,30)
		p.poles(line)
	var lamps=[[-265,29],[-199,29],[-133,29],[-82,89.7],[42,137],[103,137],
			[-316,29],[-315,89.7],[-315,148.7],[-228,148.7],[-128,148.7],[-82,148.7],
			[-40,-44],[8,-44],[55,-44],[113,89.7],[43,89.7],[-4,78.7],[127,30]]
	# Reuse the existing pole, pool grid and power circuit at the June crossing.
	if p.mill_block:lamps.append([-58.,29.25])
	for a in lamps:
		if p.pole_positions.has(Vector2(a[0],a[1])):
			# Oak Lane uses the existing crossarm poles above the phone line.
			p.box(a[0],6.955,a[1],.31,.41,.306,"454e50")
		else:
			p.box(a[0],.19,a[1],.34,.48,.34,"69675e")
			p.box(a[0],3.55,a[1],.17,7.1,.17,"44474a")
			p.wall(a[0],3.5,a[1],.245,7.,.245)
		var side=1. if a[1] in [137,78.7] else -1.
		p.box(a[0],7.,a[1]+side,.14,.124,2.1,"707577")
		p.box(a[0],6.92,a[1]+2.*side,.63,.23,1.14,"4a5457")
		p.box(a[0],6.76,a[1]+2.*side,.51,.115,.94,Color(1.,.904,.676,.79))
		# The cap blocks uplight. Keep its ground footprint in sync with
		# lamplight.gdshaderinc where the renderer fades out distant bulbs.
		var lamp=SpotLight3D.new()
		p.add_child(lamp)
		lamp.position=Vector3(a[0],6.5,a[1]+2.*side)
		lamp.spot_range=16
		lamp.spot_attenuation=.74
		lamp.spot_angle=69.
		lamp.spot_angle_attenuation=.39
		lamp.rotation.x=-PI/2.
		lamp.light_color=Color("ffb862")
		lamp.light_energy=2.2
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=52
		lamp.distance_fade_length=15
		p.streetlamps.append(lamp)
	orchard()
	mill_green()
	for a in [[310,18,29],[386,14,30],[332,45,41],[134,117,17],[-580,75,44],[-515,-2,38],[220,318,46],[872,81,32]]:
		fence(a[0],a[1],a[2])
	p.frame=Transform3D.IDENTITY
	var gate=preload("road_gate.gd")
	for post in gate.POSTS:
		var barrier=gate.new()
		p.outbreak.add_child(barrier)
		barrier.build(post)
	p.outbreak.hide()

func legacy_clinic():
	p.clinic=preload("../building/building_lab_clinic.gd").new()
	p.add_child(p.clinic)
	p.clinic.position=Vector3(-150,.015,-10)
	var status=p.clinic.load_model()
	if status!=OK:
		push_warning("Local Creek Clinic missing, plot reserved")
		p.clinic.free()
		p.clinic=null
	else:
		print("CLINIC ",p.clinic.geometry_count)
		if p.mill_block and "plain_clinic" not in OS.get_cmdline_user_args():
			if not preload("clinic_green.gd").widen(p.clinic):push_warning("Check clinic planter dimensions before routing patients")
		p.wire_clinic()
		var exterior=preload("clinic_range.gd").new()
		if exterior.build(p.clinic):p.clinic_range=exterior
		else:exterior.free()
		for lamp in p.clinic.find_children("*","Light3D",true,false):
			lamp.distance_fade_enabled=true
			lamp.distance_fade_begin=33
			lamp.distance_fade_length=9
	if p.mill_block and "plain_clinic" not in OS.get_cmdline_user_args():
		preload("clinic_green.gd").new().build(p)

func road_label(words,xyz,sz,parent=null):
	var l=Label3D.new()
	var node=parent if parent else p
	node.add_child(l)
	l.text=words
	l.pixel_size=sz
	l.font_size=39
	l.outline_size=0
	l.visibility_range_end=58.
	l.transform=(Transform3D.IDENTITY if parent else p.frame).translated_local(xyz)
	return l
func bridge(x,z,rot,wood):
	p.place(x,z,rot)
	var w=3.8 if wood else 8.87
	var span=32. if wood else 28.
	var y=1.54 if wood else .036
	land.spans.append(p.frame*AABB(Vector3(-span*.5,y-.5,-w*.5),Vector3(span,1.,w)))
	p.box(0,y-.284,0,span,.535,w,"735336" if wood else "776f63")
	p.wall(0,y-.257,0,span,.52,w)
	preload("deck_occluder.gd").add_to(p,p.frame.translated_local(Vector3(0.,y-.24,0.)),span,w,.24)
	if wood:
		for i in 80:p.box(i*.4-15.8,y-.02,0,.389,.082,w,"956949" if i%3 else "a07851")
	else:
		# Reserve an opaque deck ID above the dirt lanes, below plain trim.
		var deck=Color("626061")
		if p.street_daylight:deck.a=254./255.
		p.box(0,y-.04,0,span,.086,w-.29,deck)
	for s in [-1,1]:
		if not wood:
			p.box(0,y+.008,s*.134,span,.009,.106,"edba53")
			p.box(0,y+.008,s*(3.66 if rot==0 else 3.18),span,.009,.138,"dfdac1")
		preload("deck_occluder.gd").rail(p,y+.83,s*(w*.5-.13),span,.21,.17,"84583c" if wood else "b7b6aa")
		p.wall(0,y+.48,s*(w*.5-.13),span,.95,.17)
		for i in range(0,int(span)+1,2):
			p.box(i-span*.5,y+.39,s*(w*.5-.13),.17,1.11,.19,"5c4b39" if wood else "8e928d")
	preload("abutments.gd").new().build(p,land,wood,y,w,span)
	p.frame=Transform3D.IDENTITY

func lot_home(lot,urban:=false):
	var id=lot[0]
	var x=lot[1]
	var z=lot[2]
	var yaw=lot[3]
	p.place(x,z,yaw)
	var postal=id=="Oak-PO"
	var source=preload("lot_factory.gd").create(id)
	p.add_child(source)
	if id in ["Pine-R","Pond-F","Slate-Q","Slate-P","Camp-L","Camp-H","Camp-A","Camp-W","Pine-T","Gap-R","Camp-S"] or id.begins_with("SV-"):p.frame.origin.y=land.ground(x,z)
	source.transform=p.frame
	const Elm=preload("elm_fronts.gd")
	var front=p.mill_block and id in Elm.FAMILIES and "old_elm" not in OS.get_cmdline_user_args()
	const Drives=preload("family_paths.gd")
	var garden=p.mill_block and id in Drives.LOTS and "old_west" not in OS.get_cmdline_user_args()
	if urban or front or garden:
		var flags=OS.get_cmdline_user_args()
		source.leaf_trays=not ("open_gardens" in flags or "box_rows" in flags or "box_tray" in flags)
	var dispatch=id=="Mill-Y" and p.mill_block and "bare_briar" not in OS.get_cmdline_user_args()
	if dispatch:source.shipping=true
	source.build_lot(id,true)
	p.yards.append([id,Vector2(x,z),source,p.pool.size()])
	p.pool.append(source)
	var dst=32. if yaw==90 else absf(z-(143. if id.begins_with("Elm") else 84. if id.begins_with("Laurel") else 24.))
	var dist=dst-(3.5 if yaw==90 else 3. if id.begins_with("Elm") or id.begins_with("Laurel") else 4.)
	if urban:
		dist=lot[4]
		p.reserve(0,1.,source.width*2.+1.,source.depth*2.+4.)
		p.shade(0,0,source.width*2.,source.depth*2.,1.4,.74)
		p.buildings+=1
	if id in ["Mill-M","Slate-Q","Slate-P","Camp-L","Camp-H","Camp-A","Camp-W","Pine-T","Gap-R","Camp-S"] or id.begins_with("SV-"):
		p.frame=Transform3D.IDENTITY
		return
	if id=="Mill-Y":
		source.extend_yard(p,11.27 if dispatch else 10.87)
		if dispatch:preload("briar_yard.gd").build(self)
		p.frame=Transform3D.IDENTITY
		return
	if id=="Pond-F":
		preload("pond_walk.gd").build(p)
		p.frame=Transform3D.IDENTITY
		return
	if id=="Farm-C":
		for j in 17:
			var run=3.72+j*.759
			var lateral=2.5-2.413*smoothstep(11.2,16.25,run)
			p.patch(lateral,run,1.48+.153*cos(j),1.26,"a5885c",-.059+.003*(j%3))
			p.patch(lateral+.069*sin(j),run,.96+.154*cos(3*j),.696,"b59a70",-.043)
		p.frame=Transform3D.IDENTITY
		return
	if id=="Farm-G":
		# Compacted spur to the south row. Let hand carts reach the beds
		# from the east edge of the unloading pad.
		p.patch(0,7.26,1.77,2.39,"b9a37c",-.053)
		p.patch(1.013,10.09,8.24,3.34,"a6906e",-.052)
		p.patch(-3.56,12.58,6.81,1.72,"baa27c",-.051)
		p.patch(-2.26,11.12,1.62,1.29,"baa27c",-.046)
		p.patch(3.96,14.08,2.526,4.66,"a89271",-.045)
		for side in [-1.,1.]:
			p.patch(1.29,10.02+side*.859,7.23,.288,"947e5f",-.041)
			p.patch(3.97+side*.844,14.04,.313,4.61,"91795d",-.037)
		p.frame=Transform3D.IDENTITY
		return
	if id=="Six-P":
		p.patch(0,6.24,10.75,2.35,"bdad92",.006)
		p.frame=Transform3D.IDENTITY
		return
	if id=="Farm-S":
		p.patch(0,7.52,5.24,7.321,"a28360",-.053)
		for side in [-1,1]:p.patch(side*.895,7.63,.313,7.137,"937853",-.044)
		p.frame=Transform3D.IDENTITY
		return
	if id=="Maple-H":
		p.patch(0,6.96,5.1,3.61,"bcae93",-.018)
		for k in range(-2,3):
			p.box(k*.872,-.002,7.49,.081,.019,2.22,"9e6548")
		p.patch(-8.94,.21,4.13,15.83,"817974",-.027)
		p.patch(-6.966,6.94,6.612,1.78,"bcae93",-.016)
		p.patch(-2.95,6.94,1.42,1.782,"bcae93",-.019)
		p.patch(-8.79,8.34,3.94,1.82,"89827a",-.022)
		p.patch(-2.11,-6.448,9.91,1.71,"ad9b82",-.028)
		p.frame=Transform3D.IDENTITY
		return
	if id=="Park-S":
		preload("school_grounds.gd").build(self)
		p.frame=Transform3D.IDENTITY
		return
	if id=="Park-L":
		# Drop-off lay-by beside the south walk. Vehicles enter from Park,
		# and the reading garden retains a separate pedestrian route.
		p.patch(0,-6.11,2.28,2.62,"c6aa79",-.02)
		p.patch(-10.83,5.75,5.86,10.49,"887f70",-.024)
		p.patch(-7.34,8.25,1.29,1.72,"c3b598",-.012)
		for j in 3:p.box(-13.51+2.69*j,.004,3.28,.112,.014,5.12,"f2dfa8")
		for j in 2:
			var u=-12.167+j*2.69
			p.box(u,.076,1.32,1.89,.182,.272,"ccb79c")
			p.wall(u,.08,1.32,1.89,.16,.272)
		p.frame=Transform3D.IDENTITY
		return
	if id=="Mill-B":
		for i in 3:
			p.box(-7.4+i*2.72,.013,11.99,.096,.019,5.08,"ece0bf")
		for x0 in [-6.04,-3.32]:
			p.box(x0,.074,9.69,1.67,.158,.24,"968a71")
			p.wall(x0,.08,9.69,1.67,.16,.24)
		if p.mill_block and "bare_landing" not in OS.get_cmdline_user_args():
			preload("east_landing.gd").build(p)
		p.frame=Transform3D.IDENTITY
		return
	if id=="Six-W":
		p.reserve(0,-8.75,11.,11.)
		p.shade(0,-8.75,6.,6.,2.1,.41)
		p.frame=Transform3D.IDENTITY
		return
	if id=="Pine-R" or id.begins_with("Farm-"):
		p.frame=Transform3D.IDENTITY
		return
	if id=="Mill-L":
		# Public bays open toward Mill, never across the engine apron.
		p.reserve(0,14.,9.39,12.)
		# Foot connection to the east side of the clinic car park.
		p.patch(-6.39,7.64,4.02,1.613,"c9bfa9",.002)
		for i in 3:p.box(-7.808+1.424*i,.011,7.64,.019,.01,1.598,"948b7c")
		p.patch(-1.239,14.167,6.648,11.688,"797776",-.038)
		p.patch(2.428,14.217,1.857,11.571,"c9bfa9",.002)
		for x0 in [-3.993,-1.291,1.411]:
			p.box(x0,-.026,11.888,.091,.015,5.234,"e4d4b1")
		for x0 in [-2.636,.054]:
			p.box(x0,.039,9.481,1.756,.158,.244,"beafa1")
			p.wall(x0,.039,9.481,1.756,.158,.244)
		for i in 7:p.box(2.428,.011,9.01+i*1.713,1.81,.01,.019,"8f8673")
		p.frame=Transform3D.IDENTITY
		return
	if id=="Main-B":
		p.patch(0.,7.691,7.526,1.903,"cbb99c",.003)
		for j in range(-2,3):p.box(j*1.427,.015,7.713,.019,.009,1.805,"82796b")
		p.patch(.0,-10.146,1.65,6.71,"b09975",-.047)
		p.patch(2.317,-13.043,6.26,1.577,"b09975",-.045)
		p.patch(5.279,-18.737,1.604,12.334,"b99f74",-.049)
		p.frame=Transform3D.IDENTITY
		return
	if id=="Main-W":
		p.patch(0.,9.61,13.58,2.87,"c8bba2",.009)
		for j in 7:p.box(-5.89+j*1.973,.018,9.66,.021,.009,2.71,"7b766e")
		p.frame=Transform3D.IDENTITY
		return
	if id=="Mill-G":
		p.patch(-7.,14.64,1.848,11.62,"bfb69f",.003)
		for stripe in [-13.65,-10.91,-8.17,-5.91,-3.17]:
			p.box(stripe,-.046,17.2,.107,.016,5.2,"e7b047")
		for axle in [-.53,6.25]:
			for s in [-1,1]:
				if not p.mill_block or "old_east" in OS.get_cmdline_user_args():
					p.patch(axle+s*.845,14.83,.241,10.95,"716d69",-.052)
					continue
				var wear=.21*s if axle>0 else -.16*s
				for segment in [[7.43,.98,.246,"706d66"],[9.08,1.87,.183,"827e78"],[10.57,.74,.261,"8c8982"],[12.56+wear,1.61,.211,"898780"],[15.63+wear,1.96,.165,"908d86"]]:
					p.patch(axle+s*.845,segment[0]+3.,segment[2],segment[1],segment[3],-.058)
		p.frame=Transform3D.IDENTITY
		return
	if id=="Mill-D":
		p.patch(0.,12.13,1.86,7.27,"cec5af",.008)
		for i in 5:p.box(0.,.023,8.98+i*1.55,1.85,.012,.023,"756e62")
		p.frame=Transform3D.IDENTITY
		return
	if front:
		Elm.new().lay(p,source)
	elif garden:
		Drives.new().build(p,source,dist,lot)
	elif p.mill_block and id in Drives.ROAD and "old_mill_lawns" not in OS.get_cmdline_user_args():
		Drives.new().roadside(p,source,dist)
	else:
		var mid=(dist+11.)/2.
		p.patch(source.entrance,mid,1.77,dist-11.,"c3b598",.006)
		if postal:
			p.patch(0,8.61,16.75,1.88,"cebe9e",.016)
			p.patch(-14.15,2.5,12.18,20.6,"827d74",.002)
			for j in 5:
				p.box(-10.88,.017,-3.75+2.67*j,5.1,.02,.112,"e5d9ae")
				if j<4:p.box(-8.72,.115,-2.42+2.67*j,.26,.22,1.72,"d9ae59")
			p.patch(-4.82,-7.91,13.21,5.48,"998f82",.003)
			p.patch(-8.,-.52,1.41,15.9,"cabc9f",.022)
			p.patch(-8.14,8.55,1.7,1.99,"cabc9f",.024)
			p.frame=Transform3D.IDENTITY
			return
		if source.spec[7]=="car":
			p.patch(source.width+1.79,mid,3.58,dist-11.,"aaa493",.013)
		else:
			var start=source.depth+source.spec[6][2]+.62
			var width=3.25 if int(lot[4])%2 else 3.86
			var drive_x=source.width-.58
			var tint="ac997d" if id.begins_with("Ridge") else "a19e8e"
			p.patch(drive_x,(dist+start)*.5,width,dist-start,tint,.009)
			for side in [-1,1]:
				p.patch(drive_x+side*.82,(dist+start)*.5,.39,dist-start-.28,"958c77",.012)
	var sidewalk=urban or id.begins_with("Elm-") or id.begins_with("Laurel-")
	var setback=2.485 if sidewalk else 1.3
	# Keep the Monroe planting bed and the short right-of-way separate.
	var mail_x=-1.506 if id=="Oak-6" else -3.078 if id=="Park-2" else -2.32
	mailbox(mail_x,dist-setback,id)
	if urban:
		# Street planting streams with the other front gardens.
		if "box_rows" in OS.get_cmdline_user_args():
			var edge=-source.width-.99
			for j in 5:
				if source.depth+1.+j*.79>dist-2.391:break
				p.box(edge,.34,source.depth+1.+.79*j,.72,.58+.09*(j%3),.81,["597136","465d31","536c36"][j%3])
		p.frame=Transform3D.IDENTITY
		return
	for j in 7:
		p.box(-11,.61,j*2.3-9,.17,1.32,.17,"806345")
		if j<6:
			for level in [.45,.99]:p.box(-11,level,j*2.3-7.85,.102,.13,2.3,"b69a70")
	p.frame=Transform3D.IDENTITY
	# Two wide car bays nearly touched the maple at local x=11.
	var offset=11.
	if yaw==180 and source.spec[7]=="car" and "old_elm" not in OS.get_cmdline_user_args():
		offset=maxf(offset,source.width+4.51)
	p.tree(x-offset,z-11,6+int(lot[4])%7)
	if int(lot[4])%2:
		# The county-road lots face east. A fixed north-side maple lands
		# exactly on their right-hand approach, across the car shelter.
		if yaw==90:p.tree(x+9,z+10,8.7)
		else:p.tree(x+11,z-9,8.7)

# Shape, raised outgoing flags and painted finishes are stable per lot.
# Keep all parts inside the original 32 m street batches.
func mailbox(x,z,id):
	var pattern=id.hash()%6
	var enamel=["444f58","47645d","835244","b3b3a3","34495a","545957"][pattern]
	var post="806044" if pattern%2 else "73543d"
	var raised=pattern in [1,4]
	p.box(x,.463,z-.169,.139,1.16,.138,post)
	p.box(x,1.044,z,.165,.116,.732,post)
	p.box(x,.913,z+.014,.12,.148,.247,post)
	p.box(x,1.227,z,.324,.267,.598,enamel)
	p.box(x,1.372,z,.276,.068,.596,enamel)
	p.box(x,1.419,z,.199,.053,.595,enamel)
	p.box(x,1.227,z+.301,.298,.231,.034,"28353c")
	p.box(x,1.231,z+.325,.273,.205,.018,enamel)
	p.box(x,1.352,z+.327,.089,.034,.077,"b9ad95")
	p.box(x+.175,1.207,z+.086,.052,.079,.071,"a39173")
	if raised:
		p.box(x+.19,1.354,z+.086,.031,.296,.036,"bd4631")
		p.box(x+.19,1.484,z+.037,.031,.084,.124,"cc462f")
	else:
		p.box(x+.19,1.207,z-.058,.033,.035,.291,"ac3928")
		p.box(x+.19,1.226,z-.189,.033,.116,.071,"bc422d")

func fence(x,z,count):
	for j in count:
		if j in [8,9]:continue
		var u=x+2.5*j
		if blocked_rail(u,z):continue
		var y=land.ground(u,z)
		p.box(u,y+.51,z,.19,1.49,.19,"65432b")
		if j==7 or j==count-1 or blocked_rail(u+2.5,z) or blocked_rail(u+1.25,z):continue
		var other=land.ground(u+2.5,z)
		if absf(other-y)>.51:continue
		var tilt=atan2(other-y,2.5)
		for v in [.41,.92]:
			var beam=Transform3D(Basis(Vector3.BACK,tilt).scaled_local(Vector3(2.54/cos(tilt),.156,.135)),Vector3(u+1.25,(y+other)*.5+v,z))
			p.batch(beam,Color("966a44"))

func blocked_rail(u,z):
	for x in [u-1.15,u,u+1.15]:
		if land.kind(x,z) in [3,4,9,10,11,12]:return true
	return false

func orchard():
	var old_tree=p.street_canopy
	if old_tree.is_valid():p.street_canopy=land.flora.street_tree.bind(true)
	for j in 3:
		for i in 5:
			p.tree(123+i*6,-44+j*6,5.3+.4*sin(i+j))
	p.street_canopy=old_tree
	preload("truck_patch.gd").build(p)
	var harvest=preload("../architecture/creek/farm_kit.gd").new()
	p.add_child(harvest)
	harvest.position=Vector3(167,0,-43)
	harvest.joint_span=24
	harvest.joint_origin=Vector3(12,1,12)
	harvest.add_child(harvest.glass_above)
	harvest.begin()
	harvest.layer="machine"
	for j in 8:
		harvest.at(2.2*(j%4),0,(j/4)*2)
		harvest.bale("run"+str(j),true)
	harvest.finish()


func mill_green():
	p.frame=Transform3D.IDENTITY
	for a in [[-102,-33,12],[-97,-42,11],[-94,-58,15],[-85,-31,8],[-80,-50,11],[-79,-72,13],[-97,-78,10],[-54,-56,9],[-38,-84,12],[-24,-79,8],[-5,-89,14],[11,-80,10],[26,-88,11],[55,-80,12],[71,-79,13],[86,-69,10],[96,-89,13],[-100,36,11],[-89.55,45,7],[-98,32.8,9],[-93,50,12],[-82.8,72,9],[-91,74,11],[-53,76,9],[-37,72,8],[-8,75,12],[28,73,10],[46,73,9],[56,71,7],[83,73,13],[95,74,9],[96,52,8],[94,33,9],[45,44,8]]:
		p.tree(a[0],a[1],a[2])
	# Three lawns between the existing streets, interrupted at both crossings.
	for ends in [[-100,-79],[-71,33],[41,99]]:
		var a=ends[0]
		var b=ends[1]
		p.patch((a+b)*.5,62,b-a,2.4,"c6aa79",-.031)
		for side in [-1,1]:
			p.box((a+b)*.5,-.012,62+side*1.23,b-a,.05,.12,"8e775b")
	for x in [-89,-56,-30,9,56,89]:
		var side=1 if x in [-89,-30,56] else -1
		var z=62+side*3.25
		p.patch(x,z-side*.71,5,2.63,"c6aa79",-.027)
		if not p.trial and p.terrain.mode=="World" and "old_green" not in OS.get_cmdline_user_args():
			var bench=preload("park_seat.gd").new()
			p.add_child(bench)
			bench.build(p,Vector3(x,-.027,z),180 if side>0 else 0,p.park_seats.size(),p.park_seats.front() if p.park_seats else null)
			p.park_seats.append(bench)
			continue
		for i in 4:
			p.box(x,.49,z+(i-1.5)*.15,2.35,.09,.14,"a96a3f")
		for dx in [-.87,.87]:
			p.box(x+dx,.24,z,.14,.49,.53,"33423d")
			p.box(x+dx,.7,z+.28*side,.12,.76,.09,"33423d")
		for y in [.75,.96]:p.box(x,y,z+.26*side,2.35,.168,.094,"93552f")
		p.wall(x,.5,z,2.35,1,.59)
		for dx in [-2,2]:
			p.box(x+dx,.27,z,.86,.56,.86,"87583f")
			p.box(x+dx,.58,z,.94,.13,.94,"cc9a66")
			p.box(x+dx,.74,z,.81,.32,.81,"638240")
			for j in 3:p.box(x+dx+.22*(j-1),.92,z+.11*cos(j*3.),.16,.16,.16,"ffca5d" if j%2 else "eee8cc")
	for x in [-97,-67,-40,-17,26,46,74,96]:
		p.tree(x,57.5 if x%3 else 67.,8.6+sin(x))
	if p.park_seats:
		land.flora.borders.reading_garden(p)
		if "dormant_walk" not in OS.get_cmdline_user_args() and "--old-lamps" not in OS.get_cmdline_user_args():
			preload("lamps.gd").promenade(p)
	for x in [-36,4,81]:
		p.patch(x,71.85,1.84,17.25,"c6aa79",-.032)
	var small=null
	var bays=preload("park_seat.gd")
	for i in bays.SMALL.size():
		if p.park_seats:
			var loc=bays.SMALL[i]
			var seat=bays.new()
			p.add_child(seat)
			seat.build(p,Vector3(loc[0],-.04,loc[1]),loc[2],-1-i,small)
			p.park_seats.append(seat)
			small=seat
			continue
		var a=[[-95,39],[-34.4,69],[64,74]][i]
		p.place(a[0],a[1],180 if a[1]>65 else 0)
		p.patch(0,0,4,2.56,"ac966f",-.04)
		for j in 4:p.box(0,.53,-.27+j*.169,2.5,.13,.142,"995e35")
		for j in 2:p.box(0,.8+j*.226,-.39,2.49,.193,.11,"9a603a")
		for s in [-1,1]:
			p.box(s*.93,.26,0,.17,.52,.632,"363d38")
			p.box(s*.93,.693,-.435,.145,.811,.128,"363d38")
		p.wall(0,.53,0,2.5,1.06,.8)
	p.frame=Transform3D.IDENTITY
	p.patch(-91.,35,1.54,10,"b7aa8c",-.05)
	p.patch(-93,39,4.22,1.5,"b7aa8c",-.044)
	p.patch(-34.,80.,4.1,1.65,"bba47e",-.028)
	for x in [-32,64]:
		p.patch(x,78,1.74,7.6,"b5a386",-.039)
