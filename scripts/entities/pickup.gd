class_name PickupEnt
extends Node2D
## Dropped pickups: XP gems, coins, heals, magnet/bomb/clock/chest.
## Attracted to the player inside the magnet radius; pooled by Main.

var type := "gem_blue"
var value := 1
var main: Node = null
var sprite: AnimatedSprite2D
var attracted := false
var _vel := Vector2.ZERO
var _age := 0.0


func setup(p_main: Node, p_type: String, p_value: int, pos: Vector2, scatter := true) -> void:
	main = p_main
	type = p_type
	value = p_value
	position = pos
	attracted = false
	_age = 0.0
	if scatter:
		_vel = Vector2.from_angle(randf() * TAU) * randf_range(30.0, 90.0)
	else:
		_vel = Vector2.ZERO
	if sprite == null:
		sprite = AnimatedSprite2D.new()
		add_child(sprite)
	var meta: Array = DB.PICKUP_SHEETS[type]
	sprite.sprite_frames = SpriteLib.strip_frames(type, meta[0], meta[1], meta[2], meta[3], meta[4], true)
	sprite.play("fx")
	sprite.frame = randi() % 4
	var s := 1.25 if type.begins_with("gem") or type == "coin" else 1.0
	if type == "gem_purple":
		s = 1.5
	sprite.scale = Vector2.ONE * s
	z_index = 1


func _physics_process(delta: float) -> void:
	_age += delta
	var pl: Player = G.player
	if pl == null or not pl.alive:
		return
	var d := pl.global_position - global_position
	var dist := d.length()
	if not attracted and dist < pl.magnet_radius:
		attracted = true
	if attracted:
		_vel = _vel.move_toward(d.normalized() * 640.0, 2600.0 * delta)
	else:
		_vel = _vel.move_toward(Vector2.ZERO, 320.0 * delta)
	global_position += _vel * delta
	if dist < 12.0:
		_collect(pl)


func pull_all() -> void:
	attracted = true


func _collect(pl: Player) -> void:
	if main == null:
		return
	match type:
		"gem_blue", "gem_green", "gem_red", "gem_purple":
			G.add_xp(value)
			Sfx.play("xp", -10.0, 0.12)
		"coin":
			G.add_gold(1 + randi() % 3)
			Sfx.play("coin", -8.0)
		"coin_bag":
			G.add_gold(25)
			Sfx.play("coin", -4.0)
			Fx.sparkle(main.fx_layer, global_position, 1.0)
		"heart":
			pl.heal(DB.HEART_HEAL)
		"meat":
			pl.heal(DB.MEAT_HEAL)
		"magnet":
			main.pull_all_gems()
			main.hud.toast("MAGNET! All XP pulled to you")
			Sfx.play("magnet", -2.0)
		"bomb":
			main.bomb()
			main.hud.toast("KA-BOOM! Screen cleared")
		"clock":
			main.freeze_all(5.0)
			main.hud.toast("TIME STOPPED for 5s")
			Sfx.play("freeze", -2.0)
		"chest":
			main.open_chest(global_position)
	main.release_pickup(self)
