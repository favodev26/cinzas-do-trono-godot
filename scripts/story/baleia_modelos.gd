extends RefCounted

const BIRD = preload("res://scripts/story/pinhao.gd")
const SEA := Color("#28777e")
const NIGHT := Color("#25445a")
const CREAM := Color("#f7dda8")
const BRASS := Color("#d6954c")
const CORAL := Color("#ce5e46")
const MINT := Color("#8cf1d6")

static func group(parent: Node3D, at := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	node.position = at
	return node

static func beam(parent: Node3D, a: Vector3, b: Vector3, width: float, dye: Color) -> MeshInstance3D:
	var part := BIRD.piece(parent, BoxMesh.new(), (a+b)*.5, Vector3(width, a.distance_to(b), width), dye)
	part.quaternion = Quaternion(Vector3.UP, a.direction_to(b))
	return part

# Each ring defines x, vertical center, height radius and width radius.
static func hull(parent: Node3D, sections: Array, top: Color, belly: Color, sides := 16) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[PackedVector3Array] = []
	for row: Vector4 in sections:
		var ring := PackedVector3Array()
		for k in sides:
			var a := TAU*k/sides
			ring.append(Vector3(row.x, row.y+cos(a)*row.z, sin(a)*row.w))
		rings.append(ring)
	for i in rings.size()-1:
		for j in sides:
			var k := (j+1)%sides
			var level := cos(TAU*(j+.5)/sides)
			var shade := top if level>-.30 else belly
			if level > -.30 and level < .0: shade = top.lerp(belly,.30)
			shade = shade.lightened(.025*((i+j)%3))
			for pt: Vector3 in [rings[i][j],rings[i+1][j],rings[i][k],rings[i][k],rings[i+1][j],rings[i+1][k]]:
				surface.set_color(shade)
				surface.add_vertex(pt)
	surface.generate_normals()
	var skin := StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.roughness = .62
	skin.metallic = .15
	var model := MeshInstance3D.new()
	model.mesh = surface.commit()
	model.material_override = skin
	parent.add_child(model)
	return model

static func fin(parent: Node3D, outline: PackedVector3Array, tint: Color) -> void:
	var mid := Vector3.ZERO
	for p in outline: mid += p
	mid /= outline.size()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i+1)%outline.size()]
		for p: Vector3 in [mid+Vector3.UP*.11,a,b,mid-Vector3.UP*.08,b,a]:
			surface.add_vertex(p)
	surface.generate_normals()
	var piece := BIRD.piece(parent,surface.commit(),Vector3.ZERO,Vector3.ONE,tint)
	piece.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED

static func whale(parent: Node3D, size_factor: float, coat: Color) -> Node3D:
	var animal := group(parent)
	animal.scale = Vector3.ONE*size_factor
	hull(animal,[Vector4(-3.4,.12,.08,.09),Vector4(-2.65,.02,.31,.34),Vector4(-1.85,-.02,.62,.65),Vector4(-.8,.00,.92,.90),Vector4(.35,.08,1.06,1.00),Vector4(1.48,.12,.99,.98),Vector4(2.28,.09,.77,.80),Vector4(2.66,.03,.48,.58),Vector4(2.80,.03,.05,.06)],coat,CREAM)
	var tail := group(animal, Vector3(-3.24,.1,0))
	tail.name = "Cauda"
	for side: float in [-1.,1.]:
		fin(tail,PackedVector3Array([Vector3(.35,0,0),Vector3(-.10,.23,side*.89),Vector3(-1.18,.62,side*1.66),Vector3(-.86,.18,side*.48),Vector3(-.37,.02,0)]),coat.lightened(.12))
		var flipper := group(animal,Vector3(.40,-.32,side*.79))
		flipper.name = "BarbatanaE" if side<0 else "BarbatanaD"
		fin(flipper,PackedVector3Array([Vector3(.48,.09,0),Vector3(.15,.04,side*.72),Vector3(-.73,-.22,side*1.63),Vector3(-1.33,-.30,side*1.89),Vector3(-1.15,-.28,side*1.12),Vector3(-.45,-.03,0)]),coat.darkened(.18))
		BIRD.oval(animal,Vector3(1.64,.14,side*.938),Vector3(.30,.29,.10),BRASS)
		BIRD.oval(animal,Vector3(1.65,.15,side*.977),Vector3(.19,.20,.067),NIGHT)
		BIRD.oval(animal,Vector3(1.70,.193,side*1.002),Vector3(.065,.066,.016),CREAM)
		for i in 5:
			var x := -.98+i*.41
			BIRD.oval(animal,Vector3(x,.21,side*(.90+.093*sin((i+1)*.54))),Vector3(.10,.064,.064),MINT)
		beam(animal,Vector3(2.69,-.04,side*.38),Vector3(2.30,-.16,side*.73),.036,NIGHT)
		beam(animal,Vector3(2.30,-.16,side*.73),Vector3(1.94,-.13,side*.84),.037,NIGHT)
		for j in 4:
			var x := .90+j*.27
			var radius := 1.-j*.032
			beam(animal,Vector3(x,-.28,side*radius),Vector3(x-.28,-.62,side*(radius-.16)),.028,BRASS)
			beam(animal,Vector3(x-.28,-.62,side*(radius-.16)),Vector3(x-.58,-.82,side*(radius-.36)),.023,BRASS)
	for x: float in [-1.60,-1.39]:
		var band := BIRD.hoop(animal,Vector3(x,0,0),.75,.021,BRASS)
		band.rotation.z = PI/2.
		band.scale.x = 1.02
	for side: float in [-1.,1.]:
		BIRD.oval(animal,Vector3(.89,1.095,side*.22),Vector3(.29,.064,.12),NIGHT)
	fin(animal,PackedVector3Array([Vector3(-1.6,.68,0),Vector3(-1.4,1.27,0),Vector3(-.95,.82,.09),Vector3(-1.12,.74,-.09)]),coat)
	return animal

