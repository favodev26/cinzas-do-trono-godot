extends "res://scripts/enemies/EnemyBase.gd"

var kind := "hound"
var warning := -1.0
var locked := Vector3.ZERO
var rune: MeshInstance3D
var hound_legs: Array[Node3D] = []
var torso: Node3D
var stride := 0.0
var dash := 0.0
var struck := false
var blade: MeshInstance3D
var echo_core: MeshInstance3D
var shards: Array[MeshInstance3D] = []
var charge_ring: MeshInstance3D

func _ready() -> void:
	var stats: Array = {"hound":[32,4.1,8,1.7],"monk":[45,1.7,10,2.8],"knight":[90,1.8,15,2.0],"mara":[165,2.5,16,1.65],"echo":[175,1.45,19,2.3]}[kind]
	max_health=stats[0]
	move_speed=stats[1]
	attack_damage=stats[2]
	attack_cooldown=stats[3]
	detection_range=24
	super._ready()
	attack_timer=1.2
	collision_layer=4
	collision_mask=7
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height=1.6
	capsule.radius=0.42
	shape.position.y=0.8
	shape.shape=capsule
	add_child(shape)
	torso=Node3D.new()
	torso.name="CharacterModel"
	add_child(torso)
	var tone: Color = {"hound":Color.DARK_SLATE_GRAY,"monk":Color.INDIGO,"knight":Color.STEEL_BLUE,"mara":Color.MAROON,"echo":Color.DARK_CYAN}[kind]
	var glow := Color("#76f5e8") if kind!="mara" else Color.GOLD
	if kind=="hound":
		_build_hound()
	elif kind=="echo":
		for i in 8:
			var angle:=TAU*i/8.
			var shard:=part(Vector3(cos(angle)*.69,1.1+sin(angle*2)*.4,sin(angle)*.69),Vector3(.22,.92,.24),tone)
			shard.rotation.z=0.45*cos(angle)
			shards.append(shard)
		echo_core = part(Vector3(0,1.12,0),Vector3(.62,.62,.62),glow)
		echo_core.rotation.z=PI/4
		var core_material := echo_core.material_override as StandardMaterial3D
		core_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif kind in ["monk","knight"]:
		var outfit := preload("res://scripts/enemies/CathedralWardrobe.gd").new(torso)
		if kind == "monk":
			outfit.monk()
		else:
			blade = outfit.knight()
	else:
		part(Vector3(0,0.51,0),Vector3(.65,.90,.45),tone)
		part(Vector3(0,1.17,0),Vector3(.84,.68,.5),tone)
		part(Vector3(0,1.73,0),Vector3(.43,.44,.43),tone)
		part(Vector3(0,1.76,-.23),Vector3(.36,.08,.06),glow)
		part(Vector3(-.48,1.03,-.17),Vector3(.38,.94,.15),Color.GOLDENROD)
		blade = part(Vector3(.53,1.15,-.2),Vector3(.13,1.30,.12),glow)
		blade.scale = Vector3(1.35,1.25,1)
		for side in [-1,1]:
			var shoulder := part(Vector3(side*.43,1.49,0),Vector3(.38,.21,.59),Color("#bf8748"))
			shoulder.rotation.z = side * -.24
			var mantle := part(Vector3(side*.25,.93,.33),Vector3(.48,1.28,.12),Color("#842648"))
			mantle.rotation.z = side * .15
			mantle.rotation.x = .16
		for x in [-.17,0,.17]:
			part(Vector3(x,2,0),Vector3(.09,.23,.12),Color.GOLD)
	_register_hit_visuals()
	rune=MeshInstance3D.new()
	var ring:=TorusMesh.new()
	ring.inner_radius=0.93
	ring.outer_radius=1.
	rune.mesh=ring
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color("#ffae55")
	rune.material_override=mat
	add_child(rune)
	rune.position.y=.09
	if kind=="mara":
		rune.mesh=null
		# Local -Z is the charge direction, locked when the warning starts.
		for side in [-1,1]:
			var rail := part(Vector3.ZERO,Vector3(.065,.035,3.7),Color("#ffd28c"))
			rail.reparent(rune,false)
			rail.position = Vector3(side*.72,0,-1.8)
			rail.material_override = mat
			var head := part(Vector3.ZERO,Vector3(.08,.035,.95),Color("#ffd28c"))
			head.reparent(rune,false)
			head.position = Vector3(side*.36,0,-3.93)
			head.rotation.y = side*.82
			head.material_override = mat
	elif kind=="echo":
		mat.albedo_color = Color("#81fcff")
		charge_ring = MeshInstance3D.new()
		charge_ring.mesh = ring
		charge_ring.material_override = mat
		rune.add_child(charge_ring)
	rune.hide()

func part(pos:Vector3,size:Vector3,color:Color)->MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=size
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	node.material_override=mat
	node.position=pos
	torso.add_child(node)
	return node

