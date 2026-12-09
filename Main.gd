extends Node3D

var player: CharacterBody3D
var camera: Camera3D
var yaw := 0.0
var pitch := -0.08
var move_vec := Vector2.ZERO
var look_touch := -1
var joy_touch := -1
var joy_origin := Vector2.ZERO
var joy_current := Vector2.ZERO
var score := 0
var score_label: Label
var joystick: Control
var look_area: Control
var pulse_button: Button
var drones: Array[Node3D] = []
var skin_index := 0
var skin_colors := [Color("#31d6ff"), Color("#3cff91"), Color("#ffb347"), Color("#c18aff")]
var emitter: MeshInstance3D

func _ready() -> void:
    _make_world()
    _make_player()
    _make_drones()
    _make_ui()

func _make_world() -> void:
    var env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = Sky.new()
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.55, 0.65, 0.8)
    environment.ambient_light_energy = 0.8
    env.environment = environment
    add_child(env)

    var floor_body := StaticBody3D.new()
    floor_body.name = "ArenaFloor"
    add_child(floor_body)
    var floor_mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(34, 0.5, 34)
    floor_mesh.mesh = box
    var floor_mat := StandardMaterial3D.new()
    floor_mat.albedo_color = Color("#202b3c")
    floor_mat.roughness = 0.9
    floor_mesh.material_override = floor_mat
    floor_body.add_child(floor_mesh)
    var floor_collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = box.size
    floor_collision.shape = shape
    floor_body.add_child(floor_collision)
    floor_body.position.y = -0.25

    for i in range(4):
        var wall := StaticBody3D.new()
        add_child(wall)
        var mesh := MeshInstance3D.new()
        var wall_box := BoxMesh.new()
        wall_box.size = Vector3(34, 4, 0.5) if i < 2 else Vector3(0.5, 4, 34)
        mesh.mesh = wall_box
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color("#35465d")
        mesh.material_override = mat
        wall.add_child(mesh)
        var col := CollisionShape3D.new()
        var wall_shape := BoxShape3D.new()
        wall_shape.size = wall_box.size
        col.shape = wall_shape
        wall.add_child(col)
        if i == 0: wall.position = Vector3(0, 1.75, -17)
        elif i == 1: wall.position = Vector3(0, 1.75, 17)
        elif i == 2: wall.position = Vector3(-17, 1.75, 0)
        else: wall.position = Vector3(17, 1.75, 0)

    for x in range(-12, 13, 4):
        for z in range(-12, 13, 4):
            if abs(x) + abs(z) < 10: continue
            var tile := MeshInstance3D.new()
            var tile_mesh := BoxMesh.new()
            tile_mesh.size = Vector3(0.12, 0.02, 0.12)
            tile.mesh = tile_mesh
            var tile_mat := StandardMaterial3D.new()
            tile_mat.albedo_color = Color("#31a9d8")
            tile_mat.emission_enabled = true
            tile_mat.emission = Color("#137ca8")
            tile.material_override = tile_mat
            tile.position = Vector3(x, 0.02, z)
            add_child(tile)

func _make_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    add_child(player)
    player.position = Vector3(0, 1, 8)
    var body_mesh := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.38
    capsule.height = 1.7
    body_mesh.mesh = capsule
    var body_mat := StandardMaterial3D.new()
    body_mat.albedo_color = Color("#dce8f4")
    body_mesh.material_override = body_mat
    body_mesh.position.y = 0.85
    player.add_child(body_mesh)
    var body_col := CollisionShape3D.new()
    var body_shape := CapsuleShape3D.new()
    body_shape.radius = 0.38
    body_shape.height = 1.7
    body_col.shape = body_shape
    body_col.position.y = 0.85
    player.add_child(body_col)

    camera = Camera3D.new()
    camera.position = Vector3(0, 1.45, 0)
    camera.current = true
    player.add_child(camera)
    _update_camera()

    emitter = MeshInstance3D.new()
    var orb := SphereMesh.new()
    orb.radius = 0.12
    orb.height = 0.24
    emitter.mesh = orb
    emitter.position = Vector3(0.32, 1.25, -0.55)
    player.add_child(emitter)
    _apply_skin()

func _make_drones() -> void:
    var positions := [Vector3(-8, 1.2, -8), Vector3(7, 1.2, -10), Vector3(-10, 1.2, 3), Vector3(9, 1.2, 5), Vector3(0, 1.2, -13)]
    for p in positions:
        var drone := StaticBody3D.new()
        drone.set_meta("drone", true)
        drone.position = p
        add_child(drone)
        var mesh := MeshInstance3D.new()
        var sphere := SphereMesh.new()
        sphere.radius = 0.62
        sphere.height = 1.24
        mesh.mesh = sphere
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color("#ffcc55")
        mat.emission_enabled = true
        mat.emission = Color("#a65b12")
        mesh.material_override = mat
        drone.add_child(mesh)
        var col := CollisionShape3D.new()
        var s := SphereShape3D.new()
        s.radius = 0.7
        col.shape = s
        drone.add_child(col)
        drones.append(drone)

