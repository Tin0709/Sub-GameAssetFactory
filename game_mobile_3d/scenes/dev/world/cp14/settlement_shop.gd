extends "res://scenes/dev/architecture/creek/merchants.gd"
## The CP07 row shared a party wall on a 10 m pitch. On the new 11 m lots
## each shop needs its own end wall and parapet, including cutaway layers.
func shop_shell():
	super.shop_shell()
	if tenant==2:return
	at(0,0,0)
	layer="walls"
	base(5.,1.68,0,.32,3.36,14.334,paint,BRICK,0.)
	layer="roof"
	box(4.894,3.77,-.076,.212,.38,13.768,paint,BRICK)
	box(4.894,4.016,-.06525,.218,.112,13.7465,IRON,METAL)
