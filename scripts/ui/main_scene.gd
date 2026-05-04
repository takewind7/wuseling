extends Control
class_name MainScene

@onready var grain_label: Label = $TopBar/ResourceRow/GrainLabel
@onready var silver_label: Label = $TopBar/ResourceRow/SilverLabel
@onready var troops_label: Label = $TopBar/ResourceRow/TroopsLabel
@onready var turn_label: Label = $TopBar/ResourceRow/TurnLabel
@onready var phase_label: Label = $BodyContainer/SidePanel/SideVBox/PhaseLabel
@onready var action_list: VBoxContainer = $BodyContainer/SidePanel/SideVBox/ActionScroll/ActionList
@onready var end_turn_button: Button = $BodyContainer/SidePanel/SideVBox/EndTurnButton
@onready var map_container: PanelContainer = $BodyContainer/MapContainer
@onready var side_vbox: VBoxContainer = $BodyContainer/SidePanel/SideVBox
@onready var action_scroll: ScrollContainer = $BodyContainer/SidePanel/SideVBox/ActionScroll
@onready var token_buttons: Array = [
    $BodyContainer/SidePanel/SideVBox/TokenBar/Token1,
    $BodyContainer/SidePanel/SideVBox/TokenBar/Token2,
    $BodyContainer/SidePanel/SideVBox/TokenBar/Token3,
]
@onready var draw_overlay: ColorRect = $DrawOverlay
@onready var draw_tokens: HBoxContainer = $DrawOverlay/DrawTokens
@onready var draw_label: Label = $DrawOverlay/DrawLabel
@onready var hex_info_popup: PanelContainer = $HexInfoPopup
@onready var hex_info_label: Label = $HexInfoPopup/HexInfoLabel

var hex_map: HexMapManager
var turn_ctrl: TurnController
var game_started: bool = false
var actions_data: Array = []
var selected_action: Dictionary = {}
var current_filter_color: int = -1
var ai_actions_queued: Array = []
var ai_action_index: int = 0
var is_ai_turn: bool = false
var active_category: String = ""
var category_bar: HBoxContainer
var _toast_index: int = 0
var _sel_q: int = -999
var _sel_r: int = -999

const BUILDING_TYPES: Array = [0, 1, 2, 3, 4, 5]

func _ready() -> void:
    _setup_map()
    _connect_signals()
    _load_actions_data()
    _start_new_game()

func _setup_map() -> void:
    var map_scene: PackedScene = preload("res://scenes/map/hex_map.tscn")
    hex_map = map_scene.instantiate()
    map_container.add_child(hex_map)
    await get_tree().process_frame
    hex_map.position = Vector2(470, 336)

func _connect_signals() -> void:
    end_turn_button.pressed.connect(_on_end_turn_pressed)
    EventBus.resources_changed.connect(_on_resources_changed)
    EventBus.victory_achieved.connect(_on_victory)
    hex_map.hex_clicked.connect(_on_hex_clicked)
    for i: int in range(3):
        token_buttons[i].pressed.connect(_on_token_button_pressed.bind(i))

func _load_actions_data() -> void:
    var raw = DataManager.load_json_config("res://data/actions.json")
    if raw is Array:
        actions_data = raw

func _start_new_game() -> void:
    turn_ctrl = TurnController.new(hex_map)
    var roles: Array = [0, 1, 2]
    roles.shuffle()
    turn_ctrl.setup_game(roles[0], roles[1])
    hex_map.update_all_visuals()
    game_started = true
    _refresh_resource_display()
    _do_draw_phase()

func _do_draw_phase() -> void:
    var player: PlayerData = _get_current_player()
    if not player:
        return
    GameState.current_phase = GameState.Phase.DRAW
    var tokens: Array = turn_ctrl.token_ctrl.draw_tokens(player)
    GameState.drawn_tokens = tokens
    GameState.remaining_tokens = tokens.duplicate()
    GameState.selected_action_id = ""
    GameState.selected_hex = Vector2i(-999, -999)
    selected_action = {}
    current_filter_color = -1
    active_category = ""
    EventBus.turn_started.emit(GameState.current_turn, player.id)
    if player.is_human:
        _show_draw_animation(tokens)
    else:
        _start_action_phase(tokens)

