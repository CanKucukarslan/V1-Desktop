extends RefCounted

const Coin=preload("res://src/combat/coin.gd")
const RED=preload("res://src/visuals/rival.gdshader")
const INTRO=1.65
const CYAN=Color("60edff")
const CORAL=Color("ff514e")
const GOLD=Color("ffcf49")
const DARK=Color("101324")
const WHITE=Color("fffceb")
const MIN_COMBAT_MS=12000
const MAX_COMBAT_MS=22000
const DEFAULT_COMBAT_MS=15420

# Absolute battle-clock markers. Changing the combat budget only shifts the finale.
var combat_end:float
var draw_at:float
var toss_at:float
var fire_at:float
var hit_at:float
var slow_start:float
var breakup_at:float
var recover_at:float
var salute_at:float
var holster_at:float
var end_at:float

func _init(duration_ms:int=DEFAULT_COMBAT_MS) -> void:
	combat_end=clampi(duration_ms,MIN_COMBAT_MS,MAX_COMBAT_MS)/1000.0
	brain.combat_end=combat_end
	draw_at=combat_end+0.22
	fire_at=combat_end+1.43
	toss_at=fire_at+Chain.TOSS[0]
	hit_at=fire_at+Chain.CONTACT[3]
	slow_start=fire_at-0.36
	breakup_at=hit_at+0.085
	recover_at=hit_at+0.65
	salute_at=hit_at+0.78
	holster_at=salute_at+1.39
	end_at=holster_at+0.33

# All five finishers share this clock. Decelerate through the flight,
# hold the first fragments in the air, then recover before the salute.
func pace(t:float) -> float:
	if t<slow_start or t>=hit_at+0.48:
		return 1.0
	if t<fire_at:
		return lerpf(1.0,0.34,smoothstep(slow_start,fire_at,t))
	if t<hit_at:
		return lerpf(0.34,0.14,smoothstep(fire_at,hit_at,t))
	return lerpf(0.14,1.0,smoothstep(hit_at+0.045,hit_at+0.48,t))

# The host shares the initiative and finisher when both pets connect.
var opening:=0

var role:=0
var winner:=0
var time:=0.0
var target:=Vector2.ZERO
var reserved:=Vector2.INF
var next_jump:=0.0
var current_muzzle:=Vector2.ZERO
var impacts:Array[float]=[]
var next_run:=0.0
const GRIPS=preload("res://src/visuals/grips.gd").DATA
const AIM={
	"idle":preload("res://art/aim_idle.png"),
	"walk":preload("res://art/aim_walk.png"),
	"run":preload("res://art/aim_run.png"),
	"jump":preload("res://art/aim_jump.png"),
	"land":preload("res://art/aim_land.png"),
	"fall":preload("res://art/aim_fall.png"),
	"slide":preload("res://art/aim_slide.png")
}
const PUNCH=preload("res://art/punch.png")
const AIR_KICK=preload("res://art/air_kick.png")
const KICK=preload("res://art/kick.png")
var pitch:=1
var lowered:=0.0
var coin_frame:=-1
var shoulder:=Vector2.ZERO
var grip:=Vector2.ZERO
var kick_angle:=0.0
var flinch:=0.0
var recoil:=0.0
var shove:=0.0
var guard:=0.0
var dodge:=0.0
var dodged:=false
var staged:=false
var boost_origin:=Vector2.ZERO
var pellet:=Vector2.ZERO
var fist:=Vector2.ZERO
var boost_axis:=1
const VOLLEY=[0.40,0.63]
var connected:=false
var airborne_combo:=false
var wall_origin:=Vector2.ZERO
var wall_point:=Vector2.ZERO
var wall_end:=Vector2.ZERO
var inward:=1
var lift_origin:=Vector2.ZERO
var lift_end:=0.0
var lift_height:=0.0
var landed:=-10.0
var ghost:=Vector2.ZERO
var jumps:=0
var aim_angle:=0.0
var turn:=1
var coin_origin:=Vector2.ZERO
const Chain=preload("res://src/combat/ricochet.gd")
var coin_points:=PackedVector2Array()
const Trail=preload("res://src/combat/projectile.gd")

static func red_material() -> ShaderMaterial:
	var material:=ShaderMaterial.new()
	material.shader=RED
	return material

func tint(i:int) -> Color:
	return CYAN if i==0 else CORAL

func arc(t:float,start:float,end:float) -> float:
	var u:=clampf((t-start)/(end-start),0,1)
	return 4*u*(1-u)

const Brain=preload("res://src/combat/tactics.gd")
var brain:=Brain.new()
var ending:=0
var start:=-10.0
var stop:=-10.0
var trigger:=-10.0
var shooter:=-1
var attack:=""
var response:=""
var interval:=1.0
var count:=0
const PARRY_STOP=0.15
var freeze:=0.0
var explosion:=-10.0
var parried:=-10.0
var target_sliding:=false
var strike:=0.0
var rebound:=-10.0

var cover:=0.0


func accept(line:String) -> bool:
	var v:=line.split(" ")
	if v.size()!=5 or v[0]!="act" or v[2] not in ["0","1"] or not Brain.PROFILE.has(v[3]) or v[4] not in Brain.REACTIONS:
		return false
	if (v[4]=="parry" and v[3] not in Brain.BLOCKABLE) or (v[4]=="riposte" and v[3]!="wallshot"):
		return false
	if not v[1].is_valid_int() or v[1].to_int()<=0 or v[1].to_int()>roundi(combat_end*1000):
		return false
	start=v[1].to_float()/1000
	shooter=v[2].to_int()
	attack=v[3]
	response=v[4]
	var profile:Array=Brain.PROFILE[attack]
	trigger=start+profile[0]
	interval=profile[1]
	count=profile[2]
	stop=trigger+interval*(count-1)+profile[3]
	if attack in ["rocket","surf"]:
		stop+=Brain.travel(response)
	dodged=false
	staged=false
	connected=false
	return true

func draw_start(i:int) -> float:
	return -1.18 if i==opening else -0.96

func weapon(i:int,t:float) -> String:
	if i==winner and t>=salute_at and t<holster_at:
		return "revolver"
	if t<0 and t>=draw_start(i):
		return "revolver" if i==0 else "shotgun"
	if attack=="boost" and i==shooter and start<=t and t<trigger+0.11:
		return "shotgun"
	if attack=="surf" and i==shooter and start<=t and t<start+0.42:
		return "rocket"
	if attack=="wallshot" and i==shooter and t>=start+Brain.PUSH_OFF and t<stop:
		return "revolver" if t<trigger+0.25 else "shotgun"
	if attack=="launch" and connected and i==shooter and t>=trigger+0.24 and t<trigger+0.86:
		return "revolver"
	if i==winner and t>=draw_at and t<recover_at:
		return ["revolver","rocket","rail","rocket","rail"][ending]
	if i==shooter and t>=start and t<stop and attack in Brain.GUNS:
		return attack
	return ""

func last_shot(i:int,t:float) -> float:
	if i==winner and t>=fire_at:
		return t-fire_at
	if attack=="surf" and i==shooter and t>=start+Brain.IGNITE:
		return t-start-Brain.IGNITE
	if i!=shooter or t<trigger or count==0:
		return 10
	if attack=="launch":
		var age:=t-trigger
		if age<VOLLEY[0]:
			return 10
		return age-(VOLLEY[1] if age>=VOLLEY[1] else VOLLEY[0])
	return t-trigger-interval*mini(count-1,floori((t-trigger)/interval))

func melee() -> bool:
	return attack in Brain.MELEE and time>=start and time<=stop

func cover_valid(p) -> bool:
	return response=="cover" and not p.seat.is_empty() and not p.flying and target.y>p.foot.y+55 and p.windows.supports(p.seat)

func approach(p,dt:float) -> void:
	if p.flying or p.mode not in ["idle","run","slide","walk","land"]:
		return
	var span:Vector2=p.travel_lane()
	var reach:=67 if attack=="punch" else 79
	var desired:float=clampf(target.x-sign_for(p)*reach,span.x,span.y)
	var distance:=absf(desired-p.foot.x)
	var rush:=role==shooter and time<trigger-0.15 and distance>54
	if rush and p.mode!="run":
		p.facing=-sign_for(p)
		p.change("run")
	elif not rush and p.mode!="idle":
		p.change("idle")
	if role!=shooter or time>trigger:
		return
	# The run animation already advances the boots by 280 px/s.
	var speed:=clampf(distance/maxf(0.04,trigger-time),400,1550)
	if p.mode=="run":
		speed-=280
	p.foot.x=move_toward(p.foot.x,desired,speed*dt)
	if not p.seat.is_empty():
		p.seat[5]=roundi(p.foot.x)

