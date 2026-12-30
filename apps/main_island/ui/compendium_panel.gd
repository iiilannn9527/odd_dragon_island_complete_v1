extends VBoxContainer
## 12-Dragon Compendium Grid with lore & 1-click "Set as Desk Buddy" sync

@onready var grid: VBoxContainer = $Scroll/DexList
var _lore_map := {}

func _ready() -> void:
    _load_lore()
    SaveManager.save_reloaded.connect(func(_d): refresh_dex())
    refresh_dex()

func _load_lore() -> void:
    var raw := FileAccess.get_file_as_string("res://config/compendium_lore.json")
    var parsed = JSON.parse_string(raw)
    if typeof(parsed) == TYPE_DICTIONARY:
        for e in parsed.get("entries", []):
            _lore_map[e["id"]] = e

func refresh_dex() -> void:
    if grid == null:
        return
    for c in grid.get_children():
        c.queue_free()

    var discovered: Array = SaveManager.state.get("discovered", [])
    var buddy_id: String = SaveManager.state.get("buddy_dragon_id", "DRG_01")

    for sp in HatchService.species_db:
        var id: String = sp["id"]
        var known := discovered.has(id)
        var row := HBoxContainer.new()
        var lbl := Label.new()
        lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        var lore_text: String = _lore_map.get(id, {}).get("lore", "")
        lbl.text = "%s [%s] %s" % [
            sp["name"] if known else "？？？",
            sp["rarity"],
            lore_text if known else ("配方提示: %s + %s" % [sp["recipe"][0], sp["recipe"][1]])
        ]
        row.add_child(lbl)
        if known:
            var btn := Button.new()
            btn.text = "⭐ 本命桌宠" if buddy_id == id else "设为桌宠"
            btn.disabled = buddy_id == id
            btn.pressed.connect(func():
                SaveManager.state["buddy_dragon_id"] = id
                SaveManager.commit_save()
                refresh_dex()
            )
            row.add_child(btn)
        grid.add_child(row)
