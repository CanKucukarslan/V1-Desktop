extends Node2D

# World coordinates are mapped once by the duel canvas.
var pet:Node
var start:=Vector2.ZERO
var target:=Vector2.ZERO
var age:=0.0

var finisher:=false
var intercept:=false
var returned:=false
var ridden:=false
var born:=0.0
var kind:=""
var evaded:=false
var blocked_shot:=false
var hue:=Color.WHITE
var duration:=0.15
var lift:=0.0
var world_start:=Vector2.ZERO
var world_target:=Vector2.ZERO
var pins:Array[Dictionary]=[]
var linger:=0.0
var smoke:PackedVector3Array=[]
const SMOKE_TIME=0.43
const ARC_TIME=0.57

func set_lifetime() -> void:
	if kind=="rocket":
		linger=SMOKE_TIME
	elif kind in ["rail","prism"]:
		linger=ARC_TIME
	elif kind=="shotgun" and not intercept and not evaded:
		linger=0.21


# One glancing nail per burst, or all three when the target takes cover.
func plan_nails(a:Vector2,b:Vector2,area:Rect2i,edges:Array) -> void:
	var side:=signf(b.x-a.x)
	for n in 3:
		if not blocked_shot and not evaded and n!=2:
			continue
		var source:=b+Vector2.RIGHT*(n-1)*13 if blocked_shot else b+(b-a).normalized().orthogonal()*(n-1)*13
		source.x=clampf(source.x,area.position.x+6,area.end.x-6)
		var offset:=side*(38+13*n+fmod(born*117,43))
		var x:=clampf(source.x+offset,area.position.x+6,area.end.x-6)
		if blocked_shot:
			x=source.x
		var point:=Vector2(x,area.end.y)
		var surface:=PackedInt64Array()
		for e in edges:
			if x>=e[5] and x<=e[6] and e[2]>=source.y-2 and e[2]<point.y:
				point.y=e[2]
				surface=e
		var hit:=0.08+0.085*n
		var fall:=clampf(source.distance_to(point)/960,0.07,0.42)
		if blocked_shot and absf(source.y-point.y)<3:
			fall=0
		pins.append({"n":n,"source":source,"point":point,"surface":surface,"hit":hit,"fall":fall,"axis":(source-a).normalized()})
		linger=maxf(linger,hit+fall+1.12-0.25)

func check_pins(edges:Array) -> void:
	for i in range(pins.size()-1,-1,-1):
		var pin:=pins[i]
		var e:PackedInt64Array=pin.surface
		if e.is_empty():
			continue
		var present:=false
		for current in edges:
			if current[0]==e[0] and current[1]==e[1] and current[2]==e[2] and current[3]==e[3] and current[4]==e[4] and current[5]<=pin.point.x and current[6]>=pin.point.x:
				present=true
				break
		if not present:
			pins.remove_at(i)

func paint_pins() -> void:
	for pin in pins:
		var elapsed:float=age-pin.hit
		var since:float=elapsed-pin.fall
		if elapsed<0 or since>=1.12:
			continue
		var u:=clampf(elapsed/maxf(0.001,pin.fall),0,1)
		var end:Vector2=pin.point
		var src:Vector2=pin.source
		var point:=src.lerp(end,u)+Vector2.UP*48*u*(1-u)
		var axis:Vector2=pin.axis if pin.fall==0 else (end-src+Vector2.DOWN*48*(2*u-1)).normalized()
		var fade:=1-smoothstep(0.78,1.12,since)
		if since>=0:
			point=end
			axis=axis.rotated(0.26*sin(since*95)*exp(-since*18))
			draw_line(end-Vector2(6,0),end+Vector2(6,0),Color("171221",fade),3)
			if since<0.15:
				for k in 5:
					var spark:=Vector2.UP.rotated((k-2)*0.63)
					var tip:=end+spark*(4+since*122)
					draw_line(tip,tip+spark*5,Color("ffc645",1-since/0.15),2)
		var cap:=point-axis*16
		var cross:=axis.orthogonal()*4
		draw_line(point,cap,Color("121629",fade),5)
		draw_line(point,cap,Color("cfedff",fade),2)
		draw_line(cap-cross,cap+cross,Color("14152a",fade),5)
		draw_line(cap-cross,cap+cross,Color("ff8446",fade),2)



