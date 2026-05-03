class_name PlayerData
extends Resource

var id: int = -1
var player_name: String = ""
var character_role: int = 0    # CharacterRole enum
var is_human: bool = true

# Core resources
var grain: int = 5000
var silver: int = 3000
var troops: int = 2000

# Materials inventory
var materials: Dictionary = {
    0: 20,  # STONE
    1: 20,  # IRON
    2: 20,  # WOOD
    3: 20,  # CLOTH
}

# Attributes (10 initial points to distribute)
var physique: int = 3    # affects troop cap
var wisdom: int = 3      # affects culture output
var agility: int = 4     # affects crit rate

# Skill cooldown
var skill_cooldown: int = 0

# Held items
var held_token: int = -1            # TokenColor enum, -1 = none
var has_jade_seal: bool = false
var jade_seal_progress: int = 0     # consecutive turns on altar
var wonder_progress: int = 0        # 0~5
var wonder_pause: int = 0           # accumulated pause turns

# Personnel
var generals: Array = []   # Array[CharacterData]
var scholars: Array = []   # Array[CharacterData]

# Techs unlocked
var techs: Array = []

# Building tracking (for gold victory)
var built_workshops_on_resources: int = 0

# Capital hex coords
var capital_hex: Vector2i = Vector2i.ZERO

# Controlled resource hex count
var resource_hex_count: int = 0

# Victory progress (0~100)
var victory_progress: Dictionary = {
    0: 0,  # BLACK·Dominance
    1: 0,  # GOLD·Wealth
    2: 0,  # RED·Allegiance
    3: 0,  # CYAN·Culture
    4: 0,  # PURPLE·Mandate
}

func can_afford(cost: Dictionary) -> bool:
    if cost.get("grain", 0) > grain:
        return false
    if cost.get("silver", 0) > silver:
        return false
    if cost.get("troops", 0) > troops:
        return false
    return true

func spend(cost: Dictionary) -> void:
    grain -= cost.get("grain", 0)
    silver -= cost.get("silver", 0)
    troops -= cost.get("troops", 0)

func add_material(mat_type: int, amount: int) -> void:
    materials[mat_type] = materials.get(mat_type, 0) + amount

func has_materials(req: Dictionary) -> bool:
    for mat in req:
        if materials.get(int(mat), 0) < req[mat]:
            return false
    return true

func spend_materials(req: Dictionary) -> void:
    for mat in req:
        materials[int(mat)] = materials.get(int(mat), 0) - req[mat]
