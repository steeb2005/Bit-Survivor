class_name GroundPool
extends Node2D
## Holy Water flame pool: ticks AoE damage while it burns.

var main: Node = null
var radius := 34.0
var damage := 7.0
var interval := 0.4
var duration := 3.5
var knockback := 0.0
var slow := 0.0

var _t := 0.5  # first tick quickly
var _life := 0.0
var sprite: AnimatedSprite2D


func setup(p_main: Node, pos: Vector2, p_radius: float, p_damage: float, p_interval: float, p_duration: float, kb: float, p_slow := 0.0) -> void:
	main = p_main
	position = pos
	radius = p_radius
	damage = p_damage
	interval = p_interval
	duration = p_duration
	knockback = kb
	slow = p_slow
	_life = 0.0
	_t = 0.35
	if sprite == null:
		sprite = AnimatedSprite2D.new()
		add_child(sprite)
	var meta: Array = DB.PROJ_SHEETS["holy_flames"]
	sprite.sprite_frames = SpriteLib.strip_frames("holy_flames", meta[0], meta[1], meta[2], meta[3], meta[4], true)
	sprite.play("fx")
	sprite.modulate = Color(1, 1, 1, 0.9)
	# Flame strip cell is 32x16; stretch to cover the pool diameter.
	sprite.scale = Vector2(radius * 2.0 / 32.0, radius * 2.4 / 16.0)
	z_index = -1


func _physics_process(delta: float) -> void:
	_life += delta
	if _life >= duration:
		Fx.poof(main.fx_layer, global_position, 0.9)
		queue_free()
		return
	_t -= delta
	if _t > 0.0 or main == null:
		return
	_t = interval
	var found: Array = []
	main.grid.query_circle(global_position, radius, found)
	for e in found:
		if e != null and is_instance_valid(e) and e.alive:
			Combat.hit(main, e, damage, global_position, knockback)
			if slow > 0.0:
				e.apply_slow(slow, 0.7)
