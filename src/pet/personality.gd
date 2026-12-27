extends RefCounted

var effort:=0
var resting:=false
var shy:=0.0
var dreaming:=false
var nod:=0
const NOD_LENGTH:=0.42
var nod_time:=0.0
var average:=0.0
var pulses:=0
var last_peak:=-2.0
var peek_start:=0.0
var peek_sign:=1
var music_until:=0.0

var audible_since:=-1.0
var last_sound:=-2.0
var listening:=false
var music_start:=-1.0
var dance_after:=0.0
var beat:=0.5

func dance_ready(p) -> bool:
	return p.mode=="idle" and p.seat.is_empty() and p.tricks.affection<=0 and p.tricks.message<=0 and music_start>=0 and music_until>p.active_time and p.active_time>=maxf(music_start+18,dance_after)

func start_dance(p) -> void:
	dance_after=p.active_time+randf_range(52,90)
	p.change("dance")


func hear(level:float,now:float) -> void:
	if level<0:
		music_start=-1
		average=0
		pulses=0
		last_peak=-2
		last_sound=-2
		nod_time=0
		music_until=0
		return
	average=lerpf(average,level,0.16)
	if level<0.0004:
		return
	if now-last_sound>0.25:
		audible_since=now
	last_sound=now
	var steady:=now-audible_since>=1.0
	var peak:=level>average*1.12 and now-last_peak>=NOD_LENGTH
	if peak or (steady and now-last_peak>=0.52):
		pulses=pulses+1 if now-last_peak<1.25 else 1
		if pulses>1:
			beat=lerpf(beat,clampf(now-last_peak,0.42,0.72),0.3)
		last_peak=now
		if pulses>=3 or steady:
			if now>=music_until:
				music_start=now
			nod_time=NOD_LENGTH
			music_until=now+1.2

func tick(p,dt:float) -> void:
	if p.mode=="dance" and music_until<=p.active_time:
		if p.frame==0:
			p.change("idle")
		else:
			p.limit=mini(p.limit,p.frame+5)
	if not listening and p.mode in ["idle","sit"] and music_until>p.active_time:
		listening=true
		p.limit=maxi(p.limit,p.frame+18)
		p.actor.queue_redraw()
	if listening and music_until<=p.active_time:
		listening=false
		p.actor.queue_redraw()
	if shy>0:
		shy=maxf(0,shy-dt)
		if shy==0:
			p.actor.queue_redraw()
	nod_time=maxf(0,nod_time-dt)
	# A quick dip and a longer, eased return. Each step is a 5 degree pose.
	var t:=NOD_LENGTH-nod_time
	var dip:=smoothstep(0.0,0.15,t)*(1.0-smoothstep(0.15,NOD_LENGTH,t))
	var next:=roundi(3*dip) if p.mode in ["idle","sit"] else 0
	if nod!=next:
		nod=next
		p.actor.queue_redraw()

func start_peek(p) -> void:
	peek_start=p.foot.x
	peek_sign=p.facing
	p.change("peek")

func peek(p) -> void:
	var t:float=p.frame+p.elapsed/65.0
	var edge:float=p.bounds.position.x if peek_sign==1 else p.bounds.end.x
	var amount:=smoothstep(0,7,t)-smoothstep(22,30,t)
	p.facing=peek_sign if t<7 else -peek_sign
	p.foot.x=lerpf(peek_start,edge-11*peek_sign,amount)+peek_sign*9*sin(PI*smoothstep(8,16,t))

func effects(p) -> void:
	var c:Node2D=p.actor
	if p.mode=="balance" and p.frame<11:
		c.draw_rect(Rect2(65,54,2,7),Color.GOLD)
		c.draw_rect(Rect2(65,62,2,2),Color.WHITE)
	if shy>0 and p.mode in ["idle","sit"]:
		for x in [73,91]:
			c.draw_rect(Rect2(x,75+p.offset_y(),4,1),Color("ff7c9a"))
	if music_until>p.active_time and p.mode in ["idle","sit"] and p.tricks.affection==0:
		var a:=Vector2(102,60+p.offset_y()-nod)
		for dx in [0,8]:
			var b:=a+Vector2(dx,1 if dx==0 else -1)
			c.draw_rect(Rect2(b,Vector2(5,3)),Color("67e6ff"))
			c.draw_rect(Rect2(b+Vector2(3,-7),Vector2(2,8)),Color("67e6ff"))
			c.draw_rect(Rect2(b+Vector2(1,0),Vector2(2,1)),Color.WHITE)
		c.draw_rect(Rect2(a+Vector2(3,-6),Vector2(5,2)),Color("67e6ff"))
		c.draw_rect(Rect2(a+Vector2(7,-8),Vector2(6,2)),Color("67e6ff"))
	if dreaming and p.mode=="sleep" and p.frame>=14 and p.frame<84:
		# Keep the bubble inside the monitor even on the outermost perch.
		var room:float=p.foot.x-p.bounds.position.x if p.facing<0 else p.bounds.end.x-p.foot.x
		var pos:=Vector2(84+minf(29,floor((room-40)*0.5)),69+round(sin(p.frame*0.43)*2))
		c.draw_circle(pos+Vector2(-12,17),2.5,Color.WHITE)
		c.draw_circle(pos+Vector2(-17,21),1.5,Color.WHITE)
		c.draw_circle(pos,19,Color("1d1842"))
		c.draw_circle(pos,18,Color.WHITE)
		# Clip the original square artwork to the bubble and keep F upright.
		c.draw_set_transform(pos,0,Vector2(p.facing,1))
		c.draw_colored_polygon(disc,Color.WHITE,uv,TOKEN)
		c.draw_set_transform(Vector2.ZERO)

const TOKEN=preload("res://art/dream_token.png")
var disc:=PackedVector2Array()
var uv:=PackedVector2Array()

func _init() -> void:
	for i in 48:
		var v:=Vector2.RIGHT.rotated(i*TAU/48.0)
		disc.append(v*17)
		uv.append(Vector2(0.5,0.5)+v*0.5)
