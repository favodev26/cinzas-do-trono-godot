extends Node3D
signal finished
const BIRD:=preload("res://scripts/story/pinhao.gd")
const START:=7.2
const DURATION:=23.8
var host
var bird:=BIRD.new()
var cart:Node3D
var loose_crown:Node3D
var kernel:Node3D
var camera:=Camera3D.new()
var sound:=AudioStreamPlayer.new()
var action:=Button.new()
var speaker:=Label.new()
var subtitle:=Label.new()
var elapsed:=0.
var launched:=false
var done:=false
var hero:CharacterBody3D
var ivo:Node3D
var ivo_anim:AnimationPlayer
var old_ivo:Transform3D
var sword:Node3D
var hand:SkeletonModifier3D
var sk:Skeleton3D
var skeleton_mode:Node.ProcessMode
var yaw:float
var finish_spot:=Vector3(-1.82,.12,1.52)

func begin(valley)->void:
	host=valley
	process_mode=Node.PROCESS_MODE_ALWAYS
	global_position=host.fair.global_position
	hero=host._player
	ivo=host.folk.ivo.node
	ivo_anim=ivo.find_children("*","AnimationPlayer",true,false)[0]
	old_ivo=ivo.transform
	ivo.global_position=to_global(Vector3(-1.01,.035,-.86))
	ivo.rotation.y=.12
	hero.global_position=to_global(Vector3(-2.02,.095,.87))
	hero.rotation.y=-.10
	sword=hero.find_child("Espada_Nara",true,false)
	if sword:sword.hide()
	var stand:Node3D=host.folk[host.fair.FEED].node
	var toward:Vector3=stand.global_position-to_global(finish_spot)
	yaw=atan2(-toward.x,-toward.z)
	host.overlay.hide()
	host.land.cutaway(Vector2(global_position.x,global_position.z),hero.position.y)
	add_child(camera)
	camera.near=.035
	camera.make_current()
	add_child(bird)
	bird.scale=Vector3.ONE*1.2
	var handle:=Node3D.new()
	bird.key.add_child(handle)
	handle.position=Vector3(.061,0,.098)
	sk=hero.find_children("*","Skeleton3D",true,false)[0]
	skeleton_mode=sk.process_mode
	sk.process_mode=Node.PROCESS_MODE_ALWAYS
	hand=preload("res://scripts/story/reach.gd").new()
	hand.guard_arm=true
	hand.target=handle
	sk.add_child(hand)
	cart=host.fair.make_cart(host.land)
	cart.position=Vector3(1.30,.035,-.48)
	loose_crown=BIRD.make_crown(self)
	loose_crown.scale=Vector3.ONE*1.36
	kernel=BIRD.oval(self,Vector3(1.44,.71,-.40),Vector3(.11,.073,.079),BIRD.GOLD)
	_labels()
	add_child(sound)
	sound.stream=preload("res://assets/festa/largada.wav")
	get_tree().paused=true
	sound.play()
	_frame(0.)

func _labels()->void:
	var layer:=CanvasLayer.new()
	layer.layer=20
	add_child(layer)
	var page:=Control.new()
	layer.add_child(page)
	page.mouse_filter=Control.MOUSE_FILTER_IGNORE
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var band:=ColorRect.new()
	page.add_child(band)
	band.mouse_filter=Control.MOUSE_FILTER_IGNORE
	band.color=Color("#142626ec")
	band.anchor_top=.855
	band.anchor_bottom=1.
	band.anchor_right=1.
	for label:Label in [speaker,subtitle]:
		page.add_child(label)
		label.anchor_left=.03
		label.anchor_right=.97
		label.anchor_top=.866 if label==speaker else .906
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",19 if label==speaker else 25)
		label.add_theme_constant_override("outline_size",3)
		if label==speaker:
			label.modulate=Color("#ffca71")
			label.add_theme_font_override("font",preload("res://assets/hud/pixelify.ttf"))
	var skip:=Button.new()
	page.add_child(skip)
	skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	skip.offset_left=-162
	skip.offset_right=-16
	skip.offset_top=12
	skip.text="Pular   [Esc]"
	skip.pressed.connect(finish)
	page.add_child(action)
	action.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	action.offset_left=-175
	action.offset_right=175
	action.offset_top=-166
	action.offset_bottom=-115
	action.text="E     Dar corda no Pinhão"
	action.add_theme_font_size_override("font_size",22)
	action.pressed.connect(start_race)
	action.hide()

func _input(event:InputEvent)->void:
	if done:return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		finish()
	elif action.visible and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		start_race()

func start_race()->void:
	if done or launched or elapsed<START:return
	launched=true
	action.hide()
	sound.stream=preload("res://assets/festa/coroacao.wav")
	sound.play()

func _process(delta:float)->void:
	if done or not is_instance_valid(host):return
	elapsed=elapsed+delta if launched else minf(START,elapsed+delta)
	if elapsed>=DURATION:finish()
	else:_frame(delta)

func _view(eye:Vector3,focus:Vector3,lens:float)->void:
	camera.position=eye
	camera.look_at(to_global(focus),Vector3.UP)
	camera.fov=lens

