extends Node3D

const CAR_SCRIPT = preload("res://scripts/player_car.gd")
const SAVE_PATH := "user://race_rush.cfg"
const ROAD_LENGTH := 192.0
var car: CharacterBody3D
var road_segments: Array[Node3D] = []
var hazards: Array[Node3D] = []
var hazard_z: Array[float] = []
var hazard_lane: Array[float] = []
var hazard_kind: Array[int] = []
var hazard_done: Array[bool] = []
var traffic_cars: Array[Node3D] = []
var traffic_z: Array[float] = []
var traffic_lane: Array[float] = []
var traffic_done: Array[bool] = []
var pickup_done: Array[bool] = []
var stunt_z: Array[float] = []
var stunt_type: Array[int] = []
var stunt_done: Array[bool] = []
var stunt_visuals: Array[Node3D] = []
var engine_audio: AudioStreamPlayer
var music_audio: AudioStreamPlayer
var collision_audio: AudioStreamPlayer
var pickups: Array[Node3D] = []
var pickup_z: Array[float] = []
var pickup_lane: Array[float] = []
var camera: Camera3D
var loading_layer: CanvasLayer
var loading_bar: ProgressBar
var loading_time := 0.0
var hud: CanvasLayer
var menu_layer: Control
var daily_claimed := false
var title_label: Label
var speed_label: Label
var distance_bar: ProgressBar
var coins_label: Label
var distance := 0.0
var race_length := 1400.0
var coins := 70
var level := 1
var best_distance := 0.0
var selected_car := 0
var handling := 110.0
var top_speed := 230.0
var acceleration := 10.0
var racing := false
var paused := false
var braking := false
var throttle := false
var drive_touch := -1
var drive_pointer_x := 0.0
var boost_button: Button
var boost_time := 0.0
var health := 3
var score := 0
var city_nodes: Array[Node3D] = []
var car_colors := [Color(0.02,0.42,1.0), Color(0.95,0.08,0.32), Color(0.04,0.85,0.62), Color(0.95,0.62,0.04)]

func _ready() -> void:
    _build_loading()
    _load_save()
    _build_world()
    _build_track()
    _build_car()
    _build_hazards()
    _build_stunts()
    _build_audio()
    _build_pickups()
    _build_hud()
    _show_garage()

func _build_loading() -> void:
    loading_layer = CanvasLayer.new()
    loading_layer.layer = 10
    add_child(loading_layer)
    var bg := ColorRect.new()
    bg.color = Color(0.22,0.015,0.46)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    loading_layer.add_child(bg)
    var logo := Label.new()
    logo.text = "RACE\nRUSH"
    logo.position = Vector2(100,280)
    logo.size = Vector2(520,230)
    logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    logo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    logo.add_theme_font_size_override("font_size",72)
    logo.add_theme_color_override("font_color",Color(1,0.88,0.02))
    logo.add_theme_color_override("font_outline_color",Color(0.12,0.25,0.9))
    logo.add_theme_constant_override("outline_size",7)
    loading_layer.add_child(logo)
    loading_bar = ProgressBar.new()
    loading_bar.position = Vector2(125,590)
    loading_bar.size = Vector2(470,28)
    loading_bar.show_percentage = true
    loading_layer.add_child(loading_bar)
    var caption := Label.new()
    caption.text = "Loading..."
    caption.position = Vector2(110,625)
    caption.size = Vector2(500,50)
    caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    loading_layer.add_child(caption)
    var car_art := Label.new()
    car_art.text = "🏎"
    car_art.position = Vector2(120,740)
    car_art.size = Vector2(480,200)
    car_art.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    car_art.add_theme_font_size_override("font_size",115)
    loading_layer.add_child(car_art)
    var footer := Label.new()
    footer.text = "RACE RUSH 3D"
    footer.position = Vector2(100,1100)
    footer.size = Vector2(520,60)
    footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    footer.add_theme_font_size_override("font_size",26)
    loading_layer.add_child(footer)

func _material(color: Color, glow := 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    if glow > 0.0:
        m.emission_enabled = true
        m.emission = color
        m.emission_energy_multiplier = glow
    return m

func _mesh_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, glow := 0.0) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.position = pos
    node.material_override = _material(color, glow)
    parent.add_child(node)
    return node

func _mesh_cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color, glow := 0.0) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.position = pos
    node.material_override = _material(color, glow)
    parent.add_child(node)
    return node

