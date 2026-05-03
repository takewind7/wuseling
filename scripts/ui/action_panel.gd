extends PanelContainer
class_name ActionPanel

@onready var token_slots: Array = []
@onready var action_list: VBoxContainer = null

var actions_data: Array = []
var current_category: int = 0  # ActionCategory

signal action_selected(action_id: String)
signal token_clicked(slot_index: int)

func _ready() -> void:
    _load_actions()
    EventBus.tokens_drawn.connect(_on_tokens_drawn)
    EventBus.token_consumed.connect(_on_token_consumed)
    EventBus.turn_ended.connect(_on_turn_ended)

func _load_actions() -> void:
    var raw = DataManager.load_json_config("res://data/actions.json")
    if raw is Array:
        actions_data = raw

func _on_tokens_drawn(tokens: Array) -> void:
    refresh(tokens)

func refresh(tokens: Array) -> void:
    _update_token_bar(tokens)
    _update_action_list(tokens)

func _update_token_bar(tokens: Array) -> void:
    for i: int in range(3):
        var slot = token_slots[i] if i < token_slots.size() else null
        if not slot:
            continue
        if i < tokens.size():
            slot.disabled = false
            slot.self_modulate = _token_color(tokens[i])
        else:
            slot.disabled = true

func _update_action_list(tokens: Array) -> void:
    var available: Array = _get_available_actions(tokens)
    var label = find_child("ActionListLabel")
    if label:
        label.text = "可用行动: " + str(available.size())

func _get_available_actions(tokens: Array) -> Array:
    var result: Array = []
    var color_counts: Dictionary = _count_colors(tokens)
    for action in actions_data:
        var color: int = _color_name_to_enum(action.get("token_color", ""))
        var count: int = action.get("token_count", 1)
        if color_counts.get(color, 0) >= count:
            result.append(action)
    return result

func _count_colors(tokens: Array) -> Dictionary:
    var counts: Dictionary = {}
    for t in tokens:
        counts[t] = counts.get(t, 0) + 1
    return counts

func _on_token_consumed(_color: int) -> void:
    if GameState.remaining_tokens.size() > 0:
        refresh(GameState.remaining_tokens)

func _on_turn_ended(_player_id: int) -> void:
    for slot in token_slots:
        slot.disabled = true
        slot.self_modulate = Color.WHITE

func _token_color(token: int) -> Color:
    match token:
        0: return Color(0.3, 0.3, 0.35)    # Black
        1: return Color(0.9, 0.75, 0.2)    # Gold
        2: return Color(0.85, 0.2, 0.15)   # Red
        3: return Color(0.15, 0.7, 0.75)   # Cyan
        4: return Color(0.6, 0.25, 0.7)    # Purple
    return Color.WHITE

func _color_name_to_enum(name: String) -> int:
    match name:
        "BLACK": return 0
        "GOLD": return 1
        "RED": return 2
        "CYAN": return 3
        "PURPLE": return 4
    return -1
