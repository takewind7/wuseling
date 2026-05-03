extends Node
class_name TurnController

var hex_map: HexMapManager
var territory_spread: TerritorySpread
var token_ctrl: TokenController
var battle_ctrl: BattleController
var victory_ctrl: VictoryController
var ai_brain: AIBrain

func _init(p_hex_map: HexMapManager) -> void:
    hex_map = p_hex_map
    territory_spread = TerritorySpread.new(hex_map)
    token_ctrl = TokenController.new()
    battle_ctrl = BattleController.new(hex_map)
    victory_ctrl = VictoryController.new(hex_map)
    ai_brain = AIBrain.new()

func setup_game(human_role: int, ai_role: int) -> void:
    var human: PlayerData = PlayerData.new()
    human.id = 0
    human.player_name = "玩家"
    human.character_role = human_role
    human.is_human = true

    var ai: PlayerData = PlayerData.new()
    ai.id = 1
    ai.player_name = "AI"
    ai.character_role = ai_role
    ai.is_human = false

    GameState.players = [human, ai]
    GameState.current_player_index = 0
    GameState.current_turn = 1

    _place_capitals()
    _place_jade_seal()

    ai_brain.setup(ai, hex_map)

func _place_capitals() -> void:
    _set_capital(0, Vector2i(0, -4))
    _set_capital(1, Vector2i(0, 4))

    for d: Vector2i in HexMapManager.get_neighbors(0, -4):
        _set_owner(d.x, d.y, 0)
    for d: Vector2i in HexMapManager.get_neighbors(0, 4):
        _set_owner(d.x, d.y, 1)

func _set_capital(player_id: int, coords: Vector2i) -> void:
    var data: HexTileData = hex_map.get_hex_at(coords.x, coords.y)
    if data:
        data.hex_type = 1  # CAPITAL
        data.owner_id = player_id
        data.durability = 200
        data.garrison = 300
        GameState.players[player_id].capital_hex = coords

func _set_owner(q: int, r: int, owner_id: int) -> void:
    var data: HexTileData = hex_map.get_hex_at(q, r)
    if data:
        data.owner_id = owner_id

func _place_jade_seal() -> void:
    var candidates: Array = []
    for key in hex_map.hex_tiles:
        var data: HexTileData = hex_map.hex_tiles[key]
        if data.hex_type == 0 and data.owner_id == -1:  # NORMAL + neutral
            candidates.append(Vector2i(data.axial_q, data.axial_r))
    if candidates.size() > 0:
        var pick: Vector2i = candidates[randi() % candidates.size()]
        var data: HexTileData = hex_map.get_hex_at(pick.x, pick.y)
        if data:
            data.has_jade_seal = true
            GameState.jade_seal_hex = pick

func start_turn() -> void:
    var player: PlayerData = GameState.players[GameState.current_player_index]
    GameState.current_phase = GameState.Phase.DRAW

    var tokens: Array = token_ctrl.draw_tokens(player)
    GameState.drawn_tokens = tokens
    GameState.remaining_tokens = tokens.duplicate()
    GameState.selected_action_id = ""
    GameState.selected_hex = Vector2i(-999, -999)

    EventBus.turn_started.emit(GameState.current_turn, player.id)
    EventBus.tokens_drawn.emit(tokens)

func execute_action(action_id: String, target_q: int, target_r: int) -> bool:
    var player: PlayerData = GameState.players[GameState.current_player_index]
    var action_def: Dictionary = _find_action(action_id)
    if action_def.is_empty():
        return false

    var token_color: int = _color_name_to_enum(action_def.get("token_color", ""))
    var idx: int = GameState.remaining_tokens.find(token_color)
    if idx == -1:
        return false

    if not _check_conditions(player, action_def):
        return false

    _apply_cost(player, action_def)
    _apply_effect(player, action_id, action_def, target_q, target_r)

    GameState.remaining_tokens.remove_at(idx)
    EventBus.token_consumed.emit(token_color)
    EventBus.action_executed.emit(action_id)
    EventBus.resources_changed.emit(player.id)

    victory_ctrl.check_all(player)
    if GameState.current_phase == GameState.Phase.GAME_OVER:
        return true

    return true

