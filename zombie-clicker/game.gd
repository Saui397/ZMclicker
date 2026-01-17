extends Control

# --- 1. ZASOBY I STATYSTYKI ---

var gold: float = 0.0
var dna: float = 0.0
var total_clicks: int = 0
var click_strength_lvl: int = 0 

# System Poziomów
var zombie_level: int = 1
var zombies_killed_current: int = 0
var zombies_killed_needed: int = 10 

var is_boss_active: bool = false
var auto_boss_attempted: bool = false 
var boss_time_left: float = 0.0
var boss_time_limit: float = 30.0 

var zombie_current_hp: float = 10.0
var zombie_max_hp: float = 10.0

var base_gold_reward: float = 5.0
var base_dna_reward: float = 1.0

var dps_accumulator: float = 0.0

# --- 2. DANE (SŁOWNIKI) ---

var buildings = {
	"bank": { "lvl": 0, "base_cost": 100, "name": "Bank", "desc": "+1% Złota" },
	"lab": { "lvl": 0, "base_cost": 150, "name": "Laboratorium", "desc": "+1% DNA" },
	"barracks": { "lvl": 0, "base_cost": 200, "name": "Koszary", "desc": "+5% DPS Jednostek" },
	"management": { "lvl": 0, "base_cost": 500, "name": "Zarząd", "desc": "-1% Kosztu budynków" },
	"training": { "lvl": 0, "base_cost": 100, "name": "Plac Treningowy", "desc": "+5% Klik Obrażenia" }
}

var units = {
	"u1": { "lvl": 0, "base_cost": 15, "base_dmg": 1, "unlock_lvl": 1, "name": "Rekrut", "mult_upgrade": 1.0 },
	"u2": { "lvl": 0, "base_cost": 500, "base_dmg": 20, "unlock_lvl": 25, "name": "Snajper", "mult_upgrade": 1.0 },
	"u3": { "lvl": 0, "base_cost": 2500, "base_dmg": 150, "unlock_lvl": 50, "name": "Czołg", "mult_upgrade": 1.0 },
	"u4": { "lvl": 0, "base_cost": 15000, "base_dmg": 1000, "unlock_lvl": 75, "name": "Mech", "mult_upgrade": 1.0 },
	"u5": { "lvl": 0, "base_cost": 100000, "base_dmg": 5000, "unlock_lvl": 100, "name": "Bombowiec", "mult_upgrade": 1.0 }
}

# NOWOŚĆ: Rozbudowana lista ulepszeń
# val: 2.0 oznacza mnożenie x2 (podwojenie)
var upgrades = {
	# --- Ulepszenia Klikania ---
	"click_1": { "bought": false, "type": "click", "val": 2.0, "cost_g": 1000, "cost_d": 50, "req_type": "clicks", "req_val": 500, "name": "Mocne Uderzenie I" },
	
	# --- Ulepszenia Rekruta (u1) ---
	# Lv 10 (Już było)
	"u1_lvl10": { "bought": false, "type": "unit", "target": "u1", "val": 2.0, "cost_g": 500, "cost_d": 10, "req_type": "unit_lvl", "req_val": 10, "name": "Trening Rekruta (Lv 10)" },
	# Lv 25 (Nowe)
	"u1_lvl25": { "bought": false, "type": "unit", "target": "u1", "val": 2.0, "cost_g": 5000, "cost_d": 100, "req_type": "unit_lvl", "req_val": 25, "name": "Weteran (Lv 25)" },
	# Lv 50 (Nowe)
	"u1_lvl50": { "bought": false, "type": "unit", "target": "u1", "val": 2.0, "cost_g": 50000, "cost_d": 500, "req_type": "unit_lvl", "req_val": 50, "name": "Elita (Lv 50)" },
	
	# --- Ulepszenia Snajpera (u2) ---
	"u2_lvl25": { "bought": false, "type": "unit", "target": "u2", "val": 2.0, "cost_g": 15000, "cost_d": 250, "req_type": "unit_lvl", "req_val": 25, "name": "Luneta (Lv 25)" },
	"u2_lvl50": { "bought": false, "type": "unit", "target": "u2", "val": 2.0, "cost_g": 150000, "cost_d": 1000, "req_type": "unit_lvl", "req_val": 50, "name": "Kalibracja (Lv 50)" },
	
	# --- Ulepszenia Czołgu (u3) ---
	"u3_lvl25": { "bought": false, "type": "unit", "target": "u3", "val": 2.0, "cost_g": 75000, "cost_d": 500, "req_type": "unit_lvl", "req_val": 25, "name": "Pancerz (Lv 25)" },
}

