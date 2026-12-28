extends RefCounted
## One seamless 8 m page at 16 texels per metre. R = broad patches,
## G = worn soil, B = little shoots, A = chips in stone and paths.
const SIZE=128
const PATCH=[
	["...11111","..1111111","11111111",".11111"],
	["..1111","11111111","111111111","..1111111",".....111"],
	["1111","1111111","..1111111",".....11111",".......11"],
	["..1111",".11111","1111","1111","11"]]
const SPROUT=[
	["...+..","-..+.+","-+.+.+",".--+-."],
	[".+...","-+..+",".-++.",".--.."],
	["....+","-..++","-++-.",".--.."],
	["..+.",".-++","--.."]]
const STONE=[
	["..++",".++++","-++-",".--"],
	[".++","+++","-+","-"],
	[".+","++","-."],
	["...++",".+++++","+++++-","---.."]]

var bytes:=PackedByteArray()
var rng:=RandomNumberGenerator.new()

func mark(x:int,z:int,channel:int,shape:Array,scale:int,value:int)->void:
	var direction:=1 if rng.randi()&1 else -1
	for row in shape.size():
		for col in shape[row].length():
			var symbol=shape[row][col]
			if symbol==".":continue
			var color:int=255-value if symbol=="-" else value
			for dz in scale:
				for dx in scale:
					var u=(x+direction*(col*scale+dx))&127
					var v=(z+row*scale+dz)&127
					bytes[(u+v*SIZE)*4+channel]=color

func bake(broad_shoots:=false)->Texture2D:
	rng.seed=71803
	bytes.resize(SIZE*SIZE*4)
	bytes.fill(128)
	for i in SIZE*SIZE:bytes[i*4+1]=0
	# Pigment boundaries stay in world space. Leave quiet spaces between
	# clusters and keep neighbouring dabs in the same colour family.
	for i in 46:
		var x=rng.randi()&127
		var y=rng.randi()&127
		var color=[38,74,182,211][rng.randi()%4]
		mark(x,y,0,PATCH[rng.randi()%4],2,color)
		for j in 4:
			mark(x+rng.randi_range(-12,12),y+rng.randi_range(-5,11),0,PATCH[rng.randi()%4],1,color)
	for i in 9:
		var x=rng.randi()&127
		var y=rng.randi()&127
		for j in 9:
			mark(x+rng.randi_range(-8,8),y+rng.randi_range(-6,6),1,PATCH[rng.randi()%4],2 if j==0 else 1,255 if j<5 else 164)
	for i in 34:
		var x=rng.randi()&127
		var y=rng.randi()&127
		for j in 3:
			# Keep the draw sequence identical for the stone and road chips.
			var u:int=x+rng.randi_range(-9,9)
			var v:int=y+rng.randi_range(-8,8)
			var form:Array=SPROUT[rng.randi()%4]
			var lead:=broad_shoots and j==0 and i%4!=0
			if lead and (i&2)!=0:
				var turned: Array=[]
				for col in form[0].length():
					var line:=""
					for row in form:line+=row[col]
					turned.append(line)
				form=turned
			mark(u,v,2,form,2 if lead else 1,223 if j==0 else 191)
	for i in 92:
		mark(rng.randi()&127,rng.randi()&127,3,STONE[rng.randi()%4],1,rng.randi_range(174,227))
	var page=Image.create_from_data(SIZE,SIZE,false,Image.FORMAT_RGBA8,bytes)
	page.generate_mipmaps()
	return ImageTexture.create_from_image(page)
