extends Node2D
const Caps=preload("res://src/visuals/shoulders.gd")
const Jaw=preload("res://src/visuals/jaw.gd")

const Coin = preload("res://src/combat/coin.gd")
var duel:=preload("res://src/combat/duel.gd").new()
var holiday:=preload("res://src/pet/holiday.gd").new()
var tricks:=preload("res://src/pet/tricks.gd").new()
var fishing:=preload("res://src/pet/angling.gd").new()
var concealed:=false
var manual_hide:=false
var screen_poll:=0.0
var floor_offset:=0.0
var areas:Array[Rect2i]=[]
var crossing_from:=Vector2.ZERO
var crossing_to:=Vector2.ZERO
var destination:=Rect2i()
var crossing_duration:=0.0
var crossing_time:=0.0
var personality:=preload("res://src/pet/personality.gd").new()
const BACK=preload("res://art/bashful.png")
const PERIOD = {"pounce":55,"hang":55,"dance":60,"balance":60,"peek":65,"fish":85,"wall":40,"dash":36,"inspect":65,"chase":50,"climb":65,"angry":50,"slide":50,"sit_down":70,"stand_up":60,"idle":180,"walk":100,"run":50,"jump":50,"drag":70,"fall":60,"land":60,"dizzy":75,"sit":100,"doze":120,"sleep":150,"wake":75,"coin":50}
const SITTING = ["fish","sit","doze","sleep","wake"]
# Distance from the standing sprite origin to the hip-supported seated pose.
const HEIGHTS = {
	"sit_down":[0,1,3,6,10,14,18,21,22],
	"stand_up":[22,22,21,18,13,8,4,1,0,0]
}
# Match the closest wake pose when an interaction interrupts falling asleep.
const WAKE_FROM_DOZE := [12,12,9,9,9,5,4,4,4,1,1,0]
const PROFILE := ["run","chase","dash","wall"]
const FRONT := ["idle","walk","stand_up","balance","peek"]
const TURN_MS := 45
var turn_poses:Array[String]=[]
var drag_offset:=Vector2.ZERO
var pending := ""
const ZOOM := 2
var sheets:Dictionary[String,Texture2D]
var mode := "idle"
var frame := 0
var limit := 0
var elapsed := 0.0
var facing := 1
var foot := Vector2.ZERO
var speed_y := 0.0
var bounds := Rect2i(0,0,1280,720)
var shot:Coin
const PetMenu = preload("res://src/desktop/pet_menu.gd")
var menu:PetMenu
var tray:StatusIndicator
var releases:HTTPRequest
var headless := false
var paused := false
var actor := Node2D.new()
var windows := preload("res://src/desktop/edges.gd").new()
var seat := PackedInt64Array()
var origin := Vector2.ZERO
var flight := 0.0
var ascent := 0.0
var descent := 0.0
var gravity := 0.0
var cooldown := 1.3
var scan := 0.0
var first_window := true
var flying := false
var dropped := false
var settling := 0.0
var settle_from := Vector2.ZERO
const TRAVEL := ["walk","run","slide"]
const SLIDE_SPEED := [280,320,390,480,520,520,510,485,440,400,330,250,175,100,50,0]
var rested := false
var slide_scale := 1.0
var last_transform := Vector2i.ZERO
var last_position := Vector2i.MAX
var taskbar_shift := 0
const BODIES = {
 "idle":preload("res://art/idle_body.png"),
 "sit":preload("res://art/sit_body.png"),
 "walk":preload("res://art/walk_body.png")
}
const HEAD = preload("res://art/look.png")
var pitch := 0.0
const LOOK_SECONDS := 4.0
var look_pending := false
var look_left := 0.0
var gaze := Vector2i(1,0)
var samples:Array[Vector3] = []
var sample_epoch := 0
var tossed := false
var velocity := Vector2.ZERO
var hops := 0
var spin_time := 0.0
var spin_duration := 0.0
var turns := 0
const TUCK=preload("res://art/tuck.png")
const Beam=preload("res://src/visuals/beam.gd")
var throw_times:Array[float]=[]
var active_time:=0.0
var cursor_target:=Vector2.ZERO
var muzzle:=Vector2.ZERO
const FIRE=19

func note_throw() -> void:
	while not throw_times.is_empty() and active_time-throw_times[0]>12.0:
		throw_times.pop_front()
	throw_times.append(active_time)
	if throw_times.size()>3:
		throw_times.pop_front()

func aim(point:Vector2) -> void:
	cursor_target=point
	if absf(point.x-foot.x)>5:
		facing=1 if point.x<foot.x else -1
	var hand:=Vector2(89,78)
	var tip:=hand+Vector2(-19,-5).rotated(gun_angle(hand))
	muzzle=foot+(tip-Vector2(100,118))*Vector2(facing,1)*ZOOM

func gun_angle(hand:Vector2) -> float:
	var local:=Vector2(100,118)+(cursor_target-foot)*Vector2(facing,1)/ZOOM
	return (hand-local).angle()-asin(5/maxf(6,hand.distance_to(local)))

func fire() -> void:
	if headless:
		return
	var beam:=Beam.new()
	beam.setup(muzzle,cursor_target)
	add_child(beam)
	beam.show()

func paint_angry() -> void:
	var dt:=frame-FIRE
	var i:=clampi(frame-4,0,14)
	if dt>0:
		i=16 if dt<4 else mini(26,14+dt)
	var m:Array=Coin.DATA[i]
	actor.draw_texture_rect_region(Coin.POSES,Rect2(56,25,96,96),Rect2((i%9)*96,floori(i/9.0)*96,96,96))
	Caps.paint(actor,Coin.POSES,i,25)
	Jaw.pose(actor,i)
	holiday.dress(actor,"poses",i,25)
	if frame<16:
		var pos:=Vector2(114,46+(frame%4)/2)
		for x in [-1,1]:
			for y in [-1,1]:
				var corner:=pos+Vector2(5*x,5*y)
				actor.draw_line(corner,corner-Vector2(x*4,0),Color("ff383c"),2)
				actor.draw_line(corner,corner-Vector2(0,y*4),Color("ff383c"),2)
	if i>=6 and i<=24:
		var hand:=Vector2(56+m[0],25+m[1])
		var rot:=lerp_angle(deg_to_rad(m[2]),gun_angle(hand),smoothstep(6,14,i)*(1-smoothstep(3,9,dt)))
		if dt>0 and dt<4:
			rot+=0.12*(4-dt)
		actor.draw_set_transform(hand,rot)
		actor.draw_texture(Coin.GUN,Vector2(-19,-10))
		if dt in [0,1]:
			for k in 6:
				var tip:=Vector2(-19,-5)
				actor.draw_line(tip,tip+Vector2.LEFT.rotated(k*PI/3)*(8-3*dt),Color("ffe179"),2)
		actor.draw_set_transform(Vector2.ZERO)

var dizzy_on_landing := false
const THROW_G := 1900.0
const FLOOR_REBOUND := 0.42
const CEILING_REBOUND := 0.6