# Mnożniki 
var mult_gold: float = 1.0
var mult_dna: float = 1.0
var mult_unit_dps: float = 1.0
var mult_click_dmg: float = 1.0
var mult_cost_reduction: float = 1.0
var base_click_multiplier: float = 1.0

# --- 3. PRZYPISANIE UI ---

@onready var label_gold = $PanelInfo/LabelGold
@onready var label_dna = $PanelInfo/LabelDNA
@onready var label_zombie_lvl = $ZombieButton/LabelZombieLevel
@onready var progress_bar = $ZombieButton/ProgressBar
@onready var zombie_btn = $ZombieButton
@onready var tab_container = $TabContainer

@onready var btn_boss_fight = $BtnBossFight
@onready var label_boss_timer = $ZombieButton/LabelBossTimer
@onready var btn_reset = $BtnReset
@onready var btn_click_base = $TabContainer/Ulepszenia/BtnClickBase
@onready var blood_particles = $ZombieButton/CPUParticles2D if has_node("ZombieButton/CPUParticles2D") else null

# --- 4. START GRY ---

func _ready():
	load_game() 
	if zombies_killed_current >= zombies_killed_needed:
		auto_boss_attempted = true
	spawn_zombie()
	recalculate_modifiers()
	update_ui()
	
	zombie_btn.pressed.connect(_on_zombie_clicked)
	$GameTimer.timeout.connect(_on_timer_tick)
	btn_boss_fight.pressed.connect(start_boss_fight)
	btn_boss_fight.visible = false
	label_boss_timer.visible = false
	btn_reset.pressed.connect(_on_reset_clicked)
	
	setup_shop_connections()
	if btn_click_base:
		btn_click_base.pressed.connect(buy_click_strength)
	
	var save_timer = Timer.new()
	save_timer.wait_time = 30.0
	save_timer.autostart = true
	save_timer.timeout.connect(save_game)
	add_child(save_timer)

func setup_shop_connections():
	
	connect_btn("Budynki/BtnBank", func(): buy_building("bank"))
	connect_btn("Budynki/BtnLab", func(): buy_building("lab"))
	connect_btn("Budynki/BtnBarracks", func(): buy_building("barracks"))
	connect_btn("Budynki/BtnManagement", func(): buy_building("management"))
	connect_btn("Budynki/BtnTraining", func(): buy_building("training"))
	
	connect_btn("Jednostki/BtnUnit1", func(): buy_unit("u1"))
	connect_btn("Jednostki/BtnUnit2", func(): buy_unit("u2"))
	connect_btn("Jednostki/BtnUnit3", func(): buy_unit("u3"))
	connect_btn("Jednostki/BtnUnit4", func(): buy_unit("u4"))
	connect_btn("Jednostki/BtnUnit5", func(): buy_unit("u5"))
	
	# POPRAWIONA PĘTLA
	for key in upgrades:
		var btn_name = format_btn_name(key)
		
		# ZABEZPIECZENIE: Jeśli nazwa jest pusta, pomijamy to ulepszenie
		if btn_name != "": 
			connect_btn("Ulepszenia/" + btn_name, func(): buy_upgrade(key))
func connect_btn(path: String, callable: Callable):
	if has_node("TabContainer/" + path):
		get_node("TabContainer/" + path).pressed.connect(callable)

# --- 5. GŁÓWNA PĘTLA ---

func _process(delta: float) -> void:
	if is_boss_active:
		boss_time_left -= delta
		label_boss_timer.text = "CZAS: %.1f s" % boss_time_left
		if boss_time_left <= 0:
			fail_boss_fight()
			return 
	
	var dps = calculate_total_dps()
	if dps > 0 and zombie_current_hp > 0:
		var dmg = dps * delta
		zombie_current_hp -= dmg
		dps_accumulator += dmg
		progress_bar.value = zombie_current_hp
		update_zombie_label_only()
		if zombie_current_hp <= 0:
			die()

# --- 6. LOGIKA WALKI ---

func start_boss_fight():
	is_boss_active = true
	btn_boss_fight.visible = false
	label_boss_timer.visible = true
	boss_time_left = boss_time_limit
	spawn_floating_text("BOSS!", zombie_btn.global_position, true)
	spawn_zombie() 

