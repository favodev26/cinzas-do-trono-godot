extends Node3D
## The bridge and the workshop are the actual places in this campaign's seed.
signal finished
const LATCH := 5.2
const LENGTH := 28.2
const CUTS: Array[float] = [2.7,LATCH,10.8,13.9,17.4,19.8,23.55]
const FONT := preload("res://assets/hud/pixelify.ttf")
var host
var bridge := Vector3.ZERO
var forge := Vector3.ZERO
var clinic := Vector3.ZERO
var dawn := 6.55
var camera := Camera3D.new()
var audio := AudioStreamPlayer.new()
var wind := AudioStreamPlayer.new()
var gate := preload("res://scripts/story/toll_gate.gd").new()
var gesture := preload("res://scripts/story/nara_memory_pose.gd").new()
var second_grip := Node3D.new()
var left_hand: SkeletonModifier3D
var implant := Node3D.new()
var signal_light := OmniLight3D.new()
var workshop_key := OmniLight3D.new()
var ink := ColorRect.new()
var pull := Button.new()
var released := false
var clock := 0.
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
var luggage: Array[BoneAttachment3D] = []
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
	_pack_for_crossing()
	_make_titles()
	add_child(audio)
	audio.stream = preload("res://assets/story/ponte.wav")
	audio.play()
	add_child(wind)
	var air:AudioStreamWAV=preload("res://assets/story/vento_ponte.wav").duplicate()
	air.loop_mode=AudioStreamWAV.LOOP_FORWARD
	air.loop_end=air.get_length()*air.mix_rate
	wind.stream=air
	wind.play()
	host.land.daylight.set_hour(5.0)
	host.land.daylight.environment.fog_light_color = Color("#84979a")
	host.land.daylight.environment.fog_density = .019
	host.land.bridge_cover.show()
	_frame(0.)

func _reach(actor:Node3D, point:Node3D,side:="r") -> SkeletonModifier3D:
	var skeleton := actor.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	if not skeleton_modes.has(skeleton): skeleton_modes[skeleton] = skeleton.process_mode
	skeleton.process_mode = Node.PROCESS_MODE_ALWAYS
	var modifier := preload("res://scripts/story/reach.gd").new()
	modifier.guard_arm = actor==hero
	modifier.side = side
	skeleton.add_child(modifier)
	modifier.target = point
	return modifier

func _make_props() -> void:
	var land = host.land
	add_child(memory)
	memory.position = bridge
	memory.add_child(gate)
	gate.build(land)
	var edge := OmniLight3D.new()
	memory.add_child(edge)
	edge.position=Vector3(1.20,2.10,-3.37)
	edge.light_color=Color("#8ebbc6")
	edge.light_energy=2.8
	edge.omni_range=5.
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
	land.beam(memory,Vector3(.94,1.77,-1.75),Vector3(1.16,2.39,-2.44),.037,land.IRON)
	for i in 14:
		var mesh := TorusMesh.new()
		mesh.inner_radius=.031
		mesh.outer_radius=.046
		mesh.rings=10
		mesh.ring_segments=5
		var loop = land.piece(chain,mesh,Vector3.DOWN*i*.065,Vector3(1.,1.,1.25),land.IRON,true)
		loop.rotation=Vector3(PI/2.,0,(i%2)*1.12)
	chain.add_child(link)
	link.position = Vector3.DOWN*.37
	land.post(chain,Vector3.DOWN*.32,Vector3(.068,.082,.068),Color("#975340"))
	for band:float in [.24,.40]:
		land.post(chain,Vector3.DOWN*band,Vector3(.078,.012,.078),land.COPPER)
	chain.add_child(second_grip)
	second_grip.position=Vector3.DOWN*.23
	var skeleton:=hero.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	skeleton.add_child(gesture)
	hand = _reach(hero,link)
	hand.active = false
	left_hand = _reach(hero,second_grip,"l")
	left_hand.active=false
	add_child(implant)
	implant.add_child(signal_light)
	signal_light.light_color=Color("#6dcfd5")
	signal_light.omni_range=.68
	implant.hide()
	add_child(workshop_key)
	workshop_key.position=forge+Vector3(-.99,1.91,-.52)
	workshop_key.light_color=Color("#ffc18d")
	workshop_key.omni_range=4.3
	workshop_key.light_energy=1.35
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
	page.add_child(ink)
	ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ink.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var print_pass:=ShaderMaterial.new()
	print_pass.shader=preload("res://assets/story/bridge_ink.gdshader")
	ink.material=print_pass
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
	page.add_child(pull)
	pull.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	pull.offset_left=-145
	pull.offset_right=145
	pull.offset_top=-154
	pull.offset_bottom=-107
	pull.text="E    Puxar a corrente"
	pull.add_theme_font_size_override("font_size",22)
	for state:String in ["normal","hover","pressed","focus"]:
		var panel:=StyleBoxFlat.new()
		panel.bg_color=Color("#18292ae8") if state=="normal" else Color("#384c49")
		panel.border_color=Color("#f1c18b")
		panel.border_width_bottom=2
		pull.add_theme_stylebox_override(state,panel)
	pull.pressed.connect(release_gate)
	pull.hide()