func launch(a:Vector2,b:Vector2,gun:String,color:Color,life:float) -> void:
	kind=gun
	world_start=a
	world_target=b
	hue=color
	duration=life
	set_lifetime()
	lift=minf(105,a.distance_to(b)*0.20) if kind=="rocket" else 0
	if returned:
		lift*=0.18
	start=a
	target=b

func flight_fraction() -> float:
	var t:=clampf(age/duration,0,1)
	# Only reflected projectiles accelerate. The smoke and sprite use the same curve.
	return t*(0.62+0.38*t) if returned else t

func _process(_dt:float) -> void:
	var p=pet if pet!=null else get_parent()
	if not p.duel.live() or p.concealed:
		hide()
		queue_free()
		return
	if p.paused or p.duel.blocked or p.menu.visible or p.mode=="drag":
		return
	# Keep the glove visible until the impact hold releases the reflected shot.
	if returned:
		visible=p.duel.arena.time!=p.duel.arena.parried or p.duel.arena.freeze<=0
	age=maxf(0,p.duel.elapsed-born)
	if finisher and kind in ["rail","salvo","prism"] and age<=0.25:
		world_target=p.duel.arena.target_core()
		target=world_target
	if kind=="rocket" and age<=duration:
		var t:=flight_fraction()
		if not evaded or t<0.83:
			world_target=p.duel.arena.target_core() if finisher or returned else p.duel.arena.target-Vector2(0,72)
		if evaded:
			var past:=(world_target-world_start).normalized()
			var slip:=smoothstep(0.72,1.0,t)
			target=world_target+slip*(past*136+Vector2.UP*100)
		else:
			target=world_target
		if intercept:
			var side:=1 if p.foot.x>=p.duel.arena.target.x else -1
			target+=Vector2(56*side,-7)
		var point:=world_start.lerp(target,t)+Vector2.UP*4*t*(1-t)*lift
		record_smoke(point)
	elif kind=="counter" and returned:
		target=p.duel.arena.target_core()
	elif kind=="boost":
		target=p.duel.arena.target-Vector2(0,72)
	elif kind=="minigun" and not evaded:
		start=p.duel.arena.current_muzzle
		target=p.duel.arena.target-Vector2(0,0 if blocked_shot else 72)
	if kind=="minigun":
		check_pins(p.windows.edges)
		if age>=duration and pins.is_empty():
			linger=0
	if age>=duration+linger:
		hide()
		queue_free()
	else:
		queue_redraw()

static func rocket_body(c:Node2D,clock:float) -> void:
	for side in [-1,1]:
		c.draw_colored_polygon(PackedVector2Array([Vector2(-15,side*4),Vector2(-19,side*11),Vector2(-7,side*5)]),Color("ff4821"))
	c.draw_rect(Rect2(-15,-7,30,14),Color("100c28"))
	c.draw_rect(Rect2(-13,-5,20,10),Color.WHITE)
	c.draw_rect(Rect2(6,-5,8,10),Color("ff4038"))
	c.draw_line(Vector2(-15,0),Vector2(-32-6*sin(clock*90),0),Color.GOLD,8)
	c.draw_line(Vector2(-15,0),Vector2(-25,0),Color.WHITE,4)
	c.draw_rect(Rect2(-13,-5,19,2),Color("b5cbde"))
	c.draw_rect(Rect2(-10,-5,3,10),Color("495369"))
	c.draw_rect(Rect2(6,-5,7,2),Color("ff9c51"))

