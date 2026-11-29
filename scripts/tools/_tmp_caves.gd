extends Node2D
## TEMPORARY verification harness for the Crystal Caves map.
## Run: godot --headless --path . res://scenes/_tmp_caves.tscn

func _ready() -> void:
	var player := Node2D.new()
	player.name = "Player"
	add_child(player)
	var ground := Ground.new()
	ground.name = "Ground"
	add_child(ground)
	ground.setup("CrystalCaves", player)
	await get_tree().process_frame
	await get_tree().process_frame

	var ts := ground.tile_set
	var src := ts.get_source(0) as TileSetAtlasSource
	print("[cave] tile_count=", src.get_tiles_count())
	print("[cave] texture=", src.texture.resource_path)
	print("[cave] cells_used=", ground.get_used_cells().size())

	var sprites := 0
	var glows := 0
	var bad := 0
	for c in ground.get_children():
		var n := c as Node2D
		if n == null:
			continue
		for gc in n.get_children():
			var s := gc as Sprite2D
			if s == null:
				continue
			sprites += 1
			if s.material != null:
				glows += 1
			if s.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST:
				bad += 1
	print("[cave] decor_sprites=", sprites, " glow_layers=", glows, " bad_filter=", bad)

	# No collision / bodies anywhere under the ground.
	var bodies := _count(ground, "StaticBody2D")
	var shapes := _count(ground, "CollisionShape2D")
	var navs := _count(ground, "NavigationRegion2D")
	print("[cave] static_bodies=", bodies, " collision_shapes=", shapes, " nav_regions=", navs)

	# Chunk culling must free the decoration nodes too.
	var before := ground.get_child_count()
	for i in 12:
		player.position = Vector2(i * 16 * 24, 0)
		ground._update_chunks(true)
	await get_tree().process_frame
	await get_tree().process_frame
	var after := ground.get_child_count()
	print("[cave] decor_children_before=", before, " after_roam=", after)

	var ok := src.get_tiles_count() == 8 and sprites > 0 and glows > 0 and bad == 0 \
		and bodies == 0 and shapes == 0 and navs == 0 and after > 0 and after < before * 4
	print("[cave] ", "CAVE_OK" if ok else "CAVE_FAIL")
	get_tree().quit(0 if ok else 1)


func _count(node: Node, cls: String) -> int:
	var n := 0
	for c in node.get_children():
		if c.is_class(cls):
			n += 1
		n += _count(c, cls)
	return n
