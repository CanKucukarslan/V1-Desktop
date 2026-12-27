extends RefCounted

const Arena=preload("res://src/combat/arena.gd")
const HOST="127.0.0.1"
var listener:=TCPServer.new()
var socket:StreamPeerTCP
var port:=0
var secret:=""
var phase:="off"
var buffer:=""
var age:=0.0
var elapsed:=0.0
var blocked:=false
var peer_hidden:=false
var sync_delay:=0.0
var arena:Arena
var role:=0
var winner:=0
var variation:=0
var combat_ms:=Arena.DEFAULT_COMBAT_MS
var peer_air:=false
var peer_seat:=false
var remote_time:=0.0
var field:=Rect2i()
var path:=""
var clock:=0.0
var sent:=false

static func pick(roll:int) -> int:
	return 1 if roll==1 else 0

func start(p) -> void:
	if OS.has_feature("editor") or p.headless:
		return
	var key:=OS.get_user_data_dir().sha256_text().left(6).hex_to_int()
	port=49152+key%15000
	path="user://match.key"
	if become_host():
		return
	phase="join"
	socket=StreamPeerTCP.new()
	if socket.connect_to_host(HOST,port)!=OK:
		phase="off"
		return
	mask(p,true)

func become_host() -> bool:
	if listener.listen(port,HOST)!=OK:
		return false
	secret=Crypto.new().generate_random_bytes(20).hex_encode()
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if file==null:
		listener.stop()
		return false
	file.store_string(secret)
	file.close()
	phase="host"
	return true

func send(line:String) -> void:
	if socket!=null:
		socket.put_data((line+"\n").to_utf8_buffer())

func mask(p,hide:bool) -> void:
	p.actor.visible=not hide and not p.concealed
	p.get_window().mouse_passthrough=hide or p.concealed
	if hide:
		p.menu.hide()
		Engine.max_fps=60 if listener.is_listening() else 12
		OS.low_processor_usage_mode_sleep_usec=roundi(990000.0/Engine.max_fps)
	else:
		p.update_budget()

func live() -> bool:
	return arena!=null

# Allow a downward shot and flash while sliding. Keep the boots at (176,236).
const FIGHT_SIZE=Vector2i(360,376)
var previous_size:=Vector2i.ZERO
var previous_scale:=Vector2i.ZERO

func battle_canvas(p,active:bool) -> void:
	if p.headless:
		return
	var w:Window=p.get_window()
	if active and previous_size==Vector2i.ZERO:
		previous_size=w.size
		previous_scale=w.content_scale_size
		w.content_scale_size=FIGHT_SIZE
		w.size=FIGHT_SIZE
	elif not active and previous_size!=Vector2i.ZERO:
		w.size=previous_size
		w.content_scale_size=previous_scale
		previous_size=Vector2i.ZERO

# One fixed, input-transparent canvas for all concurrent battle effects.
# The inset keeps it out of exclusive fullscreen even with a hidden taskbar.
var effects:Window

func prepare_effects(p) -> void:
	if p.headless or is_instance_valid(effects):
		return
	effects=preload("res://src/visuals/effect_window.gd").new()
	effects.visible=false
	effects.borderless=true
	effects.unfocusable=true
	effects.mouse_passthrough=true
	effects.transparent=true
	effects.transparent_bg=true
	effects.disable_3d=true
	effects.always_on_top=true
	effects.position=field.position+Vector2i.ONE
	effects.size=field.size-Vector2i(2,2)
	p.add_child(effects)
	effects.canvas_transform=Transform2D(0,-Vector2(field.position+Vector2i.ONE))
	effects.show()

func clear_effects() -> void:
	if is_instance_valid(effects):
		effects.hide()
		effects.queue_free()
		effects=null

