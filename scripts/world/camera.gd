class_name PlayerCamera
extends Camera2D
## Follows the player with smoothing + trauma-based screen shake.

const MAX_OFFSET := 14.0
const SHAKE_DECAY := 2.2

var target: Node2D = null
var _trauma := 0.0
var _noise: FastNoiseLite


func _ready() -> void:
	zoom = Vector2(2.0, 2.0)
	position_smoothing_enabled = true
	position_smoothing_speed = 8.0
	_noise = FastNoiseLite.new()
	_noise.seed = randi()
	_noise.frequency = 2.2
	make_current()


func add_trauma(amount: float) -> void:
	if not G.screen_shake:
		return
	_trauma = minf(1.0, _trauma + amount)


func _process(delta: float) -> void:
	if target != null and is_instance_valid(target):
		global_position = target.global_position
	if not G.screen_shake:
		_trauma = 0.0
		offset = Vector2.ZERO
		return
	_trauma = maxf(0.0, _trauma - SHAKE_DECAY * delta)
	var t := Time.get_ticks_msec() / 1000.0
	var shake := _trauma * _trauma
	offset = Vector2(
		_noise.get_noise_2d(t * 100.0, 0.0) * MAX_OFFSET * shake,
		_noise.get_noise_2d(0.0, t * 100.0) * MAX_OFFSET * shake
	)
