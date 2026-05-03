extends Node2D
class_name HexMapManager

const HEX_SIZE := 44.0
const RING_COUNT := 5

signal hex_clicked(q: int, r: int)

var hex_tiles: Dictionary = {}
var hex_cells: Dictionary = {}
var resource_hexes: Array = []
var altar_hex: Vector2i = Vector2i(0, 0)

var _dragging: bool = false
var _drag_start: Vector2 = Vector2.ZERO
var _drag_pos_start: Vector2 = Vector2.ZERO
var _drag_threshold: float = 5.0
var _zoom: float = 1.0
var _min_zoom: float = 0.4
var _max_zoom: float = 2.0

func _ready() -> void:
    generate_map()

func _is_mouse_in_map(event_position: Vector2) -> bool:
    var parent_rect: Rect2
    var p: Node = get_parent()
    if p is Control:
        parent_rect = (p as Control).get_global_rect()
    else:
        parent_rect = Rect2(340, 48, 940, 672)
    return parent_rect.has_point(event_position)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_WHEEL_UP:
            if _is_mouse_in_map(event.position):
                _zoom = minf(_zoom * 1.15, _max_zoom)
                scale = Vector2(_zoom, _zoom)
                get_viewport().set_input_as_handled()
        elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            if _is_mouse_in_map(event.position):
                _zoom = maxf(_zoom / 1.15, _min_zoom)
                scale = Vector2(_zoom, _zoom)
                get_viewport().set_input_as_handled()
        elif event.button_index == MOUSE_BUTTON_LEFT:
            if event.pressed:
                _drag_start = event.position
                _drag_pos_start = position
            else:
                _dragging = false

    if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        var delta: Vector2 = event.position - _drag_start
        if delta.length() > _drag_threshold:
            if not _dragging:
                _dragging = true
            position = _drag_pos_start + delta

func reset_view() -> void:
    position = Vector2(470, 336)
    _zoom = 1.0
    scale = Vector2(1.0, 1.0)

func generate_map() -> void:
    for q: int in range(-RING_COUNT, RING_COUNT + 1):
        for r: int in range(-RING_COUNT, RING_COUNT + 1):
            var s: int = -q - r
            if abs(s) <= RING_COUNT:
                _create_hex(q, r)
    _place_special_hexes()

func _create_hex(q: int, r: int) -> void:
    var data: HexTileData = HexTileData.new()
    data.axial_q = q
    data.axial_r = r
    data.hex_type = 0
    var key: String = HexTileData.make_key(q, r)
    hex_tiles[key] = data
    var cell: HexCell = preload("res://scripts/map/hex_cell.gd").new()
    cell.axial_q = q
    cell.axial_r = r
    cell.position = axial_to_pixel(q, r)
    cell.hex_clicked.connect(_on_hex_clicked)
    cell.update_visual(data)
    add_child(cell)
    hex_cells[key] = cell

func _place_special_hexes() -> void:
    var altar_key: String = HexTileData.make_key(0, 0)
    if hex_tiles.has(altar_key):
        hex_tiles[altar_key].hex_type = 3
        altar_hex = Vector2i(0, 0)
    var resource_positions: Array = [
        Vector2i(3, -2), Vector2i(-3, 2),
        Vector2i(2, -3), Vector2i(-2, 3),
        Vector2i(4, -1), Vector2i(-4, 1),
        Vector2i(1, -4), Vector2i(-1, 4),
    ]
    for pos: Vector2i in resource_positions:
        var key: String = HexTileData.make_key(pos.x, pos.y)
        if hex_tiles.has(key):
            hex_tiles[key].hex_type = 2
            resource_hexes.append(pos)

func _on_hex_clicked(q: int, r: int) -> void:
    if not _dragging:
        hex_clicked.emit(q, r)

static func axial_to_pixel(q: int, r: int) -> Vector2:
    var x: float = HEX_SIZE * (sqrt(3.0) * q + sqrt(3.0) / 2.0 * r)
    var y: float = HEX_SIZE * (1.5 * r)
    return Vector2(x, y)

static func pixel_to_axial(pos: Vector2) -> Vector2i:
    var q: float = (sqrt(3.0) / 3.0 * pos.x - 1.0 / 3.0 * pos.y) / HEX_SIZE
    var r: float = (2.0 / 3.0 * pos.y) / HEX_SIZE
    return _axial_round(q, r)

static func _axial_round(q: float, r: float) -> Vector2i:
    var s: float = -q - r
    var rq: int = roundi(q)
    var rr: int = roundi(r)
    var rs: int = roundi(s)
    var dq: float = abs(float(rq) - q)
    var dr: float = abs(float(rr) - r)
    var ds: float = abs(float(rs) - s)
    if dq > dr and dq > ds:
        rq = -rr - rs
    elif dr > ds:
        rr = -rq - rs
    return Vector2i(rq, rr)

static func get_neighbors(q: int, r: int) -> Array[Vector2i]:
    var dirs: Array[Vector2i] = [
        Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
        Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
    ]
    var result: Array[Vector2i] = []
    for d: Vector2i in dirs:
        result.append(Vector2i(q + d.x, r + d.y))
    return result

func get_hex_at(q: int, r: int) -> HexTileData:
    var key: String = HexTileData.make_key(q, r)
    return hex_tiles.get(key, null)

func get_cell_at(q: int, r: int) -> Node2D:
    var key: String = HexTileData.make_key(q, r)
    return hex_cells.get(key, null)

func set_hex_owner(q: int, r: int, owner_id: int) -> void:
    var data: HexTileData = get_hex_at(q, r)
    if data:
        data.owner_id = owner_id

func set_hex_highlight(q: int, r: int, color: Color) -> void:
    var cell: Node2D = get_cell_at(q, r)
    if cell and cell.has_method("set_highlight"):
        cell.set_highlight(color)

func clear_all_highlights() -> void:
    for cell in hex_cells.values():
        if cell.has_method("clear_highlight"):
            cell.clear_highlight()

func set_hex_selected(q: int, r: int) -> void:
    var cell: Node2D = get_cell_at(q, r)
    if cell and cell.has_method("set_selected"):
        cell.set_selected()

func clear_all_selected() -> void:
    for cell in hex_cells.values():
        if cell.has_method("clear_selected"):
            cell.clear_selected()

func update_all_visuals() -> void:
    for cell in hex_cells.values():
        var data: HexTileData = get_hex_at(cell.axial_q, cell.axial_r)
        if data and cell.has_method("update_visual"):
            cell.update_visual(data)
