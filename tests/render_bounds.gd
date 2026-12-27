extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var vp:=SubViewport.new()
	vp.size=Vector2i(360,292)
	vp.transparent_bg=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var p=load("res://src/pet/pet.tscn").instantiate()
	p.headless=true
	vp.add_child(p)
	p.headless=true
	p.set_process(false)
	p.foot=Vector2(600,720)
	p.bounds=Rect2i(0,0,1280,720)
	Engine.max_fps=0
	OS.low_processor_usage_mode=false
	seed(2207)
	var errors:=0
	var tested:=0
	for clip in p.PERIOD:
		for hat in [false,true]:
			p.holiday.enabled=hat
			p.change(clip)
			p.personality.dreaming=true
			p.personality.music_until=5
			p.personality.listening=clip in ["idle","sit"]
			p.tricks.slamming=clip=="fall"
			p.tricks.impact=0.20 if clip=="land" else 0.0
			p.personality.shy=0
			p.look_left=0
			if clip=="coin":
				p.shot=p.Coin.new(false)
				p.shot.double_coin=true
				p.shot.height=67
				p.shot.reach=30
				p.limit=p.shot.length
			var count:int=mini(p.limit,100)
			if clip in ["dance","pounce","hang","wall","balance","peek","chase","dash","inspect"]:
				count=p.tricks.LIMITS[clip]
			if clip in ["drag","fall","idle","run","walk"]:
				count=p.sheets[clip].get_width()/64
			var box:=Rect2i()
			var lost:=0
			for side in [-1,1]:
				p.facing=side
				for j in count:
					p.frame=j
					p.tricks.slip=side<0
					p.tricks.caught=side<0
					p.personality.nod=j%4 if p.personality.listening else 0
					if clip=="fall" and hat:
						p.tossed=true
						p.spin_duration=1
						p.turns=1
						p.spin_time=j/float(count)
					p.move_pet()
					p.actor.queue_redraw()
					await RenderingServer.frame_post_draw
					var r:=vp.get_texture().get_image().get_used_rect()
					if r.has_area():
						box=r if not box.has_area() else box.merge(r)
						if not p.visible_region().encloses(Rect2(r)):
							lost+=1
						tested+=1
					p.tossed=false
			print(clip," ",hat," ",box.position," ",box.end," outside ",lost)
			errors+=lost
	print("Rendered ",tested," outside ",errors)
	quit(1 if errors else 0)
