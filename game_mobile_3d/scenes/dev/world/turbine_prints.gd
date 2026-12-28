extends "../architecture/creek/details.gd"
## Shared 32 × 24 px plate artwork. All scales are fictional, decorative
## instrument faces. Inherit the atlas' 5-column hand lettering and studs.
func draw_panel(t):
	match t:
		0,1:
			# Cast enamel plates, flanked by the two ends of the valley.
			p.fill(Color("1e383d"))
			border(0,"bdad82")
			border(1,"795c43")
			for x in range(3,29):
				var ridge=absi(x-16)
				var lift=maxi(0,ridge-7)+int(x in [4,5,8,9,18,25])
				r(x,20-lift,1,lift+1,"40645e")
				r(x,20-lift,1,1,"77a598")
				r(x,3,1,1,"ae8c51")
			text("TG-01" if t==0 else "TG-02",1,7,P)
			r(11,16,10,1,"c69449")
			fasteners()
		2:
			# Single gauge with glass reflection, four quadrant marks
			# and cardinal ticks. The asymmetric needle is lifted off zero.
			p.fill(Color("49555a"))
			border(0,"2a353a")
			fasteners()
			disc(16,11,11,K)
			disc(16,11,10,S)
			disc(16,11,9,"efdfb5")
			for i in 13:
				var a=(i*15.-180.)*PI/180.
				r(16+roundi(cos(a)*8.),11+roundi(sin(a)*8.),1,1,RED if i>=10 else K)
			for x in [8,22]:r(x,11,3,1,K)
			r(16,3,1,3,K)
			for i in 6:r(16-i,11-i,2,1,"ad452f")
			disc(16,11,1,K)
			r(13,15,7,2,"938973")
			r(14,18,5,1,"a4967c")
			r(18,5,2,1,P)
		3:
			# Abraded expanded metal with a broad raised centre rib.
			border(0,SHADE)
			grille(2,2,13,20)
			grille(17,2,13,20)
			r(15,2,1,19,LIGHT)
			for x in [3,18]:
				r(x,1,11,1,LIGHT)
				r(x,22,11,1,SHADE)
			fasteners()
		4:
			p.fill(Color("db9537"))
			for j in 24:
				for i in 32:
					if (i+j)%16<8:r(i,j,1,1,"333538")
			r(0,0,32,2,"584a38")
			r(0,22,32,2,"4b4030")
			fasteners()
		5:
			# Two bakelite meters above the indicator lenses.
			border(0,SHADE)
			r(1,1,30,1,LIGHT)
			for i in 2:
				var x=i*14+3
				panel(x,3,12,9,"efdfbd")
				for j in 5:r(x+2+2*j,4,1,1,K)
				for j in 4:r(x+5+(j if i==1 else -j),10-j,1,1,"88442d")
				r(x+2,13,8,1,"29302e")
				for j in 2:
					panel(x+1+6*j,16,4,4,[RED,GOLD,"a3bb7a","57646a"][i*2+j])
					r(x+2+6*j,17,1,1,P)
		6:
			# Embossed steel louvers. Broad strips read from the gallery.
			border(0,SHADE)
			r(1,1,30,1,LIGHT)
			for j in 6:
				var y=3+3*j
				r(3,y,26,1,LIGHT)
				r(3,y+1,26,1,SHADE)
				r(3,y+2,26,1,K)
			fasteners()
		7:
			p.fill(Color("dba13c"))
			border(0,"443a2d")
			text("70 T",4,6,K)
			r(4,15,24,1,"76512c")
			r(4,16,24,1,"f7c962")
			for x in range(6,28,5):r(x,18,3,1,"7c5d3b")
			fasteners()