func _show_draw_animation(tokens: Array) -> void:
    draw_overlay.visible = true
    draw_label.text = "第 " + str(GameState.current_turn) + " 回合"
    var color_names: Array = ["黑·兵祸", "金·建造", "赤·人心", "青·文化", "紫·天命"]
    for i: int in range(3):
        var dt: Label = draw_tokens.get_child(i) if i < draw_tokens.get_child_count() else null
        if not dt:
            continue
        if i < tokens.size():
            dt.text = color_names[tokens[i]]
            dt.self_modulate = _token_color(tokens[i])
        else:
            dt.text = ""
            dt.self_modulate = Color.WHITE
    var tween: Tween = create_tween()
    tween.tween_interval(1.2)
    tween.tween_callback(_dismiss_draw_animation.bind(tokens))

func _dismiss_draw_animation(tokens: Array) -> void:
    draw_overlay.visible = false
    _start_action_phase(tokens)

func _start_action_phase(tokens: Array) -> void:
    GameState.current_phase = GameState.Phase.ACTION
    EventBus.tokens_drawn.emit(tokens)
    var player: PlayerData = _get_current_player()
    if not player:
        return
    if player.is_human:
        _ensure_category_bar()
        _update_token_bar(tokens)
        _rebuild_action_list(tokens)
        phase_label.text = "你的回合 - 请选择行动"
        end_turn_button.disabled = false
        is_ai_turn = false
    else:
        phase_label.text = "AI 思考中..."
        end_turn_button.disabled = true
        is_ai_turn = true
        _start_ai_turn()

func _update_token_bar(tokens: Array) -> void:
    var color_names: Array = ["黑", "金", "赤", "青", "紫"]
    for i: int in range(3):
        if i < tokens.size():
            token_buttons[i].disabled = false
            token_buttons[i].text = color_names[tokens[i]]
            token_buttons[i].self_modulate = _token_color(tokens[i])
        else:
            token_buttons[i].disabled = true
            token_buttons[i].text = "-"
            token_buttons[i].self_modulate = Color.WHITE

func _on_token_button_pressed(index: int) -> void:
    if index >= GameState.remaining_tokens.size():
        return
    current_filter_color = GameState.remaining_tokens[index]
    _rebuild_action_list(GameState.remaining_tokens)
    for i: int in range(3):
        token_buttons[i].button_pressed = (i == index)

func _ensure_category_bar() -> void:
    if category_bar:
        return
    category_bar = HBoxContainer.new()
    category_bar.name = "CategoryBar"
    var cats: Array = [
        ["", "全部"],
        ["BLACK_MILITARY", "黑"],
        ["GOLD_BUILD", "金"],
        ["RED_PEOPLE", "赤"],
        ["CYAN_CULTURE", "青"],
        ["PURPLE_MANDATE", "紫"],
    ]
    for cat_info in cats:
        var cat_key: String = cat_info[0]
        var cat_label: String = cat_info[1]
        var btn: Button = Button.new()
        btn.text = cat_label
        btn.add_theme_font_size_override("font_size", 12)
        btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        btn.pressed.connect(_on_category_selected.bind(cat_key))
        category_bar.add_child(btn)
    side_vbox.add_child(category_bar)
    side_vbox.move_child(category_bar, action_scroll.get_index())

func _on_category_selected(cat_key: String) -> void:
    active_category = cat_key
    for i: int in range(category_bar.get_child_count()):
        var btn: Button = category_bar.get_child(i) as Button
        if btn:
            btn.button_pressed = false
    _rebuild_action_list(GameState.remaining_tokens)

