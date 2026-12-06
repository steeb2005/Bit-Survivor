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
var creep_speed := 0.0
var pull_speed := 0.0
var weapon_id := ""

var _t := 0.5  # first tick quickly
var _life := 0.0
var _creep_t := 0.0
var _creep_dir := Vector2.ZERO
var _hit_buf: Array = []
var _near_buf: Array = []
var flames: Array = []


func setup(p_main: Node, pos: Vector2, p_radius: float, p_damage: float, p_interval: float, p_duration: float, kb: float, p_slow := 0.0, p_creep := 0.0, p_pull := 0.0, p_sheet_key := "holy_flames") -> void:
	main = p_main
	position = pos
	radius = p_radius
	damage = p_damage
	interval = p_interval
	duration = p_duration
	knockback = kb
	slow = p_slow
	creep_speed = p_creep
	pull_speed = p_pull
	_life = 0.0
	_t = 0.35
	_creep_t = 0.0
	_creep_dir = Vector2.ZERO
	for f in flames:
		f.queue_free()
	flames.clear()
	var sheet_key := p_sheet_key if DB.PROJ_SHEETS.has(p_sheet_key) else "holy_flames"
	var meta: Array = DB.PROJ_SHEETS[sheet_key]
	var is_font := pull_speed > 0.0
	# Blessed Font uses a clean low-opacity ground ring with 3 subtle rim flames;
	# standard pools scatter flames across the zone.
	var total := 3 if (is_font or radius <= 22.0) else (7 if radius >= 44.0 else 5)
	var base_s := clampf(radius / 42.0, 0.65, 1.1)
	for i in total:
		var f := AnimatedSprite2D.new()
		f.sprite_frames = SpriteLib.strip_frames(sheet_key, meta[0], meta[1], meta[2], meta[3], meta[4], true)
		f.play("fx")
		f.frame = randi() % int(meta[3])
		f.speed_scale = randf_range(0.75, 1.3)
		f.flip_h = randf() < 0.5
		f.offset = Vector2(0, -10)
		f.modulate = Color(1, 1, 1, 0.55 if is_font else randf_range(0.85, 1.0))
		f.scale = Vector2.ONE * (base_s * (0.75 if is_font else randf_range(0.68, 1.22)))
		add_child(f)
		flames.append(f)
	if is_font:
		var angle_off := randf() * TAU
		for i in flames.size():
			var a := angle_off + TAU * float(i) / float(flames.size())
			flames[i].position = Vector2.from_angle(a) * (radius * 0.85)
	else:
		_layout_flames()
	queue_redraw()
	# z 0 keeps the flames above the Ground tiles (world draws after ground at
	# equal z) and y-sorted with enemies, but below pickups (1) and player (2).
	# A negative z here sank the pool behind the ground, hiding it completely.
	z_index = 0


## Organic random scatter inside the circular AoE with minimum spacing so flames
## do not clump on top of each other, sorted by Y so nearer flames draw in front.
func _layout_flames() -> void:
	var positions: Array[Vector2] = []
	var min_sep := radius * 0.42
	for i in flames.size():
		var best := Vector2.ZERO
		var best_dist := -1.0
		for _try in 8:
			var r := radius * sqrt(randf_range(0.04, 0.72))
			var cand := Vector2.from_angle(randf() * TAU) * r
			var nearest := 1e9
			for p in positions:
				nearest = minf(nearest, cand.distance_to(p))
			if nearest >= min_sep:
				best = cand
				break
			if nearest > best_dist:
				best_dist = nearest
				best = cand
		positions.append(best)
	positions.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	for i in flames.size():
		var f: AnimatedSprite2D = flames[i]
		f.position = positions[i]


func _draw() -> void:
	if pull_speed <= 0.0:
		return
	draw_circle(Vector2.ZERO, radius, Color(0.35, 0.78, 1.0, 0.13))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, Color(0.55, 0.90, 1.0, 0.42), 1.5)
	draw_arc(Vector2.ZERO, radius * 0.55, 0.0, TAU, 28, Color(0.75, 0.95, 1.0, 0.22), 1.0)


func _physics_process(delta: float) -> void:
	_life += delta
	if _life >= duration:
		Fx.poof(main.fx_layer, global_position, 0.9)
		queue_free()
		return
	if pull_speed > 0.0 and main != null and not main.is_frozen():
		_near_buf.clear()
		main.grid.query_circle(global_position, radius * 1.1, _near_buf)
		for e in _near_buf:
			if e != null and is_instance_valid(e) and e.alive:
				var to_c: Vector2 = global_position - e.global_position
				if to_c.length_squared() > 64.0:
					e.global_position += to_c.normalized() * pull_speed * delta
	if creep_speed > 0.0 and main != null and not main.is_frozen():
		_creep_t -= delta
		if _creep_t <= 0.0:
			_creep_t = 0.25
			var target: Node2D = main.grid.nearest_into(global_position, 220.0, _near_buf)
			if target != null and is_instance_valid(target):
				var to_t := target.global_position - global_position
				_creep_dir = to_t.normalized() if to_t.length_squared() > 16.0 else Vector2.ZERO
			else:
				_creep_dir = Vector2.ZERO
		if _creep_dir != Vector2.ZERO:
			position += _creep_dir * creep_speed * delta
	_t -= delta
	if _t > 0.0 or main == null:
		return
	_t = interval
	_hit_buf.clear()
	main.grid.query_circle(global_position, radius, _hit_buf)
	main.hit_breakables_circle(global_position, radius, damage)
	for e in _hit_buf:
		if e != null and is_instance_valid(e) and e.alive:
			Combat.hit(main, e, damage, global_position, knockback, 2.0, weapon_id)
			if slow > 0.0:
				e.apply_slow(slow, 0.7)
