extends Node3D

# «Мир кубов» — простая 3D-головоломка.
# Нажимай на клетки, чтобы менять высоту башен и повторить образец.

const GRID := 3
const CELL := 1.18
const MAX_HEIGHT := 3
const LEVELS := [
    [[1, 0, 2], [0, 2, 0], [1, 0, 1]],
    [[2, 1, 0], [0, 3, 1], [1, 0, 2]],
    [[3, 1, 2], [1, 2, 0], [2, 1, 3]],
    [[0, 2, 3], [2, 3, 1], [3, 1, 2]]
]

var level_index := 0
var board: Array = []
var target: Array = []
var cube_nodes: Array = []
var ui: CanvasLayer
var status_label: Label
var level_label: Label
var hint_label: Label
var camera: Camera3D
var completed := false

func _ready() -> void:
    _setup_world()
    _setup_ui()
    _load_level()

func _setup_world() -> void:
    camera = Camera3D.new()
    camera.position = Vector3(4.5, 6.8, 8.5)
    camera.look_at(Vector3(0, 0.7, 0), Vector3.UP)
    camera.current = true
    add_child(camera)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-52, -32, 0)
    sun.light_energy = 1.25
    add_child(sun)

    var fill := OmniLight3D.new()
    fill.position = Vector3(0, 5, 3)
    fill.light_energy = 0.65
    fill.omni_range = 18
    add_child(fill)

    var env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = Sky.new()
    environment.sky.sky_material = ProceduralSkyMaterial.new()
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.78, 0.88, 1.0)
    environment.ambient_light_energy = 0.7
    env.environment = environment
    add_child(env)

    var floor_mesh := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(8, 8)
    floor_mesh.mesh = plane
    floor_mesh.position.y = -0.12
    var floor_mat := StandardMaterial3D.new()
    floor_mat.albedo_color = Color("#d9efff")
    floor_mat.roughness = 0.95
    floor_mesh.material_override = floor_mat
    add_child(floor_mesh)

func _setup_ui() -> void:
    ui = CanvasLayer.new()
    add_child(ui)

    var panel := PanelContainer.new()
    panel.position = Vector2(22, 22)
    panel.size = Vector2(676, 150)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.10, 0.22, 0.40, 0.88)
    style.corner_radius_top_left = 26
    style.corner_radius_top_right = 26
    style.corner_radius_bottom_left = 26
    style.corner_radius_bottom_right = 26
    panel.add_theme_stylebox_override("panel", style)
    ui.add_child(panel)

    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 5)
    panel.add_child(box)

    level_label = Label.new()
    level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    level_label.add_theme_font_size_override("font_size", 29)
    level_label.add_theme_color_override("font_color", Color.WHITE)
    box.add_child(level_label)

    status_label = Label.new()
    status_label.text = "Повтори узор: нажимай на кубики!"
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.add_theme_font_size_override("font_size", 19)
    status_label.add_theme_color_override("font_color", Color("#d9f4ff"))
    box.add_child(status_label)

    hint_label = Label.new()
    hint_label.text = "Каждое нажатие увеличивает башню на 1"
    hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint_label.add_theme_font_size_override("font_size", 16)
    hint_label.add_theme_color_override("font_color", Color("#b9d9ff"))
    box.add_child(hint_label)

    var next_button := Button.new()
    next_button.text = "Следующий уровень  ➜"
    next_button.position = Vector2(175, 1110)
    next_button.size = Vector2(370, 76)
    next_button.add_theme_font_size_override("font_size", 25)
    next_button.add_theme_color_override("font_color", Color.WHITE)
    var button_style := StyleBoxFlat.new()
    button_style.bg_color = Color("#ff8b45")
    button_style.corner_radius_top_left = 24
    button_style.corner_radius_top_right = 24
    button_style.corner_radius_bottom_left = 24
    button_style.corner_radius_bottom_right = 24
    next_button.add_theme_stylebox_override("normal", button_style)
    next_button.add_theme_stylebox_override("hover", button_style)
    next_button.pressed.connect(_next_level)
    ui.add_child(next_button)

    var reset_button := Button.new()
    reset_button.text = "↻ Сброс"
    reset_button.position = Vector2(25, 1110)
    reset_button.size = Vector2(135, 76)
    reset_button.add_theme_font_size_override("font_size", 21)
    reset_button.pressed.connect(_reset_level)
    ui.add_child(reset_button)

