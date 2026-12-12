extends Control
# The survey follows the same world coordinates as the generated terrain.
var land:Node3D
var actor:Node3D
signal destination_changed
const FONT:=preload("res://assets/hud/pixelify.ttf")
const PIN:=Color("#ffce7d")
const FREIGHT:=preload("res://scripts/world/grain_escort.gd")
const QUESTS:={"clinica":"A última lâmpada","comboio":"O comboio sem bandeira","armadura":"O nome na armadura","poco":"Vozes no poço","malote":"O pão de amanhã",FREIGHT.JOB:FREIGHT.MISSION}
const FRONTIER := preload("res://scripts/world/frontier.gd")
var overview := false
var town_focus := false
var scale_button := Button.new()
const INKS := [Color("#344d43"),Color("#545458"),Color("#526247"),Color("#715942")]
var relief_chart: ImageTexture
var quest_list:=VBoxContainer.new()

func _ready()->void:
	add_child(quest_list)
	quest_list.position=Vector2(24,226)
	add_child(scale_button)
	scale_button.position=Vector2(24,88)
	scale_button.focus_mode=Control.FOCUS_NONE
	scale_button.add_theme_font_override("font",FONT)
	scale_button.pressed.connect(change_scale)
	update_scale_label()
	relief_chart=make_chart()
	visibility_changed.connect(refresh_quests)
	refresh_quests()

static func tracked()->String:
	var id:String=CampaignState.valley.get("tracked_quest","")
	return id if QUESTS.has(id) and CampaignState.side.get(id)=="em curso" else ""

static func step(id:String)->Array:
	match id:
		"clinica":
			if CampaignState.valley.get("cell",false):return ["clinic","Entregue a célula a Lia"]
			if CampaignState.valley.get("cell_route","")=="convoy":
				if CampaignState.valley.get("davi_requests_ford",false) and not CampaignState.valley.get("seen_ford",false):return ["ford","Reconheça a travessia do vau"]
				return ["convoy","Fale com Davi no comboio"]
			return ["mine","Busque a célula na mina"]
		"armadura":
			if CampaignState.valley.get("record",false):return ["cathedral","Volte a falar com Alda"]
			return ["bridge","Leia o registro do pedágio"]
		"comboio":
			if CampaignState.valley.get("won_hound",false):return ["convoy","Fale com Davi sobre a carga"]
			return ["convoy","Derrote o cão de escória"]
		"malote":
			if CampaignState.valley.get("grain_note",false):return ["press","Entregue a resposta a Tomé"]
			return ["orchard","Leve o bilhete a Cida"]
		"poco":return ["ford","Investigue o relé do vau"]
		FREIGHT.JOB:
			var task:String=CampaignState.valley.get("freight",{}).get("phase","road")
			return [FREIGHT.PIN,{"ambush":"Proteja a carroça","repair":"Ajude Noé com a roda","unload":"Descarregue com Noé"}.get(task,"Acompanhe a carroça")]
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

func select_destination(id:String)->void:
	CampaignState.valley["destination"]=id
	CampaignState.valley.erase("tracked_quest")
	refresh_quests()
	queue_redraw()
	destination_changed.emit()

const NAMES={"forge":"Oficina","clinic":"Clínica","inn":"Pousada","ruin":"Aqueduto","mill":"Serraria","lodge":"Refúgio","mine":"Mina","convoy":"Comboio","depot_yard":"Pátio das Antenas","bridge":"Pedágio","ford":"Vau","cathedral":"Catedral","palace":"Palácio",
	"cais_vento":"Cais dos Ventos","milho_feira":"Banca da Alzira","orchard":"Pomar de Cida","press":"Moinho das Velas","kiln":"Forno de Cal","signal":"Farol do Cobre",
	"pines":"Pouso dos Pinheiros","cairn":"Marco dos Ausentes","reed":"Rancho do Junco","belfry":"Campanário Partido",FREIGHT.PIN:"Carroça de Noé"}
func change_scale()->void:
	town_focus=false
	overview=not overview
	update_scale_label()
	queue_redraw()
	grab_focus()

func update_scale_label()->void:
	scale_button.text="Ver arredores" if overview else "Ver mundo inteiro"

func chart_rect()->Rect2:
	return Rect2(Vector2(218,58),size-Vector2(273,124))

func chart_center()->Vector2:
	if overview or town_focus:return Vector2.ZERO
	var p:=Vector2(actor.position.x,actor.position.z)
	if maxf(absf(p.x),absf(p.y))<=48.:return Vector2.ZERO
	return p.clamp(Vector2.ONE*(-land.EXTENT+47),Vector2.ONE*(land.EXTENT-47))

func unit()->float:
	var area:=chart_rect().size
	return minf(area.x,area.y)/(land.EXTENT*2. if overview else 100.)

