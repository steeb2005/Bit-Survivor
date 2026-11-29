class_name LevelUpMenu
extends Control
## Level-up choice screen: 3 cards, reroll, skip. Pauses the tree while open.
## Cards are nine-patch frame panels; the focused/hovered card lights up.

const CARD_SIZE := Vector2(230, 300)

var main: Node = null
var _choices: Array = []
var _cards_box: HBoxContainer
var _reroll_btn: Button
var _rerolls_label: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	add_child(UiText.dim_overlay(0.6))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)
	box.add_child(UiKit.flourish("flourish_light"))
	var title := UiText.label(L.t("levelup.title"), 38, UiText.COL_GOLD, 6)
	box.add_child(title)
	_cards_box = HBoxContainer.new()
	_cards_box.add_theme_constant_override("separation", 18)
	_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_cards_box)
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	box.add_child(btn_row)
	_reroll_btn = UiKit.button(L.t("levelup.reroll"), 17, "dark")
	_reroll_btn.pressed.connect(_on_reroll)
	btn_row.add_child(_reroll_btn)
	var skip_btn := UiKit.button(L.t("levelup.skip"), 17, "dark")
	skip_btn.pressed.connect(_on_skip)
	btn_row.add_child(skip_btn)
	_rerolls_label = UiText.label("", 14, UiText.COL_DIM, 2)
	box.add_child(_rerolls_label)


func open(choices: Array) -> void:
	_choices = choices
	visible = true
	for c in _cards_box.get_children():
		c.queue_free()
	var focus_first: Button = null
	for i in choices.size():
		var card := _make_card(choices[i], i)
		_cards_box.add_child(card)
		if i == 0:
			focus_first = card.get_meta("btn")
	if focus_first != null:
		focus_first.grab_focus()
	_reroll_btn.disabled = G.rerolls <= 0
	_rerolls_label.text = L.f("levelup.rerolls_fmt", [G.rerolls])


func _make_card(c: Dictionary, index: int) -> PanelContainer:
	var is_evo := G.choice_is_evo(c)
	var panel := UiKit.panel("frame_large", 2.0, 8)
	panel.custom_minimum_size = CARD_SIZE
	# Evolution cards glow gold; hovering/focusing a card brightens it.
	var base_tint := Color(1.18, 1.05, 0.62) if is_evo else Color.WHITE
	var hot_tint := Color(1.38, 1.26, 0.8) if is_evo else Color(1.2, 1.18, 1.06)
	panel.tint = base_tint
	panel.set_meta("base_tint", base_tint)
	panel.set_meta("hot_tint", hot_tint)
	var btn := UiKit.overlay_button()
	btn.pressed.connect(_on_pick.bind(index))
	btn.focus_entered.connect(func() -> void: panel.tint = panel.get_meta("hot_tint"))
	btn.focus_exited.connect(func() -> void: panel.tint = panel.get_meta("base_tint"))
	btn.mouse_entered.connect(func() -> void: panel.tint = panel.get_meta("hot_tint"))
	btn.mouse_exited.connect(func() -> void: panel.tint = panel.get_meta("base_tint"))
	panel.add_child(btn)
	panel.set_meta("btn", btn)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(v)
	# Icon.
	var icon_wrap := CenterContainer.new()
	v.add_child(icon_wrap)
	var icon := TextureRect.new()
	var icon_tex: Texture2D
	if c["kind"] in ["weapon", "new_weapon", "evo"]:
		icon_tex = SpriteLib.weapon_icon(c["id"])
	else:
		icon_tex = SpriteLib.passive_icon(c["id"])
	if icon_tex != null:
		icon.texture = icon_tex
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2(64, 64)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if is_evo:
		icon.modulate = Color(1.4, 1.2, 0.55)
	icon_wrap.add_child(icon)
	v.add_child(UiText.label(G.choice_level_text(c), 17, UiText.COL_GOLD if is_evo else UiText.COL_XP, 3))
	# choice_title/choice_desc/choice_level_text already come from the L table.
	v.add_child(UiText.label(G.choice_title(c), 22, Color(1, 1, 1), 4))
	var desc := UiText.label(G.choice_desc(c), 15, UiText.COL_DIM, 0)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(CARD_SIZE.x - 64, 0)
	v.add_child(desc)
	var hint := UiText.label("[%d]" % (index + 1), 13, UiText.COL_DIM, 2)
	v.add_child(hint)
	return panel


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).physical_keycode
		if k >= KEY_1 and k <= KEY_9:
			var idx := k - KEY_1
			if idx < _choices.size():
				_on_pick(idx)
			get_viewport().set_input_as_handled()
		elif k == KEY_R:
			_on_reroll()
			get_viewport().set_input_as_handled()


func _on_pick(index: int) -> void:
	if index >= _choices.size():
		return
	var text: String = main.apply_choice(_choices[index])
	main.hud.toast(text)
	main._on_choice_made()


func _on_reroll() -> void:
	if G.rerolls > 0:
		Sfx.play("click", -6.0)
		main.reroll_choices()


func _on_skip() -> void:
	Sfx.play("click", -6.0)
	main._on_choice_made()


func close() -> void:
	visible = false


## Smoke-test helper.
func debug_pick(index: int) -> void:
	if visible:
		_on_pick(index)
