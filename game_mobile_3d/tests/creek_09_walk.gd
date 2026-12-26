extends "res://tests/creek_travel.gd"
# Run at --fixed-fps 60, supply an absolute ffmpeg executable as third user argument.
var writer:FileAccess
func run():
	await setup()
	report=FileAccess.open(out.path_join("film.tsv"),FileAccess.WRITE)
	film_walk=true
	var options:=PackedStringArray(["-hide_banner","-loglevel","error","-y","-f","image2pipe","-framerate","30","-vcodec","mjpeg","-i","pipe:0","-c:v","libx264","-pix_fmt","yuv420p","-crf","17","-movflags","+faststart","-an",out.path_join("Jade.mp4")])
	var pipe:=OS.execute_with_pipe(OS.get_cmdline_user_args()[2],options)
	if pipe.is_empty():
		quit(1)
		return
	writer=pipe.stdio
	s.command("fresh")
	m=s.plan.homes[9]
	s.select_house(9)
	s.set_lens(3)
	s.zoom=.722
	s.pitch=.934
	lab.lighting.set_minutes(480)
	s.lighting()
	await travel("entry",[[0.,11.71],[0.,3.69],[0.,-3.731,3.2],[-2.48,-3.731,3.2]])
	s.pov()
	s.pitch=.017
	await travel("parlor",[[-2.34,4.21],[-2.34,2.492]])
	await look_around(1.483)
	s.pov()
	m=s.plan.homes[10]
	s.select_house(10)
	s.set_lens(3)
	s.zoom=.744
	s.pitch=.891
	lab.lighting.set_minutes(910)
	s.lighting()
	await travel("drive",[[0.,15.342],[0.,6.23],[0.,-.142]])
	s.pov()
	s.pitch=.013
	await travel("windows",[[.82,8.843],[.82,1.241]])
	await look_around(1.236)
	s.pov()
	s.pitch=.916
	s.zoom=.693
	await travel("loft",[[-5.59,4.814],[-5.59,-4.114,3.2],[-.1,-4.12,3.2]])
	m=s.plan.homes[11]
	s.select_house(11)
	s.set_lens(3)
	s.pitch=.896
	s.zoom=.723
	lab.lighting.set_minutes(1080)
	s.lighting()
	await travel("machine",[[3.12,12.45],[3.12,2.14],[3.12,-.952]])
	s.pov()
	s.pitch=.029
	lab.lighting.set_minutes(1260)
	s.lighting()
	await travel("night",[[0.,12.71],[0.,8.67]])
	await look_around(.671)
	s.pov()
	m=s.plan.homes[10]
	s.select_house(10)
	s.set_lens(3)
	s.command("aged")
	lab.lighting.set_minutes(853)
	s.lighting()
	s.pitch=.842
	s.zoom=.72
	await travel("damage",[[0.,11.9],[0.,6.601]])
	writer.close()
	report.close()
	for i in 200:
		if not OS.is_process_running(pipe.pid):break
		OS.delay_msec(20)
	print("END film ",passed,"/",attempts," ticks ",tick)
	quit(int(passed!=attempts or tick<300))

func step():
	await physics_frame
	if tick%2==0:writer.store_buffer(root.get_texture().get_image().save_jpg_to_buffer(.936))
	tick+=1

func look_around(arc:float):
	for j in 174:
		s.orbit=m.rotation.y+arc*sin(TAU*j/174.)*sin(PI*j/174.)
		s.frame_view()
		await step()
