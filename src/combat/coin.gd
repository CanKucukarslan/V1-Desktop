extends RefCounted
const Caps=preload("res://src/visuals/shoulders.gd")
const Jaw=preload("res://src/visuals/jaw.gd")

const POSES = preload("res://art/poses.png")
const GUN = preload("res://art/gun.png")
const DATA = [[52,71,-95,36,67],[52,71,-92,33,64],[51,70,-88,29,62],[51,71,-85,26,60],[51,71,-82,25,63],[50,69,-78,25,54],[50,68,-75,25,46],[47,67,-58,24,48],[45,66,-42,24,50],[42,66,-25,25,54],[40,63,-8,26,58],[37,60,8,27,61],[35,57,25,28,64],[34,55,40,29,65],[33,53,56,30,65],[33,53,56,30,66],[32,49,67,31,65],[32,50,64,32,66],[32,52,61,32,67],[32,54,53,33,67],[32,55,45,33,67],[36,59,19,34,67],[39,63,-6,34,67],[43,67,-32,35,67],[46,68,-53,35,67],[49,70,-74,36,67],[52,71,-95,36,67],[52,71,-95,36,67],[52,71,-95,36,67],[52,72,-95,36,68],[52,72,-95,36,68],[52,72,-95,36,68],[52,72,-95,36,68],[52,73,-95,36,69],[52,73,-95,36,69],[52,73,-95,36,69]]
var pose:=0
var double_coin:=false
var miss: bool
var height: int
var peak: int
var hit: int
var ground: int
var reach: int
var direction: Vector2
var shots: Array[int]
var length: int

func _init(fail: bool) -> void:
	miss = fail
	double_coin=not fail and randf()<0.14
	height = randi_range(38,67)
	peak = roundi(sqrt(height/0.13))
	hit = peak+6
	ground = hit+ceili(sqrt(float(height+37)/height)*peak)
	reach = randi_range(17,30)
	direction = Vector2.RIGHT.rotated(randf_range(-0.15,1.05))
	shots.assign([hit-5,hit,hit+6] if miss else [hit])
	length = ground+39 if miss else hit+19

func coin(f:int) -> Vector2:
	var t := float(f-hit)/peak
	var land := f-ground
	if land >= 0:
		var bounce := 0.51*land*(8-land) if land<8 else maxf(0,0.4*(land-8)*(13-land))
		return Vector2(81.0-reach*float(ground-6)/peak-land*0.45,116-bounce)
	# Leave the open hand at y=71, then follow the original descent.
	var rise:=height-9 if t<0 else height
	return Vector2(81.0-reach*(1+t),80-height+rise*t*t)

func second_coin(f:int) -> Vector2:
	var t:=clampf(float(f-9)/(hit-9),0,1)
	var apex:=coin(hit)+Vector2(16,-9)
	return Vector2(lerpf(81,apex.x,t),apex.y+(79-apex.y)*(1-t)*(1-t))

func glint(c:Node2D,at:Vector2,phase:int) -> void:
	var w:int=[3,2,1,2][phase%4]
	var point:=at.round()
	c.draw_rect(Rect2(point-Vector2(w+1,3),Vector2(2*w+2,6)),Color("271329"))
	c.draw_rect(Rect2(point-Vector2(w,4),Vector2(2*w,8)),Color("271329"))
	c.draw_rect(Rect2(point-Vector2(w,3),Vector2(2*w,6)),Color("ef9109"))
	c.draw_rect(Rect2(point-Vector2(w,2),Vector2(2*w,4)),Color.GOLD)
	c.draw_rect(Rect2(point-Vector2(w,2),Vector2(1,3)),Color.WHITE)
	if w==3:
		c.draw_rect(Rect2(point,Vector2(1,2)),Color("f18a00"))

func paint(c:Node2D, f:int) -> void:
	var land := f-ground
	var dt:int = f-shots.back()
	var i := mini(f,14)
	var recoil := shots.has(f-1)
	if recoil:
		i=16
	elif dt>=2:
		i=mini(26,16+dt)
	if miss and land>=0:
		i=26+clampi(mini(land-2,36-land),0,9)
	pose=i
	var m:Array=DATA[i]
	var p := coin(f) if f>=6 else Vector2(56+m[3],25+m[4])
	c.draw_texture_rect_region(POSES,Rect2(56,25,96,96),Rect2((i%9)*96,floori(i/9.0)*96,96,96))
	Caps.paint(c,POSES,i,25)
	Jaw.pose(c,i)
	if i>=6 and i<=24:
		var hand := Vector2(56+m[0],25+m[1])
		var target := p
		if miss and dt<=0:
			var offsets := [Vector2(-22,6),Vector2(19,-3),Vector2(-24,8)]
			target+=Vector2(offsets[shots.bsearch(f)])
		var rot := deg_to_rad(m[2])
		if f>=10 and dt<=0 and not recoil:
			rot=lerpf(rot,(hand-target).angle()-asin(5/maxf(6,hand.distance_to(target))),clampf((i-9)/5.0,0,1))
		c.draw_set_transform(hand,rot)
		c.draw_texture(GUN,Vector2(-19,-10))
		c.draw_set_transform(Vector2.ZERO)
		if shots.has(f):
			var tip := hand+Vector2(-19,-5).rotated(rot)
			var end := tip+Vector2.LEFT.rotated(rot)*190 if miss else p
			c.draw_line(tip,end,Color.CYAN,2)
			c.draw_line(tip,end,Color.WHITE,1)
			spark(c,tip,5)
	if f>=2 and (miss or f<hit) and land<31:
		if land>=8:
			c.draw_rect(Rect2(p-Vector2(3,1),Vector2(6,2)),Color.GOLD)
		else:
			glint(c,p,f if f>=6 else 0)
		if f==hit-2:
			spark(c,p,4)
	if double_coin and f>=9 and f<hit:
		glint(c,second_coin(f),f+1)
	if not miss and f>=hit and f<hit+7:
		p=coin(hit)
		var h:=f-hit
		if double_coin:
			var bounce_point:=second_coin(hit)
			if h<2:
				c.draw_line(p,bounce_point,Color.WHITE,2)
				spark(c,p,5)
			p=bounce_point
		if h<2:
			c.draw_line(p,p+direction*210,Color.GOLD,3-h*2)
			spark(c,p,7-h*3)
		for j in 10:
			var r:=(h+1)*(j%3+1.5)
			var a:=p+Vector2.RIGHT.rotated(2.4*j)*r+Vector2.DOWN*h*h*0.4
			c.draw_rect(Rect2(a,Vector2(2,1)),Color.WHITE if h<3 else Color.ORANGE)

func spark(c:Node2D,p:Vector2,r:int) -> void:
	for v in [Vector2.RIGHT,Vector2.DOWN]:
		c.draw_line(p-v*r,p+v*r,Color.WHITE,1)
