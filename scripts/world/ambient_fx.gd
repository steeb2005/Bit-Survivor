class_name AmbientFx
extends Node2D
## Subtle per-biome atmospheric motes/snow/spores drawn in a single pass.
## Capped at 20 particles so it adds atmosphere without cluttering combat.

const COUNT := 20
const VIEW_W := 660.0
const VIEW_H := 380.0

var target: Node2D = null
var _biome := "Grass"
var _motes: Array = []   # { pos: Vector2, vel: Vector2, size: float, phase: float, col: Color }


func setup(p_biome: String, p_target: Node2D) -> void:
	_biome = p_biome
	target = p_target
	z_index = 12
	_motes.clear()
	for i in COUNT:
		_motes.append(_make_mote())


func _make_mote() -> Dictionary:
	var pos := Vector2(randf_range(-VIEW_W * 0.5, VIEW_W * 0.5), randf_range(-VIEW_H * 0.5, VIEW_H * 0.5))
	var vel := Vector2.ZERO
	var sz := 1.5
	var col := Color(0.85, 0.95, 0.55, 0.45)
	match _biome:
		"Grass":
			vel = Vector2(randf_range(-8.0, 8.0), randf_range(-6.0, 4.0))
			sz = randf_range(1.2, 2.0)
			col = Color(0.85, 0.96, 0.48, randf_range(0.32, 0.6))
		"Dungeon":
			vel = Vector2(randf_range(-5.0, 5.0), randf_range(-10.0, -3.0))
			sz = randf_range(1.0, 1.8)
			col = Color(0.75, 0.72, 0.82, randf_range(0.20, 0.38))
		"Snow":
			vel = Vector2(randf_range(-14.0, -6.0), randf_range(16.0, 28.0))
			sz = randf_range(1.2, 2.2)
			col = Color(0.92, 0.97, 1.0, randf_range(0.35, 0.6))
		"Sand":
			vel = Vector2(randf_range(24.0, 42.0), randf_range(-4.0, 4.0))
			sz = randf_range(1.0, 1.8)
			col = Color(0.95, 0.84, 0.58, randf_range(0.20, 0.38))
		"CrystalCaves":
			vel = Vector2(randf_range(-6.0, 6.0), randf_range(-8.0, 2.0))
			sz = randf_range(1.2, 2.0)
			col = Color(0.55, 0.88, 1.0, randf_range(0.30, 0.55))
	return {"pos": pos, "vel": vel, "size": sz, "phase": randf() * TAU, "col": col}


func _process(delta: float) -> void:
	if target != null and is_instance_valid(target):
		global_position = target.global_position
	var hw := VIEW_W * 0.5
	var hh := VIEW_H * 0.5
	for m in _motes:
		var p: Vector2 = m["pos"] + m["vel"] * delta
		if p.x < -hw: p.x += VIEW_W
		elif p.x > hw: p.x -= VIEW_W
		if p.y < -hh: p.y += VIEW_H
		elif p.y > hh: p.y -= VIEW_H
		m["pos"] = p
	queue_redraw()


func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for m in _motes:
		var col: Color = m["col"]
		var pulse := 0.65 + 0.35 * sin(t * 2.2 + float(m["phase"]))
		col.a *= pulse
		var p: Vector2 = m["pos"]
		var s: float = m["size"]
		draw_rect(Rect2(p - Vector2(s * 0.5, s * 0.5), Vector2(s, s)), col)
