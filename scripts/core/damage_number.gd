class_name DamageNumber
extends Node2D
## Floating combat text, pooled. World-space (scales with the camera like the sprites).

const COLOR_NORMAL := Color(1, 1, 1)
const COLOR_CRIT := Color(1.0, 0.62, 0.15)
const COLOR_PLAYER := Color(1.0, 0.25, 0.25)
const COLOR_HEAL := Color(0.4, 1.0, 0.45)

const LIFE := 0.7
const RISE_SPEED := 42.0
const MAX_ON_SCREEN := 70

static var _pool: Array = []
static var _label_cache: Dictionary = {}

var _label: Label
var _life := LIFE


static func _settings(size: int, col: Color) -> LabelSettings:
	var key := "%d_%s" % [size, col.to_html()]
	if _label_cache.has(key):
		return _label_cache[key]
	var ls := LabelSettings.new()
	ls.font_size = size
	ls.font_color = col
	ls.outline_size = 4
	ls.outline_color = Color(0.08, 0.06, 0.1, 0.9)
	_label_cache[key] = ls
	return ls


static func spawn(parent: Node, pos: Vector2, text: String, col := COLOR_NORMAL, size := 9) -> void:
	if not G.damage_numbers:
		return
	if parent == null or not is_instance_valid(parent):
		return
	if parent.get_child_count() >= MAX_ON_SCREEN:
		return
	var d: DamageNumber = null
	if not _pool.is_empty():
		d = _pool.pop_back()
	if d == null:
		d = DamageNumber.new()
		d._label = Label.new()
		d.add_child(d._label)
	d._label.label_settings = _settings(size, col)
	d._label.text = text
	d.position = pos
	d._life = LIFE
	d.modulate = Color(1, 1, 1, 1)
	parent.add_child(d)


func _process(delta: float) -> void:
	_life -= delta
	position.y -= RISE_SPEED * delta
	if _life < 0.25:
		modulate.a = maxf(0.0, _life / 0.25)
	if _life <= 0.0:
		_release()


func _release() -> void:
	var p := get_parent()
	if p != null:
		p.remove_child(self)
	_pool.append(self)
