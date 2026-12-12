extends Node3D

const ART = preload("res://scripts/story/baleia_modelos.gd")
const BIRD = preload("res://scripts/story/pinhao.gd")
const LAND = preload("res://scripts/world/valley_land.gd")
const PANEL = preload("res://scripts/story_panel.gd")
const SAVE_FILE := "user://baleia_do_sino.cfg"
const DOCK := Vector3(-2,25,33)
const TOWER := Vector3(-10,26,-34)
const NEST := Vector3(34,29,-6)
const POST := [Vector3(-32,26,-6), Vector3(26,27,24)]
const GATES := [Vector3(-5,25,17),Vector3(-20,26,0),Vector3(-10,28,-20),Vector3(14,27,-13),Vector3(12,25,14)]
const CALL = preload("res://assets/festa/canto_baleia.wav")
const REPLY = preload("res://assets/festa/eco_filhote.wav")
const CHIME = preload("res://assets/festa/boia.wav")
const SONG := [0,2,1]
const NOTES := ["Grave","Médio","Agudo"]
static var from_valley := false
var record := ConfigFile.new()
var land := LAND.new()
var boat: Node3D
var calf: Node3D
var mother: Node3D
var rig := Node3D.new()
var camera := Camera3D.new()
var tethers: Array[Node3D] = []
var gates: Array[Node3D] = []
var parcels: Array[Node3D] = []
var crew: Array[Node3D] = []
var crew_origins: Array[Vector3] = []
var crew_anims: Array[AnimationPlayer] = []
var wake: Array[MeshInstance3D] = []
var water_spout := Node3D.new()
var bell_hinge: Node3D
var belfry_roof: MeshInstance3D
var voice := AudioStreamPlayer.new()
var signal_sound := AudioStreamPlayer.new()
var compass := Label.new()
var goal_label := Label.new()
var subtitle := Label.new()
var hud := CanvasLayer.new()
var pilot := DOCK
var yaw := 0.
var speed := 0.
var clock := 0.
var cooldown := 0.
var caption_time := 0.
var reunion := 0.
var race_time := 0.
var gate_index := 0
var mode := "resgate"
var leaving := false
var next_call := 12.
var score_bar := HBoxContainer.new()
var note_keys: Array[Button] = []
var song_clock := 0.
var played_note := -1
var answer := 0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if FileAccess.file_exists(SAVE_FILE):
		if record.load(SAVE_FILE) != OK: push_warning("Não foi possível ler o diário do cais.")
	add_child(land)
	land.build(3817,16.12)
	add_child(rig)
	boat = ART.boat(rig)
	mother = ART.whale(self,3.1,ART.SEA)
	calf = ART.whale(self,1.25,Color("#598ca2"))
	_build_harbor()
	add_child(camera)
	camera.current = true
	camera.fov = 62
	camera.far = 480
	add_child(voice)
	add_child(signal_sound)
	_interface()
	if _done():
		mode = "correio" if record.get_value("porto","malote",false) else "porto"
	elif _ropes() > 0:
		pilot = TOWER+Vector3(3,0,9)
	_sync()
	rig.position = pilot
	calf.position = TOWER+Vector3(4,1.1,0) if _ropes()<2 and not _done() else pilot+Vector3(-3,1,3)
	_pose(0.)
	_view(1.)
	if mode == "resgate":
		_sound(voice,CALL,-7.)
		if record.get_value("porto","ouviu",false):
			pilot = NEST+Vector3(1,0,7)
			calf.position = pilot+Vector3.LEFT*3.
			_begin_song()
		elif _ropes()==2: _say("Nara  ·  Está solto. Vamos levar o pequeno até a mãe.",6.)
		else: _say("Nara  ·  Ouve o sino? Tem um filhote preso nos cabos. Vamos soltar os dois.",8.)
	elif mode == "porto":
		_say("Alzira  ·  O sino voltou a dar as horas. Esse último assobio foi do Pinhão.",6.)
		_port_menu.call_deferred()
	else: _say("Pinhão sacode a bolsa. Ainda tem encomenda a bordo.",4.)
	_hud_text()

func _ropes() -> int:
	return clampi(int(record.get_value("porto","cabos",0)),0,2)

