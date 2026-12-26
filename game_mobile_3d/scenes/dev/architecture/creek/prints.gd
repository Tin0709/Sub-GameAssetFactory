extends RefCounted
## Each plate is a 64x64 design. Clamp sample centres within the plate.
static func atlas()->ImageTexture:
	var a:=Image.create_empty(128,128,false,Image.FORMAT_RGBA8)
	for i in 64:
		for j in 64:
			var hill:=absf(i-36)*.74+23.+3.*sin(i*.48)
			var valley:=44.+6.*sin(i*.17)+2.*cos(i*.43)
			var c:="ecad83" if j<28 else "ffcf98"
			if Vector2(i-48,j-15).length()<6.:c="fff0c5"
			if j>hill or j>35.+5.*sin(.24*i):c="657884"
			if j>valley:c="395663"
			if j>54.+5.*cos(.13*i):c="1e383c"
			if i%13<5 and j>45+(i%13-2 if i%13>2 else 2-i%13)*5:c="1e383c"
			a.set_pixel(i,j,Color(c))
			var night:="142744" if absf(j-i*.48-17.)<7.+cos(i*.55)*3. else "0e1e36"
			if i in [1,62] or j in [1,62]:night="54747c"
			a.set_pixel(64+i,j,Color(night))
			a.set_pixel(i,64+j,Color("112629"))
			var label:bool=abs(i-32)<22 and abs(j-27)<11
			if label or (abs(i-32)<16 and j in [44,45,49]):
				a.set_pixel(64+i,64+j,Color("fce4a7"))
			if label and (abs(i-32)+abs(j-27)<7 or (j in [24,26,29] and abs(i-32)>9)):
				a.set_pixel(64+i,64+j,Color("a43826"))
	for k in 53:
		var px:=68+(k*43)%55
		var py:=4+(k*29)%56
		var r:=1
		a.fill_rect(Rect2i(px,py,r,r),Color("ffe7ad"))
		if k%9==0:
			a.fill_rect(Rect2i(px,py-1,1,3),Color("fff2cf"))
			a.fill_rect(Rect2i(px-1,py,3,1),Color("fff2cf"))
	for k in 4:
		var r:float=[7.,5.,3.,4.][k]
		for i in range(-10,11):
			for j in range(-9,10):
				var col:String=["e7af54","79cbd2","e57649","cdc3a2"][k]
				if Vector2(i,j*.72).length()<=r:
					a.set_pixel(76+14*k+i,31+[-4,5,-9,7][k]+j,Color(col).darkened(.26 if i+j>2 else 0.))
				if k==1 and absf(float(j)+i*.42)<1. and abs(i)<9:a.set_pixel(90+i,36+j,Color("f5daa2"))
	for j in 6:
		a.fill_rect(Rect2i(6,73+j*8,[21,37,30,41,26,6][j],2),Color("9deca6"))
	return ImageTexture.create_from_image(a)
