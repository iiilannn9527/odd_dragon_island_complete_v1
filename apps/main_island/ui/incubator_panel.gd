extends VBoxContainer
## 3-Slot Egg Incubator: live countdown, 30%-capped warm-tap, hatch & duplicate crystal conversion

signal dragon_hatched(species_id: String, is_duplicate: bool)

var _accum := 0.0
@onready var list_box: VBoxContainer = $EggList

func _ready() -> void:
    SaveManager.save_reloaded.connect(func(_d): refresh_eggs())
    refresh_eggs()

func _process(delta: float) -> void:
    _accum += delta
    if _accum >= 1.0:
        _accum -= 1.0
        var changed := false
        for egg in SaveManager.state.get("eggs", []):
            if int(egg.get("remaining_sec", 0)) > 0:
                egg["remaining_sec"] = maxi(0, int(egg["remaining_sec"]) - 1)
                changed = true
        if changed:
            refresh_eggs()

func refresh_eggs() -> void:
    if list_box == null:
        return
    for c in list_box.get_children():
        c.queue_free()

    var eggs: Array = SaveManager.state.get("eggs", [])
    if eggs.is_empty():
        var empty_lbl := Label.new()
        empty_lbl.text = "孵化巢空空如也 (0/3)，请前往【元素召唤】调和龙蛋"
        list_box.add_child(empty_lbl)
        return

    for idx in range(eggs.size()):
        var egg: Dictionary = eggs[idx]
        var row := HBoxContainer.new()
        var rem := int(egg.get("remaining_sec", 0))
        var lbl := Label.new()
        lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        lbl.text = "槽位 %d | %s | %s" % [
            idx + 1,
            egg.get("species_id", "???"),
            "✨ 可破壳！" if rem <= 0 else ("剩余 %ds" % rem)
        ]
        var btn := Button.new()
        if rem <= 0:
            btn.text = "🐣 破壳"
            btn.pressed.connect(_on_hatch.bind(idx))
        else:
            btn.text = "✋ 保温 -30s"
            btn.pressed.connect(_on_warm.bind(idx))
        row.add_child(lbl)
        row.add_child(btn)
        list_box.add_child(row)

func _on_warm(idx: int) -> void:
    var eggs: Array = SaveManager.state.get("eggs", [])
    if idx < 0 or idx >= eggs.size():
        return
    if HatchService.apply_warm_tap(eggs[idx], 30):
        SaveManager.commit_save()
        refresh_eggs()

func _on_hatch(idx: int) -> void:
    var eggs: Array = SaveManager.state.get("eggs", [])
    if idx < 0 or idx >= eggs.size():
        return
    var egg: Dictionary = eggs.pop_at(idx)
    var sp_id: String = egg.get("species_id", "DRG_01")
    var discovered: Array = SaveManager.state.get("discovered", [])
    var is_dup := discovered.has(sp_id)
    if is_dup:
        SaveManager.state["consumable_ledger"].append({
            "type": "duplicate_crystal", "species_id": sp_id, "delta_crystals": 1,
            "utc": int(Time.get_unix_time_from_system())
        })
    else:
        discovered.append(sp_id)
        SaveManager.state["discovered"] = discovered
    SaveManager.commit_save()
    dragon_hatched.emit(sp_id, is_dup)
    refresh_eggs()