func _done() -> bool:
	return record.get_value("porto","reunidos",false)

func _save() -> void:
	if record.save(SAVE_FILE) != OK: push_warning("Não foi possível gravar o diário do cais.")

func _sound(player: AudioStreamPlayer, stream: AudioStream, db: float) -> void:
	player.stream = stream
	player.volume_db = db
	player.play()

func _build_harbor() -> void:
	ART.pier(self,DOCK+Vector3(-4,-.7,1),ART.CORAL)
	for i in POST.size():
		ART.pier(self,POST[i]+Vector3(-3.8,-.7,.4),[ART.MINT,ART.BRASS][i])
	for i in 3:
		var outfit: PackedScene = preload("res://assets/district/folk/Female_Peasant.gltf") if i==1 else preload("res://assets/district/folk/Male_Peasant.gltf")
		var sailor: Node3D = outfit.instantiate()
		add_child(sailor)
		var mooring: Vector3 = DOCK if i==0 else POST[i-1]
		sailor.position = mooring+Vector3(-4.2,-.78,1.)
		sailor.rotation.y = 1.2
		var sk: Skeleton3D = sailor.find_children("*","Skeleton3D",true,false)[0]
		var head := BoneAttachment3D.new()
		sk.add_child(head)
		head.bone_name = "Head"
		BIRD.oval(head,Vector3(0,.10,.02),Vector3(.23,.29,.23),Color("#ac795e"))
		BIRD.oval(head,Vector3(0,.19,.006),Vector3(.29,.15,.27),[ART.CORAL,ART.SEA,ART.BRASS][i])
		var anim: AnimationPlayer = sailor.find_children("*","AnimationPlayer",true,false)[0]
		var walk := AnimationLibrary.new()
		walk.add_animation("Marcha",preload("res://assets/district/folk/estrada_walk.res"))
		anim.add_animation_library("cais",walk)
		anim.play("Idle_Talking")
		anim.seek(i*.46,true)
		crew_anims.append(anim)
		crew.append(sailor)
		crew_origins.append(sailor.position)
	var tower := ART.group(self,TOWER)
	for x: float in [-2.2,2.2]:
		for z: float in [-2.,2.]:
			ART.beam(tower,Vector3(x,-26,z),Vector3(x,2,z),.35,ART.NIGHT)
		for j in 4:
			ART.beam(tower,Vector3(x,-23+j*6,-2),Vector3(x,-17+j*6,2),.23,ART.BRASS)
	BIRD.piece(tower,BoxMesh.new(),Vector3(0,-14.,0),Vector3(3.85,22.,3.65),Color("#846957"))
	for y: float in [-17.,-10.,-3.]:
		BIRD.piece(tower,BoxMesh.new(),Vector3(0,y,0),Vector3(4.65,.30,4.15),ART.CREAM)
		for x: float in [-1.1,0.,1.1]:
			BIRD.piece(tower,BoxMesh.new(),Vector3(x,y-.96,1.85),Vector3(.34,1.02,.08),ART.NIGHT)
	var roof := CylinderMesh.new()
	roof.radial_segments = 4
	roof.top_radius = .19
	roof.bottom_radius = 3.76
	roof.height = 2.62
	belfry_roof = BIRD.piece(tower,roof,Vector3.UP*3.46,Vector3.ONE,ART.SEA)
	belfry_roof.rotation.y = PI/4.
	ART.beam(tower,Vector3.UP*4.68,Vector3.UP*6.65,.10,ART.BRASS)
	ART.fin(tower,PackedVector3Array([Vector3(0,6.61,0),Vector3(1.57,6.37,.13),Vector3(1.05,6.10,.09),Vector3(1.27,5.94,.14),Vector3(0,6.04,0)]),ART.CORAL)
	ART.beam(tower,Vector3(-2.5,2.1,0),Vector3(2.5,2.1,0),.50,ART.BRASS)
	var bell := CylinderMesh.new()
	bell.top_radius = .42
	bell.bottom_radius = 1.25
	bell.height = 1.65
	bell_hinge = ART.group(tower,Vector3.UP*1.92)
	BIRD.piece(bell_hinge,bell,Vector3(0,-.98,0),Vector3.ONE,ART.BRASS)
	BIRD.oval(bell_hinge,Vector3(0,-1.98,0),Vector3.ONE*.56,ART.NIGHT)
	for i in 2:
		var cable := ART.group(self)
		tethers.append(cable)
		var latch := _latch(i)
		ART.beam(cable,TOWER+Vector3(0,1.8,0),latch,.10,ART.BRASS)
		ART.beam(cable,latch,TOWER+Vector3(4,.78,float(i)-.4),.105,ART.BRASS)
		var clasp := BIRD.hoop(cable,latch,.53,.12,ART.CORAL)
		clasp.rotation.x = PI/2.
	for i in GATES.size():
		var ring := ART.group(self,GATES[i])
		var last: Vector3 = DOCK if i==0 else GATES[i-1]
		ring.look_at(GATES[i]+(GATES[i]-last).slide(Vector3.UP),Vector3.UP)
		BIRD.hoop(ring,Vector3.ZERO,3.3,.14,ART.BRASS).rotation.x = PI/2.
		for s: float in [-1.,1.]:
			ART.beam(ring,Vector3(s*3.28,0,0),Vector3(s*3.28,-1.65,.1),.11,ART.CORAL)
		gates.append(ring)
	for i in 2:
		var parcel := ART.group(boat,Vector3(-.33+.65*i,.52,.98))
		BIRD.piece(parcel,BoxMesh.new(),Vector3.ZERO,Vector3(.46,.35,.50),[ART.CREAM,ART.CORAL][i])
		BIRD.piece(parcel,BoxMesh.new(),Vector3.ZERO,Vector3(.075,.36,.51),ART.SEA)
		parcels.append(parcel)
	for i in 7:
		var ripple := BIRD.hoop(self,Vector3.ZERO,.72,.041,ART.MINT)
		ripple.hide()
		wake.append(ripple)
	mother.add_child(water_spout)
	water_spout.position = Vector3(.9,1.1,0)
	for i in 7:
		var spray := BIRD.oval(water_spout,Vector3(.07*i,.28+i*.22,(i%2-.5)*i*.14),Vector3(.13,.32,.12),ART.MINT)
		spray.rotation.z = -.08*i

