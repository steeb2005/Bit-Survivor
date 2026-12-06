class_name Combat
## Central damage-dealing helpers (crit rolls, might scaling, damage numbers).


## Roll damage against an enemy. Returns the damage actually rolled.
static func hit(main: Node, enemy: Node2D, base: float, from_pos: Vector2, kb := 60.0, crit_mult := 2.0, weapon_id := "", show_num := true) -> float:
	if enemy == null or not is_instance_valid(enemy):
		return 0.0
	var dmg := base * float(G.stats.get("might", 1.0))
	var crit := randf() < float(G.stats.get("crit", 0.05))
	if crit:
		dmg *= crit_mult
	enemy.take_damage(dmg, crit, from_pos, kb)
	if weapon_id != "":
		G.record_damage(weapon_id, dmg)
	if show_num and main != null and main.has_method("get"):
		DamageNumber.spawn(main.dmg_layer, enemy.global_position + Vector2(randf_range(-5.0, 5.0), -14.0), str(int(maxf(dmg, 1.0))), DamageNumber.COLOR_NORMAL if not crit else DamageNumber.COLOR_CRIT)
	return dmg


## Direct fixed damage (bombs, do-not-crit sources).
static func hit_fixed(main: Node, enemy: Node2D, amount: float, from_pos: Vector2, kb := 0.0) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	enemy.take_damage(amount, false, from_pos, kb)
	DamageNumber.spawn(main.dmg_layer, enemy.global_position + Vector2(randf_range(-5.0, 5.0), -14.0), str(int(maxf(amount, 1.0))), DamageNumber.COLOR_NORMAL)
