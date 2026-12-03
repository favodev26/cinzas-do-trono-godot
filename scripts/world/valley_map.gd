extends Control
# The survey follows the same world coordinates as the generated terrain.
var land:Node3D
var actor:Node3D
signal destination_changed
const FONT:=preload("res://assets/hud/pixelify.ttf")
const PIN:=Color("#ffce7d")
const QUESTS:={"clinica":"A última lâmpada","comboio":"O comboio sem bandeira","armadura":"O nome na armadura","poco":"Vozes no poço"}
var quest_list:=VBoxContainer.new()

func _ready()->void:
	add_child(quest_list)
	quest_list.position=Vector2(32,100)
	visibility_changed.connect(refresh_quests)
	refresh_quests()

static func tracked()->String:
	var id:String=CampaignState.valley.get("tracked_quest","")
	return id if QUESTS.has(id) and CampaignState.side.get(id)=="em curso" else ""

static func step(id:String)->Array:
	match id:
		"clinica":
			if CampaignState.valley.get("cell",false):return ["clinic","Entregue a célula a Lia"]
			return ["mine","Busque a célula na mina"]
		"armadura":
			if CampaignState.valley.get("record",false):return ["cathedral","Volte a falar com Alda"]
			return ["bridge","Leia o registro do pedágio"]
		"comboio":
			if CampaignState.valley.get("won_hound",false):return ["convoy","Fale com Davi sobre a carga"]
			return ["convoy","Derrote o cão de escória"]
		"poco":return ["ford","Investigue o relé do vau"]
	return []

func refresh_quests()->void:
	if not is_visible_in_tree():return
	for child in quest_list.get_children():
		quest_list.remove_child(child)
		child.queue_free()
	for id:String in QUESTS:
		if CampaignState.side.get(id)!="em curso":continue
		var button:=Button.new()
		button.text=QUESTS[id]
		button.tooltip_text=step(id)[1]
		button.add_theme_font_override("font",FONT)
		button.modulate=PIN if tracked()==id else Color.WHITE
		button.focus_mode=Control.FOCUS_NONE
		button.pressed.connect(select_quest.bind(id))
		quest_list.add_child(button)

func select_quest(id:String)->void:
	CampaignState.valley.erase("destination")
	CampaignState.valley["tracked_quest"]=id
	refresh_quests()
	queue_redraw()
	destination_changed.emit()
const NAMES={"forge":"Oficina","clinic":"Clínica","inn":"Pousada","ruin":"Aqueduto","mill":"Serraria","lodge":"Refúgio","mine":"Mina","convoy":"Comboio","depot_yard":"Pátio das Antenas","bridge":"Pedágio","ford":"Vau","cathedral":"Catedral","palace":"Palácio"}
func at(p:Vector2)->Vector2:
	var unit:=minf(size.x*.80,size.y*.78)/96.
	return size*.5+p*unit

static func destination(sites:Dictionary)->String:
	var pin:String=CampaignState.valley.get("destination","")
	if sites.has(pin):return pin
	var quest:=tracked()
	if not quest.is_empty():return step(quest)[0]
	return "cathedral" if CampaignState.map_choice.is_empty() else "palace"

func _gui_input(event:InputEvent)->void:
	if not event is InputEventMouseButton or not event.pressed:return
	if event.button_index==MOUSE_BUTTON_RIGHT:
		CampaignState.valley.erase("destination")
	elif event.button_index==MOUSE_BUTTON_LEFT:
		var chosen:=""
		var best:=INF
		for id:String in land.sites:
			var point:=at(land.sites[id])
			var distance:=point.distance_to(event.position)
			var width:=FONT.get_string_size(NAMES[id],HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
			var label:=Rect2(point+Vector2(6,-21),Vector2(width+4,21))
			if (distance<13 or label.has_point(event.position)) and distance<best:
				chosen=id
				best=distance
		if chosen.is_empty():return
		CampaignState.valley["destination"]=chosen
	else:return
	CampaignState.valley.erase("tracked_quest")
	refresh_quests()
	accept_event()
	queue_redraw()
	destination_changed.emit()
func _draw()->void:
	if land==null: return
	draw_rect(Rect2(Vector2.ZERO,size),Color("#111c22f6"))
	var font:=FONT
	draw_string(font,Vector2(32,40),"VALE DA FUNDIÇÃO",HORIZONTAL_ALIGNMENT_LEFT,-1,25,Color.WHEAT)
	draw_string(font,Vector2(32,69),"Norte ↑     •     M para fechar",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.LIGHT_GRAY)
	draw_string(font,Vector2(32,size.y-24),"Clique em um local para marcar   ·   Botão direito para limpar",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.LIGHT_GRAY)
	var river_line:=PackedVector2Array()
	for x in range(-47,48): river_line.append(at(Vector2(x,land.river(x))))
	draw_polyline(river_line,Color("#376f76"),8,true)
	for road:PackedVector2Array in land.roads:
		var line:=PackedVector2Array()
		for p in road: line.append(at(p))
		draw_polyline(line,Color("#ab8e6b"),2,true)
	for id:String in land.sites:
		var p:=at(land.sites[id])
		if id==destination(land.sites):draw_arc(p,9,0,TAU,16,PIN,2,true)
		draw_circle(p,4,Color.WHEAT if CampaignState.valley.get("seen_"+id,false) else Color("#958b7d"))
		draw_string(font,p+Vector2(7,-4),NAMES[id],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)
	var me:=at(Vector2(actor.position.x,actor.position.z))
	draw_circle(me,7,Color("#6cfff0"))
	draw_arc(me,10,0,TAU,24,Color("#6cfff0"),1.5,true)
