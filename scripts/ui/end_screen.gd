class_name EndScreen
extends Control
## Game over / victory screen with run stats and best-time tracking.

var main: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


func open(win: bool) -> void:
	for c in get_children():
		c.queue_free()
	add_child(UiText.dim_overlay(0.75 if win else 0.7))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := UiText.panel()
	if win:
		panel.add_theme_stylebox_override("panel", UiText.panel_style(UiText.COL_PANEL, UiText.COL_GOLD, 3, 8))
	panel.custom_minimum_size = Vector2(480, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	if win:
		v.add_child(UiText.label(L.t("end.win_title"), 36, UiText.COL_GOLD, 6))
		v.add_child(UiText.label(L.t("end.win_text"), 14, UiText.COL_TEXT, 0))
	else:
		v.add_child(UiText.label(L.t("end.lose_title"), 36, UiText.COL_RED, 6))
		v.add_child(UiText.label(L.t("end.lose_text"), 14, UiText.COL_TEXT, 0))
	v.add_child(HSeparator.new())
	var is_new_best: bool = G.run_time >= G.best_time and G.run_time > 0.0
	var lines := [
		L.f("end.time_fmt", [DB.format_time(G.run_time), ("  " + L.t("end.new_best")) if is_new_best else ""]),
		L.f("end.level_fmt", [G.level]),
		L.f("end.kills_fmt", [G.kills]),
		L.f("end.gold_fmt", [G.gold_earned_run]),
		L.f("end.best_fmt", [DB.format_time(G.best_time)]),
		L.f("end.hero_fmt", [G.hero_id]),
	]
	for line in lines:
		var l := UiText.label(line, 15, UiText.COL_TEXT, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(l)
	v.add_child(HSeparator.new())
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var retry := UiText.button(L.t("end.play_again"), 17)
	retry.pressed.connect(func() -> void:
		Sfx.play("click", -6.0)
		main.restart_run()
	)
	row.add_child(retry)
	var menu := UiText.button(L.t("end.main_menu"), 17)
	menu.pressed.connect(func() -> void:
		Sfx.play("click", -6.0)
		main.quit_to_title()
	)
	row.add_child(menu)
	visible = true
