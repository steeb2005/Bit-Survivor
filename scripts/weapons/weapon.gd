class_name Weapon
extends Node2D
## One equipped weapon instance. Behavior is data-driven from DB.WEAPONS:
##   nearest (knife), lob (axe), strike (lightning), whip, pool (holy water),
##   boomerang, orbit (sacred orb), homing (bolt), aura, linear (fireball).
## Handles its own cooldowns; spawns projectiles/pools/FX through Main.

var id := ""
var lvl := 1
var is_evolved := false
var stats := {}
var player: Player = null
var main: Node = null

var _t := 0.6
var _orbs: Array = []
var _orb_angle := 0.0
var _orb_rehit := {}
var _orb_rehit_clear_t := 0.0
var _orb_nova_t := 2.8
var _aura_sprite: AnimatedSprite2D = null
var _aura_t := 0.0
var _aura_pulse_t := 2.2
var _javelins: Array = []
var _jav_tex_idle: Texture2D = null
var _jav_tex_atk: Texture2D = null
# Reusable grid-query buffers (the weapon used to allocate a fresh Array
# for every query, several times per frame).
var _buf: Array = []
var _near_buf: Array = []


func setup(p_main: Node, p_player: Player, p_id: String, p_lvl: int, p_evo: bool) -> void:
	main = p_main
	player = p_player
	id = p_id
	lvl = p_lvl
	is_evolved = p_evo
	refresh()


func refresh() -> void:
	# The authoritative level lives in the run state (G.weapons). The node can be
	# created before the player levels the weapon up, so `lvl` has to be
	# re-read here instead of relying on the value passed to setup(). Keeping a
	# stale level meant every level-specific mechanic (both_sides, chain,
	# ricochet, ...) never reached `stats` and never fired in gameplay.
	if G != null and G.weapons.has(id):
		lvl = int(G.weapons[id])
	stats = DB.weapon_stats(id, lvl, is_evolved)
	_t = 0.25  # fire soon after equip/upgrade
	match str(stats["behavior"]):
		"orbit":
			_rebuild_orbs()
		"aura":
			_rebuild_aura()
		"javelin":
			_rebuild_javelins()


func _physics_process(delta: float) -> void:
	if player == null or not player.alive or main == null:
		return
	if main.is_frozen():
		return
	match str(stats["behavior"]):
		"orbit":
			_orbit_tick(delta)
		"aura":
			_aura_tick(delta)
		"javelin":
			_javelin_tick(delta)
		_:
			_t -= delta
			if _t <= 0.0:
				_fire()
				_t = float(stats["cooldown"]) * float(G.stats.get("cooldown", 1.0))


# ---------------------------------------------------------------------------
# Firing
# ---------------------------------------------------------------------------
func _fire() -> void:
	match str(stats["behavior"]):
		"nearest":
			_fire_knives()
		"lob":
			_fire_axes()
		"strike":
			_fire_lightning()
		"whip":
			_fire_whip()
		"pool":
			_fire_holy_water()
		"boomerang":
			_fire_boomerangs()
		"homing":
			_fire_bolts()
		"linear":
			_fire_fireball()


func _spawn_proj(sheet_key: String, pos: Vector2) -> Projectile:
	var p: Projectile = main.acquire_proj()
	main.projectiles.add_child(p)
	p.setup_proj(main, sheet_key, pos)
	p.weapon_id = id
	return p


func _nearest_target(max_r: float) -> Node2D:
	return main.grid.nearest_into(player.global_position, max_r, _near_buf)


func _fire_knives() -> void:
	var target := _nearest_target(640.0)
	var base_dir: Vector2 = player.aim_dir
	if target != null:
		base_dir = (target.global_position - player.global_position).normalized()
	var n := int(stats["count"])
	for i in n:
		var dir := base_dir.rotated((i - (n - 1) * 0.5) * deg_to_rad(8.0))
		var p := _spawn_proj("knife", player.global_position + dir * 10.0)
		p.vel = dir * float(stats["speed"])
		p.damage = float(stats["damage"])
		p.pierce = int(stats["pierce"])
		p._pierce_left = p.pierce
		p.lifetime = float(stats["lifetime"])
		p.knockback = float(stats["knockback"])
		p.rotation = dir.angle()
		p.weapon = self
		if stats.has("ricochet"):
			p.ricochet = true
	Sfx.play("shoot", -8.0)


