extends Node

const SAVE_PATH := "user://savegame.json"

func save_game(state: Dictionary) -> void:
    var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file:
        file.store_string(JSON.stringify(state, "\t"))
        file.close()

func load_game() -> Dictionary:
    if not FileAccess.file_exists(SAVE_PATH):
        return {}
    var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
    if not file:
        return {}
    var text: String = file.get_as_text()
    file.close()
    var json: JSON = JSON.new()
    var err: int = json.parse(text)
    if err != OK:
        return {}
    return json.data

func has_save() -> bool:
    return FileAccess.file_exists(SAVE_PATH)

func delete_save() -> void:
    if FileAccess.file_exists(SAVE_PATH):
        DirAccess.remove_absolute(SAVE_PATH)

func load_json_config(path: String) -> Variant:
    var file: FileAccess = FileAccess.open(path, FileAccess.READ)
    if not file:
        return {}
    var text: String = file.get_as_text()
    file.close()
    var json: JSON = JSON.new()
    var err: int = json.parse(text)
    if err != OK:
        return {}
    return json.data
