extends "../corn_kit.gd"
## A single nearest-sampled 64px field sheet. Each 16px motif is drawn
## root-first to fit the corn kit's UV convention. Keep an empty pixel
## between neighbours; distance sampling must not bleed into another crop.
const KEYS=["straw","hay","pasture","fallow","soy","sun","clover","berry",
	"pumpkin","melon","veg","violet","red","head","vine","corn"]
const LEAF=["50672e","718938","90ad4b"]
var slot:Vector2i
var rng=RandomNumberGenerator.new()

func dot(x:int,y:int,code):
	if x<0 or x>14 or y<0 or y>14:return
	ink.set_pixel(slot.x+x,slot.y+y,Color(code))

func blade(x:int,y:int,side:int,length:int,colors):
	for j in length:
		var h=y+mini(j,2)-maxi(0,j-4)
		dot(x+j*side,h,colors[0])
		if j==length-1:break
		dot(x+j*side,h+1,colors[1])
		if j>0:dot(x+j*side,h+2,colors[2])

func grass(k):
	var base=["926331","b28238","657b35","6e6a39"][k]
	var mid=["d9994a","ddbc62","638e36","968c49"][k]
	var tip=["f4d488","f5df88","a6c34f","c6b060"][k]
	for i in 16:
		var h=rng.randi_range(5,14)
		var lean=rng.randi_range(-2,2)
		for y in h:
			var x=1+i%12+roundi(float(y)*lean/h)
			dot(x,y,base if y<h/3 else mid if y<h-2 else tip)
			if (i%3==1 and y>h-4) or y<h*5/6:dot(x+1,y,mid)
	if k==3:
		for x in [4,10]:
			dot(x,11,"e6dcba")
			dot(x+1,10,"c5a15f")

func bush(key):
	var shades=["215343","42794a","679e48"] if key=="soy" else LEAF
	if key=="clover":shades=["436b36","678f40","96b95d"]
	if key=="berry":shades=["304533","50663b","7d8c51"]
	for y in 12:dot(7,y,"795332" if key=="veg" else shades[1])
	for j in 6:
		var y=1+j*2
		var side=1 if j%2 else -1
		blade(7,y,side,7-j/2,shades)
		if key=="clover" and j in [2,4,5]:
			for x in [3,4]:dot(7+x*side,y+4,"e094a5")
			dot(7+4*side,y+3,"ae5e84")
		if key=="berry" and j in [1,2,4]:
			for x in [2,3]:dot(7+x*side,y+2,"473250")
			dot(7+2*side,y+3,"9771ac")
		if key=="veg" and j in [1,2,3]:
			for v in 2:
				for u in 2:dot(7+(2+u)*side,y+v,"f06034" if v+u>1 else "ae3322")

func flower(key):
	var petal="8850a4" if key=="violet" else "bb3b34"
	var rim="ca9aea" if key=="violet" else "f4785c"
	for x in [3,7,11]:
		var h=12 if x==7 else 8 if x==3 else 10
		for y in h:dot(x,y,"566e30")
		blade(x,0,-1,4,LEAF)
		blade(x,h-6,1,4,LEAF)
		for j in 3:
			for k in 3:dot(x+j-1,h+k-1,rim if k==2 or j==2 else petal)
		dot(x,h,"ffce60" if key=="red" else "eec3ee")
		dot(x,h+2,rim)

func paint():
	rng.seed=1496
	ink.fill(Color.TRANSPARENT)
	for i in KEYS.size():
		slot=Vector2i(i%4,i/4)*16
		var key=KEYS[i]
		match key:
			"straw","hay","pasture","fallow":grass(i)
			"soy","clover","berry","veg":bush(key)
			"violet","red":flower(key)
			"pumpkin","melon":
				for x in 15:
					var palette=["bf531b","ea7424","ffa334"] if key=="pumpkin" else ["236034","549d43","99c953"]
					for y in 15:
						var stripe=posmod(x+(1 if y in [4,5,6,12] else 0),5)
						dot(x,y,palette[0 if stripe<2 or y<2 else 2 if stripe==3 or y>12 else 1])
			"sun","corn","vine":
				for y in 15:
					dot(7,y,"54652f")
					if key=="corn":dot(8,y,"8c9545")
				for j in (6 if key!="sun" else 4):
					blade(7,j*2,1 if j%2 else -1,7 if j<4 else 5,LEAF)
				if key=="vine":
					for x in 15:
						for y in 15:
							var r=Vector2(x-7,y-7)
							if r.length_squared()>46.-(12. if (x*y)%5==1 else 0.):continue
							dot(x,y,"47682f" if y<5 else "9fb24e" if x==7 or abs(x-7)==abs(y-7) else "72993d")
				if key=="corn":
					for x in [6,7,8]:dot(x,14,"ebc86c")
			"head":
				for x in 15:
					for y in 15:
						var d=Vector2(x-7,y-7).length_squared()
						if d>43 and (d>53 or (x+y)%3==1):continue
						dot(x,y,"57361a" if d<12 else "905123" if d<21 else "ec942a" if d<28 or y<3 else "ffe163")
	ink.fix_alpha_edges()
	ink.generate_mipmaps()
	return ImageTexture.create_from_image(ink)