func _latch(index: int) -> Vector3:
	return TOWER + (Vector3(4,1,5) if index==0 else Vector3(6,1,-4.8))

func _goal() -> Vector3:
	match mode:
		"regata": return GATES[gate_index]
		"correio": return POST[_delivery_index()]
		"resgate": return _latch(_ropes()) if _ropes()<2 else mother.to_global(Vector3(.65,-.40,2.9))
	return DOCK

func _delivery_index() -> int:
	return clampi(int(record.get_value("porto","entregas",0)),0,1)

func _sync() -> void:
	for i in tethers.size(): tethers[i].visible = not _done() and i>=_ropes()
	for i in gates.size(): gates[i].visible = mode=="regata" and i>=gate_index
	for i in parcels.size(): parcels[i].visible = mode=="correio" and i>=_delivery_index()

func _interface() -> void:
	add_child(hud)
	var margin := MarginContainer.new()
	hud.add_child(margin)
	margin.offset_left = 22
	margin.offset_top = 20
	var panel := PanelContainer.new()
	margin.add_child(panel)
	panel.add_theme_stylebox_override("panel",preload("res://scripts/mission/reliquary_style.gd").frame(15,9))
	var box := VBoxContainer.new()
	panel.add_child(box)
	var title := Label.new()
	box.add_child(title)
	title.text = "A BALEIA DO SINO"
	title.add_theme_font_override("font",preload("res://assets/hud/pixelify.ttf"))
	title.modulate = Color("#ffce83")
	box.add_child(goal_label)
	goal_label.add_theme_font_size_override("font_size",17)
	var controls := Label.new()
	box.add_child(controls)
	controls.text = "W/S ou ↑↓  ·  Voar / recuar     A/D ou ←→  ·  Virar\nE  ·  Chamado / interagir     Esc  ·  Pausa"
	controls.add_theme_font_size_override("font_size",13)
	controls.modulate = Color("#c2e3df")
	hud.add_child(compass)
	compass.add_theme_font_size_override("font_size",21)
	compass.add_theme_constant_override("outline_size",6)
	compass.modulate = Color("#ffdb8f")
	hud.add_child(subtitle)
	subtitle.anchor_top = 1.
	subtitle.anchor_bottom = 1.
	subtitle.anchor_right = 1.
	subtitle.offset_left = 22
	subtitle.offset_right = -22
	subtitle.offset_top = -90
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size",20)
	subtitle.add_theme_constant_override("outline_size",6)
	hud.add_child(score_bar)
	score_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	score_bar.offset_top = -152
	score_bar.offset_bottom = -102
	score_bar.offset_left = -213
	score_bar.offset_right = 213
	score_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	score_bar.add_theme_constant_override("separation",9)
	for i in NOTES.size():
		var button := Button.new()
		score_bar.add_child(button)
		button.text = "%d  ·  %s"%[i+1,NOTES[i]]
		button.custom_minimum_size = Vector2(122,43)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_answer_note.bind(i))
		note_keys.append(button)
	score_bar.hide()

