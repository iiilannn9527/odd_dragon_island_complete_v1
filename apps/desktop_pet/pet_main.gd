extends Node2D
## Alpha-0.05 RC3 Desktop Pet Coordinator: fully wired to DragonRig, PomodoroHUD & MainIsland

@onready var win_ctrl: Node = $WindowController
@onready var rig: Node2D = $DragonRig
@onready var hud: Control = $PomodoroHUD

var _species_list: Array = []
var _species_idx: int = 0
var _palettes := {}

func _ready() -> void:
    _load_configs()
    if hud:
        hud.stage_changed.connect(_on_stage_changed)
        hud.next_dragon_requested.connect(_on_next_dragon)
        hud.action_requested.connect(_on_action_requested)
        hud.shiny_toggled.connect(_on_shiny_toggled)
        hud.hide_in_cloud_requested.connect(_on_hide_in_cloud)
        hud.open_island_requested.connect(_on_open_island)
    _refresh_rig()

func _load_configs() -> void:
    if FileAccess.file_exists("res://config/dragon_species.json"):
        var sp_parsed = JSON.parse_string(FileAccess.get_file_as_string("res://config/dragon_species.json"))
        if typeof(sp_parsed) == TYPE_DICTIONARY:
            _species_list = sp_parsed.get("species", [])
    if FileAccess.file_exists("res://config/palettes.json"):
        var pal_parsed = JSON.parse_string(FileAccess.get_file_as_string("res://config/palettes.json"))
        if typeof(pal_parsed) == TYPE_DICTIONARY:
            _palettes = pal_parsed

func _refresh_rig() -> void:
    if rig == null or _species_list.is_empty():
        return
    var sp: Dictionary = _species_list[_species_idx]
    rig.species_id = String(sp.get("id", "DRG_01"))
    rig.apply_config(sp, _palettes)
    rig.play_anim("idle")
    if hud and hud.has_method("set_dragon_title"):
        hud.set_dragon_title("%s %s (S%d)" % [rig.species_id, String(sp.get("name", "")), rig.stage])

func _on_next_dragon() -> void:
    if _species_list.is_empty():
        return
    _species_idx = (_species_idx + 1) % _species_list.size()
    _refresh_rig()
    AudioManager.play_sfx("sfx_hatch_pop", true)

func _on_action_requested(anim_key: String) -> void:
    if rig and rig.has_method("play_anim"):
        rig.play_anim(anim_key)

func _on_stage_changed(new_stage: int) -> void:
    rig.stage = new_stage
    _refresh_rig()
    rig.play_anim("evolve")

func _on_shiny_toggled(enabled: bool) -> void:
    rig.is_shiny = enabled
    _refresh_rig()
    rig.play_anim("pet")

func _on_hide_in_cloud() -> void:
    if win_ctrl and win_ctrl.has_method("toggle_hide_in_cloud"):
        win_ctrl.toggle_hide_in_cloud()

func _on_open_island() -> void:
    get_tree().change_scene_to_file("res://apps/main_island/Main.tscn")