func _fire_axes() -> void:
	var n := int(stats["count"])
	var g_area := float(G.stats.get("area", 1.0))
	for i in n:
		var p := _spawn_proj("axe", player.global_position + Vector2(randf_range(-6, 6), -6))
		if is_evolved:
			var a := TAU * float(i) / float(maxi(n, 1))
			p.behavior = "linear"
			p.vel = Vector2.from_angle(a) * float(stats["speed"])
			p.gravity = 0.0
			p.spin = 12.0
		else:
			p.behavior = "lob"
			p.vel = Vector2(player.aim_dir.x * randf_range(35.0, 120.0) + randf_range(-60.0, 60.0), randf_range(-470.0, -400.0))
			p.gravity = 880.0
			p.spin = randf_range(7.5, 11.0)
			# Boomerang Return (Lv5): come back to the player after the apex.
			if stats.has("lob_return"):
				p.lob_return = true
		p.damage = float(stats["damage"])
		p.pierce = int(stats["pierce"])
		p._pierce_left = p.pierce
		p.lifetime = float(stats["lifetime"])
		p.knockback = float(stats["knockback"])
		p.weapon = self
		# Explosive Impact (Lv6): burst on contact for AoE.
		p.explode_radius = maxf(p.explode_radius, float(stats.get("aoe", 0.0)))
		p.scale = Vector2.ONE * g_area
	Sfx.play("axe", -8.0)


func _fire_lightning() -> void:
	var on_screen: Array = main.enemies_on_screen(40)
	if on_screen.is_empty():
		_t = 0.4  # retry soon instead of wasting the cooldown
		return
	on_screen.shuffle()
	var n := mini(int(stats["count"]), on_screen.size())
	var radius := 26.0 * float(stats["area"]) * float(G.stats.get("area", 1.0))
	var struck: Array = []
	for i in n:
		var e: Node2D = on_screen[i]
		var hits := 2 if stats.has("double_strike") else 1
		for h in hits:
			main.lightning_strike(e.global_position, float(stats["damage"]), radius, float(stats["knockback"]))
		struck.append(e)
		# Chain Lightning (Lv5): each bolt arcs to one nearby foe it has not
		# already hit this volley.
		if stats.has("chain"):
			var near: Array = _buf
			near.clear()
			main.grid.query_circle(e.global_position, radius * 2.2, near)
			for o in near:
				if o == null or not is_instance_valid(o) or not o.alive:
					continue
				if struck.has(o):
					continue
				main.lightning_strike(o.global_position, float(stats["damage"]) * 0.7, radius, float(stats["knockback"]))
				struck.append(o)
				break
	Sfx.play("lightning", -6.0)


## Which sides the whip lashes this shot: the side the player is aiming at,
## plus the opposite one once the Lv4 "Two-Way Lash" flag is live.
func whip_sides() -> Array:
	var aim_side: int = 1 if player.aim_dir.x >= 0 else -1
	if stats.has("both_sides"):
		return [aim_side, -aim_side]
	return [aim_side]


func _fire_whip() -> void:
	var area := float(stats["area"]) * float(G.stats.get("area", 1.0))
	var w := 84.0 * area
	var h := 42.0 * area
	var off := 52.0 * area
	# Attack where the player is facing (aim direction). Right by default when
	# aiming straight up/down. Level 4 "Two-Way Lash" adds the opposite side.
	var sides: Array = whip_sides()
	var ls := float(stats.get("lifesteal", 0.0))
	var heal_cap := 4.0 if is_evolved else 2.5
	var healed := 0.0
	var slash_tint := Color(1.0, 0.16, 0.2, 1.0) if is_evolved else Color.WHITE
	for side in sides:
		var flip: bool = side < 0
		var rect := Rect2(player.global_position + Vector2(side * off - w * 0.5, -h * 0.5), Vector2(w, h))
		var found: Array = _buf
		found.clear()
		main.grid.query_rect(rect, found)
		main.hit_breakables_rect(rect, float(stats["damage"]))
		for e in found:
			if e != null and is_instance_valid(e) and e.alive:
				var dealt := Combat.hit(main, e, float(stats["damage"]), player.global_position, float(stats["knockback"]), 2.0, id)
				# Life Leech (Lv6): heal a share of damage dealt, capped per swing
				# so large crowds don't make the player unkillable.
				if ls > 0.0 and dealt > 0.0 and healed < heal_cap:
					var gain := minf(dealt * ls, heal_cap - healed)
					healed += gain
					player.heal(gain, false)
		# Whip slash sheet: 96x32 cells sweeping out horizontally from the player.
		var pivot := Vector2(44.0 * float(side), 0.0)
		Fx.play_strip(main.fx_layer, player.global_position + Vector2(0, -2.0),
				DB.PROJ_SHEETS["whip"], w / 88.0, flip, 0.0, 1.0, pivot, slash_tint)
	Sfx.play("whip", -8.0)