func fail_boss_fight():
	is_boss_active = false
	label_boss_timer.visible = false
	spawn_floating_text("BOSS UCIEKŁ!", zombie_btn.global_position, true)
	spawn_zombie() 
	update_ui() 

func spawn_zombie():
	var hp_scale = pow(1.15, zombie_level - 1)
	var base_hp = 10.0 * hp_scale
	
	if is_boss_active:
		zombie_max_hp = base_hp * 10.0
		zombie_btn.scale = Vector2(1.3, 1.3)
		zombie_btn.modulate = Color(0.8, 0, 0) 
		label_zombie_lvl.text = "BOSS POZIOMU %d" % zombie_level
	else:
		zombie_max_hp = base_hp
		zombie_btn.scale = Vector2(1.0, 1.0)
		zombie_btn.modulate = Color(randf(), randf(), randf())
	
	zombie_current_hp = zombie_max_hp
	progress_bar.max_value = zombie_max_hp
	progress_bar.value = zombie_current_hp
	update_ui_labels()

func _on_zombie_clicked():
	total_clicks += 1
	var base_dmg = 1.0 + float(click_strength_lvl)
	var final_dmg = base_dmg * mult_click_dmg * base_click_multiplier
	
	if blood_particles:
		blood_particles.restart()
		blood_particles.emitting = true
	
	take_damage_instant(final_dmg)
	spawn_floating_text(final_dmg, get_global_mouse_position(), false)
	
	if randf() < 0.02:
		var bonus = max(10, calculate_total_dps() * 30)
		gold += bonus
		spawn_floating_text("LUCKY! +%d" % int(bonus), get_global_mouse_position() + Vector2(0, -50), true)
	
	check_unlocks_visibility()

func take_damage_instant(amount):
	zombie_current_hp -= amount
	progress_bar.value = zombie_current_hp
	if zombie_current_hp <= 0:
		die()

func die():
	var earned_gold = (base_gold_reward * zombie_level) * mult_gold
	var earned_dna = (base_dna_reward * zombie_level) * mult_dna
	
	if is_boss_active:
		earned_gold *= 20.0
		earned_dna *= 20.0
		zombie_level += 1
		zombies_killed_current = 0
		auto_boss_attempted = false 
		is_boss_active = false
		label_boss_timer.visible = false
		spawn_floating_text("BOSS POKONANY!", zombie_btn.global_position, true)
	else:
		if zombies_killed_current < zombies_killed_needed:
			zombies_killed_current += 1
		
		if zombies_killed_current >= zombies_killed_needed and not auto_boss_attempted:
			gold += earned_gold
			dna += earned_dna
			auto_boss_attempted = true
			start_boss_fight()
			update_ui()
			return 

	gold += earned_gold
	dna += earned_dna
	spawn_zombie()
	update_ui()

# --- 7. SKLEP ---

func buy_click_strength():
	var cost = int(10 * pow(1.5, click_strength_lvl))
	if gold >= cost:
		gold -= cost
		click_strength_lvl += 1
		update_ui()

func buy_building(id: String):
	var b = buildings[id]
	var cost = int(b["base_cost"] * pow(1.2, b["lvl"]) * mult_cost_reduction)
	if gold >= cost:
		gold -= cost
		b["lvl"] += 1
		recalculate_modifiers()
		update_ui()

func buy_unit(id: String):
	var u = units[id]
	var cost = int(u["base_cost"] * pow(1.2, u["lvl"]))
	if gold >= cost:
		gold -= cost
		u["lvl"] += 1
		recalculate_modifiers()
		update_ui()

# ZMIANA: Mnożenie (x2) zamiast dodawania
func buy_upgrade(id: String):
	var up = upgrades[id]
	if gold >= up["cost_g"] and dna >= up["cost_d"] and not up["bought"]:
		gold -= up["cost_g"]
		dna -= up["cost_d"]
		up["bought"] = true
		
		if up["type"] == "click": 
			base_click_multiplier *= up["val"]
		elif up["type"] == "unit": 
			# Tu zmieniliśmy += na *= (Mnożenie siły jednostki)
			units[up["target"]]["mult_upgrade"] *= up["val"]
			
		recalculate_modifiers()
		update_ui()

