extends Node2D
## TEMPORARY screenshot harness.
## Run: godot --path . res://scenes/_tmp_capture.tscn -- --shot=cave

func _ready() -> void:
	var shot := "cave"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot = a.split("=")[1]
	var out := "C:/Users/user/AppData/Local/Temp/opencode/shot_%s.png" % shot
	if shot == "map":
		var ms: Node = load("res://scenes/map_select.tscn").instantiate()
		add_child(ms)
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		await _capture(out)
	elif shot == "title":
		var t: Node = load("res://scenes/title.tscn").instantiate()
		add_child(t)
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		await _capture(out)
	else:
		var player := Node2D.new()
		player.name = "Player"
		add_child(player)
		var hero := Sprite2D.new()
		hero.texture = SpriteLib.strip_first_frame(DB.HEROES["Knight"]["file"], DB.HERO_CELL, DB.HERO_CELL)
		hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		hero.scale = Vector2(2, 2)
		player.add_child(hero)
		var ground := Ground.new()
		ground.name = "Ground"
		add_child(ground)
		ground.setup("CrystalCaves", player)
		var cam := Camera2D.new()
		cam.position = Vector2(0, 0)
		cam.zoom = Vector2(2, 2)
		add_child(cam)
		cam.make_current()
		for i in 12:
			await get_tree().process_frame
		await _capture(out)


func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("[shot] saved ", path, " ", img.get_size())
	get_tree().quit(0)