func react(power:float,heavy:bool=false) -> void:
	impacts.append(time)
	flinch=power
	shove=-turn*power*550
	if heavy:
		explosion=time

# Run both arcs on the network clock so hit-stop, pausing and slow frames
# cannot move the muzzle independently of the two follow-up shots.
func air_combo(p,previous:float) -> void:
	var hunter:=role==shooter
	var delay:=0.16 if hunter else 0.0
	var age:=time-trigger
	if previous<trigger+delay and time>=trigger+delay:
		if p.flying or p.mode not in ["idle","land","run","walk","slide"]:
			connected=false
			return
		var lane:Vector2=p.travel_lane()
		var room:float=p.foot.y-p.bounds.position.y-maxi(148,p.windows.headroom)
		if room<65 or lane.y<lane.x:
			connected=false
			return
		lift_origin=p.foot
		lift_height=minf(room,220)*(0.63 if hunter else 1.0)
		var travel:=42.0 if hunter else -204.0
		if hunter and absf(target.x-p.foot.x)<128:
			travel=-85.0
		lift_end=clampf(p.foot.x+turn*travel,lane.x,lane.y)
		airborne_combo=true
		shove=0
		p.settling=0
		p.change("jump")
		p.speed_y=0
	if airborne_combo:
		if p.mode!="jump" or p.flying:
			airborne_combo=false
			connected=false
			return
		var u:=clampf((age-delay)/(0.77 if hunter else 1.02),0,1)
		p.foot=lift_origin+Vector2((lift_end-lift_origin.x)*u*(2-u),-4*lift_height*u*(1-u))
		p.frame=4+floori(9*u)
		if not p.seat.is_empty():
			p.seat[5]=roundi(p.foot.x)
		if u>=1:
			airborne_combo=false
			landed=time
			p.change("land")
	update_aim(p)
	for shot in VOLLEY:
		if previous<trigger+shot and time>=trigger+shot:
			if hunter:
				fire(p,"revolver",0.16)
			else:
				react(0.48)
				shove=0
			if shot==VOLLEY[1]:
				freeze=0.055

# Jump to the screen edge, brace, then push back toward the opponent.
# The second arc starts at the exact contact point, with a higher apex.
func bracing() -> bool:
	return airborne_combo and attack=="wallshot" and time-start>=Brain.WALL_CONTACT-0.10 and time-start<Brain.PUSH_OFF

func wall_step(p) -> void:
	var age:=time-start
	if not staged:
		if p.flying or not p.seat.is_empty() or p.mode not in ["idle","run","slide","walk","land"]:
			return
		if p.mode!="idle":
			p.change("idle")
		if age<0:
			return
		staged=true
		airborne_combo=true
		shove=0
		p.settling=0
		wall_origin=p.foot
		inward=1 if p.foot.x<p.bounds.get_center().x else -1
		var x:float=p.bounds.position.x+64 if inward==1 else p.bounds.end.x-64
		var height:=minf(272,wall_origin.y-p.bounds.position.y-158)
		wall_point=Vector2(x,wall_origin.y-height*0.57)
		var span:Vector2=p.travel_lane()
		var reach:=clampf((target.x-x)*inward-193,155,580)
		wall_end=Vector2(clampf(x+inward*reach,span.x,span.y),wall_origin.y)
		p.change("jump")
		p.speed_y=0
	if not airborne_combo:
		return
	if p.mode!="jump" or p.flying:
		airborne_combo=false
		return
	if age<Brain.WALL_CONTACT:
		var u:=age/Brain.WALL_CONTACT
		p.foot=wall_origin.lerp(wall_point,u)
		p.foot.y-=4*u*(1-u)*(wall_origin.y-wall_point.y)*0.22
		p.frame=4+floori(u*4)
	elif age<Brain.PUSH_OFF:
		p.foot=wall_point
		p.frame=8
	else:
		var u:=clampf((age-Brain.PUSH_OFF)/(Brain.TOUCHDOWN-Brain.PUSH_OFF),0,1)
		p.foot=wall_point.lerp(wall_end,u)
		p.foot.x=lerpf(wall_point.x,wall_end.x,u*(1.36-0.36*u))
		p.foot.y-=4*u*(1-u)*(wall_origin.y-wall_point.y)*1.04
		p.frame=5+floori(8*u)
		if u>=1:
			airborne_combo=false
			landed=time
			next_jump=time+0.84
			next_run=time+0.36
			p.change("land")

var surf_from:=Vector2.ZERO
var surf_to:=Vector2.ZERO
var surf_muzzle:=Vector2.ZERO
var surf_axis:=1
var surf_rise:=0.0

func riding() -> bool:
	return attack=="surf" and airborne_combo and time>=start+Brain.MOUNT and time<trigger

func surf_step(p) -> void:
	var age:=time-start
	if not staged:
		if p.flying or not p.seat.is_empty() or p.mode not in ["idle","run","slide","walk","land"]:
			return
		if p.mode!="idle":
			p.change("idle")
		if age<Brain.IGNITE:
			return
		staged=true
		surf_axis=sign_for(p)
		surf_from=p.foot
		var lane:Vector2=p.travel_lane()
		var distance:=clampf(absf(target.x-p.foot.x)-210,240,780)
		surf_to=Vector2(clampf(p.foot.x+distance*surf_axis,lane.x,lane.y),p.foot.y)
		surf_rise=clampf(p.foot.y-p.bounds.position.y-242,70,154)
		update_aim(p)
		surf_muzzle=current_muzzle
		airborne_combo=true
		shove=0
		p.change("jump")
		p.speed_y=0
	if not airborne_combo:
		return
	if p.mode!="jump" or p.flying:
		airborne_combo=false
		return
	var boarding:=surf_from+Vector2(surf_axis*126,-64)
	var exit:=surf_to-Vector2(surf_axis*78,surf_rise)
	if age<Brain.MOUNT:
		var u:=clampf((age-Brain.IGNITE)/(Brain.MOUNT-Brain.IGNITE),0,1)
		p.foot=surf_from.lerp(boarding,u)+Vector2.UP*4*u*(1-u)*84
		p.frame=4+floori(u*8)
	elif time<trigger:
		var u:float=(age-Brain.MOUNT)/(Brain.RELEASE-Brain.MOUNT)
		p.foot=boarding.lerp(exit,u*(0.58+0.42*u))+Vector2.UP*4*u*(1-u)*44
		p.frame=7
	else:
		var u:=clampf((time-trigger)/0.54,0,1)
		p.foot=exit.lerp(surf_to,u)+Vector2.UP*4*u*(1-u)*72
		p.frame=5+floori(u*8)
		if u>=1:
			airborne_combo=false
			landed=time
			p.change("land")
			next_jump=time+0.6

func paint_surf(p,c:Node2D,center:Vector2,flip:int) -> void:
	var age:=time-start
	if age<Brain.IGNITE or time>=trigger:
		return
	var board:=surf_from+Vector2(surf_axis*126,-52)
	var u:=smoothstep(Brain.IGNITE,Brain.MOUNT,age)
	var point:=surf_muzzle.lerp(board,u)+Vector2.DOWN*4*u*(1-u)*22
	if riding():
		point=p.foot+Vector2(0,12)
	var local:Vector2=(point-p.foot)*Vector2(turn,1)*0.5
	var axis:=surf_axis*turn
	if riding():
		for k in 10:
			var puff:=local+Vector2(-axis*(28+k*5),sin(k*1.7+age*17)*3-k*0.8)
			c.draw_circle(puff,6+k*0.6,Color("a49e9b",0.47-k*0.046))
	for k in 11:
		var tail:=local+Vector2(-axis*(18+k*4),sin(k+age*30)*k*0.24)
		c.draw_circle(tail,3+k*0.49,Color("ff7920",0.82-k*0.074))
	c.draw_set_transform(center+local*Vector2(flip,1),0,Vector2(axis*flip,1))
	Trail.rocket_body(c,age)
	c.draw_set_transform(center,0,Vector2(flip,1))
	burst(c,local-Vector2(0,6),(age-Brain.MOUNT)/0.16,GOLD,13)

