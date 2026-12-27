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
						var box:=vp.get_texture().get_image().get_used_rect()
						aimed+=1
						if box.position.y==0 or not box.has_area() or not p.visible_region().encloses(Rect2(box)) or not a.current_muzzle.is_finite() or a.weapon(team,a.time)!=kind:
							errors+=1
							if errors<=6:
								print("Bad pose ",kind," ",team," ",clip," ",j," ",y," ",box)
	print("Weapon poses ",aimed," total errors ",errors)
	print("Identical movement frames ",checked-mismatches," / ",checked)
	quit(1 if errors else 0)
