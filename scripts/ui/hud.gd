class_name Hud
extends CanvasLayer
## In-run HUD: XP bar, level, timer, kills, gold, weapon/passive loadout,
## boss bar, center banners and bottom toasts. Built in code.

var _xp_fill: ColorRect
var _xp_label: Label
var _timer_label: Label
var _gold_label: Label
var _kills_label: Label
var _weapons_box: HBoxContainer
var _passives_box: HBoxContainer
var _boss_panel: VBoxContainer
var _boss_name: Label
var _boss_fill: ColorRect
var _banner_label: Label
var _banner_tween: Tween
var _toast_label: Label
var _toast_t := 0.0


func _ready() -> void:
	layer = 1
	# --- XP bar (full width, top) ---
	var xp_bg := ColorRect.new()
	xp_bg.color = Color(0.05, 0.05, 0.09, 0.9)
	xp_bg.set_anchors_preset(Control.PRESET_TOP_WIDE)
	xp_bg.offset_left = 0
	xp_bg.offset_right = 0
	xp_bg.offset_top = 0
	xp_bg.offset_bottom = 16
	add_child(xp_bg)
	_xp_fill = ColorRect.new()
	_xp_fill.color = UiText.COL_XP
	_xp_fill.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_xp_fill.offset_left = 0
	_xp_fill.offset_right = 0
	_xp_fill.offset_top = 2
	_xp_fill.offset_bottom = 14
	_xp_fill.anchor_right = 0.0
	add_child(_xp_fill)
	_xp_label = UiText.label(L.t("hud.lv_fmt") % 1, 10, Color(1, 1, 1), 3)
	_xp_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_xp_label.offset_top = 0
	_xp_label.offset_bottom = 16
	add_child(_xp_label)

	# --- Timer (top center) ---
	_timer_label = UiText.label("0:00", 24, Color(1, 1, 1), 4)
	_timer_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_timer_label.offset_top = 22
	_timer_label.offset_left = -60
	_timer_label.offset_right = 60
	add_child(_timer_label)

	# --- Top-right stats ---
	var stats_box := VBoxContainer.new()
	stats_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	stats_box.offset_left = -190
	stats_box.offset_top = 22
	stats_box.offset_right = -10
	stats_box.add_theme_constant_override("separation", 2)
	add_child(stats_box)
	_gold_label = UiText.label(L.t("hud.gold_fmt") % 0, 13, UiText.COL_GOLD, 3)
	_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats_box.add_child(_gold_label)
	_kills_label = UiText.label(L.t("hud.kills_fmt") % 0, 13, UiText.COL_TEXT, 3)
	_kills_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats_box.add_child(_kills_label)

	# --- Loadout icons (top-left, under XP bar) ---
	var loadout := VBoxContainer.new()
	loadout.set_anchors_preset(Control.PRESET_TOP_LEFT)
	loadout.offset_left = 8
	loadout.offset_top = 22
	loadout.add_theme_constant_override("separation", 2)
	add_child(loadout)
	_weapons_box = HBoxContainer.new()
	_weapons_box.add_theme_constant_override("separation", 4)
	loadout.add_child(_weapons_box)
	_passives_box = HBoxContainer.new()
	_passives_box.add_theme_constant_override("separation", 4)
	_passives_box.modulate = Color(1, 1, 1, 0.8)
	loadout.add_child(_passives_box)

	# --- Boss bar (bottom center) ---
	_boss_panel = VBoxContainer.new()
	_boss_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_boss_panel.offset_left = -220
	_boss_panel.offset_right = 220
	_boss_panel.offset_top = -70
	_boss_panel.offset_bottom = -40
	_boss_panel.visible = false
	add_child(_boss_panel)
	_boss_name = UiText.label(L.t("hud.boss"), 13, UiText.COL_RED, 3)
	_boss_panel.add_child(_boss_name)
	var boss_bg := ColorRect.new()
	boss_bg.color = Color(0.05, 0.04, 0.08, 0.9)
	boss_bg.custom_minimum_size = Vector2(0, 12)
	_boss_panel.add_child(boss_bg)
	_boss_fill = ColorRect.new()
	_boss_fill.color = UiText.COL_RED
	_boss_fill.position = Vector2(2, 2)
	_boss_fill.size = Vector2(436, 8)
	boss_bg.add_child(_boss_fill)

	# --- Banner (center) ---
	_banner_label = UiText.label("", 26, Color(1, 1, 1), 5)
	_banner_label.set_anchors_preset(Control.PRESET_CENTER)
	_banner_label.offset_left = -400
	_banner_label.offset_right = 400
	_banner_label.offset_top = -140
	_banner_label.offset_bottom = -100
	_banner_label.modulate.a = 0.0
	add_child(_banner_label)

	# --- Toast (bottom center) ---
	_toast_label = UiText.label("", 14, UiText.COL_GOLD, 3)
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_label.offset_left = -400
	_toast_label.offset_right = 400
	_toast_label.offset_top = -110
	_toast_label.offset_bottom = -80
	_toast_label.modulate.a = 0.0
	add_child(_toast_label)

	G.xp_changed.connect(_on_xp_changed)
	G.gold_changed.connect(_on_gold_changed)
	G.kills_changed.connect(_on_kills_changed)
	_on_xp_changed(G.xp, G.xp_needed)