func _build_world() -> void:
    var env_node := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.45, 0.65, 0.9)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(1.0, 0.72, 0.45)
    env.ambient_light_energy = 0.85
    env_node.environment = env
    add_child(env_node)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -25, 0)
    sun.light_energy = 1.0
    add_child(sun)
    camera = Camera3D.new()
    camera.position = Vector3(0, 6.3, 12.5)
    camera.rotation_degrees = Vector3(-22, 0, 0)
    camera.current = true
    add_child(camera)
    var fill := OmniLight3D.new()
    fill.position = Vector3(0, 8, 1)
    fill.light_color = Color(1.0, 0.65, 0.32)
    fill.omni_range = 35
    fill.light_energy = 0.5
    add_child(fill)
    # Canyon cliffs, cacti and hanging pennants from the reference.
    for i in range(18):
        for side in [-1.0, 1.0]:
            var cliff := Node3D.new()
            cliff.position = Vector3(side * (11.0 + float(i % 3) * 2.0), -0.3, -float(i)*12.0)
            add_child(cliff)
            var h := 3.5 + float(i % 5)
            _mesh_box(cliff,Vector3(5.5,h,9.0),Vector3(0,h/2.0,0),Color(0.72+float(i%3)*0.06,0.31+float(i%3)*0.05,0.14))
            var cactus := Node3D.new()
            cactus.position = Vector3(-side*3.0,0,0)
            cliff.add_child(cactus)
            _mesh_cylinder(cactus,0.22,2.3,Vector3(0,1.15,0),Color(0.20,0.40,0.10))
            for arm in [-1.0,1.0]:
                _mesh_cylinder(cactus,0.12,0.9,Vector3(arm*0.38,1.35,0),Color(0.24,0.45,0.12))
                _mesh_box(cactus,Vector3(0.55,0.16,0.16),Vector3(arm*0.22,0.95,0),Color(0.24,0.45,0.12))
    for z in [-20.0,-55.0,-95.0,-145.0]:
        for x in [-6.5,6.5]:
            _mesh_cylinder(self,0.07,7.0,Vector3(x,3.5,z),Color(0.12,0.08,0.05))
        for j in range(14):
            var flag := _mesh_box(self,Vector3(0.65,0.65,0.035),Vector3(-6.0+j*0.92,6.5-absf(6.5-j)*0.08,z),Color(1.0,0.70+float(j%2)*0.2,0.05))
            flag.rotation.z = 0.18 if j%2==0 else -0.18

func _build_track() -> void:
    for i in range(8):
        var seg := Node3D.new()
        seg.position.z = -float(i) * 24.0
        add_child(seg)
        _mesh_box(seg, Vector3(12,0.35,24), Vector3(0,-0.25,0), Color(0.42,0.20,0.10))
        for x in [-1.85,1.85]:
            for z in [-8.0,0.0,8.0]:
                _mesh_box(seg, Vector3(0.08,0.025,3.0), Vector3(x,-0.045,z), Color(0.72,0.78,0.88))
        for x in [-5.5,5.5]:
            _mesh_box(seg, Vector3(0.16,0.12,24), Vector3(x,-0.02,0), Color(0.95,0.38,0.10), 0.0)
        for z in [-8.0,0.0,8.0]:
            _mesh_box(seg, Vector3(0.07,0.025,3.0), Vector3(0,-0.045,z), Color(0.42,0.20,0.10))
        # Alternating white and orange guardrail panels.
        for side in [-1.0,1.0]:
            for j in range(12):
                var panel := _mesh_box(seg,Vector3(0.12,0.65,1.95),Vector3(side*5.6,0.32,-11.0+j*2.0),Color(0.92,0.92,0.84) if j%2==0 else Color(1.0,0.35,0.08))
                panel.rotation.y = side*0.12
        # Longitudinal timber grooves.
        for j in range(24):
            _mesh_box(seg,Vector3(0.025,0.018,24),Vector3(-5.3+j*0.46,-0.058,0),Color(0.30,0.13,0.07))
        road_segments.append(seg)
    # Actual stunt structures are built in _build_stunts().
    # Neon jump ramps and loop landmarks beside the racing line.
    for i in range(4):
        var ramp := Node3D.new()
        ramp.position = Vector3(7.3,0,-55.0-float(i)*90.0)
        ramp.rotation.z = -0.22
        add_child(ramp)
        _mesh_box(ramp, Vector3(3.2,0.35,8.0), Vector3(0,0.65,0), Color(0.02,0.65,0.95), 1.8)
        _mesh_box(ramp, Vector3(3.4,0.12,0.3), Vector3(0,0.9,-3.7), Color(1.0,0.08,0.55), 2.0)
        var loop := MeshInstance3D.new()
        var torus := TorusMesh.new()
        torus.inner_radius = 2.4
        torus.outer_radius = 2.65
        loop.mesh = torus
        loop.position = Vector3(-8.0,3.0,-95.0-float(i)*150.0)
        loop.material_override = _material(Color(0.85,0.05,0.95),2.5)
        add_child(loop)

func _build_car() -> void:
    car = CAR_SCRIPT.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(1.7,1.0,2.8)
    var collision := CollisionShape3D.new()
    collision.shape = shape
    collision.position.y = 0.55
    car.add_child(collision)
    car.position = Vector3(0,0.35,2)
    add_child(car)
    _draw_car()