func _fire_holy_water() -> void:
	var n := int(stats["count"])
	for i in n:
		var target := player.global_position \
			+ Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * randf_range(30.0, 110.0) \
			* float(stats["area"]) * float(G.stats.get("area", 1.0))
		var p := _spawn_proj("flask", player.global_position + Vector2(0, -8))
		p.behavior = "flask"
		p.vel = (target - p.position) / float(stats["lifetime"])
		p.vel.y -= 180.0  # arc up before gravity brings it down
		p.gravity = 560.0
		p.spin = 7.5
		p.lifetime = float(stats["lifetime"])
		p.weapon = self
	Sfx.play("holy", -8.0)


func _fire_boomerangs() -> void:
	var target := _nearest_target(620.0)
	var base_dir: Vector2 = player.aim_dir
	if target != null:
		base_dir = (target.global_position - player.global_position).normalized()
	var n := int(stats["count"])
	for i in n:
		var dir := base_dir.rotated((i - (n - 1) * 0.5) * deg_to_rad(14.0))
		var p := _spawn_proj("boomerang", player.global_position)
		p.behavior = "boomerang"
		p.vel = dir * float(stats["speed"])
		p.damage = float(stats["damage"])
		p.rehit = float(stats["interval"])
		p.lifetime = float(stats["lifetime"])
		p.knockback = float(stats["knockback"])
		p.weapon = self
	Sfx.play("shoot", -10.0, 0.2)


func _fire_bolts() -> void:
	var n := int(stats["count"])
	for i in n:
		var dir := player.aim_dir.rotated(randf_range(-0.4, 0.4))
		var p := _spawn_proj("bolt", player.global_position + dir * 8.0)
		p.behavior = "homing"
		p.vel = dir * float(stats["speed"])
		p.homing_speed = float(stats["speed"])
		p.damage = float(stats["damage"])
		p.pierce = int(stats["pierce"])
		p._pierce_left = p.pierce
		p.lifetime = float(stats["lifetime"])
		p.knockback = float(stats["knockback"])
		p.rotation = dir.angle()
		p.weapon = self
	Sfx.play("bolt", -10.0)


func _fire_fireball() -> void:
	var n := int(stats["count"])
	for i in n:
		var dir := player.aim_dir.rotated((i - (n - 1) * 0.5) * deg_to_rad(10.0))
		var p := _spawn_proj("fireball", player.global_position + dir * 10.0)
		p.behavior = "linear"
		p.vel = dir * float(stats["speed"])
		p.damage = float(stats["damage"])
		p.pierce = int(stats["pierce"])
		p._pierce_left = p.pierce
		p.lifetime = float(stats["lifetime"])
		p.knockback = float(stats["knockback"])
		p.explode_radius = float(stats["aoe"])
		p.rotation = dir.angle()
		p.weapon = self
		if stats.has("trail"):
			p.trail = true
	Sfx.play("shoot_fire", -8.0)


# ---------------------------------------------------------------------------
# Persistent behaviors
# ---------------------------------------------------------------------------
func _rebuild_orbs() -> void:
	for o in _orbs:
		o.queue_free()
	_orbs.clear()
	_orb_rehit.clear()
	var n := int(stats["count"])
	for i in n:
		var s := AnimatedSprite2D.new()
		var meta: Array = DB.PROJ_SHEETS["orbit"]
		s.sprite_frames = SpriteLib.strip_frames("orbit", meta[0], meta[1], meta[2], meta[3], meta[4], true)
		s.play("fx")
		s.z_index = 4
		var sc := 1.25 * float(stats["area"]) * float(G.stats.get("area", 1.0))
		s.scale = Vector2.ONE * sc
		add_child(s)
		_orbs.append(s)


