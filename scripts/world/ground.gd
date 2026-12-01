class_name Ground
extends TileMapLayer
## Infinite scrolling ground: fills chunk windows around the player with
## random seamless ground variants + noise-placed decoration tiles.
##
## Most biomes use a plain 4x2 tilesheet (row 0 = ground, row 1 = decor).
## Crystal Caves is different: its floor sheet is a single row of 8 slate
## variants with no decor row, so the cavern is dressed with standalone
## crystal and speckle sprites instead of tiles. Those sprites are pure
## decoration -- no collision shape, no static body, no navigation -- so the
## player roams the caves freely.

const CHUNK := 24          # tiles per chunk side
const FILL_RADIUS := 2     # chunks filled around the player's chunk
const CULL_RADIUS := FILL_RADIUS + 1  # chunks beyond this distance are unloaded
const DECOR_CHANCE := 0.055

# --- Crystal Caves dressing -------------------------------------------------
const CAVE_TILESHEET := "res://assets/sprites/Tiles/caverns_starter_16x16.png"
const CAVE_VARIANTS := 8
const CAVE_CRYSTAL_CHANCE := 0.005   # per tile
const CAVE_ROCK_CHANCE := 0.006      # per tile
const CAVE_DECAL_CHANCE := 0.012      # per tile
# Neighbour already holding a decoration type multiplies its chance this much,
# so crystals/rocks/decals form veins and patches instead of uniform noise.
const CAVE_CLUSTER_BOOST := 2.0
const CAVE_CRYSTAL_DIR := "res://assets/sprites/crystals/"
const CAVE_CRYSTAL_GLOW_DIR := "res://assets/sprites/crystals/emission/"
const CAVE_ROCK_DIR := "res://assets/sprites/rocks/"
const CAVE_ROCK_GLOW_DIR := "res://assets/sprites/rocks/emission/"
const CAVE_DECAL_DIR := "res://assets/sprites/decals/"

## Crystal silhouettes and how often each is picked.
const CAVE_CRYSTALS := [
	{"name": "tiered_fan", "chance": 0.32},
	{"name": "split_spire", "chance": 0.26},
	{"name": "tall_spire", "chance": 0.24},
	{"name": "upright_cluster", "chance": 0.18},
]

## Available yaws per silhouette (the pack ships more, these read best).
const CAVE_CRYSTAL_YAWS := {
	"tiered_fan": ["Yaw000", "Yaw045", "Yaw090", "Yaw180", "Yaw270"],
	"split_spire": ["Yaw000", "Yaw045", "Yaw090", "Yaw180", "Yaw270"],
	"tall_spire": ["Yaw000", "Yaw180"],
	"upright_cluster": ["Yaw000", "Yaw180"],
}

## Rock boulders and how often each is picked.
const CAVE_ROCKS := [
	{"name": "cleft_boulder", "chance": 0.30},
	{"name": "open_geode", "chance": 0.25},
	{"name": "quartz_scatter", "chance": 0.25},
	{"name": "riverstone_pair", "chance": 0.20},
]

## Available yaws per rock (the pack ships 8 rotations).
const CAVE_ROCK_YAWS := {
	"cleft_boulder": ["Yaw000", "Yaw045", "Yaw090", "Yaw135", "Yaw180", "Yaw225", "Yaw270", "Yaw315"],
	"open_geode": ["Yaw000", "Yaw045", "Yaw090", "Yaw135", "Yaw180", "Yaw225", "Yaw270", "Yaw315"],
	"quartz_scatter": ["Yaw000", "Yaw045", "Yaw090", "Yaw135", "Yaw180", "Yaw225", "Yaw270", "Yaw315"],
	"riverstone_pair": ["Yaw000", "Yaw045", "Yaw090", "Yaw135", "Yaw180", "Yaw225", "Yaw270", "Yaw315"],
}

const CAVE_DECALS := ["speckles_established_00", "speckles_sparse_00"]