func _draw_car() -> void:
    for child in car.get_children():
        if child is MeshInstance3D:
            child.queue_free()
    var body_color: Color = car_colors[selected_car]
    # Low, sculpted sports-car body with hood, cabin, glass, splitter and rear aero.
    _mesh_box(car,Vector3(1.78,0.42,3.15),Vector3(0,0.52,0),body_color,0.45)
    _mesh_box(car,Vector3(1.55,0.24,1.05),Vector3(0,0.76,0.88),body_color,0.25)
    _mesh_box(car,Vector3(1.36,0.48,1.42),Vector3(0,0.94,-0.12),Color(0.012,0.045,0.075))
    _mesh_box(car,Vector3(1.12,0.34,0.06),Vector3(0,1.04,0.62),Color(0.04,0.18,0.25),0.3)
    _mesh_box(car,Vector3(1.1,0.3,0.06),Vector3(0,1.04,-0.83),Color(0.04,0.18,0.25),0.3)
    _mesh_box(car,Vector3(1.82,0.12,0.36),Vector3(0,0.31,1.67),Color(0.008,0.012,0.025))
    _mesh_box(car,Vector3(1.9,0.09,0.22),Vector3(0,0.83,-1.48),Color(0.01,0.015,0.03))
    _mesh_box(car,Vector3(1.5,0.08,0.12),Vector3(0,1.22,-1.27),body_color)
    # Raised rear wing and angled glass give the silhouette more depth.
    for x in [-0.65,0.65]:
        _mesh_box(car,Vector3(0.10,0.22,0.12),Vector3(x,1.10,-1.32),Color(0.015,0.025,0.045))
        _mesh_box(car,Vector3(0.13,0.15,0.28),Vector3(x*1.15,0.88,0.35),body_color)
    _mesh_box(car,Vector3(1.65,0.10,0.38),Vector3(0,1.22,-1.35),Color(0.025,0.04,0.06))
    for x in [-0.65,0.65]:
        _mesh_box(car,Vector3(0.12,0.12,0.32),Vector3(x,0.25,-1.64),Color(0.12,0.14,0.16))
        _mesh_box(car,Vector3(0.22,0.08,0.10),Vector3(x,0.69,-1.68),Color(1.0,0.12,0.04),2.0)
    for x in [-0.91,0.91]:
        _mesh_box(car,Vector3(0.12,0.22,0.48),Vector3(x,0.68,-0.22),body_color)
        _mesh_box(car,Vector3(0.32,0.1,0.28),Vector3(x*0.78,0.65,1.43),Color(0.72,0.9,1.0),2.0)
        _mesh_box(car,Vector3(0.28,0.12,0.22),Vector3(x*0.78,0.62,-1.56),Color(1.0,0.025,0.015),2.4)
    for x in [-0.9,0.9]:
        for z in [-1.0,1.0]:
            var wheel := _mesh_cylinder(car,0.34,0.24,Vector3(x,0.31,z),Color(0.008,0.01,0.018))
            wheel.rotation.z = PI/2.0
            var rim := _mesh_cylinder(car,0.19,0.255,Vector3(x*1.005,0.31,z),Color(0.38,0.48,0.58),0.25)
            rim.rotation.z = PI/2.0
            var hub := _mesh_cylinder(car,0.07,0.27,Vector3(x*1.01,0.31,z),Color(0.02,0.8,1.0),1.4)
            hub.rotation.z = PI/2.0
    _mesh_box(car,Vector3(0.16,0.08,0.18),Vector3(0,0.28,-1.55),Color(0.9,0.9,1.0),0.4)
    _mesh_box(car,Vector3(0.16,0.08,0.18),Vector3(0,0.28,1.55),Color(0.9,0.9,1.0),0.4)

func _build_hazards() -> void:
    for i in range(8):
        var h := Node3D.new()
        var lane: float = [-3.2,0.0,3.2][i%3]
        h.position = Vector3(lane,0,0)
        add_child(h)
        var kind := i%3
        if kind == 0:
            _mesh_box(h,Vector3(1.9,1.25,2.0),Vector3(0,0.63,0),Color(1.0,0.18,0.045),1.1)
        elif kind == 1:
            _mesh_box(h,Vector3(1.7,1.15,3.0),Vector3(0,0.65,0),Color(0.8,0.04,0.32),0.8)
            _mesh_box(h,Vector3(1.25,0.5,1.2),Vector3(0,1.35,-0.1),Color(0.02,0.07,0.12))
        else:
            _mesh_box(h,Vector3(2.0,0.25,2.0),Vector3(0,0.18,0),Color(1.0,0.72,0.02),1.4)
        hazards.append(h)
        hazard_z.append(150.0+float(i)*165.0)
        hazard_lane.append(lane)
        hazard_kind.append(kind)
        hazard_done.append(false)
    # AI traffic vehicles use independent lanes and overtake / drift over time.
    for i in range(12):
        var traffic := Node3D.new()
        add_child(traffic)
        traffic.visible = false
        var paint: Color = [Color(0.05,0.65,1.0),Color(1.0,0.12,0.22),Color(0.95,0.72,0.08)][i%3]
        _mesh_box(traffic,Vector3(1.65,0.58,3.0),Vector3(0,0.58,0),paint,0.25)
        _mesh_box(traffic,Vector3(1.18,0.52,1.35),Vector3(0,1.05,-0.1),Color(0.012,0.055,0.09))
        for x in [-0.86,0.86]:
            for z in [-0.95,0.95]:
                var wheel := _mesh_cylinder(traffic,0.28,0.2,Vector3(x,0.28,z),Color(0.008,0.01,0.018))
                wheel.rotation.z = PI/2.0
        traffic_cars.append(traffic)
        traffic_z.append(65.0 + float(i)*110.0)
        traffic_lane.append([-3.0,0.0,3.0][i%3])
        traffic_done.append(false)