func _orbit_tick(delta: float) -> void:
	var r := float(stats["radius"]) * float(G.stats.get("area", 1.0))
	var spin := float(stats["spin"])
	if stats.has("spin_mult"):
		spin *= float(stats["spin_mult"])
	_orb_angle += spin * delta
	_orb_rehit_clear_t -= delta
	if _orb_rehit_clear_t <= 0.0:
		_orb_rehit_clear_t = 5.0
		if _orb_rehit.size() > 400:
			_orb_rehit.clear()
	# Nova Pulse (Lv7): every 2.5s each orb bursts outward, damaging whatever
	# sits close to it. Turns the passive shield into an active weapon.
	if stats.has("nova"):
		_orb_nova_t -= delta
		if _orb_nova_t <= 0.0:
			_orb_nova_t = 2.8
			_orb_nova_burst()
	var now := Time.get_ticks_msec() / 1000.0
	var n := _orbs.size()
	if n == 0:
		return
	for i in n:
		var a := _orb_angle + TAU * float(i) / float(n)
		var pos := player.global_position + Vector2.from_angle(a) * r
		var orb: AnimatedSprite2D = _orbs[i]
		orb.position = to_local(pos)
		orb.rotation += 3.2 * delta
		var found: Array = _buf
		found.clear()
		main.grid.query_circle(pos, 10.0 * float(stats["area"]) * float(G.stats.get("area", 1.0)), found)
		for e in found:
			if e == null or not is_instance_valid(e) or not e.alive:
				continue
			var eid: int = e.get_instance_id()
			if _orb_rehit.has(eid) and float(_orb_rehit[eid]) > now:
				continue
			_orb_rehit[eid] = now + float(stats["interval"])
			Combat.hit(main, e, float(stats["damage"]), pos, float(stats["knockback"]), 2.0, id)
			Sfx.play("hit", -16.0, 0.2)


## Nova Pulse burst: damage + FX around every orb.
func _orb_nova_burst() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var burst_r := 44.0 * float(G.stats.get("area", 1.0))
	for orb in _orbs:
		if orb == null or not is_instance_valid(orb):
			continue
		var pos := to_global(orb.position)
		Fx.sparkle(main.fx_layer, pos, 1.1)
		var found: Array = _buf
		found.clear()
		main.grid.query_circle(pos, burst_r, found)
		for e in found:
			if e == null or not is_instance_valid(e) or not e.alive:
				continue
			var eid: int = e.get_instance_id()
			if _orb_rehit.has(eid) and float(_orb_rehit[eid]) > now:
				continue
			_orb_rehit[eid] = now + 0.25
			Combat.hit(main, e, float(stats["damage"]) * 0.6, pos, float(stats["knockback"]), 2.0, id)
	Sfx.play("hit", -14.0, 0.25)


func _rebuild_aura() -> void:
	if _aura_sprite == null:
		_aura_sprite = AnimatedSprite2D.new()
		var meta: Array = DB.PROJ_SHEETS["aura"]
		_aura_sprite.sprite_frames = SpriteLib.strip_frames("aura", meta[0], meta[1], meta[2], meta[3], meta[4], true)
		_aura_sprite.play("fx")
		_aura_sprite.modulate = Color(1, 1, 1, 0.55)
		# Absolute z -1 sits strictly above Ground (-2) and below World entities
		# (enemies at 0, pickups at 1, player/boss/props at 2).
		_aura_sprite.z_as_relative = false
		_aura_sprite.z_index = -1
		add_child(_aura_sprite)