func enter(p,guest:bool,remote:Vector2) -> void:
	battle_canvas(p,true)
	prepare_effects(p)
	arena=Arena.new(combat_ms)
	arena.opening=variation%2
	arena.ending=variation/2
	peer_air=false
	peer_seat=false
	arena.role=role
	arena.winner=winner
	arena.target=remote
	arena.next_jump=0.55 if guest else 1.47
	arena.next_run=0.12
	remote_time=-Arena.INTRO
	blocked=false
	peer_hidden=false
	sync_delay=0
	elapsed=-Arena.INTRO
	arena.time=elapsed
	age=0
	if guest:
		p.bounds=field
		p.foot=Vector2(field.end.x-120 if remote.x<field.get_center().x else field.position.x+120,field.end.y)
		p.actor.material=Arena.red_material() if role==1 else null
		p.get_window().title="V2 Desktop" if role==1 else "V1 Desktop"
	p.first_window=false
	p.throw_times.clear()
	p.tricks.message=0
	p.tricks.affection=0
	p.tricks.parry_ready=false
	p.personality.shy=0
	p.look_pending=false
	p.look_left=0
	p.pending=""
	if p.crossing_duration>0:
		p.crossing_duration=0
		p.release_seat()
	if p.mode in p.SITTING:
		p.request("idle")
	elif p.mode in p.HEIGHTS:
		p.pending="idle"
	elif not p.flying and not p.tossed and p.mode not in ["jump","fall","drag","climb"]:
		p.change("idle")
	mask(p,false)
	p.refresh_hit_area()
	p.move_pet()

func begin(p) -> void:
	phase="battle"
	field=p.bounds
	winner=pick(randi_range(1,100))
	variation=2*finish_kind(randi_range(1,100))+randi_range(0,1)
	combat_ms=randi_range(Arena.MIN_COMBAT_MS,Arena.MAX_COMBAT_MS)
	send("start %d %d %d %d %d %d %d %d %d %d %d"%[winner,field.position.x,field.position.y,field.size.x,field.size.y,roundi(p.foot.x),roundi(p.foot.y),role,OS.get_process_id(),variation,combat_ms])
	enter(p,false,p.foot)

func restore(p,victory:bool) -> void:
	clear_effects()
	var was_live:=live()
	if was_live and arena.airborne_combo and p.mode=="jump":
		p.release_seat()
	arena=null
	blocked=false
	peer_hidden=false
	p.windows.ignore_peer(0)
	if was_live:
		battle_canvas(p,false)
		p.cooldown=5
		p.first_window=false
		p.dizzy_on_landing=false
		p.throw_times.clear()
		if p.mode in ["idle","run","walk","slide"]:
			p.change("idle" if p.seat.is_empty() else "sit_down")
		p.move_pet()
		p.refresh_hit_area()
		p.actor.queue_redraw()
	mask(p,false)

func sync(p,dt:float) -> void:
	var held:bool=p.concealed or p.paused or p.menu.visible or p.mode=="drag" or p.tossed
	sync_delay-=dt
	if sync_delay<=0:
		sync_delay=0.03 if not held else 0.1
		var landing:Vector2=Vector2(p.seat[5],p.seat[2]) if p.flying and not p.seat.is_empty() else p.foot
		if not p.flying and not arena.runup.is_empty() and not p.seat.is_empty() and elapsed<=arena.takeoff:
			landing=Vector2(arena.runup[5],arena.runup[2])
		send("pos %d %d %d %d %d %d %d %d %d"%[roundi(p.foot.x),roundi(p.foot.y),2 if p.manual_hide else int(held),roundi(elapsed*1000),int(p.flying or p.mode in ["jump","fall"]),int(not p.seat.is_empty() and not p.flying),roundi(landing.x),roundi(landing.y),int(p.mode=="slide")])
	if held or blocked or not sent:
		return
	if arena.freeze>0:
		arena.freeze=maxf(0,arena.freeze-dt)
		if arena.time==arena.parried:
			p.actor.queue_redraw()
		return
	if phase=="battle":
		var points:=[p.foot,arena.target]
		var perched:=[not p.seat.is_empty() and not p.flying,peer_seat]
		var airborne:=[p.flying or p.mode in ["jump","fall"],peer_air]
		if role==1:
			points.reverse()
			perched.reverse()
			airborne.reverse()
		var lane:Vector2=p.travel_lane()
		var clearance:float=minf(p.foot.y,arena.target.y)-field.position.y
		var common:bool=peer_seat==(not p.seat.is_empty()) and arena.target.x>=lane.x-1 and arena.target.x<=lane.y+1
		var room:bool=common and clearance>260 and lane.y-lane.x>225
		var decision:=arena.brain.decide(elapsed,points,perched,airborne,arena.opening,room,field)
		if decision!="" and arena.accept(decision):
			send(decision)
		elapsed+=minf(dt,0.08)*arena.pace(elapsed)
		if elapsed>=arena.end_at:
			phase="finish"
			age=0
			send("finish "+secret)
	elif phase=="watch":
		var rate:=arena.pace(elapsed)
		elapsed=maxf(elapsed,minf(remote_time+0.035*rate,elapsed+dt*rate))
		if remote_time>elapsed+0.06:
			elapsed=remote_time

