extends Node2D
## Unified Dragon Rig Controller (Alpha-0.05 RC4: Godot 4.3 Native Skeleton2D + Dynamic Slot Dress-Up)

@export var species_id: String = "DRG_01"
@export_range(1, 3) var stage: int = 1
@export var is_shiny: bool = false

const RIG_SCENES := {
    "rig_biped": "res://assets/skeletons/rig_biped.tscn",
    "rig_quad": "res://assets/skeletons/rig_quad.tscn",
    "rig_serpent": "res://assets/skeletons/rig_serpent.tscn",
    "rig_wyvern": "res://assets/skeletons/rig_wyvern.tscn",
}
const VALID_ANIMS := ["idle", "move", "sleep", "pet", "eat", "evolve"]
const STAGE_SCALES := {1: 0.65, 2: 0.88, 3: 1.08}
const S1_HIDDEN_SLOTS := ["slot_head_horn", "slot_back_spine", "slot_back_wing_left", "slot_back_wing_right"]

var _rig_instance: Node2D = null
var _loaded_rig_id: String = ""
var _attachments_db: Dictionary = {}

func _ready() -> void:
    _load_attachments_db()

func _load_attachments_db() -> void:
    if not _attachments_db.is_empty():
        return
    if FileAccess.file_exists("res://config/all_12_dragons_attachments.json"):
        var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://config/all_12_dragons_attachments.json"))
        if typeof(parsed) == TYPE_DICTIONARY:
            _attachments_db = parsed

func apply_config(species_cfg: Dictionary, palette_cfg: Dictionary) -> void:
    _load_attachments_db()
    species_id = String(species_cfg.get("id", species_id))
    var rig_id: String = String(species_cfg.get("skeleton_type", species_cfg.get("rig_id", "rig_biped")))
    _ensure_rig_loaded(rig_id)

    # 3-stage scaling + Stage 1 cute oversized head proportion (x1.25)
    var stage_key := "stage_%d" % stage
    var s: float = float(species_cfg.get("stage_scale", {}).get(stage_key, STAGE_SCALES.get(stage, 1.0))) * 0.42
    scale = Vector2(s, s)
    if _rig_instance:
        var head_bone := _rig_instance.get_node_or_null("Skeleton2D/RootBone/BodyBone/HeadBone")
        if head_bone is Bone2D:
            head_bone.scale = Vector2(1.25, 1.25) if stage == 1 else Vector2.ONE

    _bind_stage_texture()
    _apply_slots(species_cfg)
    _apply_palette_shader(species_cfg, palette_cfg)

func _ensure_rig_loaded(rig_id: String) -> void:
    if _loaded_rig_id == rig_id and _rig_instance != null:
        return
    if _rig_instance != null:
        _rig_instance.queue_free()
        _rig_instance = null
    var scene_path: String = RIG_SCENES.get(rig_id, RIG_SCENES["rig_biped"])
    if not ResourceLoader.exists(scene_path):
        scene_path = RIG_SCENES["rig_biped"]
    if ResourceLoader.exists(scene_path):
        var packed := load(scene_path) as PackedScene
        if packed:
            _rig_instance = packed.instantiate() as Node2D
            add_child(_rig_instance)
            _loaded_rig_id = rig_id

func _apply_slots(species_cfg: Dictionary) -> void:
    if _rig_instance == null:
        return
    var slots_root := _rig_instance.get_node_or_null("Slots")
    if slots_root == null:
        return
    var raw_att = species_cfg.get("attachments", [])
    var active_slots: Array = []
    if typeof(raw_att) == TYPE_DICTIONARY:
        var stage_list = raw_att.get("stage_%d" % stage, [])
        if typeof(stage_list) == TYPE_ARRAY:
            active_slots = stage_list
    elif typeof(raw_att) == TYPE_ARRAY:
        active_slots = raw_att
    for child in slots_root.get_children():
        if not (child is CanvasItem):
            continue
        var sname := String(child.name)
        var is_base := sname.begins_with("slot_body_") or sname.begins_with("slot_eye_") or sname in ["slot_mouth", "slot_blush"]
        var show_slot := is_base or active_slots.is_empty() or active_slots.has(sname)
        if stage == 1 and S1_HIDDEN_SLOTS.has(sname):
            show_slot = false
        child.visible = show_slot

func _apply_palette_shader(species_cfg: Dictionary, palette_cfg: Dictionary) -> void:
    var pal_id: String = species_cfg.get("shiny_palette_id" if is_shiny else "palette_id", "")
    var pal: Dictionary = palette_cfg.get(pal_id, {})
    if not pal.has("primary"):
        return
    var targets: Array = []
    if material is ShaderMaterial:
        targets.append(material)
    if _rig_instance:
        var slots_root := _rig_instance.get_node_or_null("Slots")
        if slots_root:
            for child in slots_root.get_children():
                if child is CanvasItem and child.material is ShaderMaterial:
                    targets.append(child.material)
    for sm in targets:
        sm.set_shader_parameter("target_primary", Color(pal["primary"]))
        sm.set_shader_parameter("target_accent", Color(pal["accent"]))
        sm.set_shader_parameter("swap_strength", 1.0 if is_shiny else 0.0)
        sm.set_shader_parameter("enable_shiny_shimmer", is_shiny)

func play_anim(anim_key: String) -> void:
    if _rig_instance == null or not VALID_ANIMS.has(anim_key):
        return
    var ap := _rig_instance.get_node_or_null("AnimationPlayer") as AnimationPlayer
    if ap and ap.has_animation(anim_key):
        ap.play(anim_key)

func _bind_stage_texture() -> void:
    if _rig_instance == null:
        return
    var body_slot := _rig_instance.get_node_or_null("Slots/slot_body_main") as Sprite2D
    if body_slot == null:
        return
    var tex_path := "res://assets/sprites/dragons/%s_s%d.png" % [species_id, stage]
    if ResourceLoader.exists(tex_path):
        body_slot.texture = load(tex_path)
