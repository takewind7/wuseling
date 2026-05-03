class_name HexTileData
extends Resource

# Axial coordinates
var axial_q: int = 0
var axial_r: int = 0

# Ownership
var owner_id: int = -1       # -1 = neutral
var hex_type: int = 0         # HexType enum

# Garrison
var garrison: int = 0
var training_bonus: float = 0.0  # 0.0 ~ 0.25

# Building
var building: int = -1        # BuildingType enum, -1 = none

# Loyalty (only meaningful for capital)
var loyalty: int = 100        # 0~100

# Durability (capital / fortress)
var durability: int = 0       # capital initial 200, fortress 100

# Farm
var has_farm: bool = false
var farm_bonus: int = 0

# Road connections (for supply discount)
var road_connections: Array = []  # Array[Vector2i] of connected hex coords

# Jade seal
var has_jade_seal: bool = false

func get_key() -> String:
    return str(axial_q) + "," + str(axial_r)

static func make_key(q: int, r: int) -> String:
    return str(q) + "," + str(r)

func get_loyalty_tier() -> int:
    if loyalty >= 60:
        return 0  # STABLE
    elif loyalty >= 30:
        return 1  # SHAKY
    return 2  # DANGER
