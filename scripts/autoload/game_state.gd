extends Node

var players: Array = []              # Array[PlayerData]
var current_player_index: int = 0
var current_turn: int = 0
var hex_tiles: Dictionary = {}       # { "q,r": HexTileData }

# Current turn tokens
var drawn_tokens: Array = []         # Array[TokenColor]
var remaining_tokens: Array = []     # Array[TokenColor]
var selected_token_index: int = -1

# Map special hexes
var resource_hexes: Array = []       # Array[Vector2i]
var altar_hex: Vector2i = Vector2i(0, 0)
var jade_seal_hex: Vector2i = Vector2i.ZERO

# Current selection
var selected_action_id: String = ""
var selected_hex: Vector2i = Vector2i(-999, -999)

# Phase
enum Phase { DRAW, ACTION, SETTLEMENT, GAME_OVER }
var current_phase: int = Phase.DRAW