# Predict the first landing, including any collision with the ceiling.
func plan_spin() -> void:
	var vy:=velocity.y
	var height:=maxf(0,bounds.end.y-foot.y)
	var room:=maxf(0,foot.y-bounds.position.y-windows.headroom)
	spin_time=0
	spin_duration=0
	if vy<0 and vy*vy>2*THROW_G*room:
		var impact:=sqrt(vy*vy-2*THROW_G*room)
		spin_duration=(-vy-impact)/THROW_G
		vy=impact*CEILING_REBOUND
		height+=room
	var down:=sqrt(vy*vy+2*THROW_G*height)
	spin_duration+=(down-vy)/THROW_G
	# If released close to the floor, use the first rebound to finish the flip.
	if spin_duration<0.48 and down>=360:
		spin_duration+=2*down*FLOOR_REBOUND/THROW_G
	turns=-facing

func flip_progress() -> float:
	return clampf(spin_time/maxf(0.01,spin_duration),0,1)

func spin_angle() -> float:
	var t:=flip_progress()
	return TAU*turns*(smoothstep(0.06,0.94,t)-0.025*sin(TAU*t))

func tuck_frame() -> int:
	var t:=flip_progress()
	if t>=1:
		return roundi(3*clampf(absf(velocity.y)/800,0,1))
	return roundi(8*smoothstep(0,0.28,t)*(1-smoothstep(0.68,0.97,t)))

func update_attention(dt:float) -> void:
	# Start the brief look only after landing, dizziness or retaliation ends.
	if look_pending and mode in BODIES:
		look_pending=false
		look_left=LOOK_SECONDS
		gaze=Vector2i(facing,0)
		pitch=0
		actor.queue_redraw()
	elif look_left>0:
		look_left=maxf(0,look_left-dt)
		if look_left==0:
			gaze=Vector2i(facing,0)
			pitch=0
			actor.queue_redraw()
	if look_left>0 and mode in BODIES and not headless:
		track_cursor(DisplayServer.mouse_get_position(),dt)

func track_cursor(mouse:Vector2,dt:float) -> void:
	var shift:=taskbar_shift if mode=="sit" else 0
	var delta:=mouse-(foot+Vector2(0,-98+offset_y()*ZOOM-shift))
	var side:=gaze.x if absf(delta.x)<10 else (-1 if delta.x>0 else 1)
	var target:=clampf(21+rad_to_deg(atan2(-delta.y,maxf(12,absf(delta.x)))),-35,65)
	pitch=lerpf(pitch,target,1-exp(-13*dt))
	var pose:=Vector2i(side,roundi(pitch/5))
	if gaze!=pose:
		gaze=pose
		actor.queue_redraw()

func paint_head(j:int,top:int,tilt:int=gaze.y) -> void:
	var center:=Vector2(83,top+12)
	var glow:=0
	match mode:
		"idle":
			center.x-=int(j in [4,5])
			center.y+=[0,0,-1,-2,-2,0,1,1][j]
			glow=[0,1,2,2,1,0,3,3][j]
		"sit":
			center+=Vector2(1+round(0.75*sin(j*PI/8)),round(0.75*cos(j*PI/8-0.5)))
			glow=[0,1,2,2,1,0,0,0][j/2]
		"walk":
			center+=Vector2(-1,[0,1,2,1,0,-1][j%6])
	var joint:=Vector2(84,top+18)
	if personality.listening and mode in ["idle","sit"] and look_left<=0 and not duel.live():
		# Rotate around the neck socket instead of compressing the neck.
		tilt=-personality.nod
		center=joint+Vector2(-1 if mode=="idle" else 0,-6).rotated(deg_to_rad(tilt*5)).round()
	actor.draw_line(joint,center,Color("0b092c"),5)
	actor.draw_line(joint,center,Color("302b44"),3)
	actor.draw_set_transform(center,0,Vector2(gaze.x*facing if look_left>0 and not duel.live() else 1,1))
	actor.draw_texture_rect_region(HEAD,Rect2(-16,-16,32,32),Rect2((7+tilt)*32,glow*32,32,32))
	Jaw.head(actor,tilt)
	holiday.hat(actor,Vector2(0,-4))
	actor.draw_set_transform(Vector2.ZERO)

# Sample the global pointer, independent of the hand-to-boot offset.
func sample_mouse(pos:Vector2,now:int) -> void:
	if samples.is_empty():
		sample_epoch=now
	now-=sample_epoch
	while not samples.is_empty() and now-samples[0].z>110:
		samples.pop_front()
	samples.append(Vector3(pos.x,pos.y,now))

func release_drag() -> void:
	look_pending=true
	tricks.chase_until=active_time+15
	velocity=Vector2.ZERO
	if samples.size()>1:
		var span:Vector3=samples.back()-samples.front()
		if span.z>=24:
			velocity=Vector2(span.x,span.y)*1000.0/span.z
	samples.clear()
	if velocity.length()<720:
		drop_at(foot)
		return
	note_throw()
	tricks.parry_ready=not headless and randf()<0.12
	tossed=true
	hops=0
	velocity=(velocity*1.28).limit_length(2700)
	# Give a low horizontal flick enough clearance to travel along the taskbar.
	if foot.y>=bounds.end.y-32 and absf(velocity.y)<360:
		velocity.y=-540
	speed_y=0
	if absf(velocity.x)>20:
		facing=-1 if velocity.x>0 else 1
	foot.y=clampf(foot.y,bounds.position.y+windows.headroom,bounds.end.y)
	plan_spin()
	change("fall")
	bounce(0)

func bounce(dt:float) -> void:
	var steps:=maxi(1,ceili(dt*120))
	var h:=dt/steps
	var left:=bounds.position.x+64
	var right:=bounds.end.x-64
	var ceiling:=bounds.position.y+windows.headroom
	for i in steps:
		spin_time+=h
		foot+=velocity*h
		foot.y+=0.5*THROW_G*h*h
		velocity.y+=THROW_G*h
		if foot.x<=left or foot.x>=right:
			if (foot.x<=left and velocity.x<0) or (foot.x>=right and velocity.x>0):
				velocity.x*=-0.76
			foot.x=clampf(foot.x,left,right)
		if foot.y<=ceiling:
			foot.y=ceiling
			velocity.y=absf(velocity.y)*CEILING_REBOUND
		if foot.y>=bounds.end.y:
			foot.y=bounds.end.y
			if velocity.y>=0:
				if hops>=2 or velocity.y<360:
					tossed=false
					dizzy_on_landing=true
					facing=-1 if velocity.x>0 else 1
					velocity=Vector2.ZERO
					change("land")
					return
				hops+=1
				velocity.y*=-FLOOR_REBOUND
				velocity.x*=0.77



# Let the OS reuse the last frame between sprite changes, even when the
# native window is travelling. Input and edge detection still run.
func update_budget() -> void:
	if headless:
		return
	var rate := 60
	if concealed:
		rate=6
	elif menu.visible:
		rate=60
	elif paused:
		rate=15
	elif duel.live():
		rate=60
	elif mode in ["idle","sleep","sit","dizzy","fish"]:
		rate=20
	elif mode in ["doze","wake","coin","land"]:
		rate=40
	Engine.max_fps=rate
	OS.low_processor_usage_mode_sleep_usec=roundi(990000.0/rate)


