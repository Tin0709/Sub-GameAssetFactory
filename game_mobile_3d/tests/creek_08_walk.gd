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
	m=s.plan.homes[8]
	s.select_house(8)
	s.set_lens(3)
	s.zoom=.671
	s.pitch=.934
	lab.lighting.set_minutes(720)
	s.lighting()
	await travel("entry",[[0.,11.71,-.5],[0.,6.43],[0.,.73],[0.,-3.708]])
	s.pov()
	s.pitch=.021
	lab.lighting.set_minutes(909)
	s.lighting()
	await travel("eyes",[[0.,5.345],[0.,-3.547]])
	await look_around(.731)
	s.pov()
	s.zoom=.629
	s.pitch=.913
	await travel("hall",[[.02,-3.702],[-7.039,-3.702],[-7.039,-9.965,-.5]])
	lab.lighting.set_minutes(1070)
	s.lighting()
	await travel("garden",[[10.21,8.77,-.5],[10.21,.123,-.5],[14.428,.123,-.5]])
	s.pov()
	s.pitch=.019
	lab.lighting.set_minutes(1260)
	s.lighting()
	await travel("eve",[[0.,11.736,-.5],[0.,6.43],[0.,.31]])
	await look_around(.69)
	s.pov()
	s.command("aged")
	lab.lighting.set_minutes(853)
	s.lighting()
	s.pitch=.842
	s.zoom=.532
	await travel("relief",[[0.,5.476],[0.,-.31]])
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
