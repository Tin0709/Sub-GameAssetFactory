extends RefCounted
## Ternary contact mask shared with earth.gdshader. Read the full height
## field so that tile borders are ordinary neighbours. Edges do not wrap.
static func edge_mask(heights:PackedFloat32Array,width:int,cell:int)->int:
	var col:=cell%width
	var level:=heights[cell]
	var mask:=0
	var digit:=1
	for next in [cell-1 if col>0 else cell,cell+1 if col+1<width else cell,
			cell-width if cell>=width else cell,cell+width if cell+width<heights.size() else cell]:
		var delta:=heights[next]-level
		if absf(delta)>.31:mask+=digit if delta>0. else 2*digit
		digit*=3
	return mask

## Survey RGB carries a material, a direction and a signed lateral offset.
## Alpha 0..19 is for trees, 254/255 for ring/empty. Only tag wheel tracks
## with a step. Leave the optional root-ring diagnostic to its own pass.
static func stamp_tracks(rgb:PackedByteArray,heights:PackedFloat32Array,sheet:Image,kinds:PackedByteArray)->int:
	var width:=sheet.get_width()
	if sheet.get_format()!=Image.FORMAT_RGBA8 or width*sheet.get_height()!=heights.size() or rgb.size()!=3*heights.size():
		return 0
	var count:=0
	for kind in kinds:
		var at:=rgb.find(kind)
		while at>=0:
			if at%3==0 and rgb[at+1]!=0:
				var cell:=at/3
				var mask:=edge_mask(heights,width,cell)
				if mask:
					sheet.set_pixel(cell%width,cell/width,Color8(kind,rgb[at+1],rgb[at+2],20+mask))
					count+=1
			at=rgb.find(kind,at+1)
	return count
