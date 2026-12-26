extends Control
var w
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
		pins=[["SYCAMORE FORK",-18,9],["Holloway Farm",172,6],["Mercer Barn",364,-98],["North Knob",277,-83],["Mill Road",470,24],["Sycamore Creek",372,-177],["Holloway Pond",285,90],["Clinic",-150,-10],["Elm Street",-153,143],["Laurel",-273,86],["County 6",37,264],["Ridgeline",-106,-540],["Ford",682,390],["High Meadow",549,488],["Mill Bridge",654,24],["West Ridge",-400,-117],["Pine Wood",-429,-486],["South Pastures",-345,458],["Main St · Church",-24,43],["North Bridge",-46,-189],["Mill Green",-34,62],["County Line",923,24],["East Bluff",947,-313],["West Pond",-490,334]]
	var used=[]
	for a in pins:
		var pt=base+Vector2(a[1],a[2])*scale
		var size=font.get_string_size(a[0],HORIZONTAL_ALIGNMENT_LEFT,-1,f)
		var r=Rect2(pt-Vector2(size.x/2.+6,size.y+11),size+Vector2(12,3))
		for j in 12:
			var hit=false
			for prev in used:
				if prev.grow(3).intersects(r):hit=true
			if not hit:break
			r.position.y-=size.y+7
		used.append(r)
		draw_line(pt,r.get_center(),col,1.7)
		draw_rect(r,col)
		draw_string(font,r.position+Vector2(6,f+1),a[0],HORIZONTAL_ALIGNMENT_LEFT,-1,f,paper)
		draw_circle(pt,4.,col)
		draw_circle(pt,2.,paper)
	# Map clicks and navigation pins share the same orthographic projection.
	if w.hud.is_visible_in_tree():
		var player=w.street.player.position
		var jade=base+Vector2(player.x,player.z)*scale
		var eye=base+Vector2(w.map_origin.x,w.map_origin.z)*scale
		var flying=w.before_map in [2,3]
		if flying and eye.distance_to(jade)>12.:
			draw_line(jade,eye,col,3.,true)
		for pin in [[jade,Color("ffcb60")],[eye,Color("83ffe1")]] if flying else [[jade,Color("ffcb60")]]:
			draw_circle(pin[0],9.,col,true,-1,true)
			draw_circle(pin[0],6.,pin[1],true,-1,true)
			draw_circle(pin[0],2.,col,true,-1,true)
	var line=200 if w.mode=="World" else 50
	var m=Vector2(24,screen.y-36)
	draw_rect(Rect2(m-Vector2(10,2.7*f),Vector2(maxf(250.,line*scale+24),2.7*f+27)),col)
	draw_string(font,m-Vector2(0,1.5*f),"N ↑   %d × %d m"%[w.valley.span.x,w.valley.span.y],HORIZONTAL_ALIGNMENT_LEFT,-1,f,paper)
	draw_line(m,m+Vector2(line*scale,0),paper,4)
	draw_string(font,m+Vector2(0,f+5),"%d m"%line,HORIZONTAL_ALIGNMENT_LEFT,-1,f,paper)