func _ready() -> void:
	$Preview.hide()
	holiday.load_card()
	holiday.load_setting()
	windows.headroom=144 if holiday.enabled else 120
	headless=DisplayServer.get_name()=="headless"
	for key:String in PERIOD:
		if key in tricks.CLIPS:
			sheets[key]=load("res://art/"+tricks.CLIPS[key]+".png")
			continue
		if key=="angry":
			continue
		if key=="dizzy":
			sheets[key]=BODIES["idle"]
		elif key!="coin":
			sheets[key]=load("res://art/"+key+".png")
	add_child(actor)
	actor.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	actor.draw.connect(paint)
	if not headless:
		get_viewport().disable_3d=true
		OS.low_processor_usage_mode=true
		
		
		windows.start()
		get_window().transparent=true
		get_viewport().transparent_bg=true
		get_window().always_on_top=true
		get_window().borderless=true
		bounds=DisplayServer.screen_get_usable_rect()
		get_window().mouse_entered.connect(_hover)
		get_window().gui_embed_subwindows=false
		menu=PetMenu.new()
		add_child(menu)


		menu.set_item_checked(menu.get_item_index(2),holiday.enabled)
		var launch_status:=windows.startup("check")
		menu.set_item_disabled(menu.get_item_index(3),launch_status not in [0,1])
		menu.set_item_checked(menu.get_item_index(3),launch_status==0)
		menu.id_pressed.connect(action)
		menu.visibility_changed.connect(update_budget)
	foot=Vector2(bounds.position.x+bounds.size.x*0.65,bounds.end.y)
	change("idle")
	move_pet()
	duel.start(self)
	if not headless and OS.get_name()=="Windows" and not OS.has_feature("editor"):
		tray=StatusIndicator.new()
		tray.visible=false
		tray.icon=preload("res://art/v1.png")
		tray.tooltip="V1 Desktop"
		tray.pressed.connect(tray_pressed)
		add_child(tray)
		sync_tray()
		releases=preload("res://src/desktop/releases.gd").new()
		add_child(releases)
		releases.begin(self)
	elif menu:
		menu.set_item_disabled(menu.get_item_index(5),true)

func sync_tray() -> void:
	# Only the instance accepting challengers owns the notification icon.
	var owner_active:=duel.listener.is_listening() or duel.phase=="off"
	if tray.visible!=owner_active:
		tray.visible=owner_active

func tray_pressed(button:int,point:Vector2) -> void:
	if button in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT] and not menu.visible:
		menu.show_at(Vector2i(point))

func _hover() -> void:
	if concealed:
		return
	if mode=="sleep" and not paused:
		change("wake")

# Reuse the planted poses from the original atlases. Only the drawing changes,
# so movement, takeoff, input and attack timing keep their original clocks.
func prepare_turn(next:String) -> void:
	turn_poses.clear()
	if tossed:
		return
	if mode in FRONT and next in PROFILE:
		turn_poses.assign(["sit_down","jump","slide"])
	elif mode in FRONT and next=="jump":
		turn_poses.append("sit_down")
	elif mode in PROFILE and next in ["idle","walk","pounce","balance"]:
		turn_poses.assign(["slide","jump","sit_down"])
	elif mode=="slide" and frame<15 and next=="idle":
		turn_poses.assign(["jump","sit_down"])
	elif mode=="land" and next in ["idle","sit_down","dizzy","angry"]:
		turn_poses.append("sit_down")

func turn_clip() -> String:
	if not turn_poses.is_empty():
		var index:=floori((frame*float(PERIOD[mode])+elapsed)/TURN_MS)
		if index<turn_poses.size():
			return turn_poses[index]
	return ""

func paint_turn(clip:String) -> void:
	var j:=1 if clip=="sit_down" else 0
	var tex:=sheets[clip]
	actor.draw_set_transform(Vector2(sprite_pivot(mode)-sprite_pivot(clip),0))
	actor.draw_texture_rect_region(tex,Rect2(56,57,64,64),Rect2(j*64,0,64,64))
	Caps.paint(actor,tex,j,57)
	Jaw.frame(actor,clip,j,57)
	holiday.dress(actor,clip,j,57)
	actor.draw_set_transform(Vector2.ZERO)

func change(next:String) -> void:
	prepare_turn(next)
	var start_frame:int=WAKE_FROM_DOZE[frame] if mode=="doze" and next=="wake" and frame<WAKE_FROM_DOZE.size() else 0
	tricks.reset_strokes()
	personality.listening=false
	mode=next
	if mode in ["jump","run","dash","wall"]:
		personality.effort+=1
	if mode=="sleep":
		personality.dreaming=randf()<0.45
		personality.effort=0
	frame=start_frame
	elapsed=0
	if mode=="angry":
		limit=34
		if not headless:
			aim(DisplayServer.mouse_get_position())
	elif mode=="miss" or mode=="coin":
		shot=Coin.new(mode=="miss" or randi_range(1,10)==1)
		mode="coin"
		limit=shot.length
	else:
		limit=tricks.LIMITS.get(mode,sheets[mode].get_width()/64)
		if mode in ["walk","run"] and not seat.is_empty():
			var lane:=travel_lane()
			if lane.y-lane.x<64:
				change("idle")
				return
			if mode=="walk" or forward_room(lane)<65:
				facing=1 if foot.x>(lane.x+lane.y)*0.5 else -1
		match mode:
			"idle":limit=randi_range(12,33)
			"walk":limit=randi_range(24,54)
			"run":limit=randi_range(20,42)
			"dizzy":limit=32
			"fish":limit=85
			"sit":limit=48
			"sleep":limit=96
			"drag","fall":limit=2147483647
			"jump":
				var room:=mini(180,bounds.size.y-windows.headroom-10)
				speed_y=-sqrt(2.0*1800.0*maxi(10,room))
	if not headless:
		update_budget()
		if mode in HEIGHTS or mode in SITTING:
			var screen:=DisplayServer.get_screen_from_rect(bounds)
			if screen<0:
				screen=get_window().current_screen
			taskbar_shift=leg_clearance(DisplayServer.screen_get_position(screen).y+DisplayServer.screen_get_size(screen).y,roundi(foot.y))
		refresh_hit_area()
	actor.queue_redraw()

# Hanging boots reach 34 px below the lip. Reserve a small margin for bobbing.
static func leg_clearance(screen_bottom:int,lip:int) -> int:
	return clampi(40-(screen_bottom-lip),0,40)

# On Windows the input polygon also clips the rendered window. Bounds below
# include both facing directions and the effects that can start mid-animation.
func visible_region() -> Rect2:
	var r:=Rect2(104,96,144,148)
	if holiday.enabled:
		r=r.grow_individual(0,4,0,0)
	match mode:
		"coin":
			r=Rect2(0,0,360,292)
		"sit","doze","wake","sit_down","stand_up":
			r=Rect2(104,90 if mode in HEIGHTS else 126,144,194 if mode in HEIGHTS else 158)
		"sleep":
			r=Rect2(78,94,196,190)
		"slide","dash","balance","peek","land":
			r=Rect2(48,68,256,188)
		"fall":
			r=Rect2(76,56,200,218) if tossed else Rect2(100,56,152,190)
		"fish":
			r=Rect2(28,78,296,210)
		"pounce","hang","dance","inspect","angry","dizzy":
			r=Rect2(84,64,184,182)
	if tricks.affection>0:
		r=r.expand(Vector2(104,66))
	if tricks.message>0:
		r=r.merge(Rect2(4,22,344,140))
	if duel.live():
		r=r.merge(Rect2(4,0,352,366))
	return r