func _make_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)

    score_label = Label.new()
    score_label.text = "ОЧКИ: 0"
    score_label.add_theme_font_size_override("font_size", 28)
    score_label.position = Vector2(28, 22)
    layer.add_child(score_label)

    var title := Label.new()
    title.text = "TACTICAL ARENA"
    title.add_theme_font_size_override("font_size", 20)
    title.position = Vector2(28, 60)
    title.modulate = Color("#8bdcff")
    layer.add_child(title)

    joystick = Control.new()
    joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    joystick.position = Vector2(28, -190)
    joystick.size = Vector2(170, 170)
    joystick.draw.connect(_draw_joystick.bind(joystick))
    joystick.gui_input.connect(_on_joystick_input)
    joystick.mouse_filter = Control.MOUSE_FILTER_STOP
    layer.add_child(joystick)

    look_area = Control.new()
    look_area.set_anchors_preset(Control.PRESET_FULL_RECT)
    look_area.mouse_filter = Control.MOUSE_FILTER_PASS
    look_area.gui_input.connect(_on_look_input)
    layer.add_child(look_area)

    pulse_button = Button.new()
    pulse_button.text = "ИМПУЛЬС"
    pulse_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    pulse_button.position = Vector2(-190, -135)
    pulse_button.size = Vector2(155, 90)
    pulse_button.add_theme_font_size_override("font_size", 22)
    pulse_button.pressed.connect(_pulse)
    layer.add_child(pulse_button)

    var skin_button := Button.new()
    skin_button.text = "СКИН"
    skin_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    skin_button.position = Vector2(-190, -245)
    skin_button.size = Vector2(155, 78)
    skin_button.add_theme_font_size_override("font_size", 20)
    skin_button.pressed.connect(_next_skin)
    layer.add_child(skin_button)

    var hint := Label.new()
    hint.text = "Левый круг — движение • Правая часть — обзор"
    hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    hint.position = Vector2(220, -42)
    hint.size = Vector2(600, 32)
    hint.add_theme_font_size_override("font_size", 16)
    hint.modulate = Color(0.8, 0.88, 1.0, 0.8)
    layer.add_child(hint)

func _draw_joystick(control: Control) -> void:
    var center := Vector2(85, 85)
    control.draw_circle(center, 76, Color(0.1, 0.2, 0.3, 0.45))
    control.draw_arc(center, 76, 0, TAU, 48, Color("#8bdcff"), 3)
    var knob := center + move_vec * 42.0
    control.draw_circle(knob, 29, Color(0.3, 0.75, 1.0, 0.65))

func _on_joystick_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            joy_touch = event.index
            joy_origin = event.position
            joy_current = event.position
            _set_move_from_touch()
        elif event.index == joy_touch:
            joy_touch = -1
            move_vec = Vector2.ZERO
            joystick.queue_redraw()
    elif event is InputEventScreenDrag and event.index == joy_touch:
        joy_current = event.position
        _set_move_from_touch()

func _set_move_from_touch() -> void:
    var delta := joy_current - joy_origin
    move_vec = (delta / 65.0).limit_length(1.0)
    joystick.queue_redraw()

func _on_look_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed and event.position.x > get_viewport().get_visible_rect().size.x * 0.38:
            look_touch = event.index
        elif not event.pressed and event.index == look_touch:
            look_touch = -1
    elif event is InputEventScreenDrag and event.index == look_touch:
        yaw -= event.relative.x * 0.004
        pitch = clamp(pitch - event.relative.y * 0.003, -0.85, 0.55)
        _update_camera()

func _update_camera() -> void:
    if player:
        player.rotation.y = yaw
    if camera:
        camera.rotation.x = pitch

func _physics_process(delta: float) -> void:
    var direction := Vector3(move_vec.x, 0, move_vec.y)
    direction = player.global_transform.basis * direction
    direction.y = 0
    direction = direction.normalized()
    player.velocity.x = direction.x * 5.2
    player.velocity.z = direction.z * 5.2
    if not player.is_on_floor():
        player.velocity.y -= 18.0 * delta
    else:
        player.velocity.y = 0
    player.move_and_slide()

    for i in range(drones.size()):
        if is_instance_valid(drones[i]):
            drones[i].position.y = 1.2 + sin(Time.get_ticks_msec() * 0.0015 + i) * 0.22

func _pulse() -> void:
    var from := camera.global_position
    var to := from + -camera.global_transform.basis.z * 45.0
    var query := PhysicsRayQueryParameters3D.create(from, to)
    query.exclude = [player]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if hit and hit.collider and hit.collider.has_meta("drone"):
        hit.collider.queue_free()
        score += 1
        score_label.text = "ОЧКИ: %d" % score
        drones.erase(hit.collider)

func _next_skin() -> void:
    skin_index = (skin_index + 1) % skin_colors.size()
    _apply_skin()

func _apply_skin() -> void:
    if emitter:
        var mat := StandardMaterial3D.new()
        mat.albedo_color = skin_colors[skin_index]
        mat.emission_enabled = true
        mat.emission = skin_colors[skin_index] * 0.7
        emitter.material_override = mat