func _rebuild_action_list(tokens: Array) -> void:
    for child in action_list.get_children():
        child.queue_free()
    var available: Array = _get_available_actions(tokens)
    if available.is_empty():
        var empty_label: Label = Label.new()
        empty_label.text = "-- 无可执行行动 --"
        action_list.add_child(empty_label)
        return
    var categories: Dictionary = {}
    for action in available:
        var cat: String = action.get("category", "")
        if not categories.has(cat):
            categories[cat] = []
        categories[cat].append(action)
    var cat_names: Dictionary = {
        "BLACK_MILITARY": "- 黑.兵祸",
        "GOLD_BUILD": "- 金.建造",
        "RED_PEOPLE": "- 赤.人心",
        "CYAN_CULTURE": "- 青.文化",
        "PURPLE_MANDATE": "- 紫.天命",
    }
    for cat in cat_names:
        if not categories.has(cat):
            continue
        if active_category != "" and cat != active_category:
            continue
        var cat_actions: Array = categories[cat]
        var header: Label = Label.new()
        header.text = cat_names[cat] + " (" + str(cat_actions.size()) + ")"
        header.add_theme_font_size_override("font_size", 14)
        action_list.add_child(header)
        for action in cat_actions:
            var btn: Button = Button.new()
            btn.text = action.get("name", "?")
            var cost_info: String = _cost_text(action)
            if cost_info != "":
                btn.text += " [" + cost_info + "]"
            btn.add_theme_font_size_override("font_size", 13)
            btn.size_flags_horizontal = Control.SIZE_FILL
            btn.pressed.connect(_on_action_button_pressed.bind(action))
            action_list.add_child(btn)
        var spacer: Control = Control.new()
        spacer.custom_minimum_size = Vector2(0, 6)
        action_list.add_child(spacer)

func _get_available_actions(tokens: Array) -> Array:
    var result: Array = []
    var color_counts: Dictionary = {}
    for t in tokens:
        color_counts[t] = color_counts.get(t, 0) + 1
    for action in actions_data:
        var color: int = _color_name_to_enum(action.get("token_color", ""))
        var count: int = action.get("token_count", 1)
        if current_filter_color >= 0 and color != current_filter_color:
            continue
        if color_counts.get(color, 0) >= count:
            var player: PlayerData = _get_current_player()
            if player and _check_action_conditions(player, action):
                result.append(action)
    return result

func _check_action_conditions(player: PlayerData, action: Dictionary) -> bool:
    var conds: Dictionary = action.get("conditions", {})
    if conds.get("grain_min", 0) > player.grain:
        return false
    if conds.get("silver_min", 0) > player.silver:
        return false
    var cost: Dictionary = action.get("cost", {})
    for mat_key in cost:
        if mat_key in ["stone", "iron", "wood", "cloth"]:
            var mat_enum: int = _material_name_to_enum(mat_key)
            if player.materials.get(mat_enum, 0) < cost[mat_key]:
                return false
    return true

func _on_action_button_pressed(action: Dictionary) -> void:
    selected_action = action
    var action_id: String = action.get("id", "")
    GameState.selected_action_id = action_id
    hex_map.clear_all_highlights()
    hex_map.clear_all_selected()
    _show_confirm_bar(action)

func _show_confirm_bar(action: Dictionary) -> void:
    for child in action_list.get_children():
        child.queue_free()
    var info: Label = Label.new()
    info.text = "已选择: " + action.get("name", "?")
    info.add_theme_font_size_override("font_size", 14)
    action_list.add_child(info)
    var cost: String = _cost_text(action)
    if cost != "":
        var cost_label: Label = Label.new()
        cost_label.text = "消耗: " + cost
        cost_label.add_theme_font_size_override("font_size", 12)
        action_list.add_child(cost_label)
    var btn_bar: HBoxContainer = HBoxContainer.new()
    action_list.add_child(btn_bar)
    var use_btn: Button = Button.new()
    use_btn.text = "使用"
    use_btn.add_theme_font_size_override("font_size", 14)
    use_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    use_btn.pressed.connect(_on_use_action_pressed)
    btn_bar.add_child(use_btn)
    var cancel_btn: Button = Button.new()
    cancel_btn.text = "取消"
    cancel_btn.add_theme_font_size_override("font_size", 14)
    cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    cancel_btn.pressed.connect(_on_cancel_action)
    btn_bar.add_child(cancel_btn)
    phase_label.text = "请确认使用 [" + action.get("name", "") + "]"

func _on_use_action_pressed() -> void:
    if selected_action.is_empty():
        return
    var needs_target: bool = selected_action.get("requires_map_target", false)
    if not needs_target:
        _execute_selected_action(-1, -1)
    else:
        _highlight_valid_targets(selected_action)
        phase_label.text = "请点击地图目标格 [" + selected_action.get("name", "") + "]"

func _on_cancel_action() -> void:
    selected_action = {}
    GameState.selected_action_id = ""
    GameState.selected_hex = Vector2i(-999, -999)
    hex_map.clear_all_highlights()
    hex_map.clear_all_selected()
    _rebuild_action_list(GameState.remaining_tokens)
    phase_label.text = "你的回合 - 请选择行动"

