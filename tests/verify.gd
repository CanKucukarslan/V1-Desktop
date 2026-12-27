extends SceneTree

var count:=0
var failed:=0

func check(ok:bool,label:String) -> void:
	count+=1
	if not ok:
		failed+=1
		push_error(label)

func _initialize() -> void:
	run.call_deferred()

func test_trails(pet) -> void:
	var field:=Rect2i(-1280,-80,1280,800)
	var edge:=PackedInt64Array([10,-840,540,-40,800,-660,-50])
	var a:=Vector2(-1100,440)
	var b:=Vector2(-304,540)
	var shot=preload("res://src/combat/projectile.gd").new()
	shot.duration=0.26
	shot.age=shot.duration*0.5
	check(shot.flight_fraction()==0.5,"ordinary rocket stays linear")
	shot.returned=true
	check(shot.flight_fraction()<0.5,"reflection accelerates")
	shot.age=shot.duration
	check(shot.flight_fraction()==1.0,"reflection arrives on time")
	shot.returned=false
	shot.blocked_shot=true
	shot.plan_nails(a,b,field,[edge])
	check(shot.pins.size()==3 and shot.pins[1].point==b,"cover catches three nails")
	shot.check_pins([PackedInt64Array([10,-840,540,-40,800,-660,-400])])
	check(shot.pins.is_empty(),"covered edge clears nails")
	shot.plan_nails(a,b,field,[edge])
	shot.check_pins([PackedInt64Array([10,-840,542,-40,802,-660,-50])])
	check(shot.pins.is_empty(),"moving window clears nails")
	shot.blocked_shot=false
	shot.plan_nails(a,b,field,[])
	check(shot.pins.size()==1 and shot.pins[0].point.y==720,"glancing nail reaches floor")
	pet.duel.arena=preload("res://src/combat/arena.gd").new()
	pet.duel.arena.target=b
	shot.launch(a,b,"minigun",Color.WHITE,0.25)
	pet.add_child(shot)
	pet.duel.elapsed=0.32
	shot._process(0)
	check(not shot.pins.is_empty() and not shot.is_queued_for_deletion(),"pins outlive burst")
	pet.duel.elapsed=2
	shot._process(0)
	check(shot.is_queued_for_deletion(),"nail burst freed")
	shot.free()
	pet.duel.message(pet,"pos -304 540 0 0 0 0 -304 540 1")
	check(pet.duel.arena.target_sliding,"peer slide lowers shotgun impact")
	pet.duel.message(pet,"pos -304 540 0 0 0 0 -304 540")
	check(not pet.duel.arena.target_sliding,"legacy pose defaults to standing")
	for outcome in ["hit","cover","parry","dodge"]:
		var blast=preload("res://src/combat/projectile.gd").new()
		blast.intercept=outcome=="parry"
		blast.evaded=outcome=="dodge"
		blast.blocked_shot=outcome=="cover"
		blast.launch(a,b,"shotgun",Color.WHITE,0.16)
		pet.add_child(blast)
		pet.duel.elapsed=0.20
		blast._process(0)
		check(blast.is_queued_for_deletion()==(outcome in ["parry","dodge"]),"shotgun residue "+outcome)
		pet.duel.elapsed=0.38
		blast._process(0)
		check(blast.is_queued_for_deletion(),"shotgun clears "+outcome)
		blast.free()
	for weapon in ["rocket","rail","prism"]:
		var fx=preload("res://src/combat/projectile.gd").new()
		fx.launch(a,b,weapon,Color.WHITE,0.68)
		pet.add_child(fx)
		for j in 40:
			pet.duel.elapsed=j/60.0
			fx._process(0)
		if weapon=="rocket":
			check(fx.smoke.size()>5 and fx.smoke.size()<=48,"bounded smoke history")
		pet.duel.elapsed=0.79
		fx._process(0)
		check(not fx.is_queued_for_deletion(),weapon+" residue persists")
		pet.duel.elapsed=1.30
		fx._process(0)
		check(fx.is_queued_for_deletion(),weapon+" residue ends")
		fx.free()
	pet.duel.arena=null
	pet.duel.elapsed=0

func check_duration() -> void:
	var scene=preload("res://src/combat/arena.gd")
	for duration in [12000,13749,15420,18632,22000]:
		for variant in 5:
			for role in 2:
				var a=scene.new(duration)
				var b=scene.new(duration)
				a.ending=variant
				b.ending=variant
				a.winner=role
				b.winner=role
				a.brain.rng.seed=duration+variant*2+role
				var ok:=true
				var field:=Rect2i(-1920,-120,1920,1080)
				for frame in ceili(a.combat_end*60):
					var t:=frame/60.0
					var points:=[Vector2(-1510,960),Vector2(-900+480*sin(t*2),960)]
					var msg:String=a.brain.decide(t,points,[false,false],[false,false],role,true,field)
					if msg!="":
						ok=ok and a.accept(msg) and b.accept(msg) and a.stop<=a.combat_end and b.trigger==a.trigger
				check(ok and a.stop>a.combat_end-1,"no early gap or overrun "+str(duration))
				check(is_equal_approx(a.hit_at-a.fire_at,0.25) and is_equal_approx(a.end_at-a.combat_end,4.18),"fixed finale length")
				check(a.weapon(role,a.fire_at)==b.weapon(role,b.fire_at) and a.weapon(role,a.fire_at)!="","same finisher")
				check(is_equal_approx(a.combat_end,duration*0.001) and a.brain.combat_end==a.combat_end,"shared timer")
				check(not a.accept("act %d 0 shotgun hit"%(duration+1)),"no attacks past budget")

