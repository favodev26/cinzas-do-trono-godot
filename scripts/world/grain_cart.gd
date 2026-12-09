extends RefCounted
## The wheels turn around their axles independently of the load.
const RADIUS:=.53
var wheels:Array[Node3D]=[]
var load_bed:=Node3D.new()
var sacks:=Node3D.new()

func build(land,cart:Node3D)->void:
	cart.add_child(load_bed)
	load_bed.add_child(sacks)
	var rim:=TorusMesh.new()
	rim.inner_radius=RADIUS-.065
	rim.outer_radius=RADIUS
	rim.rings=20
	rim.ring_segments=5
	for side:float in [-1.,1.]:
		var hub:=Node3D.new()
		cart.add_child(hub)
		hub.position=Vector3(side*.78,RADIUS,0)
		wheels.append(hub)
		var hoop:MeshInstance3D=land.piece(hub,rim,Vector3.ZERO,Vector3.ONE,land.IRON,true)
		hoop.rotation.z=PI*.5
		land.box(hub,Vector3.ZERO,Vector3(.24,.18,.18),land.COPPER,true)
		for i in 5:
			var spoke:MeshInstance3D=land.box(hub,Vector3.ZERO,Vector3(.075,.935,.062),land.PLANK)
			spoke.rotation.x=i*PI/5.
	land.box(load_bed,Vector3(0,RADIUS,0),Vector3(1.71,.13,.14),land.IRON,true)
	for x in 6:
		land.box(load_bed,Vector3((x-2.5)*.225,.68,0),Vector3(.217,.12,1.95),land.PLANK)
	for side:float in [-1.,1.]:
		for y:float in [.85,1.08]:
			land.box(load_bed,Vector3(side*.65,y,0),Vector3(.075,.17,1.93),land.WOOD)
		for z:float in [-.89,.03,.89]:
			land.box(load_bed,Vector3(side*.70,.93,z),Vector3(.05,.57,.095),land.COPPER,true)
		land.beam(load_bed,Vector3(side*.56,.70,-.92),Vector3(side*.33,.88,1.73),.095,land.PLANK)
		land.beam(load_bed,Vector3(side*.33,.88,1.73),Vector3(side*.20,1.01,2.02),.045,Color("#684334"))
		land.box(load_bed,Vector3(0,.85,side*.94),Vector3(1.35,.24,.08),land.WOOD)
	var sack_material:=ShaderMaterial.new()
	sack_material.shader=preload("res://assets/grain_sacking.gdshader")
	for i in 7:
		var p:=Vector3((i%2-.5)*.56,1.01,-.58+floori(float(i)/2.)*.55)
		if i==6:p=Vector3(-.04,1.44,-.16)
		var bundle:MeshInstance3D=land.rock(sacks,p,Vector3(.69,.65,.77),Color.WHEAT)
		bundle.rotation.y=i*.87
		bundle.material_override=sack_material
		land.post(sacks,p+Vector3.UP*.28,Vector3(.20,.055,.18),land.WOOD)
		land.rock(sacks,p+Vector3.UP*.34,Vector3(.24,.15,.25),Color("#af986c"))
	# A patched cloth and a lamp distinguish the freighter from the parked wagons.
	land.box(load_bed,Vector3(-.71,.95,-.36),Vector3(.034,.53,.72),Color("#397177"))
	for z:float in [-.65,-.10]:land.box(load_bed,Vector3(-.733,.95,z),Vector3(.02,.53,.045),Color("#d8b471"))
	land.post(load_bed,Vector3(.61,1.28,-.80),Vector3(.08,.58,.08),land.WOOD)
	land.box(load_bed,Vector3(.61,1.51,-.96),Vector3(.16,.21,.16),land.EMBER).material_override=land.enamel(Color("#ffc17d"))
	for y:float in [1.39,1.63]:
		land.box(load_bed,Vector3(.61,y,-.96),Vector3(.21,.045,.20),land.IRON)
	var hull:=AnimatableBody3D.new()
	hull.sync_to_physics=false
	var collision:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(1.3,.53,1.87)
	collision.shape=shape
	collision.position.y=.96
	hull.add_child(collision)
	cart.add_child(hull)

func roll(meters:float)->void:
	for wheel in wheels:wheel.rotation.x=meters/RADIUS
	load_bed.position.y=.012*sin(meters*6.3)
