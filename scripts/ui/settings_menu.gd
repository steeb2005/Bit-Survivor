class_name SettingsScreen
extends Control
## Settings overlay: music/SFX toggles + volume sliders, screen shake, damage numbers.

var _music_check: Button
var _music_slider: HSlider
var _sfx_check: Button
var _sfx_slider: HSlider
var _shake_check: Button
var _dmg_check: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	add_child(UiText.dim_overlay(0.8))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := UiKit.panel("frame_large", 2.0, 10)
	panel.custom_minimum_size = Vector2(540, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	v.add_child(UiKit.flourish("flourish_light"))
	v.add_child(UiText.label(L.t("settings.title"), 32, UiText.COL_GOLD, 5))
	v.add_child(UiKit.divider())

	_music_check = UiKit.toggle_button(L.t("settings.music_on"), 18)
	_music_check.toggled.connect(func(on: bool) -> void: Sfx.set_music_enabled(on))
	v.add_child(_music_check)
	_music_slider = _make_slider_row(v, L.t("settings.music_vol"), func(val: float) -> void: Sfx.set_music_volume(val))

	_sfx_check = UiKit.toggle_button(L.t("settings.sfx_on"), 18)
	_sfx_check.toggled.connect(func(on: bool) -> void: Sfx.set_sfx_enabled(on))
	v.add_child(_sfx_check)
	_sfx_slider = _make_slider_row(v, L.t("settings.sfx_vol"), func(val: float) -> void: Sfx.set_sfx_volume(val))

	_shake_check = UiKit.toggle_button(L.t("settings.shake"), 18)
	_shake_check.toggled.connect(func(on: bool) -> void:
		G.screen_shake = on
		G._save()
	)
	v.add_child(_shake_check)

	_dmg_check = UiKit.toggle_button(L.t("settings.dmg_nums"), 18)
	_dmg_check.toggled.connect(func(on: bool) -> void:
		G.damage_numbers = on
		G._save()
	)
	v.add_child(_dmg_check)

	v.add_child(UiKit.divider())
	var back := UiKit.button(L.t("settings.back"), 19, "dark")
	back.pressed.connect(close)
	v.add_child(back)


func _make_slider_row(parent: VBoxContainer, label_text: String, on_change: Callable) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var lbl := UiText.label(label_text, 16, UiText.COL_DIM, 0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl.custom_minimum_size = Vector2(160, 0)
	row.add_child(lbl)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pct := UiText.label("100%", 15, UiText.COL_TEXT, 0)
	pct.custom_minimum_size = Vector2(48, 0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slider.value_changed.connect(func(val: float) -> void:
		pct.text = "%d%%" % int(round(val * 100.0))
		on_change.call(val)
	)
	row.add_child(slider)
	row.add_child(pct)
	return slider


func open() -> void:
	_music_check.set_pressed_no_signal(G.music_on)
	_music_slider.set_value_no_signal(G.music_vol)
	_music_slider.value_changed.emit(G.music_vol)
	_sfx_check.set_pressed_no_signal(G.sfx_on)
	_sfx_slider.set_value_no_signal(G.sfx_vol)
	_sfx_slider.value_changed.emit(G.sfx_vol)
	_shake_check.set_pressed_no_signal(G.screen_shake)
	_dmg_check.set_pressed_no_signal(G.damage_numbers)
	visible = true
	Sfx.play("click", -6.0)


func close() -> void:
	visible = false
	Sfx.play("click", -6.0)
