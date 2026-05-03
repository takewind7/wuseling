extends Control
class_name TokenDrawOverlay

signal draw_completed(tokens: Array)

@onready var animation_player: AnimationPlayer = null
var tokens: Array = []

func play_draw_sequence(p_tokens: Array) -> void:
    tokens = p_tokens
    visible = true
    var tween: Tween = create_tween()
    tween.tween_interval(1.5)
    tween.tween_callback(_on_complete)

func _on_complete() -> void:
    visible = false
    draw_completed.emit(tokens)
