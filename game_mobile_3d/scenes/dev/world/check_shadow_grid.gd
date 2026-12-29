extends SceneTree
## Sample the actual survey without streaming or rendering a frame per pose.
func _initialize():
	run.call_deferred()

func run():
	var w=preload("World.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	for i in 20:await process_frame
	w.set_camera(0)
	var v=w.valley
	var c:Camera3D=w.camera
	var count:=0
	var fitted:=0
	var errors:=0
	var jump:=0.
	if "walk_slope" in OS.get_cmdline_user_args():
		if not await walk_slope(w):errors+=1
	# Repeat an ascent, reversal and descent at five centimetres per step.
	w.shadow_height_anchor=INF
	for i in range(161):
		var height:=12.+float(80-absi(i-80))*.05
		var anchor:float=w.follow_shadow_height(height)
		if height-anchor>1.0001 or anchor-height>2.0001:errors+=1
		if i==0 and anchor!=height:errors+=1
		if i>0 and absf(anchor-w.shadow_height_anchor)>.0501:errors+=1
		if i<=20 and anchor!=12.:errors+=1
		if i>=80 and i<=140 and not is_equal_approx(anchor,15.):errors+=1
		w.shadow_height_anchor=anchor
	w.shadow_height_anchor=INF
	var bounds:=Rect2i(v.offset,v.span)
	for angle:float in [0.,PI*.5,PI,PI*1.5,.63]:
		var axes:=Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,-.65)
		var dip:=axes.z.y
		c.global_basis=axes
		for size:float in [9.,14.5,21.]:
			c.size=size
			var right:=axes.x*size*.5*root.get_visible_rect().size.aspect()
			var up:=axes.y*size*.5
			for x in range(bounds.position.x+25,bounds.end.x,50):
				for z in range(bounds.position.y+25,bounds.end.y,50):
					c.global_position=Vector3(x,v.ground(x,z),z)+axes.z*25.
					var full:=clampf((c.global_position.y-v.survey.heights[0]+4.+up.y)/dip,56.,180.)
					var depth:float=w.shadow_depth(full,dip)
					count+=1
					if depth>=full:continue
					fitted+=1
					for u in [-1.,0.,1.]:
						for t in [-1.,0.,1.]:
							var p:Vector3=c.global_position-axes.z*56.+right*u+up*t
							if not bounds.has_point(Vector2i(floori(p.x),floori(p.z))) or v.ground(p.x,p.z)<p.y+2.99:errors+=1
			# Slide the padded slice across each boundary by two centimetres.
			if angle>.1 and angle<1.:continue
			var step_axis:=Vector3(roundf(axes.z.x),0.,roundf(axes.z.z))
			var limit:=Vector2(bounds.size/8*8)
			var half:=Vector3(limit.x,0.,limit.y)*.5
			var center:=Vector3(bounds.position.x,0.,bounds.position.y)+half
			for n in range(-400,401,25):
				var point:=center+axes.x*n-step_axis*(absf(half.dot(step_axis))-absf(up.dot(step_axis))-11.)
				point.y=v.ground(point.x,point.z)-up.y-12.
				c.global_position=point+axes.z*56.-step_axis*.01
				var a:float=w.shadow_depth(140.,dip)
				c.global_position+=step_axis*.02
				jump=maxf(jump,absf(w.shadow_depth(140.,dip)-a))
	print("PASS grid samples " if errors==0 and fitted>0 and jump<=.5 else "FAIL grid samples ",count," fitted ",fitted," unsafe ",errors," worst 2cm delta ",jump)
	quit(int(errors>0 or fitted==0 or jump>.5))

# Run with --fixed-fps 60 -- walk_slope frozen_clouds. No frame dumps.
# This bounds the projection change, not perceived flicker.
func walk_slope(w)->bool:
	w.teleport(617,422)
	w.street.pitch=asin(.6)
	w.street.zoom=1.8
	w.set_hour(720)
	for i in 70:await process_frame
	var origin:Vector3=w.street.player.position
	var start:float=w.street.cam_y
	var last:float=w.camera.far
	var peak:=0.
	var changed:=0
	Input.action_press("move_forward")
	for i in 150:
		await process_frame
		var depth:float=w.camera.far
		if absf(depth-last)>.001:changed+=1
		peak=maxf(peak,absf(depth-last))
		last=depth
	Input.action_release("move_forward")
	var travel:float=origin.distance_to(w.street.player.position)
	var drop:float=start-w.street.cam_y
	print("SLOPE travel ",travel," drop ",drop," peak far step ",peak," changed ",changed)
	return travel>9. and drop>1.25 and peak<.12