func _aura_tick(delta: float) -> void:
	var r := float(stats["radius"]) * float(stats["area"]) * float(G.stats.get("area", 1.0))
	_aura_sprite.scale = Vector2.ONE * (r * 2.0 / float(DB.PROJ_SHEETS["aura"][1]))
	_aura_t -= delta
	# Holy Burst (Lv3): periodic radiant burst dealing bonus holy damage to
	# every foe inside the field (no knockback).
	if stats.has("holy_burst"):
		_aura_pulse_t -= delta
		if _aura_pulse_t <= 0.0:
			_aura_pulse_t = 2.2
			var burst_dmg := float(stats["damage"]) * 1.6
			var burst: Array = _buf
			burst.clear()
			main.grid.query_circle(player.global_position, r, burst)
			main.hit_breakables_circle(player.global_position, r, burst_dmg)
			for e in burst:
				if e == null or not is_instance_valid(e) or not e.alive:
					continue
				Combat.hit(main, e, burst_dmg, player.global_position, 0.0, 2.0, id)
			Fx.sparkle(main.fx_layer, player.global_position, clampf(r / 30.0, 0.8, 2.0))
			Sfx.play("holy", -14.0, 0.25)
	if _aura_t > 0.0:
		return
	_aura_t = float(stats["interval"])
	var found: Array = _buf
	found.clear()
	main.grid.query_circle(player.global_position, r, found)
	main.hit_breakables_circle(player.global_position, r, float(stats["damage"]))
	for e in found:
		if e == null or not is_instance_valid(e) or not e.alive:
			continue
		Combat.hit(main, e, float(stats["damage"]), player.global_position, float(stats["knockback"]), 2.0, id)
		if stats.has("slow") and e.has_method("apply_slow"):
			# Holy Ground (Lv5): foes inside the field trudge along.
			e.apply_slow(float(stats["slow"]), 0.7)
	# Gentle pulse so the field reads as active.
	var pulse := 0.45 + 0.15 * absf(sin(G.run_time * 3.0))
	_aura_sprite.modulate = Color(1, 1, 1, pulse)


# ---------------------------------------------------------------------------
# Javelin (persistent two-phase hover + straight-line dash attacker)
# ---------------------------------------------------------------------------
func _rebuild_javelins() -> void:
	if _jav_tex_idle == null:
		_jav_tex_idle = load(str(DB.PROJ_SHEETS["javelin"][0]))
	if _jav_tex_atk == null:
		_jav_tex_atk = load(str(DB.PROJ_SHEETS["javelin_attack"][0]))
	var target_n := int(stats["count"])
	var sc := float(stats["area"]) * float(G.stats.get("area", 1.0))
	# Trim excess javelins if level was lowered (e.g. during tests).
	while _javelins.size() > target_n:
		var old: Dictionary = _javelins.pop_back()
		var sp: Sprite2D = old.get("sprite")
		if sp != null and is_instance_valid(sp):
			sp.queue_free()
	# Add new javelins until we reach count.
	var base_pos := player.global_position if player != null else global_position
	while _javelins.size() < target_n:
		var idx := _javelins.size()
		var sp := Sprite2D.new()
		sp.texture = _jav_tex_idle
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.top_level = true
		sp.z_as_relative = false
		sp.z_index = 5
		var off := _javelin_reset_offset(idx)
		sp.global_position = base_pos + off
		sp.scale = Vector2.ONE * sc
		add_child(sp)
		_javelins.append({
			"sprite": sp,
			"attacking": false,
			"targets": [],
			"angle": Vector2.RIGHT,
			"reset_pos": base_pos + off,
			"attack_t": 0.45 + float(idx) * 0.55,
			"dash_t": 0.0,
			"reset_t": 3.0,
			"hit_ids": {},
			"tween": null,
		})
	# Keep scale in sync for existing javelins.
	for j in _javelins:
		var sp: Sprite2D = j["sprite"]
		if sp != null and is_instance_valid(sp):
			sp.scale = Vector2.ONE * sc


func _javelin_reset_offset(idx: int) -> Vector2:
	var dirs := [Vector2(50.0, 0.0), Vector2(-50.0, 0.0), Vector2(0.0, 50.0), Vector2(0.0, -50.0)]
	return dirs[(randi() + idx) % 4]


