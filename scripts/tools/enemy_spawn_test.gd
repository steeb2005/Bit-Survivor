extends RefCounted
## Headless harness for the sectioned spawn system.
##
## Run with:  godot --headless --path . -- --enemytest
##
## Checks that
##   1. every spawn section only produces enemies from its own roster,
##   2. the weakest ids never show up in the late game (minute 8+),
##   3. an id that returns in a later section comes back tougher
##      (hp/dmg scale up with the tier),
##   4. the spawn rate stays inside the per-section target,
##   5. the enemy count stays below the hard cap, and
##   6. the frame budget holds with a full field (the lag guard).

var main: Node
var checks := 0
var failures: Array = []


func _ok(cond: bool, what: String) -> bool:
	checks += 1
	if not cond:
		failures.append(what)
		print("[etest] FAIL: ", what)
	return cond


func run(p_main: Node) -> bool:
	main = p_main
	main.player.invulnerable_god = true
	await _check_sections()
	await _check_tier_scaling()
	await _check_xp_scaling()
	await _check_rate_and_cap()
	await _check_frame_budget()
	print("[etest] %d checks, %d failures" % [checks, failures.size()])
	return failures.is_empty()


# ---------------------------------------------------------------------------
# 1 + 2: roster and weak-id checks
# ---------------------------------------------------------------------------
func _check_sections() -> void:
	if main.get("spawner") == null:
		_ok(false, "main scene has no spawner")
		return
	for section in DB.SPAWN_SECTIONS:
		var sid := str(section["id"])
		var start_min := float(section["start"])
		_clear_enemies()
		G.run_time = start_min * 60.0 + 1.0
		var allowed: Array = DB.section_roster(section)
		var weak_allowed := false
		for id in allowed:
			if DB.is_weak_id(str(id)):
				weak_allowed = true
		# Late sections may not carry weak ids at all.
		if start_min >= 8.0:
			_ok(not weak_allowed, "%s must not contain weak ids (%s)" % [sid, str(allowed)])
		# Spawn a bunch of waves and check every single spawn.
		for w in 12:
			main.spawner.debug_spawn_wave()
		var bad: Array = []
		var weak_seen: Array = []
		for e in main.enemies:
			if not is_instance_valid(e) or not e.alive:
				continue
			if not allowed.has(e.id):
				bad.append(e.id)
			if start_min >= 8.0 and DB.is_weak_id(e.id):
				weak_seen.append(e.id)
		_ok(bad.is_empty(), "%s spawned ids outside its roster: %s" % [sid, str(bad)])
		_ok(weak_seen.is_empty(), "%s spawned weak ids: %s" % [sid, str(weak_seen)])
		_ok(main.enemies.size() > 0, "%s spawned nothing" % sid)
		print("[etest] section %-8s roster=%s spawned=%d" % [sid, str(allowed), main.enemies.size()])


# ---------------------------------------------------------------------------
# 3: an id that returns in a later section is tougher
# ---------------------------------------------------------------------------
func _check_tier_scaling() -> void:
	var seen := {}
	for section in DB.SPAWN_SECTIONS:
		var start_min := float(section["start"])
		var scale: Dictionary = DB.section_scale(section)
		var diff: Dictionary = DB.difficulty(start_min)
		for id in section.get("pool", []):
			var sid := str(id)
			var hp_mult := float(diff["hp"]) * float(scale["hp"])
			var dmg_mult := float(diff["dmg"]) * float(scale["dmg"])
			if seen.has(sid):
				var prev: Dictionary = seen[sid]
				_ok(hp_mult > float(prev["hp"]),
					"%s must be tougher in %s (hp %.2f -> %.2f)" % [sid, str(section["id"]), float(prev["hp"]), hp_mult])
				_ok(dmg_mult >= float(prev["dmg"]),
					"%s must not be weaker in %s (dmg %.2f -> %.2f)" % [sid, str(section["id"]), float(prev["dmg"]), dmg_mult])
			seen[sid] = {"hp": hp_mult, "dmg": dmg_mult}
	# The same has to hold for the carry-over roster: a returning id is
	# spawned with the NEW section's multipliers.
	for section in DB.SPAWN_SECTIONS:
		for id in section.get("carry", []):
			var sid := str(id)
			var scale: Dictionary = DB.section_scale(section)
			var diff: Dictionary = DB.difficulty(float(section["start"]))
			var hp_mult := float(diff["hp"]) * float(scale["hp"])
			_ok(hp_mult > 1.0, "carry-over %s must be scaled up in %s" % [sid, str(section["id"])])


