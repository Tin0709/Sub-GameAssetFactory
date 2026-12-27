extends SceneTree
const Review=preload("review_color.gd")
func _initialize():
	run.call_deferred()
func run():
	var ramp=[]
	for i in 256:
		var swatch=ColorRect.new()
		var level=i/255.
		swatch.color=Color(level,level,level)
		swatch.position=Vector2(i*4,0)
		swatch.size=Vector2(4,160)
		root.add_child(swatch)
		ramp.append(swatch)
	var failed=false
	for hdr in [false,true,false]:
		root.use_hdr_2d=hdr
		for j in 6:await RenderingServer.frame_post_draw
		var raw=root.get_texture().get_image()
		print("STILL raw ",raw.get_format()," half ",Image.FORMAT_RGBAH," samples ",raw.get_pixel(34,80),raw.get_pixel(514,80))
		var old=raw.duplicate()
		old.convert(Image.FORMAT_RGB8)
		if hdr:old.linear_to_srgb()
		var start=Time.get_ticks_usec()
		var result=Review.display(raw.duplicate(),hdr)
		var cost=Time.get_ticks_usec()-start
		var err=[0,0,0]
		for i in ramp.size():
			var k=0
			for im in [raw,old,result]:
				err[k]=maxi(err[k],absi(im.get_pixel(4*i+2,80).r8-i))
				k+=1
		print("STILL ",hdr," format ",raw.get_format()," max codes raw, old, new ",err," us ",cost)
		if err[2]>1:failed=true
	quit(1 if failed else 0)
