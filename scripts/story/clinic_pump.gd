extends Node3D
var wheel := Node3D.new()
var grip := Node3D.new()
var gauge := Node3D.new()
var steam := AudioStreamPlayer3D.new()
var smith_anim: AnimationPlayer
var hand: SkeletonModifier3D
var power := false
var cranking := false
var guiding := false
var guide_walk:Tween
var blanket:MeshInstance3D

func install(host) -> void:
	var land = host.land
	position = land.point(land.sites.clinic+Vector2(-1.12,1.04))
	blanket=land.rock(self,Vector3(2.92,.88,-1.58),Vector3(.69,.26,1.0),Color("#657d73"))
	land.box(self,Vector3(0,.09,0),Vector3(.82,.18,.64),land.IRON)
	land.post(self,Vector3(0,.54,0),Vector3(.50,.395,.51),Color("#476968"))
	for y:float in [.22,.63,.91]:
		land.post(self,Vector3(0,y,0),Vector3(.56,.035,.57),land.COPPER)
	land.beam(self,Vector3(0,.91,0),Vector3(0,1.10,0),.11,land.COPPER)
	land.beam(self,Vector3(0,1.10,0),Vector3(-1.37,1.10,0),.12,land.COPPER)
	add_child(gauge)
	gauge.position=Vector3(.11,1.18,.09)
	var face=land.post(self,gauge.position,Vector3(.26,.022,.26),Color("#d8caae"))
	face.rotation.x=PI/2.
	for i in 7:
		var angle:float=lerpf(.2,PI-.2,i/6.)
		var tick:=Vector3(cos(angle),sin(angle),0)
		land.beam(self,gauge.position+tick*.078+Vector3.BACK*.03,gauge.position+tick*.113+Vector3.BACK*.03,.012,Color("#587952") if i<3 else land.IRON)
	land.beam(gauge,Vector3.BACK*.042,Vector3(.086,0,.042),.016,land.IRON)
	gauge.rotation.z=2.77
	add_child(wheel)
	wheel.position = Vector3(0,.86,.32)
	var ring := TorusMesh.new()
	ring.inner_radius = .195
	ring.outer_radius = .24
	ring.rings = 20
	ring.ring_segments = 6
	var rim = land.piece(wheel,ring,Vector3.ZERO,Vector3.ONE,land.COPPER,true)
	rim.rotation.x = PI/2
	for j in 3:
		var angle := TAU*j/3.
		land.beam(wheel,Vector3.ZERO,Vector3(cos(angle),sin(angle),0)*.22,.033,land.COPPER)
	wheel.add_child(grip)
	grip.position = Vector3(.20,0,.12)
	land.beam(wheel,Vector3(.2,0,0),Vector3(.2,0,.17),.05,land.WOOD)
	add_child(steam)
	steam.stream = preload("res://assets/story/bomba.wav")
	steam.unit_size = 3.
	steam.max_distance = 16.
	steam.volume_db = -10
	steam.finished.connect(func():
		if power: steam.play())
	var sk := host.folk.ivo.node.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	smith_anim = host.walk_animator(host.folk.ivo.node)
	hand = preload("res://scripts/story/reach.gd").new()
	sk.add_child(hand)
	hand.target = grip
	hand.active = false

func tend_patient(host) -> void:
	var outcome:String=CampaignState.side.get("clinica","")
	blanket.visible=outcome not in ["A","B"]
	var site:Vector2=host.land.sites.clinic
	var boy:Node3D=host.patient
	if blanket.visible:
		boy.position=host.land.point(site)+Vector3(1.8,.79,-.20)
		boy.rotation=Vector3(-PI*.5,0,0)
		host.folk.doctor.node.position=host.land.point(site+Vector2(.94,-.74))
		host.folk.doctor.node.rotation.y=1.92
	else:
		boy.rotation=Vector3.ZERO
		if outcome=="A": boy.position=host.land.point(site+Vector2(1.32,-.33))
		else: boy.position=host.land.point(host.land.sites.inn+Vector2(-.83,.6))
		host.folk.doctor.node.position=host.land.point(site+Vector2(.25,-.5))
		host.folk.doctor.node.rotation.y=.22

func refresh(host) -> void:
	if not CampaignState.valley.get("bridge_memory",false): return
	var working_before := cranking
	var outcome:String = CampaignState.side.get("clinica","")
	if guiding:
		if outcome not in ["A","B"]:return
		guide_walk.kill()
		guiding=false
	power = outcome=="A"
	cranking = outcome not in ["A","B"]
	var ivo:Node3D = host.folk.ivo.node
	var offset := Vector2(-.94,1.92) if cranking else Vector2(.94,3.64)
	var end:Vector3=host.land.point(host.land.sites.clinic+offset)
	if working_before and not cranking:
		hand.active=false
		var heading:=end-ivo.position
		ivo.rotation.y=atan2(heading.x,heading.z)
		smith_anim.play("estrada/Marcha",.16)
		var release:=ivo.create_tween()
		release.tween_property(ivo,"position",end,1.8)
		release.tween_callback(func():smith_anim.play("Idle_FoldArms",.22))
		release.tween_property(ivo,"rotation:y",-.8,.35)
	else:
		ivo.position=end
		ivo.rotation.y = PI if cranking else -.8
		var clip := "Idle" if cranking else "Idle_FoldArms"
		if smith_anim.current_animation!=clip: smith_anim.play(clip,.25)
	hand.active = cranking
	if power and not steam.playing: steam.play()
	elif not power: steam.stop()

func lead_from(host,start:Vector3) -> void:
	var ivo:Node3D=host.folk.ivo.node
	guiding=true
	cranking=false
	hand.active=false
	ivo.position=start
	smith_anim.play("estrada/Marcha",.18)
	guide_walk=ivo.create_tween()
	var previous:=start
	var clinic:Vector2=host.land.sites.clinic
	for stop:Vector2 in [host.land.VILLAGE_SQUARE,clinic+Vector2(0,3.6),clinic+Vector2(0,2.15),clinic+Vector2(-.94,1.92)]:
		var point:Vector3=host.land.point(stop)
		var heading:=point-previous
		var duration:=maxf(.12,heading.length()/2.35)
		var yaw:=atan2(heading.x,heading.z)
		guide_walk.tween_method(func(v:float): ivo.rotation.y=lerp_angle(ivo.rotation.y,yaw,v),0.,1.,minf(.20,duration))
		guide_walk.parallel().tween_property(ivo,"position",point,duration)
		previous=point
	guide_walk.tween_callback(func():
		guiding=false
		refresh(host)
		host.update_display())

func _process(delta:float) -> void:
	if cranking: wheel.rotation.z += delta*2.4
	elif power: wheel.rotation.z += delta*7.6
	var pressure:=.64 if power else (2.17+.19*sin(wheel.rotation.z) if cranking else 2.77)
	gauge.rotation.z=lerpf(gauge.rotation.z,pressure,1.-exp(-3.*delta))