func _build_stunts() -> void:
    # Each trigger has a visible ramp or full vertical loop on the road.
    for i in range(6):
        var is_loop := i%2 == 1
        var zpos := 190.0 + float(i)*205.0
        stunt_z.append(zpos)
        stunt_type.append(1 if is_loop else 0)
        stunt_done.append(false)
        if is_loop:
            var ring := MeshInstance3D.new()
            var torus := TorusMesh.new()
            torus.inner_radius = 2.25
            torus.outer_radius = 2.55
            ring.mesh = torus
            ring.position = Vector3(0,2.65,-zpos)
            ring.rotation.x = PI/2.0
            ring.material_override = _material(Color(0.95,0.05,0.72),2.7)
            add_child(ring)
            stunt_visuals.append(ring)
            _mesh_box(self,Vector3(5.0,0.25,3.0),Vector3(0,0.35,-zpos+5.0),Color(0.02,0.65,0.95),1.7)
        else:
            var ramp := Node3D.new()
            ramp.position = Vector3(0,0,-zpos)
            ramp.rotation.x = -0.22
            add_child(ramp)
            stunt_visuals.append(ramp)
            _mesh_box(ramp,Vector3(5.2,0.35,7.0),Vector3(0,0.8,0),Color(0.02,0.65,0.95),1.9)
            _mesh_box(ramp,Vector3(5.4,0.12,0.25),Vector3(0,1.0,-3.3),Color(1.0,0.05,0.55),2.4)

func _make_wave(freq: float, duration: float, looping: bool, volume: float) -> AudioStreamWAV:
    var rate := 22050
    var count := int(rate*duration)
    var bytes := PackedByteArray()
    bytes.resize(count*2)
    for i in range(count):
        var t := float(i)/float(rate)
        var envelope := 1.0
        if not looping:
            envelope = 1.0 - float(i)/float(count)
        var sample := sin(TAU*freq*t) * volume * envelope
        bytes.encode_s16(i*2,int(sample*32767.0))
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate = rate
    wav.stereo = false
    wav.data = bytes
    if looping:
        wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
    return wav

func _build_audio() -> void:
    engine_audio = AudioStreamPlayer.new()
    engine_audio.stream = _make_wave(72.0,1.0,true,0.10)
    engine_audio.volume_db = -3.0
    add_child(engine_audio)
    music_audio = AudioStreamPlayer.new()
    music_audio.stream = _make_wave(110.0,2.0,true,0.035)
    music_audio.volume_db = -8.0
    add_child(music_audio)
    collision_audio = AudioStreamPlayer.new()
    collision_audio.stream = _make_wave(95.0,0.28,false,0.45)
    collision_audio.volume_db = -1.0
    add_child(collision_audio)
    music_audio.play()

func _build_pickups() -> void:
    for i in range(42):
        var p := Node3D.new()
        var lane: float = [-3.2,0.0,3.2][i%3]
        p.position = Vector3(lane,1.2,0)
        add_child(p)
        _mesh_cylinder(p,0.42,0.12,Vector3.ZERO,Color(1.0,0.72,0.04),2.5)
        pickups.append(p)
        pickup_z.append(35.0+float(i)*29.0)
        pickup_lane.append(lane)
        pickup_done.append(false)

func _build_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var panel := ColorRect.new()
    panel.color = Color(0.008,0.018,0.07,0.88)
    panel.size = Vector2(720,130)
    hud.add_child(panel)
    title_label = Label.new()
    title_label.position = Vector2(22,14)
    title_label.add_theme_font_size_override("font_size",25)
    hud.add_child(title_label)
    speed_label = Label.new()
    speed_label.position = Vector2(515,14)
    speed_label.add_theme_font_size_override("font_size",23)
    hud.add_child(speed_label)
    coins_label = Label.new()
    coins_label.position = Vector2(22,65)
    coins_label.add_theme_font_size_override("font_size",22)
    hud.add_child(coins_label)
    distance_bar = ProgressBar.new()
    distance_bar.position = Vector2(205,82)
    distance_bar.size = Vector2(310,20)
    distance_bar.max_value = race_length
    hud.add_child(distance_bar)
    var brake := Button.new()
    boost_button = brake
    brake.text = "BOOST"
    brake.position = Vector2(490,1010)
    brake.size = Vector2(205,125)
    brake.pressed.connect(func():
        if racing and not paused:
            boost_time = 2.0
    )
    hud.add_child(brake)
    var jump_btn := Button.new()
    jump_btn.text = "JUMP"
    jump_btn.position = Vector2(490,865)
    jump_btn.size = Vector2(205,120)
    jump_btn.pressed.connect(_jump_button)
    jump_btn.visible = false

    # Reserved banner area; no live AdMob integration until the game is complete.
    var ad_slot := ColorRect.new()
    ad_slot.name = "AdBannerPlaceholder"
    ad_slot.color = Color(0.025,0.04,0.08)
    ad_slot.position = Vector2(0,1190)
    ad_slot.size = Vector2(720,90)
    ad_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(ad_slot)
    var ad_text := Label.new()
    ad_text.text = "AD SPACE"
    ad_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    ad_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    ad_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ad_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ad_slot.add_child(ad_text)