func refresh_hit_area() -> void:
	if not headless:
		var r:=Rect2(-8,-8,2,2) if concealed else visible_region()
		get_window().mouse_passthrough_polygon=PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])

func offset_y() -> int:
	if mode in HEIGHTS:
		return HEIGHTS[mode][frame]
	return 22 if mode in SITTING else 0

func can_sit() -> bool:
	if not seat.is_empty():
		return windows.supports(seat) and absf(foot.y-seat[2])<=1
	if not windows.on_taskbar(foot,bounds):
		return false
	if headless:
		return true
	# Auto-hide may leave a one-pixel activation strip at the screen bottom.
	var screen:=DisplayServer.get_screen_from_rect(bounds)
	return screen>=0 and DisplayServer.screen_get_position(screen).y+DisplayServer.screen_get_size(screen).y-foot.y>=30

func check_rest_support() -> void:
	if not seat.is_empty() or mode not in ["sit_down","sit","doze","sleep"] or can_sit():
		return
	personality.resting=false
	request("idle")

func request(next:String) -> void:
	if next in ["sit","doze","sleep"] and mode not in SITTING and not can_sit():
		personality.resting=false
		if mode=="idle":
			change("idle")
		return
	if mode in HEIGHTS:
		pending=next
		return
	if next=="wake" and mode in SITTING:
		pending=""
		change("wake")
	elif mode in ["sleep","doze","wake"] and next!="doze":
		pending=next
		if mode!="wake":
			change("wake")
	elif mode in SITTING and next not in SITTING:
		pending=next
		change("stand_up")
	elif next in SITTING and mode not in SITTING:
		pending=next
		change("sit_down")
	elif next=="drop":
		release_seat()
	elif next=="leap":
		if not launch():
			change("jump")
	elif not seat.is_empty() and next=="jump":
		release_seat()
	else:
		change(next)

var previous_window:=-1
var fall_ignore:=-1

func launch() -> bool:
	if not seat.is_empty() or mode in ["jump","fall","drag","land"]:
		return false
	fishing.fished=false
	rested=false
	seat = windows.target(bounds,foot,previous_window)
	if seat.is_empty():
		return false
	return launch_to(seat)

func launch_to(edge:PackedInt64Array) -> bool:
	seat=edge
	origin = foot
	var rise := origin.y-seat[2]
	var clearance := clampf(seat[2]-bounds.position.y-windows.headroom,12,86)
	clearance=maxf(clearance,36-rise)
	gravity = clampf((rise+clearance)*3.1,2100,5400)
	ascent = sqrt(2.0*(rise+clearance)/gravity)
	descent = sqrt(2.0*clearance/gravity)
	if not duel.live():
		previous_window=seat[0]
		# Slow long crossings without changing the height of the arc.
		var stretch:=maxf(1,absf(origin.x-seat[5])/(1050*(ascent+descent)))
		ascent*=stretch
		descent*=stretch
		gravity/=stretch*stretch
	flight = 0
	flying = true
	facing = 1 if seat[5]<foot.x else -1
	first_window = false
	change("jump")
	return true

func fly(dt:float) -> void:
	if frame<4:
		return
	flight += dt
	var duration := ascent+descent
	var t := clampf(flight/duration,0,1)
	foot.x = lerpf(origin.x,seat[5],t)
	foot.y = origin.y + gravity*flight*(flight*0.5-ascent)
	frame = clampi(4+floori(t*10.0),4,13)
	actor.queue_redraw()
	if t>=1:
		flying=false
		foot=Vector2(seat[5],seat[2])
		speed_y=0
		change("land")

func drop_at(point:Vector2) -> void:
	fall_ignore=-1
	foot=point
	speed_y=0
	dropped=true
	change("fall")
	var edge:=windows.landing(bounds,foot,foot.y,true)
	if not edge.is_empty():
		place_on(edge)

func catch_edge(edge:PackedInt64Array,unstable:bool=false) -> void:
	fishing.fished=false
	settle_from=foot
	seat=edge
	rested=false
	first_window=false
	settling=0
	flying=false
	dropped=false
	pending=""
	speed_y=0
	tricks.slip=unstable and randf()<0.22
	change("hang")

func hang_step() -> void:
	var t:=frame+elapsed/55.0
	var lip:=Vector2(seat[5],seat[2])
	foot=settle_from.lerp(lip+Vector2(0,102),smoothstep(0,5,t))
	if tricks.slip and frame>=19:
		lost_support()
		speed_y=95

func lost_support() -> void:
	# Only catch a reachable lip of the same window. A second move breaks the grip.
	if mode in ["sit","idle","walk","run","slide"] and not seat.is_empty():
		for e in windows.edges:
			if e[0]!=seat[0] or abs(e[2]-foot.y)>48 or e[2]+108>bounds.end.y:
				continue
			var left:=maxi(e[5]+54,bounds.position.x+64)
			var right:=mini(e[6]-54,bounds.end.x-64)
			if left>right or e[2]<bounds.position.y+maxi(126,windows.headroom):
				continue
			var x:=clampi(roundi(foot.x),left,right)
			if absf(x-foot.x)>48 or abs(e[1]-seat[1])>96:
				continue
			foot.y+=support_offset()
			catch_edge(PackedInt64Array([e[0],e[1],e[2],e[3],e[4],x]),true)
			return
	# A vanished ledge can expose another window below. Do not grab
	# the moving window again during this fall.
	fall_ignore=seat[0] if not seat.is_empty() else -1
	release_seat()
	dropped=true

func climb_step() -> void:
	var lip:=Vector2(seat[5],seat[2])
	var t:=frame+elapsed/65.0
	var hang:=lip+Vector2(0,102)
	if t<3:
		foot=settle_from.lerp(hang,smoothstep(0,3,t))
	elif t<12:
		foot=hang.lerp(lip+Vector2(0,36),clampf((t-4)/8,0,1))
	else:
		foot=lip+Vector2(0,36*(1-smoothstep(12,17,t)))

func place_on(edge:PackedInt64Array) -> void:
	tricks.slamming=false
	if foot.y-edge[2]>=90 and edge[2]+108<=bounds.end.y:
		catch_edge(edge)
		return
	fishing.fished=false
	rested=false
	seat=edge
	first_window=false
	dropped=false
	speed_y=0
	settle_from=foot
	settling=0.14
	settle(0.0)

func settle(dt:float) -> void:
	var target:=Vector2(seat[5],seat[2])
	settling=maxf(0,settling-dt)
	foot=settle_from.lerp(target,smoothstep(0.0,1.0,1.0-settling/0.14))
	if settling<=0 or settle_from.distance_to(target)<2:
		settling=0
		foot=target
		change("land")

func support_offset() -> int:
	var height:=offset_y()
	return height*ZOOM-roundi(taskbar_shift*height/22.0)

func release_seat() -> void:
	settling=0
	dropped=false
	pending=""
	foot.y+=support_offset()
	seat.clear()
	flying=false
	speed_y=0
	cooldown=10.0
	change("fall")

