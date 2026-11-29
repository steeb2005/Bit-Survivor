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
var _whip_side := 1
var _orbs: Array = []
var _orb_angle := 0.0
var _orb_rehit := {}
var _orb_rehit_clear_t := 0.0
var _aura_sprite: AnimatedSprite2D = null
var _aura_t := 0.0


func setup(p_main: Node, p_player: Player, p_id: String, p_lvl: int, p_evo: bool) -> void:
	main = p_main
	player = p_player
	id = p_id
	lvl = p_lvl
	is_evolved = p_evo
	refresh()


func refresh() -> void:
	stats = DB.weapon_stats(id, lvl, is_evolved)
	_t = 0.25  # fire soon after equip/upgrade
	match str(stats["behavior"]):
		"orbit":
			_rebuild_orbs()
		"aura":
			_rebuild_aura()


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
	return p


func _nearest_target(max_r: float) -> Node2D:
	return main.grid.nearest(player.global_position, max_r)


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
	Sfx.play("shoot", -8.0)


func _fire_axes() -> void:
	var n := int(stats["count"])
	for i in n:
		var p := _spawn_proj("axe", player.global_position + Vector2(randf_range(-6, 6), -6))
		p.behavior = "lob"
		p.vel = Vector2(player.aim_dir.x * randf_range(40.0, 140.0) + randf_range(-70.0, 70.0), randf_range(-540.0, -460.0))
		p.gravity = 1150.0
		p.spin = randf_range(9.0, 13.0)
		p.damage = float(stats["damage"])
		p.pierce = int(stats["pierce"])
		p._pierce_left = p.pierce
		p.lifetime = float(stats["lifetime"])
		p.knockback = float(stats["knockback"])
		p.weapon = self
	Sfx.play("axe", -8.0)


func _fire_lightning() -> void:
	var on_screen: Array = main.enemies_on_screen(40)
	if on_screen.is_empty():
		_t = 0.4  # retry soon instead of wasting the cooldown
		return
	on_screen.shuffle()
	var n := mini(int(stats["count"]), on_screen.size())
	var radius := 26.0 * float(stats["area"]) * float(G.stats.get("area", 1.0))
	for i in n:
		var e: Node2D = on_screen[i]
		main.lightning_strike(e.global_position, float(stats["damage"]), radius, float(stats["knockback"]))
	Sfx.play("lightning", -6.0)


func _fire_whip() -> void:
	var area := float(stats["area"]) * float(G.stats.get("area", 1.0))
	var w := 84.0 * area
	var h := 42.0 * area
	var off := 52.0 * area
	var sides: Array = []
	if int(stats["count"]) >= 2:
		sides = [1, -1]
	else:
		sides = [_whip_side]
		_whip_side *= -1
	for s in sides:
		var rect := Rect2(player.global_position + Vector2(s * off - w * 0.5, -h * 0.5), Vector2(w, h))
		var found: Array = []
		main.grid.query_rect(rect, found)
		for e in found:
			if e != null and is_instance_valid(e) and e.alive:
				Combat.hit(main, e, float(stats["damage"]), player.global_position, float(stats["knockback"]))
				if stats.has("lifesteal") and randf() < float(stats["lifesteal"]):
					player.heal(2.0, false)
		var flip: bool = s < 0
		# Whip-crack sheet: 96x40 cells with the handle at (5,22), so the sprite
		# is offset to put the handle on the player and let the arc sweep out.
		# flip_h mirrors the UVs inside the same rect, hence the sign on offset.x.
		var pivot := Vector2(43.0 * float(s), -2.0)
		Fx.play_strip(main.fx_layer, player.global_position + Vector2(0, -2.0),
				DB.PROJ_SHEETS["whip"], w / 84.0, flip, 0.0, 1.0, pivot)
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
		p.vel.y -= 190.0  # arc up before gravity brings it down
		p.gravity = 760.0
		p.spin = 9.0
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
	var now := Time.get_ticks_msec() / 1000.0
	var n := _orbs.size()
	if n == 0:
		return
	for i in n:
		var a := _orb_angle + TAU * float(i) / float(n)
		var pos := player.global_position + Vector2.from_angle(a) * r
		var orb: AnimatedSprite2D = _orbs[i]
		orb.position = to_local(pos)
		orb.rotation += 4.0 * delta
		var found: Array = []
		main.grid.query_circle(pos, 10.0 * float(G.stats.get("area", 1.0)), found)
		for e in found:
			if e == null or not is_instance_valid(e) or not e.alive:
				continue
			var eid: int = e.get_instance_id()
			if _orb_rehit.has(eid) and float(_orb_rehit[eid]) > now:
				continue
			_orb_rehit[eid] = now + float(stats["interval"])
			Combat.hit(main, e, float(stats["damage"]), pos, float(stats["knockback"]))
			Sfx.play("hit", -16.0, 0.2)


func _rebuild_aura() -> void:
	if _aura_sprite == null:
		_aura_sprite = AnimatedSprite2D.new()
		var meta: Array = DB.PROJ_SHEETS["aura"]
		_aura_sprite.sprite_frames = SpriteLib.strip_frames("aura", meta[0], meta[1], meta[2], meta[3], meta[4], true)
		_aura_sprite.play("fx")
		_aura_sprite.modulate = Color(1, 1, 1, 0.55)
		_aura_sprite.z_index = -1
		add_child(_aura_sprite)


func _aura_tick(delta: float) -> void:
	var r := float(stats["radius"]) * float(stats["area"]) * float(G.stats.get("area", 1.0))
	_aura_sprite.scale = Vector2.ONE * (r * 2.0 / 32.0)
	_aura_t -= delta
	if _aura_t > 0.0:
		return
	_aura_t = float(stats["interval"])
	var found: Array = []
	main.grid.query_circle(player.global_position, r, found)
	for e in found:
		if e == null or not is_instance_valid(e) or not e.alive:
			continue
		Combat.hit(main, e, float(stats["damage"]), player.global_position, float(stats["knockback"]))
		if stats.has("slow"):
			e.apply_slow(float(stats["slow"]), 0.7)
	# Gentle pulse so the field reads as active.
	var pulse := 0.45 + 0.15 * absf(sin(G.run_time * 3.0))
	_aura_sprite.modulate = Color(1, 1, 1, pulse)