var _biome := "Grass"
var _cave := false
var _filled: Dictionary = {}
var _chunk_decor: Dictionary = {}   # Vector2i -> Array of decoration nodes
var _last_chunk := Vector2i.ZERO
var _has_last_chunk := false
var _noise: FastNoiseLite
var _ground_var_weights := [0.38, 0.30, 0.20, 0.12]
var _player: Node2D = null
# Y-sort layer shared with the player (set from Main to `world`). Decorations
# are added here so Godot sorts them against the player by Y: a rock/crystal
# below the player draws on top (player behind it), above the player draws
# behind (player in front of it).
var decor_layer: Node2D = null
# Z-index the decorations must share with the player. Godot only interleaves
# y-sorted children that are in the SAME z-index group -- the player draws at
# z_index 2, so decorations at the default 0 would always sit behind it.
var _decor_z := 2


func setup(map_id: String, p_player: Node2D) -> void:
	_biome = map_id if DB.MAPS.has(map_id) else "Grass"
	_cave = _biome == "CrystalCaves"
	_player = p_player
	# Match the player's z-index so y-sorting can interleave the two.
	if p_player != null:
		_decor_z = p_player.z_index
	_filled.clear()
	_has_last_chunk = false
	_clear_all_decor()
	_noise = FastNoiseLite.new()
	_noise.seed = randi()
	_noise.frequency = 0.09
	if _cave:
		_build_cave_tileset()
	else:
		_build_biome_tileset()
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
	if not force and _has_last_chunk and pc == _last_chunk:
		return
	_last_chunk = pc
	_has_last_chunk = true
	for cy in range(pc.y - FILL_RADIUS, pc.y + FILL_RADIUS + 1):
		for cx in range(pc.x - FILL_RADIUS, pc.x + FILL_RADIUS + 1):
			var c := Vector2i(cx, cy)
			if not _filled.has(c):
				_fill_chunk(c)
	# Cull far chunks so roaming for a long time stays bounded.
	for c in _filled.keys():
		if absi(c.x - pc.x) > CULL_RADIUS or absi(c.y - pc.y) > CULL_RADIUS:
			_clear_chunk(c)


# ---------------------------------------------------------------------------
# Tilesets
# ---------------------------------------------------------------------------
## Classic biome sheet: 4x2 tiles (row 0 = ground variants, row 1 = decor).
func _build_biome_tileset() -> void:
	var tex_path := DB.SPRITES_DIR + "/Tiles/Tiles_%s_16px.png" % _biome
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


## Cave floor: one row of 8 slate variants, no decoration row.
func _build_cave_tileset() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	var src := TileSetAtlasSource.new()
	src.texture = load(CAVE_TILESHEET)
	src.texture_region_size = Vector2i(16, 16)
	for x in CAVE_VARIANTS:
		src.create_tile(Vector2i(x, 0))
	ts.add_source(src, 0)
	tile_set = ts


# ---------------------------------------------------------------------------
# Chunk filling
# ---------------------------------------------------------------------------
func _fill_chunk(c: Vector2i) -> void:
	_filled[c] = true
	var base_x := c.x * CHUNK
	var base_y := c.y * CHUNK
	if _cave:
		_fill_cave_chunk(c, base_x, base_y)
		return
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


