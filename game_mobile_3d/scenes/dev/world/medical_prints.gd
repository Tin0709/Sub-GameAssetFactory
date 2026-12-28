extends "../architecture/creek/details.gd"
## 32×24 panels on the shared Loom sheet. The two films are fictional
## period props. Keep all glyphs, dials and supplies off the geometry.
func draw_panel(t):
	match t:
		0: # Amber trace, green raster, moulded bank of membrane keys.
			p.fill(Color("b3b8a9"))
			border(0,"697878")
			panel(1,1,22,20,"0b302e")
			for y in [4,8,12,16]:r(3,y,18,1,"164039")
			for x in [5,9,13,17]:r(x,3,1,16,"164039")
			for x in 18:
				var pulse=[1,1,2,1,0,2,6,-2,1,1,2,3,2,1,1,1,2,1]
				var j=pulse[x]
				var a=pulse[maxi(0,x-1)]
				r(3+x,10-maxi(a,j),1,1+absi(j-a),L)
				r(3+x,16-roundi(1.34*cos(x*.76)),1,1,GOLD)
			text("72",3,12,L)
			r(24,2,6,4,K)
			r(25,3,2,2,L)
			for j in 3:
				for i in 2:r(24+4*i,7+j*3,3,2,B if i else M)
			disc(27,18,2,K)
			r(27,16,1,2,P)
			r(3,22,12,1,K)
		1: # Backlit rib film.
			p.fill(Color("22394b"))
			border(1,"3c5a70")
			r(15,2,2,20,"7799aa")
			for j in 9:r(15,3+j*2,2,1,"b1c7ca")
			for s in [-1,1]:
				for j in 15:
					var a=mini(8,mini(3+j,17-j))
					r(16-a if s<0 else 16,j+4,a,1,"152938")
				for j in 6:
					var y=j*2+4
					var w=mini(8,j+5)
					r(16-w if s<0 else 17,y,w-1,1,"759aa9")
					r(16-w if s<0 else 16+w,y+1,1,2,"62899f")
					r(16-w if s<0 else 14+w,y+2,2,1,"9ebec4")
				r(4 if s<0 else 20,5,8,1,"cbdacf")
				disc(5 if s<0 else 26,6,2,"a6b8c0")
			r(3,2,3,1,P)
			r(23,20,6,1,"9db4c1")
		2: # Hand and wrist film, stepped negative contours.
			p.fill(Color("172e41"))
			border(1,"4e6e86")
			for x in [12,18]:
				r(x,16,3,6,"759caa")
				r(x+1,17,1,5,"ccd9d2")
			for j in 4:
				var x=9+j*4
				var y=[6,3,2,4][j]
				r(x,y,2,10-y,"c3dad8")
				r(x,y+2,2,1,"718e9f")
				r(x,11,3,4,"9bb6c2")
				r(x+1,11,1,4,"e4ece3")
				r(x+1,15,2,2,"648599")
			for j in 4:r(23+j,14-j,2,2,"b9d0cf")
			r(4,3,2,1,P)
		3: # Waiting room campaign.
			p.fill(Color("f6e8bd"))
			r(0,0,32,5,TEAL)
			r(4,2,20,1,P)
			for x in [11,20]:disc(x,10,4,RED)
			for y in 9:r(7+y,10+y,18-2*y,1,RED)
			for x in [3,5,7,9,11,13,15,17]:r(x,20,1,1,B)
			r(22,20,7,1,TEAL)
			r(7,11,7,1,P)
			r(13,9,1,2,P)
			r(14,7,1,3,P)
			r(15,9,1,5,P)
			r(16,12,1,3,P)
			r(17,11,8,1,P)
		4: # Eye chart.
			p.fill(Color(P))
			text("E",13,1,K)
			for i in 3:
				for j in 3:
					var x=4+j*10
					var y=9+i*5
					r(x,y,5-i,1,K)
					r(x,y+3,5-i,1,K)
					r(x if (i+j)%2 else x+4-i,y,1,4,K)
			r(0,13,32,1,RED)
			r(0,18,32,1,TEAL)
		5: # Black schoolhouse clock, red sweep hand.
			p.fill(Color(K))
			for i in 24:
				for j in 32:
					var xy=Vector2((j-15.5)*.75,i-11.5)
					if xy.length()<10.9:r(j,i,1,1,P)
			for i in 12:
				var a=Vector2.from_angle(i*PI/6.)
				r(15+roundi(a.x*12.),11+roundi(a.y*9.),2,2,K)
			for j in 8:r(15+j,11-j/2,2,1,K)
			for j in 5:r(15-j,11-j,2,2,K)
			for j in 9:r(16,11+j,1,1,RED)
			disc(16,11,1,K)
		6: # Dial, battery indicator and rectangular key bank.
			p.fill(Color("95a5a6"))
			border(0,M)
			disc(10,11,9,K)
			disc(10,11,7,P)
			for x in range(6,16,2):r(x,6,1,2,M)
			for j in 5:r(10+j,12-j,1,1,RED)
			disc(10,12,1,K)
			panel(21,2,9,5,K)
			r(22,3,5,2,L)
			for j in 3:
				r(22,10+j*4,7,3,K)
				r(23,10+j*4,6,2,RED if j==2 else B)
		7,8: # Medicine cupboard. Multiple shelf runs in one print.
			p.fill(Color("324a50" if t==7 else "6d5541"))
			for j in 2:
				for i in 5:
					var x=1+i*6
					var y=10+12*j
					var h=6+(i+j+t)%3
					var band=[TEAL,A,SKY,RED,B][(i+j*3+t)%5]
					if t==7:
						r(x,y-h,5,h,"e5e1cb")
						r(x,y-h,5,2,band)
						r(x+1,y-h+3,3,1,K)
						r(x+3,y-1,2,1,S)
					else:
						r(x,y-h,5,h,"995727")
						r(x+1,y-h-2,3,2,P)
						r(x,y-h+2,5,h-3,P)
						r(x,y-h+2,5,1,band)
						r(x+1,y-h+4,2,1,K)
				r(0,10+j*12,32,1,S)
				r(0,11+j*12,32,1,M)
			if t==7:diagonal(20,9,10,"8ca7ac")
		9: # Flat dressings tied into paper packets.
			p.fill(Color("d6c497"))
			for j in 4:
				r(0,j*6,32,5,"f0e4c5")
				r(3,j*6+1,8,3,TEAL if j%2 else B)
				r(4,j*6+2,5,1,P)
				r(15,j*6+2,11-j,1,M)
			for x in [1,29]:r(x,0,1,24,"b59d76")
		10: # File run with alphabet tabs.
			p.fill(Color("453e34"))
			for j in 8:
				var y=1+(j*7)%4
				r(j*4,y,3,24-y,"d5b56e" if j%2 else "efdaa9")
				r(j*4,y,3,3,[B,TEAL,A,RED][j/2])
				r(j*4+1,y+5,1,8-j%3,M)
				r(j*4,18,3,3,P)
		11: # Counterweight scale.
			p.fill(Color("f0ecd6"))
			border(0,K)
			for j in 2:
				r(1,10+j*10,30,1,M)
				for i in range(2,31,2):
					var h=6 if i%8==0 else 3
					r(i,10+10*j-h,1,h,K)
				var x=5+j*16
				r(x,3+10*j,5,8,K)
				r(x+2,4+10*j,1,6,RED)
		12: # Blue-grey spoke guard and bright push rim.
			p.fill(Color("212c34"))
			for y in 24:
				for x in 32:
					var v=Vector2((x-15.5)*.75,y-11.5)
					var d=v.length()
					if d<9.9:r(x,y,1,1,S if d>8.9 else M if abs(sin(8.*v.angle()))<.22 else "384959")
					if d<2.54:r(x,y,1,1,P if d>1.63 else K)
		13: # Paper chart with hand-marked check boxes.
			p.fill(Color("fbebc6"))
			r(2,1,7,3,TEAL)
			r(12,2,15,1,K)
			for i in 4:
				var y=6+i*4
				r(2,y,3,3,M)
				r(3,y+1,1,1,P)
				r(7,y+1,21-i%3*4,1,M)
				if i!=1:diagonal(2,y+2,4,B)
			r(24,18,5,2,RED)
		14: # Ventilation and thermostat.
			p.fill(Color(DYE))
			for j in range(2,23,4):
				r(2,j,17,2,K)
				r(2,j+2,17,1,M)
			panel(21,3,10,8,K)
			for x in [23,26]:r(x,5,2,4,L)
			disc(25,17,4,M)
			r(25,13,1,4,P)
		15: # Enamel oxygen tank badge.
			p.fill(Color("f1eee0"))
			border(0,M)
			text("O2",10,3,TEAL)
			r(0,12,32,2,TEAL)
			for j in 3:r(4,16+2*j,23-3*j,1,M)