func at(p:Vector2)->Vector2:
	return chart_rect().get_center()+(p-chart_center())*unit()

func show_site(id:String)->bool:
	return (not overview or FRONTIER.PLACES.has(id) or id==FREIGHT.PIN) and chart_rect().grow(3).has_point(at(land.sites[id]))

func make_chart()->ImageTexture:
	var chart:=Image.create_empty(256,256,false,Image.FORMAT_RGB8)
	var relief:FastNoiseLite=land.frontier.relief
	for y in 256:
		for x in 256:
			var p:Vector2=(Vector2(x+.5,y+.5)/256.-Vector2.ONE*.5)*land.EXTENT*2.
			var n:=relief.get_noise_2d(p.x,p.y)
			var slope:=n-relief.get_noise_2d(p.x-3.,p.y-3.)
			var east:=smoothstep(-64.,64.,p.x+n*36.)
			var south:=smoothstep(-25.,25.,p.y-land.river(p.x))
			var c:Color=INKS[0].lerp(INKS[1],east).lerp(INKS[2].lerp(INKS[3],east),south)
			var ink:=.04 if fposmod(n+.8,.13)<.011 else 0.
			chart.set_pixel(x,y,c.lightened(maxf(0.,slope*.6)).darkened(clampf(.16-n*.18+ink,0.,.42)))
	return ImageTexture.create_from_image(chart)

static func opening_step()->Array:
	if CampaignState.fair_campaign():
		if not CampaignState.ending.is_empty():
			if not CampaignState.valley.get("festa_fim",false): return ["milho_feira","Comemore com Pinhão na banca da feira"]
			return ["cais_vento","Explore o vale com Pinhão" if CampaignState.valley.get("visitou_cais",false) else "Investigue o canto no sino do cais"]
		if not CampaignState.valley.get("milho",false):return ["milho_feira","Pegue o milho na banca da Alzira"]
		if CampaignState.map_choice.is_empty():return ["cathedral","Pegue o passe no arquivo da Catedral"]
		return ["palace","Leve o milho a Pinhão no palácio"]
	if not CampaignState.valley.get("bridge_memory",false) or not CampaignState.map_choice.is_empty():return []
	if not CampaignState.side.has("clinica"):
		if CampaignState.valley.get("cell",false):return ["clinic","Leve a célula a Lia"]
		return ["clinic","Encontre Ivo e Lia na clínica"]
	if CampaignState.side.get("clinica") in ["A","B"] and not CampaignState.valley.get("bridge_witness",false):
		return ["cathedral","Fale com Alda na estrada da Catedral"]
	return []

static func destination(sites:Dictionary)->String:
	var pin:String=CampaignState.valley.get("destination","")
	if sites.has(pin):return pin
	var quest:=tracked()
	if not quest.is_empty():return step(quest)[0]
	var opening:=opening_step()
	if not opening.is_empty():return opening[0]
	return "cathedral" if CampaignState.map_choice.is_empty() else "palace"

