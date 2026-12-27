extends RefCounted
const Caps=preload("res://src/visuals/shoulders.gd")
const Jaw=preload("res://src/visuals/jaw.gd")

const Coin=preload("res://src/combat/coin.gd")
const CLIPS={"pounce":"idle","hang":"climb","dance":"idle","balance":"idle","peek":"walk","wall":"jump","dash":"run","chase":"run","inspect":"idle"}
const LIMITS={"pounce":24,"hang":24,"dance":64,"balance":21,"peek":31,"wall":48,"dash":9,"chase":42,"inspect":48}
var wall_x:=0.0
var wall_start:=Vector2.ZERO
var inward:=1
var affection:=0.0
var message:=0.0
var last_stroke:=-10.0
var last_point:=Vector2.ZERO
var direction:=Vector2.ZERO
var strokes:=0
var chase_until:=0.0
var aim_hand:=Vector2(7,26)
var caught:=false
var slip:=false
var invite:=false
var parry_ready:=false
var flash:=0.0
var impact:=0.0
var slamming:=false

func reset_strokes() -> void:
	last_stroke=-10.0
	direction=Vector2.ZERO
	strokes=0

func stroke(p,x:float,now:float) -> void:
	stroke_at(p,Vector2(x,0),now)

func stroke_at(p,point:Vector2,now:float) -> void:
	if now-last_stroke>1.0 or now<last_stroke:
		reset_strokes()
		last_stroke=now
		last_point=point
		return
	var motion:=point-last_point
	if motion.length_squared()<36:
		return
	last_point=point
	last_stroke=now
	var axis:=motion.normalized()
	if strokes>0 and direction.dot(axis)>-0.25:
		return
	direction=axis
	strokes+=1
	if strokes>=2:
		affection=1.6
		p.look_pending=true
		invite=true
		chase_until=now+15
		p.limit=maxi(p.limit,p.frame+12)
		if strokes==11:
			p.personality.shy=2.6
		if strokes==7 and p.holiday.enabled:
			message=4.0
			p.limit=maxi(p.limit,p.frame+42)
		p.refresh_hit_area()
		p.actor.queue_redraw()

func choose(p,roll:float) -> bool:
	if roll<0.12:
		p.change("inspect")
	elif roll<0.21 and p.bounds.size.y>420:
		start_wall(p)
	elif roll<0.32:
		p.facing=1 if p.foot.x>p.bounds.get_center().x else -1
		p.change("dash")
	elif roll<0.38 and p.active_time<chase_until:
		start_chase(p)
	else:
		return false
	return true

func start_wall(p) -> void:
	wall_start=p.foot
	inward=1 if p.foot.x<p.bounds.get_center().x else -1
	wall_x=p.bounds.position.x+64 if inward==1 else p.bounds.end.x-64
	p.facing=inward
	p.change("wall")
	# Approach the nearer wall at a bounded speed.
	p.limit=48+ceili(absf(wall_start.x-wall_x)/16.0)

func wall_step(p) -> void:
	var approach:int=p.limit-48
	var f:float=p.frame+p.elapsed/40.0
	if f<approach:
		p.foot.x=lerpf(wall_start.x,wall_x,f/approach)
		return
	var t:=clampf((f-approach)/16.0,0,3)
	var leg:=mini(2,floori(t))
	var u:=t-leg
	var height:=minf(p.bounds.size.y-150,480)
	var h:=height/3
	var away:=sin(PI*u)*105 if leg<2 else u*220
	p.foot.x=clampf(wall_x+inward*away,p.bounds.position.x+64,p.bounds.end.x-64)
	p.foot.y=wall_start.y-h*(leg+u+0.68*sin(PI*u))
	p.facing=-inward if u<0.62 or leg==2 else inward

func start_chase(p) -> void:
	invite=false
	chase_until=0
	caught=false
	p.change("chase")

func play(p,mouse:Vector2,dt:float) -> void:
	var gap:Vector2=mouse-p.foot
	if p.mode=="idle" and invite and p.seat.is_empty() and affection<0.6 and message<=0:
		if p.active_time>=chase_until:
			invite=false
		elif absf(gap.x)>54 and absf(gap.x)<430 and gap.y>=-115 and gap.y<=0:
			start_chase(p)
	if p.mode=="chase":
		if gap.x!=0:
			p.facing=1 if gap.x<0 else -1
		var lane:Vector2=p.travel_lane()
		var step:=minf(320*dt,maxf(0,absf(gap.x)-42))
		p.foot.x=clampf(p.foot.x-p.facing*step,lane.x,lane.y)
		if absf(gap.x)<=47 or p.forward_room(lane)<1 or p.frame>=40:
			# Commit to a point. Moving away during the windup makes V1 miss.
			aim_hand=Vector2(28+(mouse.x-p.foot.x)*p.facing/2,61+gap.y/2).round()
			aim_hand.x=clampf(aim_hand.x,5,19)
			aim_hand.y=clampf(aim_hand.y,14,44)
			p.change("pounce")
	elif p.mode=="pounce" and p.frame in [6,7,8]:
		var palm:Vector2=p.foot+Vector2((aim_hand.x-28)*p.facing*2,(aim_hand.y-61)*2)
		if not caught and palm.distance_to(mouse)<=17:
			caught=true
			p.actor.queue_redraw()