func action(id:int) -> void:
	match id:
		0:
			paused=not paused
			update_budget()
			if menu:
				menu.sync(paused)
		1:
			get_tree().quit()
		5:
			if releases:
				releases.check(true)
		4:
			manual_hide=not manual_hide
			menu.set_item_checked(menu.get_item_index(4),manual_hide)
			sync_game_visibility()
		3:
			var item:=menu.get_item_index(3)
			var enable:=not menu.is_item_checked(item)
			if windows.startup("on" if enable else "off")==0:
				menu.set_item_checked(item,enable)
			else:
				OS.alert("Başlangıç kısayolu değiştirilemedi.","V1 Desktop")
		2:
			holiday.enabled=not holiday.enabled
			windows.headroom=144 if holiday.enabled else 120
			if menu:
				menu.set_item_checked(menu.get_item_index(2),holiday.enabled)
				holiday.save_setting()
			if not holiday.enabled:
				tricks.message=0
			refresh_hit_area()
			actor.queue_redraw()

func pet_at(point:Vector2) -> void:
	var head:=Vector2(176-4*facing,140+offset_y()*ZOOM)
	if Rect2(head-Vector2(38,30),Vector2(76,60)).has_point(point):
		tricks.stroke_at(self,point,active_time)

func _input(event:InputEvent) -> void:
	if concealed:
		return
	if duel.live() and duel.arena.defeated():
		return
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()
	if event is InputEventMouseMotion and not duel.live() and not paused and not concealed and mode in ["idle","sit"] and (headless or not menu.visible):
		pet_at(event.position)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_RIGHT:
			menu.show_at(DisplayServer.mouse_get_position())

		elif event.button_index==MOUSE_BUTTON_MIDDLE and not paused:
			if not event.shift_pressed:
				action(2)
		elif event.button_index==MOUSE_BUTTON_LEFT and not paused:
			drag_offset=foot-Vector2(DisplayServer.mouse_get_position())
			drag_offset.y+=support_offset()
			pending=""
			seat.clear()
			settling=0
			dropped=false
			flying=false
			cooldown=7
			tossed=false
			dizzy_on_landing=false
			crossing_duration=0
			tricks.slamming=false
			tricks.affection=0
			tricks.invite=false
			tricks.message=0
			tricks.flash=0
			tricks.reset_strokes()
			personality.resting=false
			personality.shy=0
			samples.clear()
			sample_mouse(DisplayServer.mouse_get_position(),Time.get_ticks_msec())
			change("drag")

func travel_lane() -> Vector2:
	var lane:=Vector2(bounds.position.x+64,bounds.end.x-64)
	if not seat.is_empty():
		var span:=windows.span(seat)
		if span.is_empty():
			return Vector2(foot.x,foot.x)
		lane.x=maxf(lane.x,span[0]+54)
		lane.y=minf(lane.y,span[1]-54)
	return lane

func forward_room(lane:Vector2) -> float:
	return foot.x-lane.x if facing==1 else lane.y-foot.x

func move_along_edge(dt:float) -> void:
	var lane:=travel_lane()
	if lane.y-lane.x<64:
		change("idle")
		return
	var speed:=60.0 if mode=="walk" else 280.0
	if mode=="slide":
		speed=SLIDE_SPEED[frame]*slide_scale
	foot.x=clampf(foot.x-facing*speed*dt,lane.x,lane.y)
	if not seat.is_empty():
		seat[5]=roundi(foot.x)
	if forward_room(lane)<=0.1:
		if not duel.live() and not headless and mode in ["walk","run"] and not seat.is_empty() and randf()<0.53:
			change("balance")
		elif not headless and mode=="walk" and seat.is_empty() and randf()<0.45:
			personality.start_peek(self)
		elif mode=="slide":
			# Recover in place rather than flipping the extended leg.
			slide_scale=0
		else:
			facing=-facing

func finish_run() -> void:
	var room:=forward_room(travel_lane())
	if room<130:
		change("idle")
		return
	var distance:=0.0
	for velocity in SLIDE_SPEED:
		distance+=velocity*PERIOD["slide"]/1000.0
	slide_scale=minf(1.0,(room-3)/distance)
	change("slide")

func advance() -> void:
	if duel.live() and mode in ["sit_down","sit","wake","doze"]:
		pending="idle"
		change("stand_up")
		return
	if duel.live() and mode in ["idle","walk","run","slide","dash","land","balance","peek","climb","stand_up","dizzy","angry"]:
		if mode=="climb" and not seat.is_empty():
			foot=Vector2(seat[5],seat[2])
		dizzy_on_landing=false
		pending=""
		change("idle")
		return
	match mode:
		"wall":
			speed_y=120
			change("fall")
		"hang":
			foot=Vector2(seat[5],seat[2]+102)
			change("climb")
			frame=4
		"pounce":
			if tricks.caught:
				tricks.affection=1.2
			change("idle")
		"balance":
			if not seat.is_empty() and foot.y+110<bounds.end.y and randf()<0.5:
				catch_edge(seat,true)
				return
			facing=-facing
			change("walk")
			limit=16
		"peek":
			foot.x=personality.peek_start
			change("idle")
		"fish":
			change("sit")
			limit=14
		"climb":
			foot=Vector2(seat[5],seat[2])
			change("sit_down")
		"land":
			if dizzy_on_landing:
				dizzy_on_landing=false
				if throw_times.size()>=3:
					throw_times.clear()
					change("angry")
				else:
					change("dizzy")
			else:
				change("idle" if seat.is_empty() else "sit_down")
		"dizzy":
			cooldown=maxf(cooldown,1.0)
			change("idle")
		"sit_down","stand_up","wake":
			var next:=pending
			pending=""
			if next.is_empty():
				next="sit" if mode=="sit_down" else "idle"
			if mode=="wake" and next=="idle" and not seat.is_empty():
				next="walk"
			if mode=="wake" and next not in SITTING:
				pending=next
				change("stand_up")
			else:
				change("idle" if mode=="stand_up" else "sit")
				request(next)
		"idle":
			if not seat.is_empty():
				change("sit_down")
				return
			if personality.dance_ready(self) and randf()<0.35:
				personality.start_dance(self)
				return
			if personality.effort>=4 and not headless:
				personality.effort=0
				if can_sit():
					personality.resting=true
					request("sit")
					return
				if cooldown<=0 and launch():
					return
			if not headless and randf()<0.19 and cross_screen():
				return
			if cooldown<=0 and randf()<0.55 and launch():
				return
			if not headless and tricks.choose(self,randf()):
				return
			var choices:=["walk","walk","run","jump","coin"]
			if can_sit():
				choices.append("sit")
			var next_mode:String=choices.pick_random()
			if next_mode in ["walk","run"] and randf()<0.5:
				facing*=-1
			request(next_mode)
		"sit":
			if personality.resting:
				personality.resting=false
				request("idle")
				return
			if not seat.is_empty() and not rested and travel_lane().y-travel_lane().x>=64:
				rested=true
				request("walk")
			else:
				change("doze")
		"walk":
			var lane:=travel_lane()
			if not seat.is_empty() and lane.y-lane.x>=160:
				facing=1 if foot.x>(lane.x+lane.y)*0.5 else -1
				change("run")
				var available:=forward_room(lane)
				if available>=220:
					limit=clampi(floori((available-minf(270,available*0.62))/14),6,32)
				else:
					limit=mini(12,maxi(5,floori(available/14)))
			else:
				change("idle")
		"run":finish_run()
		"doze":change("sleep")
		"sleep":
			rested=false
			change("wake")
		_:change("idle")

