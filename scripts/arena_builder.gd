extends Node3D

const MASONRY := preload("res://assets/masonry.gdshader")

const ARENA_SIZE := 20.0
const TILE_ROWS := 15
const TILE_WIDTH := 1.68
const MORTAR := "292933"
const IRON := "343842"
const RUST := "673c32"
const BRASS := "a87141"
const LUME := "55dfdc"
const EMBER := "fc7c34"

enum Batch { FLOOR, STONE, METAL, PIPES, GLOW, HOT, DISCS }

var _batches := {}
var _wear := RandomNumberGenerator.new()
var reactor := false

func _ready() -> void:
	_wear.seed = 7241
	_build_floor()
	_build_ramparts()
	if reactor:
		_build_reactor_hall()
	else:
		_build_forge()
		_build_elevator(Vector3(0, 0, -7))
	_flush_batches()
	_build_lighting()
	if not reactor:
		for hearth in [Vector3(-4,1,-2),Vector3(-6,2,-9.05),Vector3(6,2,-9.05)]:
			_embers(hearth)

func _build_reactor_hall() -> void:
	for side: int in [-1, 1]:
		for depth: float in [-7.0, -2.0, 3.0]:
			var base := Vector3(side * 8.8, 0, depth)
			_disc(base + Vector3.UP * 0.16, Vector3(1.3, 0.32, 1.3), IRON)
			_box(Batch.METAL, base + Vector3.UP * 1.25, Vector3(0.65, 2.5, 0.65), "435268")
			_box(Batch.GLOW, base + Vector3(-side * 0.34, 1.45, 0), Vector3(0.05, 1.5, 0.15), "57b8b2")
			_disc(base + Vector3.UP * 2.55, Vector3(0.9, 0.18, 0.9), BRASS)
			_pipe(base + Vector3.UP * 2.6, base + Vector3(-side * 0.72, 3.25, 0), 0.11, BRASS)
		_box(Batch.METAL, Vector3(side * 2.15, 0.035, -1.35), Vector3(0.18, 0.03, 11.3), IRON)
		for i in 12:
			_box(Batch.GLOW, Vector3(side * 2.15, 0.056, 4.0-i), Vector3(0.065, 0.012, 0.5), "478c91")

func _embers(hearth: Vector3) -> void:
	var sparks := CPUParticles3D.new()
	sparks.amount = 17
	sparks.lifetime = 1.65
	sparks.preprocess = 1.65
	sparks.position = hearth
	sparks.direction = Vector3(0.22, 1.0, 0.08)
	sparks.spread = 26.0
	sparks.gravity = Vector3(0.11,0.22,0)
	sparks.initial_velocity_min = 0.55
	sparks.initial_velocity_max = 1.25
	sparks.scale_amount_min = 0.35
	sparks.scale_amount_max = 1.1
	var spark := BoxMesh.new()
	spark.size = Vector3(0.035,0.070,0.035)
	var surface := StandardMaterial3D.new()
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.albedo_color = Color("#ffaa53")
	spark.material = surface
	sparks.mesh = spark
	add_child(sparks)