func parry(p) -> void:
	parry_ready=false
	flash=0.24
	p.velocity.x=clampf(-p.velocity.x*0.84,-1550,1550)
	if absf(p.velocity.x)<390:
		p.velocity.x=650*p.facing
	p.velocity.y=-610
	p.facing=1 if p.velocity.x<0 else -1
	p.plan_spin()

func tick(p,dt:float) -> void:
	if affection>0 or message>0 or flash>0 or impact>0:
		var active:=affection>0 or message>0
		affection=maxf(0,affection-dt)
		message=maxf(0,message-dt)
		if active and affection==0 and message==0:
			p.refresh_hit_area()
		flash=maxf(0,flash-dt)
		impact=maxf(0,impact-dt)
		p.actor.queue_redraw()
	if p.mode=="wall":
		wall_step(p)
	elif p.mode=="dash":
		var lane:Vector2=p.travel_lane()
		p.foot.x=clampf(p.foot.x-p.facing*980*dt,lane.x,lane.y)
		if p.forward_room(lane)<1:
			p.change("idle")
	elif not p.headless and (p.mode in ["chase","pounce"] or (invite and p.mode=="idle")):
		play(p,Vector2(DisplayServer.mouse_get_position()),dt)
	elif p.tossed and parry_ready and p.spin_time>0.22 and p.hops==0:
		parry(p)

func inspect_gun(c:Node2D,f:int) -> int:
	var i:=mini(12,f) if f<34 else mini(26,13+f-34)
	var m:Array=Coin.DATA[i]
	c.draw_texture_rect_region(Coin.POSES,Rect2(56,25,96,96),Rect2((i%9)*96,floori(i/9.0)*96,96,96))
	Caps.paint(c,Coin.POSES,i,25)
	Jaw.pose(c,i)
	if i>=6 and i<=24:
		var rot:=deg_to_rad(m[2])
		if f>=12 and f<34:
			var t:=(f-12)/22.0
			rot+=sin(t*TAU)*0.48+TAU*smoothstep(0.35,0.85,t)
		c.draw_set_transform(Vector2(56+m[0],25+m[1]),rot)
		c.draw_texture(Coin.GUN,Vector2(-19,-10))
		if f in [16,17,30,31]:
			for v in [Vector2.UP,Vector2.RIGHT]:
				c.draw_line(Vector2(-18,-6)-v*3,Vector2(-18,-6)+v*3,Color.WHITE,1)
		c.draw_set_transform(Vector2.ZERO)
	return i

func afterimages(c:Node2D,tex:Texture2D,j:int) -> void:
	var power:=smoothstep(0,2,j)*(1-smoothstep(5,8,j))
	for i in [3,2,1]:
		var offset:=roundi(i*11*power)
		if offset<=0:
			continue
		var phase:=maxi(0,j-i)
		c.draw_texture_rect_region(tex,Rect2(56+offset,57,64,64),Rect2(phase*64,0,64,64),Color(0.24,0.87,1,power*(0.62-0.13*i)))
		var y:int=70+i*10+(j*3+i)%4
		c.draw_line(Vector2(98,y),Vector2(101+offset,y),Color(0.32,0.93,1,power),1)

func skid(c:Node2D,f:int) -> void:
	if f<3 or f>13:
		return
	for i in 6:
		var t:=((f*3+i*5)%13)/13.0
		var x:=99+roundi(t*(20+i*3))
		var y:=116-roundi(sin(t*PI)*(3+i%4*2))
		var alpha:=(1-smoothstep(9,14,f))*(1-t)
		var ink:=Color(1,0.56+0.4*(i%2),0.12,alpha)
		c.draw_line(Vector2(x,y),Vector2(x+2+i%3,y-1),ink,1)

func effects(p) -> void:
	var c:Node2D=p.actor
	if p.mode=="slide" and p.slide_scale>0:
		skid(c,p.frame)
	if affection>0 and p.mode in ["idle","sit"]:
		var a:=Vector2(102,49+p.offset_y()-round(9*(1-affection/1.6)))
		var pattern:=["0110110","1111111","1111111","0111110","0011100","0001000"]
		for y in pattern.size():
			for x in 7:
				if pattern[y][x]=="1":
					c.draw_rect(Rect2(a+Vector2(x,y)*2,Vector2(2,2)),Color("ff4974") if x+y!=2 else Color.WHITE)
	if flash>0 and p.tossed:
		for k in 10:
			var axis:=Vector2.RIGHT.rotated(k*PI/5)
			var pos:=Vector2(83,88)+axis*(45-100*flash)
			c.draw_line(pos,pos+axis*flash*65,Color("ffe34c") if k%2 else Color.WHITE,2)
	if slamming and p.mode=="fall" and not p.tossed:
		for i in 6:
			var x:=61+i*9
			c.draw_line(Vector2(x,64),Vector2(x,32+((p.frame+i*7)%4)*7),Color("7feaff"),1)
	if impact>0 and p.mode=="land":
		var t:=1-impact/0.27
		for s in [-1,1]:
			for i in 7:
				var pos:=Vector2(83+s*(10+t*(32+6*i)),116-sin(t*PI)*(7+i%3*7))
				c.draw_rect(Rect2(pos,Vector2(4,2)),Color.WHITE if i%2 else Color("31dcff"))
			c.draw_line(Vector2(83+s*12,116),Vector2(83+s*(25+55*t),116),Color(0.3,0.9,1,1-t),2)

