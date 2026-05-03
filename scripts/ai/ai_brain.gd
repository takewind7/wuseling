extends RefCounted
class_name AIBrain

var ai_player: PlayerData
var hex_map: HexMapManager
var difficulty: String = "easy"
var weights: Dictionary = {}
var lookahead: int = 0

func setup(p_player: PlayerData, p_hex_map: HexMapManager) -> void:
    ai_player = p_player
    hex_map = p_hex_map
    _load_config("easy")

func _load_config(level: String) -> void:
    var config: Dictionary = DataManager.load_json_config("res://data/ai_config.json")
    if config.is_empty():
        return
    var level_config: Dictionary = config.get(level, {})
    weights = level_config.get("weights", {})
    lookahead = level_config.get("lookahead_tokens", 0)

func decide_action() -> Dictionary:
    var tokens: Array = GameState.remaining_tokens.duplicate()
    var context: Dictionary = _gather_context()

    var scored_actions: Array = []
    for token in tokens:
        var actions: Array = _get_available_actions(token)
        for action in actions:
            var score: float = _score_action(action, token, context)
            scored_actions.append({
                "action": action,
                "token": token,
                "score": score,
            })

    if scored_actions.is_empty():
        return {}

    scored_actions.sort_custom(func(a, b): return a.score > b.score)
    return scored_actions[0]

func _gather_context() -> Dictionary:
    var human: PlayerData = _find_human()
    return {
        "turn": GameState.current_turn,
        "ai": ai_player,
        "human": human,
        "owned_count": _count_owned(),
    }

func _get_available_actions(token_color: int) -> Array:
    var result: Array = []
    for action in _load_actions():
        var color: int = _color_name_to_enum(action.get("token_color", ""))
        if color == token_color:
            result.append(action)
    return result

func _score_action(action: Dictionary, _token_color: int, _context: Dictionary) -> float:
    var score: float = 1.0
    var action_id: String = action.get("id", "")

    var best_path: int = _best_victory_path()
    if _action_helps_path(action_id, best_path):
        score *= weights.get("victory_push", 2.0)

    if ai_player.grain < 200 and action_id in ["requisition", "farm", "trade"]:
        score *= weights.get("resource_need", 1.5)
    if ai_player.silver < 100 and action_id in ["trade", "relief"]:
        score *= weights.get("resource_need", 1.5)

    if _threat_near_capital() and action_id in ["recruit_troops", "fortify", "assault"]:
        score *= weights.get("threat_response", 1.8)

    if action_id in ["fortify", "recruit_troops", "build"]:
        score *= weights.get("defense_consolidation", 1.2)

    var rng: RandomNumberGenerator = RandomNumberGenerator.new()
    rng.randomize()
    var jitter: float = weights.get("random_jitter", 0.3)
    score *= rng.randf_range(1.0 - jitter, 1.0 + jitter)

    return score

func _best_victory_path() -> int:
    var best: int = 0
    var best_progress: int = 0
    for path in ai_player.victory_progress:
        if ai_player.victory_progress[path] > best_progress:
            best_progress = ai_player.victory_progress[path]
            best = path
    return best

func _action_helps_path(action_id: String, path: int) -> bool:
    var path_actions: Dictionary = {
        0: ["recruit_troops", "march", "assault", "train"],
        1: ["march", "build", "fortify"],
        2: ["culture_activity", "pacify", "proclaim"],
        3: ["culture_activity", "recruit_advisor", "wonder_foundation", "tech_research"],
        4: ["sacrifice", "search_seal", "contest_seal", "march"],
    }
    var actions: Array = path_actions.get(path, [])
    return action_id in actions

func _threat_near_capital() -> bool:
    var capital: HexTileData = hex_map.get_hex_at(ai_player.capital_hex.x, ai_player.capital_hex.y)
    if not capital:
        return false
    for n: Vector2i in HexMapManager.get_neighbors(capital.axial_q, capital.axial_r):
        var neighbor: HexTileData = hex_map.get_hex_at(n.x, n.y)
        if neighbor and neighbor.owner_id >= 0 and neighbor.owner_id != ai_player.id:
            return true
    return false

func _count_owned() -> int:
    var count: int = 0
    for key in hex_map.hex_tiles:
        if hex_map.hex_tiles[key].owner_id == ai_player.id:
            count += 1
    return count

func _find_human() -> PlayerData:
    for p: PlayerData in GameState.players:
        if p.id != ai_player.id:
            return p
    return null

func _load_actions() -> Array:
    var raw = DataManager.load_json_config("res://data/actions.json")
    if raw is Array:
        return raw
    return []

func _color_name_to_enum(name: String) -> int:
    match name:
        "BLACK": return 0
        "GOLD": return 1
        "RED": return 2
        "CYAN": return 3
        "PURPLE": return 4
    return -1
