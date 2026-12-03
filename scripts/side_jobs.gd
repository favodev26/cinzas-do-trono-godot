extends Node3D

const JOBS := [
	["clinica","A última lâmpada","Clínica","Recupere a célula de energia no depósito e decida quem a recebe.","Depósito","A clínica precisa manter os pacientes vivos. O mercador oferece equipamento pela célula.","Alimentar a clínica","Vender a célula",Vector3(-5,0,5),Vector3(5,0,-4)],
	["comboio","O comboio sem bandeira","Rádio da Liga","Um comboio perdeu contato. Encontre o sinalizador atrás da muralha.","Comboio","O comboio carrega remédios para dois bairros. Só há combustível para uma rota.","Escoltar até a Liga","Abrir rota ao assentamento",Vector3(5,0,5),Vector3(-6,0,-6)],
	["armadura","O nome na armadura","Veterano","Encontre a placa de registro perdida nas galerias da nave.","Registro","O registro liga o cavaleiro a uma evacuação fracassada. O arquivo ainda pode ser recuperado.","Restituir as memórias","Apagar o registro",Vector3(-5,0,5),Vector3(5,0,-5)],
	["poco","Vozes no poço","Poço de manutenção","Siga o eco até o relé e descubra a última mensagem da engenheira.","Relé do Coro","Uma voz humana permanece presa ao relé. Seu implante pode libertá-la ou preservar o testemunho.","Libertar a voz","Preservar o testemunho",Vector3(5,0,5),Vector3(-6,0,-6)]
]
signal tracker_changed(summary: String)
var jobs:Dictionary={}
var actor:Node3D
var chapter_jobs: Array

func setup(player:Node3D,chapter:int)->void:
	actor=player
	chapter_jobs = JOBS.slice(0 if chapter==1 else 2,2 if chapter==1 else 4)
	for data in chapter_jobs:
		if CampaignState.side.has(data[0]) and CampaignState.side[data[0]]!="em curso":
			continue
		var marker:=Label3D.new()
		marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		marker.no_depth_test=true
		marker.outline_size=8
		marker.modulate=Color("#ffd492")
		marker.font_size=40
		marker.pixel_size=.006
		add_child(marker)
		jobs[marker]=data
		position_marker(marker,data)
	update_tracker()

func update_tracker() -> void:
	var lines := PackedStringArray()
	for job in chapter_jobs:
		var state: String = CampaignState.side.get(job[0], "")
		match state:
			"em curso":
				lines.append("%s → %s" % [job[1], job[4]])
			"A", "B":
				lines.append("✓ %s · %s" % [job[1], "+12 vida" if state == "A" else "+4 ataque"])
	if lines.is_empty():
		lines.append("Opcionais · Procure os losangos dourados.")
	tracker_changed.emit("\n".join(lines))

func position_marker(marker:Label3D,data:Array)->void:
	var active:=CampaignState.side.has(data[0])
	marker.position=(data[9] if active else data[8])+Vector3.UP*.95
	if active:
		var distance := Vector2(actor.position.x-marker.position.x,actor.position.z-marker.position.z).length()
		marker.text = "◆ %s  ·  %d m" % [data[4],ceili(distance)]
		marker.modulate = Color("#8cf3df")
	else:
		marker.text = "◇ " + str(data[2])
		marker.modulate = Color("#ffd492")

func _physics_process(_delta:float)->void:
	for marker in jobs.keys():
		var data:Array=jobs[marker]
		position_marker(marker,data)
		if actor.global_position.distance_to(marker.global_position)<2.25:
			marker.text+="  [E]"
			if Input.is_action_just_pressed("interact"):
				var active:=CampaignState.side.has(data[0])
				var panel:=preload("res://scripts/story_panel.gd").new()
				add_child(panel)
				var opts:Dictionary={"A":data[6]+" (+12 vida)","B":data[7]+" (+4 ataque)"} if active else {"start":"Aceitar missão","later":"Agora não"}
				panel.present(data[1],data[5] if active else data[3],opts,func(key):
					if key=="later": return
					CampaignState.side[data[0]]="em curso" if key=="start" else key
					CampaignState.save()
					if key!="start":
						jobs.erase(marker)
						marker.queue_free()
						get_parent().apply_rewards()
					update_tracker()
					)
				break
