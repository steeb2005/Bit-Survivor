class_name SpatialGrid
## Uniform spatial hash for enemy queries (separation, projectile hits, AoE).
## Rebuilt every physics frame by Main; queries return into caller arrays to avoid churn.

var cell_size := 28.0
var _cells: Dictionary = {}


func clear() -> void:
	_cells.clear()


func _key_of(pos: Vector2) -> Vector2i:
	return Vector2i(int(floor(pos.x / cell_size)), int(floor(pos.y / cell_size)))


func insert(entry: Node2D) -> void:
	var k := _key_of(entry.global_position)
	if _cells.has(k):
		_cells[k].append(entry)
	else:
		_cells[k] = [entry]


## Circle query; appends results to `out`.
func query_circle(pos: Vector2, radius: float, out: Array) -> void:
	var r := maxf(radius, 1.0)
	var min_k := _key_of(pos - Vector2(r, r))
	var max_k := _key_of(pos + Vector2(r, r))
	var r2 := r * r
	for cy in range(min_k.y, max_k.y + 1):
		for cx in range(min_k.x, max_k.x + 1):
			var k := Vector2i(cx, cy)
			if not _cells.has(k):
				continue
			for e in _cells[k]:
				if is_instance_valid(e) and pos.distance_squared_to(e.global_position) <= r2:
					out.append(e)


## Rect query (axis-aligned); appends results to `out`.
func query_rect(rect: Rect2, out: Array) -> void:
	var min_k := _key_of(rect.position)
	var max_k := _key_of(rect.end)
	for cy in range(min_k.y, max_k.y + 1):
		for cx in range(min_k.x, max_k.x + 1):
			var k := Vector2i(cx, cy)
			if not _cells.has(k):
				continue
			for e in _cells[k]:
				if is_instance_valid(e) and rect.has_point(e.global_position):
					out.append(e)


## Nearest entry to `pos` within max_r (null if none).
func nearest(pos: Vector2, max_r: float, out: Array = []) -> Node2D:
	return nearest_into(pos, max_r, out)


## Nearest entry to `pos` within max_r, using the caller's buffer.
## Passing a reusable buffer avoids allocating an Array per call (every
## projectile retarget and every nearest-target weapon did that).
func nearest_into(pos: Vector2, max_r: float, out: Array) -> Node2D:
	out.clear()
	query_circle(pos, max_r, out)
	var best: Node2D = null
	var best_d := max_r * max_r
	for e in out:
		if not is_instance_valid(e):
			continue
		var d := pos.distance_squared_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best
