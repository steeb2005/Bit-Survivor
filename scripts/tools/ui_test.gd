class_name UiTest
extends RefCounted
## UI regression test:  godot --headless --path . -- --uitest
##
## Covers the menu flow and the hover tooltip:
##   - the map-select screen must survive a round trip to the title screen
##     (the ESC key used to crash: the scene change detached the screen
##     before `get_viewport().set_input_as_handled()` ran),
##   - every map card must keep the exact same size whatever its description
##     says (a wrapped label used to grow the frame when a map was clicked),
##   - the hover tooltip must show the current level, the description and the
##     live stats of a weapon / passive.
##
## The screens are driven through `call()` / `get()` on purpose: this file is
## preloaded by the G autoload, where the global class cache may not be built
## yet on a fresh checkout.

var _fails := 0
var _checks := 0


func _ok(cond: bool, msg: String) -> bool:
	_checks += 1
	if not cond:
		_fails += 1
		printerr("[uitest] FAIL: %s" % msg)
	return cond


func run(tree: SceneTree) -> bool:
	var title := tree.current_scene as Control
	if not _ok(title != null and title.has_method("start_run"), "title scene missing start_run"):
		return false

	# --- Title -> map select ---
	title.call("start_run", "Knight")
	var map_screen := await _await_scene(tree, "MapSelect")
	if not _ok(map_screen != null, "map select screen did not open"):
		return false
	await _wait(tree, 8)

	# --- Card geometry: identical, and stable across selections ---
	var base := _card_sizes(map_screen)
	_ok(base.size() == DB.MAP_ORDER.size(), "expected %d map cards, found %d" % [DB.MAP_ORDER.size(), base.size()])
	for id in base:
		_ok(base[id] == Vector2(238, 292), "card %s has size %s, expected (238, 292)" % [id, str(base[id])])
	for i in DB.MAP_ORDER.size():
		map_screen.call("_select", i)
		await _wait(tree, 4)
		var now := _card_sizes(map_screen)
		for id in base:
			_ok(now[id] == base[id], "card %s resized to %s after selecting a map" % [id, str(now[id])])

	# --- ESC back to the title (used to crash) ---
	_send_esc(tree)
	var back := await _await_scene(tree, "Title")
	if not _ok(back != null, "ESC did not return to the title screen"):
		return false
	await _wait(tree, 8)

	# --- Tooltip content ---
	var tooltip := back.get("_tooltip") as Control
	if not _ok(tooltip != null, "title screen has no tooltip"):
		return false
	tooltip.call("show_weapon", "knife", 5, false)
	_ok(_label_text(tooltip, "_title") == "Knife", "tooltip title is '%s'" % _label_text(tooltip, "_title"))
	_ok(_label_text(tooltip, "_level").contains("Lv 5"), "tooltip level is '%s'" % _label_text(tooltip, "_level"))
	_ok(_label_text(tooltip, "_desc") == str(DB.WEAPONS["knife"]["desc"]), "tooltip description wrong")
	var stats := _label_text(tooltip, "_stats")
	_ok(stats.contains("Damage:"), "tooltip has no damage stat")
	_ok(stats.contains("Cooldown:"), "tooltip has no cooldown stat")
	_ok(_label_text(tooltip, "_milestones").contains("Lv5"), "tooltip has no level-5 milestone")
	tooltip.call("show_weapon", "knife", 8, true)
	_ok(_label_text(tooltip, "_title") == str(DB.WEAPONS["knife"]["evo"]["name"]), "evolved tooltip title wrong")
	_ok(SpriteLib.weapon_icon("javelin") != null, "javelin icon texture missing")
	tooltip.call("show_weapon", "javelin", 6, false)
	_ok(_label_text(tooltip, "_title") == "Javelin", "javelin tooltip title wrong")
	_ok(_label_text(tooltip, "_stats").contains("Dashes:"), "javelin tooltip missing Dashes stat")
	_ok(_label_text(tooltip, "_milestones").contains("Lv6"), "javelin tooltip missing Lv6 milestone")
	tooltip.call("show_passive", "might", 3)
	_ok(_label_text(tooltip, "_title") == "Might", "passive tooltip title wrong")
	_ok(_label_text(tooltip, "_level").contains("Rank 3"), "passive tooltip rank wrong")
	_ok(_label_text(tooltip, "_stats") == DB.passive_value_text("might", 3), "passive tooltip value wrong")
	tooltip.call("hide_tip")
	_ok(not tooltip.visible, "tooltip did not hide")

	print("[uitest] %d checks, %d failures" % [_checks, _fails])
	return _fails == 0


## Wait until the current scene has the given name (max ~2 s).
func _await_scene(tree: SceneTree, scene_name: String) -> Control:
	for i in 120:
		await tree.process_frame
		var s := tree.current_scene as Control
		if s != null and s.name == scene_name:
			return s
	return null


func _wait(tree: SceneTree, frames: int) -> void:
	for i in frames:
		await tree.process_frame


func _label_text(node: Object, prop: String) -> String:
	var l: Object = node.get(prop)
	if l == null:
		return ""
	return str((l as Label).text)


func _card_sizes(map_screen: Control) -> Dictionary:
	var out := {}
	var cards: Dictionary = map_screen.get("_cards")
	for id in cards:
		out[id] = (cards[id] as Control).size
	return out


func _send_esc(tree: SceneTree) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.physical_keycode = KEY_ESCAPE
	ev.pressed = true
	tree.root.push_input(ev)