## Cave chunk: coherent slate patches plus scattered crystal/rock/decal sprites.
## Each decoration type rolls independently per tile. When a neighbour already
## holds a type, its chance is boosted (CAVE_CLUSTER_BOOST) so crystals, rocks
## and decals form veins and patches instead of uniform noise. Nothing placed
## here has collision -- the player walks everywhere.
func _fill_cave_chunk(c: Vector2i, base_x: int, base_y: int) -> void:
	var decs: Array = []
	# What was placed in this chunk, per tile: bit 1=crystal, 2=rock, 4=decal.
	# Used for neighbour clustering; only west/north are already processed.
	var placed: Array = []
	for y in CHUNK:
		var row := []
		for x in CHUNK:
			row.append(0)
		placed.append(row)
	for y in CHUNK:
		for x in CHUNK:
			var coords := Vector2i(base_x + x, base_y + y)
			# Domain-warped noise so the slate shades form organic rock patches.
			var fx := float(coords.x)
			var fy := float(coords.y)
			var wx := _noise.get_noise_2d(fx * 0.22 + 13.7, fy * 0.22 - 4.1)
			var wy := _noise.get_noise_2d(fx * 0.22 - 9.3, fy * 0.22 + 21.5)
			var n := _noise.get_noise_2d(fx * 0.67 + wx * 2.5, fy * 0.67 + wy * 2.5)
			var v := int(round((n * 0.5 + 0.5) * float(CAVE_VARIANTS - 1)))
			set_cell(coords, 0, Vector2i(clampi(v, 0, CAVE_VARIANTS - 1), 0))
			# Cluster boost from already-processed neighbours.
			var crystal_chance := CAVE_CRYSTAL_CHANCE
			var rock_chance := CAVE_ROCK_CHANCE
			var decal_chance := CAVE_DECAL_CHANCE
			for nb in [Vector2i(x - 1, y), Vector2i(x, y - 1)]:
				if nb.x < 0 or nb.y < 0:
					continue
				var mask := int(placed[nb.y][nb.x])
				if mask & 1:
					crystal_chance *= CAVE_CLUSTER_BOOST
				if mask & 2:
					rock_chance *= CAVE_CLUSTER_BOOST
				if mask & 4:
					decal_chance *= CAVE_CLUSTER_BOOST
			# Purely visual dressing -- roll each type independently.
			var tile_mask := 0
			if randf() < crystal_chance:
				var crystal := _spawn_crystal(coords)
				if crystal != null:
					decs.append(crystal)
					tile_mask |= 1
			if randf() < rock_chance:
				var rock := _spawn_rock(coords)
				if rock != null:
					decs.append(rock)
					tile_mask |= 2
			if randf() < decal_chance:
				var decal := _spawn_decal(coords)
				if decal != null:
					decs.append(decal)
					tile_mask |= 4
			placed[y][x] = tile_mask
	_chunk_decor[c] = decs


func _clear_chunk(c: Vector2i) -> void:
	_filled.erase(c)
	if _chunk_decor.has(c):
		for n in _chunk_decor[c]:
			if is_instance_valid(n):
				n.queue_free()
		_chunk_decor.erase(c)
	var base_x := c.x * CHUNK
	var base_y := c.y * CHUNK
	for y in CHUNK:
		for x in CHUNK:
			erase_cell(Vector2i(base_x + x, base_y + y))


func _clear_all_decor() -> void:
	for c in _chunk_decor.keys():
		for n in _chunk_decor[c]:
			if is_instance_valid(n):
				n.queue_free()
	_chunk_decor.clear()


# ---------------------------------------------------------------------------
# Cave decoration sprites (visual only)
# ---------------------------------------------------------------------------
## Random point inside the tile, nudged so props do not sit dead-centre.
func _decor_point(coords: Vector2i) -> Vector2:
	var p := map_to_local(coords)
	return p + Vector2(randf_range(2.0, 14.0), randf_range(4.0, 13.0))