func _line(who:String,words:String)->void:
	speaker.text=who
	subtitle.text=words

func _frame(delta:float)->void:
	var t:=maxf(0.,elapsed-START)
	var run:=smoothstep(1.1,3.22,t)
	var hop:=clampf((t-3.22)/.86,0.,1.)
	var depart:=clampf((t-8.95)/3.2,0.,1.)
	cart.position=Vector3(1.30+.63*depart,.035,-.48-8.1*depart*depart)
	for wheel:Node3D in cart.get_node("Rodas").get_children():wheel.rotation.x=-32.*depart*depart
	var start:=Vector3(-1.76,.49,.08)
	var landing:=cart.position+Vector3(-.11,.61,.04)
	bird.position=start.lerp(Vector3(.40,.052,.01),run).lerp(landing,hop)+Vector3.UP*sin(PI*hop)*.82
	bird.rotation.y=lerp_angle(0.,.97,smoothstep(5.1,6.3,t))
	bird.winding=1.-smoothstep(.8,1.2,t) if launched else 0.
	hand.influence=smoothstep(2.8,4.1,elapsed)*(1.-smoothstep(.83,1.24,t))
	hero.global_position=to_global(Vector3(-2.02,.095,.87).lerp(finish_spot,smoothstep(1.4,3.2,t)))
	bird.stride=smoothstep(.88,1.22,t)*(1.-smoothstep(3.9,4.24,t))
	bird.peck=smoothstep(3.9,4.27,t)*(1.-smoothstep(4.35,4.72,t))
	var flip:=clampf((t-4.20)/.66,0.,1.)
	loose_crown.position=Vector3(1.46,.68,-.43).lerp(landing+Vector3(.24,.99,0),flip)+Vector3.UP*sin(flip*PI)*.68
	loose_crown.rotation.z=.13*(1.-flip)-TAU*flip
	loose_crown.visible=flip<1.
	bird.crown.visible=flip>=1.
	kernel.visible=t<4.3
	action.visible=not launched and elapsed>=START
	ivo_anim.advance(delta)
	hero._animation.advance(delta)
	if not launched:
		if elapsed<3.36:
			_view(Vector3(-.08,1.72,3.25),Vector3(-1.0,1.09,.04),47)
			_line("CORRIDA DE INVENTOS  ·  FEIRA DE VÉSPERA","Ivo: Nara, seu galo sabe correr?" if elapsed>.6 else "Pinhão, rei por engano")
		else:
			_view(Vector3(-.34,1.56,1.73),bird.position+Vector3(.03,.68,.05),43)
			_line("NARA","Sabe. O difícil é fazer ele parar." if elapsed<START else "Pronto, Pinhão?")
	elif t<3.22:
		_view(Vector3(-.65+run*1.55,.94,2.16),bird.position+Vector3(.08,.57,0),43)
		_line("LARGADA","[A chave gira. Pinhão dispara.]")
	elif t<5.5:
		_view(Vector3(2.75,1.64,1.66),Vector3(1.22,1.04+.43*sin(PI*hop)+.32*smoothstep(3.22,4.24,t),-.41),51)
		_line("","[Pinhão bica o milho dentro da coroa.]")
	elif t<9.15:
		_view(cart.position+Vector3(1.78,1.42,1.44),bird.position+Vector3(.14,.80,0),41)
		_line("CARRUAGEM REAL","Coroa detectada! Rei a bordo. Destino: palácio!")
	elif t<11.7:
		hero.rotation.y=lerp_angle(-.27,-1.37,smoothstep(9.15,10.,t))
		_view(Vector3(-2.56,1.72,2.69),Vector3(.93,1.10,-1.00-2.0*depart),52)
		_line("PINHÃO","Cocoricó!")
	else:
		var u:=smoothstep(12.3,16.1,t)
		hero.rotation.y=lerp_angle(-1.37,yaw,u)
		host.camera.yaw=yaw
		host.camera.update_view(1.)
		var eye:Vector3=to_global(Vector3(-.24,1.66,3.46)).lerp(host.camera.global_position,u)
		var focus:Vector3=(hero.global_position+Vector3.UP*1.35).lerp(host.camera.global_position-host.camera.global_basis.z*4.,u)
		camera.global_position=eye
		camera.look_at(focus,Vector3.UP)
		camera.fov=lerpf(48.,host.camera.fov,u)
		_line("NARA","Vou buscar meu galo. Alzira, me empresta um pouco de milho?")

func finish()->void:
	if done:return
	done=true
	sound.stop()
	cart.queue_free()
	ivo.transform=old_ivo
	hero.global_position=to_global(finish_spot)
	hero.rotation.y=yaw
	hero._facing=-hero.global_basis.z
	hero.velocity=Vector3.ZERO
	if sword:sword.show()
	hand.active=false
	hand.queue_free()
	sk.process_mode=skeleton_mode
	host.camera.yaw=yaw
	host.camera.make_current()
	host.camera.update_view(1.)
	host.overlay.show()
	get_tree().paused=false
	finished.emit()
	queue_free()
