extends Control

const FONT:=preload("res://assets/hud/pixelify.ttf")
const PORTRAIT:=preload("res://assets/hud/nara_pixel.png")
const ICONS:=preload("res://assets/hud/skill_slots.png")
const JUMP_ICON:=preload("res://assets/jump_button.svg")
const INK:=Color("#141521")
const STEEL:=Color("#555668")
const TEXT:=Color("#ffebcb")
const AQUA:=Color("#54e5e0")
var actor:CharacterBody3D
var health_echo:=-1.
var recovered:=0
var recovery_time:=0.0
var previous_hp:=-1
var linger:=0.
var clock:=0.

func _ready()->void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func _process(delta:float)->void:
	if not is_visible_in_tree() or not is_instance_valid(actor):return
	recovery_time=maxf(0.,recovery_time-delta)
	if previous_hp!=actor.health:
		if previous_hp>=0 and actor.health>previous_hp:
			recovered=actor.health-previous_hp
			recovery_time=1.6
		elif actor.health<previous_hp:
			recovery_time=0.
		if previous_hp>actor.health:linger=.36
		if health_echo<0 or previous_hp<actor.health:health_echo=actor.health
		previous_hp=actor.health
	linger=maxf(0,linger-delta)
	if linger==0.:health_echo=move_toward(health_echo,actor.health,actor.max_health*delta*1.6)
	clock+=delta
	if clock>=.05:
		clock=0.
		queue_redraw()

func caption(p:Vector2,s:String,pt:int,color:Color)->void:
	draw_string_outline(FONT,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,3,INK)
	draw_string(FONT,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,color)

func bevel(p:Vector2,w:int,h:int,base:Color)->void:
	draw_rect(Rect2(p+Vector2(2,0),Vector2(w-4,h)),INK)
	draw_rect(Rect2(p+Vector2(0,2),Vector2(w,h-4)),INK)
	draw_rect(Rect2(p+Vector2(2,2),Vector2(w-4,h-6)),base)
	draw_rect(Rect2(p+Vector2(4,2),Vector2(w-8,2)),STEEL.lightened(.26))
	draw_rect(Rect2(p+Vector2(2,4),Vector2(2,h-8)),STEEL)
	draw_rect(Rect2(p+Vector2(4,h-6),Vector2(w-8,2)),Color("#292a36"))

# Draw the stepped ends in horizontal bands to keep them on the pixel grid.
func gauge(p:Vector2,w:int,ratio:float,echo:float,hue:Color)->void:
	for j in 6:
		var inset:=absi(j-3)*2
		draw_rect(Rect2(p+Vector2(inset,2*j),Vector2(w-inset*2,2)),INK)
		if j==0 or j==5:continue
		var span:=w-inset*2-8
		var start:=p+Vector2(inset+4,2*j)
		draw_rect(Rect2(start,Vector2(span,2)),Color("#363646"))
		draw_rect(Rect2(start,Vector2(roundi(span*clampf(echo,0,1)*.5)*2,2)),Color("#ffe5ae"))
		var shade:=hue.lightened(.32) if j==1 else (hue.darkened(.34) if j==4 else hue)
		draw_rect(Rect2(start,Vector2(roundi(span*clampf(ratio,0,1)*.5)*2,2)),shade)

func _draw()->void:
	if not is_instance_valid(actor):return
	var top:=Vector2(20,17)
	bevel(top,62,62,Color("#41404e"))
	draw_texture_rect(PORTRAIT,Rect2(top+Vector2(5,5),Vector2(52,52)),false)
	var p:=top+Vector2(62,2)
	caption(p+Vector2(5,15),"NARA",19,TEXT)
	caption(p+Vector2(106,15),"%d/%d"%[actor.health,actor.max_health],15,Color("#ffcfca"))
	gauge(p+Vector2(-2,20),181,float(actor.health)/actor.max_health,health_echo/actor.max_health,Color("#f05b74"))
	if recovery_time>0.:
		caption(top+Vector2(4,81),"+%d PV"%recovered,16,AQUA)
	elif actor.health>0 and actor.health*3<=actor.max_health:
		caption(top+Vector2(4,81),"Vida baixa · Descanse na pousada",15,Color("#ffb0a4"))
	var charge:=1.-clampf(actor._resonance_cooldown_timer/actor.resonance_cooldown,0,1)
	gauge(p+Vector2(-2,34),137,charge,charge,AQUA)
	caption(p+Vector2(141,45),"R",13,AQUA)
	var colors: Array[Color]=[Color("#cdb78e"),Color("#ffb76a"),AQUA,Color("#d8a1ef"),Color("#dfbd83")]
	var remaining: Array=[actor._dodge_cooldown_timer,actor._heavy_cooldown_timer,actor._bolt_cooldown_timer,actor._resonance_cooldown_timer,0.]
	var limits: Array=[actor.dodge_cooldown,actor.heavy_attack_cooldown,actor.bolt_cooldown,actor.resonance_cooldown,1.]
	var origin:=Vector2(roundf(size.x*.5)-134,size.y-70)
	bevel(origin,268,62,Color("#393846"))
	for i in 5:
		var cell:=origin+Vector2(5+52*i,4)
		bevel(cell,50,42,Color("#242535"))
		var icon_rect:=Rect2(cell+Vector2(9,3),Vector2(32,32))
		if i==4:
			draw_texture_rect(JUMP_ICON,icon_rect,false,Color.WHITE if actor.is_on_floor() else Color("#8d8490"))
		else:
			draw_texture_rect_region(ICONS,icon_rect,Rect2(16*i,0,16,16))
		var fraction:=clampf(remaining[i]/limits[i],0.,1.)
		if fraction>.001:
			var height:=ceilf(17*fraction)*2.
			draw_rect(Rect2(cell+Vector2(4,36-height),Vector2(42,height)),Color("#121324cf"))
			caption(cell+Vector2(11,25),"%.1f"%remaining[i],16,TEXT)
		draw_rect(Rect2(cell+Vector2(4,36),Vector2(42*(1.-fraction),2)),colors[i])
		var key:String=["CTRL","K","Q","R","ESPAÇO"][i]
		var width:=FONT.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
		caption(cell+Vector2(roundf((50-width)*.5),52),key,14,colors[i])
