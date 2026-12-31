extends SceneTree
# Тести 100 миссия: godot --headless -s tests/test_missions.gd
# Месанҷад: 100 таъриф, номҳои ҷудо, №1/50/100, пайдарпайӣ,
# save/load рақами миссия (аккаунт) ва Guest бе save.

const Catalog: GDScript = preload("res://Gameplay/Missions/MissionCatalog.gd")
var failures: int = 0

func check(cond: bool, label: String) -> void:
	if cond:
		print("PASS ", label)
	else:
		failures += 1
		print("FAIL ", label)

func _init() -> void:
	var all: Array = Catalog.all_missions()
	check(all.size() == 100, "count=100")
	var names: Dictionary = {}
	var kinds: Dictionary = {}
	for m in all:
		names[String(m["title"])] = true
		kinds[String(m["kind"])] = true
		check(int(m["reward"]) > 0 and String(m["place"]) != "", "mission %d reward/place" % int(m["number"]))
	check(names.size() == 100, "unique names=100")
	check(kinds.size() >= 6, "varied kinds=%d" % kinds.size())
	for n in [1, 50, 100]:
		var m: Dictionary = Catalog.get_mission(n)
		print("MISSION ", n, " ", m["chapter_name"], " | ", m["title"], " | ", m["kind"], " | ", m["place"], " | ", m["reward"])
		check(not m.is_empty() and String(m["story"]) != "", "mission %d loads" % n)
	check(int(Catalog.get_mission(100)["reward"]) > int(Catalog.get_mission(1)["reward"]), "reward grows")

	# Save/load рақами миссия ба MissionManager бармегардад
	await process_frame
	var player: PlayerController = PlayerController.new()
	player.cash = 777
	root.add_child(player)
	var mm: MissionManager = MissionManager.new()
	root.add_child(mm)
	await process_frame
	SaveManager.set_account("google")
	SaveManager.delete_save_file()
	mm.next_mission = 50
	mm.current_mission = 49
	mm.mission_active = false
	check(SaveManager.save_game(player, mm, false), "save google")
	mm.next_mission = 1
	mm.current_mission = 0
	check(SaveManager.load_game(player, mm), "load google")
	check(mm.next_mission == 50, "mission number restored=50 (got %d)" % mm.next_mission)
	# Пайдарпайӣ: тамом кардани №50 → №51 кушода мешавад
	mm.current_mission = 50
	mm.mission_active = true
	mm.endless_active = false
	mm.player = player
	mm._complete_mission()
	check(mm.next_mission == 51, "sequential unlock 50->51")
	# Guest: ҳеҷ чиз сохранит намешавад
	SaveManager.set_account("guest")
	check(not SaveManager.save_game(player, mm, false), "guest no save")
	SaveManager.set_account("google")
	SaveManager.delete_save_file()
	print("RESULT failures=", failures)
	quit(1 if failures > 0 else 0)
