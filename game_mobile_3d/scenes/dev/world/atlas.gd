extends Control
var w
var layer=0
var targets={}
var names={}
var previous=[]
var regions={}
var hovered=-1
var active=""
const ROW=["Miller & Sons Hardware","Hollow Creek Pharmacy","Moonlight Video"]
const ROADS=["Oak Lane","Maple Street","Elm Street","Laurel","Main Street"]
const Nav=preload("minimap.gd")
const SHORT={"Briar Run Hardwoods":"Briar Run","West Pond Fishing Club":"Fishing Club","Sycamore Fork Town Hall":"Town Hall","Sycamore Fork Post Office":"Post Office",
	"Sycamore Fork Elementary":"Elementary","Bluebird Coin Laundry":"Bluebird","Mill Green Library":"Library",
	"Fork Field Clubhouse":"Clubhouse","Holloway Feed Mill":"Feed Mill","Holloway Glasshouse":"Glasshouse",
	"Pine Hollow Motel":"Motel","Pike Tire & Service":"Pike Tire","Community Church":"Church",
	"Miller & Sons Hardware":"Miller’s","Hollow Creek Pharmacy":"Pharmacy","Moonlight Video":"Video"}

func priority(key):
	if key.begins_with("Camp Hemlock · "):return 0
	if key in ROADS:return 3
	if Nav.SHORT_NAMES.has(key.get_slice(" · ",0)):return 0
	if w.fronts.has(key) and not preload("homestead.gd").CIVIC.has(key.get_slice(" · ",0)):return 2
	if key in ROW:return 1
	return 0

func hover_chapter(mouse):
	var i=regions.keys().find_custom(func(rect):return rect.has_point(mouse))
	var rect=targets.keys().filter(func(box):return box.has_point(mouse))
	var focus="" if rect.is_empty() else names[rect[0]]
	if i==hovered and active==focus:return
	active=focus
	hovered=i
	queue_redraw()

func next_route():
	var plan=w.minimap.compact_map
	if not plan:return
	plan.selected=(plan.selected+2)%(plan.routes.size()+1)-1
	w.minimap.streets.queue_redraw()
	queue_redraw()

func chapter(i:int):
	var plan=w.minimap.compact_map
	var chapters=plan.chapters if plan else Index.CHAPTERS
	if i<0 or i>=chapters.size() or w.mode!="World":return
	var r=chapters[i]
	w.atlas_zoom=r[3]
	w.move_chart(Vector2(r[1],r[2])-Vector2(w.fly.x,w.fly.z))
	hovered=-1

const Index=preload("map_index.gd")
func sync():
	var state=[w.fly,w.camera.size,w.map_origin,w.street.player.position,w.hud.is_visible_in_tree(),layer,get_viewport_rect().size,w.street.plan.outbreak.visible,w.readout.size]
	if previous!=state:
		previous=state
		queue_redraw()

