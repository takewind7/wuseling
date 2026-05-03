class_name CharacterData
extends Resource

var id: int = -1
var char_name: String = ""
var char_type: int = 0  # 0=general(武将), 1=scholar(文臣), 2=advisor(文士)
var combat_bonus: float = 0.0     # general: +0.15 per general
var economy_bonus: float = 0.0    # scholar: +0.10 economy
var culture_bonus: float = 0.0    # advisor: +3 culture per turn
var hire_cost: int = 0
var is_free: bool = false

static func create_general(p_name: String) -> CharacterData:
    var c: CharacterData = CharacterData.new()
    c.char_name = p_name
    c.char_type = 0
    c.combat_bonus = 0.15
    c.hire_cost = 150
    return c

static func create_scholar(p_name: String) -> CharacterData:
    var c: CharacterData = CharacterData.new()
    c.char_name = p_name
    c.char_type = 1
    c.economy_bonus = 0.10
    c.hire_cost = 100
    return c

static func create_advisor(p_name: String) -> CharacterData:
    var c: CharacterData = CharacterData.new()
    c.char_name = p_name
    c.char_type = 2
    c.culture_bonus = 3.0
    c.hire_cost = 100
    return c
