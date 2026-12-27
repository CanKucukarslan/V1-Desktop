extends RefCounted

const Jaw=preload("res://src/visuals/jaw.gd")
const DARK=Color("0b092c")
const BLUE=Color("413cc4")
const LIGHT=Color("8186ff")
const METAL=Color("302b44")
const GOLD=Color("ffca11")
const ORIGIN=Vector2(56,57)

static func bar(c:Node2D,a:Vector2,b:Vector2,color:Color,w:int) -> void:
	c.draw_line(a.round(),b.round(),DARK,w+2)
	c.draw_line(a.round(),b.round(),color,w)

static func box(c:Node2D,pt:Vector2,size:Vector2,col:Color) -> void:
	var r:=Rect2((pt-size/2).round(),size)
	c.draw_rect(r.grow(1),DARK)
	c.draw_rect(r,col)

static func limb(c:Node2D,a:Vector2,b:Vector2) -> void:
	bar(c,a,b,METAL,3)
	var h:=a.lerp(b,0.16).round()
	var t:=a.lerp(b,0.74).round()
	c.draw_line(h,t,BLUE,4)
	c.draw_line(h+Vector2.LEFT,t+Vector2.LEFT,LIGHT,1)

static func wings(c:Node2D,o:Vector2,flare:float) -> void:
	for s in [-1,1]:
		for k in 4:
			var base:=o+Vector2(5*s,1+k*2)
			var tip:=o+Vector2(s*([24,26,25,19][k]),[-10,-1,9,17][k]+round((k-1.5)*flare))
			var hinge:=base.lerp(tip,0.28).round()
			bar(c,base,tip,METAL,3)
			# Align each light blade to the sprite grid.
			var steps:=int(maxf(absf(tip.x-hinge.x),absf(tip.y-hinge.y)))
			for outline in [true,false]:
				for j in steps+1:
					var q:=hinge.lerp(tip,float(j)/steps).round()
					if outline:
						c.draw_rect(Rect2(q-Vector2(2,2),Vector2(5,5)),DARK)
					else:
						c.draw_rect(Rect2(q-Vector2.ONE,Vector2(3,3)),GOLD)
						c.draw_rect(Rect2(q-Vector2.ONE,Vector2(2,1)),Color("ffe23e"))
			c.draw_line(hinge-Vector2(2*s,1),hinge-Vector2(2*s,-1),LIGHT,2)

static func arm(c:Node2D,a:Vector2,b:Vector2,s:int,bend:float) -> void:
	var mid:=a.lerp(b,0.5)
	var elbow:=(mid+(b-a).normalized().orthogonal()*s*bend).round()
	bar(c,a,elbow,METAL,3)
	limb(c,elbow,b)
	box(c,a,Vector2(5,5),Color("30363d"))
	c.draw_rect(Rect2(a-Vector2(2,2),Vector2(3,1)),Color("59616b"))
	box(c,b,Vector2(4,4),METAL)
	c.draw_rect(Rect2(b-Vector2(2,2),Vector2(4,2)),BLUE)
	c.draw_rect(Rect2(b-Vector2(2,2),Vector2(2,1)),LIGHT)

static func note(c:Node2D,pos:Vector2,color:Color) -> void:
	box(c,pos,Vector2(4,3),color)
	c.draw_rect(Rect2(pos+Vector2(1,-7),Vector2(2,8)),color)
	c.draw_rect(Rect2(pos+Vector2(2,-7),Vector2(4,2)),color)