func update_screens() -> void:
	areas.clear()
	for i in DisplayServer.get_screen_count():
		areas.append(DisplayServer.screen_get_usable_rect(i))
	apply_work_areas()

func apply_work_areas() -> void:
	if areas.is_empty():
		return
	# A taskbar reveal changes the usable bottom, not the monitor.
	for area in areas:
		if crossing_duration>0 and area.position==destination.position and area.size.x==destination.size.x:
			destination=area
			crossing_to.y=area.end.y
		if area.position!=bounds.position or area.size.x!=bounds.size.x or area==bounds:
			continue
		var old_floor:=bounds.end.y
		bounds=area
		if seat.is_empty() and not flying and not tossed and crossing_duration<=0 and mode!="drag" and is_equal_approx(foot.y,old_floor):
			foot.y=bounds.end.y
			floor_offset+=old_floor-bounds.end.y
			if not headless:
				var screen:=DisplayServer.get_screen_from_rect(bounds)
				if screen>=0:
					taskbar_shift=leg_clearance(DisplayServer.screen_get_position(screen).y+DisplayServer.screen_get_size(screen).y,bounds.end.y)
		if not headless:
			last_position=Vector2i.MAX
			move_pet()
	if not areas.has(bounds) or (crossing_duration>0 and not areas.has(destination)):
		floor_offset=0
		crossing_duration=0
		bounds=areas[0]
		for area in areas:
			if area.has_point(Vector2i(foot)-Vector2i(0,1)):
				bounds=area
				break
		seat.clear()
		flying=false
		tossed=false
		settling=0
		pending=""
		foot=Vector2(clampf(foot.x,bounds.position.x+64,bounds.end.x-64),bounds.end.y)
		change("idle")

func cross_screen() -> bool:
	if not seat.is_empty() or areas.size()<2:
		return false
	var choices:=areas.duplicate()
	choices.shuffle()
	for area:Rect2i in choices:
		if area==bounds:
			continue
		var shared:=bounds.grow(100).intersection(area)
		if not shared.has_area():
			continue
		var x:=clampf(foot.x,area.position.x+120,area.end.x-120)
		if area.position.y>=bounds.end.y or area.end.y<=bounds.position.y:
			x=clampf(shared.get_center().x,area.position.x+70,area.end.x-70)
		crossing_from=foot
		crossing_to=Vector2(x,area.end.y)
		destination=area
		crossing_time=0
		crossing_duration=clampf(foot.distance_to(crossing_to)/980,0.62,3.2)
		facing=1 if x<foot.x else -1
		change("jump")
		return true
	return false

func transfer(dt:float) -> void:
	crossing_time+=dt
	var t:=minf(1,crossing_time/crossing_duration)
	foot=crossing_from.lerp(crossing_to,t)
	foot.y-=sin(PI*t)*170
	frame=clampi(4+floori(t*10),4,13)
	actor.queue_redraw()
	if t>=1:
		bounds=destination
		foot=crossing_to
		crossing_duration=0
		change("land")
	move_pet()

func sync_game_visibility() -> void:
	var hidden:=manual_hide or duel.peer_hidden or windows.game_active
	if hidden==concealed:
		return
	concealed=hidden
	if hidden and mode=="drag":
		samples.clear()
		drop_at(foot)
	actor.visible=not hidden
	if headless:
		return
	get_window().mouse_passthrough=hidden
	if hidden:
		menu.hide()
		for child in get_children():
			if child is Beam:
				child.hide()
				child.queue_free()
	refresh_hit_area()
	update_budget()

func _process(dt:float) -> void:
	var handled:=duel.tick(self,dt)
	if tray:
		sync_tray()
	if handled:
		return
	if floor_offset!=0:
		floor_offset=move_toward(floor_offset,0,420*dt)
		move_pet()
	scan-=dt
	screen_poll-=dt
	cooldown-=dt
	if not headless and scan<=0:
		scan=0.045
		windows.track_surface(0 if menu.visible or concealed else DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE),0 if seat.is_empty() or flying else seat[0])
		windows.poll()
		# Screen layout is independent of animation and window polling.
		if screen_poll<=0:
			screen_poll=1.0
			update_screens()
		sync_game_visibility()
		if not concealed and not paused and not duel.live():
			check_rest_support()
		if not concealed and not paused:
			personality.hear(windows.level,active_time)
		if not concealed and not seat.is_empty() and not windows.supports(seat):
			menu.hide()
			if duel.live():
				release_seat()
			else:
				lost_support()
	if concealed or paused or (not headless and menu.visible):
		return
	if duel.live():
		if (duel.blocked or not duel.sent) and mode!="drag" and not tossed:
			return
		if mode!="drag" and not tossed:
			if duel.arena.freeze>0:
				return
			# Match sprite frames, travel and gravity to the same clock as projectiles.
			if duel.elapsed>=duel.arena.slow_start and duel.elapsed<=duel.arena.hit_at+0.5:
				dt=clampf(duel.elapsed-duel.arena.time,0,0.08)
			duel.arena.step(self,duel.elapsed)
			if duel.arena.airborne_combo:
				move_pet()
				return
			if duel.arena.defeated() or duel.arena.freeze>0:
				return
	else:
		# A non-focused desktop window may receive no motion events.
		if not headless and mode in ["idle","sit"]:
			pet_at(Vector2(DisplayServer.mouse_get_position()-get_window().position))
		personality.tick(self,dt)
		tricks.tick(self,dt)
		update_attention(dt)
	active_time+=dt
	if mode=="angry" and frame<FIRE and not headless:
		aim(DisplayServer.mouse_get_position())
		actor.queue_redraw()
	if first_window and cooldown<=0 and mode=="idle" and not windows.edges.is_empty():
		if not launch():
			cooldown=0.5
	if settling>0:
		settle(dt)
		move_pet()
		return
	if crossing_duration>0 and frame>=4:
		transfer(dt)
		return
	if flying and frame>=4:
		var boost:float=duel.arena.dodge if duel.live() else 0.0
		fly(dt*(1+boost*1.15))
		move_pet()
		return
	if mode=="drag" and not headless:
		var mouse:=DisplayServer.mouse_get_position()
		var screen:=DisplayServer.get_screen_from_rect(Rect2i(mouse,Vector2i(2,2)))
		if screen>=0:
			bounds=DisplayServer.screen_get_usable_rect(screen)
		foot=Vector2(mouse)+drag_offset
		foot.x=clampf(foot.x,bounds.position.x+64,bounds.end.x-64)
		foot.y=clampf(foot.y,bounds.position.y+windows.headroom,bounds.end.y)
		sample_mouse(mouse,Time.get_ticks_msec())
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			windows.poll()
			release_drag()
			move_pet()
			return
	if tossed:
		bounce(dt)
	elif mode=="fall" or (mode=="jump" and frame>=4):
		if mode=="fall" and speed_y>700 and bounds.end.y-foot.y>125:
			tricks.slamming=true
		speed_y+=(3600 if tricks.slamming else 1800)*dt
		var next_y:=foot.y+speed_y*dt
		if dropped:
			var edge:=windows.landing(bounds,foot,next_y,false,fall_ignore)
			if not edge.is_empty():
				fall_ignore=-1
				foot.y=edge[2]
				place_on(edge)
				move_pet()
				return
		foot.y=next_y
		if foot.y>=bounds.end.y and speed_y>=0:
			dropped=false
			fall_ignore=-1
			foot.y=bounds.end.y
			if tricks.slamming:
				tricks.impact=0.27
				tricks.slamming=false
			change("land")
	if not duel.live() and mode=="sit" and not headless and not fishing.fished and not seat.is_empty() and frame>=15 and tricks.affection<=0 and tricks.message<=0 and bounds.end.y-foot.y>=60:
		fishing.begin(self,randf()<0.26)
	if mode=="hang":
		hang_step()
	elif mode=="climb":
		climb_step()
	if mode=="peek":
		personality.peek(self)
	elif mode in TRAVEL:
		move_along_edge(dt)
	elif mode!="drag":
		foot.x=clampf(foot.x,bounds.position.x+64,bounds.end.x-64)
	if not turn_poses.is_empty():
		var age:float=frame*PERIOD[mode]+elapsed
		if floori(age/TURN_MS)!=floori((age+dt*1000)/TURN_MS):
			actor.queue_redraw()
		if age+dt*1000>=turn_poses.size()*TURN_MS:
			turn_poses.clear()
	elapsed+=dt*1000
	var period:float=personality.beat*125.0 if mode=="dance" else PERIOD[mode]
	if elapsed>=period:
		elapsed-=period
		frame+=1
		if mode=="angry" and frame==FIRE:
			fire()
		if mode=="jump" and frame>=14:
			change("fall")
		elif frame>=limit:
			advance()
		actor.queue_redraw()
	move_pet()

