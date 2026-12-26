extends RefCounted
## Local-only package. Stream each pair to the archive; never crawl the review directory.
var ui
var v
var c
var ok=true
var archive
var folder
var stamp
var saved={}
var visibility
var controls
var source_camera

func run(owner_ui,kind):
	ui=owner_ui
	v=ui.view
	c=ui.catalog
	var ids=[]
	if kind<=0:ids.append(ui.r.uid)
	else:
		for feedback in c.data.reviews.values():
			var id=feedback.uid
			if not c.items.has(id) or id in ids:continue
			if kind==1 and c.items[id].category!=ui.r.category:continue
			if kind==2 and feedback.status<2:continue
			if feedback.status==0 and feedback.note.strip_edges()=="":continue
			ids.append(id)
	if ids.is_empty():return "Chưa có phản hồi phù hợp"
	if not c.save():return "Không thể lưu phản hồi"
	stamp=Time.get_datetime_string_from_system().replace(":","-")+"-"+str(Time.get_ticks_msec())
	folder=c.directory.path_join(stamp)
	if kind<0:
		if DirAccess.make_dir_recursive_absolute(folder)!=OK:return "Không tạo được thư mục"
	else:
		archive=ZIPPacker.new()
		if archive.open(folder+".zip")!=OK:return "Không mở được ZIP"
	var report={"version":"04.8A","created":stamp,"items":[]}
	var notes="# The Creek · ArchitectureLab\n\n"
	controls=ui.lab.get_node("Interface")
	visibility=controls.visible
	source_camera=c.nav.snapshot()
	source_camera.h_offset=ui.get_viewport().get_camera_3d().h_offset
	source_camera.component=v.component
	source_camera.mode=ui.Stage.MODES[v.mode] if v.solo else "context"
	for field in ["solo","active","mode","component","auto","grid","axes","jade","collision","perspective","angle","tilt","factor","offset","point","extent","azimuth","elevation","eye_view","show_walls","cut_front"]:
		saved[field]=v.get(field)
	controls.hide()
	v.auto=false
	v.grid=false
	v.axes=false
	v.jade=false
	v.collision=false
	v.show_walls=false
	v.cut_front=false
	v.perspective=false
	v.mode=0
	for id in ids:
		var r=ui.r if id==ui.r.uid else c.items[id]
		var entry=c.stats(r)
		entry.preview=r.get("preview",1)
		entry.reviews=[]
		entry.lighting=ui.s.review.settings(ui.s)
		if id==ui.r.uid:entry.source_camera=source_camera
		notes+="## "+r.title+" · "+r.uid+"\n\n"+ui.location(r)+" · "+r.variant+"  \n"+r.source+"\n\n"
		for i in 4:
			var k=c.key(r,i)
			if not c.data.reviews.has(k) and not (id==ui.r.uid and i==ui.target):continue
			var feedback=c.review(r,i).duplicate()
			if kind==2 and feedback.status<2:continue
			feedback.key=k
			feedback.label=ui.STATUS[int(feedback.status)]
			feedback.scope=ui.TARGET[i]
			entry.reviews.append(feedback)
			notes+="- "+feedback.scope+" · "+feedback.label+" — "+feedback.note.replace("\n","\n  ")+"\n"
		var path=r.id+"/"+r.place+"-"+r.slot.validate_filename().replace(" ","-")+"/" if archive else ""
		if archive and previous_capture(entry,r,path):
			notes+="\n[Studio]("+entry.studio.image+") · [Tại chỗ]("+entry.context.image+")\n\n"
			report.items.append(entry)
			continue
		v.solo=false
		v.select(r)
		if saved.active.uid==id and not saved.solo and saved.point.distance_to(r.b.to_global(r.center))<saved.extent*.25:
			v.cut_front=saved.cut_front
			v.eye_view=saved.eye_view
			v.point=saved.point
			v.extent=saved.extent
			v.azimuth=saved.azimuth
			v.elevation=saved.elevation
			v.context_camera()
		# Let the roof dissolve before capturing; don't tint the material.
		v.overlay.hide()
		ui.s.view.h_offset=0
		for frame in 90:
			if not ui.s.settling and not ui.s.plan.homes.any(func(h):return h.transitioning()):break
			await ui.get_tree().process_frame
		entry.context=await capture(path+"context.webp")
		v.cut_front=false
		v.solo=true
		v.reset()
		if saved.active.uid==id and saved.solo:
			v.angle=saved.angle
			v.tilt=saved.tilt
			if saved.component=="" and not saved.jade:
				v.factor=saved.factor
				v.offset=saved.offset
			v.perspective=saved.perspective
			v.orbit()
		v.cam.h_offset=0
		entry.studio=await capture(path+"studio.webp")
		notes+="\n[Studio]("+entry.studio.image+") · [Tại chỗ]("+entry.context.image+")\n\n"
		report.items.append(entry)
		if not ok:break
	write("manifest.json",JSON.stringify(report,"\t",true,true).to_utf8_buffer())
	write("REVIEW.md",notes.to_utf8_buffer())
	if archive and archive.close()!=OK:ok=false
	if not archive and ok:
		c.data.captures[ui.r.uid]=stamp
		ok=c.save()
	for k in saved:v.set(k,saved[k])
	v.redraw_view()
	ui.align_camera()
	controls.visible=visibility
	if not ok:return "Ghi tệp thất bại · Kiểm tra thư mục"
	return ("Đã xuất ZIP · %d vị trí"%ids.size()) if archive else "Đã lưu 2 ảnh và thông tin · "+ui.r.id

# Use the user's last clean pair with its original camera, never a directory scan.
func previous_capture(entry,r,path):
	var previous=c.data.captures.get(r.uid,"")
	if previous=="" or previous!=previous.get_file() or previous.contains(".."):return false
	var dir=c.directory.path_join(previous)
	if not FileAccess.file_exists(dir+"/manifest.json"):return false
	var state=JSON.parse_string(FileAccess.get_file_as_string(dir+"/manifest.json"))
	if not state is Dictionary or state.get("items",[]).size()!=1:return false
	var original=state.items[0]
	if original.get("preview",-1)!=entry.preview and r.has("recipe"):return false
	if original.get("instance")!=r.uid or original.get("variant")!=r.variant:return false
	for k in ["context","studio"]:
		if not FileAccess.file_exists(dir+"/"+k+".webp"):return false
	for k in ["context","studio"]:
		entry[k]=original[k]
		entry[k].image=path+k+".webp"
		write(entry[k].image,FileAccess.get_file_as_bytes(dir+"/"+k+".webp"))
	entry.source_camera=original.source_camera
	entry.lighting=original.lighting
	entry.captured_at=previous
	return true

func capture(path):
	await ui.get_tree().process_frame
	var img=await ui.u.clean_frame()
	write(path,img.save_webp_to_buffer(true,.95))
	var state=c.nav.snapshot()
	state.image=path
	var camera=ui.get_viewport().get_camera_3d()
	state.projection=camera.projection
	state.near=camera.near
	state.far=camera.far
	state.h_offset=camera.h_offset
	return state

func write(path,bytes):
	if bytes.is_empty():ok=false
	if archive:
		if archive.start_file(path)!=OK:
			ok=false
			return
		if archive.write_file(bytes)!=OK:ok=false
		if archive.close_file()!=OK:ok=false
	else:
		var file=FileAccess.open(folder.path_join(path),FileAccess.WRITE)
		if not file or not file.store_buffer(bytes):ok=false