static func paint(p) -> void:
	var c:Node2D=p.actor
	var f:int=p.frame
	var hang:bool=p.mode=="hang"
	var dance:bool=p.mode=="dance"
	var phase:=f*PI/8.0
	var wave:=sin(phase)
	var bounce:=sin(phase*2)
	var weight:=smoothstep(0,4,f)*(1-smoothstep(59,63,f))
	var reach:=smoothstep(3,6,f)-smoothstep(10,16,f)
	var recoil:=sin(PI*smoothstep(0,4,f))
	var swing:=sin((f-5)*0.39)*(smoothstep(0,5,f)-smoothstep(15,23,f))
	var second:=smoothstep(13,19,f)
	var slip:bool=p.tricks.slip
	if slip:
		second*=0.58
	var chest:=Vector2(28,23)
	var hips:=Vector2(28,35)
	var tilt:=0
	var flare:=0.0
	if dance:
		chest+=Vector2(4*wave,2*bounce).round()*weight
		hips+=Vector2(2*sin(phase-0.7),1.5+1.5*bounce)*weight
		tilt=roundi((-1-3*bounce)*weight)
		flare=2*wave*weight
	elif hang:
		chest+=Vector2(3*swing,4*(1-second))
		hips+=Vector2(6*swing,2*(1-second))
		tilt=roundi((4+2*swing)*(1-second))
		flare=-3+2*second
	else:
		chest+=Vector2(2*recoil-6*reach,3*recoil+2*reach)
		hips+=Vector2(-3*reach,3*recoil+2*reach)
		tilt=roundi(lerpf(0,-6,smoothstep(1,10,f))*(1-smoothstep(16,23,f)))
		flare=reach*3
	chest=chest.round()
	hips=hips.round()
	c.draw_set_transform(ORIGIN,0)
	wings(c,chest,flare)
	for s in [-1,1]:
		var boot:=Vector2(28+6*s,55)
		var knee:=Vector2(28+5*s,45)
		var hand:=Vector2(28+8*s,39)
		var bend:=1.0
		if dance:
			var lift:=maxf(0,-s*wave)*weight
			boot+=Vector2(-5*lift,-7*lift)
			knee+=Vector2(-7*lift+wave*weight,-5*lift+bounce*weight)
			var up:float=0.5+0.5*s*wave
			var pose:=Vector2(28+s*(13+5*cos(phase)),31-21*up)
			pose=pose.lerp(Vector2(28+s*(9+7*up)+5*wave,25-15*up+4*bounce),smoothstep(28,34,f))
			hand=hand.lerp(pose,weight)
			bend=4*weight
		elif hang:
			boot+=Vector2(8*swing,-4-4*s*sin(f*0.6))
			knee+=Vector2(5*swing-4,-3-3*s*sin(f*0.6))
			if s==1:
				hand=hand.lerp(Vector2(44-5*second,10),smoothstep(1,5,f))
			else:
				hand=Vector2(12+5*swing,35+3*swing).lerp(Vector2(13,10),second)
			bend=2.0
		else:
			boot.x+=3*reach*s
			knee+=Vector2(-6*reach-3*recoil,2*recoil)
			if s==-1:
				hand=hand.lerp(p.tricks.aim_hand,reach)
			else:
				hand+=Vector2(11*reach,-12*reach)
			bend=2*(1-reach)
		boot=boot.round()
		knee=knee.round()
		limb(c,hips+Vector2(2*s,0),knee)
		limb(c,knee,boot)
		c.draw_rect(Rect2(boot+Vector2(-7,1),Vector2(10,5)),DARK)
		c.draw_rect(Rect2(boot+Vector2(-6,2),Vector2(8,3)),BLUE)
		c.draw_line(boot+Vector2(-4,2),boot,LIGHT,2)
		arm(c,chest+Vector2(5*s,0),hand.round(),s,bend)
	bar(c,chest,hips,METAL,4)
	c.draw_line(hips+Vector2(-3,-2),hips,BLUE,3)
	c.draw_line(hips,hips+Vector2(3,-2),LIGHT,2)
	box(c,chest+Vector2(0,2),Vector2(8,6),BLUE)
	for s in [-1,1]:
		c.draw_line(chest+Vector2(0,1),chest+Vector2(3*s,-1),LIGHT,2)
		c.draw_line(chest+Vector2(s,4),chest+Vector2(3*s,3),GOLD,1)
	var head:=chest+Vector2(-1,-11)
	if hang:
		# Show the fingers over the lip even when the helmet tilts up.
		if f>=5:
			box(c,Vector2(round(44-5*second),10),Vector2(5,4),METAL)
			c.draw_rect(Rect2(round(44-5*second)-2,8,4,1),LIGHT)
	bar(c,chest+Vector2(0,-1),head,METAL,3)
	if dance:
		note(c,Vector2(5,1+round(2*wave)),Color("67e6ff"))
		note(c,Vector2(50,1-round(2*wave)),Color("ffe067"))
	elif not hang and f>=9 and f<21:
		var a:=Vector2(47,0-round(2*sin(f*0.6)))
		if p.tricks.caught:
			var heart:=["0110110","1111111","1111111","0111110","0011100","0001000"]
			for y in heart.size():
				for x in 7:
					if heart[y][x]=="1":
						c.draw_rect(Rect2(a+Vector2(x-3,y-3)*2,Vector2(2,2)),Color.WHITE if x==1 and y==1 else Color("ff4974"))
		else:
			for i in 4:
				var v:=Vector2.RIGHT.rotated(i*PI/2)
				var w:=v.orthogonal()
				c.draw_line(a+v*5+w,a+v*2+w*2,Color("ff574e"),2)
				c.draw_line(a+v*2+w*2,a+v+w*5,Color("ff574e"),2)
	c.draw_set_transform(ORIGIN+head,0)
	c.draw_texture_rect_region(p.HEAD,Rect2(-16,-16,32,32),Rect2((7+tilt)*32,32,32,32))
	Jaw.head(c,tilt)
	p.holiday.hat(c,Vector2(0,-4),roundi(wave))
	c.draw_set_transform(Vector2.ZERO)