func defense_time() -> float:
	if attack in ["rocket","surf"]:
		return trigger+Brain.FLIGHT
	if response=="riposte":
		return trigger+interval
	return trigger

func avoids(n:int) -> bool:
	return response in ["dodge","riposte"] and n<(3 if attack=="minigun" else 1)

func evade_time() -> float:
	return trigger+(Brain.FLIGHT if attack in ["rocket","surf"] else 0.0)

func deflect(p,kind:String) -> void:
	freeze=PARRY_STOP
	if role==shooter:
		if kind in Brain.MELEE:
			react(1.18,true)
		return
	parried=time
	shove=-turn*175.0
	if kind=="rocket":
		fire(p,"rocket",Brain.RETURN_TIME,true)
	elif kind=="shotgun":
		fire(p,"counter",Brain.PELLET_RETURN,true)

func boost_step(p) -> void:
	if p.flying or p.mode not in ["idle","run","slide","walk","land"]:
		return
	if p.mode!="idle":
		p.change("idle")
	if not staged:
		if time<trigger:
			return
		update_aim(p)
		staged=true
		boost_origin=p.foot
		boost_axis=turn
		pellet=current_muzzle
		fist=Vector2(pellet.x+boost_axis*18,p.foot.y-79)
		shove=0
	if time<=trigger+Brain.PUNCH_DELAY+0.085:
		var lane:Vector2=p.travel_lane()
		var x:=clampf(fist.x-boost_axis*56,lane.x,lane.y)
		var weight:=smoothstep(0.046,Brain.PUNCH_DELAY,time-trigger)
		p.foot.x=lerpf(boost_origin.x,x,weight)

func boost_exchange(p,previous:float) -> void:
	var contact:=trigger+Brain.PUNCH_DELAY
	var impact:=contact+Brain.BOOST_FLIGHT
	if previous<contact and time>=contact:
		freeze=0.092
		if role==shooter:
			if not staged:
				fist=p.foot+Vector2(turn*56,-79)
			fire(p,"boost",Brain.BOOST_FLIGHT)
			shove=-turn*210.0
	if previous<impact and time>=impact:
		freeze=0.078
		if role!=shooter:
			react(1.47,true)

func exchange(p,previous:float) -> void:
	if attack=="boost":
		boost_exchange(p,previous)
	for n in count:
		var at:=trigger+n*interval
		if attack=="boost":
			break
		if attack=="minigun" and role!=shooter:
			at+=0.08
		if not (previous<at and at<=time):
			continue
		if attack in Brain.MELEE:
			if p.foot.distance_to(target)<119:
				if response=="parry":
					deflect(p,attack)
					continue
				freeze=0.085
				connected=attack=="launch"
				if role!=shooter or attack=="clash":
					react(1.28,true)
				else:
					shove=-turn*215.0
			continue
		var kind:="rocket" if attack=="surf" else attack
		if attack=="wallshot":
			kind="revolver" if n==0 else "shotgun"
		if role==shooter and (kind!="minigun" or n%3==0):
			if kind in ["shotgun","rocket"] and not p.flying and not airborne_combo:
				shove=-turn*(320.0 if kind=="shotgun" else 225.0)
			fire(p,kind,Brain.FLIGHT if kind=="rocket" else (0.25 if kind=="minigun" else 0.16))
		if kind=="rocket":
			continue
		if avoids(n):
			if n==0:
				freeze=0.042
			continue
		if kind=="shotgun" and response in ["parry","riposte"]:
			deflect(p,kind)
			continue
		if role!=shooter and cover<0.35:
			react(0.24 if kind=="minigun" else (1.0 if kind=="shotgun" else 0.56))
		if kind=="shotgun" and response!="cover":
			freeze=0.063 if attack=="wallshot" else 0.048
	# The shooter takes the hit when the reflected pellets arrive, including wall ripostes.
	if attack in ["shotgun","wallshot"] and response in ["parry","riposte"]:
		var returned_at:=defense_time()+Brain.PELLET_RETURN
		if role==shooter and previous<returned_at and time>=returned_at:
			react(1.18,true)
	if attack=="launch" and connected and (time<stop or airborne_combo):
		air_combo(p,previous)
	if attack in ["rocket","surf"]:
		var arrival:=defense_time()
		if previous<arrival and time>=arrival:
			if response=="parry":
				deflect(p,"rocket")
			elif response=="dodge":
				freeze=0.046
			else:
				freeze=0.075
				if role!=shooter:
					react(1.34,true)
		if response=="parry" and previous<arrival+Brain.RETURN_TIME and time>=arrival+Brain.RETURN_TIME:
			freeze=0.085
			if role==shooter:
				react(1.34,true)
	if ending==0 and role==winner and previous<toss_at and time>=toss_at:
		spawn_chain(p)
	if ending!=0 and previous<fire_at and time>=fire_at and role==winner:
		fire(p,["","rocket","rail","salvo","prism"][ending],0.25 if ending==1 else 0.68)
	if previous<hit_at and time>=hit_at:
		freeze=0.14


const KICKBACK={"revolver":0.30,"shotgun":0.23,"minigun":0.037,"rocket":0.12,"rail":0.085}
const Arsenal=preload("res://src/combat/arsenal.gd")

func bore(kind:String) -> Vector2:
	return Arsenal.bore(kind)

# Fraction of the draw spent lowering the wrist. Keep the sprite at its
# native pixel scale and leave the muzzle completely exposed for each shot.
func holster(t:float) -> float:
	var begin:=start
	var ready:=trigger-0.035
	var finish:=stop
	var recovery:=minf(0.20,(stop-trigger-(count-1)*interval)*0.62)
	if t<0:
		begin=draw_start(role)
		ready=-0.51
		finish=0
		recovery=0.18
	elif t>=salute_at:
		begin=salute_at
		ready=salute_at+0.19
		finish=holster_at
		recovery=0.23
	elif t>=draw_at:
		begin=draw_at
		ready=draw_at+0.40 if ending==0 else draw_at+0.34
		finish=recover_at
		recovery=0.24
	elif attack=="boost":
		finish=trigger+0.11
		recovery=0.064
	elif attack=="surf":
		ready=start+0.22
		finish=start+0.42
		recovery=0.10
	elif attack=="wallshot":
		var swap:=trigger+0.25
		if t<swap:
			begin=start+Brain.PUSH_OFF
			finish=swap
			recovery=0.15
		else:
			begin=swap
			ready=trigger+interval-0.035
			recovery=0.18
	elif attack=="launch":
		begin=trigger+0.24
		ready=trigger+0.38
		finish=trigger+0.86
		recovery=0.13
	return maxf(1-smoothstep(begin,ready,t),smoothstep(finish-recovery,finish,t))

func draw_held_weapon(p,c:Node2D) -> void:
	var center:=Vector2(p.sprite_pivot(p.mode),118)
	gun(c,weapon(role,time),role,center,turn*int(signf(c.scale.x)))
	c.draw_set_transform(Vector2.ZERO)