func _build_floor() -> void:
	_add_collider(Vector3(0, -0.25, 0), Vector3(ARENA_SIZE, 0.5, ARENA_SIZE))
	_box(Batch.FLOOR, Vector3(0, -0.25, 0), Vector3(20, 0.5, 20), MORTAR)
	_box(Batch.STONE, Vector3(0, -0.56, 0), Vector3(20.55, 0.34, 20.55), "191b24")
	for side: int in [-1, 1]:
		_add_collider(Vector3(side * 10.15, 0.9, 0), Vector3(0.3, 1.8, 20.6))
		_add_collider(Vector3(0, 0.9, side * 10.15), Vector3(20.6, 1.8, 0.3))

	var depth := ARENA_SIZE / TILE_ROWS
	for row in range(TILE_ROWS):
		var z := -10.0 + (row + 0.5) * depth
		var stagger := TILE_WIDTH * 0.5 if row % 2 == 1 else 0.0
		for column in range(-1, 12):
			var left := maxf(-10.0, -10.0 + column * TILE_WIDTH + stagger)
			var right := minf(10.0, -10.0 + (column + 1) * TILE_WIDTH + stagger)
			if right - left <= 0.07:
				continue
			var x := (left + right) * 0.5
			var tonality := Color("323841").lerp(Color("4a4747"), _wear.randf_range(0.0, 0.81))
			if absf(x) > 6.25:
				tonality = tonality.darkened(0.15)
			_box(
				Batch.FLOOR,
				Vector3(x, 0.008, z),
				Vector3(right - left - 0.034, 0.016, depth - 0.035),
				tonality
			)

	# A worn freight lane points toward the elevator from both sides of the arena.
	for sign_x: int in [-1, 1]:
		_box(Batch.METAL, Vector3(sign_x * 1.26, 0.019, 1.2), Vector3(0.075, 0.014, 14.85), "61504b")
		_box(Batch.FLOOR, Vector3(sign_x * 1.4, 0.017, 1.2), Vector3(0.26, 0.012, 14.85), "3a353c")
		for tie in range(24):
			var z := -6.12 + tie * 0.63
			_box(Batch.METAL, Vector3(sign_x * 1.37, 0.024, z), Vector3(0.21, 0.019, 0.085), "6d5a50")
		for x_offset: float in [0.0, 0.16]:
			_box(Batch.METAL, Vector3(sign_x * (8.1 + x_offset), 0.032, 0), Vector3(0.09, 0.053, 17.0), IRON)
		for section in range(14):
			_box(
				Batch.GLOW,
				Vector3(sign_x * 8.18, 0.049, -7.8 + section * 1.2),
				Vector3(0.034, 0.012, 0.38),
				"287d8a"
			)

func _build_ramparts() -> void:
	for section in range(7):
		var x := -9.2 + section * 3.0
		_rampart(Vector3(x, 0, -9.1), 2.6, 1.0, 1.6, 1.6, 0.0)
		for x_offset: float in [-0.88, 0.88]:
			var merlon := Vector3(x + x_offset, 1.86, -9.1)
			_box(Batch.STONE, merlon, Vector3(0.45, 0.33, 0.79), "6b5753")
			_box(Batch.STONE, merlon + Vector3.UP * 0.19, Vector3(0.53, 0.09, 0.88), "827067")
		# Keep the foreground walls visually low for the isometric camera.
		_rampart(Vector3(x, 0, 9.2), 2.6, 0.8, 0.70, 1.3, 0.0)
	_rampart(Vector3(-9.2, 0, -5.0), 5.0, 1.0, 1.6, 1.6, PI / 2.0)
	_rampart(Vector3(9.2, 0, 4.6), 5.0, 1.0, 1.0, 1.6, PI / 2.0)

	for x: float in [-7.7, -4.7, 4.3, 7.3]:
		var base := Vector3(x, 0, -9.17)
		_box(Batch.STONE, base + Vector3(0, 0.94, 0), Vector3(0.35, 1.88, 0.94), "4e4547")
		_box(Batch.STONE, base + Vector3(0, 1.92, 0), Vector3(0.49, 0.16, 1.02), "75615a")
		_box(Batch.METAL, base + Vector3(0, 0.28, 0.48), Vector3(0.27, 0.31, 0.08), IRON)

func _rampart(
	center: Vector3, length: float, depth: float, height: float,
	collision_height: float, yaw: float
) -> void:
	var local := Basis(Vector3.UP, yaw)
	var collision_size := Vector3(length, collision_height, depth)
	if not is_zero_approx(yaw):
		collision_size = Vector3(depth, collision_height, length)
	_add_collider(center + Vector3.UP * collision_height * 0.5, collision_size)
	_box(Batch.STONE, center + Vector3.UP * height * 0.5, Vector3(length, height, depth - 0.12), MORTAR, local)

	var rows := maxi(2, roundi(height / 0.31))
	var course := height / rows
	var stone_width := length / maxi(3, roundi(length / 0.65))
	for row in range(rows):
		var stagger := stone_width * 0.5 if row % 2 == 1 else 0.0
		for column in range(-1, ceili(length / stone_width)):
			var left := maxf(-length / 2.0, -length / 2.0 + column * stone_width + stagger)
			var right := minf(length / 2.0, -length / 2.0 + (column + 1) * stone_width + stagger)
			if right - left <= 0.05:
				continue
			var color := Color("554643").lerp(Color("8b7469"), _wear.randf_range(0.0, 0.94))
			var stone_center := Vector3((left + right) * 0.5, course * (row + 0.5), 0)
			var stone_size := Vector3(right - left - 0.029, course - 0.029, depth + _wear.randf_range(-0.014, 0.028))
			_box(Batch.STONE, center + local * stone_center, stone_size, color, local)
	_box(Batch.STONE, center + Vector3.UP * (height + 0.053), Vector3(length + 0.07, 0.106, depth + 0.08), "77635b", local)

