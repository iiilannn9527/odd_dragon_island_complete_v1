extends Control
## Desktop Pet HUD (Alpha-0.05 RC3): all buttons wired & responsive

signal action_requested(action_name: String)
signal stage_changed(new_stage: int)
signal next_dragon_requested()
signal shiny_toggled(enabled: bool)
signal hide_in_cloud_requested()
signal open_island_requested()

const FORAGE_MAX_STACK := 3

var pomo_duration: int = 1500
var pomo_remaining: int = 1500
var pomo_running: bool = false
var daily_pomo_count: int = 0
var forage_gifts_ready: int = 1
var current_stage: int = 1
var is_shiny: bool = false

var _sec_accum: float = 0.0
var _save_poll_accum: float = 0.0

@onready var lbl_dragon: Label = $Panel/VBox/TopRow/DragonLabel
@onready var lbl_timer: Label = $Panel/VBox/TopRow/TimerLabel
@onready var lbl_perf: Label = $Panel/VBox/PerfLabel
@onready var btn_pet: Button = $Panel/VBox/BtnRow/BtnPet
@onready var btn_stage: Button = $Panel/VBox/BtnRow/BtnStage
@onready var btn_next: Button = $Panel/VBox/BtnRow/BtnNext
@onready var btn_pomo: Button = $Panel/VBox/BtnRow/BtnPomo
@onready var btn_forage: Button = $Panel/VBox/BtnRow2/BtnForage
@onready var btn_island: Button = $Panel/VBox/BtnRow2/BtnIsland
@onready var btn_quit: Button = $Panel/VBox/BtnRow2/BtnQuit

func _ready() -> void:
    if btn_pet: btn_pet.pressed.connect(_on_pet_pressed)
    if btn_stage: btn_stage.pressed.connect(cycle_stage)
    if btn_next: btn_next.pressed.connect(func(): next_dragon_requested.emit())
    if btn_pomo: btn_pomo.pressed.connect(toggle_pomodoro)
    if btn_forage: btn_forage.pressed.connect(claim_forage_gift)
    if btn_island: btn_island.pressed.connect(func(): open_island_requested.emit())
    if btn_quit: btn_quit.pressed.connect(func(): get_tree().quit())
    _update_ui()

func set_dragon_title(title: String) -> void:
    if lbl_dragon:
        lbl_dragon.text = title

func _on_pet_pressed() -> void:
    action_requested.emit("pet")
    AudioManager.play_sfx("sfx_pet_purr", true)

func _process(delta: float) -> void:
    _sec_accum += delta
    _save_poll_accum += delta
    if _save_poll_accum >= 2.0:
        _save_poll_accum = 0.0
        SaveManager.poll_external_changes()

    if _sec_accum >= 1.0:
        _sec_accum -= 1.0
        if pomo_running:
            pomo_remaining = maxi(0, pomo_remaining - 1)
            if pomo_remaining == 0:
                _on_pomodoro_completed()
        _update_perf_label()
        _update_ui()

func _update_perf_label() -> void:
    if lbl_perf:
        var mem_mb := OS.get_static_memory_usage() / (1024.0 * 1024.0)
        lbl_perf.text = "FPS:%d | MEM:%.1fMB | Stage:%d" % [Engine.get_frames_per_second(), mem_mb, current_stage]

func _update_ui() -> void:
    if lbl_timer:
        lbl_timer.text = "%02d:%02d" % [pomo_remaining / 60, pomo_remaining % 60]
    if btn_pomo:
        btn_pomo.text = "暂停" if pomo_running else "专注"
    if btn_forage:
        btn_forage.text = "拾遗(%d/%d)" % [forage_gifts_ready, FORAGE_MAX_STACK]
        btn_forage.disabled = forage_gifts_ready <= 0

func toggle_pomodoro() -> void:
    pomo_running = not pomo_running
    action_requested.emit("idle" if pomo_running else "sleep")
    _update_ui()

func _on_pomodoro_completed() -> void:
    pomo_running = false
    pomo_remaining = pomo_duration
    var eggs: Array = SaveManager.state.get("eggs", [])
    HatchService.apply_pomodoro_completion(eggs, daily_pomo_count)
    daily_pomo_count += 1
    SaveManager.commit_save()
    AudioManager.play_sfx("sfx_pomodoro_chime", true)
    action_requested.emit("evolve")

func claim_forage_gift() -> void:
    if forage_gifts_ready <= 0:
        return
    forage_gifts_ready -= 1
    SaveManager.state["consumable_ledger"].append({
        "type": "forage_gift",
        "delta_berries": 2,
        "utc": int(Time.get_unix_time_from_system())
    })
    SaveManager.commit_save()
    AudioManager.play_sfx("sfx_eat_munch", true)
    action_requested.emit("eat")
    _update_ui()

func cycle_stage() -> void:
    current_stage = (current_stage % 3) + 1
    stage_changed.emit(current_stage)
    AudioManager.play_sfx("sfx_evolve_spark", true)
    action_requested.emit("evolve")