static func swim(animal: Node3D, phase: float, effort := 1.) -> void:
	animal.get_node("Cauda").rotation.z = sin(phase)*.28*effort
	animal.get_node("BarbatanaD").rotation.x = sin(phase*.6)*.24
	animal.get_node("BarbatanaE").rotation.x = -sin(phase*.6)*.24
	animal.rotation.z = .045*sin(phase+.4)

static func boat(parent: Node3D) -> Node3D:
	var deck := group(parent)
	var keel := group(deck)
	keel.rotation.y = PI/2.
	hull(keel,[Vector4(-1.9,.16,.04,.13),Vector4(-1.55,.02,.35,.62),Vector4(-.6,-.02,.42,.81),Vector4(.73,-.01,.40,.77),Vector4(1.62,.15,.28,.52),Vector4(2.17,.37,.05,.03)],CORAL,NIGHT,12)
	BIRD.piece(deck,BoxMesh.new(),Vector3(0,.31,0),Vector3(1.21,.095,2.75),BRASS)
	for i in 7:
		BIRD.piece(deck,BoxMesh.new(),Vector3(0,.37,-1.1+.38*i),Vector3(1.14,.045,.34),Color("#996143"))
	for s: float in [-1.,1.]:
		beam(deck,Vector3(s*.54,.48,-1.4),Vector3(s*.69,.48,1.22),.072,CREAM)
		var sail := group(deck,Vector3(s*.65,.23,.42))
		fin(sail,PackedVector3Array([Vector3(0,0,-.65),Vector3(s*2.06,.45,-.19),Vector3(s*1.65,.28,.75),Vector3(s*.19,.06,.60)]),SEA)
		beam(sail,Vector3(0,0,-.65),Vector3(s*2.06,.45,-.19),.075,BRASS)
		beam(sail,Vector3(s*.32,.12,.35),Vector3(s*1.75,1.44,.16),.066,BRASS)
		fin(sail,PackedVector3Array([Vector3(s*.40,.16,.40),Vector3(s*1.74,1.4,.16),Vector3(s*1.55,.44,.70)]),CREAM)
		var fan := group(deck,Vector3(s*.83,.12,1.24))
		fan.name = "HeliceE" if s<0 else "HeliceD"
		BIRD.oval(fan,Vector3.ZERO,Vector3(.23,.23,.26),BRASS)
		for blade in 3:
			var axle := group(fan)
			axle.rotation.z = blade*TAU/3.
			BIRD.oval(axle,Vector3(.24,0,.06),Vector3(.49,.13,.06),NIGHT).rotation.z=.18
		BIRD.hoop(deck,fan.position,.51,.037,BRASS).rotation.x=PI/2.
	var hero: Node3D = preload("res://assets/characters/nara/nara.glb").instantiate()
	deck.add_child(hero)
	hero.position = Vector3(0,.39,.42)
	var anim: AnimationPlayer = hero.find_children("*","AnimationPlayer",true,false)[0]
	anim.play("Idle")
	var sword := hero.find_child("Espada_Nara",true,false)
	if sword: sword.hide()
	var bird := BIRD.new()
	deck.add_child(bird)
	bird.name = "Pinhao"
	bird.position = Vector3(.49,.54,-1.21)
	bird.rotation.y = PI/2.
	return deck

static func pennants(parent: Node3D, a: Vector3, b: Vector3) -> void:
	beam(parent,a,b,.038,BRASS)
	for i in 8:
		var p := a.lerp(b,(i+.1)/8.)
		var q := a.lerp(b,(i+.83)/8.)
		fin(parent,PackedVector3Array([p,q,(p+q)*.5+Vector3(.08,-.63,.05)]),[CORAL,CREAM,SEA][i%3])

static func pier(parent: Node3D, at: Vector3, stain: Color) -> Node3D:
	var dock := group(parent,at)
	for i in 11:
		BIRD.piece(dock,BoxMesh.new(),Vector3(0,-.26,(i-5)*.51),Vector3(4.3,.35,.48),Color("#a06e4b").lightened(.025*(i%3)))
	for s: float in [-1.,1.]:
		beam(dock,Vector3(s*1.85,-24.,-1.9),Vector3(s*1.85,2.7,-1.9),.25,NIGHT)
		beam(dock,Vector3(s*1.85,-24.,2.),Vector3(s*1.85,.85,2.),.23,NIGHT)
		beam(dock,Vector3(s*1.85,-5.,1.9),Vector3(-s*1.85,-.4,-1.9),.18,BRASS)
		BIRD.oval(dock,Vector3(s*1.85,2.88,-1.9),Vector3(.40,.56,.40),stain)
	pennants(dock,Vector3(-1.85,2.75,-1.9),Vector3(1.85,2.75,-1.9))
	return dock
