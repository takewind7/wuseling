extends Node
class_name TerritorySpread

const SPREAD_INTERVAL := 3    # every 3 turns
const CORE_RADIUS := 1        # capital + ring 1 = core territory (7 hexes)

var hex_manager: HexMapManager

func _init(p_manager: HexMapManager) -> void:
    hex_manager = p_manager

func process_spread(turn: int) -> void:
    if turn % SPREAD_INTERVAL != 0:
        return

    var player_cores: Dictionary = {}  # { player_id: [HexTileData] }

    for key in hex_manager.hex_tiles:
        var data: HexTileData = hex_manager.hex_tiles[key]
        if data.owner_id >= 0:
            if _is_core(data):
                if not player_cores.has(data.owner_id):
                    player_cores[data.owner_id] = []
                player_cores[data.owner_id].append(data)

    for player_id in player_cores:
        for data in player_cores[player_id]:
            _try_spread_to_neighbors(data, player_id)

func _try_spread_to_neighbors(data: HexTileData, player_id: int) -> void:
    var neighbors: Array[Vector2i] = HexMapManager.get_neighbors(data.axial_q, data.axial_r)
    for nq: Vector2i in neighbors:
        var neighbor: HexTileData = hex_manager.get_hex_at(nq.x, nq.y)
        if neighbor and neighbor.owner_id == -1:
            if neighbor.hex_type == 0:  # NORMAL only
                neighbor.owner_id = player_id

func check_edge_decay() -> void:
    # Core hexes (within CORE_RADIUS of capital) never decay.
    # Non-core hexes without garrison decay to neutral.
    for key in hex_manager.hex_tiles:
        var data: HexTileData = hex_manager.hex_tiles[key]
        if data.owner_id >= 0:
            if not _is_core(data) and data.garrison == 0:
                data.owner_id = -1

func _is_core(data: HexTileData) -> bool:
    if data.owner_id < 0 or data.owner_id >= GameState.players.size():
        return false
    var capital: Vector2i = GameState.players[data.owner_id].capital_hex
    var dq: int = abs(data.axial_q - capital.x)
    var dr: int = abs(data.axial_r - capital.y)
    var ds: int = abs((-data.axial_q - data.axial_r) - (-capital.x - capital.y))
    var dist: int = maxi(maxi(dq, dr), ds)
    return dist <= CORE_RADIUS
