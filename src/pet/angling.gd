extends RefCounted
const Jaw=preload("res://src/visuals/jaw.gd")

const BOOT=["..kkkkkk..","..kvvbbk..","..kbbvbk..","..kkbbbk..","..ksggsk..",".ksggggk..","ksgggggkk.","ksssssssk.","kkkkkkkkk."]
const FISH=[".......c...","..b...ccc..","..bb.cccccb","..bccwwcwcb",".bcccccwckc","..bcccccccb","..bb.wwwbb.","..b...b...."]
const HEART=[".rr.rr.","rwrrrrr","rrrrrrr",".rrrrr.","..rrr..","...r..."]
const PALETTE={"k":"100e29","v":"969dff","b":"4942ce","s":"5d557e","g":"332d50","c":"23c6ed","w":"fffbd8","r":"ff4d76"}
var caught_boot:=false
var fished:=false
var bucket_x:=35.0
const HEAD=preload("res://art/look.png")

func head(p,f:int) -> void:
	var phase:=f*PI/8
	var look_down:=smoothstep(4,18,f)-smoothstep(41,48,f)
	var lift:=sin(PI*smoothstep(43,53,f))
	var reaction:=smoothstep(53,62,f)-smoothstep(72,82,f)
	var bow:=reaction if caught_boot else -0.45*reaction
	var center:=Vector2(84+round(0.75*sin(phase)),91+round(0.75*cos(phase-0.5)))
	center+=Vector2(round(2*lift-2*look_down-bow),round(2*look_down+3*bow-2*lift))
	var tilt:=7+roundi(-5*look_down+7*lift-5*bow)
	stroke(p.actor,Vector2(84,97),center,Color("302b44"),3)
	p.actor.draw_set_transform(center,0)
	p.actor.draw_texture_rect_region(HEAD,Rect2(-16,-16,32,32),Rect2(32*tilt,32*(3 if bow>0.5 else 1),32,32))
	Jaw.head(p.actor,tilt-7)
	p.holiday.hat(p.actor,Vector2(0,-4),roundi(lift*2))
	p.actor.draw_set_transform(Vector2.ZERO)


func begin(p,boot:bool) -> void:
	fished=true
	caught_boot=boot
	var span:PackedInt64Array=p.windows.span(p.seat)
	var left:float=p.bounds.position.x if span.is_empty() else maxf(span[0],p.bounds.position.x)
	var right:float=p.bounds.end.x if span.is_empty() else minf(span[1],p.bounds.end.x)
	var room:=maxf(p.foot.x-left,right-p.foot.x)
	if room<88:
		return
	if room<130 or minf(p.foot.x-left,right-p.foot.x)<130:
		p.facing=1 if p.foot.x-left>right-p.foot.x else -1
	bucket_x=84-minf(42,(room-26)/2.0)
	p.change("fish")

static func sprite(c:Node2D,at:Vector2,pattern:Array) -> void:
	for y in pattern.size():
		for x in pattern[y].length():
			var ch:String=pattern[y][x]
			if PALETTE.has(ch):
				c.draw_rect(Rect2(at+Vector2(x,y),Vector2.ONE),Color(PALETTE[ch]))

static func stroke(c:Node2D,a:Vector2,b:Vector2,tint:Color,width:float) -> void:
	c.draw_line(a,b,Color("100e29"),width+2)
	c.draw_line(a,b,tint,width)

# The handle pivots only while the base is resting on the platform.
func bucket_pose(f:int) -> Transform2D:
	var place:=smoothstep(0,6,f)-smoothstep(79,84,f)
	var base:=Vector2(65,112).lerp(Vector2(bucket_x,118),place)
	base.y-=sin(place*PI)*8
	return Transform2D(0,Vector2.ONE*(0.4+0.6*place),0,base.round())

func handle_height(f:int) -> float:
	var folded:=smoothstep(6,9,f)-smoothstep(76,79,f)
	return roundf(lerpf(-29,-8,folded))

func bucket(c:Node2D,f:int) -> void:
	if f==0 or f==84:
		return
	c.draw_set_transform_matrix(bucket_pose(f))
	for y in 18:
		var w:=8+floori(y/6.0)
		c.draw_rect(Rect2(-w-1,-y-1,w*2+2,1),Color("0e1229"))
		if y>0:
			c.draw_rect(Rect2(-w,-y-1,w*2,1),Color("395173"))
			c.draw_rect(Rect2(-w+2,-y-1,w+2,1),Color("708cac"))
			c.draw_rect(Rect2(-w+3,-y-1,2,1),Color("accee1"))
	# Side view, with a rolled metal lip in front of the line and catch.
	c.draw_rect(Rect2(-12,-21,24,4),Color("10152f"))
	c.draw_rect(Rect2(-11,-20,22,2),Color("708cac"))
	c.draw_rect(Rect2(-11,-20,17,1),Color("cee7ed"))
	c.draw_rect(Rect2(-8,-20,3,2),Color("e3f6ff"))
	var y:=handle_height(f)
	var wire:=PackedVector2Array([Vector2(-10,-14),Vector2(-6,y),Vector2(6,y),Vector2(10,-14)])
	c.draw_polyline(wire,Color("10152f"),2)
	if y<-14:
		c.draw_polyline(wire,Color("9ab5d3"),1)
	c.draw_rect(Rect2(-4,y-1,8,2),Color("ffbf35"))
	c.draw_rect(Rect2(-9,-4,18,1),Color("b7d9e9"))
	c.draw_set_transform(Vector2.ZERO)