func end_turn() -> void:
    var player: PlayerData = GameState.players[GameState.current_player_index]

    _settlement(player)

    # Clear unused tokens (unless reserver with held token)
    if player.character_role == 2 and player.held_token == -1 and GameState.remaining_tokens.size() > 0:
        player.held_token = GameState.remaining_tokens[0]
    GameState.remaining_tokens.clear()
    GameState.drawn_tokens.clear()

    GameState.current_player_index = (GameState.current_player_index + 1) % GameState.players.size()
    if GameState.current_player_index == 0:
        GameState.current_turn += 1

    EventBus.turn_ended.emit(player.id)

func _settlement(player: PlayerData) -> void:
    var owned_count: int = _count_owned_hexes(player.id)
    player.grain += owned_count * 30
    player.silver += owned_count * 15

    player.add_material(0, floori(owned_count * 0.5))
    player.add_material(1, floori(owned_count * 0.3))
    player.add_material(2, floori(owned_count * 0.4))
    player.add_material(3, floori(owned_count * 0.2))

    # Resource point income
    for rp: Vector2i in hex_map.resource_hexes:
        var data: HexTileData = hex_map.get_hex_at(rp.x, rp.y)
        if data and data.owner_id == player.id:
            var income: int = 50
            if data.building == 5:  # WORKSHOP
                income *= 2
            player.silver += income

    var upkeep: int = player.troops / 100 * 10
    if player.grain < upkeep:
        player.troops -= player.troops / 20  # 5% attrition
    else:
        player.grain -= upkeep

    territory_spread.process_spread(GameState.current_turn)
    territory_spread.check_edge_decay()

    if player.skill_cooldown > 0:
        player.skill_cooldown -= 1

    if GameState.current_turn % 2 == 0:
        _process_resource_fields(player)

    if GameState.current_turn % 5 == 0:
        _process_tavern(player)

    hex_map.update_all_visuals()
    EventBus.resources_changed.emit(player.id)

func _count_owned_hexes(player_id: int) -> int:
    var count: int = 0
    for key in hex_map.hex_tiles:
        if hex_map.hex_tiles[key].owner_id == player_id:
            count += 1
    return count

func _process_resource_fields(player: PlayerData) -> void:
    pass

func _process_tavern(player: PlayerData) -> void:
    pass

func _find_action(action_id: String) -> Dictionary:
    var actions = DataManager.load_json_config("res://data/actions.json")
    if actions is Array:
        for a in actions:
            if a.get("id") == action_id:
                return a
    return {}

func _color_name_to_enum(name: String) -> int:
    match name:
        "BLACK": return 0
        "GOLD": return 1
        "RED": return 2
        "CYAN": return 3
        "PURPLE": return 4
    return -1

func _check_conditions(player: PlayerData, action: Dictionary) -> bool:
    var conds: Dictionary = action.get("conditions", {})
    if conds.get("grain_min", 0) > player.grain:
        return false
    if conds.get("silver_min", 0) > player.silver:
        return false
    return true

func _apply_cost(player: PlayerData, action: Dictionary) -> void:
    var cost: Dictionary = action.get("cost", {})
    player.grain -= cost.get("grain", 0)
    player.silver -= cost.get("silver", 0)
    player.troops -= cost.get("troops", 0)
    for mat_key in cost:
        if mat_key in ["stone", "iron", "wood", "cloth"]:
            var mat_enum: int = _material_name_to_enum(mat_key)
            player.materials[mat_enum] = player.materials.get(mat_enum, 0) - cost[mat_key]

func _apply_effect(player: PlayerData, action_id: String, _action: Dictionary, q: int, r: int) -> void:
    var target: HexTileData = hex_map.get_hex_at(q, r)
    match action_id:
        "recruit_troops":
            player.troops += 200
        "march":
            _do_march(player, q, r)
        "assault":
            battle_ctrl.resolve_assault(player, target)
        "train":
            if target and target.garrison > 0:
                target.training_bonus = minf(target.training_bonus + 0.05, 0.25)
        "requisition":
            player.grain += 100
            if target:
                target.loyalty = maxi(target.loyalty - 10, 0)
        "build":
            pass
        "fortify":
            if target:
                target.durability = mini(target.durability + 30, 300)
        "demolish":
            if target and target.building >= 0:
                target.building = -1
        "build_road":
            _do_build_road(q, r)
        "trade":
            player.grain -= 50
            player.silver += 200
        "reverse_trade":
            player.silver -= 200
            player.grain += 50
        "farm":
            if target:
                target.has_farm = true
                target.farm_bonus = 30
        "relief":
            player.silver += randi_range(30, 80)
            player.add_material(randi() % 4, randi_range(1, 3))
        "pacify":
            if target:
                target.loyalty = mini(target.loyalty + 20, 100)
        "recruit_general":
            var g: CharacterData = _make_general("武将")
            player.generals.append(g)
        "recruit_scholar":
            var s: CharacterData = _make_scholar("文臣")
            player.scholars.append(s)
        "maintain_stability":
            _do_maintain_stability(player)
        "culture_activity":
            victory_ctrl.add_culture_progress(player, 15)
            _culture_erosion(player)
        "recruit_advisor":
            var a: CharacterData = _make_advisor("文士")
            player.scholars.append(a)
        "wonder_foundation":
            _do_wonder(player)
        "tech_research":
            player.techs.append(action_id)
        "sacrifice":
            victory_ctrl.add_mandate_progress(player, 10)
            for p: PlayerData in GameState.players:
                if p.id != player.id:
                    victory_ctrl.add_mandate_progress(p, -3)
        "search_seal":
            GameState.selected_hex = GameState.jade_seal_hex
        "proclaim":
            _do_proclaim(player, q, r)
        "contest_seal":
            _do_contest(player)

