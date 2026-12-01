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
var weapon_id := ""

var _t := 0.5  # first tick quickly
var _life := 0.0
var flames: Array = []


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
	for f in flames:
		f.queue_free()
	flames.clear()
	var meta: Array = DB.PROJ_SHEETS["holy_flames"]
	# Flame count follows the weapon's AoE: a base pool burns with 2 flames,
	# a bigger one (level 7 area, evolution, area passives) with 3.
	var n := 3 if radius >= 45.0 else 2
	# One flame cell is 32x16 and the hero is 16px, so ~1x scale keeps the
	# flames hero-height instead of a huge stretched pillar.
	var s := clampf(radius / 46.0, 0.8, 1.1)
	for i in n:
		var f := AnimatedSprite2D.new()
		f.sprite_frames = SpriteLib.strip_frames("holy_flames", meta[0], meta[1], meta[2], meta[3], meta[4], true)
		f.play("fx")
		f.frame = randi() % int(meta[3])
		f.speed_scale = randf_range(0.9, 1.15)
		f.flip_h = randf() < 0.5
		f.modulate = Color(1, 1, 1, 0.9)
		f.scale = Vector2.ONE * s
		add_child(f)
		flames.append(f)
	_layout_flames()
	# z 0 keeps the flames above the Ground tiles (world draws after ground at
	# equal z) and y-sorted with enemies, but below pickups (1) and player (2).
	# A negative z here sank the pool behind the ground, hiding it completely.
	z_index = 0


## Scatter the flames loosely across the pool (a row of 2, a triangle of 3)
## with a little jitter so the patch reads as burning ground, kept inside the
## damage radius.
func _layout_flames() -> void:
	var spots: Array = []
	if flames.size() >= 3:
		spots = [Vector2(0.0, -0.3), Vector2(-0.55, 0.25), Vector2(0.55, 0.25)]
	else:
		spots = [Vector2(-0.45, 0.0), Vector2(0.45, 0.0)]
	for i in flames.size():
		var f: AnimatedSprite2D = flames[i]
		var jitter := Vector2(randf_range(-0.08, 0.08), randf_range(-0.08, 0.08))
		f.position = (spots[i % spots.size()] + jitter) * radius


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
			Combat.hit(main, e, damage, global_position, knockback, 2.0, weapon_id)
			if slow > 0.0:
				e.apply_slow(slow, 0.7)
