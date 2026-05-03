# TokenColor
enum TokenColor {
	BLACK,   # 黑·兵祸
	GOLD,    # 金·建造
	RED,     # 赤·人心
	CYAN,    # 青·文化
	PURPLE   # 紫·天命
}

# BuildingType
enum BuildingType {
	FORTRESS,    # 堡垒
	RESOURCE,    # 资源场
	BARRACKS,    # 兵营
	ACADEMY,     # 学院
	TAVERN,      # 酒馆
	WORKSHOP     # 工坊
}

# Material
enum Material {
	STONE,   # 石材
	IRON,    # 铁材
	WOOD,    # 木材
	CLOTH    # 布料
}

# HexType
enum HexType {
	NORMAL,       # 普通格
	CAPITAL,      # 主城格
	RESOURCE,     # 资源点
	ALTAR         # 祭天坛
}

# LoyaltyTier
enum LoyaltyTier {
	STABLE,     # 稳定 >= 60
	SHAKY,      # 动摇 30~59
	DANGER      # 危险 < 30
}

# CharacterRole
enum CharacterRole {
	ADAPTABLE,   # 变通者
	STRATEGIST,  # 谋定者
	RESERVER     # 蓄势者
}

# ActionCategory
enum ActionCategory {
	AVAILABLE_ALL,  # 全部可用行动
	BLACK_MILITARY, # 黑·兵祸
	GOLD_BUILD,     # 金·建造
	RED_PEOPLE,     # 赤·人心
	CYAN_CULTURE,   # 青·文化
	PURPLE_MANDATE  # 紫·天命
}

# VictoryPath
enum VictoryPath {
	DOMINANCE,  # 黑·霸业
	WEALTH,     # 金·富甲
	ALLEGIANCE, # 赤·归心
	CULTURE,    # 青·文治
	MANDATE     # 紫·天命
}