func _say(words: String, seconds: float) -> void:
	subtitle.text = words
	caption_time = seconds

func _pose(delta: float) -> void:
	rig.position = pilot+Vector3.UP*.19*sin(clock*1.9)
	rig.rotation.y = yaw
	boat.rotation.z = lerp_angle(boat.rotation.z,_steer()*.15,1.-exp(-delta*5.))
	for fan: String in ["HeliceE","HeliceD"]:
		boat.get_node(fan).rotation.z += delta*(5.+absf(speed)*2.)
	bell_hinge.rotation.z = sin(clock*2.6)*(.12 if _ropes()<2 else .27)
	var free := _done() or mode=="canto"
	mother.position = NEST+Vector3(4.5*sin(clock*.13),2.2*sin(clock*.30),3.*cos(clock*.14))
	mother.rotation.y = .36+.26*sin(clock*.13)
	ART.swim(mother,clock*1.85)
	water_spout.scale = Vector3.ONE*maxf(.005,sin(clock*.70)*1.15)
	if mode in ["canto","reuniao"]:
		pilot = pilot.lerp(mother.to_global(Vector3(2.8,-.55,2.8)),1.-exp(-delta*2.))
		rig.position = pilot
	if free:
		var beside := mother.to_global(Vector3(-1.,-.50,2.1))
		calf.position = calf.position.lerp(beside,1.-exp(-1.15*delta))
		calf.rotation.y = lerp_angle(calf.rotation.y,mother.rotation.y,1.-exp(-delta*2.))
	elif _ropes()<2:
		calf.position = TOWER+Vector3(4,1.12+.16*sin(clock*2.),0)
		calf.rotation.y = .9
	else:
		var astern := rig.to_global(Vector3(-4.9,.65,.85))
		var step := astern-calf.position
		if step.length()>.5: calf.rotation.y = lerp_angle(calf.rotation.y,atan2(-step.z,step.x),1.-exp(-delta*3.))
		calf.position = calf.position.move_toward(astern,delta*maxf(12.,absf(speed)+4.))
	ART.swim(calf,clock*3.1,.66)
	for i in crew.size():
		var cycle := fposmod(clock+i*1.6,9.)
		var walking := cycle<2. or (cycle>=4.5 and cycle<6.5)
		var travel := clampf(cycle/2.,0.,1.)-clampf((cycle-4.5)/2.,0.,1.)
		crew[i].position = crew_origins[i]+Vector3(0,0,1.65*travel-.85)
		var facing := (0. if cycle<2. else PI) if walking else 1.42
		crew[i].rotation.y = rotate_toward(crew[i].rotation.y,facing,delta*3.)
		var clip := "cais/Marcha" if walking else "Idle_Talking"
		if crew_anims[i].current_animation!=clip: crew_anims[i].play(clip,.16)
	var since := 1.65-cooldown
	for i in wake.size():
		var ring := wake[i]
		var t := since*.96-i*.086
		ring.visible = cooldown>0 and t>0 and t<1.
		if ring.visible:
			var bow := rig.to_global(Vector3(0,1.4,-1.8))
			var dest := _goal()
			ring.global_position = bow.lerp(dest,t)
			var direction := bow.direction_to(dest)
			if direction.is_zero_approx(): direction = Vector3.FORWARD
			var up := Vector3.RIGHT if absf(direction.y)>.98 else Vector3.UP
			ring.basis = Basis.looking_at(direction,up)*Basis(Vector3.RIGHT,PI/2.)
			ring.scale = Vector3.ONE*(.4+sin(t*PI)*1.35)

