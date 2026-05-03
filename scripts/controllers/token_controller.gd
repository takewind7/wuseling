extends RefCounted
class_name TokenController

const TOKEN_POOL: Array = [0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 4, 4, 4, 4, 4]
# Equal distribution: 5 of each color

func draw_tokens(player: PlayerData) -> Array:
    var tokens: Array = []

    if player.character_role == 2 and player.held_token >= 0:  # RESERVER
        tokens.append(player.held_token)
        player.held_token = -1

    while tokens.size() < 3:
        var pool: Array = _get_pool_for_player(player)
        tokens.append(pool[randi() % pool.size()])

    return tokens

func exchange_token(old_color: int, player: PlayerData) -> int:
    match player.character_role:
        0:  # ADAPTABLE: random exchange
            var pool: Array = _get_pool_for_player(player)
            return pool[randi() % pool.size()]
        1:  # STRATEGIST: specify color (handled by caller)
            if player.skill_cooldown <= 0:
                player.skill_cooldown = 2
                return -2  # signal: caller picks color
    return -1

func _get_pool_for_player(_player: PlayerData) -> Array:
    return TOKEN_POOL