func _highlight_valid_targets(action: Dictionary) -> void:
    var target_filter: String = action.get("target_filter", "")
    var player: PlayerData = _get_current_player()
    if not player:
        return
    var player_id: int = player.id
    for key in hex_map.hex_tiles:
        var data: HexTileData = hex_map.hex_tiles[key]
        var valid: bool = false
        match target_filter:
            "owned":
                valid = data.owner_id == player_id
            "owned_empty_non_capital":
                valid = data.owner_id == player_id and data.building < 0 and data.hex_type != 1
            "owned_with_garrison":
                valid = data.owner_id == player_id and data.garrison > 0
            "owned_with_building":
                valid = data.owner_id == player_id and data.building >= 0
            "adjacent_owned_or_neutral":
                valid = _is_adjacent_to_owned(data, player_id) and data.owner_id <= player_id
            "adjacent_enemy":
                valid = _is_adjacent_to_owned(data, player_id) and data.owner_id >= 0 and data.owner_id != player_id
            "adjacent_owned_pair":
                valid = data.owner_id == player_id
            "enemy_player":
                valid = data.owner_id >= 0 and data.owner_id != player_id
            _:
                valid = true
        if valid:
            hex_map.set_hex_highlight(data.axial_q, data.axial_r, Color(0.1, 1.0, 0.2, 0.8))

func _is_adjacent_to_owned(data: HexTileData, player_id: int) -> bool:
    for n: Vector2i in HexMapManager.get_neighbors(data.axial_q, data.axial_r):
        var neighbor: HexTileData = hex_map.get_hex_at(n.x, n.y)
        if neighbor and neighbor.owner_id == player_id:
            return true
    return false

func _on_hex_clicked(q: int, r: int) -> void:
    GameState.selected_hex = Vector2i(q, r)
    if selected_action.is_empty():
        hex_map.clear_all_selected()
        hex_map.set_hex_selected(q, r)
        _show_hex_info(q, r)
        return
    if not selected_action.get("requires_map_target", false):
        return
    if selected_action.get("id", "") == "build":
        var data: HexTileData = hex_map.get_hex_at(q, r)
        if not data:
            return
        var player: PlayerData = _get_current_player()
        if data.owner_id != player.id:
            _show_toast("此处不是我方领地，无法进行建造", Color.RED)
            return
        if data.hex_type == 1:
            _show_toast("主城格不可建造", Color.RED)
            return
        if data.building >= 0:
            _show_toast("此处已建造有单位，无法重新建造", Color.RED)
            return
        hex_map.clear_all_selected()
        hex_map.set_hex_selected(q, r)
        _show_building_popup(q, r)
        return
    _execute_selected_action(q, r)

func _show_toast(msg: String, color: Color) -> void:
    var base_y: int = 76 + _toast_index * 28
    _toast_index = (_toast_index + 1) % 4
    var toast: Label = Label.new()
    toast.text = msg
    toast.add_theme_color_override("font_color", color)
    toast.add_theme_font_size_override("font_size", 15)
    toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    toast.anchor_left = 0.15
    toast.anchor_right = 0.85
    toast.anchor_top = 0.0
    toast.offset_top = base_y
    toast.offset_bottom = base_y + 30
    add_child(toast)
    var tween: Tween = create_tween()
    tween.tween_interval(1.0)
    tween.tween_property(toast, "modulate", Color(color, 0.0), 0.3)
    tween.tween_callback(toast.queue_free)

func _show_hex_info(q: int, r: int) -> void:
    var data: HexTileData = hex_map.get_hex_at(q, r)
    if not data:
        return
    var type_name: String = ""
    match data.hex_type:
        0: type_name = "普通格"
        1: type_name = "主城"
        2: type_name = "资源点"
        3: type_name = "祭天坛"
    var owner_name: String = "中立"
    if data.owner_id >= 0 and data.owner_id < GameState.players.size():
        owner_name = GameState.players[data.owner_id].player_name
    var info: String = "(" + str(q) + "," + str(r) + ") " + type_name + "\n"
    info += owner_name + " | 驻军:" + str(data.garrison) + " | 耐久:" + str(data.durability)
    if data.building >= 0:
        info += "\n建筑: " + _building_name(data.building)
    if data.has_farm:
        info += " | 屯田"
    hex_info_label.text = info
    hex_info_popup.visible = true
    var tween: Tween = create_tween()
    tween.tween_interval(3.0)
    tween.tween_callback(func(): hex_info_popup.visible = false)

