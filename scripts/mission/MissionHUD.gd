extends CanvasLayer

signal restart_requested
signal restart_campaign_requested
signal start_requested
signal continue_requested
signal choice_selected(choice_id: String)

const INK := Color("#15212aee")
const MINT := Color("#85f4e6")
const GOLD := Color("#f3bd77")
const VIOLET := Color("#c69cff")
const MAGENTA := Color("#f279b6")
const MUTED := Color("#7a8d99")
const RELIQUARY := preload("res://scripts/mission/reliquary_style.gd")
const NARA_SEAL := preload("res://assets/hud/nara_pixel.png")

var _objective_label: Label
var _status_label: Label
var _side_tracker: Label
var _terminal_prompt: Label
var _boss_panel: PanelContainer
var _boss_name: Label
var _boss_state: Label
var _boss_bar: ProgressBar
var _victory_panel: PanelContainer
var _victory_text: Label
var _restart_button: Button
var _restart_campaign_button: Button
var _next: Button
var _choice_box: VBoxContainer
var _choice_ordem: Button
var _choice_liga: Button
var _choice_nara: Button
var _region: Label
var _description: Label
var _info:=preload("res://scripts/world/valley_hud.gd").new()
var _mission: PanelContainer
var _briefing_region: Label
const PIXEL_FONT:=preload("res://assets/hud/pixelify.ttf")
var _intro_open := false
var cathedral := false
var reactor := false
var _boss_tween: Tween
var _prompt_tween: Tween
var _last_objective := ""
var _has_played_intro := false

func _ready() -> void:
	var root := Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	root.add_child(_info)
	_info.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_info.actor=get_tree().get_first_node_in_group("player") as CharacterBody3D
	_mission = PanelContainer.new()
	var journal_anchor := VBoxContainer.new()
	root.add_child(journal_anchor)
	journal_anchor.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	journal_anchor.offset_left = -312
	journal_anchor.offset_right = -22
	journal_anchor.offset_top = 20
	journal_anchor.add_child(_mission)




	_mission.add_theme_stylebox_override("panel", RELIQUARY.frame(20,16))
	var journal := _stack(_mission)
	_region = _label(journal, "", 13, GOLD)
	_objective_label = _label(journal, "", 18, Color.WHITE)
	_objective_label.add_theme_font_override("font", PIXEL_FONT)
	_objective_label.custom_minimum_size.x = 250
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label = _label(journal, "", 14, MINT)
	_side_tracker = _label(journal, "", 14, Color("#d1c6ab"))
	_side_tracker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_side_tracker.hide()
	_terminal_prompt = _label(root, "", 20, MINT)
	_terminal_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_terminal_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_terminal_prompt.offset_left = -330
	_terminal_prompt.offset_right = 330
	_terminal_prompt.offset_top = -132
	_terminal_prompt.offset_bottom = -98
	var controls := _label(_info, "WASD  Mover   ·   Espaço  Pular   ·   Ctrl  Rolar   ·   J  Atacar   ·   E  Interagir", 14, Color.WHITE)
	controls.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	controls.offset_left=-270
	controls.offset_right=270
	controls.offset_top=-95
	controls.offset_bottom=-74
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_panel = PanelContainer.new()
	root.add_child(_boss_panel)
	_boss_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_boss_panel.offset_left = -210
	_boss_panel.offset_right = 210
	_boss_panel.offset_top = 20
	_boss_panel.add_theme_stylebox_override("panel", RELIQUARY.frame(25,13))
	var boss_stack := _stack(_boss_panel)
	var boss_head := HBoxContainer.new()
	boss_stack.add_child(boss_head)
	_boss_name = _label(boss_head, "ABADE DE COBRE", 21, GOLD)
	_boss_name.add_theme_font_override("font", PIXEL_FONT)
	_boss_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_state = _label(boss_head, "", 13, MINT)
	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size.y = 8
	_boss_bar.show_percentage = false
	_boss_bar.add_theme_stylebox_override("background", _box(Color("#372838"), Color.TRANSPARENT, 0))
	_boss_bar.add_theme_stylebox_override("fill", _box(MAGENTA, Color.TRANSPARENT, 0))
	boss_stack.add_child(_boss_bar)
	_engrave(_boss_bar, 5)
	_boss_panel.hide()
	_victory_panel = PanelContainer.new()
	root.add_child(_victory_panel)
	_victory_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	_victory_panel.offset_left = 38
	_victory_panel.offset_right = 475
	_victory_panel.offset_top = -140
	_victory_panel.offset_bottom = 140
	_victory_panel.add_theme_stylebox_override("panel", RELIQUARY.frame(30,23))
	var content := _stack(_victory_panel)
	content.add_theme_constant_override("separation", 10)
	var briefing_head := HBoxContainer.new()
	content.add_child(briefing_head)
	briefing_head.add_theme_constant_override("separation", 12)
	_seal(briefing_head, NARA_SEAL, Vector2(44,50))
	_briefing_region = _label(briefing_head, "", 14, GOLD)
	_victory_text = _label(content, "", 32, Color("#fff0d6"))
	_victory_text.add_theme_font_override("font", PIXEL_FONT)
	_victory_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description = _label(content, "", 16, Color("#c8d6d9"))
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_choice_box = _stack(content)
	_choice_box.add_theme_constant_override("separation", 6)
	_choice_ordem = _button(_choice_box, "Entregar mapa à Ordem do Véu (Irmã Silex)", func(): _pick_choice("ordem"))
	_choice_liga = _button(_choice_box, "Entregar mapa à Liga das Cinzas (Ivo Renn)", func(): _pick_choice("liga"))
	_choice_nara = _button(_choice_box, "Guardar o mapa consigo (Caminho livre)", func(): _pick_choice("nara"))
	_choice_box.hide()
	_next = _button(content, "Subir à Catedral", func(): continue_requested.emit())
	_restart_button = _button(content, "Começar missão", _on_restart_pressed)
	_restart_campaign_button = _button(content, "Voltar à Fundição", func(): restart_campaign_requested.emit())
	_restart_campaign_button.hide()
	_victory_panel.hide()
	root.add_theme_font_override("font",preload("res://assets/hud/pixelify.ttf"))

