extends RefCounted
const SPOTS={
 "town":[-32,94,133,-12,0,12],"shops":[-22,1.67,22,-46,2.9,39],
 "church":[23,1.84,20,14,6,41],"clinic":[-129,5.5,20,-150,2,-14],
 "elm":[-215,5,147,-184,3,176],"bridge":[635,2.1,21,669,1,24],
 "creek":[215,4.,-117,201,-2,-133],"meadow":[607,13.,459,741,8,407],
 "dairy":[275,30,-81,149,1,6],"farm":[149,3.3,29,168,2,-12],
 "forest":[334,10,-69,298,14,-103],"west":[-400,28,-109,-35,2,24],
 "barn":[160,6.,6,178,2,-16],"driver":[-248,1.54,26,-110,2,24],
 "station":[34,2.,19,49,2,-4],"motel":[66,2.,-39,83,2,-22],
 "hill":[225,20,121,26,2,35],"timber":[215,3.7,-122,214,2.,-150]}
func wait_frames(n):
	for i in n:await RenderingServer.frame_post_draw
func snap(w,path,tag):
	await wait_frames(6)
	var im=w.camera.get_viewport().get_texture().get_image()
	im.save_jpg(path+"/"+tag+".jpg",.946)
	print("SHOT ",tag)
func pose(w,entry):
	w.set_camera(2)
	w.fly=Vector3(entry[0],entry[1],entry[2])
	var diff=Vector3(entry[3],entry[4],entry[5])-w.fly
	w.street.orbit=atan2(-diff.x,-diff.z)
	w.street.pitch=-asin(diff.normalized().y)
	w.valley.refresh(w.fly,true)
func run(w,path):
	await wait_frames(14)
	w.get_node("Interface").hide()
	if "gallery" in w.args:
		w.set_camera(4)
		w.set_hour(720)
		await snap(w,path,"atlas-clean")
		w.get_node("Interface").show()
		w.hud.get_parent().hide()
		w.readout.hide()
		await snap(w,path,"atlas")
		w.hud.get_parent().show()
		w.readout.show()
		w.get_node("Interface").hide()
		for key in SPOTS:
			pose(w,SPOTS[key])
			for h in ([930] if "quick" in w.args else [390,480,720,930,1050,1260,0] if key in ["town","farm","shops","timber","elm","station","dairy"] else [480,1050]):
				w.set_hour(h)
				await snap(w,path,key+"-%04d"%h)
		for i in [0,3,6,10,11,13,15,17,18,20]:
			var a=w.PLACES.values()[i]
			w.teleport(a[0],a[1])
			w.set_hour(760)
			await wait_frames(28)
			await snap(w,path,"Jade-%02d"%i)
		w.cycle_state()
		w.teleport(-43,28)
		w.set_hour(1050)
		await wait_frames(24)
		await snap(w,path,"after")
		w.get_node("Interface").show()
		await snap(w,path,"controls")