func _gui_input(event:InputEvent)->void:
	if not event is InputEventMouseButton or not event.pressed:return
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var to_world:bool=event.button_index==MOUSE_BUTTON_WHEEL_DOWN
		if overview!=to_world:change_scale()
		accept_event()
		return
	if event.button_index==MOUSE_BUTTON_RIGHT:
		CampaignState.valley.erase("destination")
	elif event.button_index==MOUSE_BUTTON_LEFT:
		if overview and at(Vector2.ZERO).distance_to(event.position)<16.:
			overview=false
			town_focus=true
			update_scale_label()
			queue_redraw()
			accept_event()
			return
		var chosen:=""
		var best:=INF
		for id:String in land.sites:
			if not show_site(id):continue
			var point:=at(land.sites[id])
			var distance:=point.distance_to(event.position)
			var width:=FONT.get_string_size(NAMES[id],HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
			var label:=Rect2(point+Vector2(6,0 if id==FREIGHT.PIN else -21),Vector2(width+4,21))
			if (distance<13 or label.has_point(event.position)) and distance<best:
				chosen=id
				best=distance
		if chosen.is_empty():return
		select_destination(chosen)
		accept_event()
		return
	else:return
	CampaignState.valley.erase("tracked_quest")
	refresh_quests()
	accept_event()
	queue_redraw()
	destination_changed.emit()
func _draw()->void:
	if land==null: return
	draw_rect(Rect2(Vector2.ZERO,size),Color("#111c22"))
	var font:=FONT
	var area:=chart_rect()
	var bg:=Color("#111c22")
	var origin:=at(Vector2.ONE*-land.EXTENT)
	var dimensions:Vector2=Vector2.ONE*land.EXTENT*2.*unit()
	var paper:=Rect2(origin,dimensions)
	var visible_paper:=paper.intersection(area)
	if visible_paper.has_area():
		var uv:=Rect2((visible_paper.position-origin)/dimensions*256.,visible_paper.size/dimensions*256.)
		draw_texture_rect_region(relief_chart,visible_paper,uv)
	var river_line:=PackedVector2Array()
	for x in range(-land.EXTENT,land.EXTENT+1,2):
		river_line.append(at(Vector2(x,land.river(x))))
	draw_polyline(river_line,Color("#548f97"),maxf(2.,4.6*unit()),true)
	for road:PackedVector2Array in land.roads:
		var line:=PackedVector2Array()
		for p in road:line.append(at(p))
		draw_polyline(line,Color("#b19870"),1.55 if overview else 2.3,true)
	var target:=destination(land.sites)
	var feet:=Vector2(actor.position.x,actor.position.z)
	land.navigation.update(feet,land.sites[target])
	var itinerary:=PackedVector2Array()
	for point:Vector2 in land.navigation.route:itinerary.append(at(point))
	if itinerary.size()>1:
		draw_polyline(itinerary,Color("#533e2b"),5.5,true)
		draw_polyline(itinerary,PIN,2.8,true)
	for p:Vector2 in land.navigation.crossings:
		var center:=at(p)
		if overview and absf(p.x)<48.:continue
		for side:int in [-1,1]:
			draw_line(center+Vector2(side*3,-4),center+Vector2(side*3,4),Color("#efe1be"),1.5,true)
	# Mask chart edges before drawing text and controls.
	draw_rect(Rect2(0,0,size.x,area.position.y),bg)
	draw_rect(Rect2(0,area.end.y,size.x,size.y-area.end.y),bg)
	draw_rect(Rect2(0,area.position.y,area.position.x,area.size.y),bg)
	draw_rect(Rect2(area.end.x,area.position.y,size.x-area.end.x,area.size.y),bg)
	draw_rect(area,Color("#8c785c"),false,1.)
	draw_string(font,Vector2(24,38),"VALE DA FUNDIÇÃO",HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color.WHEAT)
	draw_string(font,Vector2(24,68),"Norte ↑    ·    M para fechar",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.LIGHT_GRAY)
	draw_line(Vector2(24,147),Vector2(43,147),PIN,2.8,true)
	draw_string(font,Vector2(50,152),"Rota até",HORIZONTAL_ALIGNMENT_LEFT,-1,14,PIN)
	draw_string(font,Vector2(24,176),NAMES[target],HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color.WHITE)
	draw_string(font,Vector2(24,197),"%d m de percurso"%roundi(land.navigation.distance),HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.LIGHT_GRAY)
	draw_string(font,Vector2(24,size.y-24),"Clique para marcar  ·  Botão direito para limpar  ·  Roda para mudar a escala",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.LIGHT_GRAY)
	if overview:
		var town:=at(Vector2.ZERO)
		for i in FRONTIER.REGIONS.size():
			var row:=Vector2(24,size.y-170+i*24)
			draw_rect(Rect2(row,Vector2(11,11)),INKS[i].lightened(.22))
			draw_string(font,row+Vector2(18,11),FRONTIER.REGIONS[i],HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("#e1d7c6"))
		if not FRONTIER.PLACES.has(target) and target!=FREIGHT.PIN:draw_arc(town,10,0,TAU,20,PIN,1.6,true)
		draw_circle(town,5,Color.WHEAT)
		draw_string(font,town+Vector2(8,-6),"Véspera",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color.WHEAT)
	for id:String in land.sites:
		if not show_site(id):continue
		var p:=at(land.sites[id])
		if id==target:draw_arc(p,9,0,TAU,16,PIN,2,true)
		if id==FREIGHT.PIN:
			draw_rect(Rect2(p-Vector2(4,3),Vector2(8,4)),PIN)
			for side:float in [-1.,1.]:draw_circle(p+Vector2(side*3,3),1.6,PIN)
			draw_string(font,p+Vector2(7,16),NAMES[id],HORIZONTAL_ALIGNMENT_LEFT,-1,15,PIN)
			continue
		draw_circle(p,4,Color.WHEAT if CampaignState.valley.get("seen_"+id,false) else Color("#b4a68c"))
		draw_string(font,p+Vector2(7,-4),NAMES[id],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)
	var me:=at(Vector2(actor.position.x,actor.position.z))
	if area.has_point(me):
		draw_circle(me,5,Color("#6cfff0"))
		draw_arc(me,8,0,TAU,24,Color("#6cfff0"),1.5,true)
	var bar:=100 if overview else 10
	var left:=area.position+Vector2(10,area.size.y-12)
	draw_line(left,left+Vector2(bar*unit(),0),Color.WHEAT,2.)
	draw_string(font,left+Vector2(0,-4),str(bar)+" m",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color.WHEAT)