## Fewer enemies have to be worth more XP, otherwise the level-up curve
## stalls: every era after the first multiplies the XP of its roster.
func _check_xp_scaling() -> void:
	var prev := 0.0
	var list := []
	for section in DB.SPAWN_SECTIONS:
		var xp := float(DB.section_scale(section).get("xp", 1.0))
		_ok(xp >= prev - 0.001, "%s XP multiplier must not drop" % str(section["id"]))
		prev = xp
		list.append("%.1f" % xp)
	print("[etest] XP multipliers: %s" % str(list))


# ---------------------------------------------------------------------------
# 4 + 5: rate targets and the hard cap
# ---------------------------------------------------------------------------
func _check_rate_and_cap() -> void:
	var prev_rate := 0.0
	for section in DB.SPAWN_SECTIONS:
		var rate := DB.section_rate(section)
		_ok(rate >= 0.5, "%s spawn rate %.2f/s is too slow" % [str(section["id"]), rate])
		_ok(rate <= 6.0, "%s spawn rate %.2f/s is too fast" % [str(section["id"]), rate])
		_ok(rate >= prev_rate - 0.001, "%s spawn rate must not drop" % str(section["id"]))
		prev_rate = rate
		print("[etest] section %-8s rate=%.2f/s (interval %.2fs x %d)" % [
			str(section["id"]), rate, float(section["interval"]), int(section["batch"])])
	# Hammer the endgame spawner: the count must never pass the cap.
	_clear_enemies()
	G.run_time = 13.0 * 60.0
	for i in 400:
		main.spawner.debug_spawn_wave()
	_ok(main.enemies.size() <= DB.MAX_ENEMIES,
		"enemy count %d exceeded the cap %d" % [main.enemies.size(), DB.MAX_ENEMIES])
	print("[etest] cap check: %d enemies (cap %d)" % [main.enemies.size(), DB.MAX_ENEMIES])


# ---------------------------------------------------------------------------
# 6: frame budget with a full field
# ---------------------------------------------------------------------------
func _check_frame_budget() -> void:
	_clear_enemies()
	G.run_time = 13.0 * 60.0
	var pool: Array = DB.section_roster(DB.section_for_minute(13.0))
	while main.enemies.size() < DB.MAX_ENEMIES:
		var id := str(pool[randi() % pool.size()])
		var a := randf() * TAU
		var r := randf_range(60.0, 430.0)
		main.spawn_enemy(id, main.player.global_position + Vector2.from_angle(a) * r, false, 0.0)
	# Measure the real cost of a physics tick: at 60 Hz the engine simply
	# waits for the next tick, which hides the work.
	var old_tps := Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second = 1000
	for i in 30:
		await main.get_tree().physics_frame
		_keep_alive()
	var t0 := Time.get_ticks_usec()
	for i in 240:
		await main.get_tree().physics_frame
		_keep_alive()
	var t1 := Time.get_ticks_usec()
	Engine.physics_ticks_per_second = old_tps
	var per_tick := float(t1 - t0) / 240.0 / 1000.0
	print("[etest] frame budget: %d enemies -> %.3f ms/tick" % [main.enemies.size(), per_tick])
	_ok(per_tick < 8.0, "physics tick cost %.3f ms is too high at %d enemies" % [per_tick, main.enemies.size()])


## Keep the test crowd alive (and the tree unpaused) while measuring.
func _keep_alive() -> void:
	main.clear_freeze()
	if G.pending_levels > 0:
		var menu = main.get("levelup_menu")
		if menu != null and menu.visible:
			menu.debug_pick(0)
	for e in main.enemies:
		if is_instance_valid(e) and e.alive:
			e.hp = 1000000000.0
			e.max_hp = 1000000000.0


func _clear_enemies() -> void:
	for e in main.enemies.duplicate():
		if is_instance_valid(e):
			e.alive = false
			e.dying = true
			main.release_enemy(e)