func _draw() -> void:
	if returned and age<=0:
		return
	var t:=flight_fraction()
	var dir:=(target-start).normalized()
	if kind=="rocket":
		for puff in smoke:
			var local:=Vector2(puff.x,puff.y)
			var delta:Vector2=(Vector2(puff.x,puff.y)-Vector2(smoke[-1].x,smoke[-1].y)).abs()
			var edge:=1-smoothstep(0.74,1,maxf(delta.x/210,delta.y/150))
			draw_smoke(local,age-puff.z,puff.z*193,edge)
		if age>=duration:
			return
		var point:=start.lerp(target,t)+Vector2.UP*4*t*(1-t)*lift
		var velocity:=(target-start+Vector2.UP*4*(1-2*t)*lift).normalized()
		if returned:
			for side in [-1,1]:
				var wing:Vector2=velocity.orthogonal()*side
				draw_line(point+wing*8,point-velocity*63+wing*14,Color.GOLD,3)
				draw_line(point+wing*12,point-velocity*42+wing*22,Color.WHITE,1.5)
			draw_arc(point,17,velocity.angle()-1.2,velocity.angle()+1.2,18,Color.GOLD,3)
		for k in 10:
			var u:=maxf(0,t-k*minf(0.013,5.0/maxf(1,start.distance_to(target))))
			var plume:=start.lerp(target,u)+Vector2.UP*4*u*(1-u)*lift
			draw_circle(plume,4+k*0.43,Color("ff9521",1-k*0.10))
		var scale_factor:=2.0-smoothstep(0.0,0.32,t) if ridden else 1.0
		draw_set_transform(point,velocity.angle(),Vector2.ONE*scale_factor)
		rocket_body(self,age)
		draw_set_transform(Vector2.ZERO)
		return
	if kind in ["rail","prism"] and age>=0.34:
		afterglow()
		if age>=duration:
			return
	if kind in ["salvo","prism"]:
		special(minf(1,age/0.25),1-smoothstep(0.25,duration,age))
		return
	if kind=="rail":
		# Let the wave reach the opponent on the shared finisher impact tick.
		var front:=minf(1,age/0.25)
		var head:=start.lerp(target,front)
		var fade:=1-smoothstep(0.25,duration,age)
		draw_line(start,head,Color(hue,0.32*fade),27*fade)
		draw_line(start,head,Color(hue,fade),13*fade)
		draw_line(start,head,Color(Color.WHITE,fade),5*fade)
		var normal:=dir.orthogonal()
		for side in [-1,1]:
			var prev:=start
			var steps:=clampi(ceili(start.distance_to(head)/10),1,180)
			for i in range(1,steps+1):
				var q:=start.lerp(head,float(i)/steps)
				var wave:=sin(i*0.57-age*29)*13+sin(i*3.6+age*65)*4
				q+=normal*wave*side*fade
				draw_line(prev,q,Color(hue,fade),2)
				prev=q
		if front<1:
			draw_circle(head,10,Color.WHITE)
	elif kind=="boost":
		var head:=start.lerp(target,t)
		var length:=minf(69,start.distance_to(head))
		var tail:=head-dir*length
		draw_line(tail,head,Color("ff4b19",0.7),14)
		draw_line(tail,head,Color.GOLD,7)
		for side in [-1,1]:
			var wing:Vector2=dir.orthogonal()*side
			draw_line(tail+wing*17,head+wing*5,Color("ff8c1c"),2)
		draw_circle(head,13,Color("ff4720"))
		draw_circle(head,9,Color.GOLD)
		draw_circle(head,6,Color.WHITE)
		draw_arc(head,17,dir.angle()-1.24,dir.angle()+1.24,14,Color.WHITE,2)
	elif kind=="counter":
		# A compact fan leaves the glove instead of lighting the whole path at contact.
		for n in range(-2,3):
			var spread:=dir.orthogonal()*n
			var head:=start.lerp(target,t)+spread*(9*sin(PI*t)+3*t)
			var tail:=head-dir*minf(t*start.distance_to(target),32+46*t)
			draw_line(tail,head,Color("ff931c"),4)
			draw_line(tail.lerp(head,0.25),head,hue,2)
			draw_circle(head,2.5,Color.WHITE)
	elif kind=="shotgun":
		if not intercept and not evaded:
			blast(dir)
		if t>=1:
			return
		var spread:=3.0 if intercept else clampf(start.distance_to(target)*0.042,8,20)
		for n in range(-3,4):
			var end:=target+Vector2.RIGHT*n*7 if blocked_shot else target+dir.orthogonal()*n*spread
			var tail:=start.lerp(end,pow(t,0.6+absf(n)*0.25))
			draw_line(tail,end,Color("ff8129",0.84*(1-t)),4)
			draw_line(tail,end,Color("fff6cd",1-t),1.5)
			var spark:=dir.rotated(n*0.21)
			draw_line(end,end+spark*(8+absi(n)*4)*(1-t),Color.GOLD,3)
	elif kind=="minigun":
		paint_pins()
		# Three successive nails share one burst.
		for n in 3:
			var u:=(age-0.085*n)/0.08
			if u<0 or u>=1:
				continue
			var spread:=Vector2.RIGHT if blocked_shot else dir.orthogonal()
			var b:=target+spread*(n-1)*13
			for pin in pins:
				if pin.n==n:
					b=pin.source
			var head:=start.lerp(b,u)
			var axis:=(b-start).normalized()
			var tail:=head-axis*minf(46,start.distance_to(head))
			draw_line(tail,head,Color("ff662b",0.72),3)
			draw_line(head-axis*11,head,Color("fff6be"),3)
			draw_line(head-axis*7,head,Color.WHITE,1)
	else:
		draw_line(start,target,Color(hue,0.55*(1-t)),6*(1-t))
		draw_line(start,target,Color("fffde4",1-t),2)
		for i in 6:
			var ray:=dir.rotated(i*TAU/6)
			var point:=target+ray*(4+t*24)
			draw_line(point,point+ray*(1-t)*13,Color.GOLD,2)


