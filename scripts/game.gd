extends Node3D

const HOSPITAL_PATH := "res://assets/hospital_with_house_props.glb"
const MONSTER_PATH := "res://assets/horror_humanoid_creature.glb"

var player: CharacterBody3D
var camera: Camera3D
var monster: Node3D
var flashlight: SpotLight3D
var health := 100.0
var started := false
var joystick := Vector2.ZERO
var left_touch := -1
var right_touch := -1
var right_last := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0
var health_label: Label
var message_label: Label
var start_button: Button
var flash_button: Button
var run_button: Button
var joystick_origin := Vector2.ZERO

func _ready() -> void:
	_build_world()
	_build_player()
	_build_ui()
	message_label.text = "جارٍ تجهيز المستشفى والوحش..."
	await get_tree().process_frame
	var hospital_resource = load(HOSPITAL_PATH)
	if hospital_resource:
		var hospital = hospital_resource.instantiate()
		hospital.scale = Vector3.ONE
		add_child(hospital)
	else:
		message_label.text = "تعذر تحميل المستشفى"
	var monster_resource = load(MONSTER_PATH)
	if monster_resource:
		monster = monster_resource.instantiate()
		monster.scale = Vector3.ONE
		monster.position = Vector3(0, 0, -12)
		add_child(monster)
	else:
		message_label.text = "تعذر تحميل الوحش"
	if hospital_resource and monster_resource:
		message_label.text = "المستشفى جاهز. اضغط ابدأ"
		start_button.disabled = false

func _build_world() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.18, 0.2, 0.24)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_energy = 0.18
	add_child(sun)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, 1.0, 4)
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.7
	collider.shape = capsule
	collider.position.y = 0.85
	player.add_child(collider)
	camera = Camera3D.new()
	camera.position = Vector3(0, 1.55, 0)
	camera.fov = 78
	player.add_child(camera)
	camera.current = true
	flashlight = SpotLight3D.new()
	flashlight.position = Vector3.ZERO
	flashlight.rotation_degrees = Vector3.ZERO
	flashlight.light_energy = 5.0
	flashlight.spot_range = 22.0
	flashlight.spot_angle = 34.0
	flashlight.shadow_enabled = false
	camera.add_child(flashlight)
	add_child(player)
	var floor_body := StaticBody3D.new()
	floor_body.position.y = -0.15
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(200, 0.3, 200)
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)
	add_child(floor_body)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	health_label = Label.new()
	health_label.text = "❤ 100"
	health_label.add_theme_font_size_override("font_size", 28)
	health_label.position = Vector2(24, 18)
	root.add_child(health_label)
	message_label = Label.new()
	message_label.text = ""
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	message_label.position = Vector2(-260, 58)
	message_label.size = Vector2(520, 44)
	message_label.add_theme_font_size_override("font_size", 22)
	root.add_child(message_label)
	start_button = Button.new()
	start_button.text = "ابدأ اللعب"
	start_button.disabled = true
	start_button.set_anchors_preset(Control.PRESET_CENTER)
	start_button.position = Vector2(-90, -30)
	start_button.size = Vector2(180, 60)
	start_button.pressed.connect(_start_game)
	root.add_child(start_button)
	flash_button = Button.new()
	flash_button.text = "الكشاف"
	flash_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	flash_button.position = Vector2(-150, -150)
	flash_button.size = Vector2(125, 58)
	flash_button.pressed.connect(_toggle_flashlight)
	root.add_child(flash_button)
	run_button = Button.new()
	run_button.text = "ركض"
	run_button.toggle_mode = true
	run_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	run_button.position = Vector2(-150, -78)
	run_button.size = Vector2(125, 58)
	root.add_child(run_button)

func _start_game() -> void:
	started = true
	start_button.hide()
	message_label.text = "اهرب وابحث عن المخرج!"

func _toggle_flashlight() -> void:
	flashlight.visible = not flashlight.visible
	flash_button.text = "الكشاف: " + ("ON" if flashlight.visible else "OFF")

func _input(event: InputEvent) -> void:
	if not started:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < get_viewport().get_visible_rect().size.x * 0.45 and left_touch == -1:
				left_touch = event.index
				joystick_origin = event.position
				joystick = Vector2.ZERO
			elif right_touch == -1:
				right_touch = event.index
				right_last = event.position
		else:
			if event.index == left_touch:
				left_touch = -1
				joystick = Vector2.ZERO
			if event.index == right_touch:
				right_touch = -1
	elif event is InputEventScreenDrag:
		if event.index == left_touch:
			joystick = ((event.position - joystick_origin) / 85.0).limit_length(1.0)
		elif event.index == right_touch:
			var delta = event.position - right_last
			right_last = event.position
			_apply_look(delta)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_apply_look(event.relative)

func _apply_look(delta: Vector2) -> void:
	yaw -= delta.x * 0.003
	pitch = clamp(pitch - delta.y * 0.003, -1.15, 1.15)
	player.rotation.y = yaw
	camera.rotation.x = pitch

func _physics_process(delta: float) -> void:
	if not started:
		return
	var input_dir := Vector2.ZERO
	input_dir = joystick
	if Input.is_key_pressed(KEY_W): input_dir.y -= 1
	if Input.is_key_pressed(KEY_S): input_dir.y += 1
	if Input.is_key_pressed(KEY_A): input_dir.x -= 1
	if Input.is_key_pressed(KEY_D): input_dir.x += 1
	input_dir = input_dir.limit_length(1.0)
	var speed := 5.8 if run_button.button_pressed else 3.2
	var direction := (player.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	player.velocity.x = direction.x * speed
	player.velocity.z = direction.z * speed
	player.velocity.y -= 9.8 * delta
	player.move_and_slide()
	if monster:
		var to_player = player.global_position - monster.global_position
		to_player.y = 0
		if to_player.length() > 0.1:
			monster.look_at(Vector3(player.global_position.x, monster.global_position.y, player.global_position.z), Vector3.UP)
			monster.global_position += to_player.normalized() * delta * 1.25
		if to_player.length() < 1.7:
			health = maxf(0.0, health - 18.0 * delta)
			health_label.text = "❤ %d" % int(health)
			if health <= 0:
				started = false
				message_label.text = "انتهت المحاولة - أعد تشغيل اللعبة"