## A crystal cluster: the baked colour+glow sprite with an additive glow pass
## stacked on top. Returns null when the texture is missing.
func _spawn_crystal(coords: Vector2i) -> Node2D:
	var entry := _pick_crystal()
	var base: String = entry["name"]
	var yaws: Array = CAVE_CRYSTAL_YAWS.get(base, ["Yaw000"])
	var yaw: String = yaws[randi() % yaws.size()]
	var tex: Texture2D = load(CAVE_CRYSTAL_DIR + "%s_%s.png" % [base, yaw])
	if tex == null:
		return null
	var root := Node2D.new()
	root.position = _decor_point(coords)
	root.z_index = _decor_z
	var h := float(tex.get_height())
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.centered = true
	sprite.offset = Vector2(0, -h * 0.5)   # sit the cluster on the floor
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Slight per-instance scale so no two crystals look identical.
	sprite.scale = Vector2(1.0, 1.0) * randf_range(0.90, 1.15)
	root.add_child(sprite)
	# Additive emission layer for the cave glow.
	var glow_tex: Texture2D = load(CAVE_CRYSTAL_GLOW_DIR + "%s_%s.png" % [base, yaw])
	if glow_tex != null:
		var glow := Sprite2D.new()
		glow.texture = glow_tex
		glow.centered = true
		glow.offset = Vector2(0, -h * 0.5)
		glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		glow.scale = sprite.scale
		glow.modulate = Color(0.5, 0.85, 1.0, 0.45)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = mat
		root.add_child(glow)
	var target := decor_layer if decor_layer != null else self
	target.add_child(root)
	return root


## A speckle patch painted flat on the cave floor.
func _spawn_decal(coords: Vector2i) -> Node2D:
	var decal: String = CAVE_DECALS[randi() % CAVE_DECALS.size()]
	var tex: Texture2D = load(CAVE_DECAL_DIR + decal + ".png")
	if tex == null:
		return null
	var root := Node2D.new()
	root.position = _decor_point(coords)
	root.z_index = _decor_z
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.modulate = Color(1, 1, 1, 0.85)
	# Slight per-instance scale so no two decals look identical.
	sprite.scale = Vector2(1.0, 1.0) * randf_range(0.80, 1.20)
	root.add_child(sprite)
	var target := decor_layer if decor_layer != null else self
	target.add_child(root)
	return root


## A rock boulder: the baked colour+emission sprite with an additive glow pass
## stacked on top. Rocks use their own independent scatter chance and roll their
## own yaw (8 rotations) so clusters look natural. Returns null when missing.
func _spawn_rock(coords: Vector2i) -> Node2D:
	var entry := _pick_rock()
	var base: String = entry["name"]
	var yaws: Array = CAVE_ROCK_YAWS.get(base, ["Yaw000"])
	var yaw: String = yaws[randi() % yaws.size()]
	var tex: Texture2D = load(CAVE_ROCK_DIR + "%s_%s.png" % [base, yaw])
	if tex == null:
		return null
	var root := Node2D.new()
	root.position = _decor_point(coords)
	root.z_index = _decor_z
	var h := float(tex.get_height())
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.centered = true
	sprite.offset = Vector2(0, -h * 0.5)   # sit the rock on the floor
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Slight per-instance scale so no two rocks look identical.
	sprite.scale = Vector2(1.0, 1.0) * randf_range(0.85, 1.20)
	root.add_child(sprite)
	# Additive emission layer for the cave glow (geodes glow from within).
	var glow_tex: Texture2D = load(CAVE_ROCK_GLOW_DIR + "%s_%s.png" % [base, yaw])
	if glow_tex != null:
		var glow := Sprite2D.new()
		glow.texture = glow_tex
		glow.centered = true
		glow.offset = Vector2(0, -h * 0.5)
		glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		glow.scale = sprite.scale
		glow.modulate = Color(0.5, 0.8, 1.0, 0.50)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = mat
		root.add_child(glow)
	var target := decor_layer if decor_layer != null else self
	target.add_child(root)
	return root


## Weighted pick of a rock silhouette.
func _pick_rock() -> Dictionary:
	var total := 0.0
	for e in CAVE_ROCKS:
		total += float(e["chance"])
	var r := randf() * total
	for e in CAVE_ROCKS:
		r -= float(e["chance"])
		if r <= 0.0:
			return e
	return CAVE_ROCKS[0]


## Weighted pick of a crystal silhouette.
func _pick_crystal() -> Dictionary:
	var total := 0.0
	for e in CAVE_CRYSTALS:
		total += float(e["chance"])
	var r := randf() * total
	for e in CAVE_CRYSTALS:
		r -= float(e["chance"])
		if r <= 0.0:
			return e
	return CAVE_CRYSTALS[0]