func gun(c:Node2D,kind:String,i:int,center:Vector2,flip:int) -> void:
	var age:=last_shot(i,time)
	var origin:Vector2=-Arsenal.WRIST[kind]
	c.draw_set_transform(center+grip*Vector2(flip,1),flip*kick_angle,Vector2(-flip,1))
	var tex:Texture2D=Arsenal.ART[kind]
	if lowered>0.48:
		# A narrow band of light sweeps from the muzzle to the grip.
		var cut:=roundi(tex.get_width()*smoothstep(0.48,0.99,lowered))
		var width:=tex.get_width()-cut
		if width>0:
			var region:=Rect2(cut,0,width,tex.get_height())
			c.draw_texture_rect_region(tex,Rect2(origin+region.position,region.size),region)
			c.draw_rect(Rect2(origin+Vector2(cut,2),Vector2(1,tex.get_height()-4)),tint(i))
		return
	c.draw_texture(tex,origin)
	preload("res://src/visuals/flash.gd").mechanism(c,kind,origin,age)
	match kind:
		"minigun":
			if age<interval:
				var channel:=floori((time-trigger)/interval)%3
				c.draw_rect(Rect2(origin+Vector2(22,2+channel*2),Vector2(4,1)),WHITE)
				c.draw_rect(Rect2(origin+Vector2(1,2+channel*2),Vector2(18,1)),Color(GOLD,0.55*(1-age/interval)))
		"rocket":
			if age<0.5:
				c.draw_rect(Rect2(origin+Vector2(33,8),Vector2(2,1)),Color(GOLD,1-age*2))
		"rail":
			var power:=smoothstep(toss_at,fire_at,time)*(1-smoothstep(fire_at,fire_at+0.24,time))
			for k in 4:
				var intensity:=clampf(power*4-k,0,1)
				if intensity>0:
					var hub:=origin+Vector2(34-8*k,13)
					c.draw_arc(hub,2,0,TAU,12,Color(tint(i),intensity),1)
					if k>0:
						var bend:=Vector2(4,4*sin(floor(time*28)+k*7))
						var wire:=PackedVector2Array([hub,hub+bend,hub+Vector2(8,0)])
						c.draw_polyline(wire,Color(CYAN,intensity*0.45),3)
						c.draw_polyline(wire,Color(WHITE,intensity),1)

# Choose only exposed segments on the pet's monitor. Use the same six
# fields as a normal perch so that moving a window invalidates the jump.
var visited:Array[int]=[]
var runup:=PackedInt64Array()
var takeoff:=0.0
var route_until:=-1.0
var route_landing:=-1.0

func platform(p,link:bool=false) -> PackedInt64Array:
	var best:=PackedInt64Array()
	var score:=-INF
	for e in p.windows.edges:
		var left:=maxi(p.bounds.position.x+66,e[5]+56)
		var right:=mini(p.bounds.end.x-66,e[6]-56)
		if left>right or e[2]<p.bounds.position.y+maxi(154,p.windows.headroom+16) or e[2]>=p.bounds.end.y-55:
			continue
		if not p.seat.is_empty() and p.seat[0]==e[0]:
			continue
		if link and e[0] in visited:
			continue
		for x in [left,right,clampi(roundi(p.foot.x),left,right)]:
			var point:=Vector2(x,e[2])
			var distance:float=p.foot.distance_to(point)
			# A narrow landing stalls a stride. Prefer a runnable lane and
			# stay within one vault instead of crossing an entire ultrawide.
			if absf(point.x-p.foot.x)>1160 or (link and (distance>820 or distance<102)):
				continue
			if absf(reserved.y-point.y)<98 and absf(reserved.x-point.x)<166:
				continue
			var gap:=point.distance_to(target)
			if gap<152:
				continue
			var desired:=240 if closing() else (310 if role==0 else 540)
			var weight:float=minf(right-left,480)*0.2-absf(gap-desired)*0.54-distance*0.31
			if right-left<64:
				weight-=190
			if role==1 and target.y-point.y>110:
				weight+=93
			if role==0 and absf(target.y-point.y)<90 and gap<375:
				weight+=90
			if absf(target.y-point.y)<125 and target.x>=left-60 and target.x<=right+60:
				weight-=350
			if link:
				weight+=minf(absf(point.y-p.foot.y),200)*0.36
			if weight>score:
				best=PackedInt64Array([e[0],e[1],e[2],e[3],e[4],x])
				score=weight
	return best

func vault(p,edge:PackedInt64Array) -> void:
	visited.append(edge[0])
	runup.clear()
	route_landing=-1
	route_until=time+1.95
	next_jump=time+2.65
	p.launch_to(edge.duplicate())
	# Bound the apex by the available headroom at both ends of a vault.
	var top:float=p.bounds.position.y+maxi(148,p.windows.headroom)
	if p.foot.y-0.5*p.gravity*p.ascent*p.ascent<top:
		p.ascent=sqrt(2*maxf(0,p.foot.y-top)/p.gravity)
		p.descent=sqrt(2*maxf(0,edge[2]-top)/p.gravity)
	# Give long horizontal crossings extra airtime.
	var duration:float=maxf(0.01,p.ascent+p.descent)
	var stretch:=clampf(absf(p.foot.x-edge[5])/(duration*1030),1,1.65)
	p.ascent*=stretch
	p.descent*=stretch
	p.gravity/=stretch*stretch
	if visited.size()>1:
		p.frame=2
		rebound=time

func parkour(p) -> bool:
	if visited.is_empty() or p.flying:
		return false
	if p.seat.is_empty() or p.seat[0]!=visited.back() or time>route_until or time>combat_end-1.77 or not p.windows.supports(p.seat):
		visited.clear()
		runup.clear()
		return false
	if p.mode not in ["idle","land","run","walk","slide"] or p.settling>0:
		return false
	if route_landing<0:
		route_landing=time
		landed=time
		if visited.size()>=3:
			visited.clear()
			return false
	if time-route_landing<0.10:
		return true
	if runup.is_empty():
		runup=platform(p,true)
		if runup.is_empty():
			visited.clear()
			return false
		var lane:Vector2=p.travel_lane()
		var dir:=1 if runup[5]<p.foot.x else -1
		var room:float=p.foot.x-lane.x if dir==1 else lane.y-p.foot.x
		takeoff=time
		if room>72:
			p.facing=dir
			p.change("run")
			takeoff+=minf(0.23,(room-10)/280)
	if time<takeoff:
		return true
	# The other pet can reserve this spot, or its window can move, during the run.
	var edge:=runup.duplicate()
	if not p.windows.supports(edge) or target.distance_to(Vector2(edge[5],edge[2]))<152 or (absf(reserved.y-edge[2])<98 and absf(reserved.x-edge[5])<166):
		edge=platform(p,true)
	if edge.is_empty():
		visited.clear()
		runup.clear()
		return false
	vault(p,edge)
	return true

func closing() -> bool:
	return role==shooter and time<stop and attack in ["punch","kick","shotgun"]

# Commit to a single movement for the wind-up. Never cancel a flight
# or start a second jump while aiming from a window ledge.
func stage_attack(p) -> bool:
	if time<start-0.13 or time>=stop or p.flying or p.mode not in ["idle","walk","run","slide"]:
		return false
	if response in ["parry","riposte"] and role!=shooter and time>=defense_time()-0.16:
		if p.mode!="idle":
			p.change("idle")
		return true
	if role!=shooter:
		return false
	var gap:Vector2=target-p.foot
	if attack=="shotgun" and absf(gap.y)<95 and not staged:
		staged=true
		var span:Vector2=p.travel_lane()
		var room:float=span.y-p.foot.x if gap.x>0 else p.foot.x-span.x
		var distance:=minf(room-6,absf(gap.x)-153)
		if distance>62:
			p.facing=-sign_for(p)
			p.slide_scale=minf(1,distance/272)
			p.change("slide")
		elif p.mode!="idle":
			p.change("idle")
		return true
	if attack=="shotgun" and staged:
		if time<trigger and absf(gap.x)<150 and p.mode=="idle":
			shove=-sign_for(p)*minf(295,(150-absf(gap.x))*9)
		return true
	if attack in ["rocket","minigun"] and time<trigger+0.09 and (attack=="rocket" or not p.seat.is_empty()):
		if p.mode!="idle":
			p.change("idle")
		return true
	return false

# Keep the defender's current stride, jump or slide through contact.
# Choose a fresh route only on landing, at a boundary or between strides.
var final_slide:=false

func continue_motion(p) -> void:
	if time>=hit_at or p.flying or p.settling>0 or p.mode not in ["idle","run","walk"]:
		return
	var span:Vector2=p.travel_lane()
	if span.y-span.x<64:
		if not p.seat.is_empty():
			p.release_seat()
		return
	var toward:=sign_for(p)
	var distance:float=absf(target.x-p.foot.x)
	var same_level:bool=absf(target.y-p.foot.y)<115
	var direction:int=-p.facing if p.mode!="idle" else toward
	var room:float=span.y-p.foot.x if direction>0 else p.foot.x-span.x
	if room<12 or (same_level and direction==toward and distance<minf(160,78+280*(hit_at-time))):
		var other:float=span.y-span.x-room
		if other>48 and (direction==toward or not same_level or distance>195):
			direction=-direction
			room=other
		elif not p.seat.is_empty():
			p.release_seat()
			return
		else:
			p.change("jump")
			return
	if p.mode=="idle" or p.facing!=-direction:
		p.facing=-direction
		p.change("run")
		p.facing=-direction
	if opening==1 and not final_slide and fire_at-0.28<=time and time<fire_at-0.12 and room>275 and (direction!=toward or distance>445):
		final_slide=true
		p.slide_scale=1.0
		p.change("slide")

