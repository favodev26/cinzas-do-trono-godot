extends Node3D
## The bridge and the workshop are the actual places in this campaign's seed.
signal finished
const LENGTH := 44.5
const CUTS: Array[float] = [5.6,10.6,17.8,23.5,30.4,36.8]
const FONT := preload("res://assets/hud/pixelify.ttf")
var host
var bridge := Vector3.ZERO
var forge := Vector3.ZERO
var clinic := Vector3.ZERO
var dawn := 6.55
var camera := Camera3D.new()
var audio := AudioStreamPlayer.new()
var memory := Node3D.new()
var bell := Node3D.new()
var chain := Node3D.new()
var link := Node3D.new()
var bench := Node3D.new()
var hammer := Node3D.new()
var tool_grip := Node3D.new()
var hand: SkeletonModifier3D
var smith_hand: SkeletonModifier3D
var filter := ColorRect.new()
var caption := Label.new()
var speaker := Label.new()
var skip := Button.new()
var elapsed := 0.
var shot := -1
var done := false
var actors := {}
var crowd := ["marta","avel","luzia"]
var guard:Node3D
var guard_was_visible := false
var hero: CharacterBody3D
var hero_anim: AnimationPlayer
var ivo: Node3D
var smith_anim: AnimationPlayer
var sword: Node3D
var skeleton_modes := {}
var workshop_yaw := -1.25

func begin(valley) -> void:
	host = valley
	process_mode = Node.PROCESS_MODE_ALWAYS
	hero = host._player
	hero_anim = hero._animation
	sword = hero.find_child("Espada_Nara",true,false)
	if sword: sword.hide()
	ivo = host.folk.ivo.node
	smith_anim = host.pump.smith_anim
	bridge = Vector3(host.land.bridge_x,.07,host.land.sites.bridge.y)
	forge = host.land.point(host.land.sites.forge)
	clinic = host.land.point(host.land.sites.clinic)
	dawn = host.land.daylight.hour
	for id:String in crowd:
		var npc:Node3D = host.folk[id].node
		actors[id] = npc.transform
		host.walkers[id].anim.play("estrada/Marcha")
		npc.show()
	guard = host.actors.get("guard")
	if is_instance_valid(guard):
		guard_was_visible = guard.visible
		guard.hide()
	add_child(camera)
	camera.near = .035
	camera.make_current()
	host.overlay.hide()
	get_tree().paused = true
	_make_props()
	_make_titles()
	add_child(audio)
	audio.stream = preload("res://assets/story/ponte.wav")
	audio.play()
	host.land.daylight.set_hour(5.2)
	host.land.daylight.environment.fog_light_color = Color("#879daf")
	host.land.daylight.environment.fog_density = .029
	host.land.bridge_cover.show()
	_frame(0.)

func _reach(actor:Node3D, point:Node3D) -> SkeletonModifier3D:
	var skeleton := actor.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	skeleton_modes[skeleton] = skeleton.process_mode
	skeleton.process_mode = Node.PROCESS_MODE_ALWAYS
	var modifier := preload("res://scripts/story/reach.gd").new()
	modifier.guard_arm = actor==hero
	skeleton.add_child(modifier)
	modifier.target = point
	return modifier

