extends Node
## Safe Transparent/Compat Desktop Pet Window Controller (Alpha-0.05 RC5: HiDPI + Mobile Safe)

const IDLE_FPS := 15
const ACTIVE_FPS := 30
const BASE_DESKTOP_SIZE := 520

var _dragging := false
var _drag_offset := Vector2i.ZERO
var _is_hidden_in_cloud := false

func _ready() -> void:
    var win := get_window()
    var safe_compat := OS.get_cmdline_args().has("--safe-compat")
    if OS.get_name() in ["Windows", "macOS", "Linux"]:
        var dpi_scale := clampf(DisplayServer.screen_get_scale(), 1.0, 2.0)
        var target_px := int(BASE_DESKTOP_SIZE * dpi_scale)
        win.size = Vector2i(target_px, target_px)
        var screen_rect := DisplayServer.screen_get_usable_rect()
        win.position = screen_rect.position + Vector2i(screen_rect.size.x - target_px - 48, screen_rect.size.y - target_px - 48)
        if not safe_compat:
            win.borderless = true
            win.always_on_top = true
            win.transparent = true
            win.transparent_bg = true
        else:
            win.borderless = false
            win.always_on_top = true
        Engine.max_fps = IDLE_FPS
    else:
        Engine.max_fps = 30

func set_active_interaction(active: bool) -> void:
    if OS.get_name() in ["Windows", "macOS", "Linux"]:
        Engine.max_fps = ACTIVE_FPS if active else IDLE_FPS

func toggle_hide_in_cloud() -> void:
    _is_hidden_in_cloud = not _is_hidden_in_cloud
    get_window().visible = not _is_hidden_in_cloud

func _unhandled_input(event: InputEvent) -> void:
    if not (OS.get_name() in ["Windows", "macOS", "Linux"]):
        return
    if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        get_window().borderless = not get_window().borderless
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            _dragging = true
            _drag_offset = DisplayServer.mouse_get_position() - get_window().position
            set_active_interaction(true)
        else:
            _dragging = false
            set_active_interaction(false)
    elif event is InputEventMouseMotion and _dragging:
        get_window().position = DisplayServer.mouse_get_position() - _drag_offset