func _build_forge() -> void:
	var left := Vector3(-4, 0, -2)
	_add_collider(left + Vector3.UP * 0.45, Vector3(2.4, 0.9, 1.2))
	_furnace(left, Vector3(2.4, 0.9, 1.2))
	_omni(left + Vector3(0, 0.63, 1.0), "fa7b39", 1.05, 3.35)

	var right := Vector3(4, 0, 2)
	_add_collider(right + Vector3.UP * 0.55, Vector3(1.5, 1.1, 2.2))
	_box(Batch.METAL, right + Vector3.UP * 0.5, Vector3(1.5, 1.0, 2.2), "493943")
	for z_offset: float in [-0.97, 0.0, 0.97]:
		_box(Batch.METAL, right + Vector3(0, 1.01, z_offset), Vector3(1.48, 0.115, 0.13), "7a665e")
		for x_offset: float in [-0.73, 0.73]:
			_box(Batch.METAL, right + Vector3(x_offset, 0.51, z_offset), Vector3(0.095, 0.91, 0.13), "61535b")
	_box(Batch.METAL, right + Vector3(0, 0.52, 1.11), Vector3(1.16, 0.22, 0.041), IRON)
	for bar in range(5):
		_box(Batch.GLOW, right + Vector3(-0.39 + bar * 0.19, 0.53, 1.137), Vector3(0.083, 0.043, 0.013), "347682")

	for x: float in [-6.0, 6.0]:
		var base := Vector3(x, 0, -9.05)
		_furnace(base, Vector3(1.76, 1.67, 1.02))
		_pipe(base + Vector3(-0.52, 1.62, 0), base + Vector3(-0.52, 2.74, 0), 0.13, IRON)
		_pipe(base + Vector3(-0.52, 2.68, 0), base + Vector3(0.1, 2.68, 0), 0.13, IRON)
		_pipe(base + Vector3(0.1, 2.65, 0), base + Vector3(0.1, 3.01, 0), 0.16, RUST)
		_omni(base + Vector3(0, 0.84, 0.87), "ee743d", 1.2, 4.2)
		var to_pillar := signf(x) * 8.13
		_pipe(base + Vector3(0, 0.9, 0.55), Vector3(to_pillar, 0.9, -8.5), 0.085, IRON)
		_pipe(Vector3(to_pillar, 0.9, -8.5), Vector3(to_pillar, 0.0, -8.5), 0.085, IRON)

	_build_pylon(Vector3(-7, 0, 3))
	_build_pylon(Vector3(7, 0, -3))

func _furnace(base: Vector3, size: Vector3) -> void:
	var center := base + Vector3.UP * (size.y * 0.5)
	_box(Batch.METAL, center, size, RUST)
	_box(Batch.METAL, base + Vector3(0, size.y - 0.045, 0), Vector3(size.x, 0.09, size.z), "79544c")
	_box(Batch.METAL, base + Vector3(0, 0.072, 0), Vector3(size.x, 0.145, size.z), IRON)
	var mouth := base + Vector3(0, size.y * 0.47, size.z * 0.5)
	_box(Batch.METAL, mouth, Vector3(size.x * 0.79, size.y * 0.53, 0.047), "1d1822")
	_box(Batch.HOT, mouth + Vector3(0, 0, 0.028), Vector3(size.x * 0.62, size.y * 0.37, 0.015), EMBER)
	_box(Batch.HOT, mouth + Vector3(0, -size.y * 0.1, 0.038), Vector3(size.x * 0.61, size.y * 0.09, 0.01), "ffc56b")
	for index in range(7):
		var x := size.x * (-0.30 + index * 0.1)
		_box(Batch.METAL, mouth + Vector3(x, 0, 0.053), Vector3(0.039, size.y * 0.43, 0.047), IRON)
	for x_sign: int in [-1, 1]:
		var x := size.x * 0.43 * x_sign
		_box(Batch.METAL, mouth + Vector3(x, 0, 0.018), Vector3(0.09, size.y * 0.76, 0.056), BRASS)