func _draw():
	var font=ThemeDB.fallback_font
	var screen=get_viewport_rect().size
	var scale=screen.y/w.camera.size
	var base=screen*.5-Vector2(w.fly.x,w.fly.z)*scale
	var col=Color("152f31")
	var paper=Color("fff2d3")
	var f=clampi(roundi(screen.y/62.),12,26)
	var plan=w.minimap.compact_map
	var pins=[["Holloway Farm",147,6],["Mercer Barn",364,-98],["North Knob",277,-83],["Mill Road",465,24],["Sycamore Creek",372,-177],["Holloway Pond",285,90]]
	if plan:
		pins=plan.pins(w,layer)
	elif w.mode=="World":
		pins=[["SYCAMORE FORK",-18,9],["Holloway Farm",172,6],["Mercer Barn",364,-98],["North Knob",277,-83],["Mill Road",470,24],["Sycamore Creek",217,-120],["Holloway Pond",266,75],["Clinic",-150,-10],["Elm Street",-153,143],["Laurel",-273,86],["County 6",37,264],["Bishop Overlook",-243,-464],["Bishop Trail",-176,-314],["Ridgeline",-106,-540],["Ford",682,390],["High Meadow",549,488],["Mill Bridge",654,24],["West Ridge",-400,-117],["Pine Wood",-429,-486],["South Pastures",-345,458],["Main St · Church",-24,43],["North Bridge",-46,-189],["Mill Green",-34,62],["County Line",923,24],["East Bluff",947,-313],["West Pond",-478,305],["Oxbow Lane",405,283]]
		if w.valley.survey.has("quarry"):pins.append(["Slate Run",697,-189])
	targets.clear()
	names.clear()
	var hud=w.hud.is_visible_in_tree()
	var header=w.readout.position.y+w.readout.size.y*w.readout.scale.y+6 if hud else 6.
	var usable=Rect2(6,header,screen.x-12,maxf(0.,screen.y-header-6.))
	regions.clear()
	if w.mode=="World":
		var border=Rect2(base+Vector2(w.valley.offset)*scale,Vector2(w.valley.span)*scale)
		if not plan and layer!=2 and w.atlas_zoom>=1.8 and Nav.has_station(w.street.plan):
			# The orthographic map already shows the yard geometry. Trace
			# only its through routes, leaving buildings and pads visible.
			for route in Nav.PLANT_DRIVES:
				draw_line(base+route[0]*scale,base+route[1]*scale,Color("fff1cf80"),clampf(scale*.7,1.25,2.8),true)
		Index.paint(self,border,screen,regions,plan.chapters if plan else Index.CHAPTERS)
		usable=usable.intersection(border.grow(-4.))
	var line=200 if w.mode=="World" else 50
	while line*scale>screen.x*.19:line=int(line/2)
	var card_width=maxf(250.,line*scale+24)
	if plan and w.atlas_zoom==1.:
		var margin=base.x+w.valley.offset.x*scale
		while line*scale+42>margin and line>50:line=int(line/2)
		f=mini(f,maxi(12,int((margin-38.)/9.)))
		card_width=maxf(font.get_string_size("N ↑   1200 × 900 m",HORIZONTAL_ALIGNMENT_LEFT,-1,f).x+26.,line*scale+24.)
	var used=[Rect2(10,screen.y-44-2.7*f,card_width,2.7*f+34)]
	var blocked=used.duplicate()
	var player=w.street.player.position
	var jade=base+Vector2(player.x,player.z)*scale
	var eye=base+Vector2(w.map_origin.x,w.map_origin.z)*scale
	if hud:
		for center in [jade,eye]:used.append(Rect2(center-Vector2.ONE*10.,Vector2.ONE*20.))
	if w.mode=="World" and not plan:
		var medical=Nav.has_clinic(w.street.plan)
		var industrial=Nav.has_station(w.street.plan)
		if w.atlas_zoom<1.8:
			pins=pins.filter(func(a):return a[0] not in ["Main St · Church","Mill Green","Clinic","Laurel","Elm Street","Holloway Pond"])
			if w.valley.survey.has("camp_trail"):pins.append(["Camp Hemlock",841.,470.])
			if industrial:pins.append(["Sycamore Valley",-768.,-99.5])
			if medical:pins.append(["Community Clinic",-150.,-6.36])
		else:
			pins=pins.filter(func(a):return a[0] not in ["SYCAMORE FORK","Main St · Church","Clinic","Mill Green","Elm Street","Laurel","Holloway Farm","Mercer Barn"])
			var groups=[[],[],[],[]]
			for key in w.PLACES:
				var point=w.PLACES[key]
				var address=key.get_slice(" · ",0)
				if medical and key=="Creek Clinic":continue
				if address.begins_with("Camp-"):
					if layer!=0 or w.atlas_zoom<4.:continue
				elif Nav.SHORT_NAMES.has(address):
					if address=="Mill-M" and not medical:continue
					if address.begins_with("SV-") and not industrial:continue
					if address in ["SV-C","SV-Y"] and w.atlas_zoom<5.:continue
				elif w.fronts.has(key) and address!="Camp Hemlock":
					if not preload("homestead.gd").CIVIC.has(address) and (layer!=0 or w.atlas_zoom<4.):continue
				elif address=="Camp Hemlock":
					if key.ends_with("Bếp lửa") and w.atlas_zoom<4.:continue
				elif key in ROW:
					if w.atlas_zoom<6.:continue
				elif key=="Main Street" and w.atlas_zoom>=6.:continue
				elif key not in ["Alder Foods","Red Finch","Community Church","Holloway Farm","Station 1","Pine Hollow Motel","Main Street","Creek Clinic","Mercer Barn","Mill Green","Fork Field","Oak Lane","Maple Street","Elm Street","Laurel","Red Barn · H-72","Alder Run","Twin Ledges","Deerlick Glade"]:continue
				groups[priority(key)].append([key,point[0],point[1]])
			if industrial and w.atlas_zoom>=2.5:
				for landmark in Nav.LANDMARKS:groups[1].append(landmark)
			pins=groups[0]+groups[1]+groups[2]+groups[3]+pins
	if layer==2:pins=[]
	elif w.atlas_zoom>=1.8 and w.mode=="World":
		w.minimap.paint_trail(self,base,scale)
	if plan and plan.selected>=0 and layer!=2:
		plan.paint_route(self,base,scale)
		if hud:
			var route=plan.routes[plan.selected]
			var title="%d/%d   ·   %s"%[plan.selected+1,plan.routes.size(),route[2]]
			var width=font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,f).x+32.
			var card=Rect2((screen.x-width)*.5,screen.y-42,width,32)
			used.append(card)
			blocked.append(card)
			draw_rect(card,Index.WELL)
			draw_rect(Rect2(card.position,Vector2(4,32)),route[1])
			draw_string(font,card.position+Vector2(16,16+f*.35),title,HORIZONTAL_ALIGNMENT_LEFT,-1,f,route[1])
	if layer!=2 and w.mode=="World" and w.street.plan.outbreak.visible:
		var nav=preload("minimap.gd")
		used.append_array(nav.barriers(self,w,base,scale,usable,1.))
		if hud:
			var key_box=Rect2(10,screen.y-78.-2.7*f,165,29)
			if plan and w.atlas_zoom==1. and screen.x-usable.end.x>181.:
				key_box.position=Vector2(screen.x-177.,screen.y-43.)
			used.append(key_box)
			blocked.append(key_box)
			draw_rect(key_box,col)
			nav.barrier(self,key_box.position+Vector2(19,14),0.,1.)
			draw_string(font,key_box.position+Vector2(37,19),"Rào chắn",HORIZONTAL_ALIGNMENT_LEFT,-1,f,paper)
	var goal=w.waypoint
	if hud and goal!=Vector2.INF:
		var dot_pos=base+goal*scale
		used.append(Rect2(dot_pos-Vector2.ONE*7.,Vector2.ONE*14.))
		var banner=Rect2(screen.x-292,screen.y-54,282,41)
		used.append(banner)
		blocked.append(banner)
		draw_rect(banner,col)
		var d=goal.distance_to(Vector2(player.x,player.z))
		var title="%s   ·   %d m"%[Nav.destination(w.waypoint_name),roundi(d)]
		draw_string(font,banner.position+Vector2(12,26),title,HORIZONTAL_ALIGNMENT_LEFT,260,clampi(f,13,17),Color("ffb198"))
	var flying=w.before_map in [2,3]
	if hud and flying and eye.distance_to(jade)>12.:
		draw_line(jade,eye,col,3.,true)
	if hud and goal!=Vector2.INF:
		var end=base+goal*scale
		if end.distance_to(jade)>1.:draw_dashed_line(jade,end,Color("ff9979"),2.,8.,true,true)
	var tooltip=""
	var detailed=w.mode=="World" and w.atlas_zoom>=1.8
	if w.mode=="World" and not detailed:
		# Keep the main east-west artery legible even among dense town labels.
		used.append(Rect2(0,base.y+(plan.mill_z if plan else 24.)*scale-3.,screen.x,6.))
	var dots={}
	for a in pins:
		var point=base+Vector2(a[1],a[2])*scale
		if usable.has_point(point):used.append(Rect2(point-Vector2(5,5),Vector2(10,10)))
	for a in pins:
		var anchor=Vector2(a[1],a[2])
		var pt=base+anchor*scale
		if not usable.has_point(pt) or blocked.any(func(panel):return panel.grow(6.).has_point(pt)):continue
		var title=a[3] if plan else a[0]
		var tone=paper
		var bg=col
		if detailed:
			var kind=a[4] if plan else priority(a[0])
			if kind==2:
				if not plan:title=title.get_slice(" · ",1)
				bg=Color("283c3a")
			elif kind==3:
				tone=Color("a5dce5")
			elif a[0] in w.PLACES:
				tone=Index.GOLD
				if not plan:
					if title.begins_with("Camp-") or Nav.SHORT_NAMES.has(title.get_slice(" · ",0)):title=Nav.destination(title)
					elif w.fronts.has(title):title=title.get_slice(" · ",1)
				title=SHORT.get(title,title)
			if active==a[0]:bg=Index.IVORY;tone=Index.INK
			dots[Rect2(pt-Vector2(5,5),Vector2(10,10))]=[a,tone]
		var extent=font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,f)+Vector2(12,4)
		var slot=Rect2()
		var spacing=34. if minf(jade.distance_to(pt),eye.distance_to(pt))<19. else 18.
		var sides=[Vector2(-.5,-1.),Vector2(-.5,0.),Vector2(0.,-.5),Vector2(-1.,-.5),Vector2(-1.,-1.),Vector2(0.,0.)]
		if not detailed:
			sides.append(Vector2(-.85,-1.5))
			sides.append_array([Vector2(0.,-1.),Vector2(-1.,0.),Vector2(-.5,-1.5),Vector2(-.5,.5)])
		for side in sides:
			var r=Rect2(pt+side*extent+(side+Vector2.ONE*.5)*spacing,extent)
			if not usable.encloses(r):continue
			if used.any(func(prev):return prev.grow(3).intersects(r)):continue
			slot=r
			break
		if not slot.has_area():continue
		used.append(slot)
		targets[slot]=anchor
		names[slot]=a[0]
		draw_line(pt,slot.get_center(),col,1.7)
		draw_rect(slot,bg)
		draw_string(font,slot.position+Vector2(6,f+2),title,HORIZONTAL_ALIGNMENT_LEFT,-1,f,tone)
		if not detailed:
			draw_circle(pt,4.,col)
			draw_circle(pt,2.,paper)
	for box in dots:
		var pt=box.get_center()
		var a=dots[box][0]
		targets[box]=Vector2(a[1],a[2])
		names[box]=a[0]
		draw_circle(pt,4.5,col,true,-1,true)
		draw_circle(pt,2.6,dots[box][1],true,-1,true)
		if active==a[0]:
			draw_arc(pt,6.,0.,TAU,20,Index.IVORY,2.,true)
			tooltip=active
	if hud:
		if tooltip!="":
			var text_width=font.get_string_size(tooltip,HORIZONTAL_ALIGNMENT_LEFT,-1,f).x
			var card=Rect2(Vector2((screen.x-text_width)*.5-11,screen.y-91),Vector2(text_width+22,32))
			draw_rect(card,Index.WELL)
			draw_string(font,card.position+Vector2(11,16+f*.35),tooltip,HORIZONTAL_ALIGNMENT_LEFT,-1,f,Index.GOLD)
		for pin in [[jade,Color("ffcb60")],[eye,Color("83ffe1")]] if flying else [[jade,Color("ffcb60")]]:
			draw_circle(pin[0],9.,col,true,-1,true)
			draw_circle(pin[0],6.,pin[1],true,-1,true)
			draw_circle(pin[0],2.,col,true,-1,true)
		if goal!=Vector2.INF:
			var point=base+goal*scale
			if point.distance_to(jade)>12.:preload("minimap.gd").waypoint_icon(self,point)
			else:draw_arc(jade,12.,0.,TAU,32,Color("ff9979"),2.,true)
	var m=Vector2(24,screen.y-36)
	draw_rect(Rect2(m-Vector2(10,2.7*f),Vector2(card_width,2.7*f+27)),col)
	draw_string(font,m-Vector2(0,1.5*f),"N ↑   %d × %d m"%[w.valley.span.x,w.valley.span.y],HORIZONTAL_ALIGNMENT_LEFT,-1,f,paper)
	draw_line(m,m+Vector2(line*scale,0),paper,4)
	draw_string(font,m+Vector2(0,f+5),"%d m"%line,HORIZONTAL_ALIGNMENT_LEFT,-1,f,paper)
