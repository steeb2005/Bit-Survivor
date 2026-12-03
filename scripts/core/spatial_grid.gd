class_name SpatialGrid
## Uniform spatial hash for enemy queries (separation, projectile hits, AoE).
## Rebuilt every physics frame by Main; cell buckets are reused to avoid per-frame
## array allocations, and queries write into caller buffers.

const CELL_SIZE := 32.0
const INV_CELL := 1.0 / CELL_SIZE

var _cells: Dictionary = {}        # int packed key -> Array
var _active_keys: Array[int] = []  # keys with >= 1 entry this tick


func clear() -> void:
	for k in _active_keys:
		_cells[k].clear()
	_active_keys.clear()


func insert(entry: Node2D) -> void:
	var p := entry.position
	var cx := int(floorf(p.x * INV_CELL))
	var cy := int(floorf(p.y * INV_CELL))
	var k := (cx & 0xFFFFFFFF) | (cy << 32)
	var arr = _cells.get(k)
	if arr != null:
		if arr.is_empty():
			_active_keys.append(k)
		arr.append(entry)
	else:
		_cells[k] = [entry]
		_active_keys.append(k)


## Circle query; appends results to `out`.
## When `max_results > 0`, stops early once `out.size() >= max_results` so dense
## clumps cannot trigger O(N^2) work during separation steering.
func query_circle(pos: Vector2, radius: float, out: Array, max_results := 0) -> void:
	var r := maxf(radius, 1.0)
	var min_x := int(floorf((pos.x - r) * INV_CELL))
	var max_x := int(floorf((pos.x + r) * INV_CELL))
	var min_y := int(floorf((pos.y - r) * INV_CELL))
	var max_y := int(floorf((pos.y + r) * INV_CELL))
	var r2 := r * r
	for cy in range(min_y, max_y + 1):
		var cy_shift := cy << 32
		for cx in range(min_x, max_x + 1):
			var bucket = _cells.get((cx & 0xFFFFFFFF) | cy_shift)
			if bucket == null or bucket.is_empty():
				continue
			for e in bucket:
				if pos.distance_squared_to(e.position) <= r2:
					out.append(e)
					if max_results > 0 and out.size() >= max_results:
						return


## Rect query (axis-aligned); appends results to `out`.
func query_rect(rect: Rect2, out: Array) -> void:
	var min_x := int(floorf(rect.position.x * INV_CELL))
	var max_x := int(floorf(rect.end.x * INV_CELL))
	var min_y := int(floorf(rect.position.y * INV_CELL))
	var max_y := int(floorf(rect.end.y * INV_CELL))
	for cy in range(min_y, max_y + 1):
		var cy_shift := cy << 32
		for cx in range(min_x, max_x + 1):
			var bucket = _cells.get((cx & 0xFFFFFFFF) | cy_shift)
			if bucket == null or bucket.is_empty():
				continue
			for e in bucket:
				if rect.has_point(e.position):
					out.append(e)


## Nearest entry to `pos` within max_r (null if none).
func nearest(pos: Vector2, max_r: float, out: Array = []) -> Node2D:
	return nearest_into(pos, max_r, out)


## Nearest entry to `pos` within max_r. Checks a local 5x5 cell window first
## (guaranteed exact if a foe sits within 2*CELL_SIZE = 64 px), only falling
## back to scanning all occupied buckets when no enemy is close by.
func nearest_into(pos: Vector2, max_r: float, _out: Array) -> Node2D:
	var best: Node2D = null
	var best_d := max_r * max_r
	var cx0 := int(floorf(pos.x * INV_CELL))
	var cy0 := int(floorf(pos.y * INV_CELL))
	for cy in range(cy0 - 2, cy0 + 3):
		var cy_shift := cy << 32
		for cx in range(cx0 - 2, cx0 + 3):
			var bucket = _cells.get((cx & 0xFFFFFFFF) | cy_shift)
			if bucket == null or bucket.is_empty():
				continue
			for e in bucket:
				var d := pos.distance_squared_to(e.position)
				if d < best_d:
					best_d = d
					best = e
	if best != null and best_d <= (CELL_SIZE * 2.0) * (CELL_SIZE * 2.0):
		return best
	for k in _active_keys:
		var bucket: Array = _cells[k]
		for e in bucket:
			var d := pos.distance_squared_to(e.position)
			if d < best_d:
				best_d = d
				best = e
	return best