func add_minimap(arena:Node3D,terminal:Node3D,seals:Array[Node3D])->void:
	var minimap:=preload("res://scripts/world/minimap.gd").new()
	minimap.actor=_info.actor
	minimap.terminal=terminal
	minimap.seals=seals
	minimap.read_arena(arena)
	_info.add_child(minimap)

func set_side_tracker(summary: String) -> void:
	_side_tracker.text = summary
	_side_tracker.visible = not summary.is_empty()

func _seal(parent: Control, artwork: Texture2D, dimensions: Vector2) -> void:
	var seal := TextureRect.new()
	seal.texture = artwork
	seal.custom_minimum_size = dimensions
	seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(seal)

func _engrave(bar: ProgressBar, divisions: int) -> void:
	var engraving := preload("res://scripts/mission/vital_engraving.gd").new()
	engraving.divisions = divisions
	engraving.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(engraving)
	engraving.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _box(color: Color, accent: Color, margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = accent
	style.border_width_left = 2 if accent.a > 0.0 else 0
	if margin > 0:
		style.corner_radius_top_right = 9
		style.corner_radius_bottom_left = 6
		style.shadow_color = Color("#080e1666")
		style.shadow_size = 3
	style.content_margin_left = margin
	style.content_margin_right = margin
	style.content_margin_top = margin
	style.content_margin_bottom = margin
	return style

func _stack(parent: Control) -> VBoxContainer:
	var stack := VBoxContainer.new()
	parent.add_child(stack)
	stack.add_theme_constant_override("separation", 4)
	return stack

func _label(parent: Control, caption: String, size_px: int, color: Color) -> Label:
	var label := Label.new()
	parent.add_child(label)
	label.add_theme_font_override("font",PIXEL_FONT)
	label.text = caption
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color("#081015"))
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label

func _button(parent: Control, caption: String, action: Callable) -> Button:
	var button := Button.new()
	parent.add_child(button)
	button.text = caption
	button.custom_minimum_size.y = 38
	button.add_theme_stylebox_override("normal", _box(Color("#22454c"), MINT, 5))
	button.add_theme_stylebox_override("hover", _box(Color("#31606a"), MINT, 5))
	button.pressed.connect(action)
	return button