func _load_level() -> void:
    completed = false
    target = LEVELS[level_index % LEVELS.size()]
    board = []
    for z in range(GRID):
        var row: Array = []
        for x in range(GRID):
            row.append(0)
        board.append(row)
    _clear_cubes()
    level_label.text = "МИР КУБОВ   •   УРОВЕНЬ %d" % (level_index + 1)
    status_label.text = "Повтори узор по образцу справа сверху"
    _draw_target()
    _draw_board()

func _draw_target() -> void:
    # Маленький образец расположен в верхней правой части игрового поля.
    var origin := Vector3(2.75, 0.05, -2.0)
    for z in range(GRID):
        for x in range(GRID):
            var h: int = target[z][x]
            if h > 0:
                var mesh := BoxMesh.new()
                mesh.size = Vector3(0.22, 0.22 * h, 0.22)
                var node := MeshInstance3D.new()
                node.mesh = mesh
                node.position = origin + Vector3(x * 0.27, 0.11 * h, z * 0.27)
                var mat := StandardMaterial3D.new()
                mat.albedo_color = Color("#ffd166")
                mat.roughness = 0.65
                node.material_override = mat
                add_child(node)
                cube_nodes.append(node)

func _draw_board() -> void:
    var start := -CELL
    for z in range(GRID):
        for x in range(GRID):
            var tile := MeshInstance3D.new()
            var tile_mesh := BoxMesh.new()
            tile_mesh.size = Vector3(1.02, 0.12, 1.02)
            tile.mesh = tile_mesh
            tile.position = Vector3(start + x * CELL, -0.02, start + z * CELL)
            var tile_mat := StandardMaterial3D.new()
            tile_mat.albedo_color = Color("#8ecae6")
            tile_mat.roughness = 0.8
            tile.material_override = tile_mat
            add_child(tile)
            cube_nodes.append(tile)
            _add_click_area(tile, x, z)
            _draw_stack(x, z)

func _add_click_area(tile: MeshInstance3D, x: int, z: int) -> void:
    var body := StaticBody3D.new()
    body.position = tile.position + Vector3(0, 0.42, 0)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(1.0, 1.0, 1.0)
    collision.shape = shape
    body.add_child(collision)
    body.set_meta("grid_x", x)
    body.set_meta("grid_z", z)
    body.input_ray_pickable = true
    body.add_to_group("grid_cell")
    add_child(body)

func _draw_stack(x: int, z: int) -> void:
    var h: int = board[z][x]
    var colors := [Color("#55c1ff"), Color("#ff6b6b"), Color("#8ac926"), Color("#b388ff")]
    for i in range(h):
        var cube := MeshInstance3D.new()
        var mesh := BoxMesh.new()
        mesh.size = Vector3(0.78, 0.78, 0.78)
        cube.mesh = mesh
        cube.position = Vector3(-CELL + x * CELL, 0.39 + i * 0.79, -CELL + z * CELL)
        var mat := StandardMaterial3D.new()
        mat.albedo_color = colors[(x + z + i) % colors.size()]
        mat.roughness = 0.48
        mat.metallic = 0.04
        cube.material_override = mat
        add_child(cube)
        cube_nodes.append(cube)

func _clear_cubes() -> void:
    for node in cube_nodes:
        if is_instance_valid(node):
            node.queue_free()
    cube_nodes.clear()
    for body in get_tree().get_nodes_in_group("grid_cell"):
        body.queue_free()

func _input(event: InputEvent) -> void:
    if completed:
        return
    if event is InputEventScreenTouch and event.pressed:
        _pick_at(event.position)
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        _pick_at(event.position)

func _pick_at(screen_pos: Vector2) -> void:
    var from := camera.project_ray_origin(screen_pos)
    var to := from + camera.project_ray_normal(screen_pos) * 100.0
    var query := PhysicsRayQueryParameters3D.create(from, to)
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        return
    var collider = hit.collider
    if collider is StaticBody3D and collider.is_in_group("grid_cell"):
        var x: int = collider.get_meta("grid_x")
        var z: int = collider.get_meta("grid_z")
        board[z][x] = (board[z][x] + 1) % (MAX_HEIGHT + 1)
        _refresh_board()
        _check_win()

func _refresh_board() -> void:
    _clear_cubes()
    _draw_target()
    _draw_board()

func _check_win() -> void:
    for z in range(GRID):
        for x in range(GRID):
            if board[z][x] != target[z][x]:
                status_label.text = "Почти! Продолжай менять высоту башен."
                return
    completed = true
    status_label.text = "✨ Отлично! Уровень пройден!"
    hint_label.text = "Нажми «Следующий уровень»"

func _reset_level() -> void:
    _load_level()

func _next_level() -> void:
    if not completed:
        status_label.text = "Сначала собери правильный узор!"
        return
    level_index += 1
    _load_level()