func target_core() -> Vector2:
	return target-Vector2(0,32 if target_sliding else 72)

func move(p) -> void:
	if time<0:
		return
	if time>=combat_end:
		if role!=winner:
			continue_motion(p)
			return
		# Open a firing lane before the finisher. Backstep only on solid ground.
		if time<(toss_at if ending==0 else fire_at-0.33) and absf(p.foot.y-target.y)<132 and absf(p.foot.x-target.x)<330 and not p.flying and p.mode in ["idle","run","slide","walk"]:
			var retreat:Vector2=p.travel_lane()
			var away:=sign_for(p)
			var room:float=p.foot.x-retreat.x if away==1 else retreat.y-p.foot.x
			if room>10 and retreat.y-retreat.x>=64:
				if p.mode!="run" or p.facing!=away:
					p.facing=away
					p.change("run")
					p.facing=away
				return
		if p.mode in p.TRAVEL:
			p.change("idle")
		return
	if time<stop and response=="cover" and role!=shooter and cover_valid(p):
		# Move along the same exposed span between volleys without leaving cover.
		if attack in ["minigun","revolver"] and time>trigger+0.07 and p.mode in ["idle","run","walk","slide"]:
			if not staged:
				staged=true
				var span:Vector2=p.travel_lane()
				var left:float=p.foot.x-span.x
				var right:float=span.y-p.foot.x
				if maxf(left,right)>=62:
					p.facing=1 if left>right else -1
					p.change("run")
					p.limit=clampi(floori(maxf(left,right)/14),4,14)
					return
			elif p.mode=="run":
				return
		if p.mode in p.TRAVEL:
			p.change("idle")
		return
	if stage_attack(p):
		return
	if parkour(p):
		return
	if p.mode in ["run","slide","idle"] and not p.flying and not p.seat.is_empty() and time<combat_end-1.62 and time-rebound>1.8 and time>next_jump-1.3:
		var lane:Vector2=p.travel_lane()
		var counter:=role==shooter and time<trigger and time>=start-0.14 and attack in ["revolver","minigun"]
		if p.forward_room(lane)<34 and (role!=shooter or counter) and time<stop and lane.y-lane.x>165:
			var x:=lane.y if p.facing==1 else lane.x
			if absf(reserved.y-p.foot.y)<88 and absf(reserved.x-x)<152:
				x=roundi((lane.x+lane.y)*0.5)
			var edge:PackedInt64Array=p.seat.duplicate()
			edge[5]=roundi(x)
			rebound=time
			next_jump=time+2.2
			p.launch_to(edge)
			return
	# Keep a clear line of fire if both fighters land on the same edge.
	if p.mode in ["idle","run","slide","walk"] and not p.flying and absf(target.y-p.foot.y)<88:
		var gap:float=target.x-p.foot.x
		var axis:=1 if gap>0 else -1
		if absf(gap)<15:
			axis=1 if role==0 else -1
		var lane:Vector2=p.travel_lane()
		var space:float=p.foot.x-lane.x if axis==1 else lane.y-p.foot.x
		if absf(gap)<116 and space>14:
			if p.mode!="run" or p.facing!=axis:
				p.facing=axis
				p.change("run")
				p.facing=axis
				p.limit=clampi(ceili(minf(space,220-absf(gap))/14.0),2,16)
			next_run=time+0.48
			return
		if absf(gap)<95 and space<=14 and not p.seat.is_empty() and role==1 and lane.y-lane.x<135:
			p.release_seat()
			next_jump=time+2
			return
	if p.mode not in ["idle","walk","run","slide"] or p.settling>0 or p.flying:
		return
	var pursue:bool=closing() and absf(target.y-p.foot.y)>150 and time>=next_jump-1.4
	if (time>=next_jump or pursue) and time<combat_end-1.72 and not (role==shooter and time<stop and attack=="rocket"):
		var edge:=platform(p)
		next_jump=time+(3.35 if role==0 else 2.78)
		jumps+=1
		if not edge.is_empty():
			visited.clear()
			if not p.seat.is_empty():
				visited.append(p.seat[0])
			vault(p,edge)
			return
		if not p.seat.is_empty():
			if jumps%2==0:
				p.release_seat()
				return
		elif jumps%2==0:
			p.change("jump")
			return
	if p.mode!="idle" or time<next_run:
		return
	var lane:Vector2=p.travel_lane()
	var delta:float=target.x-p.foot.x
	var toward:=sign_for(p)
	var forward:float=lane.y-p.foot.x if toward>0 else p.foot.x-lane.x
	var backward:float=p.foot.x-lane.x if toward>0 else lane.y-p.foot.x
	# Try the opposite direction immediately if the preferred route is blocked.
	var vertical:=absf(target.y-p.foot.y)>118
	if not vertical:
		forward=minf(forward,absf(delta)-(148 if role==0 or closing() else 345))
	var approach:=vertical or closing() or absf(delta)>=(205 if role==0 else 410)
	var minimum:=32 if lane.y-lane.x<112 else 55
	if (forward if approach else backward)<minimum:
		approach=not approach
	var room:=forward if approach else backward
	if room<minimum or lane.y-lane.x<64:
		next_run=time+0.12
		next_jump=minf(next_jump,time+0.26)
		return
	p.facing=-toward if approach else toward
	next_run=time+clampf(room/280.0,0.24,0.78)+0.06*role
	if room>=335 and (closing() or (role==0 and approach) or (role==1 and not approach)):
		p.slide_scale=minf(1,room/340)
		p.change("slide")
	else:
		p.change("run")
		p.limit=clampi(int(room/14),4,9 if role==0 and not approach else 19)

func sign_for(p) -> int:
	return 1 if target.x>=p.foot.x else -1

func fist_row() -> int:
	return 2 if maxf(guard,strike)<0.32 else 1