func set_objective(text: String) -> void:
	_objective_label.text = text
	if text != _last_objective and not _last_objective.is_empty():
		_objective_label.modulate.a = 0.0
		var slide := create_tween().set_parallel(true)
		slide.tween_property(_objective_label,"modulate:a",1.0,0.24)
		slide.tween_property(_objective_label,"position:y",_objective_label.position.y-3.0,0.24)
	_last_objective = text

func set_enemies_remaining(count: int) -> void:
	_status_label.text = "Ameaças restantes  ·  %d" % count if count > 0 else "Área segura"

func set_terminal_available(available: bool) -> void:
	_terminal_prompt.text = ("[E]  Recuperar o mapa" if cathedral else "[E]  Acionar o elevador") if available else ""
	if available and reactor:
		_terminal_prompt.text = "[E]  Acessar o núcleo"
	if available and CampaignState.fair_campaign():
		_terminal_prompt.text="[E]  Chamar Pinhão com milho" if reactor else "[E]  Retirar passe"
	if not _terminal_prompt.text.is_empty():
		if _prompt_tween and _prompt_tween.is_running(): _prompt_tween.kill()
		_terminal_prompt.scale = Vector2.ONE * 0.88
		_terminal_prompt.modulate.a = 0.0
		_prompt_tween = create_tween().set_parallel(true)
		_prompt_tween.tween_property(_terminal_prompt,"scale",Vector2.ONE,0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_prompt_tween.tween_property(_terminal_prompt,"modulate:a",1.0,0.24)

func show_boss_bar(boss_title: String, current: float, maximum: float) -> void:
	_boss_name.text = boss_title
	_boss_state.text = ""
	set_boss_health(current, maximum)
	_boss_panel.show()
	_boss_panel.modulate.a = 0.0
	_boss_panel.position.y -= 12.0
	var reveal := create_tween().set_parallel(true)
	reveal.tween_property(_boss_panel,"modulate:a",1.0,0.32)
	reveal.tween_property(_boss_panel,"position:y",_boss_panel.position.y+12.0,0.32).set_trans(Tween.TRANS_BACK)

func set_boss_health(current: float, maximum: float) -> void:
	_boss_bar.max_value = maximum
	if _boss_tween and _boss_tween.is_running(): _boss_tween.kill()
	_boss_tween = create_tween()
	_boss_tween.tween_property(_boss_bar,"value",current,0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func set_boss_core_open(exposed: bool) -> void:
	_boss_state.text = "NÚCLEO ABERTO · DANO x1.5" if exposed else ""

func hide_boss_bar() -> void:
	_boss_panel.hide()

func show_intro() -> void:
	_intro_open = true
	_region.text = "VÉSPERA   /   CATEDRAL DO VÉU" if cathedral else "VÉSPERA   /   FUNDIÇÃO"
	_briefing_region.text = _region.text
	_victory_text.text = "O coração da catedral" if cathedral else "Um sinal sob as cinzas"
	_description.text = "A Ordem trancou o mapa do reator no arquivo. Rompa os três selos e enfrente quem guarda o santuário." if cathedral else "O elevador ainda responde ao implante de Nara. Abra caminho até o terminal da Fundição."
	_choice_box.hide()
	_next.hide()
	_restart_campaign_button.hide()
	_restart_button.show()
	_restart_button.text = "Entrar na nave" if cathedral else "Começar missão"
	if cathedral and CampaignState.fair_campaign():
		_victory_text.text="Um passe para ver o rei"
		_description.text="Pinhão está no palácio. O passe de visita está neste guichê, atrás de três selos. Abra os selos com E e vença a guarda do arquivo para retirar o passe."
		_restart_button.text="Abrir o guichê"
	if not _has_played_intro:
		_victory_panel.modulate.a = 0.0
		_victory_panel.scale = Vector2(0.94,0.94)
	_info.hide()
	_mission.hide()
	_victory_panel.show()
	if not _has_played_intro:
		_has_played_intro = true
		var opening := create_tween().set_parallel(true)
		opening.tween_property(_victory_panel,"modulate:a",1.0,0.4)
		opening.tween_property(_victory_panel,"scale",Vector2.ONE,0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_restart_button.grab_focus()

func show_victory() -> void:
	_victory_text.text = "MISSÃO CONCLUÍDA"
	_description.text = "O mapa revela uma passagem sob o palácio. Nara conhece o caminho até o reator." if cathedral else "O elevador voltou a funcionar. Acima da Fundição, o arquivo da Ordem guarda o mapa do reator."
	_choice_box.hide()
	_restart_campaign_button.hide()
	_next.visible = not cathedral
	_restart_button.show()
	_restart_button.text = "Jogar novamente"
	_finish_panel()
	if not cathedral:
		_next.grab_focus()

func show_map_choice() -> void:
	_victory_text.text = "O ECO DO CORO"
	_description.text = "Nos registros do arquivo, uma instância do Coro alerta contra a Convergência total. A quem Nara entrega o mapa do reator?"
	_next.hide()
	_restart_button.hide()
	_restart_campaign_button.hide()
	_choice_box.show()
	_finish_panel()
	_choice_ordem.grab_focus()

func show_choice_epilogue(choice_id: String) -> void:
	_choice_box.hide()
	match choice_id:
		"ordem":
			_victory_text.text = "MAPA ENTREGUE À ORDEM DO VÉU"
			_description.text = "Irmã Silex mobiliza os tecnomantes da Catedral para conter o plano de Mara. A Ordem abrirá acesso ao palácio."
		"liga":
			_victory_text.text = "MAPA ENTREGUE À LIGA DAS CINZAS"
			_description.text = "Ivo Renn distribui as rotas subterrâneas entre as oficinas livres. Os bairros baixos marcharão com Nara até o reator."
		_:
			_victory_text.text = "MAPA GUARDADO COM NARA"
			_description.text = "Sem entregar o controle a nenhuma facção, Nara guarda a rota sob o palácio para decidir sozinha o destino da Rede-Lume."
	_restart_button.show()
	_restart_button.text = "Repetir Catedral"
	_next.text = "Voltar ao vale" if CampaignState.valley.has("seed") else "Descer ao reator"
	_next.show()
	_restart_campaign_button.show()
	_next.grab_focus()

func _pick_choice(choice_id: String) -> void:
	choice_selected.emit(choice_id)
	show_choice_epilogue(choice_id)

func show_defeat() -> void:
	_victory_text.text = "NARA FOI DERROTADA"
	_description.text = "Esquive dos golpes e use [K / Botão Dir.] ou [R] Ressonância para interromper ataques inimigos."
	_choice_box.hide()
	_next.hide()
	_restart_campaign_button.hide()
	_restart_button.show()
	_restart_button.text = "Tentar novamente"
	_finish_panel()

func _finish_panel() -> void:
	set_terminal_available(false)
	_boss_panel.hide()
	_info.hide()
	_mission.hide()
	_victory_panel.show()
	if _restart_button.visible:
		_restart_button.grab_focus()

func _on_restart_pressed() -> void:
	if _intro_open:
		_intro_open = false
		_victory_panel.hide()
		_info.show()
		_mission.show()
		start_requested.emit()
	else:
		restart_requested.emit()
func reactor_intro(choice:String)->void:
	reactor = true
	_region.text = "VÉSPERA   /   REATOR DA COROA"
	_briefing_region.text = _region.text
	_victory_text.text = "O último decreto"
	var aid := {"ordem":"A Ordem reforçou seu implante (+20 de vida).","liga":"A Liga afiou sua lâmina (+8 de ataque leve).","nara":"Com a rota em segredo, sua esquiva recarrega mais rápido."}
	_description.text = "Mara tenta fundir as consciências da cidade ao Coro. " + str(aid.get(choice,"")) + " Alcance o núcleo."
	_restart_button.text = "Entrar no reator"
	if CampaignState.fair_campaign():
		_region.text="VÉSPERA   /   SALÃO DO TRONO"
		_briefing_region.text=_region.text
		_victory_text.text="Audiência com um galo"
		_description.text="Pinhão está ali, no trono. Mara aponta a lista: “Audiência real começa com um duelo.” Passe por ela e pela sentinela. Depois, chegue perto de Pinhão e sacuda o milho com E."
		_restart_button.text="Entrar no salão"

