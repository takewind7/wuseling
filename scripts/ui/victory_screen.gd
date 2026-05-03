extends Control
class_name VictoryScreen

@onready var victory_label: Label = null
@onready var path_description_label: Label = null
@onready var restart_button: Button = null

signal restart_requested()

func _ready() -> void:
    visible = false
    EventBus.victory_achieved.connect(_on_victory)
    if restart_button:
        restart_button.pressed.connect(_on_restart)

func _on_victory(player_id: int, path: int) -> void:
    var player: PlayerData = _get_player(player_id)
    var player_name: String = player.player_name if player else "未知"
    victory_label.text = player_name + " 获胜！"
    path_description_label.text = "胜利路径: " + _path_name(path)
    visible = true
    GameState.current_phase = GameState.Phase.GAME_OVER

func _path_name(path: int) -> String:
    match path:
        0: return "黑·霸业（攻陷主城）"
        1: return "金·富甲（垄断资源）"
        2: return "赤·归心（主城归附）"
        3: return "青·文治（万国来朝）"
        4: return "紫·天命（祭天坛+玉玺）"
    return ""

func _on_restart() -> void:
    restart_requested.emit()

func _get_player(player_id: int) -> PlayerData:
    for p: PlayerData in GameState.players:
        if p.id == player_id:
            return p
    return null