func _make_props() -> void:
	var land = host.land
	add_child(memory)
	memory.position = bridge
	memory.add_child(bell)
	bell.position = Vector3(.69,2.36,3.38)
	land.beam(memory,Vector3(1.47,2.45,2.83),Vector3(.63,2.45,3.43),.095,land.WOOD)
	var profile := [[.0,.065],[-.07,.12],[-.12,.18],[-.23,.20],[-.34,.24],[-.40,.31],[-.435,.32],[-.45,.29]]
	for i in range(1,profile.size()):
		var lo:Array=profile[i]
		var hi:Array=profile[i-1]
		var shell := CylinderMesh.new()
		shell.radial_segments=20
		shell.rings=0
		shell.top_radius=hi[1]
		shell.bottom_radius=lo[1]
		shell.height=hi[0]-lo[0]
		shell.cap_bottom=false
		land.piece(bell,shell,Vector3.UP*(hi[0]+lo[0])*.5,Vector3.ONE,land.COPPER if i not in [2,6] else Color("#d2a063"),true)
	land.beam(bell,Vector3.ZERO,Vector3(0,-.47,0),.031,land.IRON)
	land.rock(bell,Vector3(0,-.45,0),Vector3(.103,.12,.103),land.IRON)
	memory.add_child(chain)
	chain.position = Vector3(.95,1.64,-1.75)
	land.beam(memory,Vector3(1.48,1.73,-1.75),Vector3(.91,1.73,-1.75),.105,land.WOOD)
	for i in 14:
		var mesh := TorusMesh.new()
		mesh.inner_radius=.031
		mesh.outer_radius=.046
		mesh.rings=10
		mesh.ring_segments=5
		var loop = land.piece(chain,mesh,Vector3.DOWN*i*.065,Vector3(1.,1.,1.25),land.IRON,true)
		loop.rotation=Vector3(PI/2.,0,(i%2)*1.12)
	chain.add_child(link)
	link.position = Vector3.DOWN*.48
	hand = _reach(hero,link)
	hand.active = false
	add_child(bench)
	bench.position = forge+Vector3(.74,0,-.75)
	land.box(bench,Vector3(0,.70,0),Vector3(.68,.18,.52),land.IRON,true)
	land.post(bench,Vector3(0,.34,0),Vector3(.47,.34,.44),land.WOOD)
	land.box(bench,Vector3(.17,.802,.012),Vector3(.22,.015,.101),Color("#754635"))
	for x:float in [.14,.19,.24]:
		land.box(bench,Vector3(x,.812,.012),Vector3(.015,.005,.019),Color("#30272a"))
	var brass := Color("#e5b56a")
	for x:float in [-.083,.083]:
		land.box(bench,Vector3(x,.81,0),Vector3(.023,.025,.145),brass,true)
	for z:float in [-.069,.069]:
		land.box(bench,Vector3(0,.81,z),Vector3(.18,.025,.023),brass,true)
	land.box(bench,Vector3(.01,.831,0),Vector3(.021,.022,.118),land.COPPER,true)
	bench.add_child(hammer)
	hammer.position = Vector3(-.055,1.01,.29)
	land.beam(hammer,Vector3.ZERO,Vector3(0,0,-.32),.047,land.WOOD)
	land.box(hammer,Vector3(0,0,-.32),Vector3(.10,.125,.20),land.IRON,true)
	hammer.add_child(tool_grip)
	smith_hand = _reach(ivo,tool_grip)
	smith_hand.active = false

func _make_titles() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var page := Control.new()
	page.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for bottom:bool in [false,true]:
		var bar := ColorRect.new()
		bar.color = Color("#101618")
		bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
		page.add_child(bar)
		bar.anchor_right=1.
		bar.anchor_top=.87 if bottom else 0.
		bar.anchor_bottom=1. if bottom else .081
	page.add_child(filter)
	filter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	filter.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for label:Label in [speaker,caption]:
		page.add_child(label)
		label.anchor_left=.055
		label.anchor_right=.945
		label.anchor_top=.876 if label==speaker else .91
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_constant_override("outline_size",4)
		if label==speaker:
			label.add_theme_font_override("font",FONT)
			label.add_theme_font_size_override("font_size",18)
			label.modulate=Color("#ffd39a")
		else:
			label.add_theme_font_size_override("font_size",23)
	page.add_child(skip)
	skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	skip.offset_left=-188
	skip.offset_right=-22
	skip.offset_top=8
	skip.text="Pular   [Esc]"
	skip.flat=true
	skip.add_theme_font_override("font",FONT)
	skip.add_theme_font_size_override("font_size",20)
	skip.pressed.connect(finish)