func _pack_for_crossing() -> void:
	var land=host.land
	for i in crowd.size():
		var skeleton:=host.folk[crowd[i]].node.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		var back:=BoneAttachment3D.new()
		skeleton.add_child(back)
		back.bone_name="spine_03"
		luggage.append(back)
		var fabric:Color=[Color("#a79a78"),Color("#864a3d"),Color("#758176")][i]
		land.rock(back,Vector3(0,-.025,-.22),Vector3(.44,.52,.28),fabric)
		var roll=land.post(back,Vector3(0,.17,-.24),Vector3(.18,.245,.18),fabric.lightened(.16))
		roll.rotation.z=PI*.5
		for side:float in [-1.,1.]:
			land.beam(back,Vector3(side*.12,.18,-.24),Vector3(side*.13,-.21,-.31),.032,land.WOOD)
			land.beam(back,Vector3(side*.12,.17,-.08),Vector3(side*.10,-.20,.14),.041,land.WOOD)
		if i==0:
			land.beam(back,Vector3(-.2,-.14,-.23),Vector3(-.29,.36,-.23),.031,land.WOOD)
			land.beam(back,Vector3(-.29,.35,-.23),Vector3(-.38,.30,-.23),.016,land.IRON)
			var glow=land.rock(back,Vector3(-.38,.19,-.23),Vector3(.12,.16,.12),land.COPPER)
			glow.material_override=land.enamel(Color("#ffd294"))
			for y:float in [.10,.27]:
				land.post(back,Vector3(-.38,y,-.23),Vector3(.15,.012,.15),land.IRON)

func _clear_luggage() -> void:
	for bundle in luggage:bundle.queue_free()
	luggage.clear()

func _input(event:InputEvent) -> void:
	if not done and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		finish()
	elif not done and pull.visible and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		release_gate()

func release_gate() -> void:
	if done or released or elapsed<LATCH: return
	released=true
	pull.hide()
	audio.stream=preload("res://assets/story/corrente.wav")
	audio.play()

func _process(delta:float) -> void:
	if not is_instance_valid(host) or done: return
	clock+=delta
	elapsed=elapsed+delta if released else minf(LATCH,elapsed+delta)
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
	var previous:=shot
	shot=CUTS.bsearch(elapsed,false)
	filter.color=Color(0,0,0,1.-smoothstep(.08,.72,elapsed))
	if shot<=2:
		_bridge(delta)
	else:
		if previous<3: _wake_up()
		_workshop(delta,previous!=shot)
	hero_anim.advance(delta)
	smith_anim.advance(delta)