func run() -> void:
	var updates=preload("res://src/desktop/releases.gd")
	var asset={"name":updates.PACKAGE,"browser_download_url":updates.DOWNLOAD+"v1.2.0/"+updates.PACKAGE,"size":123,"digest":"sha256:"+"a".repeat(64)}
	var release_data={"assets":[asset]}
	check(updates.find_package(release_data,"v1.2.0").get("size")==123,"valid portable package")
	check(updates.find_package(release_data,"v1.2.1").is_empty(),"wrong release path")
	for field in ["name","browser_download_url","digest","size"]:
		var malformed=release_data.duplicate(true)
		malformed.assets[0].erase(field)
		check(updates.find_package(malformed,"v1.2.0").is_empty(),"missing "+field)
	asset.size=updates.LIMIT+1
	check(updates.find_package(release_data,"v1.2.0").is_empty(),"oversized package")
	var receiver=preload("res://src/desktop/edges.gd").new()
	receiver.receive("|game|65535|65535|ready")
	check(receiver.update_state=="ready" and receiver.game_active and receiver.level==1.0,"update pipe status")
	for tag in ["v1.1.1","v1.10.0","v2.0.0"]:
		check(updates.is_newer(tag,"1.1.0"),"new release "+tag)
	for tag in ["v1.0.6","v1.1.0","v1.1.1-rc1","v9.x.5","v1.1.0.1",""]:
		check(not updates.is_newer(tag,"1.1.0"),"ignore invalid or old "+tag)
	check_duration()
	var pet=load("res://src/pet/pet.tscn").instantiate()
	root.add_child(pet)
	check(pet.mode=="idle","direct start")
	var shortcut:=InputEventMouseButton.new()
	shortcut.button_index=MOUSE_BUTTON_MIDDLE
	shortcut.pressed=true
	shortcut.shift_pressed=true
	var initial_hat:bool=pet.holiday.enabled
	pet._input(shortcut)
	check(pet.mode=="idle" and pet.holiday.enabled==initial_hat,"shift middle click has no side effects")
	pet.set_process(false)
	var prior_menu=pet.menu
	pet.menu=pet.PetMenu.new()
	pet.menu.visible=false
	test_trails(pet)
	pet.menu.free()
	pet.menu=prior_menu
	pet.holiday.enabled=true
	pet.windows.headroom=144
	pet._hover()
	pet.update_attention(0.1)
	check(not pet.look_pending and pet.look_left==0,"hover and startup do not track")
	for clip in pet.sheets:
		var tex:Texture2D=pet.sheets[clip]
		check(tex.get_height()==64 and tex.get_width()%64==0,clip)
	for name in ["idle","jump","sit","sleep","walk","run","drag","land","fall","wake","doze","coin","miss"]:
		pet.change(name)
		for j in mini(pet.limit,100):
			pet.frame=j
			pet.actor.queue_redraw()
			await process_frame
	for bad in [true,false]:
		for n in 50:
			var shot=pet.Coin.new(bad)
			check(shot.shots.size()==(3 if bad else 1),"shots")
			check(shot.coin(shot.hit).y==80-shot.height,"peak")
			check(shot.coin(shot.ground).y==116,"floor")
	pet.foot.y=pet.bounds.end.y
	pet.change("jump")
	var high:float=pet.foot.y
	for j in 90:
		pet._process(0.016)
		high=minf(high,pet.foot.y)
	check(high<pet.bounds.end.y-100 and pet.mode=="idle" and pet.foot.y==pet.bounds.end.y,"jump")
	pet.change("sit")
	for next in ["doze","sleep","wake","stand_up","idle"]:
		pet.advance()
		check(pet.mode==next,next)
	pet.request("sit")
	check(pet.mode=="idle","no sitting in empty space")
	var lip_y:=int(pet.foot.y)
	pet.windows.parse("0,0,%d,2560,%d,0,2560"%[lip_y,lip_y+72])
	check(pet.can_sit() and pet.windows.edges.is_empty(),"visible taskbar supports rest only")
	pet.request("sit")
	check(pet.mode=="sit_down","sit transition")
	pet.advance()
	check(pet.mode=="sit","sitting")
	pet.request("idle")
	check(pet.mode=="stand_up","stand transition")
	pet.advance()
	check(pet.mode=="idle","standing")
	pet.request("doze")
	pet.advance()
	check(pet.mode=="doze","sleep via sit")
	pet.request("walk")
	for stage in ["wake","stand_up","walk"]:
		check(pet.mode==stage,"queue "+stage)
		pet.advance()
	pet.change("idle")
	pet.action(0)
	pet._process(0.5)
	check(pet.paused and pet.frame==0,"pause")
	pet.action(0)
	check(not pet.paused,"resume")
	var source := "99,140,260,780,550,140,780"
	pet.bounds=Rect2i(0,0,1280,720)
	pet.foot=Vector2(1000,720)
	pet.windows.parse("99,140,60,780,550,140,780")
	check(pet.windows.target(pet.bounds,pet.foot).is_empty(),"insufficient headroom")
	pet.windows.parse("99,140,260,780,550,140,234")
	check(pet.windows.target(pet.bounds,pet.foot).is_empty(),"covered")
	pet.windows.parse(source)
	check(pet.launch(),"window jump")
	for i in 160:
		pet._process(0.016)
		if pet.mode=="sit":
			break
	check(pet.mode=="sit" and pet.foot==Vector2(714,260),"window sit")
	check(pet.windows.supports(pet.seat),"position stable")
	for data in ["99,150,260,790,550,150,790","99,140,270,780,560,140,780","99,140,260,780,550,140,500","","100,140,260,780,550,140,780"]:
		pet.windows.parse(data)
		check(not pet.windows.supports(pet.seat),"lost support")
	pet.release_seat()
	for i in 90:
		pet._process(0.016)
	check(pet.mode=="idle" and pet.foot==Vector2(714,720),"drop to taskbar")
	pet.windows.parse(source)
	check(pet.launch(),"new window")
	for i in 24:
		pet._process(0.016)
	check(pet.flying and pet.foot.y<720,"in air")
	pet.release_seat()
	for i in 90:
		pet._process(0.016)
	check(not pet.flying and pet.seat.is_empty() and pet.foot.y==720,"airborne cancellation")
	for state in ["sit_down","stand_up"]:
		pet.windows.parse(source)
		pet.seat=pet.windows.target(pet.bounds,pet.foot)
		pet.foot=Vector2(714,260)
		pet.change(state)
		pet.frame=4
		pet.release_seat()
		check(pet.mode=="fall" and pet.pending.is_empty(),state+" interruption")
		for i in 90:
			pet._process(0.016)
		check(pet.foot.y==720 and pet.mode=="idle","land after "+state)
	var upper := "101,100,200,900,420,100,900"
	var lower := "102,100,460,900,680,100,900"
	pet.windows.parse(lower+";"+upper)
	pet.first_window=false
	for start in [Vector2(432,200),Vector2(432,282),Vector2(432,90),Vector2(432,350),Vector2(101,206),Vector2(980,120)]:
		pet.change("drag")
		pet.drop_at(start)
		for tick in 145:
			pet._process(0.016)
			if pet.mode in ["sit","idle"]:
				break
		if start.x==980:
			check(pet.seat.is_empty() and pet.foot.y==720,"clear path")
		else:
			check(pet.mode=="sit","sit after manual drop")
			check(pet.foot.y==(460 if start.y==350 else 200),"first crossed edge")
			check(pet.foot.x==maxf(154,start.x),"drop x")
			check(pet.windows.supports(pet.seat),"seat valid")
			pet.release_seat()
			for tick in 100:
				pet._process(0.016)
				if pet.mode=="idle":
					break
			check(pet.foot.y==720,"no recapture after window moves")
	pet.drop_at(Vector2(444,282))
	pet._process(0.04)
	check(pet.settling>0,"aligning")
	pet.release_seat()
	pet._process(0.02)
	check(pet.settling==0 and pet.mode=="fall" and pet.seat.is_empty(),"lost edge during alignment")
	check(pet.windows.landing(pet.bounds,Vector2(432,10),600)[0]==101,"long frame")
	pet.windows.parse("103,100,200,900,420,100,200")
	check(pet.windows.landing(pet.bounds,Vector2(145,198),198,true).is_empty(),"no room")

	pet.windows.parse(source)
	for start_x in [206,714]:
		pet.drop_at(Vector2(start_x,260))
		var seen:Array[String]=[]
		var safe:=true
		var max_speed:=0.0
		for j in 1000:
			var old:float=pet.foot.x
			var state:String=pet.mode
			if not seen.has(state):
				seen.append(state)
			pet._process(1.0/60)
			if state=="slide":
				max_speed=maxf(max_speed,absf(old-pet.foot.x)*60)
			if pet.foot.y!=260 or pet.foot.x<194 or pet.foot.x>726 or not pet.windows.supports(pet.seat):
				safe=false
				break
			if pet.mode=="idle" and seen.has("slide"):
				break
		check(safe,"platform boundaries")
		for state in ["sit","stand_up","walk","run","slide"]:
			check(seen.has(state),"platform "+state)
		check(max_speed>280,"slide speed")
	pet.windows.parse("22,100,220,900,550,100,410;22,100,220,900,550,510,900")
	pet.drop_at(Vector2(330,220))
	pet.change("run")
	pet.facing=-1
	pet.move_along_edge(0.15)
	check(pet.foot.x==356 and pet.facing==1,"turn before occlusion")
	pet.move_along_edge(0.25)
	check(pet.seat[5]==286 and pet.foot.x==286,"track current foot position")
	pet.change("slide")
	pet.windows.parse("22,102,220,902,550,102,410")
	check(not pet.windows.supports(pet.seat),"sliding window moved")
	pet.release_seat()
	check(pet.mode=="fall","fall during slide")
	pet.windows.parse("77,100,220,250,550,100,250")
	pet.drop_at(Vector2(170,220))
	pet.change("run")
	check(pet.mode=="idle","no jitter on tiny windows")

	pet.release_seat()
	pet.windows.parse("")
	pet.bounds=Rect2i(-1280,0,1280,720)
	pet.foot=Vector2(-640,350)
	for state in ["walk","idle","sit"]:
		pet.change(state)
		for sign_x in [-1,1]:
			pet.facing=sign_x
			pet.track_cursor(pet.foot+Vector2(-80,-250),1)
			check(pet.gaze==Vector2i(1,13),"look left and above")
			pet.track_cursor(pet.foot+Vector2(60,150),1)
			check(pet.gaze==Vector2i(-1,-7) and pet.facing==sign_x,"look right without turning")
	for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		pet.throw_times.clear()
		pet.foot=Vector2(-640,350)
		pet.sample_mouse(Vector2.ZERO,0)
		pet.sample_mouse(dir*240,80)
		pet.release_drag()
		check(pet.tossed and pet.velocity.length()<=2700,"fast throw")
		check(abs(pet.turns)>=1 and pet.spin_duration>0,"planned somersault")
		if dir.x!=0:
			check(sign(pet.turns)==dir.x,"spin follows flick")
		var rotated:=false
		var reversed:=false
		var inside:=true
		for tick in 200:
			pet._process(0.033)
			inside=inside and pet.foot.x>=-1216 and pet.foot.x<=-64 and pet.foot.y>=120 and pet.foot.y<=720
			if abs(pet.actor.transform.x.y)>1:
				rotated=true
			if pet.velocity.dot(dir)<0:
				reversed=true
			if not pet.tossed:
				break
		check(reversed and inside,"wall reflection and bounds")
		check(pet.mode=="land" and pet.foot.y==720,"settle after bounces")
		check(rotated and abs(pet.actor.transform.x.y)<0.001 and pet.actor.transform.y.y>0,"finish upright")
		for tick in 22:
			pet._process(0.02)
		check(pet.mode=="dizzy","only dizzy after final landing")
		var saved:int=pet.frame
		pet.paused=true
		pet._process(1.0)
		pet.paused=false
		check(pet.frame==saved,"freeze stars on pause")
		for tick in 125:
			pet._process(0.02)
		check(pet.mode=="idle","recover from dizziness")
	pet.sample_mouse(Vector2.ZERO,0)
	pet.sample_mouse(Vector2(200,0),50)
	pet.sample_mouse(Vector2(200,0),200)
	pet.release_drag()
	check(not pet.tossed,"hold still before release")
	pet.bounds=Rect2i(0,0,1280,720)
	pet.windows.parse("77,100,220,650,550,100,650")
	pet.foot=Vector2(300,220)
	pet.sample_mouse(Vector2(290,138),0)
	pet.sample_mouse(Vector2(300,138),80)
	pet.release_drag()
	check(not pet.tossed and not pet.seat.is_empty(),"slow placement on window")
	check(not pet.dizzy_on_landing,"gentle drop stays clear")
	pet.release_seat()
	pet.sample_mouse(Vector2.ZERO,0)
	pet.sample_mouse(Vector2(130,0),70)
	pet.release_drag()
	pet._process(0.08)
	var grab:=InputEventMouseButton.new()
	grab.button_index=MOUSE_BUTTON_LEFT
	grab.pressed=true
	pet._input(grab)
	pet.move_pet()
	check(pet.mode=="drag" and not pet.tossed and pet.actor.transform.y.y>0 and not pet.dizzy_on_landing,"catch mid-spin")
	pet.throw_times.clear()
	pet.note_throw()
	pet.active_time+=13
	pet.note_throw()
	check(pet.throw_times.size()==1,"old throws expire")
	pet.throw_times.clear()
	for n in 3:
		pet._input(grab)
		pet.samples.clear()
		pet.foot=Vector2(300,430)
		pet.sample_mouse(Vector2.ZERO,0)
		pet.sample_mouse(Vector2(120,-50),80)
		pet.release_drag()
		var tucked:=false
		for i in 240:
			pet._process(1.0/60)
			if pet.tossed and pet.tuck_frame()==8:
				tucked=true
			if pet.mode in ["dizzy","angry"]:
				break
		check(tucked,"knees tucked during flip")
		check(pet.mode==("angry" if n==2 else "dizzy"),"anger threshold")
	check(pet.throw_times.is_empty(),"reset after retaliation")
	for dx in [-440,440]:
		var target:Vector2=pet.foot+Vector2(dx,-280)
		pet.aim(target)
		check(pet.facing==-sign(dx),"face cursor")
		check(pet.muzzle.distance_to(target)<pet.foot.distance_to(target),"aim toward cursor")
	for i in 105:
		pet._process(0.02)
	check(pet.mode=="idle","holster and recover")
	check(pet.look_left>0 and not pet.look_pending,"look after recovery")
	pet.facing=-1
	pet.track_cursor(pet.foot+Vector2(-90,-250),1)
	pet.update_attention(4.1)
	check(pet.look_left==0 and pet.gaze==Vector2i(-1,0),"natural head after timeout")
	pet._hover()
	pet.update_attention(0.1)
	check(pet.look_left==0,"hover cannot restart tracking")
	pet._input(grab)
	pet.release_drag()
	pet.change("land")
	pet.update_attention(5)
	check(pet.look_pending and pet.look_left==0,"landing does not consume attention")
	pet.change("sit")
	pet.update_attention(0.05)
	check(pet.look_left==4 and not pet.look_pending,"manual drop starts short look")
	pet.update_attention(3.9)
	pet.change("walk")
	pet.update_attention(0.2)
	check(pet.look_left==0,"walking does not extend attention")
	pet.seat.clear()
	pet.bounds=Rect2i(0,0,1280,720)
	pet.foot=Vector2(500,720)
	pet.windows.parse(source)
	pet.drop_at(Vector2(500,360))
	check(pet.mode=="hang","catch by hands")
	for tick in 165:
		pet._process(0.02)
	check(pet.mode=="sit" and pet.foot==Vector2(500,260),"pull up and sit")
	pet.windows.parse("99,158,260,798,550,158,798")
	pet.lost_support()
	check(pet.mode=="hang","grip on small shift")
	pet.windows.parse("")
	pet.lost_support()
	check(pet.mode=="fall" and pet.seat.is_empty(),"release moving grip")
	var hit:=false
	for tick in 100:
		pet._process(0.016)
		hit=hit or pet.tricks.impact>0
	check(hit and pet.foot.y==720,"high drop ground slam")
	for i in 8:
		var motion:=InputEventMouseMotion.new()
		motion.position=Vector2(176-10*pet.facing+(-15 if i%2 else 15),140)
		pet._input(motion)
	check(pet.tricks.affection>0 and pet.tricks.message>0,"petting and secret")
	pet.tricks.start_wall(pet)
	var low:=720.0
	var touches:=0
	for tick in 280:
		pet._process(0.02)
		low=minf(low,pet.foot.y)
		if pet.mode=="wall" and pet.foot.x==64:
			touches+=1
		if pet.mode=="idle":
			break
	check(low<300 and touches>=3 and pet.foot.y==720,"wall jumps and landing")
	pet.tricks.choose(pet,0.24)
	var before:float=pet.foot.x
	for tick in 20:
		pet._process(0.02)
	check(pet.mode=="idle" and abs(pet.foot.x-before)>240,"dash")
	check(pet.tricks.choose(pet,0.01) and pet.mode=="inspect","weapon check")
	pet.tricks.chase_until=0
	check(not pet.tricks.choose(pet,0.35),"no passive mouse chase")
	pet.tricks.chase_until=pet.active_time+10
	check(pet.tricks.choose(pet,0.35) and pet.mode=="chase","short chase")
	var pointer:Vector2=pet.foot+Vector2(42,-70)
	pet.tricks.play(pet,pointer,0.02)
	check(pet.mode=="pounce" and not pet.tricks.caught,"commit to grab")
	pet.frame=6
	pet.tricks.play(pet,pointer+Vector2(80,0),0.02)
	check(not pet.tricks.caught,"escaped pointer")
	pet.tricks.play(pet,pointer,0.02)
	check(pet.tricks.caught,"caught pointer")
	pet.advance()
	check(pet.mode=="idle" and pet.tricks.affection>0,"return after catch")
	pet.tricks.affection=0
	pet.velocity=Vector2(1200,400)
	pet.tricks.parry(pet)
	check(pet.velocity.x<0 and pet.velocity.y<0 and pet.tricks.flash>0,"parry redirect")
	pet.windows.parse(source)
	pet.drop_at(Vector2(410,260))
	pet.change("sit")
	for boot in [true,false]:
		pet.fishing.begin(pet,boot)
		check(pet.offset_y()==22 and pet.fishing.caught_boot==boot,"fish at seated height")
		for tick in 370:
			pet._process(0.02)
		check(pet.mode=="sit" and pet.foot==Vector2(410,260),"put away rod")
	pet.fishing.begin(pet,true)
	pet.windows.parse("")
	pet.lost_support()
	check(pet.mode=="fall" and pet.seat.is_empty(),"drop rod on window loss")
	pet.windows.receive("99,140,260,780,550,140,780|-1280,0,0,720|72")
	check(not pet.windows.game_active and pet.windows.level>0.3,"legacy fullscreen signal is not a game")
	pet.windows.receive("|0,0,2560,1440|-1|65535")
	pet.sync_game_visibility()
	check(not pet.concealed and pet.actor.visible,"fullscreen desktop app stays visible")
	pet.windows.receive("||0")
	check(not pet.windows.game_active and pet.windows.edges.is_empty(),"clear overlay")
	pet.change("drag")
	pet.windows.receive("|game|-1|65535")
	pet.sync_game_visibility()
	check(pet.concealed and not pet.actor.visible and pet.mode!="drag","game cancels drag and hides actor")
	var game_click:=InputEventMouseButton.new()
	game_click.pressed=true
	game_click.button_index=MOUSE_BUTTON_LEFT
	pet._input(game_click)
	check(pet.mode!="drag","no input while gaming")
	pet.windows.receive("|0,0,2560,1440|-1|65535")
	pet.sync_game_visibility()
	check(not pet.concealed and pet.actor.visible,"game to fullscreen desktop restores widget")
	pet.manual_hide=true
	pet.windows.receive("||-1|65535")
	pet.sync_game_visibility()
	check(pet.concealed,"manual game mode survives focus change")
	pet.manual_hide=false
	pet.sync_game_visibility()
	check(not pet.concealed and pet.actor.visible,"restore after gaming")
	pet.change("idle")
	for i in 5:
		pet.personality.hear(0.0,i*0.5)
		pet.personality.hear(0.7,i*0.5+0.21)
	pet.personality.tick(pet,0.12)
	check(pet.personality.nod>0,"beat response")
	pet.personality.tick(pet,0.4)
	check(pet.personality.nod==0,"head settles")
	var audio=preload("res://src/pet/personality.gd").new()
	var meter=preload("res://src/desktop/edges.gd").new()
	meter.receive("||65|65535")
	check(absf(meter.level-0.001)<0.00002,"quiet audio packet")
	for i in 40:
		audio.hear(0.0,i*0.05)
	check(audio.music_until==0,"silence")
	for i in 40:
		audio.hear(meter.level,2+i*0.05)
	check(audio.music_until>4 and audio.nod_time>0,"quiet sustained playback")
	for i in 40:
		audio.hear(0,4+i*0.05)
	check(audio.music_until<6,"music timeout")
	meter.receive("||-1|65535")
	audio.hear(meter.level,6)
	check(audio.music_until==0 and audio.nod_time==0 and audio.pulses==0,"nonmusic clears notes and beat")
	audio.hear(0.9,6.05)
	check(audio.music_until==0,"no stale beat after resume")
	for posture in ["idle","sit"]:
		pet.change(posture)
		pet.tricks.affection=0
		var center:=Vector2(176,140+pet.offset_y()*2)
		for d in [0,2,-2,1]:
			pet.pet_at(center+Vector2(0,d))
		check(pet.tricks.affection==0,"ignore jitter "+posture)
		for d in [19,-19]:
			pet.pet_at(center+Vector2(0,d))
		check(pet.tricks.affection>0,"vertical petting "+posture)
	pet.change("idle")
	for other in [Rect2i(-1440,-120,1440,900),Rect2i(1280,0,1920,1040),Rect2i(0,-940,1200,900)]:
		pet.bounds=Rect2i(0,0,1280,720)
		pet.areas.assign([pet.bounds,other])
		pet.foot=Vector2(600,720)
		check(pet.cross_screen(),"monitor jump")
		for t in 240:
			pet._process(0.02)
			if pet.mode=="land":
				break
		check(pet.bounds==other and pet.foot.y==other.end.y and pet.mode=="land","reach second screen")
	pet.areas.assign([pet.bounds])
	check(not pet.cross_screen(),"one monitor stays put")
	pet.change("idle")
	pet.facing=1
	pet.foot.x=pet.bounds.position.x+64
	pet.personality.start_peek(pet)
	for i in 114:
		pet._process(0.02)
	check(pet.mode=="idle" and pet.foot.x==pet.bounds.position.x+64,"peek and return")
	for i in 14:
		pet.tricks.stroke(pet,165+22*(i%2),pet.active_time+i*0.08)
	check(pet.personality.shy>0,"shy after many strokes")
	check(not pet.tricks.choose(pet,0.95),"high roll falls through to normal actions")
	pet.windows.parse(source)
	pet.fishing.fished=true
	pet.catch_edge(PackedInt64Array([99,140,260,780,550,410]))
	check(not pet.fishing.fished,"new grip allows another catch")
	var coins=pet.Coin.new(false)
	coins.double_coin=true
	check(coins.coin(6)==Vector2(81,71),"first coin leaves the palm")
	check(coins.second_coin(9)==Vector2(81,79),"second coin leaves the palm")
	check(coins.second_coin(coins.hit).distance_to(coins.coin(coins.hit))>15,"separate ricochet points")
	var red_wins:=0
	for roll in range(1,101):
		red_wins+=pet.duel.pick(roll)
	check(red_wins==1,"exactly one red win out of 100 possible rolls")
	for victor in [0,1]:
		var stage=load("res://src/combat/arena.gd").new()
		stage.winner=victor
		check(stage.bore("revolver")==Vector2(28,-7),"revolver muzzle at cyan front")
		check(stage.bore("shotgun")==Vector2(33,-8),"shotgun muzzle between twin bores")
		check(stage.bore("minigun")==Vector2(45,-4),"Nailgun center channel")
		check(stage.bore("rocket")==Vector2(42,-1),"launcher center")
		check(stage.bore("rail")==Vector2(44,-2),"Railcannon gap")
		stage.brain.rng.seed=42
		check(stage.brain.choose(Vector2(108,0),Vector2.ZERO,false,1,true)=="punch","point blank")
		check(stage.brain.choose(Vector2(242,0),Vector2.ZERO,false,1,true)=="kick","rush kick")
		check(stage.brain.choose(Vector2(52,39),Vector2.ZERO,true,1,false)=="clash","air collision")
		check(stage.brain.choose(Vector2(900,0),Vector2.ZERO,false,1,false)=="rocket","far rocket")
		check(stage.brain.choose(Vector2(600,0),Vector2(440,0),false,1,false)=="minigun","track movement")
		check(stage.brain.choose(Vector2(128,0),Vector2.ZERO,false,1,false)=="shotgun","close range")
		check(not stage.accept("act 1100 1 bad hit"),"invalid move")
		for lead in 2:
			for kind in ["revolver","shotgun","rocket","minigun"]:
				check(stage.accept("act 1100 %d %s hit"%[lead,kind]),"shared decision")
				check(stage.weapon(lead,1.3)==kind and stage.weapon(1-lead,1.3)=="","weapon authority")
		for variant in 3:
			stage.ending=variant
			check(stage.weapon(victor,16.9)==["revolver","rocket","rail"][variant],"finisher")
		stage.role=1-victor
		stage.time=stage.hit_at
		check(stage.defeated(),"finisher hits losing side")
		stage.role=victor
		check(not stage.defeated(),"victor stays")
		stage.target=Vector2(900,720)
		pet.seat.clear()
		pet.bounds=Rect2i(0,0,1280,720)
		pet.foot=Vector2(280,720)
		pet.windows.parse("101,100,240,780,610,100,780;102,820,400,1200,680,820,1200")
		var edge:PackedInt64Array=stage.platform(pet)
		check(not edge.is_empty() and pet.windows.supports(edge),"fight uses visible window")
		stage.reserved=Vector2(edge[5],edge[2])
		var alt:PackedInt64Array=stage.platform(pet)
		check(not alt.is_empty() and Vector2(alt[5],alt[2]).distance_to(stage.reserved)>150,"avoid shared landing")
		stage.reserved=Vector2.INF
		pet.seat=edge
		pet.foot=Vector2(edge[5],edge[2])
		var below:PackedInt64Array=stage.platform(pet)
		check(not below.is_empty() and edge[0]!=below[0],"switch between windows")
		pet.launch_to(below)
		pet.frame=4
		for k in 100:
			if pet.flying:
				pet.fly(0.02)
		check(not pet.flying and pet.foot.y==below[2],"downward hop lands")
		pet.windows.parse("")
		check(stage.platform(pet).is_empty(),"floor fallback")
		stage.role=0
		stage.target=pet.foot+Vector2(62,0)
		stage.accept("act 1000 1 punch hit")
		stage.time=1.29
		stage.exchange(pet,1.27)
		check(stage.freeze==0,"no early hitstop")
		stage.time=1.32
		stage.exchange(pet,1.29)
		check(stage.freeze>0 and stage.flinch>0,"impact at contact")
		stage.freeze=0
		stage.target.x+=240
		stage.exchange(pet,1.29)
		check(stage.freeze==0,"miss out of range")
		for defense in ["parry","dodge","cover"]:
			var counter=stage.Brain.new()
			counter.attacker=victor
			counter.reaction=defense
			var answer:String=counter.decide(3.0,[Vector2.ZERO,Vector2(500,100)],[false,false],[false,false],victor)
			check(answer.get_slice(" ",2)==str(1-victor),"counter after "+defense)
			if defense=="cover":
				check(answer.get_slice(" ",3)=="rocket","high ground rocket")
		var combo=stage.Brain.new()
		combo.attacker=victor
		combo.previous="kick"
		var follow:String=combo.decide(3.0,[Vector2.ZERO,Vector2(240,0)],[false,false],[false,false],victor)
		check(follow.begins_with("act 3120 %d shotgun"%victor),"kick to shotgun")
		var nails=load("res://src/combat/arena.gd").new()
		nails.accept("act 1000 1 minigun hit")
		nails.time=nails.trigger+0.04
		nails.exchange(pet,nails.trigger-0.01)
		check(nails.impacts.is_empty(),"nail still travelling")
		nails.time=nails.trigger+0.081
		nails.exchange(pet,nails.trigger+0.04)
		check(nails.impacts.size()==1,"nail connects")
		var guard=load("res://src/combat/arena.gd").new()
		guard.role=victor
		guard.accept("act 1000 %d rocket parry"%(1-victor))
		var contact:float=guard.trigger+guard.Brain.FLIGHT
		guard.time=contact
		guard.exchange(pet,contact-0.01)
		check(guard.parried==contact and guard.freeze>=0.12 and guard.impacts.is_empty(),"intercept at glove")
		guard.role=1-victor
		guard.time=contact+guard.Brain.RETURN_TIME
		guard.exchange(pet,guard.time-0.01)
		check(guard.impacts.size()==1 and is_equal_approx(guard.stop,guard.time+0.28),"rocket reflected once before recovery")
		var tactics=stage.Brain.new()
		tactics.rng.seed=12
		check(tactics.choose(Vector2(340,0),Vector2.ZERO,false,1,true,0)=="kick","V1 rush range")
		check(tactics.choose(Vector2(340,0),Vector2.ZERO,false,1,true,1)!="kick","V2 keeps distance")
		tactics.last_defense[1]="parry"
		check(tactics.choose(Vector2(900,0),Vector2.ZERO,false,1,false,0)!="rocket","adapt to deflections")
		tactics.last_defense[1]="cover"
		check(tactics.choose(Vector2(470,-180),Vector2.ZERO,false,1,false,0)=="rocket","break cover")
		tactics.last_defense[1]="dodge"
		check(tactics.choose(Vector2(440,0),Vector2.ZERO,false,1,false,0)=="minigun","track evasive target")
		var adaptive=stage.Brain.new()
		adaptive.rng.seed=42
		adaptive.remember(victor,"punch","parry")
		adaptive.remember(victor,"kick","parry")
		check(adaptive.anticipation(victor,"punch")>0.15 and adaptive.anticipation(1-victor,"punch")==0,"separate opponent patterns")
		check(adaptive.choose(Vector2(145,0),Vector2.ZERO,false,3,true,victor) not in ["punch","kick"],"punished rush changes tactics")
		for k in 4:
			adaptive.remember(victor,"revolver","dodge")
		check(adaptive.anticipation(victor,"kick")==0 and adaptive.anticipation(victor,"revolver")<0.3,"forget old reads and cap prediction")
		check(adaptive.choose(Vector2(450,0),Vector2.ZERO,false,4,false,victor)=="minigun","sustained evasion draws tracking fire")
		var fresh=stage.Brain.new()
		check(fresh.anticipation(victor,"revolver")==0,"history resets per duel")
		check(stage.pace(15.0)==1 and stage.pace(stage.salute_at)==1,"normal speed outside finale")
		check(stage.pace(stage.fire_at)>stage.pace(stage.hit_at) and stage.pace(stage.hit_at)<0.16,"decelerate through contact")
		check(stage.pace(stage.breakup_at)<stage.pace(stage.hit_at+0.3),"fragments accelerate after contact")
		var show=load("res://src/combat/arena.gd").new()
		show.role=victor
		show.winner=victor
		check(show.weapon(victor,-show.INTRO)=="","unarmed at first sight")
		check(show.weapon(0,-0.6)=="revolver" and show.weapon(1,-0.6)=="shotgun","opening draw")
		check(show.weapon(victor,18.4)=="revolver" and show.weapon(1-victor,18.4)=="","only victor spins")
		check(show.weapon(victor,show.end_at)=="","holster before restore")
		var points:=[Vector2(340,400),Vector2(555,400)]
		var flags:=[false,false]
		var msg_air:String=show.brain.decide(1.0,points,flags,flags,0,true)
		check(show.accept(msg_air) and show.attack=="launch","launch in open lane")
		show.target=Vector2(419 if victor==0 else 340,400)
		pet.seat.clear()
		pet.flying=false
		pet.foot=Vector2(340 if victor==0 else 419,400)
		pet.change("idle")
		show.time=show.trigger-0.01
		show.step(pet,show.trigger+0.01)
		check(show.connected and show.airborne_combo==(victor==1),"launch on contact")
		show.step(pet,show.trigger+0.41)
		check(pet.mode=="jump" and pet.foot.y>=148 and pet.foot.y<400,"air pursuit with clearance")
		check(show.weapon(0,show.time)=="revolver" and show.last_shot(0,show.time)<0.02,"first volley")
		show.step(pet,show.trigger+0.64)
		check(show.last_shot(0,show.time)<0.02 and show.freeze>0,"second volley")
		show.step(pet,show.trigger+1.04)
		check(not show.airborne_combo and pet.mode=="land" and pet.foot.y==400,"combo lands")
		pet.change("idle")
		var bank=load("res://src/combat/arena.gd").new()
		bank.role=victor
		var old_bounds:Rect2i=pet.bounds
		pet.bounds=Rect2i(-1280,-80,1280,720)
		var starts:=[Vector2(-1080,640),Vector2(-200,640)]
		var wall_msg:String=bank.brain.decide(1.0,starts,flags,flags,victor,false,pet.bounds)
		check(bank.accept(wall_msg) and bank.attack=="wallshot" and bank.shooter==victor,"wall shot on either monitor edge")
		var blocked=stage.Brain.new()
		check(not blocked.decide(1.0,starts,[true,true],flags,victor,false,pet.bounds).contains("wallshot"),"no wall jump through a window")
		check(not bank.brain.decide(3.2,starts,flags,flags,victor,false,pet.bounds).contains("wallshot"),"wall recovery")
		pet.foot=starts[victor]
		bank.target=starts[1-victor]
		bank.step(pet,bank.start+0.01)
		bank.step(pet,bank.start+0.36)
		check(bank.bracing() and pet.foot.x==(-1216 if victor==0 else -64),"push off facing wall")
		bank.step(pet,bank.trigger)
		check(bank.weapon(victor,bank.time)=="revolver" and bank.lowered==0 and pet.foot.y<640,"first wall shot fully drawn")
		bank.step(pet,bank.trigger+0.25)
		check(bank.lowered>0.99 and bank.weapon(victor,bank.time)=="shotgun","swap hidden at wrist")
		bank.step(pet,bank.trigger+bank.interval)
		check(bank.lowered==0 and bank.current_muzzle.is_finite() and pet.foot.y<640,"second wall shot fully drawn")
		bank.step(pet,bank.start+1.36)
		check(not bank.airborne_combo and pet.mode=="land" and pet.foot.y==640 and pet.bounds.has_point(Vector2i(pet.foot)-Vector2i.DOWN),"wall landing")
		for gun in stage.Brain.GUNS:
			bank.accept("act 4000 %d %s hit"%[victor,gun])
			check(bank.holster(bank.start)>0.99 and bank.holster(bank.stop)>0.99,"lower "+gun)
			for n in bank.count:
				check(bank.holster(bank.trigger+n*bank.interval)==0,"muzzle clear "+gun)
		pet.bounds=old_bounds
		pet.change("idle")
		var route=load("res://src/combat/arena.gd").new()
		route.target=Vector2(1190,720)
		pet.windows.parse("31,90,480,420,700,90,420;32,450,300,740,700,450,740;33,770,410,1070,700,770,1070")
		pet.foot=Vector2(200,720)
		pet.seat.clear()
		route.time=1
		route.vault(pet,PackedInt64Array([31,90,480,420,700,200]))
		pet.frame=4
		pet.fly(2)
		check(route.parkour(pet) and pet.mode=="land","absorb parkour landing")
		route.time+=0.12
		check(route.parkour(pet) and not route.runup.is_empty(),"run along the ledge")
		var removed:int=route.runup[0]
		pet.windows.parse("31,90,480,420,700,90,420;"+("33,770,410,1070,700,770,1070" if removed==32 else "32,450,300,740,700,450,740"))
		route.time+=0.32
		check(route.parkour(pet) and pet.flying and pet.seat[0]!=removed and pet.seat[0]!=31,"reroute at takeoff")
		pet.frame=4
		pet.fly(2)
		route.parkour(pet)
		route.time+=0.12
		check(not route.parkour(pet) and not pet.flying,"avoid revisiting window")
		pet.windows.parse("")
		pet.seat.clear()
		pet.change("idle")
		var defense=load("res://src/combat/arena.gd").new()
		defense.role=victor
		defense.target=pet.foot+Vector2(76,0)
		check(not defense.accept("act 1000 0 shotgun riposte"),"reject invalid double defense")
		for kind in ["kick","punch","shotgun","wallshot"]:
			var reply:="riposte" if kind=="wallshot" else "parry"
			defense.accept("act 1000 %d %s %s"%[1-victor,kind,reply])
			if kind=="wallshot":
				defense.time=defense.trigger
				defense.exchange(pet,defense.time-0.02)
				check(defense.impacts.is_empty() and defense.freeze<0.06,"wall first shot evaded")
			defense.time=defense.defense_time()
			defense.update_aim(pet)
			defense.exchange(pet,defense.time-0.02)
			check(defense.parried==defense.time and defense.guard>0.99 and defense.impacts.is_empty(),"guard "+kind)
			defense.role=1-victor
			defense.exchange(pet,defense.time-0.02)
			check(defense.freeze==defense.PARRY_STOP,"shared hitstop "+kind)
			if kind in ["shotgun","wallshot"]:
				check(defense.impacts.is_empty(),"no early reflected hit "+kind)
				var contact_time:float=defense.time
				defense.time+=defense.Brain.PELLET_RETURN
				defense.exchange(pet,contact_time)
				defense.exchange(pet,defense.time)
			check(defense.impacts.size()==1,"counter lands "+kind)
			defense.impacts.clear()
			defense.role=victor
		defense.accept("act 3000 %d rocket dodge"%(1-victor))
		defense.time=defense.trigger+defense.Brain.FLIGHT
		defense.exchange(pet,defense.time-0.04)
		check(defense.impacts.is_empty() and defense.freeze<0.06,"rocket evade")
		defense.accept("act 5000 %d revolver dodge"%(1-victor))
		defense.step(pet,defense.trigger-0.11)
		check(not defense.dodged,"no early dodge")
		defense.step(pet,defense.trigger+0.01)
		check(defense.dodged and defense.impacts.is_empty(),"evade at contact")
		defense.step(pet,defense.trigger+0.34)
		check(defense.impacts.size()==1,"second bullet can hit")
		pet.change("idle")
		var surf=load("res://src/combat/arena.gd").new()
		surf.role=victor
		var floor_points:=[Vector2(180,720),Vector2(1100,720)]
		pet.foot=floor_points[victor]
		surf.target=floor_points[1-victor]
		var order:String=surf.brain.decide(3.0,floor_points,flags,flags,victor,false,pet.bounds)
		check(surf.accept(order) and surf.attack=="surf","rocket ride from either side")
		check(not surf.brain.decide(6.5,floor_points,flags,flags,victor,false,pet.bounds).contains("surf"),"ride cooldown")
		var restricted=surf.Brain.new()
		check(not restricted.decide(3.0,floor_points,[true,true],flags,victor,false,pet.bounds).contains("surf"),"no surfing from window ledges")
		surf.step(pet,surf.start+0.12)
		check(surf.weapon(victor,surf.time)=="rocket","draw launcher")
		surf.step(pet,surf.start+0.30)
		check(surf.airborne_combo and not surf.riding() and pet.foot.y<720,"jump onto rocket")
		surf.step(pet,surf.start+0.70)
		check(surf.riding() and surf.weapon(victor,surf.time)=="","balanced ride")
		var boarded:Vector2=pet.foot
		surf.step(pet,surf.trigger-0.01)
		check(surf.riding() and pet.foot.distance_to(surf.target)<boarded.distance_to(surf.target),"ride closes distance")
		surf.step(pet,surf.trigger+0.02)
		check(not surf.riding() and surf.airborne_combo,"release before landing")
		surf.step(pet,surf.trigger+0.56)
		check(not surf.airborne_combo and pet.mode=="land" and pet.foot.y==720,"return to floor")
		check(is_equal_approx(surf.defense_time(),surf.trigger+surf.Brain.FLIGHT),"surf rocket timing")
		pet.change("idle")
		var axis:=1 if victor==0 else -1
		var hand:=Vector2(-1140 if victor==0 else -140,100)
		var bank_points:=preload("res://src/combat/ricochet.gd").layout(hand,hand+Vector2(axis*950,30),Rect2i(-1280,-80,1280,800),axis)
		check(bank_points.size()==3,"three coins")
		check(bank_points[1].y>=-80+48,"coin flare headroom")
		var shield=load("res://src/combat/arena.gd").new()
		shield.shooter=victor
		shield.role=1-victor
		shield.time=1.5
		shield.deflect(pet,"shotgun")
		check(shield.parried==1.5 and shield.freeze>0,"defender parry flash")
		shield.role=victor
		shield.time=2.0
		shield.deflect(pet,"shotgun")
		check(shield.parried==1.5 and shield.impacts.is_empty(),"only defender flashes")
		for k in 3:
			var coin_pt:=bank_points[k]
			check(Rect2(-1256,-57,1232,750).has_point(coin_pt) and (coin_pt.x-hand.x)*axis>0,"safe toss on offset monitor")
			check(preload("res://src/combat/ricochet.gd").toss(hand,coin_pt,k,surf.Chain.CONTACT[k]).is_equal_approx(coin_pt),"ricochet contact")
		check(is_equal_approx(surf.fire_at+surf.Chain.CONTACT[3],surf.hit_at),"last ricochet hits on time")
		var distribution:=[0,0,0,0,0]
		for roll in range(1,101):
			distribution[pet.duel.finish_kind(roll)]+=1
		check(distribution==[30,30,30,5,5],"host finisher weights")
		for side in 2:
			pet.change("idle")
			pet.foot=floor_points[side]
			var power=load("res://src/combat/arena.gd").new()
			power.role=side
			power.winner=victor
			power.target=floor_points[1-side]
			check(power.accept("act 1000 %d boost hit"%victor),"boost sync")
			power.step(pet,power.trigger+0.01)
			check(power.weapon(victor,power.time)=="shotgun","shotgun before boost")
			var contact_time:float=power.trigger+power.Brain.PUNCH_DELAY
			power.step(pet,contact_time+0.001)
			check(power.freeze>0 and power.impacts.is_empty(),"punch before impact")
			if side==victor:
				check(power.strike>0.9 and power.weapon(victor,power.time)=="","punch replaces gun")
			power.step(pet,contact_time+power.Brain.BOOST_FLIGHT+0.001)
			power.step(pet,power.time+0.01)
			check(power.impacts.size()==int(side!=victor),"single boost impact")
			for fin in [3,4]:
				power.ending=fin
				check(power.weapon(victor,16.8)==("rocket" if fin==3 else "rail"),"rare finisher arm")
		var late=load("res://src/combat/arena.gd").new()
		var late_msg:String=late.brain.decide(14.64,floor_points,flags,flags,victor)
		check(late.accept(late_msg) and late.attack=="shotgun" and late.stop<=15.42,"short exchange fits before finale")
		check(late.brain.decide(14.66,floor_points,flags,flags,victor)=="","no overlap with finale")
		for fin in 5:
			var chase=load("res://src/combat/arena.gd").new()
			chase.role=1-victor
			chase.winner=victor
			chase.ending=fin
			chase.target=floor_points[victor]
			pet.foot=floor_points[1-victor]
			pet.seat.clear()
			pet.flying=false
			pet.change("idle")
			chase.time=chase.fire_at-0.15
			chase.move(pet)
			check(pet.mode=="run","defender keeps moving before shot")
			var before_motion:Vector2=pet.foot
			pet.move_along_edge(0.04)
			chase.step(pet,chase.hit_at-0.01)
			check(pet.foot!=before_motion and pet.mode=="run","running through slow motion")
			for pose in ["slide","jump","fall"]:
				pet.change(pose)
				pet.frame=5
				chase.move(pet)
				check(pet.mode==pose and pet.frame==5,"preserve "+pose+" in finale")
			chase.step(pet,chase.hit_at)
			check(chase.defeated() and pet.mode=="fall" and pet.frame==5,"impact in airborne pose")
			chase.target_sliding=true
			check(chase.target_core()==chase.target-Vector2(0,32),"finisher tracks slide")
		pet.change("idle")
		var planner=stage.brain
		var second=load("res://src/combat/arena.gd").new()
		var decisions:=0
		var consistent:=true
		for tick in 930:
			var t:=tick/60.0
			var msg:String=planner.decide(t,[Vector2(200,720),Vector2(600+340*sin(t*2),720)],[false,false],[false,false],victor)
			if msg!="":
				decisions+=1
				consistent=consistent and stage.accept(msg) and second.accept(msg) and stage.trigger==second.trigger and stage.stop<=15.42
		check(consistent and decisions>=6,"shared decisions through finisher")
		pet.seat.clear()
	pet.windows.parse("99,140,260,780,550,140,780")
	for x in [195,720]:
		var mobile=load("res://src/combat/arena.gd").new()
		mobile.role=1
		mobile.target=Vector2(450,720)
		mobile.accept("act 1000 0 minigun cover")
		pet.change("idle")
		pet.seat=PackedInt64Array([99,140,260,780,550,x])
		pet.foot=Vector2(x,260)
		mobile.time=mobile.trigger+0.09
		mobile.move(pet)
		check(pet.mode=="run" and pet.forward_room(pet.travel_lane())>120,"move into cover span")
		pet.move_along_edge(0.05)
		check(mobile.cover_valid(pet) and absf(pet.foot.x-x)>10,"relocate without losing cover")
		pet.change("idle")
	for x in [195,720]:
		pet.seat=PackedInt64Array([99,140,260,780,550,x])
		pet.foot=Vector2(x,260)
		pet.fishing.begin(pet,false)
		var bx:float=x+2*pet.facing*(pet.fishing.bucket_x-84)
		check(bx>=164 and bx<=756,"bucket rests on visible window lip")
	for room in [0,12,24,36,40,48,72,200]:
		var lift:int=pet.leg_clearance(1080,1080-room)
		check(lift+room>=40 and (room<40 or lift==0),"boot margin %d"%room)
	for cap in [true,false]:
		pet.holiday.enabled=cap
		pet.change("sleep")
		check(pet.visible_region().encloses(Rect2(92,116,168,152)),"both dream bubble directions")
		pet.change("inspect")
		check(pet.visible_region().encloses(Rect2(115,102,122,134)),"inspect clearance")
		pet.change("fall")
		check(pet.visible_region().encloses(Rect2(118,64,116,174)),"fast fall lines")
	pet.seat.clear()
	pet.foot=Vector2(500,720)
	pet.change("idle")
	pet.tricks.affection=0
	pet.tricks.message=0
	pet.active_time=30
	pet.personality.music_start=20
	pet.personality.music_until=31
	check(not pet.personality.dance_ready(pet),"short audio")
	pet.personality.music_start=10
	check(pet.personality.dance_ready(pet),"long playback")
	pet.personality.start_dance(pet)
	check(pet.mode=="dance" and pet.limit==64,"dance steps")
	pet.personality.hear(-1,30)
	pet.personality.tick(pet,0.05)
	check(pet.mode=="idle","pause cancels dance")
	pet.change("dance")
	pet.frame=24
	pet.personality.tick(pet,0.05)
	check(pet.mode=="dance" and pet.limit==29,"ease out interrupted dance")
	pet.frame=25
	pet.personality.tick(pet,0.05)
	check(pet.limit==29,"dance release deadline stays fixed")
	for j in 12:
		pet.change("doze")
		pet.frame=j
		pet.request("idle")
		check(pet.mode=="wake" and pet.frame==pet.WAKE_FROM_DOZE[j],"wake from partial doze")
	pet.change("idle")
	pet.change("run")
	check(pet.turn_clip()=="sit_down","fold wings before running")
	pet.frame=1
	check(pet.turn_clip()=="jump","turn to profile")
	pet.frame=3
	check(pet.turn_clip()=="","run unobstructed after turn")
	pet.change("idle")
	check(pet.turn_clip()=="slide","braking from run")
	pet.change("land")
	pet.advance()
	check(pet.turn_clip()=="sit_down","open wings after landing")
	pet.change("idle")
	pet.catch_edge(PackedInt64Array([99,140,260,780,550,500]))
	pet.tricks.slip=true
	pet.frame=12
	pet.hang_step()
	check(pet.foot==Vector2(500,362),"hand locked to lip")
	pet.frame=19
	pet.hang_step()
	check(pet.mode=="fall" and pet.seat.is_empty(),"slipped off")
	pet.windows.parse(lower)
	pet.bounds=Rect2i(0,0,1280,720)
	for tick in 45:
		pet._process(0.016)
	check(not pet.seat.is_empty() and pet.seat[0]==102,"slip lands on lower window")
	pet.release_seat()
	pet.change("idle")
	pet.bounds=Rect2i(0,0,1280,720)
	pet.foot=Vector2(432,720)
	pet.windows.parse(upper+";"+lower)
	check(pet.windows.target(pet.bounds,pet.foot)[0]==102,"closer lip beats first HWND")
	check(pet.windows.target(pet.bounds,pet.foot,102)[0]==101,"vary similar perches")
	pet.windows.parse(source)
	pet.seat=pet.windows.target(pet.bounds,pet.foot)
	pet.foot=Vector2(432,260)
	pet.change("idle")
	pet.windows.parse("99,140,260,680,645,140,680")
	check(pet.windows.supports(pet.seat),"stable lip after resize")
	pet.windows.parse("99,140,260,460,645,140,460")
	check(not pet.windows.supports(pet.seat),"resize under boots invalidates lip")
	pet.windows.parse("99,140,370,680,645,140,680;"+lower)
	pet.lost_support()
	for tick in 55:
		pet._process(0.016)
	check(not pet.seat.is_empty() and pet.seat[0]==102 and pet.foot.y==460,"fall past moving HWND onto next visible edge")
	pet.release_seat()
	pet.foot=Vector2(110,720)
	pet.bounds=Rect2i(0,0,3840,720)
	pet.launch_to(PackedInt64Array([108,3200,580,3580,690,3300]))
	check((3300-pet.foot.x)/(pet.ascent+pet.descent)<=1051,"wide desktop jump speed")
	for side in 2:
		var prediction=preload("res://src/combat/tactics.gd").new()
		prediction.rng.seed=17
		check(prediction.choose(Vector2(320,0),Vector2(560,0),false,1,true,side)=="minigun","track retreat instead of whiffing")
		check(prediction.choose(Vector2(320,0),Vector2(-560,0),false,1,false,side)=="shotgun","intercept fast approach")
		prediction.decide(0.0,[Vector2.ZERO,Vector2(300,0)],[false,false],[false,false],side)
		prediction.decide(0.1,[Vector2.ZERO,Vector2(1200,0)],[false,false],[false,false],side)
		check(prediction.speed[1]==Vector2.ZERO,"screen jumps do not bias tracking")
	var bar_up:=Rect2i(0,0,2560,1368)
	var bar_down:=Rect2i(0,0,2560,1440)
	pet.bounds=bar_up
	pet.areas.assign([bar_down])
	var arc_before:Vector2=pet.foot
	pet.apply_work_areas()
	check(pet.flying and pet.mode=="jump" and pet.foot==arc_before,"auto-hide preserves jump")
	pet.flying=false
	pet.seat=PackedInt64Array([99,140,260,780,550,500])
	pet.foot=Vector2(500,260)
	pet.change("sit")
	pet.frame=17
	for height in [1368,1440,1438,1368]:
		pet.areas.assign([Rect2i(0,0,2560,height)])
		pet.apply_work_areas()
		check(pet.mode=="sit" and pet.frame==17 and pet.foot==Vector2(500,260) and not pet.seat.is_empty(),"taskbar preserves seat and frame")
	pet.seat.clear()
	pet.foot=Vector2(500,1368)
	pet.change("sleep")
	pet.areas.assign([bar_down])
	pet.apply_work_areas()
	check(pet.mode=="sleep" and pet.foot.y==1440 and pet.floor_offset==-72,"sleep follows floor without snapping")
	pet.areas.assign([bar_up])
	pet.apply_work_areas()
	check(pet.mode=="sleep" and pet.floor_offset==0 and pet.foot.y==1368,"rapid taskbar reversal")
	pet.windows.parse("0,0,1368,2560,1440,0,2560")
	pet.check_rest_support()
	check(pet.mode=="sleep","visible bar supports sleep")
	pet.windows.parse("")
	pet.check_rest_support()
	check(pet.mode=="wake","wake when bar disappears")
	pet.advance()
	pet.advance()
	check(pet.mode=="idle","stand after bar disappears")
	pet.windows.parse("0,0,1439,2560,1511,0,2560")
	pet.change("sit")
	pet.check_rest_support()
	check(pet.mode=="stand_up","sliding bar cannot support seat")
	pet.advance()
	pet.windows.parse("0,0,1368,2560,1440,700,2560")
	check(not pet.can_sit(),"covered section cannot support seat")
	pet.mode="fall"
	pet.foot.y=900
	pet.areas.assign([bar_down])
	pet.apply_work_areas()
	check(pet.mode=="fall" and pet.foot.y==900,"fall continues through taskbar change")
	print("V1 checks ",count," failed ",failed)
	pet.queue_free()
	quit(1 if failed else 0)



