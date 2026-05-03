class_name BuildingData
extends Resource

var type: int = -1          # BuildingType enum
var owner_id: int = -1
var hex_coords: Vector2i = Vector2i.ZERO
var built_turn: int = 0

# Static config lookup
static func get_cost(building_type: int) -> Dictionary:
    match building_type:
        0:  return { "stone": 4, "iron": 2, "silver": 100 }   # FORTRESS
        1:  return { "wood": 3, "stone": 2, "silver": 80 }     # RESOURCE
        2:  return { "iron": 4, "cloth": 2, "silver": 120 }    # BARRACKS
        3:  return { "wood": 4, "cloth": 3, "silver": 100 }    # ACADEMY
        4:  return { "wood": 2, "cloth": 2, "silver": 60 }     # TAVERN
        5:  return { "stone": 3, "iron": 3, "silver": 90 }     # WORKSHOP
    return {}

static func get_name(building_type: int) -> String:
    match building_type:
        0:  return "堡垒"
        1:  return "资源场"
        2:  return "兵营"
        3:  return "学院"
        4:  return "酒馆"
        5:  return "工坊"
    return "未知"

static func get_effect_description(building_type: int) -> String:
    match building_type:
        0:  return "驻军防御 +50%"
        1:  return "每2回合额外产出1枚指定色签"
        2:  return "该格征兵数量 +30%"
        3:  return "青令效果 +25%"
        4:  return "每5回合免费招募1次"
        5:  return "每回合产出2份随机材料"
    return ""