func _input(event:InputEvent) -> void:
	if not done and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		finish()

func _process(delta:float) -> void:
	if not is_instance_valid(host) or done: return
	elapsed += delta
	if elapsed >= LENGTH:
		finish()
		return
	_frame(delta)

func _pose(anim:AnimationPlayer,clip:String) -> void:
	if anim.current_animation != clip: anim.play(clip,.10)

func _view(origin:Vector3,focus:Vector3,lens:float) -> void:
	camera.global_position=origin
	camera.look_at(focus,Vector3.UP)
	camera.fov=lens

func _words(who:String,line:String) -> void:
	speaker.text=who
	caption.text=line

func _frame(delta:float) -> void:
	var t := elapsed
	var current := CUTS.bsearch(t,false)
	var cut := current!=shot
	shot=current
	filter.color = Color(0,0,0,1.-smoothstep(2.95,4.9,t)) if t<5. else Color(0,0,0,0)
	if shot<=2:
		hero.position=bridge+Vector3(.59,0,-1.48)
		hero.rotation.y=-.75
		for i in crowd.size():
			var npc:Node3D=host.folk[crowd[i]].node
			npc.position=bridge+Vector3(-.67+(i%2)*.55,0,-4.8+t*.61-i*1.40)
			npc.rotation.y = 0
			host.walkers[crowd[i]].anim.advance(delta)
		bell.rotation.z = .36*sin(t*5.1)*exp(-maxf(0.,t-2.9)*.66)
		chain.rotation.x = .035*sin(t*4.2)
	match shot:
		0:
			_view(bridge+Vector3(.30,1.80,4.42+t*.045),bell.global_position+Vector3.DOWN*.22,37)
			_words("","[O sino toca duas vezes.]" if t>.36 else "")
		1:
			var pace := (t-5.6)*.61
			_view(bridge+Vector3(.78,.36,-1.95+pace),bridge+Vector3(-.5,.43,-1.40+pace),56)
			_words("PONTE DO PEDÁGIO","O dia da evacuação")
		2:
			hand.active=true
			_view(bridge+Vector3(-.34,1.39,-3.56+(t-10.6)*.07),hero.position+Vector3(.10,1.39,-.11),43)
			_words("NARA","Deixa aberto!" if t>=14.75 else "")
			if t<14.75: speaker.text=""
			filter.color=Color(.94,.96,.92,smoothstep(17.26,17.79,t))
		3:
			if cut:
				memory.hide()
				hand.active=false
				for id:String in crowd: host.folk[id].node.transform=actors[id]
				host.land.daylight.set_hour(dawn)
				host.land.buildings.forge.hide()
				hero.position=forge+Vector3(-.02,.09,.87)
				hero.rotation.y=-.58
				ivo.position=forge+Vector3(.65,.075,-.08)
				ivo.rotation.y=PI
				_pose(smith_anim,"Idle")
				smith_hand.active=true
			filter.color=Color(.94,.96,.92,1.-smoothstep(17.8,18.6,t))
			var stroke := 0.
			for beat:float in [19.25,20.48,22.0]:
				stroke += exp(-pow((t-beat+.22)/.115,2.))*.84-exp(-pow((t-beat)/.082,2.))*.47
			hammer.rotation.x=-.14+stroke
			_view(bench.global_position+Vector3(-.44,1.22,-.84-(t-17.8)*.027),bench.global_position+Vector3(0,.87,0),38)
			_words("OFICINA DE IVO","[Um martelo endireita a fivela.]" if t<21.3 else "")
		4:
			if cut:
				smith_hand.active=false
				hammer.hide()
				_pose(smith_anim,"Idle_Talking")
			ivo.rotation.y=lerp_angle(PI,-.60,smoothstep(23.5,24.32,t))
			_view(forge+Vector3(2.52,1.59,1.78+(t-23.5)*.045),forge+Vector3(.35,1.31,.29),48)
			_words("IVO","Guardei tua fivela, Nara.")
			if t>27.4:
				_view(clinic+Vector3(.75,1.45,2.45),host.pump.global_position+Vector3(0,.82,.3),44)
				host.land.buildings.clinic.hide()
				host.pump.wheel.rotation.z+=delta*maxf(.0,3.2*(29.65-t))
				host.land.clinic_light.light_energy=1.6 if t<29.65 and sin(21.*t)>.0 else 0.
				_words("CLÍNICA","[A bomba perde o ritmo e para.]")
		5:
			_view(forge+Vector3(-.55,1.66,-.30+(t-30.4)*.035),hero.position+Vector3(0,1.50,0),41)
			if t<31.9: _words("","[Estalos no implante.]")
			else: _words("IMPLANTE  ·  VOZ DE NARA","Fechem a ponte.")
		6:
			if cut:
				_pose(smith_anim,"estrada/Marcha")
				hero.position=forge+Vector3(.02,.095,1.35)
				_pose(hero_anim,"passos/Caminhar")
			var u := clampf((t-36.8)/6.1,0.,1.)
			var yard := forge+Vector3(0,.10,3.74)
			var doorway := forge+Vector3(0,.10,3.02)
			ivo.position=(forge+Vector3(.65,.09,-.08)).lerp(doorway,minf(1.,u/.42))
			if u>.42:
				var destination := clinic+Vector3(0,.08,3.55)
				ivo.position=doorway.lerp(destination,clampf((t-39.36)/5.15,0.,1.))
				var direction:=destination-doorway
				ivo.rotation.y=atan2(direction.x,direction.z)
			else: ivo.rotation.y=0.
			hero.position=(forge+Vector3(.02,.10,1.35)).lerp(yard,smoothstep(.12,.74,u))
			hero.rotation.y=lerp_angle(PI,workshop_yaw,smoothstep(.60,.95,u))
			if u>.74: _pose(hero_anim,"Idle")
			host.camera.yaw=workshop_yaw
			host.camera.update_view(1.)
			var pull := smoothstep(0.,1.,u)
			var eye:Vector3=(forge+Vector3(-1.55,1.75,5.48)).lerp(host.camera.global_position,pull)
			var end_focus:Vector3=host.camera.global_position-host.camera.global_basis.z*4.
			var focus:Vector3=(hero.position+Vector3.UP*1.30).lerp(end_focus,pull)
			_view(eye,focus,lerpf(54.,host.camera.fov,pull))
			if t<42.4: _words("IVO","Vem! A Lia não consegue girar aquilo e cuidar do menino.")
			else: _words("","")
	hero_anim.advance(delta)
	smith_anim.advance(delta)

func finish() -> void:
	if done: return
	done=true
	audio.stop()
	for id:String in crowd: host.folk[id].node.transform=actors[id]
	if is_instance_valid(guard): guard.visible=guard_was_visible
	hand.active=false
	smith_hand.active=false
	hand.queue_free()
	smith_hand.queue_free()
	for sk:Skeleton3D in skeleton_modes: sk.process_mode=skeleton_modes[sk]
	if sword: sword.show()
	hero.position=forge+Vector3(0,.10,3.74)
	hero.rotation.y=workshop_yaw
	hero._facing=-hero.transform.basis.z
	hero.velocity=Vector3.ZERO
	_pose(hero_anim,"Idle")
	host.land.daylight.set_hour(dawn)
	host.camera.yaw=workshop_yaw
	host.camera.make_current()
	host.camera.update_view(1.)
	host.land.cutaway(Vector2(hero.position.x,hero.position.z),hero.position.y,host.camera.global_position)
	host.overlay.show()
	get_tree().paused=false
	finished.emit()
	queue_free()
