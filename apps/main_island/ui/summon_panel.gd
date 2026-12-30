extends VBoxContainer
## 5-Essence Summoning Altar with live recipe preview & 20-pull pity counter

signal egg_summoned(egg: Dictionary)

const ESSENCE_LABELS := {
    "forest": "🌿 林", "water": "💧 水", "light": "✨ 光", "rock": "🪨 岩", "wind": "🍃 风"
}

var selected_slots: Array[String] = ["", ""]
var essences := {"forest": 4, "water": 3, "light": 3, "rock": 3, "wind": 3}

@onready var lbl_slots: Label = $SlotsLabel
@onready var lbl_preview: Label = $PreviewLabel
@onready var lbl_pity: Label = $PityLabel
@onready var btn_summon: Button = $BtnSummon

func _ready() -> void:
    _refresh_ui()

func select_essence(ess_id: String) -> void:
    if essences.get(ess_id, 0) <= 0:
        return
    if selected_slots[0] == "":
        selected_slots[0] = ess_id
    elif selected_slots[1] == "":
        selected_slots[1] = ess_id
    else:
        selected_slots[0] = selected_slots[1]
        selected_slots[1] = ess_id
    _refresh_ui()

func clear_slots() -> void:
    selected_slots = ["", ""]
    _refresh_ui()

func _refresh_ui() -> void:
    var s0: String = String(ESSENCE_LABELS.get(selected_slots[0], "[空]"))
    var s1: String = String(ESSENCE_LABELS.get(selected_slots[1], "[空]"))
    if lbl_slots:
        lbl_slots.text = "召唤阵：%s + %s" % [s0, s1]
    var pity := int(SaveManager.state.get("pity_counter", 0))
    if lbl_pity:
        lbl_pity.text = "同源结晶保底进度：%d / 20" % pity

    var ready := selected_slots[0] != "" and selected_slots[1] != ""
    if btn_summon:
        btn_summon.disabled = not ready
    if lbl_preview:
        if not ready:
            lbl_preview.text = "配方感应：请先选择 2 份生态精华"
        else:
            var match_sp := _find_exact_recipe(selected_slots[0], selected_slots[1])
            if match_sp.is_empty():
                lbl_preview.text = "配方感应：该组合为 P2 预留配方，将随机召唤常见奇异龙"
            else:
                var disc: Array = SaveManager.state.get("discovered", [])
                var known: bool = disc.has(match_sp["id"])
                lbl_preview.text = "配方感应：%s" % (match_sp["name"] if known else "❓ 未收录神秘奇异龙")

func _find_exact_recipe(e1: String, e2: String) -> Dictionary:
    for sp in HatchService.species_db:
        var r: Array = sp.get("recipe", [])
        if (r[0] == e1 and r[1] == e2) or (r[0] == e2 and r[1] == e1):
            return sp
    return {}

func on_summon_pressed() -> void:
    var e1 := selected_slots[0]
    var e2 := selected_slots[1]
    if e1 == "" or e2 == "":
        return
    if SaveManager.state.get("eggs", []).size() >= 3:
        if lbl_preview: lbl_preview.text = "孵化巢已满 (3/3)，请先孵化现有龙蛋"
        return
    if (e1 == e2 and essences.get(e1, 0) < 2) or essences.get(e1, 0) < 1 or essences.get(e2, 0) < 1:
        return

    essences[e1] -= 1
    essences[e2] -= 1
    var pity := int(SaveManager.state.get("pity_counter", 0)) + 1
    var sp := _find_exact_recipe(e1, e2)
    if pity >= 20 or sp.is_empty():
        for cand in HatchService.species_db:
            if not SaveManager.state.get("discovered", []).has(cand["id"]):
                sp = cand
                break
        if sp.is_empty() and HatchService.species_db.size() > 0:
            sp = HatchService.species_db[0]

    if not SaveManager.state.get("discovered", []).has(sp["id"]):
        pity = 0
    SaveManager.state["pity_counter"] = pity

    var egg := {
        "id": "egg_%d" % Time.get_ticks_msec(),
        "species_id": sp["id"],
        "total_sec": int(sp["hatch_sec"]),
        "remaining_sec": int(sp["hatch_sec"]),
        "warmed_sec": 0
    }
    SaveManager.state["eggs"].append(egg)
    SaveManager.commit_save()
    clear_slots()
    egg_summoned.emit(egg)
