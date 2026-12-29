extends RefCounted

## Cold overnight fire. The rack stands on its own feet inside the stones.
static func build(b):
	var origin:Transform3D=b.frame
	var shale=["726960","878073","605e59","756f69","94877a"]
	for i in 12:
		b.frame=origin.rotated_local(Vector3.UP,TAU*i/12.+.025*sin(i*1.8))
		var h=.193+.034*cos(2.3*i)
		b.box(0,.003+.003*(i%2),.546,.29,.025,.253,"4d4034",b.STONE)
		b.box(0,h*.5-.032,.546+.019*sin(i*2.4),.263+.018*cos(i),h,.213,shale[i%5],b.STONE,.023)
	b.frame=origin
	b.box(0,.003,0,.867,.038,.592,"574437",b.STONE)
	b.box(0,.006,0,.594,.039,.868,"503f33",b.STONE)
	b.box(0,.028,0,.632,.019,.607,"35302c",b.STONE)
	for i in 3:
		var length=.523+.064*i
		b.frame=origin.rotated_local(Vector3.UP,.52-.085*i)
		var x=(i-1)*.155
		b.box(x,.102,0,.129,.134,length,"2d2826",b.WOOD,.012)
		b.box(x,.096,length*.5+.004,.097,.096,.016,"815139",b.END)
		b.box(x,.172,.086*i-.108,.086,.012,.245,"796e63",b.STONE)
	# Cut-down stove shelf. The forward half of the fire remains exposed.
	b.frame=origin
	for s in [-1,1]:
		for z in [-.253,.113]:
			b.box(.273*s,.139,z,.034,.278,.034,b.IRON,b.METAL)
		b.box(.273*s,.281,-.07,.043,.036,.441,"624334",b.METAL)
	for i in 7:
		b.box(0,.309,-.268+i*.066,.634,.024,.024,"494541",b.METAL)
	# Turn the spout across the line of sight. Rolled enamel lip, dark foot,
	# bakelite knob and a rectangular loop riveted into the side.
	b.frame=origin.translated_local(Vector3(.048,.321,-.05)).rotated_local(Vector3.UP,.68)
	var blue="246285"
	b.box(0,.013,0,.217,.026,.217,b.INK,b.METAL,.006)
	b.box(0,.139,0,.222,.234,.222,blue,b.CHINA,.024)
	b.box(0,.258,0,.23,.024,.23,"ece2c5",b.CHINA,.007)
	b.box(0,.279,0,.204,.023,.204,"397d9a",b.CHINA,.007)
	b.box(0,.305,0,.066,.034,.066,b.INK,b.METAL,.007)
	b.box(.136,.176,0,.069,.099,.102,blue,b.CHINA)
	b.box(.183,.223,0,.064,.073,.081,"347b9a",b.CHINA)
	b.box(.189,.261,0,.045,.007,.058,b.INK,b.METAL)
	for y in [.064,.219]:
		b.box(-.152,y,0,.103,.03,.042,blue,b.METAL)
	b.box(-.192,.142,0,.037,.143,.047,b.INK,b.METAL,.007)
	b.frame=origin