func sprite_pivot(clip:String) -> int:
	if clip in ["coin","angry","inspect"]:
		return 100
	return 83 if clip in ["jump","fall","land","wall"] else 84

func move_pet() -> void:
	var pivot:=sprite_pivot(mode)
	var direction:=facing
	if duel.live() and mode!="drag" and not tossed:
		var a=duel.arena
		a.update_aim(self)
		var attacking:bool=a.weapon(a.role,a.time)!="" or a.guard>0 or a.strike>0
		if attacking:
			direction=-a.turn
		# Never resume a half-finished turn after an attack or an aerial move.
		if attacking or a.riding() or a.bracing() or a.defeated() or a.coin_frame>=0:
			turn_poses.clear()
	var transform_key:=Vector2i(direction,pivot)
	if tossed:
		# Rotate about the torso in screen space, independent of sprite mirroring.
		var angle:=spin_angle()
		var scale_xy:=Vector2(facing*ZOOM,ZOOM)
		var center:=Vector2(176,178)
		actor.transform=Transform2D(angle,scale_xy,0,center-(Vector2(pivot,89)*scale_xy).rotated(angle))
		actor.queue_redraw()
		last_transform=Vector2i.ZERO
	elif mode=="balance":
		var t:=clampf((frame+elapsed/60.0)/21.0,0,1)
		var tilt:=-facing*sin(t*TAU)*0.46*(1-t)
		var scale_xy:=Vector2(facing*ZOOM,ZOOM)
		actor.transform=Transform2D(tilt,scale_xy,0,Vector2(176,236)-(Vector2(pivot,118)*scale_xy).rotated(tilt))
		last_transform=Vector2i.ZERO
	elif transform_key!=last_transform:
		actor.rotation=0
		actor.scale=Vector2(direction*ZOOM,ZOOM)
		actor.position=Vector2(176-direction*ZOOM*pivot,0)
		last_transform=transform_key
	if headless:
		return
	var shift:=roundi(taskbar_shift*offset_y()/22.0)
	var dest:=Vector2i(foot.round())-Vector2i(176,236+shift-roundi(floor_offset))
	if last_position!=dest:
		get_window().position=dest
		last_position=dest