func update_aim(p) -> void:
	turn=sign_for(p)
	var mark:=target_core() if time>=combat_end else target-Vector2(0,72)
	if role==shooter and attack!="rocket" and avoids(0) and time>=trigger-0.10 and time<trigger+0.18:
		mark.y-=80*smoothstep(trigger-0.10,trigger-0.02,time)*(1-smoothstep(trigger+0.04,trigger+0.18,time))
	if role==shooter and time<stop and response in ["parry","riposte"] and absf(time-defense_time())<0.18:
		mark=target-Vector2(56*turn,79)
	if role==shooter and response=="cover" and time<stop:
		mark=target
	if ending==0 and role==winner and time>=draw_at and time<recover_at:
		if coin_points.is_empty() or time<toss_at:
			coin_origin=p.foot+Vector2(26*turn,-74)
			coin_points=Chain.layout(coin_origin,target,p.bounds,turn)
		mark=Chain.toss(coin_origin,coin_points[0],0,time-fire_at)
	var kind:=weapon(role,time)
	var age:=last_shot(role,time)
	var recovery:=0.08 if kind=="minigun" else (0.26 if kind in ["shotgun","rocket","rail"] else 0.18)
	var u:=clampf(age/recovery,0,1)
	recoil=minf(1,u*6)*(1-smoothstep(0.16,1,u))
	guard=0
	if response in ["parry","riposte"] and role!=shooter:
		var contact:=defense_time()
		guard=smoothstep(contact-0.105,contact,time)*(1-smoothstep(contact+0.025,contact+0.19,time))
	strike=arc(time,trigger-0.15,trigger+0.17) if melee() and (role==shooter or attack=="clash") else 0.0
	if attack=="boost" and role==shooter and time>=start and time<stop:
		var phase:=time-trigger-Brain.PUNCH_DELAY
		strike=smoothstep(-0.11,0,phase)*(1-smoothstep(0.03,0.18,phase))
		if staged and phase<0.18:
			turn=boost_axis
		mark=p.foot+Vector2(360*turn,-79)
	var local:Vector2=(mark-p.foot)*Vector2(turn,1)*0.5
	coin_frame=-1
	var clip:String=p.mode if AIM.has(p.mode) else "idle"
	var n:int=AIM[clip].get_width()/64
	var j:int=p.frame%n
	var pivot:=27 if clip in ["jump","fall","land"] else 28
	var anchor:=preload("res://src/visuals/shoulders.gd").anchor(clip,j)
	shoulder=Vector2(pivot-anchor.x,anchor.y+3-61)
	var slope:=(local-shoulder).angle()
	pitch=0 if slope< -0.32 else (2 if slope>0.35 else 1)
	lowered=0.0
	if kind!="":
		lowered=holster(time)
		if lowered>0.55:
			pitch=2
		elif lowered>0.25 and pitch==0:
			pitch=1
	if role==winner and time>=salute_at:
		pitch=2 if time<salute_at+0.1 or time>holster_at-0.1 else 1
	if clip!="idle" and (guard>0 or (strike>0 and attack in ["punch","launch","boost"])):
		pitch=fist_row()
	var socket:Array=GRIPS[clip][pitch*n+j]
	grip=Vector2(pivot-socket[0],socket[1]-61)
	if ending==0 and role==winner and time>=draw_at and time<recover_at and p.mode=="idle":
		# Reuse the pet's coin toss, including the actual hand coordinates.
		if time<fire_at:
			coin_frame=roundi(lerpf(4,14,smoothstep(draw_at,fire_at-0.26,time)))
		else:
			coin_frame=roundi(lerpf(16,25,smoothstep(fire_at,recover_at,time)))
		var hand:Array=Coin.DATA[coin_frame]
		grip=Vector2(44-hand[0],hand[1]-93)
	var diff:=local-grip
	aim_angle=Vector2(maxf(1,diff.x),diff.y).angle()+asin(minf(0.3,-bore(kind).y/maxf(diff.length(),1)))
	kick_angle=lerpf(aim_angle-recoil*float(KICKBACK.get(kind,0.0)),1.16,lowered)
	if time<0 and kind!="":
		kick_angle-=0.16*arc(time,-0.68,-0.36)
	if role==winner and time>=salute_at:
		var beat:=time-salute_at
		var spin:=smoothstep(0.21,0.86,beat)
		var direction:=1 if role==1 else -1
		kick_angle=lerpf(1.10,-0.48,smoothstep(0,0.24,beat))+direction*TAU*spin
		kick_angle-=0.48*arc(beat,0.82,1.15)
		kick_angle+=1.65*smoothstep(1.10,holster_at-salute_at,beat)
		aim_angle=-0.22+0.53*smoothstep(1.05,1.34,beat)
	if attack=="surf" and kind=="rocket" and time<start+0.42:
		kick_angle=lerpf(0.32,1.16,lowered)
	current_muzzle=p.foot+(grip+bore(kind).rotated(kick_angle))*Vector2(turn*2,2)

func spawn_chain(p) -> void:
	if p.headless:
		return
	var shot:=Chain.new()
	shot.prepare(self)
	shot.pet=p
	p.duel.effects.add_child(shot)

func fire(p,kind:String,duration:float,reflect:bool=false) -> void:
	if p.headless:
		return
	var a:=fist if kind=="boost" else current_muzzle
	var ridden:=attack=="surf" and staged and not reflect and kind=="rocket" and time<fire_at
	if ridden:
		a=surf_to-Vector2(surf_axis*78,surf_rise-12)
	if reflect:
		a=p.foot+Vector2(turn*56,-79)
	var b:=target_core() if time>=fire_at or kind in ["shotgun","counter"] else target-Vector2(0,72)
	var miss:=not reflect and time<combat_end and avoids(0) and time<trigger+0.18
	var blocked:bool=not reflect and time<combat_end and response=="cover" and target.y<p.foot.y-55
	var intercepted:=not reflect and time<combat_end and response in ["parry","riposte"] and kind in ["shotgun","rocket"]
	if miss and kind!="rocket":
		b+=Vector2.UP*80
		b+=(b-a).normalized()*138
	elif intercepted:
		b=target-Vector2(56*turn,79)
	elif blocked:
		b=target
	var shot:=Trail.new()
	shot.finisher=time>=fire_at
	shot.blocked_shot=blocked
	shot.evaded=miss
	shot.intercept=intercepted
	shot.returned=reflect
	shot.ridden=ridden
	shot.born=trigger+Brain.PUNCH_DELAY if kind=="boost" else time
	if reflect:
		shot.born=defense_time()
	elif kind=="rocket":
		shot.born=fire_at if time>=fire_at else trigger
	elif kind in ["rail","salvo","prism"]:
		shot.born=fire_at
	if kind=="minigun":
		shot.plan_nails(a,b,p.bounds,p.windows.edges)
	shot.launch(a,b,kind,GOLD if reflect else tint(role),duration)
	shot.pet=p
	p.duel.effects.add_child(shot)

func step(p,now:float) -> void:
	var previous:=time
	time=now
	if role!=winner and previous>=hit_at:
		p.actor.queue_redraw()
		return
	var dt:=maxf(0,time-previous)
	flinch=maxf(0,flinch-dt*4.4)
	if absf(shove)>3 and not p.flying and p.mode in ["idle","run","slide","walk"]:
		var lane:Vector2=p.travel_lane()
		p.foot.x=clampf(p.foot.x+shove*dt,lane.x,lane.y)
		if not p.seat.is_empty():
			p.seat[5]=roundi(p.foot.x)
	shove*=exp(-dt*11)
	# Separate feet during simultaneous landings, even while recovering.
	if not p.flying and p.mode in ["land","idle","run","slide","walk"] and absf(p.foot.y-target.y)<60 and absf(p.foot.x-target.x)<63:
		var bounds:Vector2=p.travel_lane()
		var away:float=signf(p.foot.x-target.x)
		if absf(p.foot.x-target.x)<5:
			away=-1 if role==0 else 1
		p.foot.x=clampf(p.foot.x+away*410*dt,bounds.x,bounds.y)
		if not p.seat.is_empty():
			p.seat[5]=roundi(p.foot.x)
	dodge=0
	cover=0
	if role!=shooter and time>=start and time<stop:
		if response in ["dodge","riposte"]:
			var contact:=evade_time()
			dodge=smoothstep(contact-0.095,contact,time)*(1-smoothstep(contact+0.04,contact+0.24,time))
		if cover_valid(p):
			cover=smoothstep(start,trigger-0.02,time)*(1-smoothstep(stop-0.15,stop,time))

	if dodge>0 and not dodged:
		dodged=true
		ghost=p.foot
		if not p.flying and p.mode in ["idle","run","walk","slide"]:
			var span:Vector2=p.travel_lane()
			var direction:=sign_for(p)*(1 if role==0 else -1)
			if (span.y-p.foot.x if direction==1 else p.foot.x-span.x)<126:
				direction*=-1
			var room:float=span.y-p.foot.x if direction==1 else p.foot.x-span.x
			if room>135 and absf(target.x-p.foot.x)>275:
				p.facing=-direction
				p.slide_scale=minf(room-8,181)/272
				p.change("slide")
				p.frame=3
				shove=0
			else:
				p.change("idle")
				shove=direction*1430.0
			next_run=time+0.42
	if attack=="boost" and role==shooter and time<trigger+Brain.PUNCH_DELAY+0.18:
		boost_step(p)
	elif attack=="surf" and role==shooter and (time<trigger or airborne_combo):
		surf_step(p)
	elif attack=="wallshot" and role==shooter and (time<stop or airborne_combo):
		wall_step(p)
	elif attack=="launch" and connected and time<stop:
		shove=0
	elif attack in Brain.MELEE and time<stop and time>=start-0.15:
		approach(p,dt)
	elif dodge<=0 and (time-parried>0.2):
		move(p)
	update_aim(p)
	if p.mode in ["idle","jump","fall","land"]:
		p.facing=-surf_axis if riding() else -turn
		if attack=="wallshot" and airborne_combo and time<start+Brain.PUSH_OFF:
			p.facing=inward
	exchange(p,previous)
	while not impacts.is_empty() and time-impacts[0]>0.20:
		impacts.pop_front()
	p.actor.queue_redraw()

