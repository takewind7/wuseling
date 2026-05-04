extends Area2D
class_name HexCell

var axial_q: int = 0
var axial_r: int = 0
var is_highlighted: bool = false
var highlight_color: Color = Color.WHITE
var is_selected: bool = false
var hex_data: HexTileData = null

signal hex_clicked(q: int, r: int)

const HEX_RADIUS := 46.0

func _ready() -> void:
    _update_polygon()
    input_event.connect(_on_input_event)
    mouse_entered.connect(_on_mouse_entered)
    mouse_exited.connect(_on_mouse_exited)
    queue_redraw()

func _update_polygon() -> void:
    var points: PackedVector2Array = _hex_corners(HEX_RADIUS)
    var col: CollisionPolygon2D = CollisionPolygon2D.new()
    col.polygon = points
    col.position = Vector2.ZERO
    for child in get_children():
        if child is CollisionPolygon2D or child is CollisionShape2D:
            child.queue_free()
    add_child(col)

func _hex_corners(radius: float) -> PackedVector2Array:
    var points: PackedVector2Array = PackedVector2Array()
    for i: int in range(6):
        var angle_deg: float = 60.0 * i - 30.0
        var angle_rad: float = deg_to_rad(angle_deg)
        points.append(Vector2(radius * cos(angle_rad), radius * sin(angle_rad)))
    return points

func _draw() -> void:
    var points: PackedVector2Array = _hex_corners(HEX_RADIUS)
    var outline: PackedVector2Array = points + PackedVector2Array([points[0]])

    var fill_color: Color
    if hex_data:
        match hex_data.hex_type:
            3:
                fill_color = Color(0.5, 0.4, 0.15, 1.0)
            2:
                match hex_data.owner_id:
                    0: fill_color = Color(0.1, 0.25, 0.6, 1.0)
                    1: fill_color = Color(0.55, 0.15, 0.1, 1.0)
                    _: fill_color = Color(0.35, 0.3, 0.15, 1.0)
            1:
                match hex_data.owner_id:
                    1: fill_color = Color(0.55, 0.18, 0.12, 1.0)
                    _: fill_color = Color(0.12, 0.28, 0.55, 1.0)
            _:
                match hex_data.owner_id:
                    0: fill_color = Color(0.15, 0.22, 0.42, 1.0)
                    1: fill_color = Color(0.42, 0.15, 0.12, 1.0)
                    _: fill_color = Color(0.25, 0.25, 0.28, 1.0)
    else:
        fill_color = Color(0.25, 0.25, 0.28, 1.0)

    if is_selected:
        fill_color = Color(0.3, 0.1, 0.55, 1.0)

    draw_polygon(points, [fill_color])

    if is_highlighted:
        draw_polyline(outline, highlight_color, 4.0)
        var inner_points: PackedVector2Array = _hex_corners(HEX_RADIUS - 4)
        var inner_outline: PackedVector2Array = inner_points + PackedVector2Array([inner_points[0]])
        draw_polyline(inner_outline, Color(1.0, 1.0, 0.6, 0.8), 2.0)
    else:
        var outline_color: Color = Color(0.45, 0.45, 0.5, 1.0)
        if hex_data:
            if hex_data.hex_type == 3:
                outline_color = Color(0.95, 0.85, 0.2, 1.0)
            elif hex_data.hex_type == 2:
                outline_color = Color(0.9, 0.75, 0.15, 1.0)
        draw_polyline(outline, outline_color, 1.5)

    if is_selected:
        var sel_points: PackedVector2Array = _hex_corners(HEX_RADIUS - 6)
        var sel_outline: PackedVector2Array = sel_points + PackedVector2Array([sel_points[0]])
        var sel_col: Color = Color(1.0, 0.25, 0.7, 1.0) if not is_highlighted else Color(1.0, 0.8, 1.0, 1.0)
        draw_polyline(sel_outline, sel_col, 4.0)

    if hex_data and hex_data.building >= 0:
        var bld_name: String = _building_char(hex_data.building)
        draw_string(ThemeDB.fallback_font, Vector2(-12, 18), bld_name,
            HORIZONTAL_ALIGNMENT_CENTER, 32, 14, Color(1.0, 0.95, 0.3, 1.0))

    if hex_data and hex_data.has_farm:
        draw_string(ThemeDB.fallback_font, Vector2(6, -8), "田",
            HORIZONTAL_ALIGNMENT_CENTER, 24, 10, Color(0.3, 0.9, 0.3, 1.0))

    if hex_data and hex_data.garrison > 0:
        draw_string(ThemeDB.fallback_font, Vector2(0, 2), str(hex_data.garrison),
            HORIZONTAL_ALIGNMENT_CENTER, 14, 11, Color.WHITE)

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        hex_clicked.emit(axial_q, axial_r)

func _on_mouse_entered() -> void:
    if is_selected:
        modulate = Color(1.3, 1.1, 1.6, 1.0)
    elif is_highlighted:
        modulate = Color(0.4, 3.0, 0.4, 1.0)
    else:
        modulate = Color(1.3, 1.3, 1.3, 1.0)

func _on_mouse_exited() -> void:
    if is_selected:
        modulate = Color(1.0, 1.0, 1.0, 1.0)
    elif is_highlighted:
        modulate = Color(0.3, 2.5, 0.3, 1.0)
    else:
        modulate = Color(1.0, 1.0, 1.0, 1.0)

func set_highlight(color: Color) -> void:
    is_highlighted = true
    highlight_color = color
    modulate = Color(0.3, 2.5, 0.3, 1.0)
    queue_redraw()

func clear_highlight() -> void:
    is_highlighted = false
    modulate = Color(1.0, 1.0, 1.0, 1.0)
    queue_redraw()

func set_selected() -> void:
    is_selected = true
    modulate = Color(1.0, 1.0, 1.0, 1.0)
    queue_redraw()

func clear_selected() -> void:
    is_selected = false
    if is_highlighted:
        modulate = Color(0.3, 2.5, 0.3, 1.0)
    else:
        modulate = Color(1.0, 1.0, 1.0, 1.0)
    queue_redraw()

func update_visual(data: HexTileData) -> void:
    hex_data = data
    queue_redraw()

func _building_char(building_type: int) -> String:
    match building_type:
        0: return "+"
        1: return "签"
        2: return "兵"
        3: return "学"
        4: return "酒"
        5: return "工"
    return "?"