func _jump_button() -> void:
    if racing and not paused:
        car.start_stunt(false)

func _make_menu(message: String) -> Control:
    if is_instance_valid(menu_layer):
        menu_layer.free()
    menu_layer = Control.new()
    menu_layer.name = "MenuOverlay"
    menu_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud.add_child(menu_layer)
    var bg := ColorRect.new()
    bg.color = Color(0.04,0.07,0.16,0.35)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_layer.add_child(bg)
    for item in hud.get_children():
        if item is Button or item is ProgressBar:
            item.visible = false
    var heading := Label.new()
    heading.text = message
    heading.position = Vector2(35,145)
    heading.size = Vector2(650,270)
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size",28)
    menu_layer.add_child(heading)
    return menu_layer

func _add_button(parent: Control, caption: String, y: float, action: Callable) -> void:
    var b := Button.new()
    b.text = caption
    b.position = Vector2(125,y)
    b.size = Vector2(470,70)
    b.add_theme_font_size_override("font_size",23)
    b.pressed.connect(action)
    parent.add_child(b)

func _style_button(button: Button, color: Color) -> void:
    var normal := StyleBoxFlat.new()
    normal.bg_color = color
    normal.border_color = color.lightened(0.35)
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(14)
    button.add_theme_stylebox_override("normal",normal)
    var pressed := normal.duplicate()
    pressed.bg_color = color.lightened(0.2)
    button.add_theme_stylebox_override("pressed",pressed)
    button.add_theme_stylebox_override("hover",pressed)
    button.add_theme_font_size_override("font_size",22)
    button.add_theme_color_override("font_color",Color.WHITE)

func _neon_button(parent: Control, caption: String, pos: Vector2, color: Color, action: Callable) -> void:
    var button := Button.new()
    button.text = caption
    button.position = pos
    button.size = Vector2(155,105)
    if caption.begins_with("MUSIC"):
        button.size = Vector2(360,105)
    _style_button(button,color)
    button.pressed.connect(action)
    parent.add_child(button)

func _panel(parent: Control, pos: Vector2, size: Vector2, color: Color) -> ColorRect:
    var panel := ColorRect.new()
    panel.position = pos
    panel.size = size
    panel.color = color
    parent.add_child(panel)
    return panel

func _page(title: String) -> Control:
    var menu := _make_menu("")
    for child in menu.get_children():
        if child is Label:
            child.visible = false
        elif child is ColorRect:
            child.color = Color(0.025,0.045,0.14,0.94)
    _neon_button(menu,"‹",Vector2(30,85),Color(0.02,0.55,0.95),_show_garage)
    _home_label(menu,title,Vector2(150,80),Vector2(420,65),35)
    _home_label(menu,"💵 %d" % coins,Vector2(530,155),Vector2(160,45),23)
    return menu

