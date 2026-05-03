extends Node

# Turn flow
signal turn_started(turn: int, player_id: int)
signal tokens_drawn(tokens: Array)
signal token_consumed(color: int)
signal action_executed(action_id: String)
signal turn_ended(player_id: int)

# Map interaction
signal hex_clicked(q: int, r: int)
signal hex_highlight_request(coords: Array, highlight_color: Color)
signal hex_highlight_clear()

# Battle
signal battle_started(attacker: int, defender: int)
signal battle_ended(winner: int, hex_q: int, hex_r: int)

# Victory
signal victory_check()
signal victory_achieved(player_id: int, path: int)

# Resource change (for UI animation)
signal resources_changed(player_id: int)
signal progress_changed(player_id: int, path: int, value: float)