func _show_building_popup(q: int, r: int) -> void:
    for child in action_list.get_children():
        child.queue_free()
    var header: Label = Label.new()
    header.text = "选择建筑类型 - (" + str(q) + "," + str(r) + ")"
    header.add_theme_font_size_override("font_size", 14)
    action_list.add_child(header)
    var player: PlayerData = _get_current_player()
    for bld_type: int in BUILDING_TYPES:
        var cost: Dictionary = _building_cost(bld_type)
        var name_str: String = _building_name(bld_type)
        var desc_str: String = _building_desc(bld_type)
        var can_afford: bool = player.silver >= cost.get("silver", 0)
        for mat_key in cost:
            if mat_key in ["stone", "iron", "wood", "cloth"]:
                var mat_enum: int = _material_name_to_enum(mat_key)
                if player.materials.get(mat_enum, 0) < cost[mat_key]:
                    can_afford = false
        var cost_text: String = ""
        var parts: Array = []
        if cost.get("silver", 0) > 0:
            parts.append("银" + str(cost.silver))
        var mat_names: Dictionary = {"stone": "石", "iron": "铁", "wood": "木", "cloth": "布"}
        for mat_key in cost:
            if mat_key in mat_names:
                parts.append(mat_names[mat_key] + str(cost[mat_key]))
        cost_text = " ".join(parts)
        var btn: Button = Button.new()
        btn.text = name_str + " [" + cost_text + "] " + desc_str
        btn.add_theme_font_size_override("font_size", 12)
        btn.size_flags_horizontal = Control.SIZE_FILL
        btn.disabled = not can_afford
        if not can_afford:
            btn.text += " (资源不足)"
        btn.pressed.connect(_on_building_selected.bind(bld_type, q, r, cost))
        action_list.add_child(btn)
    var cancel: Button = Button.new()
    cancel.text = "取消建造"
    cancel.add_theme_font_size_override("font_size", 12)
    cancel.size_flags_horizontal = Control.SIZE_FILL
    cancel.pressed.connect(_on_building_cancelled)
    action_list.add_child(cancel)

func _on_building_selected(bld_type: int, q: int, r: int, cost: Dictionary) -> void:
    var player: PlayerData = _get_current_player()
    if not player:
        return
    var target: HexTileData = hex_map.get_hex_at(q, r)
    if not target or target.owner_id != player.id or target.building >= 0:
        _on_building_cancelled()
        phase_label.text = "该格不可建造"
        return
    target.building = bld_type
    player.silver -= cost.get("silver", 0)
    for mat_key in cost:
        if mat_key in ["stone", "iron", "wood", "cloth"]:
            var mat_enum: int = _material_name_to_enum(mat_key)
            player.materials[mat_enum] = player.materials.get(mat_enum, 0) - cost[mat_key]
    var gold_idx: int = GameState.remaining_tokens.find(1)
    if gold_idx >= 0:
        GameState.remaining_tokens.remove_at(gold_idx)
    EventBus.token_consumed.emit(1)
    EventBus.action_executed.emit("build")
    EventBus.resources_changed.emit(player.id)
    hex_map.update_all_visuals()
    hex_map.clear_all_highlights()
    hex_map.clear_all_selected()
    selected_action = {}
    GameState.selected_action_id = ""
    GameState.selected_hex = Vector2i(-999, -999)
    _refresh_resource_display()
    _rebuild_action_list(GameState.remaining_tokens)
    phase_label.text = "建造完成！"
    turn_ctrl.victory_ctrl.check_all(player)

func _on_building_cancelled() -> void:
    selected_action = {}
    GameState.selected_action_id = ""
    GameState.selected_hex = Vector2i(-999, -999)
    hex_map.clear_all_highlights()
    hex_map.clear_all_selected()
    _rebuild_action_list(GameState.remaining_tokens)
    phase_label.text = "你的回合 - 请选择行动"

