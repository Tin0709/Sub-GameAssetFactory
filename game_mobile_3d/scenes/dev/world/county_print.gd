extends RefCounted
## One 3D correction in the stock Filmic pass on the World camera.
## No full-screen overlay. The map and raw material comparisons bypass it.
var cube:Texture3D

func _init(args):
	if "no_print" in args:return
	if "day_print" in args:cube=load("res://assets/graphics/meadow_daylight_v5/day_palette.res")
	elif "balanced_print" in args:cube=load("res://assets/graphics/meadow_daylight_v5/day_balanced.res")
	else:cube=river("river_print" not in args)

static func river(soft:bool):
	var t=Time.get_ticks_usec()
	var slices:Array[Image]=[]
	const SIZE=32
	for z in SIZE:
		var img=Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBA8)
		for y in SIZE:
			for x in SIZE:
				var c=Vector3(x,y,z)/float(SIZE-1)
				# The Mobile sampler uses normalised texture coordinates.
				# Account for the outer half texel at the dark end.
				if soft:c=(Vector3(x,y,z)+Vector3.ONE*.5)/float(SIZE)
				var l=c.dot(Vector3(.2126,.7152,.0722))
				# Preserve lamp whites, warm timber and open sky. Bias shaded
				# foliage toward spruce and let sunlit tips stay yellow.
				var cool=smoothstep(.012,.18,l)*(1.-smoothstep(.21,.53,l))
				var green=smoothstep(.035,.21,c.y-c.z)*smoothstep(-.049,.084,c.y-c.x)
				var mid=smoothstep(.13,.44,l)*(1.-smoothstep(.49,.84,l))
				var out=c+Vector3(.002,.014,.028)*cool
				out+=Vector3(-.048,.014,.021)*green*mid
				out+=Vector3(-.024,.022,.023)*green*cool
				if soft:
					var pine=smoothstep(.014,.11,minf(c.y,c.z)-c.x)*cool
					out=out.lerp(Vector3.ONE*l,.115*pine)
				img.set_pixel(x,y,Color(out.x,out.y,out.z))
		slices.append(img)
	var result=ImageTexture3D.new()
	if result.create(Image.FORMAT_RGBA8,SIZE,SIZE,SIZE,false,slices)!=OK:return null
	print("River print us ",Time.get_ticks_usec()-t)
	return result
