class_name Projectile
extends Node2D
## Pooled projectile with several behaviors driven by the weapon system:
## linear, lob (axe), flask (holy water delivery), homing (bolt),
## boomerang (out-and-back), strike (lightning visual).

var vel := Vector2.ZERO
var damage := 10.0
var pierce := 1
var knockback := 60.0
var lifetime := 1.5
var behavior := "linear"
var spin := 0.0
var gravity := 0.0
var explode_radius := 0.0
var rehit := -1.0        # >= 0: can hit the same enemy again after this many seconds
var homing_speed := 0.0
var weapon: Node = null  # owning weapon (for lifesteal flags etc.)
var main: Node = null
var sprite: AnimatedSprite2D

var _hits := {}          # instance_id -> time when re-hit is allowed
var _pierce_left := 1
var _flight_t := 0.0
var _retarget_t := 0.0
var _boomerang_phase := 0  # 0 out, 1 return
var _dead := false


func setup_proj(p_main: Node, sheet_key: String, pos: Vector2) -> void:
	main = p_main
	position = pos
	vel = Vector2.ZERO
	_hits.clear()
	_pierce_left = 1
	_flight_t = 0.0
	_retarget_t = 0.0
	_boomerang_phase = 0
	_dead = false
	damage = 10.0
	pierce = 1
	knockback = 60.0
	lifetime = 1.5
	behavior = "linear"
	spin = 0.0
	gravity = 0.0
	explode_radius = 0.0
	rehit = -1.0
	rotation = 0.0
	scale = Vector2.ONE
	modulate = Color(1, 1, 1)
	z_index = 5
	if sprite == null:
		sprite = AnimatedSprite2D.new()
		add_child(sprite)
	var meta: Array = DB.PROJ_SHEETS[sheet_key]
	sprite.sprite_frames = SpriteLib.strip_frames(sheet_key, meta[0], meta[1], meta[2], meta[3], meta[4], true)
	sprite.play("fx")
	sprite.frame = 0
	sprite.rotation = 0.0
	sprite.scale = Vector2.ONE


func _physics_process(delta: float) -> void:
	if _dead or main == null:
		return
	# Flasks land on their own clock: check against the full airtime BEFORE the
	# shared countdown subtracts this frame. Comparing against the already
	# decremented lifetime made the flask burst at the apex (~half its arc) and
	# dropped the pool mid-air, short of the aimed spot.
	if behavior == "flask":
		_flight_t += delta
		if _flight_t >= lifetime:
			_land_flask()
			return
	lifetime -= delta
	if lifetime <= 0.0:
		_expire()
		return
	match behavior:
		"linear":
			position += vel * delta
			if spin != 0.0:
				rotation += spin * delta
		"lob":
			vel.y += gravity * delta
			position += vel * delta
			rotation += spin * delta
		"flask":
			vel.y += gravity * delta
			position += vel * delta
			rotation += spin * delta
		"homing":
			_retarget_t -= delta
			if _retarget_t <= 0.0:
				_retarget_t = 0.2
				var target: Node2D = main.grid.nearest(global_position, 520.0)
				if target != null:
					var desired := (target.global_position - global_position).normalized() * homing_speed
					vel = vel.lerp(desired, 0.14).normalized() * homing_speed
					rotation = vel.angle()
			position += vel * delta
		"boomerang":
			if _boomerang_phase == 0:
				vel = vel.move_toward(Vector2.ZERO, 900.0 * delta)
				if vel.length() < 20.0:
					_boomerang_phase = 1
			else:
				var pl := G.player
				if pl == null:
					_expire()
					return
				vel = vel.move_toward((pl.global_position - global_position).normalized() * 680.0, 2200.0 * delta)
				if global_position.distance_to(pl.global_position) < 22.0:
					_expire()
					return
			position += vel * delta
			rotation += 14.0 * delta
		"strike":
			pass  # static visual, damage applied on spawn
	_check_hits()


func _check_hits() -> void:
	# Flasks are pure delivery: the GroundPool they spawn does the damage, so a
	# mid-flight graze must not consume the flask before it lands (it would
	# leave no pool behind).
	if behavior == "strike" or behavior == "flask":
		return
	var now := Time.get_ticks_msec() / 1000.0
	var radius := 8.0
	match behavior:
		"lob": radius = 9.0
		"boomerang": radius = 10.0
		"homing": radius = 7.0
		_: radius = 6.0
	var found: Array = []
	main.grid.query_circle(global_position, radius, found)
	for e in found:
		if e == null or not is_instance_valid(e) or not e.alive:
			continue
		var eid: int = e.get_instance_id()
		if _hits.has(eid) and float(_hits[eid]) > now:
			continue
		_hits[eid] = now + rehit if rehit >= 0.0 else 1e9
		Combat.hit(main, e, damage, global_position, knockback)
		Sfx.play("hit", -14.0, 0.15)
		if explode_radius > 0.0:
			_explode()
			return
		if rehit < 0.0:
			_pierce_left -= 1
			if _pierce_left <= 0:
				_expire()
				return


func _explode() -> void:
	if main == null:
		return
	Fx.explosion(main.fx_layer, global_position, maxf(1.0, explode_radius / 40.0))
	Sfx.play("bomb", -8.0)
	if main.camera != null:
		main.camera.add_trauma(0.2)
	var found: Array = []
	main.grid.query_circle(global_position, explode_radius, found)
	for e in found:
		if e != null and is_instance_valid(e) and e.alive:
			Combat.hit(main, e, damage, global_position, knockback)
	_release()


func _land_flask() -> void:
	if main != null and weapon != null:
		main.spawn_pool(global_position, weapon.id, weapon.stats, weapon.lvl, weapon.is_evolved)
	Fx.poof(main.fx_layer if main != null else null, global_position, 0.8)
	_release()


func _expire() -> void:
	if explode_radius > 0.0:
		_explode()
		return
	_release()


func _release() -> void:
	if _dead:
		return
	_dead = true
	if main != null:
		main.release_proj(self)