func _javelin_tick(delta: float) -> void:
	if _javelins.is_empty():
		return
	var area := float(stats["area"]) * float(G.stats.get("area", 1.0))
	var spd := float(stats["speed"])
	var hit_r := 12.0 * area
	for i in _javelins.size():
		var j: Dictionary = _javelins[i]
		var sp: Sprite2D = j["sprite"]
		if sp == null or not is_instance_valid(sp):
			continue
		sp.scale = Vector2.ONE * area
		if bool(j["attacking"]):
			# Attack phase: dash in a straight line piercing every enemy hit.
			var ang: Vector2 = j["angle"]
			sp.global_position += ang * spd * delta
			var found: Array = _buf
			found.clear()
			main.grid.query_circle(sp.global_position, hit_r, found)
			main.hit_breakables_circle(sp.global_position, hit_r, float(stats["damage"]))
			var hit_ids: Dictionary = j["hit_ids"]
			for e in found:
				if e == null or not is_instance_valid(e) or not e.alive:
					continue
				var eid: int = e.get_instance_id()
				if hit_ids.has(eid):
					continue
				hit_ids[eid] = true
				Combat.hit(main, e, float(stats["damage"]), sp.global_position, float(stats["knockback"]), 2.0, id)
			j["dash_t"] = float(j["dash_t"]) - delta
			if float(j["dash_t"]) <= 0.0:
				var targets: Array = j["targets"]
				if not targets.is_empty():
					targets.remove_at(0)
				if not targets.is_empty():
					if stats.has("jav_burst"):
						_javelin_turn_burst(sp.global_position, area)
					_javelin_begin_dash(j)
				else:
					_javelin_end_attack(j)
		else:
			# Idle / follow phase: hover around the player and wait for cooldown.
			j["reset_t"] = float(j["reset_t"]) - delta
			if float(j["reset_t"]) <= 0.0:
				j["reset_t"] = 3.0
				j["reset_pos"] = player.global_position + _javelin_reset_offset(i)
			var reset_pos: Vector2 = j["reset_pos"]
			var dist_from_player := sp.global_position.distance_to(player.global_position)
			var ret_spd := spd if dist_from_player > 260.0 else 35.0
			if sp.global_position.distance_to(reset_pos) > 2.0:
				sp.global_position += sp.global_position.direction_to(reset_pos) * ret_spd * delta
			if dist_from_player > 1.0:
				sp.rotation = sp.global_position.direction_to(player.global_position).angle() + deg_to_rad(135.0)
			j["attack_t"] = float(j["attack_t"]) - delta
			if float(j["attack_t"]) <= 0.0:
				_javelin_start_attack(j)


func _javelin_start_attack(j: Dictionary) -> void:
	var on_screen: Array = main.enemies_on_screen(40)
	if on_screen.is_empty():
		j["attack_t"] = 0.4
		return
	var targets: Array = j["targets"]
	targets.clear()
	var n_paths := maxi(1, int(stats["paths"]))
	var last_e: Node2D = null
	for _k in n_paths:
		var pick: Node2D = on_screen[randi() % on_screen.size()]
		if on_screen.size() > 1 and pick == last_e:
			pick = on_screen[(on_screen.find(pick) + 1) % on_screen.size()]
		last_e = pick
		targets.append(pick.global_position)
	j["attacking"] = true
	var sp: Sprite2D = j["sprite"]
	sp.texture = _jav_tex_atk
	_javelin_begin_dash(j)


func _javelin_begin_dash(j: Dictionary) -> void:
	var sp: Sprite2D = j["sprite"]
	var targets: Array = j["targets"]
	var tgt: Vector2 = targets[0]
	var ang := sp.global_position.direction_to(tgt)
	if ang.length_squared() < 0.001:
		ang = Vector2.RIGHT
	j["angle"] = ang
	j["dash_t"] = 0.90
	(j["hit_ids"] as Dictionary).clear()
	var prev_tw = j.get("tween")
	if prev_tw is Tween and prev_tw.is_valid():
		prev_tw.kill()
	var tw := create_tween()
	var target_rot := ang.angle() + deg_to_rad(135.0)
	tw.tween_property(sp, "rotation", target_rot, 0.2).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	j["tween"] = tw
	Sfx.play("shoot", -10.0, 0.25)


func _javelin_end_attack(j: Dictionary) -> void:
	j["attacking"] = false
	var sp: Sprite2D = j["sprite"]
	if sp != null and is_instance_valid(sp):
		sp.texture = _jav_tex_idle
	j["attack_t"] = float(stats["cooldown"]) * float(G.stats.get("cooldown", 1.0))


## Lv6 shockwave emitted when a javelin snaps to its next target.
func _javelin_turn_burst(pos: Vector2, area: float) -> void:
	var burst_r := 42.0 * area
	var burst_dmg := float(stats["damage"]) * 0.75
	Fx.sparkle(main.fx_layer, pos, clampf(area, 0.9, 1.8))
	var found: Array = _buf
	found.clear()
	main.grid.query_circle(pos, burst_r, found)
	main.hit_breakables_circle(pos, burst_r, burst_dmg)
	for e in found:
		if e == null or not is_instance_valid(e) or not e.alive:
			continue
		Combat.hit(main, e, burst_dmg, pos, float(stats["knockback"]) * 0.5, 2.0, id)
	Sfx.play("hit", -14.0, 0.3)