func _build_pylon(base: Vector3) -> void:
	_add_collider(base + Vector3.UP * 0.9, Vector3(0.45, 1.8, 0.45))
	_box(Batch.STONE, base + Vector3.UP * 0.10, Vector3(0.72, 0.20, 0.72), "67605f")
	_box(Batch.METAL, base + Vector3.UP * 0.94, Vector3(0.45, 1.6, 0.45), IRON)
	for cap_height: float in [0.31, 1.04, 1.56]:
		_box(Batch.METAL, base + Vector3.UP * cap_height, Vector3(0.54, 0.11, 0.54), "62585c")
	_box(Batch.GLOW, base + Vector3(0, 1.29, 0.24), Vector3(0.16, 0.42, 0.055), LUME)
	_box(Batch.GLOW, base + Vector3(0, 1.65, 0), Vector3(0.51, 0.064, 0.51), LUME)
	_box(Batch.METAL, base + Vector3(0, 1.74, 0), Vector3(0.44, 0.13, 0.44), IRON)
	var sign_x := signf(base.x)
	_pipe(base + Vector3(sign_x * 0.22, 0.24, 0), base + Vector3(sign_x * 0.52, 0.07, 0), 0.063, IRON)
	var end := Vector3(sign_x * 8.18, 0.062, base.z)
	_pipe(base + Vector3(sign_x * 0.52, 0.07, 0), end, 0.063, IRON)
	_box(Batch.GLOW, (base + Vector3(sign_x * 0.53, 0.133, 0) + end + Vector3.UP * 0.06) * 0.5,
		Vector3(absf(end.x - base.x) - 0.53, 0.017, 0.045), "3eafb2")
	_omni(base + Vector3(0, 1.58, 0.37), "31c7e2", 0.80, 3.45)

func _build_elevator(base: Vector3) -> void:
	_disc(base + Vector3.UP * 0.011, Vector3(3.78, 0.022, 3.78), "221e26")
	_disc(base + Vector3.UP * 0.032, Vector3(3.45, 0.024, 3.45), "795344")
	_disc(base + Vector3.UP * 0.046, Vector3(3.15, 0.018, 3.15), "3a3b46")
	for index in range(8):
		var direction := Vector3.FORWARD.rotated(Vector3.UP, TAU * float(index) / 8.0)
		var basis := Basis(Vector3.UP, TAU * float(index) / 8.0)
		_box(Batch.GLOW, base + direction * 1.57 + Vector3.UP * 0.053, Vector3(0.40, 0.017, 0.042), LUME, basis)
	for stripe in range(6):
		var stripe_at := base + Vector3(-0.63 + stripe * 0.25, 0.026, 1.85)
		var stripe_yaw := Basis(Vector3.UP, -PI / 5.0)
		_box(Batch.FLOOR, stripe_at, Vector3(0.09, 0.012, 0.33), "ac8058", stripe_yaw)

	_add_collider(base + Vector3.UP * 0.55, Vector3(1.25, 1.1, 0.65))
	_box(Batch.METAL, base + Vector3.UP * 0.44, Vector3(0.79, 0.76, 0.53), IRON)
	_box(Batch.METAL, base + Vector3.UP * 0.87, Vector3(1.25, 0.35, 0.65), RUST)
	_box(Batch.METAL, base + Vector3(0, 0.10, 0), Vector3(0.91, 0.16, 0.62), BRASS)
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(-24.0))
	_box(Batch.METAL, base + Vector3(0, 1.01, 0.32), Vector3(1.0, 0.41, 0.095), IRON, tilt)
	_box(Batch.GLOW, base + Vector3(0, 1.016, 0.382), Vector3(0.75, 0.24, 0.035), LUME, tilt)
	for light in range(3):
		_box(Batch.GLOW, base + Vector3(-0.24 + light * 0.24, 0.76, 0.343), Vector3(0.088, 0.043, 0.026), "469dd1")

	for side: int in [-1, 1]:
		var rail := base + Vector3(side * 1.58, 0, -1.80)
		_box(Batch.METAL, rail + Vector3.UP * 1.19, Vector3(0.23, 2.38, 0.30), "5d4547")
		_box(Batch.GLOW, rail + Vector3(0, 1.23, 0.17), Vector3(0.066, 1.93, 0.027), "2b8fa4")
	_box(Batch.METAL, base + Vector3(0, 2.30, -1.80), Vector3(3.38, 0.22, 0.35), IRON)
	_box(Batch.GLOW, base + Vector3(0, 2.25, -1.60), Vector3(1.1, 0.063, 0.032), LUME)
	_omni(base + Vector3(0, 1.28, 0.66), "56cbd4", 0.88, 4.3)