func _execute_selected_action(q: int, r: int) -> void:
    var action_id: String = selected_action.get("id", "")
    var success: bool = turn_ctrl.execute_action(action_id, q, r)
    if success:
        selected_action = {}
        GameState.selected_action_id = ""
        GameState.selected_hex = Vector2i(-999, -999)
        hex_map.clear_all_highlights()
        hex_map.clear_all_selected()
        hex_map.update_all_visuals()
        _refresh_resource_display()
        _rebuild_action_list(GameState.remaining_tokens)
        if GameState.remaining_tokens.is_empty():
            phase_label.text = "没有可用的签了，请结束回合"
        else:
            phase_label.text = "行动完成！"

func _start_ai_turn() -> void:
    ai_actions_queued = []
    ai_action_index = 0
    var tokens: Array = GameState.remaining_tokens.duplicate()
    while tokens.size() > 0:
        var best: Dictionary = turn_ctrl.ai_brain.decide_action()
        if best.is_empty():
            break
        var token: int = best.get("token", -1)
        var action: Dictionary = best.get("action", {})
        ai_actions_queued.append(action)
        var idx: int = tokens.find(token)
        if idx >= 0:
            tokens.remove_at(idx)
        else:
            break
    if ai_actions_queued.is_empty():
        _on_ai_done()
        return
    phase_label.text = "AI 执行行动中..."
    _process_ai_action()

func _process_ai_action() -> void:
    if ai_action_index >= ai_actions_queued.size():
        _on_ai_done()
        return
    var action: Dictionary = ai_actions_queued[ai_action_index]
    var action_id: String = action.get("id", "")
    if action_id == "build":
        var candidates: Array = []
        for key in hex_map.hex_tiles:
            var data: HexTileData = hex_map.hex_tiles[key]
            if data.owner_id == 1 and data.building < 0 and data.hex_type != 1:
                candidates.append(Vector2i(data.axial_q, data.axial_r))
        if candidates.size() > 0:
            var target: Vector2i = candidates[randi() % candidates.size()]
            var bld_type: int = randi() % 6
            var data: HexTileData = hex_map.get_hex_at(target.x, target.y)
            if data:
                data.building = bld_type
            var gold_idx: int = GameState.remaining_tokens.find(1)
            if gold_idx >= 0:
                GameState.remaining_tokens.remove_at(gold_idx)
            EventBus.token_consumed.emit(1)
            hex_map.update_all_visuals()
    elif action.get("requires_map_target", false):
        var target: Vector2i = _ai_pick_target(action)
        turn_ctrl.execute_action(action_id, target.x, target.y)
    else:
        turn_ctrl.execute_action(action_id, -1, -1)
    hex_map.update_all_visuals()
    ai_action_index += 1
    _refresh_resource_display()
    var tween: Tween = create_tween()
    tween.tween_interval(0.8)
    tween.tween_callback(_process_ai_action)

func _ai_pick_target(action: Dictionary) -> Vector2i:
    var ai_id: int = 1
    var candidates: Array = []
    for key in hex_map.hex_tiles:
        var data: HexTileData = hex_map.hex_tiles[key]
        var target_filter: String = action.get("target_filter", "")
        var q: int = data.axial_q
        var r: int = data.axial_r
        var valid: bool = false
        match target_filter:
            "adjacent_enemy":
                valid = data.owner_id == 0
            "owned":
                valid = data.owner_id == ai_id
            "owned_empty_non_capital":
                valid = data.owner_id == ai_id and data.building < 0 and data.hex_type != 1
            "owned_with_garrison":
                valid = data.owner_id == ai_id and data.garrison > 0
            _:
                valid = data.owner_id == ai_id
        if valid:
            candidates.append(Vector2i(q, r))
    if candidates.is_empty():
        for key in hex_map.hex_tiles:
            var data: HexTileData = hex_map.hex_tiles[key]
            if data.owner_id == ai_id:
                return Vector2i(data.axial_q, data.axial_r)
        return Vector2i.ZERO
    return candidates[randi() % candidates.size()]

func _on_ai_done() -> void:
    var player: PlayerData = _get_current_player()
    if player and not player.is_human:
        _on_end_turn_pressed()

func _on_end_turn_pressed() -> void:
    if not game_started:
        return
    turn_ctrl.end_turn()
    hex_map.update_all_visuals()
    _refresh_resource_display()
    hex_map.clear_all_highlights()
    hex_map.clear_all_selected()
    selected_action = {}
    GameState.selected_action_id = ""
    hex_info_popup.visible = false
    if GameState.current_phase == GameState.Phase.GAME_OVER:
        phase_label.text = "游戏结束！"
        end_turn_button.disabled = true
        return
    _refresh_resource_display()
    _do_draw_phase()