func _show_garage() -> void:
    racing = false
    paused = false
    car.driving = false
    car.position = Vector3(0,0.35,2)
    car.rotation = Vector3.ZERO
    for i in range(road_segments.size()):
        road_segments[i].position.z = -float(i)*24.0
    _set_hazards_visible(false)
    for item in pickups:
        item.visible = false
    for item in stunt_visuals:
        item.visible = false
    for i in range(traffic_cars.size()):
        var t := traffic_cars[i]
        t.visible = i < 3
        if i < 3:
            t.position = Vector3([-3.2,0.0,3.2][i],0,[-16.0,-28.0,-16.0][i])
    camera.position = Vector3(0,5.8,11.5)
    camera.look_at(car.global_position + Vector3(0,0.5,-12.0))
    title_label.text = ""
    speed_label.text = ""
    coins_label.text = ""
    distance_bar.visible = false
    boost_button.visible = false
    var menu := _make_menu("")
    for child in menu.get_children():
        if child is ColorRect:
            child.color = Color(0.02,0.04,0.12,0.04)
            child.mouse_filter = Control.MOUSE_FILTER_IGNORE
        elif child is Label:
            child.visible = false
    _neon_button(menu,"⚙",Vector2(28,85),Color(0.10,0.32,0.60),_settings_screen)
    _home_label(menu,"ADS",Vector2(25,180),Vector2(100,60),23)
    _home_label(menu,"🛡 0",Vector2(340,85),Vector2(95,55),23)
    _home_label(menu,"⚡ 0",Vector2(435,85),Vector2(95,55),23)
    _home_label(menu,"💵 %d" % coins,Vector2(530,85),Vector2(160,55),23)
    _home_label(menu,"LEVEL %d" % level,Vector2(275,185),Vector2(160,55),27)
    _neon_button(menu,"🔒 NEW EVENT",Vector2(505,175),Color(0.12,0.15,0.65),_missions_screen)
    var ride := Button.new()
    ride.text = "Hold to ride\n⟵ ━━━━━ ⟶\n☛"
    ride.position = Vector2(145,825)
    ride.size = Vector2(430,120)
    _style_button(ride,Color(0.035,0.07,0.17,0.88))
    ride.button_down.connect(_start_race)
    menu.add_child(ride)
    var captions := ["🎁\nSTORE","🏎\nGARAGE","🛡\nMISSIONS","💎\nQUESTS"]
    var actions := [_store_screen,_garage_screen,_missions_screen,_missions_screen]
    for i in range(4):
        _neon_button(menu,captions[i],Vector2(25+i*170,980),Color(0.035,0.17,0.39),actions[i])
    var ad := _panel(menu,Vector2(0,1190),Vector2(720,90),Color(0.06,0.08,0.14))
    _home_label(ad,"AD SPACE",Vector2.ZERO,Vector2(720,90),18)

func _home_label(parent: Control, caption: String, pos: Vector2, dimensions: Vector2, font_size: int) -> void:
    var label := Label.new()
    label.text = caption
    label.position = pos
    label.size = dimensions
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size",font_size)
    label.add_theme_color_override("font_color",Color.WHITE)
    parent.add_child(label)

func _store_screen() -> void:
    var menu := _page("Store")
    var groups := ["TICKETS","MONEY","NITRO","SHIELDS"]
    for g in range(groups.size()):
        var y := 220+g*225
        _home_label(menu,groups[g],Vector2(180,y),Vector2(360,45),25)
        for i in range(3):
            var x := 45+i*220
            var panel := _panel(menu,Vector2(x,y+50),Vector2(190,155),Color(0.07,0.16,0.40))
            _home_label(panel,["🎟","💵","⚡","🛡"][g],Vector2(0,5),Vector2(190,60),40)
            _home_label(panel,str([10,25,70][i]),Vector2(0,65),Vector2(190,35),22)
            var b := Button.new()
            b.text = "UNAVAILABLE"
            b.position = Vector2(10,105)
            b.size = Vector2(170,40)
            _style_button(b,Color(0.05,0.48,0.30))
            b.disabled = true
            panel.add_child(b)

func _missions_screen() -> void:
    var menu := _page("Daily Quests")
    var quests := ["Finish a race","Collect coins","Upgrade your car"]
    for i in range(quests.size()):
        var y := 290+i*190
        var panel := _panel(menu,Vector2(45,y),Vector2(630,155),Color(0.07,0.16,0.40))
        _home_label(panel,quests[i],Vector2(15,10),Vector2(350,55),25)
        _home_label(panel,"REWARD  +25",Vector2(15,65),Vector2(350,55),21)
        if i == 0:
            _neon_button(panel,"CLAIMED" if daily_claimed else "CLAIM",Vector2(440,25),Color(0.04,0.55,0.30),_daily_reward)

func _settings_screen() -> void:
    var menu := _page("Settings")
    _neon_button(menu,"MUSIC: " + ("ON" if music_audio.playing else "OFF"),Vector2(100,320),Color(0.05,0.35,0.65),_toggle_music)
    _neon_button(menu,"BACK",Vector2(100,480),Color(0.12,0.25,0.45),_show_garage)

func _toggle_music() -> void:
    if music_audio.playing:
        music_audio.stop()
    else:
        music_audio.play()
    _settings_screen()

func _garage_screen() -> void:
    camera.position = Vector3(5,3.2,8)
    camera.look_at(car.global_position + Vector3(0,0.7,0))
    var menu := _make_menu("")
    for child in menu.get_children():
        if child is ColorRect:
            child.color = Color(0.02,0.04,0.12,0.40)
        elif child is Label:
            child.visible = false
    _neon_button(menu,"‹",Vector2(25,85),Color(0.02,0.55,0.95),_show_garage)
    _home_label(menu,"CAR %d ★" % [selected_car+1],Vector2(100,85),Vector2(300,55),30)
    _home_label(menu,"💵 %d" % coins,Vector2(520,85),Vector2(170,55),24)
    _home_label(menu,"HANDLING  %.0f\nSPEED  %.0f\nACCELERATION  %.0f" % [handling,top_speed,acceleration],Vector2(25,150),Vector2(330,150),23)
    var captions := ["🏎","◉","◈","⚡"]
    for i in range(4):
        _neon_button(menu,captions[i],Vector2(25+i*170,610),Color(0.02,0.28,0.52),_garage_screen)
    for i in range(car_colors.size()):
        var b := Button.new()
        b.text = "CAR %d\n%s" % [i+1,"SELECTED" if i==selected_car else "50 COINS"]
        b.position = Vector2(25+(i%2)*340,750+int(i/2)*150)
        b.size = Vector2(320,130)
        _style_button(b,car_colors[i].darkened(0.45))
        b.pressed.connect(_select_car.bind(i))
        menu.add_child(b)
    _neon_button(menu,"UPGRADE 50",Vector2(275,1060),Color(0.75,0.32,0.04),_upgrade)

