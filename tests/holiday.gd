extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var p=load("res://src/pet/pet.tscn").instantiate()
	root.add_child(p)
	p.set_process(false)
	var saved:bool=p.holiday.enabled
	var checks:=0
	var failures:=0
	for enabled in [true,false]:
		if enabled!=p.holiday.enabled:
			p.action(2)
		for mode in ["idle","sit","walk","doze","sleep","wake","stand_up","sit_down","jump","drag","land","climb","slide","run"]:
			p.change(mode)
			for frame in int(p.sheets[mode].get_width()/64):
				p.frame=frame
				p.actor.queue_redraw()
				p.move_pet()
				await RenderingServer.frame_post_draw
				var img:=root.get_texture().get_image()
				var edge:=root.mouse_passthrough_polygon[0].y
				var red:=0
				var area:=img.get_used_rect()
				for y in range(area.position.y,area.end.y):
					for x in range(area.position.x,area.end.x):
						var pixel:=img.get_pixel(x,y)
						if pixel.r>0.8 and pixel.g<0.35 and pixel.b<0.5:
							red+=1
				if (red>0)!=enabled or (enabled and area.position.y<edge):
					print(mode," ",frame," red ",red," top ",area.position.y," mask ",edge)
					failures+=1
				checks+=1
	if p.holiday.enabled!=saved:
		p.action(2)
	print("Frames ",checks," failures ",failures)
	quit(1 if failures else 0)
