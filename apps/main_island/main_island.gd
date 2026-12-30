extends Node2D
## Main Island Controller (Alpha-0.03): wired to EconomyService & InteractionService JSON contracts

var essences := {"forest": 4, "water": 3, "light": 2, "rock": 2, "wind": 3}

func _ready() -> void:
    SaveManager.save_reloaded.connect(_on_external_save_reloaded)

func summon_egg(e1: String, e2: String) -> Dictionary:
    var cost := EconomyService.get_summon_glimmer_cost()
    if int(SaveManager.state.get("glimmer", 0)) < cost:
        return {}
    if essences.get(e1, 0) <= 0 or essences.get(e2, 0) <= 0:
        return {}
    if e1 == e2 and essences.get(e1, 0) < 2:
        return {}

    SaveManager.state["glimmer"] = int(SaveManager.state.get("glimmer", 0)) - cost
    essences[e1] -= 1
    essences[e2] -= 1
    var pity_limit := EconomyService.get_pity_threshold()
    var pity: int = int(SaveManager.state.get("pity_counter", 0)) + 1
    var chosen := _pick_species(e1, e2, pity >= pity_limit)
    if chosen.is_empty():
        return {}

    if not SaveManager.state["discovered"].has(chosen["id"]):
        pity = 0
    SaveManager.state["pity_counter"] = pity

    var egg := {
        "id": "egg_%d" % Time.get_ticks_msec(),
        "species_id": chosen["id"],
        "total_sec": int(chosen["hatch_sec"]),
        "remaining_sec": int(chosen["hatch_sec"]),
        "warmed_sec": 0
    }
    SaveManager.state["eggs"].append(egg)
    SaveManager.commit_save()
    return egg

func check_dual_dragon_interaction(sp_a: String, sp_b: String) -> Dictionary:
    var res := InteractionService.try_trigger_dual_dragon_egg(sp_a, sp_b, int(Time.get_unix_time_from_system()))
    if not res.is_empty():
        SaveManager.state["glimmer"] = int(SaveManager.state.get("glimmer", 0)) + int(res.get("reward_glimmer", 0))
        SaveManager.commit_save()
    return res

func _pick_species(e1: String, e2: String, force_new: bool) -> Dictionary:
    var discovered: Array = SaveManager.state.get("discovered", [])
    if force_new:
        for sp in HatchService.species_db:
            if not discovered.has(sp["id"]):
                return sp
    for sp in HatchService.species_db:
        var r: Array = sp.get("recipe", [])
        if (r[0] == e1 and r[1] == e2) or (r[0] == e2 and r[1] == e1):
            return sp
    return HatchService.species_db[0] if HatchService.species_db.size() > 0 else {}

func _on_external_save_reloaded(_data: Dictionary) -> void:
    print("[MainIsland] Synced update from Desktop Pet process!")
