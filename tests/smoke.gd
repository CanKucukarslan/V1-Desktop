extends SceneTree
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var pet=load("res://src/pet/pet.tscn").instantiate()
	root.add_child(pet)
	pet.set_process(false)
	for state in ["idle","sit_down","sit","sleep","stand_up","coin","miss","walk","run","slide","drag","jump"]:
		pet.change(state)
		if state in ["sit_down","stand_up"]:
			pet.frame=5
		if state in ["coin","miss"]:
			pet.shot=pet.Coin.new(state=="miss")
			pet.frame=pet.shot.hit if state=="coin" else pet.shot.ground+14
		var expected:=20 if state in ["idle","sleep","sit"] else (40 if state in ["coin","miss"] else 60)
		if Engine.max_fps!=expected or not OS.low_processor_usage_mode:
			push_error("Frame budget mismatch: "+state)
			quit(1)
			return
		pet.move_pet()
		await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		print(state," ",img.get_size()," ",img.get_used_rect()," ",root.position, " transparent ",root.transparent)
		img.save_png(OS.get_cmdline_user_args()[0]+"/"+state+".png")
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	pet._input(click)
	assert(pet.mode=="drag")
	pet._process(0.016)
	assert(pet.mode in ["land","fall"])
	for i in 150:
		pet._process(0.016)
		if pet.mode=="idle":
			break
	assert(pet.mode=="idle")
	click.button_index=MOUSE_BUTTON_RIGHT
	pet._input(click)
	await process_frame
	print("menu ",pet.menu.visible," embedded ",pet.menu.is_embedded()," size ",pet.menu.size)
	pet.menu.hide()
	if pet.menu.item_count!=6 or pet.menu.get_item_text(0)!="Duraklat" or pet.menu.get_item_text(1)!="Oyun modu" or pet.menu.get_item_text(2)!="Yılbaşı" or pet.menu.get_item_text(3)!="Windows ile başlat" or pet.menu.get_item_text(4)!="Güncellemeleri denetle" or pet.menu.get_item_text(5)!="Çıkış":
		quit(1)
		return
	var original:bool=pet.holiday.enabled
	for expected in [not original,original]:
		pet.menu.id_pressed.emit(2)
		assert(pet.holiday.enabled==expected and pet.menu.is_item_checked(2)==expected)
		var stored=load("res://src/pet/holiday.gd").new()
		stored.load_setting()
		assert(stored.enabled==expected)
	pet.action(0)
	if Engine.max_fps!=15 or not pet.paused or pet.menu.get_item_text(0)!="Devam et":
		quit(1)
		return
	pet.action(0)
	print("menu checked: ",pet.menu.get_item_text(0)," / ",pet.menu.get_item_text(1)," / ",pet.menu.get_item_text(2))
	pet.action(1)

