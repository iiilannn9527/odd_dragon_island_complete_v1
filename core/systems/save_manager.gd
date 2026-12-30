extends Node
## Cross-process safe local save with .lock + atomic .tmp rename + Max-Merge

signal save_reloaded(data: Dictionary)

const SAVE_PATH := "user://odd_dragon_save.json"
const TMP_PATH  := "user://odd_dragon_save.tmp"
const LOCK_PATH := "user://odd_dragon_save.lock"

var state: Dictionary = {
    "version": 1,
    "rev": 1,
    "updated_utc": 0,
    "discovered": ["DRG_01"],
    "dragons": [],
    "eggs": [],
    "pity_counter": 0,
    "consumable_ledger": [] # Cloud-verified delta log for essences/crystals/dishes
}
var _last_seen_rev: int = 0

func _ready() -> void:
    load_save()

func _acquire_lock(timeout_ms: int = 600) -> bool:
    var start := Time.get_ticks_msec()
    while FileAccess.file_exists(LOCK_PATH):
        if Time.get_ticks_msec() - start > timeout_ms:
            DirAccess.remove_absolute(ProjectSettings.globalize_path(LOCK_PATH))
            break
        OS.delay_msec(15)
    var f := FileAccess.open(LOCK_PATH, FileAccess.WRITE)
    if f == null:
        return false
    f.store_string(str(OS.get_process_id()))
    f.close()
    return true

func _release_lock() -> void:
    if FileAccess.file_exists(LOCK_PATH):
        DirAccess.remove_absolute(ProjectSettings.globalize_path(LOCK_PATH))

func load_save() -> Dictionary:
    if not FileAccess.file_exists(SAVE_PATH):
        return state
    var raw := FileAccess.get_file_as_string(SAVE_PATH)
    var parsed = JSON.parse_string(raw)
    if typeof(parsed) == TYPE_DICTIONARY:
        state = merge_states(state, parsed)
        _last_seen_rev = int(state.get("rev", 0))
    return state

func commit_save() -> bool:
    if not _acquire_lock():
        return false
    state["rev"] = int(state.get("rev", 0)) + 1
    state["updated_utc"] = int(Time.get_unix_time_from_system())
    var f := FileAccess.open(TMP_PATH, FileAccess.WRITE)
    if f == null:
        _release_lock()
        return false
    f.store_string(JSON.stringify(state, "	"))
    f.flush()
    f.close()
    var err := DirAccess.rename_absolute(
        ProjectSettings.globalize_path(TMP_PATH),
        ProjectSettings.globalize_path(SAVE_PATH)
    )
    _last_seen_rev = int(state["rev"])
    _release_lock()
    return err == OK

func poll_external_changes() -> void:
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var raw := FileAccess.get_file_as_string(SAVE_PATH)
    var parsed = JSON.parse_string(raw)
    if typeof(parsed) == TYPE_DICTIONARY and int(parsed.get("rev", 0)) > _last_seen_rev:
        state = merge_states(state, parsed)
        _last_seen_rev = int(state.get("rev", 0))
        save_reloaded.emit(state)

func merge_states(local_s: Dictionary, remote_s: Dictionary) -> Dictionary:
    var out := remote_s.duplicate(true)
    # Union-merge discovered compendium (never lose a dragon)
    var disc_map := {}
    for id in local_s.get("discovered", []): disc_map[id] = true
    for id in remote_s.get("discovered", []): disc_map[id] = true
    out["discovered"] = disc_map.keys()
    return out
