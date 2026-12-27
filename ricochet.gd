extends Node2D

# World coordinates are mapped once by the duel canvas.
var pet:Node
var start:=Vector2.ZERO
var target:=Vector2.ZERO
var age:=0.0

# Ages are relative to the trigger. The fourth contact is the opponent.
const TOSS=[-1.07,-0.87,-0.67]
const CONTACT=[0.058,0.119,0.181,0.25]
const GOLD=Color("ffcb35")
const HOT=Color("ff8d13")
const WHITE=Color("fffde3")
const DARK=Color("25172b")
var points:=PackedVector2Array()
var palm:=Vector2.ZERO
var hue:=Color.WHITE
var born:=0.0
var fired:=false

static func layout(hand:Vector2,enemy:Vector2,bounds:Rect2i,axis:int) -> PackedVector2Array:
	var ceiling:=bounds.position.y+48.0
	var room:=maxf(0,hand.y-ceiling)
	var reach:=minf(615,maxf(246,absf(enemy.x-hand.x)*0.78))
	var span:float=bounds.end.x-24-hand.x if axis==1 else hand.x-bounds.position.x-24
	reach=minf(reach,span)
	var rise:=minf(room,238)
	var route:=PackedVector2Array()
	route.append(hand+Vector2(axis*minf(148,reach*0.38),-rise*0.59))
	route.append(hand+Vector2(axis*reach*0.65,-rise))
	route.append(hand+Vector2(axis*reach,-rise*0.42))
	return route

static func toss(hand:Vector2,goal:Vector2,k:int,clock:float) -> Vector2:
	var u:=clampf((clock-TOSS[k])/(CONTACT[k]-TOSS[k]),0,1)
	return Vector2(lerpf(hand.x,goal.x,u),lerpf(hand.y,goal.y,u*(2-u)))

func prepare(a) -> void:
	points=a.coin_points.duplicate()
	palm=a.coin_origin
	hue=a.tint(a.role)
	born=a.fire_at
	age=a.time-born
	start=a.current_muzzle
	target=a.target_core()

func advance(a) -> void:
	age=a.time-born
	if not fired:
		start=a.current_muzzle
		fired=age>=0
	if age<CONTACT[3]:
		target=a.target_core()
	queue_redraw()

func _process(_dt:float) -> void:
	var p=pet if pet!=null else get_parent()
	if not p.duel.live() or p.concealed or p.duel.elapsed>=born+0.68:
		hide()
		queue_free()
		return
	advance(p.duel.arena)

# Angle each flash along the next leg. The last coin releases the largest flare.
func glint(pt:Vector2,k:int,u:float) -> void:
	if u>=0.99:
		return
	var next:=target if k==2 else points[k+1]
	var axis:=(next-pt).normalized()
	if axis==Vector2.ZERO:
		axis=Vector2.RIGHT
	var fade:=1-u
	var radius:=(26+6*k)*(1-fade*fade)
	draw_circle(pt,14*fade,Color(HOT,0.46*fade))
	for side in 2:
		var a:=axis.angle()+side*PI+u*1.4
		draw_arc(pt,5+radius,a,a+2.54,16,Color(GOLD,fade),1+2*fade)
	for i in 4:
		var ray:=axis.rotated(i*PI/2)
		var tip:=pt+ray*(45+8*k if i==0 else 27+k*4)*fade
		var wing:=ray.orthogonal()*5*fade
		draw_primitive(PackedVector2Array([pt-wing,tip,pt+wing]),PackedColorArray([Color(GOLD,fade)]),PackedVector2Array())
		draw_line(pt,tip,Color(WHITE,fade),2)
	for i in 7:
		var ray:=axis.rotated(i*2.4+0.5)
		var shard:=pt+ray*radius*(1.0+i%3*0.22)+Vector2.DOWN*16*u*u
		var spin:=ray.rotated(u*7)*4*fade
		draw_line(shard-spin,shard+spin,Color(WHITE if i%2 else GOLD,fade),2)
	draw_circle(pt,7*fade,WHITE)

func _draw() -> void:
	for k in 3:
		if age<TOSS[k]:
			continue
		var pt:=toss(palm,points[k],k,age).round()
		if age<CONTACT[k]:
			var prev:=pt
			for j in range(1,8):
				var tail:=toss(palm,points[k],k,age-j*0.017)
				draw_line(prev,tail,Color(GOLD,(8-j)*0.078),3)
				prev=tail
			var ready:=smoothstep(CONTACT[k]-0.22,CONTACT[k],age)
			if ready>0:
				draw_arc(pt,12+12*(1-ready),0,TAU,24,Color(WHITE,ready),1.5)
			var w:=2+roundi(7*absf(cos(age*13+k*1.7)))
			for y in range(-10,11,2):
				var extent:=maxi(1,roundi(w*sqrt(maxf(0,1-pow((y+0.5)/11,2)))))
				draw_rect(Rect2(pt+Vector2(-extent-2,y),Vector2(2*extent+4,2)),DARK)
				draw_rect(Rect2(pt+Vector2(-extent,y),Vector2(2*extent,2)),HOT if y>=6 else GOLD)
			if w>=5:
				draw_rect(Rect2(pt-Vector2(w-2,5),Vector2(2*w-4,11)),HOT)
				draw_rect(Rect2(pt-Vector2(w-3,4),Vector2(2*w-6,9)),GOLD)
			draw_rect(Rect2(pt-Vector2(1,4),Vector2(2,8)),WHITE)
			draw_rect(Rect2(pt-Vector2(w*0.5,8),Vector2(w,2)),WHITE)
		elif age<CONTACT[k]+0.26:
			glint(pt,k,(age-CONTACT[k])/0.26)
	if age<0:
		return
	var from:=start
	var since:=0.0
	for k in 4:
		var to:=target if k==3 else points[k]
		var progress:=clampf((age-since)/(CONTACT[k]-since),0,1)
		var head:=from.lerp(to,progress)
		var fade:=1-smoothstep(CONTACT[k],CONTACT[k]+0.36,age)
		if fade>0 and progress>0:
			var color:=hue if k==0 else HOT
			draw_line(from,head,Color(color,0.50*fade),(7+k*2)*fade)
			draw_line(from,head,Color(WHITE,fade),3*fade)
			if progress<1:
				var back:=(head-from).normalized()
				var tail:=head-back*minf(44,head.distance_to(from))
				draw_line(tail,head,GOLD,6+k)
				draw_line(tail,head,WHITE,3)
		if progress<1:
			draw_circle(head,5,GOLD)
			break
		from=to
		since=CONTACT[k]

func include_path(layer,cloud:PackedVector2Array) -> void:
	layer.include_point(cloud,start,32)
	layer.include_point(cloud,target,32)
	layer.include_point(cloud,palm,32)
	for pt in points:
		layer.include_point(cloud,pt,88)
		# Toss rises faster than it travels horizontally.
		layer.include_point(cloud,Vector2(palm.x,pt.y),32)