func _process(delta: float) -> void:
	_timer_label.text = DB.format_time(G.run_time)
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.35:
			_toast_label.modulate.a = maxf(0.0, _toast_t / 0.35)
		elif _toast_label.modulate.a < 1.0:
			_toast_label.modulate.a = minf(1.0, _toast_label.modulate.a + delta * 6.0)


func _on_xp_changed(xp: int, needed: int) -> void:
	var ratio := clampf(float(xp) / float(maxi(needed, 1)), 0.0, 1.0)
	_xp_fill.anchor_right = ratio
	_xp_label.text = L.f("hud.lv_fmt", [G.level])


func _on_gold_changed() -> void:
	_gold_label.text = L.f("hud.gold_fmt", [G.gold])


func _on_kills_changed() -> void:
	_kills_label.text = L.f("hud.kills_fmt", [G.kills])


func refresh_loadout() -> void:
	for c in _weapons_box.get_children():
		c.queue_free()
	for c in _passives_box.get_children():
		c.queue_free()
	for id in G.weapons:
		var slot := VBoxContainer.new()
		var icon := TextureRect.new()
		icon.texture = SpriteLib.icon(DB.weapon_icon_index(id))
		icon.custom_minimum_size = Vector2(28, 28)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		if G.evolved.has(id):
			icon.modulate = Color(1.3, 1.15, 0.6)
		slot.add_child(icon)
		var lvl_text := L.t("hud.evo") if G.evolved.has(id) else str(G.weapons[id])
		var l := UiText.label(lvl_text, 10, UiText.COL_GOLD if G.evolved.has(id) else UiText.COL_DIM, 2)
		slot.add_child(l)
		_weapons_box.add_child(slot)
	for id in G.passives:
		var slot := VBoxContainer.new()
		var icon := TextureRect.new()
		icon.texture = SpriteLib.icon(DB.passive_icon_index(id))
		icon.custom_minimum_size = Vector2(22, 22)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		slot.add_child(icon)
		slot.add_child(UiText.label(str(G.passives[id]), 9, UiText.COL_DIM, 2))
		_passives_box.add_child(slot)


func show_boss(boss_title: String, hp: float, max_hp: float) -> void:
	_boss_panel.visible = true
	_boss_name.text = boss_title
	update_boss(hp, max_hp)


func update_boss(hp: float, max_hp: float) -> void:
	var ratio := clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	_boss_fill.size.x = 436.0 * ratio
	_boss_fill.visible = ratio > 0.0


func hide_boss() -> void:
	_boss_panel.visible = false


func banner(text: String, col := Color(1, 1, 1)) -> void:
	_banner_label.text = text
	_banner_label.label_settings.font_color = col
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_label.modulate.a = 0.0
	_banner_label.scale = Vector2.ONE
	_banner_label.pivot_offset = _banner_label.size * 0.5
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner_label, "modulate:a", 1.0, 0.25)
	_banner_tween.tween_interval(1.8)
	_banner_tween.tween_property(_banner_label, "modulate:a", 0.0, 0.5)


func toast(text: String) -> void:
	_toast_label.text = text
	_toast_t = 2.6
	_toast_label.modulate.a = 1.0
