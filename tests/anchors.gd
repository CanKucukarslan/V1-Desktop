extends SceneTree
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var p=load("res://src/pet/pet.tscn").instantiate()
	root.add_child(p)
	p.set_process(false)
	seed(106)
	var errors:=0
	var checked:=0
	var src:=Vector2i(p.foot.round())
	for sign_value in [1,-1]:
		p.facing=sign_value
		for state in ["idle","coin","miss","idle","sit_down","stand_up"]:
			p.change(state)
			var frames: Array=[0]
			if state in ["coin","miss"]:
				p.shot=p.Coin.new(state=="miss")
				if state=="miss":
					p.shot.reach=17 if sign_value<0 else 30
				frames=range(p.shot.length)
			elif state=="stand_up":
				frames=[p.limit-1]
			for ix in frames:
				p.frame=ix
				p.actor.queue_redraw()
				p.move_pet()
				await RenderingServer.frame_post_draw
				var img:=root.get_texture().get_image()
				# Only blue boot pixels count. Ricochets and the falling coin can cross this row.
				var band:=img.get_region(Rect2i(65,224,230,12))
				for y in 12:
					for x in 230:
						var pixel:=band.get_pixel(x,y)
						# The purple rim of the dropped coin is also slightly bluer than red.
						if pixel.is_equal_approx(Color("271329")) or pixel.b<=pixel.r or pixel.g>pixel.b*0.8:
							band.set_pixel(x,y,Color.TRANSPARENT)
				var boots:=band.get_used_rect()
				var anchor:=root.position+Vector2i(65+boots.position.x+boots.size.x/2,224+boots.end.y)
				if src==Vector2i.ZERO:
					src=anchor
				checked+=1
				print(sign_value," ",state," frame ",ix," window ",root.position," boots ",anchor," delta ",anchor-src)
				if src!=anchor or boots.size.x!=56:
					errors+=1
	print("Checked ",checked," frames. Anchor failures: ",errors)
	quit(1 if errors else 0)