func special(front:float,fade:float) -> void:
	var axis:=target-start
	if kind=="salvo":
		for k in 5:
			var height:=28.0+k*38
			var tip:=start
			for j in 17:
				var u:=front*(0.62+0.38*j/16)
				var pt:=start.lerp(target,u)+Vector2.UP*4*u*(1-u)*height
				if j%3==0 and front<1:
					draw_smoke(pt,0.25*(front-u)*3,j+k*10,0.50)
				if j>0:
					draw_line(tip,pt,Color("ff5225",fade*j/24),6)
					draw_line(tip,pt,Color("ffdf79",fade*j/16),2)
				tip=pt
			if front<1:
				var velocity:=axis+Vector2.UP*4*(1-2*front)*height
				draw_set_transform(tip,velocity.angle(),Vector2.ONE*0.8)
				rocket_body(self,age)
				draw_set_transform(Vector2.ZERO)
		return
	var normal:=axis.normalized().orthogonal()
	for k in range(-2,3):
		var split:=normal*k*minf(37,axis.length()*0.09)
		var mid:=start+axis*0.5+split
		var head:=start.lerp(mid,2*front) if front<0.5 else mid.lerp(target,2*front-1)
		var path:=PackedVector2Array([start,mid,head] if front>0.5 else [start,head])
		var tint:=Color("aa54ff" if k%2==0 else "36edff",fade)
		draw_polyline(path,Color(tint,0.25*fade),11)
		draw_polyline(path,tint,4)
		draw_polyline(path,Color(Color.WHITE,fade),1)
		draw_circle(head,5*fade,Color(Color.WHITE,fade))
		if front>=0.5:
			draw_arc(mid,9,0,TAU,4,tint,2)

# Sample the actual path, including changes of direction during an evade.
func record_smoke(point:Vector2) -> void:
	if smoke.is_empty():
		smoke.append(Vector3(world_start.x,world_start.y,0))
	var prev:=smoke[-1]
	var a:=Vector2(prev.x,prev.y)
	var steps:=mini(24,floori(a.distance_to(point)/6))
	for k in steps:
		var u:=float(k+1)/steps
		var at:=a.lerp(point,u)
		smoke.append(Vector3(at.x,at.y,lerpf(prev.z,age,u)))
	if smoke.size()>48:
		smoke=smoke.slice(-48)

func draw_smoke(at:Vector2,seconds:float,seed_value:float,alpha:float) -> void:
	if seconds>=SMOKE_TIME or alpha<=0:
		return
	var u:=clampf(seconds/SMOKE_TIME,0,1)
	var center:=(at+Vector2(sin(seed_value)*7,cos(seed_value)*8-24*u)*u).round()
	var radius:=roundf(6+u*(10+3*sin(seed_value)))
	var fade:=alpha*(1-smoothstep(0.08,1,u))
	draw_circle(center,radius,Color("534858",0.59*fade))
	draw_circle(center-Vector2(1,radius*0.3),radius*0.79,Color("c7bfaf",0.56*fade))
	if u<0.26:
		draw_circle(center,3,Color("ffad4b",fade*(1-u/0.26)))

