extends RefCounted
## Click a chapter to reframe the map. This is deliberately separate from
## atlas.targets, which contain actual landing points for Jade.
const CHAPTERS=[
	["Main Street",-21,19,8.],["Church Hill",24,56,10.],
	["Elm & Laurel",-156,134,5.],["Holloway Farm",188,-1,6.],
	["Pine Knob",-211,-427,4.],["Mill Bridge",652,39,8.],
	["West Pond",-483,328,5.],["Oxbow Lane",404,302,6.],
	["Camp Hemlock",760,470,6.]]
const INK=Color("122a2a")
const WELL=Color("0d2223")
const IVORY=Color("f4edd9")
const MUTED=Color("a3c2b5")
const GOLD=Color("f3bd6a")
const KEY=[
	["Jade","ffcb60"],["Camera","83ffe1"],["Điểm ghim","ff9979"],
	["Đường nhựa","c2bfad"],["Đường đất","c29156"],["Lối mòn","ffd07b"]]

static func label(c,x,y,text,size,color,width):
	c.draw_string(ThemeDB.fallback_font,Vector2(round(x),round(y)),text,HORIZONTAL_ALIGNMENT_LEFT,width,size,color)

static func paint(c,rect,screen,regions,chapters=CHAPTERS):
	var left=rect.position.x
	var right=screen.x-rect.end.x
	if left>0:c.draw_rect(Rect2(0,0,left,screen.y),INK)
	if right>0:c.draw_rect(Rect2(rect.end.x,0,right,screen.y),INK)
	if rect.position.y>0:c.draw_rect(Rect2(0,0,screen.x,rect.position.y),INK)
	if rect.end.y<screen.y:c.draw_rect(Rect2(0,rect.end.y,screen.x,screen.y-rect.end.y),INK)
	c.draw_rect(rect.grow(1.),Color("566354"),false,2.)
	if screen.y<560 or c.w.atlas_zoom>1.04:return
	var height=clampf((screen.y-294.)/chapters.size(),29.,49.)
	var top=maxf(153.,screen.y*.249)
	if left>148:
		var x=clampf(left*.09,11.,36.)
		var width=left-2*x
		label(c,x,top,"PHÓNG TO",13,GOLD,width)
		for i in chapters.size():
			var box=Rect2(x,top+15.+i*height,width,height-5.)
			regions[box]=chapters[i]
			c.draw_rect(box,Color("35605a") if c.hovered==i else Color("1c3938"))
			c.draw_rect(Rect2(box.position,Vector2(2,box.size.y)),GOLD if c.hovered==i else Color("47645a"))
			label(c,x+9,box.get_center().y+5,"%02d"%(i+1),12,MUTED,21)
			label(c,x+33,box.get_center().y+5,chapters[i][0],14 if width>141 else 12,IVORY,width-35)
	if right<144:return
	var margin=clampf(right*.1,12.,39.)
	var anchor=rect.end.x+margin
	var width=right-2*margin
	label(c,anchor,top,"THE CREEK",18,IVORY,width)
	label(c,anchor,top+23.,"SYCAMORE FORK",12,MUTED,width)
	c.draw_rect(Rect2(anchor,top+42,width,2),Color("406057"))
	label(c,anchor,top+76.,"KÝ HIỆU",13,GOLD,width)
	for j in KEY.size():
		var y=top+101.+j*minf(38.,height)
		var pos=Vector2(anchor+10,y)
		var dye=Color(KEY[j][1])
		if j==2:preload("minimap.gd").waypoint_icon(c,pos)
		elif j<2:
			c.draw_circle(pos,9.,WELL)
			c.draw_circle(pos,6.,dye)
			c.draw_circle(pos,2.,WELL)
		elif j==5:c.draw_dashed_line(pos-Vector2(10,0),pos+Vector2(10,0),dye,2.,4.)
		else:c.draw_line(pos-Vector2(10,0),pos+Vector2(10,0),dye,4. if j==3 else 3.)
		label(c,anchor+31,y+5,KEY[j][0],14 if width>131 else 12,IVORY,width-30)