func _bridge(delta:float) -> void:
	var t:=elapsed
	var action:=maxf(0.,t-LATCH)
	var effort:=smoothstep(0.,.37,action)*(1.-smoothstep(2.10,2.96,action))
	var lift:=smoothstep(.32,1.65,action)
	gate.sample(lift,clock)
	chain.position=Vector3(.94,1.68-.31*effort,-1.73+.10*effort)
	chain.rotation.x=.038*sin(clock*3.)*(1.-effort)+effort*.17
	bell.rotation.z=.24*sin(clock*5.4)*exp(-maxf(0.,clock-1.7)*.88)
	hero.position=bridge+Vector3(.86-effort*.025,-effort*.045,-1.73+effort*.035)
	hero.rotation.y=-.88-.26*effort+1.18*smoothstep(2.3,4.3,action)
	gesture.effort=effort
	gesture.gaze=.30*sin(clock*.81)*(1.-effort)
	hand.active=t>=2.7
	hand.influence=smoothstep(2.7,3.5,t)*(1.-smoothstep(2.6,3.8,action))
	left_hand.active=action>0. and action<3.05
	left_hand.influence=smoothstep(0.,.33,action)*(1.-smoothstep(2.3,3.05,action))
	for i in crowd.size():
		var npc:Node3D=host.folk[crowd[i]].node
		var anim:AnimationPlayer=host.walkers[crowd[i]].anim
		var lane:float=[-.54,.06,-.35][i]
		var approach:=minf(1.,t/(2.1+i*.52))
		var walking:=maxf(0.,action-1.30-.24*i)
		var z:float=-4.9-.76*i+1.50*approach+walking*(1.52+.05*i)
		npc.position=bridge+Vector3(lane+.10*sin(walking*1.4+i),0,z)
		npc.rotation.y=.04*sin(clock*.85+i)
		_pose(anim,"estrada/Marcha" if approach<1. or walking>0. else "Idle")
		anim.advance(delta)
	match shot:
		0:
			var u:=smoothstep(0.,2.7,t)
			_view(bridge+Vector3(.40,1.80,5.22-.82*u),bridge+Vector3(.41,1.83,1.14-.52*u),46)
			_words("PONTE DO PEDÁGIO","[Dois toques de sino.]" if t>.21 else "")
		1:
			var u:=smoothstep(2.7,LATCH,t)
			_view(bridge+Vector3(-.94,1.48,.58-.32*u),bridge+Vector3(.04,1.29,-2.62),48)
			_words("","")
		2:
			pull.visible=not released
			if action>0. and action<1.30:
				_view(bridge+Vector3(1.35,1.46,-2.39),hero.position+Vector3(.005,1.30,.035),53)
			elif action<2.55:
				_view(bridge+Vector3(-1.01,1.44,.24-.17*lift),bridge+Vector3(.25,1.24,-2.27),48)
			else:
				var stride:=smoothstep(2.55,5.60,action)
				_view(bridge+Vector3(1.11,1.64,-.15+.86*stride),bridge+Vector3(-.19,1.32,-2.32+1.93*stride),50)
			if action<1.: _words("","")
			elif action<3.: _words("NARA","Deixa aberto!")
			else: _words("","")
			filter.color=Color(.90,.81,.62,smoothstep(5.30,5.59,action))

func _wake_up() -> void:
	memory.hide()
	ink.hide()
	wind.stop()
	hand.active=false
	left_hand.active=false
	_clear_luggage()
	gesture.effort=0.
	for id:String in crowd: host.folk[id].node.transform=actors[id]
	host.land.daylight.set_hour(dawn)
	host.land.buildings.forge.hide()
	hero.position=forge+Vector3(-.02,.09,.87)
	hero.rotation.y=-.58
	ivo.position=forge+Vector3(.65,.075,-.08)
	ivo.rotation.y=PI
	_pose(smith_anim,"Idle")
	smith_hand.active=true

