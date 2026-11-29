class_name Boss
extends Node2D
## Boss entity: telegraphed lunge attacks, enrage after 150s, final-boss win hook.

## Emitted whenever the boss HP changes. Main hooks this up to the HUD so the
## boss bar follows the boss even if the damage came from an unusual source.
signal hp_changed(hp: float, max_hp: float)

enum State { CHASE, WINDUP, LUNGE, COOLDOWN }

var id := ""
var title := ""
var hp := 100.0
var max_hp := 100.0
var speed := 45.0
var dmg := 14.0
var radius := 12.0
var alive := true
var dying := false
var is_final := false
var sprite: AnimatedSprite2D
var main: Node = null

var _state: State = State.CHASE
var _state_t := 0.0
var _lunge_dir := Vector2.RIGHT
var _kb := Vector2.ZERO
var _age := 0.0
var _enraged := false
var _enrage_at := 120.0
var _slow_mult := 1.0
var _slow_until := 0.0
var _contact_cd := 0.0


func setup(p_main: Node, boss_id: String, pos: Vector2) -> void:
	main = p_main
	id = boss_id
	var data: Dictionary = DB.BOSSES[boss_id]
	title = str(data.get("title", boss_id))
	hp = float(data["hp"])
	max_hp = hp
	speed = float(data["spd"])
	dmg = float(data["dmg"])
	radius = float(data.get("r", 12.0))
	scale = Vector2.ONE * float(data.get("scale", 1.0))
	is_final = bool(data.get("final", false))
	_enrage_at = float(data.get("enrage", 120.0))
	position = pos
	_state = State.CHASE
	_state_t = 0.0
	_age = 0.0
	_enraged = false
	_slow_mult = 1.0
	_slow_until = 0.0
	if sprite == null:
		sprite = AnimatedSprite2D.new()
		add_child(sprite)
	sprite.sprite_frames = SpriteLib.boss_frames(id)
	sprite.modulate = Color(1, 1, 1)
	modulate = Color(1, 1, 1)
	sprite.play("Move")
	z_index = 2
	hp_changed.emit(hp, max_hp)


func apply_slow(mult: float, dur: float) -> void:
	_slow_mult = minf(_slow_mult, mult)
	_slow_until = maxf(_slow_until, G.run_time + dur)


## Push the boss away without dealing damage or flashing (aura Holy Pulse).
func apply_knockback(from_pos: Vector2, kb: float) -> void:
	if dying or not alive:
		return
	if kb > 0.0 and from_pos.distance_to(global_position) > 0.001:
		_kb += (global_position - from_pos).normalized() * kb * 0.06


func take_damage(amount: float, _crit: bool, from_pos: Vector2, kb := 0.0) -> void:
	if dying or not alive:
		return
	hp = maxf(hp - amount, 0.0)
	# Tell the HUD right away so the boss bar tracks the damage (the HUD is
	# also synced every physics frame, this keeps it exact and immediate).
	hp_changed.emit(hp, max_hp)
	if kb > 0.0 and from_pos.distance_to(global_position) > 0.001:
		_kb += (global_position - from_pos).normalized() * kb * 0.06
	if hp <= 0.0:
		_die()


func _die() -> void:
	dying = true
	alive = false
	sprite.play("Death")
	if OS.is_debug_build() and OS.get_cmdline_user_args().has("--smoketest"):
		print("[boss] died, anim=", sprite.animation, " playing=", sprite.is_playing(), " loop=", sprite.sprite_frames.get_animation_loop("Death"))
	Sfx.play("boss_roar", -2.0, 0.02)
	if main != null:
		main.on_boss_died(self)
	if not sprite.animation_finished.is_connected(_on_death_done):
		sprite.animation_finished.connect(_on_death_done, CONNECT_ONE_SHOT)


func _on_death_done() -> void:
	if OS.is_debug_build() and OS.get_cmdline_user_args().has("--smoketest"):
		print("[boss] death anim finished")
	if main != null:
		main.release_boss(self)


func _physics_process(delta: float) -> void:
	if dying or main == null:
		return
	_age += delta
	if not _enraged and _age > _enrage_at:
		_enraged = true
		speed *= 1.6
		dmg *= 1.3
		if main.hud != null:
			main.hud.banner(L.f("banner.boss_enraged_fmt", [title]), UiText.COL_RED)
		Sfx.play("boss_roar", -4.0)
	if main.is_frozen():
		modulate = Color(0.72, 0.85, 1.25)
		return
	if G.run_time > _slow_until:
		_slow_mult = 1.0
		if modulate != Color(1, 1, 1):
			modulate = Color(1, 1, 1)

	var pl := G.player
	if pl == null or not pl.alive:
		return
	var to_player := pl.global_position - global_position
	var dist := to_player.length()
	var dir := to_player.normalized() if dist > 0.001 else Vector2.RIGHT
	sprite.flip_h = dir.x < 0.0
	_state_t -= delta
	match _state:
		State.CHASE:
			if sprite.animation != "Move":
				sprite.play("Move")
			global_position += (dir * speed * _slow_mult + _kb) * delta
			if dist < 64.0 and _state_t <= 0.0:
				_state = State.WINDUP
				_state_t = 0.5
				sprite.play("Hit")  # white flash as telegraph
		State.WINDUP:
			if _state_t <= 0.0:
				_state = State.LUNGE
				_state_t = 0.38
				_lunge_dir = (pl.global_position - global_position).normalized()
				sprite.play("Attack")
		State.LUNGE:
			global_position += _lunge_dir * speed * 4.5 * _slow_mult * delta
			if _state_t <= 0.0:
				_state = State.COOLDOWN
				_state_t = 1.2
		State.COOLDOWN:
			global_position += (dir * speed * 0.3 * _slow_mult + _kb) * delta
			if _state_t <= 0.0:
				_state = State.CHASE
				_state_t = randf_range(0.4, 1.2)
	_kb = _kb.move_toward(Vector2.ZERO, 400.0 * delta)
	_contact_cd -= delta
	var contact_dmg := dmg * (1.6 if _state == State.LUNGE else 1.0)
	if dist < radius + 7.0 and _contact_cd <= 0.0 and pl.invuln <= 0.0:
		_contact_cd = 0.6
		pl.take_damage(contact_dmg, global_position)
