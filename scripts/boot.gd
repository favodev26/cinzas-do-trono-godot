extends Node3D

const CHAPTERS := ["res://scenes/Main.tscn","res://scenes/Cathedral.tscn","res://scenes/Finale.tscn"]
const FONT := preload("res://assets/hud/pixelify.ttf")
var resume := Button.new()
var fresh := Button.new()
var replay := Button.new()
var flight := Button.new()
var confirm := ConfirmationDialog.new()
var loading := false
var has_campaign := false

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	CampaignState.rehearsing = false
	has_campaign = CampaignState.restore()
	var page := Control.new()
	add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var print_layer := TextureRect.new()
	page.add_child(print_layer)
	print_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	print_layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	print_layer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	print_layer.texture = preload("res://assets/festa/baleia_do_sino.webp")
	var shade := ColorRect.new()
	page.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paper := ShaderMaterial.new()
	paper.shader = preload("res://assets/story/title.gdshader")
	shade.material = paper
	var stack := VBoxContainer.new()
	page.add_child(stack)
	stack.anchor_left = .065
	stack.anchor_top = .15
	stack.add_theme_constant_override("separation",10)
	var heading := Label.new()
	stack.add_child(heading)
	heading.text = "CINZAS\nDO TRONO"
	var title_face := SystemFont.new()
	title_face.font_names = PackedStringArray(["Georgia","Cambria","serif"])
	title_face.font_weight = 700
	heading.add_theme_font_override("font",title_face)
	heading.add_theme_font_size_override("font_size",70)
	heading.add_theme_constant_override("line_spacing",-19)
	heading.modulate = Color("#ffebc6")
	var campaign_title:=Label.new()
	stack.add_child(campaign_title)
	campaign_title.text="As aventuras de Nara"
	campaign_title.add_theme_font_size_override("font_size",23)
	campaign_title.modulate=Color("#ffd490")
	var space := Control.new()
	space.custom_minimum_size.y = 22
	stack.add_child(space)
	for entry in [[flight,"Jogar A Baleia do Sino"],[resume,"Continuar no vale"],[fresh,"Novo jogo no vale"],[replay,"Rever prólogo"],[Button.new(),"Sair"]]:
		var button: Button = entry[0]
		stack.add_child(button)
		button.text = entry[1]
		button.custom_minimum_size = Vector2(240,45)
		button.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_override("font",FONT)
		button.add_theme_font_size_override("font_size",24)
		for state in ["normal","hover","pressed","disabled","focus"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color("#19282dc9") if state in ["normal","disabled"] else Color("#35474aeb")
			box.border_color = Color("#e7ae69") if state in ["hover","focus"] else Color("#72756b")
			box.border_width_left = 3
			box.content_margin_left = 17
			if state == "focus": box.draw_center = false
			button.add_theme_stylebox_override(state,box)
		if button not in [fresh,resume,replay,flight]: button.pressed.connect(get_tree().quit)
	flight.pressed.connect(func():
		if loading: return
		loading = true
		preload("res://scripts/story/baleia.gd").from_valley = false
		get_tree().call_deferred("change_scene_to_file","res://scenes/Baleia.tscn"))
	replay.visible = has_campaign
	replay.pressed.connect(func():
		if has_campaign and not loading:
			CampaignState.revisit_fair()
			_enter())
	resume.disabled = not has_campaign
	resume.pressed.connect(_enter)
	fresh.pressed.connect(_new_game)
	page.add_child(confirm)
	confirm.title = "Começar outra campanha?"
	confirm.dialog_text = "Uma nova jornada substitui o progresso atual. Os finais descobertos ficam no histórico."
	confirm.ok_button_text = "Começar de novo"
	confirm.cancel_button_text = "Manter campanha"
	confirm.confirmed.connect(_start)
	flight.grab_focus()

func _new_game() -> void:
	if has_campaign:
		confirm.popup_centered()
		confirm.get_cancel_button().grab_focus()
	else: _start()

func _start() -> void:
	CampaignState.reset()
	_enter()

func _enter() -> void:
	if loading: return
	loading = true
	get_tree().call_deferred("change_scene_to_file",CHAPTERS[CampaignState.chapter-1])

