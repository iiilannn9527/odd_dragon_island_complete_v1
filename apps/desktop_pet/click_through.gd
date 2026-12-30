extends Node
## Pixel/polygon mouse passthrough synced with HiDPI & canvas_items stretch scaling

@export var hit_polygon_node: Polygon2D

func _ready() -> void:
    if OS.get_name() in ["Windows", "macOS", "Linux"]:
        get_viewport().size_changed.connect(_update_passthrough_region)
        call_deferred("_update_passthrough_region")

func _update_passthrough_region() -> void:
    if hit_polygon_node == null:
        return
    var win_size := Vector2(get_window().size)
    var base_size := Vector2(420.0, 420.0)
    var scale_f := minf(win_size.x / base_size.x, win_size.y / base_size.y)
    var offset := (win_size - base_size * scale_f) * 0.5
    var transformed := PackedVector2Array()
    for p in hit_polygon_node.polygon:
        transformed.append(p * scale_f + offset)
    DisplayServer.window_set_mouse_passthrough(transformed)
