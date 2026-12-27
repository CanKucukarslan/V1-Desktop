extends RefCounted

const Jaw=preload("res://src/visuals/jaw.gd")
const DARK=Color("0b092c")
const METAL=Color("302b44")
const ORIGIN=Vector2(56,57)
const Caps=preload("res://src/visuals/shoulders.gd")

# The joints below refer to frame zero of idle_body. Keep the original
# highlights, outlines and wing roots when a hand leaves its resting pose.
enum Part { BODY, UPPER, FOREARM, HAND, THIGH, SHIN, BOOT }
static var atlas:ImageTexture
static var regions:Array[Rect2i]=[]
const CELLS=1+2*Part.BOOT

static func part_at(x:int,y:int) -> int:
	var d:=absi(x-28)
	if y<26:
		return Part.BODY
	if y<=42 and d>=(6 if y==42 else 5) and d<=(9 if y<32 else (10 if y<38 else 11)):
		return Part.UPPER if y<32 else (Part.FOREARM if y<37 else Part.HAND)
	if y>=36 and (y>=43 or (d>=2 and d<=(4 if y<42 else 6))):
		return Part.THIGH if y<45 else (Part.SHIN if y<54 else Part.BOOT)
	return Part.BODY

static func prepare(tex:Texture2D) -> void:
	var source:=tex.get_image()
	var sheet:=Image.create(64*CELLS,64,false,Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var part:=part_at(x,y)
			var cell:=0 if part==0 else 2*part-int(x<28)
			sheet.set_pixel(x+64*cell,y,source.get_pixel(x,y))
	for i in CELLS:
		var cell:=sheet.get_region(Rect2i(64*i,0,64,64))
		regions.append(cell.get_used_rect())
	atlas=ImageTexture.create_from_image(sheet)

static func piece(c:Node2D,part:int,side:int,base:Vector2,pos:Vector2,angle:float=0,length_scale:float=1) -> void:
	var cell:=0 if part==0 else 2*part-int(side<0)
	c.draw_set_transform(ORIGIN+pos.round(),angle,Vector2(1,clampf(length_scale,0.62,1.22)))
	var rect:=Rect2(regions[cell])
	c.draw_texture_rect_region(atlas,Rect2(rect.position-base,rect.size),Rect2(rect.position+Vector2(64*cell,0),rect.size))

static func segment(c:Node2D,part:int,s:int,base:Vector2,end:Vector2,a:Vector2,b:Vector2) -> void:
	var bone:=end-base
	piece(c,part,s,base,a,bone.angle_to(b-a),a.distance_to(b)/bone.length())

static func joint(c:Node2D,a:Vector2,b:Vector2) -> void:
	c.draw_line(a,b,DARK,4)
	c.draw_line(a,b,METAL,2)

static func box(c:Node2D,pt:Vector2,size:Vector2,col:Color) -> void:
	var r:=Rect2((pt-size/2).round(),size)
	c.draw_rect(r.grow(1),DARK)
	c.draw_rect(r,col)

static func arm(c:Node2D,chest:Vector2,hand:Vector2,s:int,bend:float) -> void:
	var shoulder:=chest+Vector2(6*s,1)
	var elbow:=(shoulder.lerp(hand,0.47)+(hand-shoulder).normalized().orthogonal()*s*bend).round()
	c.draw_set_transform(ORIGIN,0)
	joint(c,shoulder,elbow)
	joint(c,elbow,hand)
	var upper:=Vector2(28+s*6,24)
	var pivot:=Vector2(28+s*7,31)
	var palm:=Vector2(28+s*8,39)
	segment(c,Part.UPPER,s,upper,pivot,shoulder,elbow)
	segment(c,Part.FOREARM,s,pivot,palm,elbow,hand)
	piece(c,Part.HAND,s,palm,hand)

static func leg(c:Node2D,hips:Vector2,knee:Vector2,boot:Vector2,s:int) -> void:
	var hip:=hips+Vector2(3*s,1)
	var ankle:=boot-Vector2(0,1)
	c.draw_set_transform(ORIGIN,0)
	joint(c,hip,knee)
	joint(c,knee,ankle)
	var thigh:=Vector2(28+s*3,36)
	var pivot:=Vector2(28+s*5,45)
	segment(c,Part.THIGH,s,thigh,pivot,hip,knee)
	segment(c,Part.SHIN,s,pivot,Vector2(28+s*6,54),knee,ankle)
	piece(c,Part.BOOT,s,Vector2(28+s*6,54),ankle)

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
	var weight:=smoothstep(0,4,f)*(1-smoothstep(p.limit-5,p.limit-1,f))
	var reach:=smoothstep(3,6,f)-smoothstep(10,16,f)
	var recoil:=sin(PI*smoothstep(0,4,f))
	var swing:=sin((f-5)*0.39)*(smoothstep(0,5,f)-smoothstep(15,23,f))
	var second:=smoothstep(13,19,f)
	var slip:bool=p.tricks.slip
	if slip:
		second*=0.58
	# Match the adjacent sprite exactly on the handoff frame.
	if (dance and f in [0,p.limit-1]) or (not dance and not hang and f in [0,23]) or (hang and f==23 and not slip):
		var clip:="climb" if hang else "idle"
		var i:=4 if hang else 0
		c.draw_texture_rect_region(p.sheets[clip],Rect2(ORIGIN,Vector2(64,64)),Rect2(i*64,0,64,64))
		Caps.paint(c,p.sheets[clip],i,57)
		Jaw.frame(c,clip,i,57)
		p.holiday.dress(c,clip,i,57)
		return
	var body:Texture2D=p.BODIES["idle"]
	if atlas==null:
		prepare(body)
	var chest:=Vector2(28,23)
	var tilt:=0
	if dance:
		chest+=Vector2(4*wave,2*bounce).round()*weight
		tilt=roundi((-1-3*bounce)*weight)
	elif hang:
		chest+=Vector2(3*swing,4*(1-second))
		tilt=roundi((4+2*swing)*(1-second))
	else:
		chest+=Vector2(2*recoil-6*reach,3*recoil+2*reach)
		tilt=roundi(lerpf(0,-6,smoothstep(1,10,f))*(1-smoothstep(16,23,f)))
	chest=chest.round()
	var hips:=chest+Vector2(0,12)
	piece(c,Part.BODY,0,Vector2(28,23),chest)
	c.draw_set_transform(chest-Vector2(28,23),0)
	Caps.paint(c,body,0,57)
	for s in [-1,1]:
		var boot:=Vector2(28+6*s,55)
		var knee:=Vector2(28+5*s,45)
		var hand:=Vector2(28+8*s,39)
		var bend:=0.0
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
			boot+=Vector2(7*swing,-2-3*s*sin(f*0.6))
			knee+=Vector2(5*swing-4,-1-2*s*sin(f*0.6))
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
			bend=2*reach*(1-reach)
		boot=boot.round()
		knee=knee.round()
		leg(c,hips,knee,boot,s)
		arm(c,chest,hand.round(),s,bend)
	c.draw_set_transform(ORIGIN,0)
	var head:=chest+Vector2(-1,-11)
	joint(c,chest+Vector2(0,-5),head)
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