func paint(c:Node2D,f:int) -> void:
	var cast:=smoothstep(11,17,f)
	var tug:=smoothstep(34,40,f)*(1-smoothstep(43,48,f))
	var lift:=smoothstep(44,55,f)
	var retrieve:=smoothstep(70,75,f)
	var stow:=smoothstep(71,75,f)
	var flex:=sin(PI*smoothstep(41,51,f))
	var recoil:=sin(PI*smoothstep(49,57,f))
	var bite:=tug*sin(2.1*f)
	var grip:=Vector2(69,111)+Vector2(3,-8)*(lift-stow)+Vector2(2,-6)*sin(PI*cast)
	grip+=Vector2(-1,2)*bite+Vector2(1,-3)*recoil
	grip=grip.round()
	var reach:=1-smoothstep(9,12,f)+smoothstep(73,76,f)
	var handle:=bucket_pose(f)*Vector2(0,handle_height(f))
	grip=grip.lerp(handle,reach).round()
	var elbow:=Vector2(77,109)+Vector2(1,-3)*(lift-stow)
	var bent:=Vector2(81,103).lerp(grip,0.48)+Vector2(2,7)
	elbow=elbow.lerp(bent,reach).round()
	if f<12 or f>=75:
		bucket(c,f)
	stroke(c,Vector2(81,103),elbow,Color("504e77"),3)
	stroke(c,elbow,grip,Color("5b62f1"),4)
	var angle:=lerpf(-1.48,-0.78,cast)-0.35*lift-0.19*recoil+0.04*bite
	var axis:=Vector2(-cos(angle),sin(angle))
	var length:=minf(44,(69-bucket_x)*1.36)*(1-stow)*smoothstep(10,14,f)
	var bend:=Vector2(0,3+4*bite+9*flex-4*recoil)*(1-stow)
	var tip:=(grip+axis*length+bend).round()
	var mid:=(grip+axis*length*0.60+bend*0.18).round()
	var end:=(grip+axis*length*0.86+bend*0.55).round()
	if length>1:
		stroke(c,grip-axis*5,mid,Color("ffae32"),2)
		stroke(c,mid,end,Color("ffdf83"),1)
		stroke(c,end,tip,Color("fff3b2"),1)
		c.draw_circle(grip+axis*4+Vector2(1,3),3,Color("151537"))
		c.draw_circle(grip+axis*4+Vector2(1,3),1.5,Color("8ad6ff"))
	c.draw_rect(Rect2(grip-Vector2(3,2),Vector2(6,5)),Color("191534"))
	c.draw_rect(Rect2(grip-Vector2(2,1),Vector2(4,2)),Color("8284ff"))
	if reach==1:
		for dx in [-2,0]:
			c.draw_rect(Rect2(grip+Vector2(dx,1),Vector2(1,1)),Color("555dbc"))
	if f<12 or f>=75:
		return
	var flight:=smoothstep(12,19,f)
	var pull:=smoothstep(46,56,f)
	var swing:=sin((f-52)*0.56)*exp(-maxf(0,f-52)*0.09)*pull
	var water:=Vector2(bucket_x+2*sin(f*0.34),97+sin(f*0.55)+bite*2)
	var bob:=Vector2(64,91).lerp(water,flight)
	bob.y-=31*sin(flight*PI)
	bob=bob.lerp(tip+Vector2(7*swing,13-2*absf(swing)),pull)
	bob=bob.lerp(grip+Vector2(-3,0),retrieve).round()
	var slack:=minf(tip.distance_to(bob)*0.14,sin(PI*flight)*6+2*(1-pull))
	var knot:=((tip+bob)*0.5+Vector2(-slack,slack)).round()
	c.draw_line(tip,knot,Color("b8d9ff"),1)
	c.draw_line(knot,bob,Color("e0f5ff"),1)
	for onset in [18,47]:
		var t:int=f-onset
		if t>=0 and t<7:
			for k in 5:
				var pos:=Vector2(bucket_x,98)+Vector2((k-2)*t,t*(t-7)*(0.55+0.13*(k%3)))
				c.draw_rect(Rect2(pos.round(),Vector2(1,2)),Color("8de9ff"))
	if f<47:
		c.draw_rect(Rect2(bob-Vector2(2,3),Vector2(5,6)),Color("151337"))
		c.draw_rect(Rect2(bob-Vector2(1,2),Vector2(3,4)),Color.WHITE)
		c.draw_rect(Rect2(bob-Vector2(1,0),Vector2(3,2)),Color("ff414a"))
	else:
		var wobble:=swing*0.42 if caught_boot else sin(f*1.3)*0.32
		c.draw_set_transform(bob,wobble)
		sprite(c,Vector2(-5,0),BOOT if caught_boot else FISH)
		c.draw_set_transform(Vector2.ZERO)
	bucket(c,f)
	if f>=38 and f<45:
		c.draw_rect(Rect2(105,76,2,7),Color.GOLD)
		c.draw_rect(Rect2(105,85,2,2),Color.WHITE)
	if f>=55 and f<76:
		if caught_boot:
			c.draw_rect(Rect2(76,97+f%8,2,3),Color("56d9ff"))
			for k in mini(3,1+(f-55)/4):
				c.draw_rect(Rect2(99+k*4,76,2,2),Color.WHITE)
		else:
			sprite(c,Vector2(100,75+round(sin(f*0.4))),HEART)

