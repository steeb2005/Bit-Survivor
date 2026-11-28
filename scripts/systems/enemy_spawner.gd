class_name EnemySpawner
extends Node
## Drives the run: timeline waves, one-shot events, elites, boss schedule,
## global difficulty scaling. Calls into Main to actually spawn.

var main: Node = null

var _line_pool: Array = []        # active spawn lines (newest minutes stay active)
var _line_t: Array = []           # timers per line
var _last_added_minute := 0
var _event_idx := 0
var _elite_t := 45.0
var _boss_idx := 0
var _final_phase_t := 0.0
var _events: Array = []
var _sorted_bosses: Array = []


func setup(p_main: Node) -> void:
	main = p_main
	_events = DB.EVENTS.duplicate(true)
	_sorted_bosses = DB.BOSS_SCHEDULE.duplicate(true)
	_line_pool.clear()
	_line_t.clear()
	_last_added_minute = 0
	_event_idx = 0
	_elite_t = 45.0
	_boss_idx = 0
	_final_phase_t = 0.0
	_add_line(0)


func _add_line(minute: int) -> void:
	var def: Dictionary = DB.timeline_for(minute)
	_line_pool.append(def)
	_line_t.append(randf_range(0.0, float(def["interval"])))


func _physics_process(delta: float) -> void:
	if main == null or main.game_over or main.won:
		return
	var t := G.run_time
	var minute := int(t / 60.0)
	# New timeline lines (keep the 4 most recent active, VS-style stacking).
	if minute > _last_added_minute and _last_added_minute < DB.TIMELINE.size() - 1:
		_last_added_minute = mini(minute, DB.TIMELINE.size() - 1)
		_add_line(_last_added_minute)
		if _line_pool.size() > 4:
			_line_pool.pop_front()
			_line_t.pop_front()

	# Waves.
	for i in _line_pool.size():
		_line_t[i] -= delta
		if _line_t[i] <= 0.0:
			var def: Dictionary = _line_pool[i]
			_line_t[i] = float(def["interval"])
			_spawn_batch(def["pool"], int(def["batch"]), 0.0)

	# One-shot events.
	while _event_idx < _events.size() and t >= float(_events[_event_idx]["t"]):
		_run_event(_events[_event_idx])
		_event_idx += 1

	# Boss schedule (waits if a boss is still alive).
	if _boss_idx < _sorted_bosses.size() and t >= float(_sorted_bosses[_boss_idx]["t"]) and main.active_boss == null:
		main.spawn_boss(str(_sorted_bosses[_boss_idx]["id"]))
		_boss_idx += 1

	# Elites every 45s after minute 2.
	if t > 120.0:
		_elite_t -= delta
		if _elite_t <= 0.0:
			_elite_t = 45.0
			var pool: Array = DB.timeline_for(minute)["pool"]
			var id: String = pool[randi() % pool.size()]
			main.spawn_enemy(id, main.ring_pos(randf_range(380.0, 440.0)), true, 0.0)
			main.hud.toast(L.f("banner.elite_fmt", [id.replace("_", " ").to_upper()]))

	# Endgame pressure after the final boss appears.
	if t >= 900.0 and main.active_boss != null:
		_final_phase_t -= delta
		if _final_phase_t <= 0.0:
			_final_phase_t = 22.0
			_spawn_batch(["Bat", "Ghost", "Imp", "Wisp"], 8, 0.5)


func _spawn_batch(pool: Array, batch: int, warmup: float) -> void:
	if main.enemies.size() >= DB.MAX_ENEMIES:
		return
	var diff: Dictionary = DB.difficulty(float(G.run_time) / 60.0)
	for i in batch:
		if main.enemies.size() >= DB.MAX_ENEMIES:
			return
		var id: String = pool[randi() % pool.size()]
		main.spawn_enemy(id, main.ring_pos(0.0), false, warmup)


func _run_event(ev: Dictionary) -> void:
	match str(ev["type"]):
		"ring":
			main.spawn_event_ring(str(ev["id"]), int(ev["count"]))
		"rush":
			main.spawn_event_rush(str(ev["id"]), int(ev["count"]))
		"swarm":
			main.spawn_event_swarm(str(ev["id"]), int(ev["count"]))
		"boss":
			if main.active_boss == null:
				main.spawn_boss(str(ev["id"]))
		"goblin":
			main.spawn_event_goblin()
		"fountain":
			main.spawn_event_fountain()
		"elite_wave":
			main.spawn_event_elite_wave(int(ev.get("count", 3)))
