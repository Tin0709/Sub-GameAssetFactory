extends "corn_kit.gd"
## Holloway winter wheat. Each card carries four ears, long flags
## and stubble. UV regions below 45 are independent of the distant stand.
func straw():
	ink.fill(Color.TRANSPARENT)
	for v in 4:
		var left=v*16
		for j in 5:
			if j==(v*3+1)%5:continue
			var x=left+2+j*3
			var tip=13+posmod(j*3+v*2+j*v,8)
			var lean=1 if (v+j)%2 else -1
			var stalk=Color("bc9147") if j%2 else Color("aa813f")
			for y in range(tip-3):
				var u=x if y<tip-8 else x+lean
				ink.set_pixel(u,y,stalk.darkened(.37 if y<4 else .17 if y<8 else 0.))
				if y==tip-8:ink.set_pixel(x,y,stalk)
			# Alternating stepped kernels, pale awn, and two flag leaves.
			for k in 5:
				var u=x+lean
				var y=tip-4+k
				ink.set_pixel(u,y,Color("e7b657") if k<3 else Color("f3ce78"))
				if k<4:ink.set_pixel(u-lean,y,Color("c99640") if k%2 else Color("dbac52"))
			ink.set_pixel(x+lean,tip+1,Color("f8d58e"))
			for side in [-1,1]:
				var py=2+posmod(v+j+side,5)
				for k in 5:
					var px=x+side*k
					if px<left or px>=left+16:break
					var y=py+mini(k,3)
					ink.set_pixel(px,y,Color("aa903f") if k<3 else Color("d6ae50"))
					if k<3:ink.set_pixel(px,y+1,Color("937632"))
	for x in 30:
		var tip=11+posmod(x*3+x/5,5)
		for y in tip:
			var c=Color("916531") if y<5 else Color("bc9148") if y<tip-2 else Color("e8bd69")
			ink.set_pixel(1+x,46+y,c.darkened(.105 if (x+y/4)%3==0 else 0.))
	for y in 18:
		for x in 18:
			var c=Color(["a88041","b98a42","d4aa55","dfb763","d6a24a","b28a43"][y%6])
			if (x*3+y/2)%7==3:c=c.lerp(Color("efc86d"),.56)
			ink.set_pixel(x+34,y+45,c)
	ink.fix_alpha_edges()
	ink.generate_mipmaps()
	return ImageTexture.create_from_image(ink)

func heads(material):
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var arm=Vector3(.47,0,0).rotated(Vector3.UP,PI*.25*i)
		var base=Vector3(0,-.039,0) if i%2==0 else Vector3(.17,-.039,.09)*(i-2)
		var tip=base+Vector3(.052*(i-2),1.12-i*.038,.063)
		face(base-arm,base+arm,tip+arm,tip-arm,Rect2(i*16,0,16,22),1)
	st.index()
	var data=st.commit_to_arrays()
	var mesh=ArrayMesh.new()
	var far=PackedInt32Array()
	for start in [0,12]:far.append_array(data[Mesh.ARRAY_INDEX].slice(start,start+6))
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{.041:far})
	mesh.set_meta("far_indices",far)
	mesh.surface_set_material(0,material)
	return mesh
