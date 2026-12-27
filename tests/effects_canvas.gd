extends SceneTree
class Subject extends Node:
	var duel=preload("res://src/combat/duel.gd").new()
	var windows=preload("res://src/desktop/edges.gd").new()
	var mode="idle"
	var menu=Node2D.new()
	var headless=false
	var concealed=false
	var paused=false
	var foot=Vector2(-850,300)
	var bounds=Rect2i(-960,-80,940,480)
func _initialize():
	run.call_deferred()
func run():
	OS.low_processor_usage_mode=false
	root.transparent_bg=true
	root.gui_embed_subwindows=true
	var vp=SubViewport.new()
	vp.gui_embed_subwindows=true
	vp.size=Vector2i(950,500)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var p=Subject.new()
	vp.add_child(p)
	p.add_child(p.menu)
	p.menu.hide()
	var d=p.duel
	var failed=false
	var count=0
	for layout in [p.bounds,Rect2i(0,0,1280,720),Rect2i(-1920,-120,1920,1080),Rect2i(1280,0,2560,1368),Rect2i(0,-2160,3840,2160)]:
		d.field=layout
		p.bounds=layout
		var offset=Vector2(layout.position-Vector2i(-960,-80))
		p.foot=Vector2(-850,300)+offset
		d.arena=preload("res://src/combat/arena.gd").new()
		var a=d.arena
		a.target=Vector2(-125,300)+offset
		a.current_muzzle=Vector2(-760,228)+offset
		a.coin_origin=a.current_muzzle
		a.coin_points=a.Chain.layout(a.coin_origin,a.target,p.bounds,1)
		d.prepare_effects(p)
		var w=d.effects
		print("embedded ",w.is_embedded()," origin ",w.position," size ",w.size," transform ",w.canvas_transform)
		if not w.is_embedded():
			quit(1)
			return
		for gun in ["revolver","minigun","shotgun","rocket","boost","counter","rail","prism","salvo","coin"]:
			a.time=a.fire_at if gun in ["rail","prism","salvo","coin"] else 0.0
			a.fist=a.current_muzzle
			a.trigger=0.0
			if gun=="coin": a.spawn_chain(p)
			elif gun=="counter":
				a.attack="shotgun"
				a.fire(p,gun,a.Brain.PELLET_RETURN,true)
			else: a.fire(p,gun,0.68 if a.time>0 else 0.25)
			var shot=w.get_child(0)
			for j in 12:
				d.elapsed=shot.born+j*(0.011 if gun=="counter" else 0.02)
				a.time=d.elapsed
				await RenderingServer.frame_post_draw
				var img=w.get_texture().get_image()
				if img==null or img.get_pixel(4,4).a>0.01 or img.get_pixel(img.get_width()-4,img.get_height()-4).a>0.01:
					print("unexpected background ",gun)
					quit(1)
					return
				var used=img.get_used_rect()
				var region=w.mouse_passthrough_polygon
				if region.size()<3 or absf(polygon_area(region))>layout.get_area()*0.75:
					print("invalid region ",gun," ",region)
					quit(1)
					return
				# For a convex clip, checking both ends of each occupied row suffices.
				for y in range(used.position.y,used.end.y):
					var left=used.position.x
					var right=used.end.x-1
					while left<=right and img.get_pixel(left,y).a==0: left+=1
					while right>=left and img.get_pixel(right,y).a==0: right-=1
					if left<=right and (not Geometry2D.is_point_in_polygon(Vector2(left,y),region) or not Geometry2D.is_point_in_polygon(Vector2(right,y),region)):
						print("clipped ",gun," ",j," ",Vector3i(left,right,y)," ",region)
						quit(1)
						return
				if used.size.x>900 or used.size.y>470:
					failed=true
					print("oversized effect ",gun," ",used)
				if not used.has_area() and j==5:
					failed=true
					print("empty ",gun)
				count+=1
			d.elapsed=shot.born+2
			a.time=d.elapsed
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			if w.get_child_count()!=0 or w.mouse_passthrough_polygon!=w.rest_region:
				failed=true
				print("not cleared ",gun)
		d.clear_effects()
		await process_frame
	print("checked ",count," frames")
	await process_frame
	vp.free()
	quit(1 if failed else 0)

func polygon_area(poly:PackedVector2Array) -> float:
	var total:=0.0
	for i in poly.size():
		total+=poly[i-1].cross(poly[i])
	return total*0.5