func cell(key)->Rect2:
	var i=KEYS.find(key)
	return Rect2((i%4)*16,(i/4)*16,15,15)

func crown(at,dir,other,rect):
	face(at-dir-other,at+dir-other,at+dir+other,at-dir+other,rect,1)

func rosette(center,radius,height,hue):
	for i in 4:
		var u=Vector3.RIGHT.rotated(Vector3.UP,i*PI*.5+.36)
		var v=u.cross(Vector3.UP)*radius*.68
		var arm=u*radius*1.62+Vector3.UP*height*(1.+i*.18)
		face(center-v,center+v,center+arm+v,center+arm-v,cell("vine"),1,hue)

func crop(key:String,material:Material,distant:bool)->ArrayMesh:
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size={
		"corn":Vector2(1.32,2.15),"sun":Vector2(.93,1.6),
		"straw":Vector2(.76,.31),"hay":Vector2(.86,.48),"pasture":Vector2(1.18,.62),
		"clover":Vector2(1.13,.58),"soy":Vector2(1.06,.82),"berry":Vector2(1.19,1.14),
		"melon":Vector2(1.26,.39),"pumpkin":Vector2(1.35,.49),"veg":Vector2(.95,1.02),
		"violet":Vector2(.87,.65),"red":Vector2(.85,.52),"fallow":Vector2(.68,.49)}[key]
	var rect=cell("vine" if key in ["pumpkin","melon"] else key)
	var base=Vector3.DOWN*.042
	var w=size.x
	var h=size.y
	if key not in ["pumpkin","melon"]:cross_cards(base,w,h+.042,rect)
	if not distant:
		if key in ["pasture","straw","fallow","clover"]:
			var arm=Vector3(.28,0.,-.28)*w
			var tip=Vector3(.24,h,.24)*.81
			face(base-arm,base+arm,tip+arm,tip-arm,rect,1,Color("dfedce"))
			face(base-arm,base+arm,tip+arm-Vector3(.52,0,.49),tip-arm-Vector3(.52,0,.49),rect,1)
		if key in ["veg","clover","violet","red","soy","sun","berry"]:
			rosette(base,w*.45,h*.43,Color("b4c86c"))
	if key=="sun":
		# Upright stalk, disk tilted into the isometric sightline.
		crown(Vector3.UP*h,Vector3.RIGHT*.31,Vector3(0,.24,-.227),cell("head"))
		if not distant:
			crown(Vector3(0,.73,0),Vector3(.37,.13,.03),Vector3(0,0,.245),rect)
	elif key in ["melon","pumpkin"]:
		var center=Vector3(.06,.0,.05)
		var height=.42 if key=="pumpkin" else .33
		if not distant:
			rosette(base,.49,.22,Color("97be89"))
			# Two runners connect the outer leaf whorls to the main stem.
			for tip in [Vector3(.61,.031,.21),Vector3(-.35,.026,-.49)]:
				var tangent=tip.cross(Vector3.UP).normalized()*.19
				face(-tangent+Vector3.UP*.024,tangent+Vector3.UP*.024,
					tip*1.34+tangent,tip*1.34-tangent,cell("vine"),1,Color("bfce94"))
				rosette(tip,.34,.182,Color("c0d285"))
			box(center+Vector3.UP*.008,center+Vector3.UP*height,.48,.45,cell(key),Color.WHITE,false)
			box(center+Vector3.UP*height,center+Vector3.UP*(height+.1),.068,.068,Rect2(39,54,1,1),Color.WHITE,false)
		crown(center+Vector3.UP*height,Vector3.RIGHT*.24,Vector3.BACK*.225,cell(key))
		crown(Vector3.UP*.092,Vector3.RIGHT*.64,Vector3(0,.096,.35),rect)
	elif key not in ["straw","fallow","pasture"]:
		crown(Vector3.UP*h*.76,Vector3.RIGHT*w*.484,Vector3(0,h*.112,w*.384),rect)
	st.index()
	var mesh=st.commit()
	mesh.surface_set_material(0,material)
	return mesh
