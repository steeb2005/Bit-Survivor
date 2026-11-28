class_name Ground
extends TileMapLayer
## Infinite scrolling ground: fills chunk windows around the player with
## random seamless ground variants + noise-placed decoration tiles.

const CHUNK := 24          # tiles per chunk side
const FILL_RADIUS := 2     # chunks filled around the player's chunk
const DECOR_CHANCE := 0.055

var _biome := "Grass"
var _filled: Dictionary = {}
var _noise: FastNoiseLite
var _ground_var_weights := [0.38, 0.30, 0.20, 0.12]
var _player: Node2D = null


func setup(biome: String, p_player: Node2D) -> void:
	_biome = biome
	_player = p_player
	_filled.clear()
	_noise = FastNoiseLite.new()
	_noise.seed = randi()
	_noise.frequency = 0.09
	var tex_path := DB.SPRITES_DIR + "/Tiles/Tiles_%s_16px.png" % biome
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	var src := TileSetAtlasSource.new()
	src.texture = load(tex_path)
	src.texture_region_size = Vector2i(16, 16)
	for y in 2:
		for x in 4:
			src.create_tile(Vector2i(x, y))
	ts.add_source(src, 0)
	tile_set = ts
	z_index = 0
	_update_chunks(true)


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	_update_chunks(false)


func _player_chunk() -> Vector2i:
	var t := local_to_map(to_local(_player.global_position))
	return Vector2i(int(floor(float(t.x) / CHUNK)), int(floor(float(t.y) / CHUNK)))


func _update_chunks(force: bool) -> void:
	var pc := _player_chunk()
	if not force and _filled.has(pc):
		return
	for cy in range(pc.y - FILL_RADIUS, pc.y + FILL_RADIUS + 1):
		for cx in range(pc.x - FILL_RADIUS, pc.x + FILL_RADIUS + 1):
			var c := Vector2i(cx, cy)
			if not _filled.has(c):
				_fill_chunk(c)
	# Cull far chunks so roaming for a long time stays bounded.
	for c in _filled.keys():
		if absi(c.x - pc.x) > FILL_RADIUS + 3 or absi(c.y - pc.y) > FILL_RADIUS + 3:
			_clear_chunk(c)


func _fill_chunk(c: Vector2i) -> void:
	_filled[c] = true
	var base_x := c.x * CHUNK
	var base_y := c.y * CHUNK
	for y in CHUNK:
		for x in CHUNK:
			var coords := Vector2i(base_x + x, base_y + y)
			# Ground variant (row 0), weighted random.
			var r := randf()
			var v := 0
			var acc := 0.0
			for i in _ground_var_weights.size():
				acc += _ground_var_weights[i]
				if r <= acc:
					v = i
					break
			set_cell(coords, 0, Vector2i(v, 0))
			# Decoration (row 1), noise-gated clusters.
			var n := _noise.get_noise_2d(float(coords.x), float(coords.y))
			if n > 0.45 and randf() < DECOR_CHANCE:
				set_cell(coords, 0, Vector2i(randi() % 4, 1))


func _clear_chunk(c: Vector2i) -> void:
	_filled.erase(c)
	var base_x := c.x * CHUNK
	var base_y := c.y * CHUNK
	for y in CHUNK:
		for x in CHUNK:
			erase_cell(Vector2i(base_x + x, base_y + y))
