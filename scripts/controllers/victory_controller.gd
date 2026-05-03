extends RefCounted
class_name VictoryController

var hex_map: HexMapManager

func _init(p_hex_map: HexMapManager) -> void:
    hex_map = p_hex_map

func check_all(player: PlayerData) -> void:
    check_black_victory(player)
    check_gold_victory(player)
    check_red_victory(player)
    check_cyan_victory(player)
    check_purple_victory(player)

# Black - Dominance: capture enemy capital
func check_black_victory(player: PlayerData) -> void:
    for p: PlayerData in GameState.players:
        if p.id == player.id:
            continue
        var enemy_capital: HexTileData = hex_map.get_hex_at(p.capital_hex.x, p.capital_hex.y)
        if enemy_capital and enemy_capital.owner_id == player.id:
            if enemy_capital.garrison <= 0 and enemy_capital.durability <= 0:
                EventBus.victory_achieved.emit(player.id, 0)  # DOMINANCE
                return

    var progress: int = 0
    for p: PlayerData in GameState.players:
        if p.id == player.id:
            continue
        var enemy_capital: HexTileData = hex_map.get_hex_at(p.capital_hex.x, p.capital_hex.y)
        if enemy_capital:
            progress = maxi(progress, int((200.0 - enemy_capital.durability) / 200.0 * 100))
    player.victory_progress[0] = progress

# Gold - Wealth: control resource points
func check_gold_victory(player: PlayerData) -> void:
    var controlled: int = 0
    for rp: Vector2i in hex_map.resource_hexes:
        var data: HexTileData = hex_map.get_hex_at(rp.x, rp.y)
        if data and data.owner_id == player.id:
            controlled += 1
    var required: int = 6  # 2-player game
    player.resource_hex_count = controlled
    player.victory_progress[1] = int(float(controlled) / required * 100)
    if controlled >= required:
        EventBus.victory_achieved.emit(player.id, 1)  # WEALTH

# Red - Allegiance: enemy capital loyalty reaches 0
func check_red_victory(player: PlayerData) -> void:
    for p: PlayerData in GameState.players:
        if p.id == player.id:
            continue
        var enemy_capital: HexTileData = hex_map.get_hex_at(p.capital_hex.x, p.capital_hex.y)
        if enemy_capital and enemy_capital.loyalty <= 0:
            EventBus.victory_achieved.emit(player.id, 2)  # ALLEGIANCE
            return

    var progress: int = 0
    for p: PlayerData in GameState.players:
        if p.id == player.id:
            continue
        var enemy_capital: HexTileData = hex_map.get_hex_at(p.capital_hex.x, p.capital_hex.y)
        if enemy_capital:
            progress = maxi(progress, 100 - enemy_capital.loyalty)
    player.victory_progress[2] = progress

# Cyan - Culture: complete wonder (5 turns)
func check_cyan_victory(player: PlayerData) -> void:
    player.victory_progress[3] = int(player.wonder_progress / 5.0 * 100)
    if player.wonder_progress >= 5:
        EventBus.victory_achieved.emit(player.id, 3)  # CULTURE

# Purple - Mandate: hold jade seal on altar for 3 turns
func check_purple_victory(player: PlayerData) -> void:
    var seal_data: HexTileData = hex_map.get_hex_at(GameState.jade_seal_hex.x, GameState.jade_seal_hex.y)
    var is_on_altar: bool = (GameState.jade_seal_hex == hex_map.altar_hex)
    var player_holds_seal: bool = seal_data and seal_data.owner_id == player.id
    var has_garrison: bool = seal_data and seal_data.garrison > 0

    if is_on_altar and player_holds_seal and has_garrison:
        player.jade_seal_progress += 1
    else:
        player.jade_seal_progress = 0

    player.victory_progress[4] = int(player.jade_seal_progress / 3.0 * 100)
    if player.jade_seal_progress >= 3:
        EventBus.victory_achieved.emit(player.id, 4)  # MANDATE

func check_culture_victory(player: PlayerData) -> void:
    if player.wonder_progress >= 5:
        EventBus.victory_achieved.emit(player.id, 3)

func add_culture_progress(player: PlayerData, amount: int) -> void:
    var academy_bonus: float = 1.0
    for key in hex_map.hex_tiles:
        var data: HexTileData = hex_map.hex_tiles[key]
        if data.owner_id == player.id and data.building == 3:  # ACADEMY
            academy_bonus = 1.25
            break
    player.victory_progress[3] = mini(player.victory_progress[3] + int(amount * academy_bonus), 100)

func add_mandate_progress(player: PlayerData, amount: int) -> void:
    player.victory_progress[4] = clampi(player.victory_progress[4] + amount, 0, 100)