func burst(c:Node2D,center:Vector2,t:float,hue:Color,radius:float) -> void:
	if t<0 or t>=1:
		return
	var r:=radius*(1-(1-t)*(1-t))
	c.draw_arc(center,maxf(1,r),0,TAU,30,Color(hue,1-t),maxf(1,3*(1-t)))
	for k in 17:
		var dir:=Vector2.RIGHT.rotated(k*2.4)
		var point:=center+dir*r*(0.55+0.10*(k%6))+Vector2.DOWN*t*t*radius*0.42
		c.draw_line(point,point+dir*(1+radius*(1-t)*0.22),Color(WHITE if k%3==0 else hue,1-t),2)

# Keep the contact flash local to the glove, including on mirrored poses.
func parry_flash(c:Node2D,age:float) -> void:
	if age<0 or age>=0.42:
		return
	var palm:=Vector2(28,-39.5)
	var u:=age/0.42
	var fade:=1-u
	var travel:=1-fade*fade
	var accent:=tint(role)
	# A curved shield opens toward the attacker, then breaks into flecks.
	for k in 3:
		var radius:=10+travel*39-k*4
		var sweep:=1.34-k*0.19
		c.draw_arc(palm,radius,-sweep,sweep,24,Color(accent if k!=1 else WHITE,fade),3 if k==0 else 1)
	for k in 12:
		var axis:=Vector2.RIGHT.rotated(k*TAU/12+0.37*u)
		var tip:=palm+axis*(12+travel*(27+6*(k%3)))
		c.draw_line(tip-axis*fade*9,tip,Color(GOLD if k%2 else WHITE,fade),2)
	# Expand on the real-time hold, then collapse on the shared combat clock.
	var pop:=1.0-smoothstep(0.0,0.17,age)
	if pop>0.22:
		var hold:=1.0-freeze/PARRY_STOP if age==0 else 1.0
		var size:=pop*(0.65+0.35*smoothstep(0.0,0.45,hold))
		var star:=PackedVector2Array()
		for k in 16:
			var radius:=6.5
			if k%2==0:
				radius=16 if k%4 else (48 if k==0 else (23 if k==8 else 32))
			star.append((Vector2.RIGHT.rotated(k*TAU/16-0.22)*radius*size).round())
		for layer in [1.0,0.79,0.41]:
			var points:=PackedVector2Array()
			for point in star:
				points.append(palm+point*layer)
			var color:=Color("ff8b13") if layer==1.0 else (Color("ffed32") if layer==0.79 else WHITE)
			c.draw_colored_polygon(points,color)
	for k in 7:
		var ray:=Vector2.RIGHT.rotated((k-3)*0.31)
		var pt:=palm+ray*(10+travel*(31+k%3*5))+Vector2.DOWN*u*u*11
		c.draw_line(pt,pt+ray*11*fade,Color(accent,fade),2)

func finale(c:Node2D,dt:float,core:Vector2) -> void:
	var hue:Color=[GOLD,Color("ff7322"),tint(winner),Color("ff4926"),Color("b27aff")][ending]
	var u:=clampf(dt/0.63,0,1)
	var fade:=1-u
	if dt<0.17:
		var shock:=dt/0.17
		c.draw_circle(core,16*(1-shock),WHITE)
		c.draw_arc(core,6+shock*49,0,TAU,32,Color(WHITE,1-shock),2)
		c.draw_line(core-Vector2(69,0),core+Vector2(69,0),Color(hue,1-shock),2)
	if ending==3:
		for k in 5:
			var v:=clampf((dt-k*0.048)/0.42,0,1)
			if v<=0 or v>=1:
				continue
			var pt:=core+Vector2.UP.rotated(k*TAU/5)*(12+v*31)
			c.draw_arc(pt,29*v,0,TAU,24,Color(GOLD,1-v),2)
			c.draw_circle(pt,23*(1-v),Color(hue,1-v))
			c.draw_circle(pt,15*(1-v),GOLD)
			c.draw_circle(pt,9*(1-v),WHITE)
	elif ending==4:
		for k in 3:
			var axis:=Vector2.RIGHT.rotated(k*PI/3+u*1.6)
			var a:=axis*(12+u*61)
			var b:=axis.orthogonal()*26*fade
			c.draw_polyline(PackedVector2Array([core+a,core+b,core-a,core-b,core+a]),Color(hue if k!=1 else CYAN,fade),2)
			c.draw_line(core-a,core+a,Color(WHITE,fade),1)
	elif ending==0:
		# Four-point glint breaks into spinning coin fragments.
		for k in 4:
			var ray:=Vector2.RIGHT.rotated(k*PI/2+u*0.45)
			c.draw_line(core,core+ray*(34 if k==1 else 53)*fade,Color(GOLD,fade),maxf(0.1,4*fade))
		for k in 12:
			var ray:=Vector2.RIGHT.rotated(k*TAU/12)
			var pt:=core+ray*(12+u*54)+Vector2.DOWN*20*u*u
			c.draw_line(pt,pt+ray.rotated(dt*19)*6,Color(WHITE if k%3==0 else GOLD,fade),2)
	elif ending==1:
		for k in 7:
			var phase:=clampf((dt-k*0.028)/0.48,0,1)
			if phase>0 and phase<1:
				var pt:=core+Vector2.RIGHT.rotated(k*2.4)*phase*41
				c.draw_circle(pt,19*(1-phase),Color("ff5625",1-phase))
				c.draw_circle(pt,13*(1-phase),GOLD)
				c.draw_circle(pt,8*(1-phase),WHITE)
		if fade>0:
			var ring:=PackedVector2Array()
			for j in 41:
				var angle:=TAU*j/40
				ring.append(core+Vector2(cos(angle)*72,sin(angle)*12)*(1-fade*fade))
			c.draw_polyline(ring,Color(GOLD,fade),1+2*fade)
	elif fade>0:
		for k in 8:
			var axis:=Vector2.RIGHT.rotated(k*TAU/8+0.27+u*0.45)
			var prev:=core
			for j in range(1,7):
				var bend:=sin(k*17.1+j*4.6+floor(dt*23))*7
				var pt:=core+(axis*j*8+axis.orthogonal()*bend)*Vector2(1.36,0.95)
				c.draw_line(prev,pt,Color(hue,fade),2.8*fade)
				c.draw_line(prev,pt,Color(WHITE,fade),fade)
				if j==3:
					c.draw_line(pt,pt+axis.rotated(0.95)*13,Color(hue,fade),1)
				prev=pt
		c.draw_line(core-Vector2(68,0),core+Vector2(68,0),Color(WHITE,fade),5*fade)
	burst(c,core,dt/0.79,hue,58)
	burst(c,core,(dt-0.10)/0.48,WHITE,37)
	for i in 21:
		var v:=Vector2(-11+sin(i*13.6)*50,-45-absf(cos(1.76*i))*126)
		var pos:=core+v*dt+Vector2.DOWN*130*dt*dt
		if pos.y<0:
			c.draw_rect(Rect2(pos.round(),Vector2(2+i%4,3)),hue if i%3==0 else tint(role))

func defeated() -> bool:
	return role!=winner and time>=hit_at

