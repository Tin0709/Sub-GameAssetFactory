extends Control
var w
var layer=0
var targets={}
var names={}
var previous=[]
var regions={}
var hovered=-1

func hover_chapter(mouse):
	var i=regions.keys().find_custom(func(rect):return rect.has_point(mouse))
	if i==hovered:return
	hovered=i
	queue_redraw()

func chapter(i:int):
	if i<0 or i>=Index.CHAPTERS.size() or w.mode!="World":return
	var r=Index.CHAPTERS[i]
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
	var pins=[["Holloway Farm",147,6],["Mercer Barn",364,-98],["North Knob",277,-83],["Mill Road",465,24],["Sycamore Creek",372,-177],["Holloway Pond",285,90]]
	if w.mode=="World":
		pins=[["SYCAMORE FORK",-18,9],["Holloway Farm",172,6],["Mercer Barn",364,-98],["North Knob",277,-83],["Mill Road",470,24],["Sycamore Creek",217,-120],["Holloway Pond",266,75],["Clinic",-150,-10],["Elm Street",-153,143],["Laurel",-273,86],["County 6",37,264],["Bishop Overlook",-243,-464],["Bishop Trail",-176,-314],["Ridgeline",-106,-540],["Ford",682,390],["High Meadow",549,488],["Mill Bridge",654,24],["West Ridge",-400,-117],["Pine Wood",-429,-486],["South Pastures",-345,458],["Main St · Church",-24,43],["North Bridge",-46,-189],["Mill Green",-34,62],["County Line",923,24],["East Bluff",947,-313],["West Pond",-478,305],["Oxbow Lane",405,283]]
	targets.clear()
	names.clear()
	var hud=w.hud.is_visible_in_tree()
	var header=w.readout.position.y+w.readout.size.y*w.readout.scale.y+6 if hud else 6.
	var usable=Rect2(6,header,screen.x-12,maxf(0.,screen.y-header-6.))
	regions.clear()
	if w.mode=="World":
		var border=Rect2(base+Vector2(w.valley.offset)*scale,Vector2(w.valley.span)*scale)
		Index.paint(self,border,screen,regions)
		usable=usable.intersection(border.grow(-4.))
	var line=200 if w.mode=="World" else 50
	while line*scale>screen.x*.19:line=int(line/2)
	var used=[Rect2(10,screen.y-44-2.7*f,maxf(250.,line*scale+24),2.7*f+34)]
	var player=w.street.player.position
	var jade=base+Vector2(player.x,player.z)*scale
	var eye=base+Vector2(w.map_origin.x,w.map_origin.z)*scale
	if hud:
		for center in [jade,eye]:used.append(Rect2(center-Vector2.ONE*10.,Vector2.ONE*20.))
	if w.mode=="World":
		if w.atlas_zoom<1.8:
			pins=pins.filter(func(a):return a[0] not in ["Main St · Church","Mill Green","Clinic","Laurel","Elm Street","Holloway Pond"])
		else:
			pins=pins.filter(func(a):return a[0] not in ["SYCAMORE FORK","Main St · Church","Clinic","Mill Green","Elm Street","Laurel","Holloway Farm","Mercer Barn"])
			var local=[]
			for key in w.PLACES:
				var point=w.PLACES[key]
				if w.fronts.has(key):
					var address=key.get_slice(" · ",0)
					if not preload("homestead.gd").CIVIC.has(address) and (layer!=0 or w.atlas_zoom<4.):continue
				elif key not in ["Alder Foods","Red Finch","Community Church","Holloway Farm","Station 1","Pine Hollow Motel","Main Street","Creek Clinic","Mercer Barn","Mill Green","Fork Field","Oak Lane","Maple Street","Elm Street","Laurel","Red Barn · H-72"]:continue
				local.append([key,point[0],point[1]])
			pins=local+pins
	if layer==2:pins=[]
	elif w.atlas_zoom>=1.8 and w.mode=="World":
		preload("minimap.gd").paint_trail(self,w.valley.survey,base,scale)
	if layer!=2 and w.mode=="World" and w.street.plan.outbreak.visible:
		var nav=preload("minimap.gd")
		used.append_array(nav.barriers(self,w,base,scale,usable,1.))
		if hud:
			var key_box=Rect2(10,screen.y-78.-2.7*f,165,29)
			used.append(key_box)
			draw_rect(key_box,col)
			nav.barrier(self,key_box.position+Vector2(19,14),0.,1.)
			draw_string(font,key_box.position+Vector2(37,19),"Rào chắn",HORIZONTAL_ALIGNMENT_LEFT,-1,f,paper)
	var goal=w.waypoint
	if hud and goal!=Vector2.INF:
		var dot_pos=base+goal*scale
		used.append(Rect2(dot_pos-Vector2.ONE*7.,Vector2.ONE*14.))
		var banner=Rect2(screen.x-292,screen.y-54,282,41)
		used.append(banner)
		draw_rect(banner,col)
		var d=goal.distance_to(Vector2(player.x,player.z))
		var title="%s   ·   %d m"%[w.waypoint_name.get_slice(" · ",0),roundi(d)]
		draw_string(font,banner.position+Vector2(12,26),title,HORIZONTAL_ALIGNMENT_LEFT,260,clampi(f,13,17),Color("ffb198"))
	for a in pins:
		var anchor=Vector2(a[1],a[2])
		var pt=base+anchor*scale
		if not usable.has_point(pt):continue
		var extent=font.get_string_size(a[0],HORIZONTAL_ALIGNMENT_LEFT,-1,f)+Vector2(12,4)
		var slot=Rect2()
		var spacing=34. if minf(jade.distance_to(pt),eye.distance_to(pt))<19. else 18.
		for side in [Vector2(-.5,-1.),Vector2(-.5,0.),Vector2(0.,-.5),Vector2(-1.,-.5),Vector2(-1.,-1.),Vector2(0.,0.)]:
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
		draw_rect(slot,col)
		draw_string(font,slot.position+Vector2(6,f+2),a[0],HORIZONTAL_ALIGNMENT_LEFT,-1,f,paper)
		draw_circle(pt,4.,col)
		draw_circle(pt,2.,paper)
	if hud:
		var flying=w.before_map in [2,3]
		if flying and eye.distance_to(jade)>12.:
			draw_line(jade,eye,col,3.,true)
		for pin in [[jade,Color("ffcb60")],[eye,Color("83ffe1")]] if flying else [[jade,Color("ffcb60")]]:
			draw_circle(pin[0],9.,col,true,-1,true)
			draw_circle(pin[0],6.,pin[1],true,-1,true)
			draw_circle(pin[0],2.,col,true,-1,true)
		if goal!=Vector2.INF:
			var point=base+goal*scale
			if point.distance_to(jade)>1.:
				draw_dashed_line(jade,point,Color("ff9979"),2.,8.,true,true)
			if point.distance_to(jade)>12.:preload("minimap.gd").waypoint_icon(self,point)
			else:draw_arc(jade,12.,0.,TAU,32,Color("ff9979"),2.,true)
	var m=Vector2(24,screen.y-36)
	draw_rect(Rect2(m-Vector2(10,2.7*f),Vector2(maxf(250.,line*scale+24),2.7*f+27)),col)
	draw_string(font,m-Vector2(0,1.5*f),"N ↑   %d × %d m"%[w.valley.span.x,w.valley.span.y],HORIZONTAL_ALIGNMENT_LEFT,-1,f,paper)
	draw_line(m,m+Vector2(line*scale,0),paper,4)
	draw_string(font,m+Vector2(0,f+5),"%d m"%line,HORIZONTAL_ALIGNMENT_LEFT,-1,f,paper)
