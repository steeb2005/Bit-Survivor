class_name MapSelectScreen
extends Control
## Map select: pick the arena for the next run. The choice is stored in
## G.map_id and the run then starts on the chosen map.
##
## Sits between the title screen (hero select) and the run itself, so the
## flow reads: Title -> Hero -> Map -> Run.

var _selected := 0
var _cards: Dictionary = {}     # map id -> UiKit.PatchPanel
var _hero_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	# Header.
	v.add_child(UiKit.flourish("flourish_light"))
	v.add_child(UiText.label(L.t("map.title"), 46, UiText.COL_GOLD, 7))
	v.add_child(UiText.label(L.t("map.subtitle"), 17, UiText.COL_DIM, 0))
	v.add_child(UiKit.divider())
	# Map cards.
	var cards := HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 12)
	v.add_child(cards)
	for i in DB.MAP_ORDER.size():
		var map_id: String = DB.MAP_ORDER[i]
		var card := _make_card(map_id, i)
		cards.add_child(card)
		_cards[map_id] = card
	# Hero carried over from the title screen.
	_hero_label = UiText.label(L.f("map.hero_fmt", [G.hero_id]), 15, UiText.COL_DIM, 0)
	v.add_child(_hero_label)
	# Back / start.
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var back := UiKit.button(L.t("map.back"), 20, "dark")
	back.custom_minimum_size = Vector2(170, 0)
	back.pressed.connect(_go_back)
	row.add_child(back)
	var start := UiKit.button(L.t("map.start"), 25, "blue")
	start.custom_minimum_size = Vector2(240, 0)
	start.pressed.connect(_start)
	row.add_child(start)
	_select(_initial_index())
	Sfx.music("main")


## Dark vignette + the dungeon floor tiled behind the cards, matching the
## title screen so the two screens feel like one menu.
func _build_background() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.06, 0.1)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var tiles := TextureRect.new()
	tiles.texture = load(DB.SPRITES_DIR + "/Tiles/Tiles_Dungeon_16px.png")
	tiles.stretch_mode = TextureRect.STRETCH_TILE
	tiles.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tiles.modulate = Color(0.5, 0.5, 0.62, 0.25)
	add_child(tiles)
	var vignette := ColorRect.new()
	vignette.color = Color(0.02, 0.01, 0.04, 0.45)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(vignette)


func _make_card(map_id: String, index: int) -> UiKit.PatchPanel:
	var map: Dictionary = DB.MAPS[map_id]
	var panel := UiKit.panel("frame_large", 2.0, 10)
	panel.custom_minimum_size = Vector2(210, 250)
	var btn := UiKit.overlay_button()
	btn.pressed.connect(func() -> void: _select(index))
	btn.mouse_entered.connect(func() -> void: panel.tint = Color(1.07, 1.07, 1.12))
	btn.mouse_exited.connect(func() -> void: _refresh_cards())
	panel.add_child(btn)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 5)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(v)
	# Selection gem (visible on the active map).
	var gem := TextureRect.new()
	gem.texture = UiKit.tex("ui_015")
	gem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gem.custom_minimum_size = Vector2(0, 17)
	gem.visible = false
	gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(gem)
	panel.set_meta("gem", gem)
	# Preview thumbnail.
	var thumb := TextureRect.new()
	thumb.texture = load(str(map["preview"]))
	thumb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	thumb.custom_minimum_size = Vector2(128, 128)
	thumb.stretch_mode = TextureRect.STRETCH_SCALE
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(thumb)
	# Name + description.
	var name_label := UiText.label(str(map["name"]), 19, UiText.COL_GOLD, 4)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(name_label)
	var desc := UiText.label(str(map["desc"]), 12, UiText.COL_DIM, 0)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(150, 0)
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(desc)
	return panel


## Preselect the map used last, so returning to the screen keeps the choice.
func _initial_index() -> int:
	var i := DB.map_index(G.map_id)
	return i if i >= 0 else 0


func _select(index: int) -> void:
	_selected = clampi(index, 0, DB.MAP_ORDER.size() - 1)
	_refresh_cards()
	Sfx.play("click", -10.0)


## Selected card: full brightness + gem marker; the rest dim down.
func _refresh_cards() -> void:
	var map_id: String = DB.MAP_ORDER[_selected]
	for id in _cards:
		var card: UiKit.PatchPanel = _cards[id]
		var gem: TextureRect = card.get_meta("gem")
		var sel: bool = id == map_id
		gem.visible = sel
		card.tint = Color.WHITE if sel else Color(0.78, 0.78, 0.84)


func _start() -> void:
	G.select_map(DB.MAP_ORDER[_selected])
	Sfx.play("click", -6.0)
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _go_back() -> void:
	Sfx.play("click", -6.0)
	get_tree().change_scene_to_file("res://scenes/title.tscn")


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel"):
		_go_back()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		_start()
		get_viewport().set_input_as_handled()
