extends RefCounted
## Coordinate system for an approach: +Z faces the incoming driver.
## Reuse the street kit's 32 m batches, only text is distance limited.
var p
var county

func build(owner):
	county=owner
	p=owner.p
	for a in [
		[-323,24,0,"MILL RD"],[-75,24,0,"MILL RD"],[-46,24,180,"MILL RD"],
		[14,24,180,"MILL RD"],[37,24,0,"MILL RD"],[60,24,180,"MILL RD"],
		[119,24,0,"MILL RD"],[-46,-49,90,"COUNTY 6"],[14,-49,0,"OAK LN"],
		[60,-49,0,"OAK LN"],[-323,84,90,"WEST END"],[37,84,-90,"COUNTY 6"],
		[37,84,90,"COUNTY 6"],[119,84,-90,"FARM LN"],[-75,143,180,"ELM ST"],
		[37,143,-90,"COUNTY 6"],[37,143,90,"COUNTY 6"]]:
		p.place(a[0],a[1],a[2])
		stop(a[3],6.25 if a[1]==24 else 5.55)
	for a in [[-362,24,-90],[257,24,90],[-46,-126,180],[37,205,0]]:
		p.place(a[0],a[1],a[2])
		speed()
	p.frame=Transform3D.IDENTITY
	# Walks follow the occupied side of each block, broken at side roads.
	for segment in [
		[-316,-80,88.08],[-70,32,88.08],[42,99,88.08],
		[-312,-80,147.08],[-70,32,147.08],[42,111,147.08],
		[-41,9,-53.26],[19,55,-53.26],[65,78,-53.26],
		[-39,8,-44.83],[19,55,-44.83],[65,81,-44.83]]:
		walk(segment[0],segment[1],segment[2])
	for x in [-72.,30.,44.]:
		for z in [84.,143.]:
			for j in 7:p.box(x,.021,z-2.58+.86*j,1.94,.016,.351,"e2debf")
	for x in [-62.,-9.,29.,69.]:
		drain(x,86.65)
		drain(x,145.65)
	for x in [-288.,-214.,-127.]:
		drain(x,145.65)
		drain(x,86.65)

func stop(street,offset):
	var x=4.64
	p.box(x,1.439,offset,.094,3.02,.083,"767971")
	for i in 5:
		var width=[.46,.739,.8,.739,.46][i]
		p.box(x,1.88+i*.161,offset+.075,width,.161,.054,"ede6ce")
		p.box(x,1.88+i*.161,offset+.11,width-.06,.13 if i in [0,4] else .161,.032,"af3223")
	county.road_label("STOP",Vector3(x,2.21,offset+.131),.0056)
	p.box(x,2.87,offset+.06,1.81,.327,.096,"ede6ce")
	p.box(x,2.87,offset+.12,1.764,.293,.046,"20504a")
	county.road_label(street,Vector3(x,2.87,offset+.15),.0054)
	p.box(x,.055,offset,.235,.198,.237,"827b70")
	if street!="MILL RD":
		p.box(1.56,.013,offset-.14,2.71,.014,.237,"e1dbbf")

func speed():
	p.box(5.42,1.28,0,.09,2.74,.088,"777970")
	p.box(5.42,2.05,.07,.74,1.02,.065,"363c38")
	p.box(5.42,2.05,.11,.68,.96,.046,"e7e2d1")
	county.road_label("SPEED\nLIMIT",Vector3(5.42,2.26,.141),.0045).modulate=Color("272922")
	county.road_label("25",Vector3(5.42,1.88,.141),.009).modulate=Color("272922")

func walk(start,end,z):
	var n=ceili((end-start)/2.25)
	var span=float(end-start)/n
	p.patch((start+end)*.5,z,end-start,1.55,"827767",.015)
	for i in n:
		p.patch(start+(i+.5)*span,z,span-.035,1.52,["b9ae9d","c0b6a4","c4b9a8"][(i+int(abs(z)))%3],.047)

func drain(x,z):
	p.patch(x,z,.91,.545,"565552",.008)
	for i in 7:p.box(x-.355+.118*i,.023,z,.061,.023,.48,"2e3130")