func paint() -> void:
	var fighting:=duel.live() and mode!="drag" and not tossed
	if fighting and duel.arena.defeated():
		if duel.arena.time>=duel.arena.breakup_at:
			duel.arena.paint_effects(self,actor)
			return
		# Keep the current sprite visible through contact, under the expanding ring.
		var recoil:=smoothstep(duel.arena.hit_at,duel.arena.breakup_at,duel.arena.time)
		var pivot:=Vector2(84,118)
		var tilt:float=-duel.arena.turn*signf(actor.scale.x)*0.32*recoil
		actor.draw_set_transform(pivot-pivot.rotated(tilt)+Vector2.UP*recoil*5,tilt)
	if fighting and duel.arena.coin_frame>=0 and mode=="idle":
		# The revolver passes behind the lens as the wrist rises for the toss.
		duel.arena.draw_held_weapon(self,actor)
		var i:int=duel.arena.coin_frame
		actor.draw_texture_rect_region(Coin.POSES,Rect2(40,25,96,96),Rect2((i%9)*96,floori(i/9.0)*96,96,96))
		actor.draw_set_transform(Vector2(-16,0))
		Caps.paint(actor,Coin.POSES,i,25)
		Jaw.pose(actor,i)
		actor.draw_set_transform(Vector2.ZERO)
		if holiday.enabled:
			var pt:Array=holiday.POINTS.poses[i]
			holiday.hat(actor,Vector2(41+pt[0],23+pt[1]),roundi(sin(i*0.72)))
		duel.arena.paint_effects(self,actor)
		return
	var turn:="" if tossed else turn_clip()
	if not turn.is_empty():
		paint_turn(turn)
	elif tossed:
		var pose:=tuck_frame()
		actor.draw_texture_rect_region(TUCK,Rect2(56,57,64,64),Rect2(64*pose,0,64,64))
		Caps.paint(actor,TUCK,pose,57)
		Jaw.frame(actor,"tuck",pose,57)
		holiday.dress(actor,"tuck",pose,57)
	elif mode in ["hang","dance","pounce"]:
		preload("res://src/pet/playful.gd").paint(self)
	elif mode=="inspect":
		holiday.dress(actor,"poses",tricks.inspect_gun(actor,frame),25)
	elif mode=="angry":
		paint_angry()
	elif mode=="coin":
		shot.paint(actor,frame)
		holiday.dress(actor,"poses",shot.pose,25)
	else:
		var shy:=not fighting and personality.shy>0 and mode in ["idle","sit"]
		var looking:=not fighting and (look_left>0 or personality.listening or shy) and mode in BODIES
		var tex:Texture2D=BODIES[mode] if looking else sheets[mode]
		var j:=frame%(tex.get_width()/64)
		if mode=="dash":
			tricks.afterimages(actor,tex,j)
		elif mode=="wall":
			if frame<limit-48:
				tex=sheets["run"]
				j=frame%(tex.get_width()/64)
			else:
				j=4+roundi(9*((frame-limit+48)%16)/15.0)
		var top:=57+offset_y()
		var clip:String=tricks.CLIPS.get(mode,mode)
		if mode=="wall" and frame<limit-48:
			clip="run"
		var row:=0
		var head_tilt:=gaze.y
		var armed:=false
		if fighting:
			var a=duel.arena
			# Movement and attacks share one sprite-sheet draw path.
			if a.riding():
				tex=sheets["land"]
				clip="land"
				j=1 if a.time-a.start<0.80 else 2
				looking=false
			elif a.bracing():
				tex=a.AIR_KICK
				clip="jump"
				j=roundi(5*smoothstep(a.Brain.WALL_CONTACT-0.10,a.Brain.WALL_CONTACT,a.time-a.start))
				looking=false
			elif a.time<0 and mode=="idle" and a.weapon(a.role,a.time)=="":
				looking=true
				tex=BODIES["idle"]
				head_tilt=roundi(8*a.arc(a.time,-a.INTRO,a.draw_start(a.role)))
			elif a.strike>0 or a.guard>0:
				var weight:=maxf(a.guard,a.strike)
				var fist:bool=a.guard>0 or a.attack in ["punch","launch","boost"]
				if fist and mode!="idle" and a.AIM.has(mode):
					# Raise the matching arm without replacing the stride, wings or legs.
					tex=a.AIM[mode]
					row=a.fist_row()
				elif mode=="idle" or (not fist and mode in ["jump","fall"]):
					tex=a.PUNCH if fist else (a.AIR_KICK if mode!="idle" else a.KICK)
					j=roundi(5*weight)
					clip="jump" if tex==a.AIR_KICK else "idle"
				looking=false
			elif a.weapon(a.role,a.time)!="" and a.AIM.has(mode):
				armed=true
				tex=a.AIM[mode]
				row=a.pitch
				looking=mode=="idle"
				head_tilt=clampi(roundi(-rad_to_deg(a.aim_angle)/5.0),-7,13)
			elif mode=="idle" and maxf(a.cover,maxf(a.dodge,a.flinch))>0:
				# Keep the planted idle body. Knockback already moves the feet.
				tex=BODIES["idle"]
				looking=true
				head_tilt=clampi(roundi(5*a.flinch-6*maxf(a.cover,a.dodge)),-6,5)
		# Unarmed slides unfold the wings in both desktop and duel playback.
		if mode=="slide" and frame>=14 and tex==sheets["slide"]:
			clip="jump" if frame==14 else "sit_down"
			tex=sheets[clip]
			j=0 if frame==14 else 1
		# Profile frames have the head baked in. Put the stock on the far
		# side of the arm so a steep shot cannot cover the lens or hat.
		if armed and mode not in ["idle","walk"]:
			duel.arena.draw_held_weapon(self,actor)
		var split:=64
		if fighting and duel.arena.AIM.has(mode):
			var a=duel.arena
			# One-handed actions keep the rear arm and the wing occlusion of
			# the current movement. The two-handed weapons need both grips.
			if tex==a.PUNCH:
				split=30
			elif tex==a.AIM[mode] and mode!="idle" and (a.guard>0 or a.strike>0 or a.weapon(a.role,a.time)=="revolver"):
				split=Caps.anchor(mode,j).x+2
		actor.draw_texture_rect_region(tex,Rect2(56,top,split,64),Rect2(j*64,row*64,split,64))
		if split<64:
			var rear:Texture2D=sheets[mode]
			var back_frame:=0 if tex==duel.arena.PUNCH else j
			actor.draw_texture_rect_region(rear,Rect2(56+split,top,64-split,64),Rect2(back_frame*64+split,0,64-split,64))
		Caps.paint(actor,tex,j+row*(tex.get_width()/64),top)
		# The idle head is a separate layer, above the gun and spread wings.
		if armed and mode in ["idle","walk"]:
			duel.arena.draw_held_weapon(self,actor)
			if mode=="walk":
				# Walking has spread wings but its head is part of the sheet.
				var eye:Array=Jaw.POINTS.walk[j]
				var patch:=Vector2(eye[0]-5,eye[1]-10)
				var size:=Vector2(21,15)
				actor.draw_texture_rect_region(tex,Rect2(Vector2(56,top)+patch,size),Rect2(Vector2(j*64,row*64)+patch,size))
		if fighting and tex in [duel.Arena.PUNCH,duel.Arena.KICK,duel.Arena.AIR_KICK]:
			j=0
		if shy:
			if mode=="idle":
				actor.draw_texture_rect_region(BACK,Rect2(56,top,64,64),Rect2(j*64,0,64,64))
			else:
				actor.draw_texture_rect_region(BACK,Rect2(58,top+2,64,20),Rect2(j%8*64,0,64,20))
			holiday.dress(actor,"idle",j,top+(2 if mode=="sit" else 0))
		elif looking:
			paint_head(j,top,head_tilt)
		elif mode=="dizzy":
			paint_dizzy(j,top)
		else:
			if mode=="fish":
				fishing.head(self,frame)
				fishing.paint(actor,frame)
			else:
				if clip in ["doze","sleep","wake"]:
					var t:=holiday.resting_pose(clip,j,top)
					Jaw.draw(actor,t*Vector2(-6,4),t.get_rotation())
				else:
					Jaw.frame(actor,clip,j,top)
				holiday.dress(actor,clip,j,top)
			if mode=="sleep" or mode=="wake":
				holiday.snow(actor,frame,top,mode=="wake")
	if fighting:
		if mode=="slide" and slide_scale>0:
			tricks.skid(actor,frame)
		duel.arena.paint_effects(self,actor)
		return
	tricks.effects(self)
	personality.effects(self)
	if releases and releases.newer!="" and mode=="idle":
		actor.draw_circle(Vector2(105,62),6,Color("151428"))
		actor.draw_circle(Vector2(105,62),5,Color("ffd044"))
		actor.draw_line(Vector2(105,65),Vector2(105,59),Color("151428"),2)
		actor.draw_polyline(PackedVector2Array([Vector2(102,62),Vector2(105,59),Vector2(108,62)]),Color("151428"),1)
	if holiday.enabled and tricks.message>0 and mode in ["idle","sit"]:
		var side:=facing
		holiday.banner(actor,holiday.note,28+offset_y(),side)

func paint_dizzy(j:int,top:int) -> void:
	var fade:=1.0-smoothstep(21.0,31.0,frame)
	var phase:=TAU*frame/12.0
	var neck:=Vector2(83,top+12+[0,0,-1,-2,-2,0,1,1][j])
	var center:=neck+Vector2(round(3*sin(phase)*fade),round((2+cos(phase*2))*fade))
	actor.draw_line(neck+Vector2(1,6),center,Color("0b092c"),5)
	actor.draw_line(neck+Vector2(1,6),center,Color("302b44"),3)
	var tilt:=7-roundi((3+3*cos(phase))*fade)
	actor.draw_texture_rect_region(HEAD,Rect2(center-Vector2(16,16),Vector2(32,32)),Rect2(tilt*32,96 if frame%6<3 else 0,32,32))
	Jaw.head(actor,tilt-7,center)
	holiday.hat(actor,center-Vector2(0,4))
	for i in 3:
		var a:=TAU*(frame/16.0+i/3.0)
		var pos:=Vector2(82+15*cos(a),top-3+3*sin(a)).round()
		var size:=roundi((2.5+sin(a))*fade)
		if size<1:
			continue
		for border in [1,0]:
			var tint:=Color("241535") if border else Color("ffcb17")
			var half:int=size+border
			actor.draw_rect(Rect2(pos-Vector2(half,border),Vector2(2*half+1,1+2*border)),tint)
			actor.draw_rect(Rect2(pos-Vector2(border,half),Vector2(1+2*border,2*half+1)),tint)
		actor.draw_rect(Rect2(pos,Vector2.ONE),Color.WHITE)