func recalculate_modifiers():
	mult_gold = 1.0 + (buildings["bank"]["lvl"] * 0.01)
	mult_dna = 1.0 + (buildings["lab"]["lvl"] * 0.01)
	mult_unit_dps = 1.0 + (buildings["barracks"]["lvl"] * 0.05)
	var reduction = buildings["management"]["lvl"] * 0.01
	mult_cost_reduction = clamp(1.0 - reduction, 0.1, 1.0)
	mult_click_dmg = 1.0 + (buildings["training"]["lvl"] * 0.05)

func calculate_total_dps() -> float:
	var dps = 0.0
	for key in units:
		var u = units[key]
		dps += (u["lvl"] * u["base_dmg"]) * u["mult_upgrade"]
	return dps * mult_unit_dps

# --- 8. UI ---

func update_ui():
	update_ui_labels()
	check_unlocks_visibility()
	
	if not is_boss_active:
		if zombies_killed_current >= zombies_killed_needed:
			btn_boss_fight.visible = true
			btn_boss_fight.text = "SPRÓBUJ PONOWNIE\n(HP x10 | 30s)"
			var t = Time.get_ticks_msec() / 200.0
			btn_boss_fight.modulate = Color(1, 0.5 + sin(t)*0.5, 0.5 + sin(t)*0.5)
		else:
			btn_boss_fight.visible = false
	
	for key in buildings:
		var path = "TabContainer/Budynki/Btn" + get_building_btn_name(key)
		if has_node(path):
			var btn = get_node(path)
			var b = buildings[key]
			var cost = int(b["base_cost"] * pow(1.2, b["lvl"]) * mult_cost_reduction)
			btn.text = "%s (Lv %d)\nKoszt: %d" % [b["name"], b["lvl"], cost]
			btn.disabled = gold < cost

	if btn_click_base:
		var cost = int(10 * pow(1.5, click_strength_lvl))
		btn_click_base.text = "Siła Kliknięcia (+1 Base)\nLv %d | Koszt: %d G" % [click_strength_lvl, cost]
		btn_click_base.disabled = gold < cost

func check_unlocks_visibility():
	var new_units = false
	var new_upgrades = false
	
	for key in units:
		var u = units[key]
		var path = "TabContainer/Jednostki/Btn" + get_unit_btn_name(key)
		if has_node(path):
			var btn = get_node(path)
			if zombie_level < u["unlock_lvl"]:
				btn.visible = false
			else:
				btn.visible = true
				if u["lvl"] == 0: new_units = true
				var cost = int(u["base_cost"] * pow(1.2, u["lvl"]))
				var dps = u["base_dmg"] * u["mult_upgrade"] * mult_unit_dps
				btn.text = "%s (Lv %d)\nKoszt: %d G\nDPS: %.1f" % [u["name"], u["lvl"], cost, dps]
				btn.disabled = gold < cost
	
	for key in upgrades:
		var up = upgrades[key]
		var path = "TabContainer/Ulepszenia/Btn" + format_btn_name(key)
		if has_node(path):
			var btn = get_node(path)
			var visible_up = false
			if not up["bought"]:
				if up["req_type"] == "clicks" and total_clicks >= up["req_val"]: visible_up = true
				elif up["req_type"] == "unit_lvl" and units[up["target"]]["lvl"] >= up["req_val"]: visible_up = true
			
			btn.visible = visible_up
			if visible_up:
				new_upgrades = true
				btn.text = "%s (x%.0f)\nCena: %d G / %d DNA" % [up["name"], up["val"], up["cost_g"], up["cost_d"]]
				btn.disabled = (gold < up["cost_g"] or dna < up["cost_d"])

	if new_units: tab_container.set_tab_title(1, "Jednostki (!)")
	else: tab_container.set_tab_title(1, "Jednostki")
	if new_upgrades: tab_container.set_tab_title(2, "Ulepszenia (!)")
	else: tab_container.set_tab_title(2, "Ulepszenia")

# --- 9. POMOCNICZE (NAZWY PRZYCISKÓW) ---

func get_unit_btn_name(key):
	match key:
		"u1": return "Unit1"
		"u2": return "Unit2"
		"u3": return "Unit3"
		"u4": return "Unit4"
		"u5": return "Unit5"
	return ""

func get_building_btn_name(key):
	match key:
		"bank": return "Bank"
		"lab": return "Lab"
		"barracks": return "Barracks"
		"management": return "Management"
		"training": return "Training"
	return ""

