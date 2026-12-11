class_name CampaignState
extends RefCounted

const FILE := "user://campanha_v6.cfg"
static var map_choice := ""
static var cathedral_cleared := false
static var chapter := 1
static var side := {}
static var endings := {}
static var valley := {}
static var ending := ""
static var rehearsing := false

static func fair_campaign() -> bool:
	return valley.get("feira",false)

static func revisit_fair() -> void:
	var seed_value: int = valley.get("seed",3817)
	rehearsing = true
	reset()
	valley = {"seed":seed_value,"hour":10.25,"feira":true}

static func save() -> void:
	if rehearsing: return
	var cfg := ConfigFile.new()
	for pair in [["valley",valley],["chapter",chapter],["map",map_choice],["side",side],["endings",endings],["ending",ending]]:
		cfg.set_value("campaign",pair[0],pair[1])
	if cfg.save(FILE) != OK:
		push_error("Falha ao salvar campanha.")

static func restore() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(FILE) == OK and cfg.has_section_key("campaign","chapter"):
		valley = cfg.get_value("campaign","valley",{})
		chapter = clampi(int(cfg.get_value("campaign","chapter",1)),1,3)
		map_choice = str(cfg.get_value("campaign","map",""))
		cathedral_cleared = not map_choice.is_empty()
		side = cfg.get_value("campaign","side",{})
		endings = cfg.get_value("campaign","endings",{})
		ending = str(cfg.get_value("campaign","ending",""))
		return true
	return false

static func reset() -> void:
	map_choice = ""
	cathedral_cleared = false
	chapter = 1
	valley = {}
	side = {}
	ending = ""
	save()

