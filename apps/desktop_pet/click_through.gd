extends Node
## Pixel/polygon mouse passthrough so transparent areas pass clicks to apps underneath

@export var hit_polygon_node: Polygon2D

func _ready() -> void:
    _update_passthrough_region()

func _update_passthrough_region() -> void:
    if hit_polygon_node == null:
        return
    var poly: PackedVector2Array = hit_polygon_node.polygon
    var transformed := PackedVector2Array()
    var xform := hit_polygon_node.get_global_transform_with_canvas()
    for p in poly:
        transformed.append(xform * p)
    DisplayServer.window_set_mouse_passthrough(transformed)