func _refresh_resource_display() -> void:
    var player: PlayerData = _get_current_player()
    if player:
        grain_label.text = "粮草: " + str(player.grain)
        silver_label.text = "银两: " + str(player.silver)
        troops_label.text = "兵力: " + str(player.troops)
        turn_label.text = "第 " + str(GameState.current_turn) + " 回合"

func _on_resources_changed(_player_id: int) -> void:
    _refresh_resource_display()

func _on_victory(player_id: int, path: int) -> void:
    var path_names: Array = [
        "黑.霸业(攻陷主城)",
        "金.富甲(垄断资源)",
        "赤.归心(主城归附)",
        "青.文治(万国来朝)",
        "紫.天命(祭天坛+玉玺)",
    ]
    var player: PlayerData = _get_player(player_id)
    var player_name: String = player.player_name if player else "?"
    phase_label.text = player_name + " 获胜！"
    draw_overlay.visible = true
    draw_label.text = player_name + " 达成胜利！"
    draw_tokens.visible = false
    var details: Label = Label.new()
    details.text = "胜利路径: " + path_names[path]
    details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    details.position = Vector2(400, 400)
    details.add_theme_font_size_override("font_size", 20)
    draw_overlay.add_child(details)
    end_turn_button.disabled = true
    GameState.current_phase = GameState.Phase.GAME_OVER

func _get_current_player() -> PlayerData:
    var idx: int = GameState.current_player_index
    if idx < GameState.players.size():
        return GameState.players[idx]
    return null

func _get_player(player_id: int) -> PlayerData:
    for p: PlayerData in GameState.players:
        if p.id == player_id:
            return p
    return null

func _token_color(token: int) -> Color:
    match token:
        0: return Color(0.45, 0.45, 0.5)
        1: return Color(0.95, 0.8, 0.25)
        2: return Color(0.9, 0.25, 0.2)
        3: return Color(0.15, 0.75, 0.8)
        4: return Color(0.65, 0.3, 0.75)
    return Color.WHITE

func _color_name_to_enum(name: String) -> int:
    match name:
        "BLACK": return 0
        "GOLD": return 1
        "RED": return 2
        "CYAN": return 3
        "PURPLE": return 4
    return -1

func _material_name_to_enum(name: String) -> int:
    match name:
        "stone": return 0
        "iron": return 1
        "wood": return 2
        "cloth": return 3
    return -1

func _cost_text(action: Dictionary) -> String:
    var parts: Array = []
    var cost: Dictionary = action.get("cost", {})
    if cost.get("grain", 0) > 0:
        parts.append("粮" + str(cost.grain))
    if cost.get("silver", 0) > 0:
        parts.append("银" + str(cost.silver))
    var mat_names: Dictionary = {"stone": "石", "iron": "铁", "wood": "木", "cloth": "布"}
    for mat_key in cost:
        if mat_key in mat_names:
            parts.append(mat_names[mat_key] + str(cost[mat_key]))
    return " ".join(parts)

func _building_name(building_type: int) -> String:
    match building_type:
        0: return "堡垒"
        1: return "资源场"
        2: return "兵营"
        3: return "学院"
        4: return "酒馆"
        5: return "工坊"
    return "未知"

func _building_cost(building_type: int) -> Dictionary:
    match building_type:
        0: return { "stone": 4, "iron": 2, "silver": 100 }
        1: return { "wood": 3, "stone": 2, "silver": 80 }
        2: return { "iron": 4, "cloth": 2, "silver": 120 }
        3: return { "wood": 4, "cloth": 3, "silver": 100 }
        4: return { "wood": 2, "cloth": 2, "silver": 60 }
        5: return { "stone": 3, "iron": 3, "silver": 90 }
    return {}

func _building_desc(building_type: int) -> String:
    match building_type:
        0: return "驻军防御 +50%"
        1: return "每2回合额外产出1枚指定色签"
        2: return "该格征兵数量 +30%"
        3: return "青令效果 +25%"
        4: return "每5回合免费招募1次"
        5: return "每回合产出2份随机材料"
    return ""