func _build_lighting() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("101e29") if reactor else Color("111721")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("b7c5df")
	environment.ambient_light_energy = 0.52
	world.environment = environment
	add_child(world)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-38, -67, 0)
	light.light_color = Color("d7e8ff") if reactor else Color("ffe0bf")
	light.light_energy = 1.04
	light.shadow_enabled = true
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	light.directional_shadow_max_distance = 34.0
	add_child(light)

func _omni(at: Vector3, tint: String, energy: float, radius: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = Color(tint)
	light.light_energy = energy
	light.omni_range = radius
	add_child(light)

func _box(group: Batch, center: Vector3, size: Vector3, color, basis := Basis.IDENTITY) -> void:
	_queue(group, Transform3D(basis.scaled_local(size), center), Color(color))

func _disc(center: Vector3, size: Vector3, color: String) -> void:
	_queue(Batch.DISCS, Transform3D(Basis.from_scale(size), center), Color(color))

func _pipe(start: Vector3, end: Vector3, radius: float, color: String) -> void:
	var span := end - start
	var rotation := Basis(Quaternion(Vector3.UP, span.normalized()))
	var scale := Vector3(radius * 2, span.length(), radius * 2)
	_queue(Batch.PIPES, Transform3D(rotation.scaled_local(scale), (start + end) * 0.5), Color(color))

func _queue(group: Batch, placement: Transform3D, color: Color) -> void:
	var members: Array = _batches.get_or_add(group, [])
	members.append([placement, color])

func _flush_batches() -> void:
	for group: int in _batches:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		if group == Batch.PIPES or group == Batch.DISCS:
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.5
			cylinder.bottom_radius = 0.5
			cylinder.height = 1.0
			cylinder.radial_segments = 12 if group == Batch.DISCS else 8
			cylinder.rings = 0
			batch.mesh = cylinder
		else:
			batch.mesh = BoxMesh.new()

		var members: Array = _batches[group]
		batch.instance_count = members.size()
		for index in range(members.size()):
			batch.set_instance_transform(index, members[index][0])
			batch.set_instance_color(index, members[index][1])

		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.87 if group == Batch.STONE or group == Batch.FLOOR else 0.69
		if group == Batch.GLOW or group == Batch.HOT:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var geometry := MultiMeshInstance3D.new()
		geometry.name = str(Batch.keys()[group]).capitalize()
		geometry.multimesh = batch
		geometry.material_override = material
		if group in [Batch.METAL,Batch.PIPES,Batch.DISCS]:
			material.metallic=.42
			material.metallic_specular=.58
			material.roughness=.46 if group==Batch.PIPES else .59
		elif group==Batch.HOT:
			var embers:=ShaderMaterial.new()
			embers.shader=preload("res://assets/furnace_coals.gdshader")
			geometry.material_override=embers
		if group == Batch.FLOOR or group == Batch.STONE:
			var stone_material := ShaderMaterial.new()
			stone_material.shader = MASONRY
			stone_material.set_shader_parameter("relief", 0.60)
			geometry.material_override = stone_material
		if group == Batch.FLOOR or group == Batch.DISCS or group == Batch.GLOW or group == Batch.HOT:
			geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(geometry)
	_batches.clear()

func _add_collider(center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var volume := BoxShape3D.new()
	volume.size = size
	var shape := CollisionShape3D.new()
	shape.shape = volume
	body.position = center
	body.add_child(shape)
	add_child(body)
