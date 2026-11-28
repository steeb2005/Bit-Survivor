class_name TitleScreen
extends Control
## Main menu: animated hero select (4 heroes), best-time display, upgrades shop,
## start/quit.

const HERO_ORDER := ["Knight", "Wizard", "Ranger", "Cleric"]

var _selected := 0
var _hero_cards: Dictionary = {}
var _start_btn: Button
var _best_label: Label
var _preview: AnimatedSprite2D
var _preview_wrap: Control
var _shop: ShopScreen


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	# Title.
	var title := UiText.label(L.t("title.name"), 52, Color(0.9, 0.2, 0.25), 8)
	v.add_child(title)
	v.add_child(UiText.label(L.t("title.tagline"), 15, UiText.COL_DIM, 0))
	v.add_child(_spacer(10))
	# Hero cards.
	var cards := HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 14)
	v.add_child(cards)
	for i in HERO_ORDER.size():
		var card := _make_hero_card(HERO_ORDER[i], i)
		cards.add_child(card)
		_hero_cards[HERO_ORDER[i]] = card
	# Preview of selected hero. (Node2D child — centered manually in _process.)
	var preview_wrap := Control.new()
	preview_wrap.custom_minimum_size = Vector2(0, 90)
	v.add_child(preview_wrap)
	_preview = AnimatedSprite2D.new()
	_preview.position = Vector2(0, 40)
	preview_wrap.add_child(_preview)
	_preview_wrap = preview_wrap
	# Start / shop / quit.
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	_start_btn = UiText.button(L.t("title.start"), 22)
	_start_btn.custom_minimum_size = Vector2(220, 0)
	_start_btn.pressed.connect(_start_selected)
	row.add_child(_start_btn)
	var shop_btn := UiText.button(L.t("title.upgrades"), 18)
	shop_btn.custom_minimum_size = Vector2(140, 0)
	shop_btn.pressed.connect(_open_shop)
	row.add_child(shop_btn)
	var quit := UiText.button(L.t("title.quit"), 18)
	quit.pressed.connect(func() -> void: get_tree().quit())
	row.add_child(quit)
	_best_label = UiText.label("", 14, UiText.COL_GOLD, 3)
	v.add_child(_best_label)
	v.add_child(UiText.label(L.t("title.controls"), 12, UiText.COL_DIM, 0))
	v.add_child(UiText.label(L.t("title.goal"), 12, UiText.COL_TEXT, 0))
	# Meta-progression shop overlay (hidden until opened).
	_shop = ShopScreen.new()
	add_child(_shop)
	_select(0)
	Sfx.music("main")


func _open_shop() -> void:
	_shop.open()


func _spacer(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


func _build_background() -> void:
	# Dark vignette + faint tiled ground, so the menu feels in-world.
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


func _make_hero_card(hero_id: String, index: int) -> PanelContainer:
	var hero: Dictionary = DB.HEROES[hero_id]
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(200, 210)
	var sb := UiText.panel_style(UiText.COL_PANEL, Color(0.3, 0.28, 0.42), 2, 8)
	panel.add_theme_stylebox_override("panel", sb)
	var btn := Button.new()
	btn.flat = true
	btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.pressed.connect(func() -> void: _select(index))
	panel.add_child(btn)
	panel.set_meta("btn", btn)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(v)
	var icon_wrap := CenterContainer.new()
	v.add_child(icon_wrap)
	var icon := TextureRect.new()
	icon.texture = SpriteLib.strip_first_frame(hero["file"], DB.HERO_CELL, DB.HERO_CELL)
	icon.custom_minimum_size = Vector2(48, 48)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_wrap.add_child(icon)
	v.add_child(UiText.label(hero_id, 17, hero["color"], 4))
	var w_id: String = hero["weapon"]
	var w_row := HBoxContainer.new()
	w_row.alignment = BoxContainer.ALIGNMENT_CENTER
	w_row.add_theme_constant_override("separation", 5)
	v.add_child(w_row)
	var w_icon := TextureRect.new()
	w_icon.texture = SpriteLib.icon(DB.weapon_icon_index(w_id))
	w_icon.custom_minimum_size = Vector2(20, 20)
	w_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	w_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	w_row.add_child(w_icon)
	w_row.add_child(UiText.label(str(DB.WEAPONS[w_id]["name"]), 12, UiText.COL_TEXT, 2))
	var bonus := _hero_bonus_text(hero_id)
	v.add_child(UiText.label(bonus, 11, UiText.COL_DIM, 0))
	var desc := UiText.label(str(hero["desc"]), 10, UiText.COL_DIM, 0)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(180, 0)
	v.add_child(desc)
	return panel


func _hero_bonus_text(hero_id: String) -> String:
	return L.t("hero.bonus." + hero_id)


func _select(index: int) -> void:
	_selected = clampi(index, 0, HERO_ORDER.size() - 1)
	var hero_id: String = HERO_ORDER[_selected]
	for id in _hero_cards:
		var card: PanelContainer = _hero_cards[id]
		var sb := card.get_theme_stylebox("panel")
		if id == hero_id:
			sb.border_color = DB.HEROES[id]["color"]
			sb.set_border_width_all(3)
		else:
			sb.border_color = Color(0.3, 0.28, 0.42)
			sb.set_border_width_all(2)
	# Animated preview.
	_preview.sprite_frames = SpriteLib.hero_frames(hero_id)
	_preview.play("Idle")
	_preview.scale = Vector2(4, 4)
	Sfx.play("click", -10.0)


func _start_selected() -> void:
	start_run(HERO_ORDER[_selected])


## Entry point for the Start button and the headless smoke test.
func start_run(hero_id: String) -> void:
	G.hero_id = hero_id
	Sfx.play("click", -6.0)
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func debug_start_run(hero_id: String) -> void:
	start_run(hero_id)


func _process(_delta: float) -> void:
	_best_label.text = L.f("title.best_fmt", [
		DB.format_time(G.best_time) if G.best_time > 0.0 else L.t("title.time_none"),
		G.total_gold,
		G.runs_played,
	])
	if _preview != null and _preview_wrap != null:
		_preview.position.x = _preview_wrap.size.x * 0.5
		_preview.modulate = Color(1, 1, 1, 0.85 + 0.15 * sin(Time.get_ticks_msec() / 400.0))