# NOWOŚĆ: Automatyczne nazywanie przycisków
func format_btn_name(key: String) -> String:
	
	match key:
		"click_1": return "ClickUp1"
		# Rekrut
		"u1_lvl10": return "U1Up1" # Stara nazwa (jeśli tak nazwałeś przycisk w edytorze)
		"u1_lvl25": return "U1Lv25"
		"u1_lvl50": return "U1Lv50"
		# Snajper
		"u2_lvl25": return "U2Lv25"
		"u2_lvl50": return "U2Lv50"
		# Czołg
		"u3_lvl25": return "U3Lv25"
		# Jeśli masz więcej ulepszeń w słowniku, dopisz je tutaj!
	return ""

func update_ui_labels():
	label_gold.text = "Złoto: %d" % int(gold)
	label_dna.text = "DNA: %d" % int(dna)
	update_zombie_label_only()

func update_zombie_label_only():
	var boss_prefix = "BOSS " if is_boss_active else ""
	label_zombie_lvl.text = "%sLVL %d (%d/%d)\nHP: %d / %d" % [
		boss_prefix, zombie_level, zombies_killed_current, zombies_killed_needed, 
		int(max(0, zombie_current_hp)), int(zombie_max_hp)
	]

func spawn_floating_text(val, pos, is_crit):
	var label = Label.new()
	label.text = str(val)
	label.position = pos
	label.modulate = Color.RED if is_crit else Color.WHITE
	add_child(label)
	var tween = create_tween()
	tween.tween_property(label, "position:y", pos.y - 80, 0.6)
	tween.set_parallel(true)
	tween.tween_property(label, "modulate:a", 0.0, 0.6)
	tween.chain().tween_callback(label.queue_free)

func _on_timer_tick():
	if dps_accumulator > 1.0:
		spawn_floating_text(int(dps_accumulator), zombie_btn.global_position + Vector2(50, -50), false)
		dps_accumulator = 0.0
	update_ui()

# --- 10. SAVE / LOAD ---

func save_game():
	var save_data = {
		"gold": gold, "dna": dna, "total_clicks": total_clicks,
		"click_strength_lvl": click_strength_lvl,
		"zombie_level": zombie_level, "zombies_killed": zombies_killed_current,
		"buildings": buildings, "units": units, "upgrades": upgrades,
		"timestamp": Time.get_unix_time_from_system()
	}
	var file = FileAccess.open("user://savegame.save", FileAccess.WRITE)
	file.store_line(JSON.stringify(save_data))

func load_game():
	if not FileAccess.file_exists("user://savegame.save"): return
	var file = FileAccess.open("user://savegame.save", FileAccess.READ)
	var data = JSON.parse_string(file.get_as_text())
	if data:
		gold = data.get("gold", 0.0)
		dna = data.get("dna", 0.0)
		click_strength_lvl = data.get("click_strength_lvl", 0)
		zombie_level = data.get("zombie_level", 1)
		zombies_killed_current = data.get("zombies_killed", 0)
		total_clicks = data.get("total_clicks", 0)
		if data.has("buildings"): buildings = data["buildings"]
		if data.has("units"): units = data["units"]
		if data.has("upgrades"): upgrades = data["upgrades"]
		
		calculate_offline_earnings(data.get("timestamp", Time.get_unix_time_from_system()))

func calculate_offline_earnings(saved_time):
	var current_time = Time.get_unix_time_from_system()
	var seconds_offline = current_time - saved_time
	recalculate_modifiers()
	var dps = calculate_total_dps()
	if seconds_offline > 60 and dps > 0:
		var gold_earned = dps * seconds_offline * 0.5
		gold += gold_earned
		var popup = AcceptDialog.new()
		popup.title = "Witaj ponownie!"
		popup.dialog_text = "Nie bylo Cie %d sekund.\nZarobiles: %d zlota" % [int(seconds_offline), int(gold_earned)]
		add_child(popup)
		popup.popup_centered()

func _on_reset_clicked():
	var confirm = ConfirmationDialog.new()
	confirm.title = "UWAGA!"
	confirm.dialog_text = "Czy na pewno chcesz usunac caly postep?\nTej operacji nie da sie cofnac!"
	confirm.confirmed.connect(_perform_reset)
	add_child(confirm)
	confirm.popup_centered()

func _perform_reset():
	DirAccess.remove_absolute("user://savegame.save")
	get_tree().reload_current_scene()