func _select_car(index: int) -> void:
    if index == selected_car:
        return
    if coins >= 50:
        coins -= 50
        selected_car = index
        _draw_car()
        _save_game()
    _garage_screen()

func _change_car() -> void:
    if coins >= 50:
        coins -= 50
        selected_car = (selected_car+1)%car_colors.size()
        _draw_car()
        _save_game()
    _garage_screen()

func _upgrade() -> void:
    if coins >= 50:
        coins -= 50
        handling += 8
        top_speed += 12
        acceleration += 1
        _save_game()
    _garage_screen()

func _daily_reward() -> void:
    if daily_claimed:
        return
    daily_claimed = true
    coins += 25
    _save_game()
    _show_garage()

func _start_race() -> void:
    if is_instance_valid(menu_layer):
        menu_layer.free()
    for item in hud.get_children():
        if item is Button or item is ProgressBar:
            item.visible = true
            if item is Button and item.text == "JUMP":
                item.visible = false
    camera.position = Vector3(0,6.3,12.5)
    camera.rotation_degrees = Vector3(-22,0,0)
    racing = true
    paused = false
    distance = 0.0
    score = 0
    health = 3
    braking = false
    throttle = false
    drive_touch = -1
    boost_time = 0.0
    for i in range(road_segments.size()):
        road_segments[i].position.z = -float(i)*24.0
    hazard_done.fill(false)
    stunt_done.fill(false)
    traffic_done.fill(false)
    pickup_done.fill(false)
    car.reset_car()
    car.configure(top_speed,acceleration,handling)
    car.driving = true
    _set_hazards_visible(true)
    for t in traffic_cars:
        t.visible = true
    _update_world_items()
    if not engine_audio.playing:
        engine_audio.play()
    distance_bar.value = 0
    title_label.text = "LEVEL %d   |   3 LIVES" % level

func _pause_game() -> void:
    if not racing:
        return
    paused = not paused
    car.driving = not paused
    if paused:
        var menu := _make_menu("RACE PAUSED")
        _add_button(menu,"RESUME",650,_pause_game)
        _add_button(menu,"RESTART",735,_start_race)
        _add_button(menu,"QUIT TO GARAGE",820,_show_garage)
    else:
        if is_instance_valid(menu_layer):
            menu_layer.free()
        for item in hud.get_children():
            if item is Button or item is ProgressBar:
                item.visible = true
                if item is Button and item.text == "JUMP":
                    item.visible = false

func _set_hazards_visible(show_items: bool) -> void:
    for h in hazards:
        h.visible = show_items

func _update_world_items() -> void:
    for i in range(hazards.size()):
        var h := hazards[i]
        h.position.z = car.position.z + distance - hazard_z[i]
        h.visible = racing and not hazard_done[i] and h.position.z > -170.0 and h.position.z < 9.0
        if h.visible and absf(h.position.z-car.position.z)<2.0 and absf(h.position.x-car.position.x)<1.65:
            hazard_done[i] = true
            h.visible = false
            health -= 1
            car.current_speed *= 0.35
            if collision_audio.playing:
                collision_audio.stop()
            collision_audio.play()
            if health <= 0:
                _game_over()
                return
    for i in range(traffic_cars.size()):
        var traffic := traffic_cars[i]
        var phase := sin(distance*0.008 + float(i)*1.7)
        traffic.position.x = traffic_lane[i] + phase*0.72
        traffic.position.z = car.position.z + distance - traffic_z[i]
        traffic.visible = racing and not traffic_done[i] and traffic.position.z > -170.0 and traffic.position.z < 12.0
        if traffic.visible and absf(traffic.position.z-car.position.z)<2.25 and absf(traffic.position.x-car.position.x)<1.65:
            traffic_done[i] = true
            traffic.visible = false
            health -= 1
            car.current_speed *= 0.38
            if collision_audio.playing:
                collision_audio.stop()
            collision_audio.play()
            if health <= 0:
                _game_over()
                return
    for i in range(stunt_z.size()):
        stunt_visuals[i].position.z = car.position.z + distance - stunt_z[i]
        if not stunt_done[i] and absf(distance-stunt_z[i]) < 2.0:
            stunt_done[i] = true
            car.start_stunt(stunt_type[i] == 1)
            score += 500 if stunt_type[i] == 1 else 250
    for i in range(pickups.size()):
        var p := pickups[i]
        p.position.z = car.position.z + distance - pickup_z[i]
        p.visible = racing and not pickup_done[i] and p.position.z > -150.0 and p.position.z < 8.0
        p.rotation.y += 0.035
        if p.visible and absf(p.position.z-car.position.z)<2.0 and absf(p.position.x-car.position.x)<1.5:
            pickup_done[i] = true
            p.visible = false
            coins += 1
            score += 100

