extends RefCounted
class_name BattleController

var hex_map: HexMapManager

func _init(p_hex_map: HexMapManager) -> void:
    hex_map = p_hex_map

func resolve_assault(attacker: PlayerData, target: HexTileData) -> Dictionary:
    if target.owner_id < 0:
        return {"winner": -1, "losses": 0}

    var defender: PlayerData = _get_player_by_id(target.owner_id)
    if not defender:
        return {"winner": -1, "losses": 0}

    EventBus.battle_started.emit(attacker.id, defender.id)

    var atk_power: float = _calc_power(attacker, target, true)
    var def_power: float = _calc_power(defender, target, false)

    var rng: RandomNumberGenerator = RandomNumberGenerator.new()
    rng.randomize()
    atk_power *= rng.randf_range(0.8, 1.2)
    def_power *= rng.randf_range(0.8, 1.2)

    var result: Dictionary
    if atk_power > def_power:
        var losses: int = floori(def_power * 0.3)
        losses = maxi(losses, 50)
        attacker.troops -= losses

        if target.durability > 0:
            var dmg: int = rng.randi_range(40, 60)
            target.durability = maxi(target.durability - dmg, 0)
            if target.durability == 0 and target.garrison > 0:
                target.garrison = maxi(target.garrison - losses, 0)
        else:
            target.garrison = maxi(target.garrison - losses, 0)

        if target.garrison <= 0 and target.durability <= 0:
            target.owner_id = attacker.id
            target.garrison = losses
            if target.hex_type == 1:  # CAPITAL captured!
                _on_capital_fallen(defender, attacker)

        result = {"winner": attacker.id, "losses": losses}
    else:
        var losses: int = floori(atk_power * 0.3)
        losses = maxi(losses, 50)
        attacker.troops -= losses
        result = {"winner": defender.id, "losses": losses}

    EventBus.battle_ended.emit(result.winner, target.axial_q, target.axial_r)
    return result

func _calc_power(player: PlayerData, target: HexTileData, is_attacker: bool) -> float:
    var base: float = float(target.garrison if not is_attacker else _get_adjacent_garrison(player, target))
    var power: float = base

    power *= 1.0 + target.training_bonus

    if player.generals.size() > 0:
        power *= 1.0 + player.generals[0].combat_bonus

    var support: int = 0
    for n: Vector2i in HexMapManager.get_neighbors(target.axial_q, target.axial_r):
        var neighbor: HexTileData = hex_map.get_hex_at(n.x, n.y)
        if neighbor and neighbor.owner_id == player.id:
            support += 50
    power += support

    if not is_attacker and target.building == 0:  # FORTRESS
        power *= 1.5

    if not is_attacker and target.hex_type == 1:  # CAPITAL
        power *= 1.3

    return power

func _get_adjacent_garrison(player: PlayerData, target: HexTileData) -> float:
    for n: Vector2i in HexMapManager.get_neighbors(target.axial_q, target.axial_r):
        var neighbor: HexTileData = hex_map.get_hex_at(n.x, n.y)
        if neighbor and neighbor.owner_id == player.id and neighbor.garrison > 0:
            return float(neighbor.garrison)
    return float(min(player.troops, 200))

func _get_player_by_id(player_id: int) -> PlayerData:
    for p: PlayerData in GameState.players:
        if p.id == player_id:
            return p
    return null

func _on_capital_fallen(defender: PlayerData, attacker: PlayerData) -> void:
    EventBus.victory_achieved.emit(attacker.id, 0)  # DOMINANCE