func afterglow() -> void:
	var phase:=smoothstep(0.34,duration+ARC_TIME,age)
	var fade:=smoothstep(0.34,0.55,age)*(1-phase)
	var normal:=(target-start).normalized().orthogonal()
	var pieces:=clampi(ceili(start.distance_to(target)/72),4,48)
	var tick:=floori(age*16)
	for i in pieces:
		var power:=fade*(0.76+0.24*sin(i*7.5+tick))
		if phase>0.55+0.45*absf(sin(i*13.1)):
			continue
		var arc:=PackedVector2Array()
		for j in 8:
			var u:=(i+j/7.0)/pieces
			var width:=sin(PI*j/7.0)
			var offset:=width*(sin(j*4.6+i*7+tick)*10+sin(i*5.1)*15*phase)
			if kind=="prism":
				offset+=(i%5-2)*minf(37,start.distance_to(target)*0.09)*(1-absf(2*u-1))*(1-phase)
			arc.append(start.lerp(target,u)+normal*offset)
		var tint:=Color("b371ff") if kind=="prism" else hue
		draw_polyline(arc,Color(tint,0.32*power),7)
		draw_polyline(arc,Color(tint,power),3)
		draw_polyline(arc,Color("eaffff",power),1)
		var fork:=arc[3]+normal*sin(i*9+tick)*18
		draw_line(arc[3],fork,Color("87efff",power),1)

# Only a solid hit ignites the pellet cloud. Cover sheds sparks back upwards.
func blast(dir:Vector2) -> void:
	var u:=clampf(age/0.37,0,1)
	var fade:=1-u
	var reach:=1-fade*fade
	var normal:=Vector2.UP if blocked_shot else dir
	for k in 11:
		var ray:=normal.rotated((k-5)*(0.26 if blocked_shot else 0.43))
		var pt:=target+ray*reach*(42+13*(k%3))+Vector2.DOWN*21*u*u
		draw_line(pt,pt+ray*fade*13,Color("ff8727",fade),3)
		draw_line(pt,pt+ray*fade*9,Color("fff6bd",fade),1)
	if blocked_shot:
		for k in range(-3,4):
			var dust:=target+Vector2(k*(8+reach*5),-reach*(12+abs(k)%2*8))
			draw_circle(dust,5+7*u,Color("e7cfaf",fade*0.57))
		return
	for k in 7:
		var ray:=normal.rotated(k*TAU/7)
		var center:=target+ray*(8+reach*(19+k%3*5))+Vector2.UP*19*u*u
		var size_px:=(9+k%3*3)*fade
		draw_circle(center,size_px+4,Color("735464",fade*0.52))
		if u<0.56:
			draw_circle(center,size_px,Color("ff4d19",1-u/0.56))
			draw_circle(center-ray*4,size_px*0.66,Color("ffbc37",1-u/0.56))
	if u<0.43:
		var heat:=1-u/0.43
		draw_circle(target,18*heat,Color("fff6cd",heat))
		draw_arc(target,16+reach*55,0,TAU,26,Color("ffcb60",heat),3)

func include_path(layer,cloud:PackedVector2Array) -> void:
	var pad:=48.0
	if kind=="prism":
		pad=128
	elif kind=="shotgun":
		pad=104
	elif kind=="rocket":
		pad=80
	layer.include_point(cloud,start,pad)
	layer.include_point(cloud,target,pad)
	if kind in ["rocket","salvo"]:
		var rise:=180.0 if kind=="salvo" else lift
		layer.include_point(cloud,start+Vector2.UP*rise,pad)
		layer.include_point(cloud,target+Vector2.UP*rise,pad)
		for puff in smoke:
			layer.include_point(cloud,Vector2(puff.x,puff.y),56)
	for pin in pins:
		layer.include_point(cloud,pin.source,40)
		layer.include_point(cloud,pin.point,40)
