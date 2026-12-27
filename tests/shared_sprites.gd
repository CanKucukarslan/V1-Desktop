extends SceneTree
const Arena=preload("res://src/combat/arena.gd")
func _initialize():
	run.call_deferred()
func run():
	var vp:=SubViewport.new()
	vp.size=preload("res://src/combat/duel.gd").FIGHT_SIZE
	vp.transparent_bg=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var p=load("res://src/pet/pet.tscn").instantiate()
	p.headless=true
	vp.add_child(p)
	p.set_process(false)
	p.headless=true
	p.foot=Vector2(400,600)
	Engine.max_fps=0
	OS.low_processor_usage_mode=false
	var checked:=0
	var errors:=0
	var aimed:=0
	var mismatches:=0
	var lenses:=0
	# Compare the actual handoff frames, including the jaw, shoulder caps and hat.
	var transitions:=0
	for side in [-1,1]:
		p.facing=side
		for hat in [false,true]:
			p.holiday.enabled=hat
			for pair in [["dance",0],["dance",63],["pounce",0],["pounce",23],["hang",23]]:
				p.mode="climb" if pair[0]=="hang" else "idle"
				p.frame=4 if p.mode=="climb" else 0
				p.move_pet()
				p.actor.queue_redraw()
				await RenderingServer.frame_post_draw
				var reference=vp.get_texture().get_image().get_data()
				p.change(pair[0])
				p.frame=pair[1]
				p.move_pet()
				p.actor.queue_redraw()
				await RenderingServer.frame_post_draw
				if vp.get_texture().get_image().get_data()!=reference:
					errors+=1
					print("Handoff mismatch ",pair,side,hat)
				transitions+=1
	print("Playful transitions ",transitions," errors ",errors)
	for team in 2:
		p.actor.material=Arena.red_material() if team==1 else null
		var a=Arena.new()
		a.role=team
		a.target=Vector2(200,600)
		for clip in Arena.AIM:
			p.mode=clip
			var count:int=p.sheets[clip].get_width()/64
			assert(Arena.GRIPS[clip].size()==3*count)
			for j in count:
				p.frame=j
				p.holiday.enabled=j%2==0
				p.duel.arena=null
				p.move_pet()
				p.actor.queue_redraw()
				await RenderingServer.frame_post_draw
				var expected=vp.get_texture().get_image().get_data()
				p.duel.arena=a
				p.move_pet()
				p.actor.queue_redraw()
				await RenderingServer.frame_post_draw
				var actual=vp.get_texture().get_image().get_data()
				checked+=1
				if expected!=actual:
					print("Mismatch ",team," ",clip," ",j)
					errors+=1
					mismatches+=1
		for kind in Arena.Arsenal.ART:
			a.winner=team
			a.ending=2
			if kind=="rail":
				a.time=16.55
			else:
				if not a.accept("act 1000 %d %s hit"%[team,kind]):
					errors+=1
				a.time=a.trigger+0.001
			p.duel.elapsed=a.time
			for clip in Arena.AIM:
				p.mode=clip
				for j in p.sheets[clip].get_width()/64:
					p.frame=j
					p.holiday.enabled=j%2==0
					for y in [150,600,1050]:
						a.target=Vector2(200 if team==0 else 600,y)
						p.move_pet()
						p.actor.queue_redraw()
						await RenderingServer.frame_post_draw
						var rendered:=vp.get_texture().get_image()
						var box:=rendered.get_used_rect()
						# A raised stock used to hide the entire lens while sliding.
						if clip=="slide" and j in range(3,13):
							var eye:Array=p.Jaw.POINTS.slide[j]
							var lens:Vector2=p.actor.transform*Vector2(57+eye[0],58+eye[1])
							var lit:=0
							for dy in range(-4,5):
								for dx in range(-4,5):
									var pixel:=rendered.get_pixelv(Vector2i(lens)+Vector2i(dx,dy))
									if pixel.r>0.92 and pixel.g>0.78 and pixel.b<0.65:
										lit+=1
							lenses+=1
							if lit<12:
								errors+=1
								if errors<=6:print("Lens occluded ",team," ",kind," ",j," ",y," ",lit)
						aimed+=1
						if box.position.y==0 or not box.has_area() or not p.visible_region().encloses(Rect2(box)) or not a.current_muzzle.is_finite() or a.weapon(team,a.time)!=kind:
							errors+=1
							if errors<=6:
								print("Bad pose ",kind," ",team," ",clip," ",j," ",y," ",box)
	# The rear wing bank must not jump into a different stance when the
	# foreground arm blocks, strikes, draws a gun or takes a hit.
	var samples:=0
	for team in 2:
		p.duel.role=team
		p.actor.material=Arena.red_material() if team else null
		for side in [-1,1]:
			p.facing=side
			var bank:=Rect2i(200 if side==1 else 104,116,48,120)
			for pose in [["idle",0],["walk",2],["run",3],["jump",8],["fall",4],["land",2],["slide",6]]:
				p.mode=pose[0]
				p.frame=pose[1]
				p.holiday.enabled=false
				p.duel.arena=null
				p.move_pet()
				p.actor.queue_redraw()
				await RenderingServer.frame_post_draw
				var reference:=vp.get_texture().get_image().get_region(bank).get_data()
				for action in ["guard","punch","revolver","flinch"]:
					var a=Arena.new()
					a.role=team
					a.target=p.foot-Vector2(side*300,0)
					p.duel.arena=a
					if action=="guard":
						assert(a.accept("act 1000 %d shotgun parry"%(1-team)))
					elif action!="flinch":
						assert(a.accept("act 1000 %d %s hit"%[team,action]))
					for delta in [-0.18,-0.07,0.0,0.11,0.23]:
						a.time=2.0 if action=="flinch" else a.trigger+delta
						a.flinch=a.arc(delta,-0.18,0.23) if action=="flinch" else 0.0
						p.duel.elapsed=a.time
						p.move_pet()
						p.actor.queue_redraw()
						await RenderingServer.frame_post_draw
						samples+=1
						if vp.get_texture().get_image().get_region(bank).get_data()!=reference:
							errors+=1
							if errors<8:print("Wing mismatch ",team," ",side," ",pose," ",action," ",delta)
	print("Combat wing samples ",samples," slide lenses ",lenses)
	print("Weapon poses ",aimed," total errors ",errors)
	print("Identical movement frames ",checked-mismatches," / ",checked)
	quit(1 if errors else 0)