func _view(blend: float) -> void:
	var target := rig.to_global(Vector3(0,3.65,8.6))
	var focus := rig.to_global(Vector3(0,1.,-4.5))
	if mode in ["canto","reuniao"]:
		target = mother.position+Vector3(2.,6.4,25.)
		focus = mother.position+Vector3(2.,-.6,2.7)
	camera.global_position = camera.global_position.lerp(target,blend)
	camera.look_at(focus,Vector3.UP)
	var roof_center := belfry_roof.global_position
	var sight := Geometry3D.get_closest_point_to_segment(roof_center,camera.global_position,rig.to_global(Vector3.UP))
	belfry_roof.visible = absf(sight.y-roof_center.y)>1.7 or Vector2(sight.x-roof_center.x,sight.z-roof_center.z).length()>3.8

func _steer() -> float:
	return float(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))

func _physics_process(delta: float) -> void:
	if leaving: return
	clock += delta
	cooldown = maxf(0.,cooldown-delta)
	caption_time -= delta
	if caption_time<=0.: subtitle.text = ""
	var previous := pilot
	if mode=="canto":
		_advance_song(delta)
	elif mode=="reuniao":
		reunion -= delta
		if reunion<=0.: _land_after_rescue()
	else:
		var throttle := float(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))-float(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
		yaw -= _steer()*delta*1.55
		speed = move_toward(speed,throttle*(16. if throttle>=0 else 7.),delta*11.)
		pilot += Vector3(-sin(yaw),0,-cos(yaw))*speed*delta
		pilot.x = clampf(pilot.x,-60.,60.)
		pilot.z = clampf(pilot.z,-62.,54.)
		var tower_gap := Vector2(pilot.x-TOWER.x,pilot.z-TOWER.z)
		if tower_gap.length()<3.3:
			tower_gap = tower_gap.normalized()*3.3 if not tower_gap.is_zero_approx() else Vector2(0,3.3)
			pilot.x = TOWER.x+tower_gap.x
			pilot.z = TOWER.z+tower_gap.y
		var goal := _goal()
		pilot.y = move_toward(pilot.y,clampf(goal.y,24.,30.),delta*3.)
		if mode=="regata":
			race_time += delta
			var gate := gates[gate_index]
			var a := gate.to_local(previous)
			var b := gate.to_local(pilot)
			if a.z*b.z<=0. and absf(a.z-b.z)>.0001:
				var cross_point := a.lerp(b,a.z/(a.z-b.z))
				if Vector2(cross_point.x,cross_point.y).length()<3.1: _pass_gate()
	_pose(delta)
	_view(1.-exp(-delta*4.8))
	_hud_text()
	if mode=="resgate" and _ropes()<2:
		next_call -= delta
		if next_call<=0.:
			_sound(voice,CALL,-12.)
			next_call = 18.

func _hud_text() -> void:
	var goal := _goal()
	var distance := roundi(pilot.distance_to(goal))
	var close := pilot.distance_to(goal)<=(12. if mode=="resgate" and _ropes()==2 else 7.)
	var action := ""
	match mode:
		"resgate":
			if _ropes()<2:
				action = "E  ·  Soltar o fecho" if close else "Encontre o fecho "+("da frente" if _ropes()==0 else "de trás")
				goal_label.text = "Liberte o filhote   ·   %d/2 cabos"%_ropes()
			else:
				action = "E  ·  Cantar com Pinhão" if close else "Leve o filhote até a mãe"
				goal_label.text = "Responda ao canto da mãe"
		"regata":
			action = "Atravesse o aro"
			goal_label.text = "Regata dos sinos   ·   %d/5   ·   %.1f s"%[gate_index,race_time]
		"correio":
			action = "E  ·  Entregar" if close else ["Cais do Faroleiro","Cais da Padeira"][_delivery_index()]
			goal_label.text = "Correio do vento   ·   %d/2 encomendas"%_delivery_index()
		"porto":
			action = "E  ·  Atracar" if close else "Voltar ao cais"
			goal_label.text = "Voo livre sobre Véspera"
		"reuniao":
			goal_label.text = "O sino tem duas vozes"
		"canto":
			goal_label.text = "Aprenda o canto da mãe" if song_clock<2.45 else "Responda com Pinhão   ·   %d/3"%answer
	compass.visible = mode not in ["canto","reuniao"]
	if not compass.visible: return
	var view := get_viewport().get_visible_rect().size
	var point := camera.unproject_position(goal)
	var behind := camera.is_position_behind(goal)
	if behind:
		var local := camera.to_local(goal)
		point = Vector2(view.x-72 if local.x>=0 else 72,view.y*.5)
	var prefix := "◆" if not behind else ("→" if point.x>view.x*.5 else "←")
	compass.text = "%s  %s  ·  %d m"%[prefix,action,distance]
	compass.reset_size()
	compass.position = (point+Vector2(-compass.size.x*.5,-27)).clamp(Vector2(14,134),view-compass.size-Vector2(16,98))

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or leaving: return
	if event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_pause()
	elif mode=="canto" and event.keycode in [KEY_1,KEY_2,KEY_3]:
		get_viewport().set_input_as_handled()
		_answer_note(event.keycode-KEY_1)
	elif event.physical_keycode==KEY_E or event.keycode==KEY_E:
		get_viewport().set_input_as_handled()
		interact()

func interact() -> void:
	if mode=="reuniao" or get_tree().paused: return
	var distance := pilot.distance_to(_goal())
	match mode:
		"resgate":
			if _ropes()<2 and distance<=7.:
				record.set_value("porto","cabos",_ropes()+1)
				_save()
				_sync()
				_sound(signal_sound,CHIME,-6.)
				_say("O cabo caiu! O outro fecho fica atrás da torre." if _ropes()==1 else "Nara  ·  Está solto! Vem na nossa esteira, pequeno. A sua mãe está ali.",5.)
			elif _ropes()==2 and distance<=12. and calf.position.distance_to(pilot)<13.:
				record.set_value("porto","ouviu",true)
				_save()
				_begin_song()
			else: _echo()
		"canto": _begin_song()
		"porto":
			if distance<=7.: _port_menu()
			else: _echo()
		"correio":
			if distance<=7.: _deliver()
			else: _echo()
		"regata": _echo()
	_hud_text()

func _begin_song() -> void:
	mode = "canto"
	speed = 0.
	song_clock = 0.
	played_note = -1
	answer = 0
	score_bar.show()
	for key in note_keys:
		key.disabled = true
		key.modulate = Color.WHITE
	_say("Nara  ·  Repara nas três notas dela, Pinhão.",3.)

func _advance_song(delta: float) -> void:
	var before := song_clock
	song_clock += delta
	var slot := floori((song_clock-.24)/.72)
	if slot>=0 and slot<SONG.size() and played_note!=slot:
		played_note = slot
		var note: int = SONG[slot]
		_tone(note)
		_say("A mãe canta   ·   "+NOTES[note],1.)
	if before<2.45 and song_clock>=2.45:
		for key in note_keys:
			key.disabled = false
			key.modulate = Color.WHITE
		_say("Sua vez. Use 1, 2 e 3 ou clique nas notas. E para ouvir de novo.",90.)

func _tone(note: int) -> void:
	for i in note_keys.size():
		note_keys[i].modulate = Color("#ffc16b") if i==note else Color("#a7c3c5")
	signal_sound.pitch_scale = [.70,.91,1.22][note]
	_sound(signal_sound,CHIME,-4.)

func _answer_note(note: int) -> void:
	if mode!="canto" or song_clock<2.45 or get_tree().paused: return
	_tone(note)
	if note!=SONG[answer]:
		_begin_song()
		song_clock = -.65
		_say("Pinhão inclina a cabeça. A mãe canta outra vez.",1.2)
		return
	answer += 1
	_say("Pinhão   ·   "+NOTES[note],1.5)
	if answer==SONG.size():
		record.set_value("porto","reunidos",true)
		_save()
		mode = "reuniao"
		reunion = 5.
		score_bar.hide()
		signal_sound.pitch_scale = 1.
		_sound(voice,CALL,-4.)
		_sound(signal_sound,REPLY,-7.)
		_say("O filhote repete as três notas da mãe. Pinhão inventa uma quarta.",5.)

func _echo() -> void:
	if cooldown>0.: return
	cooldown = 1.65
	_sound(signal_sound,REPLY,-5.)
	boat.get_node("Pinhao").winding = 1.
	get_tree().create_timer(.8,false).timeout.connect(func(): boat.get_node("Pinhao").winding=0.)
	if mode=="resgate" and _ropes()<2: _say("Piu-piu! O filhote responde do campanário. Siga os anéis do eco.",3.4)

func _panel(title: String, words: String, choices: Dictionary, callback: Callable) -> void:
	var panel := PANEL.new()
	add_child(panel)
	panel.present(title,words,choices,callback)

func _land_after_rescue() -> void:
	mode = "porto"
	_reset_dock()
	_sync()
	_port_menu()

func _reset_dock() -> void:
	pilot = DOCK
	yaw = 0.
	speed = 0.
	rig.position = pilot
	rig.rotation.y = yaw
	_view(1.)

func _port_menu() -> void:
	var best: float = record.get_value("porto","recorde",0.)
	var line := "Pinhão agora sabe o caminho pelo som. A padeira já separou as encomendas e o faroleiro pendurou cinco aros para a regata."
	if best>0.: line += "\nSeu melhor tempo é %.1f s."%best
	_panel("Cais dos Ventos",line,{"regata":"Disputar a regata dos sinos","correio":"Levar as encomendas","porto":"Voar com as baleias","sair":"Desembarcar"},func(choice):
		if choice=="sair": _exit_port(); return
		mode = choice
		if mode=="regata":
			_reset_dock()
			gate_index = 0
			race_time = 0.
			_say("Os aros soam quando o casco atravessa. Valendo!",4.)
		elif mode=="correio":
			record.set_value("porto","malote",true)
			record.set_value("porto","entregas",0)
			_save()
			_say("Primeiro, o pavio do farol. Depois, o fermento da padeira. E nada de bicar o pacote!",6.)
		_sync()
		_hud_text())

func _pass_gate() -> void:
	_sound(signal_sound,CHIME,-7.)
	gate_index += 1
	if gate_index<gates.size():
		_sync()
		return
	var best: float = record.get_value("porto","recorde",0.)
	if best==0. or race_time<best:
		best = race_time
		record.set_value("porto","recorde",best)
		_save()
	mode = "porto"
	_reset_dock()
	_sync()
	_panel("Bandeirada no cais","Pinhão bateu o sino de chegada com o bico. Tempo de %.1f s. Melhor marca de %.1f s."%[race_time,best],{"ok":"Voltar ao cais"},func(_k): _port_menu())

func _deliver() -> void:
	_sound(signal_sound,CHIME,-6.)
	if _delivery_index()==0:
		record.set_value("porto","entregas",1)
		_say("Faroleiro  ·  Um pavio! Hoje ninguém perde o rumo. A padeira te espera do outro lado.",6.)
	else:
		record.set_value("porto","malote",false)
		record.set_value("porto","entregas",0)
		record.set_value("porto","viagens",1+int(record.get_value("porto","viagens",0)))
		mode = "porto"
		_say("Padeira  ·  Fermento no ponto. Pinhão, larga o meu pão de milho! Até a próxima, Nara.",7.)
	_save()
	_sync()

func _pause() -> void:
	_panel("Diário de bordo","O cais registra os cabos soltos, as encomendas entregues e o recorde da regata.",{"voar":"Continuar voando","sair":"Desembarcar"},func(choice):
		if choice=="sair": _exit_port())

func _exit_port() -> void:
	if leaving: return
	leaving = true
	var destination := "res://scenes/Main.tscn" if from_valley else "res://scenes/Boot.tscn"
	from_valley = false
	get_tree().change_scene_to_file(destination)
