extends RefCounted

const WHITE=Color("fffdee")
const AMBER=Color("ffb431")
const HOT=Color("ff5926")

# Local +X is the barrel axis. Use shot age so hit-stop also freezes the flash.
static func draw(c:Node2D,kind:String,age:float,hue:Color,serial:int) -> void:
	if age<0 or age>0.32:
		return
	var f:=maxf(0,1-age/0.11)
	match kind:
		"revolver":
			if f>0:
				c.draw_line(Vector2.ZERO,Vector2(15*f,0),hue,4*f)
				c.draw_line(Vector2(2,-7*f),Vector2(2,7*f),AMBER,2*f)
				c.draw_line(Vector2.ZERO,Vector2(12*f,0),WHITE,2*f)
				c.draw_circle(Vector2(2,0),3*f,WHITE)
			if age<0.18:
				var r:=2+age*42
				c.draw_arc(Vector2(3,0),r,-1.3,1.3,10,Color(hue,1-age/0.18),1)
		"shotgun":
			var shock:=clampf(age/0.18,0,1)
			if shock<1:
				var center:=Vector2(3+shock*8,0)
				c.draw_arc(center,7+shock*20,-1.12,1.12,14,Color(AMBER,1-shock),2)
				for k in 7:
					var axis:=Vector2.RIGHT.rotated((k-3)*0.27)
					var ember:=center+axis*(6+shock*(15+k%3*4))
					c.draw_line(ember,ember+axis*(1-shock)*8,Color(WHITE,1-shock),1)
			if f>0:
				for side in [-1,1]:
					var root:=Vector2(0,side*2)
					for j in 4:
						var end:=root+Vector2(22-j*4,side*(1+j*3))*f
						c.draw_line(root,end,HOT,5*f)
						c.draw_line(root,end*0.78,AMBER,4*f)
					c.draw_line(root,root+Vector2(13,side*2)*f,WHITE,4*f)
			for k in 5:
				var puff:=Vector2(3+age*(24+k*5),(k-2)*(1+age*12))
				c.draw_circle(puff.round(),2+age*9,Color("ffdbb0",0.35*(1-age/0.32)))
		"minigun":
			var pulse:=maxf(0,1-age/0.064)
			if pulse>0:
				var port:=Vector2(0,2*(serial%3-1))
				c.draw_line(port,port+Vector2(12*pulse,0),HOT,3*pulse)
				c.draw_line(port,port+Vector2(8*pulse,0),WHITE,pulse)
				c.draw_line(port,port+Vector2(5,5 if serial%2 else -5)*pulse,AMBER,1)
		"rocket":
			var u:=age/0.32
			for k in 8:
				var angle:=TAU*k/8
				var cloud:=Vector2(3+u*6,0)+Vector2(cos(angle)*0.45,sin(angle))*(4+u*9)
				c.draw_circle(cloud.round(),2+u*3,Color("ffcd91",0.76*(1-u)))
			if f>0:
				c.draw_circle(Vector2.ZERO,7*f,HOT)
				c.draw_line(Vector2.ZERO,Vector2(14*f,0),WHITE,5*f)
		"rail":
			var u:=age/0.32
			for side in [-1,1]:
				var prev:=Vector2.ZERO
				for j in 5:
					var point:=Vector2(j*3,side*(2+((j*7+serial)%5))*(1-u))
					c.draw_line(prev,point,Color(hue,1-u),1)
					prev=point
			c.draw_circle(Vector2.ZERO,5*(1-u),WHITE)
			c.draw_arc(Vector2.ZERO,4+u*10,0,TAU,20,Color(hue,1-u),1)

# Coordinates here are in the unflipped weapon sprite, muzzle on the left.
static func mechanism(c:Node2D,kind:String,origin:Vector2,age:float) -> void:
	if age<0 or age>0.36:
		return
	match kind:
		"revolver":
			var roll:=smoothstep(0.02,0.19,age)
			var drum:=origin+Vector2(22,6)
			for k in 3:
				var angle:=TAU*(k+roll)/3
				if cos(angle)>0:
					var slot:=drum+Vector2(0,roundf(3*sin(angle)))
					c.draw_line(slot,slot+Vector2(5,0),Color("abffff",cos(angle)*(1-roll)),2)
		"shotgun":
			for k in 2:
				var t:=(age-0.022*k)/0.33
				if t<0 or t>=1:
					continue
				var hull:=origin+Vector2(31+t*(18+13*k),3-(80+22*k)*t+100*t*t)
				var axis:=Vector2.RIGHT.rotated(t*(8+3*k))
				var fade:=1-smoothstep(0.65,1,t)
				c.draw_line(hull-3*axis,hull+3*axis,Color("220e20",fade),4)
				c.draw_line(hull-2*axis,hull+2*axis,Color("ff4139",fade),2)
				c.draw_line(hull+axis,hull+3*axis,Color(AMBER,fade),3)
		"minigun":
			for k in 3:
				var vent:=origin+Vector2(21,2+2*k)
				var glow:=1-smoothstep(0.0,0.22,age)
				c.draw_line(vent,vent+Vector2(5,0),Color(HOT,glow),2)
				var spark:=vent+Vector2(10+age*60,-3-age*(40+k*35))
				c.draw_line(spark,spark+Vector2(2,-2-k),Color(AMBER,glow),1)
		"rocket":
			var port:=origin+Vector2(52,9)
			var thrust:=1-smoothstep(0.0,0.17,age)
			for side in [-1,1]:
				var exhaust:=port+Vector2(0,side*4)
				var end:=exhaust+Vector2(16,side*7)*thrust
				c.draw_line(exhaust,end,Color(HOT,thrust),4)
				c.draw_line(exhaust,exhaust.lerp(end,0.65),Color(WHITE,thrust),2)
				for k in 3:
					var puff:=exhaust+Vector2(5+age*(43+k*20),side*age*(12+22*k))
					c.draw_circle(puff.round(),2+age*9,Color("cdc2b5",0.48*(1-age/0.36)))
