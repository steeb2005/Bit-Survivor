class_name DamageNumber
extends Node2D
## Floating combat text, pooled in-tree. World-space (scales with the camera like the sprites).

const COLOR_NORMAL := Color(1, 1, 1)
const COLOR_CRIT := Color(1.0, 0.62, 0.15)
const COLOR_PLAYER := Color(1.0, 0.25, 0.25)
const COLOR_HEAL := Color(0.4, 1.0, 0.45)

const LIFE := 0.7
const RISE_SPEED := 42.0
const MAX_ON_SCREEN := 70
const MAX_PER_FRAME := 8

static var _pool: Array = []
static var _pool_parent_id := 0
static var _active_count := 0
static var _last_frame := -1
static var _spawned_this_frame := 0
static var _label_cache: Dictionary = {}

var _label: Label
var _life := LIFE
var _pooled := false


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
	var pid := parent.get_instance_id()
	if pid != _pool_parent_id:
		_pool.clear()
		_pool_parent_id = pid
		_active_count = 0
	var is_important := (col == COLOR_PLAYER or col == COLOR_HEAL)
	if not is_important:
		if _active_count >= MAX_ON_SCREEN:
			return
		var frame := Engine.get_process_frames()
		if frame != _last_frame:
			_last_frame = frame
			_spawned_this_frame = 0
		if _spawned_this_frame >= MAX_PER_FRAME:
			return
		_spawned_this_frame += 1
	var d: DamageNumber = null
	while not _pool.is_empty():
		var cand = _pool.pop_back()
		if is_instance_valid(cand) and cand.get_parent() == parent:
			d = cand
			break
	if d == null:
		d = DamageNumber.new()
		d._label = Label.new()
		d.add_child(d._label)
		parent.add_child(d)
	d._label.label_settings = _settings(size, col)
	d._label.text = text
	d.position = pos
	d._life = LIFE
	d._pooled = false
	d.modulate = Color(1, 1, 1, 1)
	d.show()
	d.set_process(true)
	_active_count += 1


func _process(delta: float) -> void:
	_life -= delta
	position.y -= RISE_SPEED * delta
	if _life < 0.25:
		modulate.a = maxf(0.0, _life / 0.25)
	if _life <= 0.0:
		_release()


func _release() -> void:
	if _pooled:
		return
	_pooled = true
	_active_count = maxi(0, _active_count - 1)
	hide()
	set_process(false)
	_pool.append(self)