func _do_march(player: PlayerData, to_q: int, to_r: int) -> void:
    var target: HexTileData = hex_map.get_hex_at(to_q, to_r)
    if not target:
        return
    var capital: HexTileData = hex_map.get_hex_at(player.capital_hex.x, player.capital_hex.y)
    if capital and capital.garrison >= 100:
        capital.garrison -= 100
        target.garrison += 100
        target.owner_id = player.id

func _do_build_road(q: int, r: int) -> void:
    var data: HexTileData = hex_map.get_hex_at(q, r)
    if data:
        data.road_connections.append(Vector2i(q, r))

func _do_maintain_stability(player: PlayerData) -> void:
    for key in hex_map.hex_tiles:
        var data: HexTileData = hex_map.hex_tiles[key]
        if data.owner_id == player.id:
            data.loyalty = mini(data.loyalty + 5, 100)

func _culture_erosion(player: PlayerData) -> void:
    var capital: HexTileData = hex_map.get_hex_at(player.capital_hex.x, player.capital_hex.y)
    if not capital:
        return
    for n: Vector2i in HexMapManager.get_neighbors(capital.axial_q, capital.axial_r):
        var neighbor: HexTileData = hex_map.get_hex_at(n.x, n.y)
        if neighbor and neighbor.owner_id != player.id and neighbor.owner_id >= 0:
            neighbor.loyalty = maxi(neighbor.loyalty - 5, 0)

func _do_wonder(player: PlayerData) -> void:
    if player.wonder_progress == 0:
        player.wonder_progress = 1
    else:
        player.wonder_progress = mini(player.wonder_progress + 1, 5)
    victory_ctrl.check_culture_victory(player)

func _do_proclaim(player: PlayerData, q: int, r: int) -> void:
    var target: HexTileData = hex_map.get_hex_at(q, r)
    if target and target.owner_id >= 0 and target.owner_id != player.id:
        for key in hex_map.hex_tiles:
            var data: HexTileData = hex_map.hex_tiles[key]
            if data.owner_id == target.owner_id:
                data.loyalty = maxi(data.loyalty - 8, 0)

func _do_contest(player: PlayerData) -> void:
    var seal_data: HexTileData = hex_map.get_hex_at(GameState.jade_seal_hex.x, GameState.jade_seal_hex.y)
    if seal_data and seal_data.owner_id == player.id:
        var capital: HexTileData = hex_map.get_hex_at(player.capital_hex.x, player.capital_hex.y)
        if capital:
            seal_data.has_jade_seal = false
            capital.has_jade_seal = true
            GameState.jade_seal_hex = player.capital_hex

func _material_name_to_enum(name: String) -> int:
    match name:
        "stone": return 0
        "iron": return 1
        "wood": return 2
        "cloth": return 3
    return -1

func _make_general(p_name: String) -> CharacterData:
    var c: CharacterData = CharacterData.new()
    c.char_name = p_name
    c.char_type = 0
    c.combat_bonus = 0.15
    c.hire_cost = 150
    return c

func _make_scholar(p_name: String) -> CharacterData:
    var c: CharacterData = CharacterData.new()
    c.char_name = p_name
    c.char_type = 1
    c.economy_bonus = 0.10
    c.hire_cost = 100
    return c

func _make_advisor(p_name: String) -> CharacterData:
    var c: CharacterData = CharacterData.new()
    c.char_name = p_name
    c.char_type = 2
    c.culture_bonus = 3.0
    c.hire_cost = 100
    return c