func reset(p,won:bool=false) -> void:
	if socket!=null:
		socket.disconnect_from_host()
	socket=null
	buffer=""
	age=0
	sent=false
	if listener.is_listening():
		phase="host"
	elif not become_host():
		phase="retry"
	restore(p,won)

func message(p,line:String) -> void:
	if line.begins_with("act ") and phase=="watch" and live():
		arena.accept(line)
		return
	if line.begins_with("pos ") and live():
		var pos:=line.split(" ")
		if pos.size() in [9,10]:
			arena.target_sliding=pos.size()==10 and pos[9]=="1"
			arena.reserved=Vector2(pos[7].to_int(),pos[8].to_int())
			peer_air=pos[5]=="1"
			peer_seat=pos[6]=="1"
			arena.target=Vector2(pos[1].to_int(),pos[2].to_int())
			blocked=pos[3]!="0"
			peer_hidden=pos[3]=="2"
			remote_time=pos[4].to_float()/1000
			if phase in ["battle","watch"]:
				age=0
		return
	match phase:
		"auth":
			if line=="duel "+secret:
				begin(p)
			else:
				reset(p)
		"hello":
			if line=="busy "+secret:
				p.get_tree().quit()
			elif line.begins_with("start "):
				var v:=line.split(" ")
				if v.size() not in [11,12]:
					return
				combat_ms=clampi(v[11].to_int(),Arena.MIN_COMBAT_MS,Arena.MAX_COMBAT_MS) if v.size()==12 else Arena.DEFAULT_COMBAT_MS
				winner=v[1].to_int()
				variation=clampi(v[10].to_int(),0,9)
				field=Rect2i(v[2].to_int(),v[3].to_int(),v[4].to_int(),v[5].to_int())
				role=1-v[8].to_int()
				phase="watch"
				p.windows.ignore_peer(v[9].to_int())
				enter(p,true,Vector2(v[6].to_int(),v[7].to_int()))
				sent=true
				send("ready "+str(OS.get_process_id()))
		"battle":
			if line.begins_with("ready "):
				p.windows.ignore_peer(line.get_slice(" ",1).to_int())
				sent=true
		"watch":
			if line=="finish "+secret:
				send("ack")
				phase="confirmed"
				age=0
		"finish":
			if line=="ack":
				send("done")
				phase="closing"
				age=0
		"confirmed":
			if line=="done":
				phase="closing"
				age=0

func tick(p,dt:float) -> bool:
	if phase=="off":
		return false
	clock+=dt
	if listener.is_listening() and clock>=0.1:
		clock=0
		if listener.is_connection_available():
			var incoming:=listener.take_connection()
			if phase=="host":
				socket=incoming
				phase="auth"
				age=0
			else:
				incoming.put_data(("busy "+secret+"\n").to_utf8_buffer())
				incoming.disconnect_from_host()
	if phase=="host":
		return false
	age+=dt
	if phase=="retry":
		if age>=0.4:
			age=0
			become_host()
		return false
	if phase=="closing":
		if age>=(0.40 if role==winner else 0.17):
			if role==winner:
				reset(p,true)
			else:
				p.get_tree().quit()
		return true
	socket.poll()
	if socket.get_status() in [StreamPeerTCP.STATUS_ERROR,StreamPeerTCP.STATUS_NONE]:
		reset(p,phase=="confirmed" and role==winner)
		return false
	if socket.get_status()==StreamPeerTCP.STATUS_CONNECTED:
		if phase=="join" and FileAccess.file_exists(path):
			secret=FileAccess.get_file_as_string(path).strip_edges()
			if secret.length()==40:
				send("duel "+secret)
				phase="hello"
		var available:=socket.get_available_bytes()
		if available>0:
			buffer+=socket.get_string(mini(available,3072))
			if buffer.length()>4096:
				reset(p)
				return false
			while buffer.contains("\n"):
				var n:=buffer.find("\n")
				var line:=buffer.left(n)
				buffer=buffer.substr(n+1)
				message(p,line)
	if phase in ["watch","battle"]:
		if age>8:
			reset(p)
			return false
		sync(p,dt)
		return false
	if phase not in ["closing","host"] and age>5:
		reset(p)
	return phase not in ["host","auth","retry","off"]


# Only the host rolls. Opening occupies the low bit of variation.
static func finish_kind(roll:int) -> int:
	return 3 if roll<=5 else (4 if roll<=10 else (roll-11)%3)
