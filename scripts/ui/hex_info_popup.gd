extends PanelContainer
class_name HexInfoPopup

@onready var name_label: Label = null
@onready var detail_label: Label = null

func show_for_hex(data: HexTileData) -> void:
    var type_name: String = _hex_type_name(data.hex_type)
    var owner_name: String = "中立"
    if data.owner_id >= 0 and data.owner_id < GameState.players.size():
        owner_name = GameState.players[data.owner_id].player_name

    name_label.text = type_name + " [" + owner_name + "]"
    var details: String = ""
    details += "驻军: " + str(data.garrison) + "\n"
    details += "耐久: " + str(data.durability) + "\n"
    if data.hex_type == 1:  # CAPITAL
        var tier: int = data.get_loyalty_tier()
        var tier_text: String = ["稳定", "动摇", "危险"][tier]
        details += "忠诚度: " + tier_text + "\n"
    if data.has_farm:
        details += "屯田: +" + str(data.farm_bonus) + "粮草/回合\n"
    if data.building >= 0:
        details += "建筑: " + _building_name(data.building) + "\n"
    if data.training_bonus > 0:
        details += "练兵: +" + str(int(data.training_bonus * 100)) + "%\n"
    if data.has_jade_seal:
        details += "玉玺在此\n"

    detail_label.text = details
    visible = true

func hide_popup() -> void:
    visible = false

func _hex_type_name(hex_type: int) -> String:
    match hex_type:
        0: return "普通格"
        1: return "主城"
        2: return "资源点"
        3: return "祭天坛"
    return ""

func _building_name(building_type: int) -> String:
    match building_type:
        0: return "堡垒"
        1: return "资源场"
        2: return "兵营"
        3: return "学院"
        4: return "酒馆"
        5: return "工坊"
    return "未知"