func _game_over() -> void:
    racing = false
    car.driving = false
    if engine_audio.playing:
        engine_audio.stop()
    best_distance = maxf(best_distance,distance)
    _save_game()
    var menu := _make_menu("RACE OVER\n\nDISTANCE: %dm\nSCORE: %d\nCOINS: %d\n\nUpgrade your car and try again!" % [int(distance),score,coins])
    _add_button(menu,"RETRY",700,_start_race)
    _add_button(menu,"GARAGE",790,_show_garage)

func _finish_race() -> void:
    racing = false
    car.driving = false
    coins += 100
    level += 1
    best_distance = maxf(best_distance,distance)
    _save_game()
    var menu := _make_menu("RACE COMPLETE!\n\nDISTANCE: %dm\nSCORE: %d\nREWARD: +100 COINS\nLEVEL UNLOCKED: %d" % [int(distance),score,level])
    _add_button(menu,"CONTINUE TO GARAGE",740,_show_garage)

func _load_save() -> void:
    var cfg := ConfigFile.new()
    if cfg.load(SAVE_PATH) != OK:
        return
    daily_claimed = str(cfg.get_value("save","claim_date","")) == Time.get_date_string_from_system()
    coins = int(cfg.get_value("save","coins",70))
    level = int(cfg.get_value("save","level",1))
    best_distance = float(cfg.get_value("save","best",0.0))
    selected_car = int(cfg.get_value("save","car",0))%4
    handling = float(cfg.get_value("upgrade","handling",110.0))
    top_speed = float(cfg.get_value("upgrade","speed",230.0))
    acceleration = float(cfg.get_value("upgrade","acceleration",10.0))

func _save_game() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("save","claim_date",Time.get_date_string_from_system() if daily_claimed else "")
    cfg.set_value("save","coins",coins)
    cfg.set_value("save","level",level)
    cfg.set_value("save","best",best_distance)
    cfg.set_value("save","car",selected_car)
    cfg.set_value("upgrade","handling",handling)
    cfg.set_value("upgrade","speed",top_speed)
    cfg.set_value("upgrade","acceleration",acceleration)
    var err := cfg.save(SAVE_PATH)
    if err != OK:
        push_warning("Save failed: %s" % err)

func _process(delta: float) -> void:
    if is_instance_valid(loading_layer):
        loading_time += delta
        loading_bar.value = minf(100.0,loading_time*50.0)
        if loading_time >= 2.0:
            loading_layer.queue_free()
    if not racing or paused:
        return
    boost_time = maxf(0.0, boost_time - delta)
    car.braking = not (throttle or Input.is_key_pressed(KEY_SPACE))
    car.boosting = boost_time > 0.0 and not car.braking
    distance += car.current_speed*delta
    for seg in road_segments:
        seg.position.z += car.current_speed*delta
        if seg.position.z > 24.0:
            seg.position.z -= ROAD_LENGTH
    _update_world_items()
    distance_bar.value = distance
    speed_label.text = "%d km/h" % int(car.current_speed*5.0)
    engine_audio.pitch_scale = clampf(0.75 + car.current_speed/65.0,0.75,1.8)
    coins_label.text = "COINS %d   SCORE %d   LIVES %d" % [coins,score,health]
    if distance >= race_length:
        _finish_race()

func _input(event: InputEvent) -> void:
    if not racing or paused:
        throttle = false
        drive_touch = -1
        return
    if event is InputEventScreenTouch:
        if event.pressed:
            if drive_touch == -1 and not boost_button.get_global_rect().has_point(event.position):
                drive_touch = event.index
                drive_pointer_x = event.position.x
                throttle = true
        elif event.index == drive_touch:
            drive_touch = -1
            throttle = false
    elif event is InputEventScreenDrag and event.index == drive_touch:
        car.steer(event.position.x - drive_pointer_x)
        drive_pointer_x = event.position.x
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed and not boost_button.get_global_rect().has_point(event.position):
            throttle = true
            drive_pointer_x = event.position.x
        elif not event.pressed:
            throttle = false
    elif event is InputEventMouseMotion and throttle and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        car.steer(event.position.x - drive_pointer_x)
        drive_pointer_x = event.position.x
    elif event is InputEventKey and event.pressed:
        if event.keycode == KEY_LEFT:
            car.steer(-20.0)
        elif event.keycode == KEY_RIGHT:
            car.steer(20.0)
