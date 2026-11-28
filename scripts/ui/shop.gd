class_name ShopScreen
extends Control
## Meta-progression shop: spend total_gold on permanent upgrades (DB.META_UPGRADES).
## Lives on the title screen; purchases persist via G.buy_meta().

var _gold_label: Label
var _rows_box: VBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	add_child(UiText.dim_overlay(0.8))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := UiText.panel()
	panel.custom_minimum_size = Vector2(660, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	v.add_child(UiText.label(L.t("shop.title"), 28, UiText.COL_GOLD, 5))
	_gold_label = UiText.label("", 16, UiText.COL_TEXT, 3)
	v.add_child(_gold_label)
	v.add_child(HSeparator.new())
	_rows_box = VBoxContainer.new()
	_rows_box.add_theme_constant_override("separation", 6)
	v.add_child(_rows_box)
	v.add_child(HSeparator.new())
	var back := UiText.button(L.t("shop.back"), 16)
	back.pressed.connect(close)
	v.add_child(back)
	G.meta_changed.connect(_refresh)


func open() -> void:
	visible = true
	_refresh()
	Sfx.play("click", -6.0)


func close() -> void:
	visible = false
	Sfx.play("click", -6.0)


func _refresh() -> void:
	_gold_label.text = L.f("shop.gold_fmt", [G.total_gold])
	for c in _rows_box.get_children():
		c.queue_free()
	for id in DB.META_UPGRADES:
		_rows_box.add_child(_make_row(id))


func _make_row(id: String) -> PanelContainer:
	var u: Dictionary = DB.META_UPGRADES[id]
	var rank := G.meta_rank(id)
	var cost := G.meta_cost(id)
	var maxed := cost < 0
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", UiText.panel_style(UiText.COL_PANEL_LIGHT, Color(0.3, 0.28, 0.42), 1, 5))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	row.add_child(h)
	var icon := TextureRect.new()
	icon.texture = SpriteLib.icon(DB.passive_icon_index(str(u["icon"])))
	icon.custom_minimum_size = Vector2(36, 36)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	h.add_child(icon)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	h.add_child(info)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	info.add_child(name_row)
	name_row.add_child(UiText.label(str(u["name"]), 15, UiText.COL_TEXT, 2))
	name_row.add_child(UiText.label(L.f("shop.rank_fmt", [rank, int(u["max"])]), 13, UiText.COL_GOLD, 0))
	var desc := UiText.label(str(u["desc"]), 11, UiText.COL_DIM, 0)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	info.add_child(desc)
	var btn := UiText.button(L.t("shop.maxed") if maxed else L.f("shop.buy_fmt", [cost]), 13)
	btn.disabled = maxed or G.total_gold < cost
	btn.pressed.connect(_on_buy.bind(id))
	h.add_child(btn)
	return row


func _on_buy(id: String) -> void:
	if G.buy_meta(id):
		Sfx.play("coin", -4.0)
	else:
		Sfx.play("click", -8.0)
