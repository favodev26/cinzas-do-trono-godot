extends Node3D

const SLATE := Color("#434660")
const IRON := Color("#283040")
const BRASS := Color("#b38750")
const JADE := Color("#36c8b7")
const MAGENTA := Color("#e772af")
const AMBER := Color("#ffc773")
const MASONRY := preload("res://assets/masonry.gdshader")
var _materials := {}
var _boxes := {}
var _glass := {}

func _ready() -> void:
	_build_floor()
	_build_sanctuary()
	_light_nave()

func _build_floor() -> void:
	_solid(Vector3(0,-0.22,0), Vector3(19,0.44,20), IRON)
	for row in range(10):
		for col in range(9):
			var shade := Color("#434652").lightened(0.018 * ((col * 5 + row * 3) % 4))
			_box(Vector3((col-4)*2.08,0.005,(row-4.5)*2.0),Vector3(2.05,0.02,1.97),shade)
	for side in [-1,1]:
		_barrier(Vector3(side*9.48,1,0),Vector3(0.3,2,20))
		_barrier(Vector3(0,1,side*9.96),Vector3(19,2,0.3))
		_box(Vector3(side*1.95,0.035,0),Vector3(0.09,0.025,18),BRASS)
	var runner := _box(Vector3(0,.024,0),Vector3(3.8,.025,18),IRON)
	var textile := ShaderMaterial.new()
	textile.shader = preload("res://assets/embroidered_runner.gdshader")
	runner.material_override = textile

func _build_sanctuary() -> void:
	_solid(Vector3(0,1.15,-9.45),Vector3(18.8,2.3,0.65),SLATE)
	for x in [-6.2,0.0,6.2]:
		_window(x)
	for side in [-1,1]:
		for z in [-6.0,-1.5,3.0]:
			var x: float = side*7.3
			_solid(Vector3(x,0.65,z),Vector3(0.95,1.3,1.05),SLATE)
			_box(Vector3(x,1.37,z),Vector3(1.13,0.18,1.2),BRASS)
			_box(Vector3(x,1.91,z),Vector3(0.42,0.98,0.5),IRON)
			_box(Vector3(x,2.18,z),Vector3(0.29,0.68,0.30),AMBER,true)
	_solid(Vector3(0,0.64,-7.0),Vector3(2.2,1.28,1.0),SLATE)
	_box(Vector3(0,1.31,-7.0),Vector3(2.35,0.14,1.12),BRASS)
	for side in [-1,1]:
		_box(Vector3(side*.87,.67,-6.47),Vector3(.15,.95,.10),BRASS)
		for level in 3:
			_box(Vector3(side*.59,.45+level*.21,-6.48),Vector3(.22,.055,.09),JADE,true)
	_box(Vector3(0,.14,-7),Vector3(2.60,.28,1.32),IRON)
	var tablet := _box(Vector3(0,1.48,-7.0),Vector3(0.80,0.10,0.60),JADE,true)
	tablet.rotation.x = 0.22

func _window(x: float) -> void:
	var center := Vector3(x, 0, -9.0)
	for side in [-1,1]:
		_box(center+Vector3(side*1.73,2.23,0),Vector3(0.52,4.45,0.86),SLATE)
		_box(center+Vector3(side*1.73,3.9,0),Vector3(0.67,0.21,1.04),BRASS)
		_beam(center+Vector3(side*1.73,4.0,0),center+Vector3(0,5.95,0),0.35,SLATE)
	for strip in range(7):
		var dx := (strip-3)*0.43
		var height := 3.25 - absf(dx)*1.05
		var tint: Color = [MAGENTA,JADE,AMBER,JADE,MAGENTA][(strip+1)%5]
		if not _glass.has(tint):
			var glass:=ShaderMaterial.new()
			glass.shader=preload("res://assets/cathedral_glass.gdshader")
			glass.set_shader_parameter("glass_color",tint)
			_glass[tint]=glass
		var pane:=_box(center+Vector3(dx,2.25+height*0.5,0.02),Vector3(0.37,height,0.12),tint,true)
		pane.material_override=_glass[tint]
	for rib in [-1,1]:
		_beam(center+Vector3(rib*1.42,4.10,.22),center+Vector3(0,5.65,.22),.13,BRASS)
		_box(center+Vector3(rib*1.46,3.29,.22),Vector3(.12,1.76,.16),BRASS)
		_box(center+Vector3(rib*1.72,1.16,.32),Vector3(.74,2.32,.48),SLATE)
	_box(center+Vector3(0,2.23,.18),Vector3(3.45,.18,.40),IRON)
	for h in [2.85,3.84]:
		_box(center+Vector3(0,h,0.16),Vector3(3.2,0.09,0.1),IRON)
	for side in [-1,1]:
		_beam(center+Vector3(side*1.44,2.4,0.15),center+Vector3(0,3.85,0.15),0.065,BRASS)
		_beam(center+Vector3(side*1.24,4.85,0.15),center+Vector3(0,3.85,0.15),0.065,BRASS)
	# Six petals share a brass centre above the crossing of the window ribs.
	var rose:=center+Vector3(0,4.46,.26)
	for petal in 6:
		var angle:=TAU*petal/6.
		var radial:=Vector3(sin(angle),cos(angle),0)
		var tangent:=Vector3(radial.y,-radial.x,0)
		var tip:=rose+radial*.67
		var middle:=rose+radial*.34
		for sign_side:float in [-1.,1.]:
			var corner:=middle+tangent*.14*sign_side
			_beam(rose,corner,.040,BRASS)
			_beam(corner,tip,.040,BRASS)
	_box(rose,Vector3(.13,.13,.10),AMBER,true).rotation.z=PI*.25

func _beam(a: Vector3,b: Vector3,width: float,color: Color) -> void:
	var piece := _box((a+b)*0.5,Vector3(width,width,a.distance_to(b)),color)
	piece.look_at(b, Vector3.UP)

func _light_nave() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#161c31")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d6d5e9")
	env.ambient_light_energy = 0.47
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#f7d9ba")
	sun.light_energy = 0.91
	sun.rotation_degrees = Vector3(-39,-118,0)
	sun.shadow_enabled = true
	add_child(sun)
	for x in [-6,0,6]:
		var glow := OmniLight3D.new()
		glow.position = Vector3(x,2.6,-7.8)
		glow.light_color = MAGENTA if x==0 else JADE
		glow.light_energy = 2.45
		glow.omni_range = 7.0
		add_child(glow)

func _solid(pos: Vector3, size: Vector3, color: Color) -> void:
	_box(pos,size,color)
	_barrier(pos,size)

func _barrier(pos: Vector3, size: Vector3) -> void:
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	wall.add_child(collider)
	wall.position = pos
	add_child(wall)

func _box(pos: Vector3,size: Vector3,color: Color,lit := false) -> MeshInstance3D:
	var key := color.to_html()+str(lit)
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.65
		mat.metallic = 0.45 if color == BRASS else 0.10
		mat.emission_enabled = lit
		mat.emission = color
		mat.emission_energy_multiplier = 0.28
		if not lit and color != BRASS:
			var dressed_stone := ShaderMaterial.new()
			dressed_stone.shader = MASONRY
			dressed_stone.set_shader_parameter("tint", color)
			_materials[key] = dressed_stone
		else:
			_materials[key] = mat
	if not _boxes.has(size):
		var mesh := BoxMesh.new()
		mesh.size = size
		_boxes[size] = mesh
	var node := MeshInstance3D.new()
	node.mesh = _boxes[size]
	node.material_override = _materials[key]
	node.position = pos
	add_child(node)
	return node