func paint_effects(p,c:Node2D) -> void:
	# The same actor transform and boots as walking, even when firing mid-leap.
	var pivot:=83 if p.mode in ["jump","land","fall"] else 84
	var center:=Vector2(pivot,118)
	var flip:=turn*int(signf(c.scale.x))
	c.draw_set_transform(center,0,Vector2(flip,1))
	var core:=Vector2(0,-16 if p.mode=="slide" else -36)
	if defeated():
		finale(c,time-hit_at,core)
		return
	if role!=winner and time>=fire_at:
		var phase:=clampf((time-fire_at)/(hit_at-fire_at),0,1)
		var color:=GOLD if ending==0 else (Color("ff8a34") if ending in [1,3] else CYAN)
		for k in 12:
			var ray:=Vector2.RIGHT.rotated(k*TAU/12+0.17)
			var point:=core+ray*(72-54*phase)*Vector2(1,0.62)
			c.draw_line(point,point+ray*(3+9*phase),Color(color,phase*0.84),1)
	if role!=winner and ending in [1,3] and time>fire_at-0.60:
		var lock:=smoothstep(fire_at-0.60,fire_at,time)
		for k in 4:
			var angle:=k*PI/2+lock*PI
			c.draw_arc(core,46-25*lock,angle,angle+1.02,9,Color(GOLD,lock),1.5)
	if time<0 and p.mode=="idle":
		var notice:=arc(time,draw_start(role)-0.44,draw_start(role)+0.06)
		if notice>0:
			for k in 3:
				var ray:=Vector2.RIGHT.rotated(-1.14+k*0.39)
				var pt:=Vector2(11,-53)+ray*11
				c.draw_line(pt,pt+ray*8*notice,Color(GOLD,notice),2)
		var lock:=arc(time,-0.52,-0.24)
		if lock>0:
			var muzzle:=grip+bore(weapon(role,time)).rotated(kick_angle)
			for axis in [Vector2.RIGHT,Vector2.UP]:
				c.draw_line(muzzle-axis*7*lock,muzzle+axis*7*lock,Color(WHITE,lock),1)
	if dodge>0:
		var flash:=arc(time,evade_time()-0.032,evade_time()+0.16)
		if flash>0:
			c.draw_arc(Vector2(0,-32),24+12*flash,-1.57,1.57,14,Color(WHITE,flash),1.5)
		var old:Vector2=((ghost-p.foot)*Vector2(turn,1)*0.5).limit_length(49)
		for k in 7:
			var origin:=old+Vector2(-15+(k*7)%19,-48+k*6)
			c.draw_line(origin,Vector2(0,-31+k*4),Color(tint(role),dodge*0.85),2)
	var kind:=weapon(role,time)
	if attack=="boost" and role==shooter and staged and time>=trigger and time<stop:
		var age:=time-trigger
		var t:=clampf(age/Brain.PUNCH_DELAY,0,1)
		var pt:Vector2=(pellet.lerp(fist,t)-p.foot)*Vector2(turn,1)*0.5
		if t<1:
			for k in range(-2,3):
				var spark:=pt+Vector2(-absf(k)*3,k*4)*(1-t)
				c.draw_circle(spark,2,GOLD)
			c.draw_circle(pt,3,WHITE)
		else:
			burst(c,pt,(age-Brain.PUNCH_DELAY)/0.24,GOLD,27)
			if age<Brain.PUNCH_DELAY+0.085:
				c.draw_line(pt-Vector2(0,16),pt+Vector2(0,16),WHITE,2)
	if attack=="surf" and airborne_combo:
		paint_surf(p,c,center,flip)
	elif attack=="wallshot" and airborne_combo:
		var age:=time-start
		if age>=Brain.WALL_CONTACT and age<Brain.PUSH_OFF+0.12:
			var wall:Vector2=(wall_point-p.foot)*Vector2(turn,1)*0.5
			var axis:=inward*turn
			var t:=(age-Brain.WALL_CONTACT)/0.21
			var contact:=wall-Vector2(30*axis,29)
			c.draw_line(contact-Vector2(0,22),contact+Vector2(0,22),Color(WHITE,1-t),2)
			for k in 9:
				var ray:=Vector2(axis,0).rotated((k-4)*0.36)
				var pt:=contact+ray*29*t
				c.draw_line(pt,pt+ray*(10-9*t),Color(GOLD if k%2 else tint(role),1-t),1.6)
		if age>=Brain.PUSH_OFF and age<Brain.PUSH_OFF+0.31:
			var fade:=1-(age-Brain.PUSH_OFF)/0.31
			for k in 5:
				var pt:=Vector2(-12*inward*turn,-17-k*6)
				c.draw_line(pt,pt+Vector2(-inward*turn*(28+6*(k%3)),12)*fade,Color(tint(role),fade),1.5)
	elif airborne_combo:
		for k in 5:
			var pt:=Vector2(-20+k*9,-19+(k%3)*6)
			var length:=9+6*sin(time*31+k)
			c.draw_line(pt,pt+Vector2(-3,length),Color(tint(role),0.65),1)
	if time-landed<0.22:
		burst(c,Vector2(0,-4),(time-landed)/0.22,tint(role),18)
	if role!=shooter and response in ["parry","riposte"]:
		var warning:=arc(time,defense_time()-0.24,defense_time())
		if warning>0:
			c.draw_arc(Vector2(28,-39),19-12*warning,-1.4,1.4,14,Color(GOLD,warning),1.5)
	if guard>0 or strike>0:
		var reach:=maxf(guard,strike)
		var point:=Vector2(10+reach*15,-37)
		if p.mode!="idle" and AIM.has(p.mode):
			point=grip
		if guard>0:
			c.draw_arc(point,7+guard*8,-1.25,1.25,12,GOLD,2)
		elif attack in ["punch","launch","boost"]:
			c.draw_line(point-Vector2(14,1),point,Color(WHITE,reach),1)
		else:
			c.draw_arc(Vector2(1,-26),25,-0.6,0.9,16,Color(GOLD,reach),2)
	elif kind!="":
		if role==winner and time>=salute_at:
			var beat:=time-salute_at
			var sweep:=arc(beat,0.21,0.86)
			if sweep>0:
				var axis:=(kick_angle+bore(kind).angle())
				var trail:=axis+(1 if role==0 else -1)*sweep*1.72
				for r in [25,29]:
					c.draw_arc(grip,r,minf(axis,trail),maxf(axis,trail),18,Color(tint(role),sweep*0.8),1)
			var glint:=arc(beat,0.86,1.11)
			if glint>0:
				var end:=grip+bore(kind).rotated(kick_angle)
				for v in [Vector2.RIGHT,Vector2.UP]:
					c.draw_line(end-v*8*glint,end+v*8*glint,Color(GOLD,glint),2)
		if coin_frame<0 and not AIM.has(p.mode):
			gun(c,kind,role,center,flip)
		# The fingers from the current animation frame close over the handle.
		if coin_frame<0 and AIM.has(p.mode):
			var sheet:Texture2D=AIM[p.mode]
			var cols:=sheet.get_width()/64
			var j:int=p.frame%cols
			var hand:Array=GRIPS[p.mode][pitch*cols+j]
			var source:=Vector2(j*64+hand[0]-2,pitch*64+hand[1]-2)
			c.draw_set_transform(Vector2.ZERO)
			c.draw_texture_rect_region(sheet,Rect2(56+hand[0]-2,57+hand[1]-2,5,5),Rect2(source,Vector2(5,5)))
		c.draw_set_transform(center,0,Vector2(flip,1))
		var tip:=grip+bore(kind).rotated(kick_angle)
		var age:=last_shot(role,time)
		c.draw_set_transform(center+tip*Vector2(flip,1),flip*kick_angle,Vector2(flip,1))
		var serial:=floori(age*60) if kind=="rail" else maxi(0,floori((time-trigger)/interval))
		preload("res://src/visuals/flash.gd").draw(c,kind,age,tint(role),serial)
		c.draw_set_transform(center,0,Vector2(flip,1))
	parry_flash(c,time-parried)
	burst(c,Vector2(0,-16 if p.mode=="slide" else -36),(time-explosion)/0.4,GOLD,42)
	if cover>0.1:
		c.draw_line(Vector2(-27,-1),Vector2(27,-1),Color(tint(role),cover),2)
		burst(c,Vector2(5,-1),(time-trigger)/0.29,GOLD,17)
	if time-rebound<0.22:
		burst(c,Vector2(0,-4),(time-rebound)/0.22,CYAN,19)
	for hit in impacts:
		burst(c,shoulder+Vector2(7,0),(time-hit)/0.20,tint(1-role),17)
	if role==winner and ending in [2,4] and time>toss_at and time<fire_at:
		var power:=smoothstep(toss_at,fire_at,time)
		var charge:=grip+bore("rail").rotated(kick_angle)
		c.draw_arc(charge,14-9*power,time*17,time*17+5.3,22,tint(role),1)
		for k in 8:
			var phase:=fmod(time*2.4+k/8.0,1.0)
			var ray:=Vector2.RIGHT.rotated(time*4+k*2.4)
			var pt:=charge+ray*(14-11*phase)
			c.draw_line(pt,pt-ray*3,Color(WHITE,phase*power),1)
		c.draw_circle(charge,6*power,WHITE)
	c.draw_set_transform(Vector2.ZERO)


