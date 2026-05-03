extends RefCounted
class_name AIWeights

# Weight configuration per difficulty level
static func get_weights(level: String) -> Dictionary:
    var config: Dictionary = DataManager.load_json_config("res://data/ai_config.json")
    if config.is_empty():
        return _default_weights()
    var level_data: Dictionary = config.get(level, {})
    return level_data.get("weights", _default_weights())

static func _default_weights() -> Dictionary:
    return {
        "victory_push": 2.0,
        "resource_need": 1.5,
        "threat_response": 1.8,
        "defense_consolidation": 1.2,
        "random_jitter": 0.3,
    }

# Evaluate a map position for AI decision-making
static func evaluate_position(ai_id: int, hex_map: HexMapManager) -> float:
    var score: float = 0.0
    var owned: int = 0
    var total_garrison: int = 0
    for key in hex_map.hex_tiles:
        var data: HexTileData = hex_map.hex_tiles[key]
        if data.owner_id == ai_id:
            owned += 1
            total_garrison += data.garrison
            if data.building >= 0:
                score += 0.5
            if data.hex_type == 2:  # RESOURCE
                score += 1.0
    score += owned * 0.3
    score += total_garrison * 0.01
    return score