func _build_hound()->void:
	var armour:=preload("res://scripts/enemies/CathedralWardrobe.gd").new(torso)
	var iron:=Color("#394453")
	var copper:=Color("#a55d3d")
	var enamel:=Color("#516774")
	var fire:=armour.LUME
	armour.shell("Peito de caldeira",Vector3(0,0,-.22),[Vector3(.46,.14,.21),Vector3(.68,.31,.37),Vector3(.90,.29,.32),Vector3(1.03,.15,.23)],iron,10)
	armour.shell("Anca",Vector3(0,0,.34),[Vector3(.48,.12,.22),Vector3(.67,.25,.32),Vector3(.82,.22,.26)],enamel)
	armour.rod(Vector3(0,.70,-.06),Vector3(0,.64,.32),.16,copper)
	armour.shell("Máscara da fornalha",Vector3(0,0,-.56),[Vector3(.72,.12,.14),Vector3(.80,.20,.26),Vector3(1.00,.24,.25),Vector3(1.07,.12,.16)],enamel)
	armour.shell("Mandíbula",Vector3(0,0,-.78),[Vector3(.67,.11,.15),Vector3(.75,.14,.21),Vector3(.81,.16,.18)],iron)
	for side:float in [-1.,1.]:
		armour.shell("Orelha",Vector3(side*.155,0,-.49),[Vector3(1.0,.077,.09),Vector3(1.12,.064,.072),Vector3(1.27,.012,.018)],copper,5)
		armour.rod(Vector3(side*.09,.90,-.80),Vector3(side*.205,.953,-.68),.021,fire)
		armour.shell("Presa",Vector3(side*.112,0,-.90),[Vector3(.65,.008,.008),Vector3(.78,.027,.028)],armour.BRONZE,5)
		for j in 3:
			armour.rod(Vector3(side*.24,.91,-.35+j*.12),Vector3(side*.29,.73,-.26+j*.12),.024,copper)
	armour.rod(Vector3(0,.74,.52),Vector3(0,.85,.77),.067,iron)
	armour.rod(Vector3(0,.85,.77),Vector3(0,1.04,1.0),.042,copper)
	for z:float in [-.32,.35]:
		for side:float in [-1.,1.]:
			var limb:=Node3D.new()
			limb.position=Vector3(side*.22,.66,z)
			torso.add_child(limb)
			hound_legs.append(limb)
			armour.root=limb
			var knee:=Vector3(side*.035,-.26,.13 if z>0 else .05)
			armour.rod(Vector3.ZERO,knee,.092,enamel)
			armour.rod(knee,Vector3(0,-.54,.035),.052,copper)
			armour.shell("Pata ferrada",Vector3(0,-.66,-.022),[Vector3(.015,.08,.14),Vector3(.085,.09,.13),Vector3(.15,.055,.07)],iron)

func _engage(offset:Vector3,delta:float)->void:
	stride+=delta
	_update_hit_flash(delta)
	var reach:= 4.2 if kind in ["monk","echo"] else 1.75
	var lunges:=kind in ["hound","mara"]
	torso.position.y=absf(sin(stride*7.0))*.07
	if kind=="hound":
		var chasing:=offset.length()>3.2 and warning<0
		var crouch:=1.-warning/.65 if warning>=0 else 0.
		torso.position.y=(absf(sin(stride*11.0))*.043 if chasing else 0.)-.13*crouch
		torso.rotation.x=-.13*crouch
		for i in hound_legs.size():
			var beat:=0. if i in [0,3] else PI
			var angle:=sin(stride*11.+beat)*.56 if chasing else -.18*crouch
			if dash>0:angle=.50 if i<2 else -.56
			hound_legs[i].rotation.x=lerpf(hound_legs[i].rotation.x,angle,1.-exp(-22.*delta))
	elif kind=="echo":
		var charge := clampf(1.0-warning/.95,0,1) if warning>=0 else 0.0
		torso.rotate_y(delta*(1.2+charge*3.0))
		echo_core.scale = Vector3.ONE*(1.0+.12*sin(stride*3.5)+charge*.7)
		for i in shards.size():
			var angle := TAU*i/shards.size()
			var radius := .74+charge*.32
			shards[i].position = Vector3(cos(angle)*radius,1.13+sin(stride*2+angle)*.25+charge*.35,sin(angle)*radius)
		charge_ring.scale = Vector3.ONE*lerpf(.12,1.0,charge)
	elif kind=="mara":
		var anticipation := clampf(1.0-warning/.65,0,1) if warning>=0 else 0.0
		var pose := 1.0 if dash>0 else anticipation
		torso.rotation.x = lerpf(torso.rotation.x,-pose*.36,1-exp(-16*delta))
		var sword_angle := -1.38 if dash>0 else .72*anticipation
		blade.rotation.x = lerpf(blade.rotation.x,sword_angle,1-exp(-18*delta))
	if dash>0:
		dash-=delta
		velocity=locked*9
		move_and_slide()
		if not struck and offset.length()<1.5:
			_damage_player(attack_damage)
			struck=true
		return
	if warning>=0:
		warning-=delta
		if warning<=0:
			warning=-1
			rune.hide()
			attack_timer=attack_cooldown
			if lunges:
				dash=.30
				struck=false
			elif offset.length()<=reach:
				_damage_player(attack_damage)
			if kind=="monk":
				for ally in get_tree().get_nodes_in_group("enemies"):
					if ally!=self and global_position.distance_to(ally.global_position)<4.2:
						ally.health=minf(ally.max_health,ally.health+6)
						ally.health_changed.emit(ally.health,ally.max_health)
		return
	if offset.length()>0.01:
		look_at(global_position+offset,Vector3.UP)
	if offset.length()>(3.2 if lunges else reach*.89):
		velocity=offset.normalized()*move_speed
		move_and_slide()
	elif attack_timer<=0:
		locked=offset.normalized()
		warning=.65 if kind!="echo" else .95
		rune.scale=Vector3.ONE if kind=="mara" else Vector3(reach,.15,reach)
		rune.show()

func take_damage(amount:float,source:Node=null,heavy:bool=false)->void:
	if kind=="knight" and not heavy and warning<0 and attack_timer<0.8:
		amount*=.45
	super.take_damage(amount,source,heavy)