func _workshop(delta:float,cut:bool) -> void:
	var t:=elapsed
	match shot:
		3:
			filter.color=Color(.90,.81,.62,1.-smoothstep(10.8,11.02,t))
			var stroke:=0.
			for beat:float in [11.16,12.08]:
				stroke+=exp(-pow((t-beat+.23)/.128,2.))*.91-exp(-pow((t-beat)/.082,2.))*.47
			hammer.rotation.x=-.14+stroke
			gesture.gaze=-.30
			_view(bench.global_position+Vector3(-.39,1.20,-.71-.13*smoothstep(10.8,13.9,t)),bench.global_position+Vector3(0,.86,0),38)
			_words("OFICINA DE IVO","[Batidas de martelo.]")
		4:
			if cut:
				smith_hand.active=false
				hammer.hide()
				_pose(smith_anim,"Idle_Talking")
			var u:=smoothstep(13.9,15.,t)
			ivo.rotation.y=lerp_angle(PI,-.60,u)
			gesture.gaze=lerpf(-.30,.26,u)
			_view(forge+Vector3(2.20,1.55,1.63-.18*u),forge+Vector3(.32,1.39,.31),44)
			_words("IVO","Nara? Tá me ouvindo?")
		5:
			host.land.buildings.clinic.hide()
			host.pump.wheel.rotation.z+=delta*maxf(0.,(19.39-t)*3.4)
			host.land.clinic_light.light_energy=maxf(0.,19.48-t)*(.62+.54*sin(16.*t))
			if t<18.46:
				_view(clinic+Vector3(.30,1.26,2.18-.09*smoothstep(17.4,18.46,t)),host.pump.global_position+Vector3(0,.95,.23),43)
			else:
				_view(clinic+Vector3(.37,1.52,1.94),clinic+Vector3(1.46,.96,-.91),46)
			_words("","[A bomba engasga. Silêncio.]")
		6:
			var recoil:=smoothstep(19.8,20.53,t)*(1.-smoothstep(22.45,23.50,t))
			gesture.listen=recoil
			gesture.gaze=.24-.60*recoil
			implant.show()
			implant.position=hero.position+Vector3(-.16,1.46,-.11)
			left_hand.target=implant
			left_hand.active=true
			left_hand.influence=recoil*.91
			signal_light.light_energy=recoil*(.62+.13*sin(t*19.))
			_view(forge+Vector3(-.65,1.67,-.48+.10*recoil),hero.position+Vector3(.012,1.49,-.015),37)
			if t<20.55: _words("","[Estalo no implante.]")
			else: _words("IMPLANTE  ·  VOZ DE NARA","Fechem a ponte.")
		7:
			if cut:
				gesture.listen=0.
				gesture.gaze=0.
				left_hand.active=false
				implant.hide()
				_pose(smith_anim,"estrada/Marcha")
				_pose(hero_anim,"passos/Caminhar")
			var u:=smoothstep(23.55,27.90,t)
			var step:=clampf((t-23.55)/4.18,0.,1.)
			var door:=forge+Vector3(0,.10,3.12)
			ivo.position=(forge+Vector3(.65,.075,-.08)).lerp(door,minf(1.,step/.46))
			if step>.46:
				ivo.position=door.lerp(guide_start(),(step-.46)/.54)
				ivo.rotation.y=1.77
			else: ivo.rotation.y=-.19
			hero.position=(forge+Vector3(-.02,.09,.87)).lerp(forge+Vector3(0,.10,3.74),smoothstep(.03,.82,step))
			hero.rotation.y=lerp_angle(PI,workshop_yaw,smoothstep(.54,.92,step))
			if step>.82: _pose(hero_anim,"Idle")
			host.camera.yaw=workshop_yaw
			host.camera.update_view(1.)
			var eye:Vector3=(forge+Vector3(-1.35,1.74,5.25)).lerp(host.camera.global_position,u)
			var end_focus:Vector3=host.camera.global_position-host.camera.global_basis.z*4.
			var focus:Vector3=(hero.position+Vector3.UP*1.34).lerp(end_focus,u)
			_view(eye,focus,lerpf(50.,host.camera.fov,u))
			if t<26.90: _words("IVO","A bomba parou. Vem!")
			else: _words("","")

func guide_start() -> Vector3:
	return forge+Vector3(3.6,.10,3.82)

func finish() -> void:
	if done: return
	done=true
	_clear_luggage()
	audio.stop()
	wind.stop()
	for id:String in crowd: host.folk[id].node.transform=actors[id]
	if is_instance_valid(guard): guard.visible=guard_was_visible
	hand.active=false
	left_hand.active=false
	gesture.active=false
	smith_hand.active=false
	hand.queue_free()
	left_hand.queue_free()
	gesture.queue_free()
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
