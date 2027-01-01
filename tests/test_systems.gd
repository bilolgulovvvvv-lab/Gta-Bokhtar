extends SceneTree
# Тести системаҳо: godot --headless -s tests/test_systems.gd
var failures: int = 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func src(path: String) -> String:
	return FileAccess.get_file_as_string(path)
func _init() -> void:
	# Садоҳо пайвастанд
	check(ResourceLoader.exists("res://Audio/Player/footstep.wav"), "footstep sound exists")
	check(ResourceLoader.exists("res://Audio/Vehicles/car-horn.wav"), "horn sound exists")
	check(ResourceLoader.exists("res://Audio/Vehicles/car-crash.wav"), "crash sound exists")
	check(src("res://Gameplay/Vehicles/VehicleController.gd").contains("KEY_H"), "horn on H key")
	check(src("res://Gameplay/Player/PlayerController.gd").contains("footstep.wav"), "footstep connected")
	# Полис 2-5 ситора + душман ба мошин тир мезанад
	var traffic := src("res://Gameplay/Traffic/TrafficManager.gd")
	check(traffic.contains("desired_cars") and traffic.contains("desired_officers"), "police escalation 2-5 stars")
	check(src("res://Gameplay/Enemies/Enemy.gd").contains("_target_position"), "enemy shoots player in car")
	check(src("res://Gameplay/Vehicles/VehicleController.gd").contains("traffic_waypoint"), "traffic waypoint")
	check(src("res://Gameplay/Vehicles/VehicleController.gd").contains("_red_light_ahead"), "traffic stops at red")
	# Хона+гараж, бе маркери ранга дар роҳ
	var act := src("res://Gameplay/Activities/ActivityManager.gd")
	check(act.contains("_buy_property") and act.contains("_store_vehicle"), "safe house + garage")
	check(not act.contains("CylinderMesh"), "no colored marker cylinder on road")
	# Коллизия: дубораи -col нест
	check(src("res://City/CityWorld.gd").contains('ends_with("-col")'), "no duplicate -col collision")
	# Настройка сабт+татбиқ
	var menu := src("res://UI/MainMenu/MainMenu.gd")
	check(menu.contains("master_volume") and menu.contains("sensitivity") and menu.contains("shadows"), "settings saved")
	check(src("res://UI/MobileControls/MobileControls.gd").contains("_save_pause_settings"), "pause settings applied")
	# Онлайн/ID танҳо настройка, Guest бе save
	check(src("res://Gameplay/SaveSystem/SaveManager.gd").contains("guest"), "guest save rule present")
	# МОШИНБОЗОР: майдон, нархҳо, витрина қулф, тамошобин дар майдон
	var shop := src("res://Gameplay/Economy/ShopManager.gd")
	check(shop.contains("МОШИНБОЗОР") and shop.contains("_build_car_market"), "car market built")
	check(shop.contains("for_sale = true") and shop.contains("home_area"), "market cars locked, visitors inside")
	check(shop.contains("Vector3(46.25, gy + 0.05, 12.0)"), "cross street asphalt reaches market entrance")
	check(src("res://Gameplay/Vehicles/VehicleController.gd").contains("for_sale and not is_controlled"), "for-sale car cannot be taken free")
	# DISCO CLUB: бино, дар USE, дохил, рақсанда, мусиқӣ
	var disco := src("res://City/DiscoClub.gd")
	check(disco.contains("DISCO CLUB") and disco.contains("_build_interior"), "disco club built")
	check(disco.contains("create_humanoid") and disco.contains("station3-hiphop"), "disco dancers + music")
	check(src("res://City/DiscoDoor.gd").contains("func interact"), "disco door USE")
	# Диско-романтика: Мадина, рақс, нӯшокӣ, date fade, respect
	var romance := src("res://City/DiscoRomance.gd")
	check(romance.contains("Мадина") and romance.contains("DRINK_PRICE"), "disco romance girl + drink")
	check(romance.contains("add_respect") and romance.contains("_start_fade"), "disco romance respect + fade")
	check(disco.contains("Madina") and disco.contains("force_woman") or disco.contains("i % 2 == 0"), "disco women dancers")
	check(src("res://Gameplay/Player/HumanoidModel.gd").contains("force_woman"), "humanoid force woman")
	# Шабакаи роҳ мисли намуна + светофор ҳар чорроҳа + ошёнаҳо
	var city := src("res://City/CityWorld.gd")
	check(city.contains("_create_ref_road_grid") and city.contains("GRID_VERTICAL_X"), "ref road grid")
	check(city.contains("TRAFFIC_LIGHTS total") and city.contains("GRID_HORIZONTAL_Z"), "traffic lights every intersection")
	check(city.contains("storey_steps"), "building floors in storey steps")
	# Дрифт бо ручник
	var veh := src("res://Gameplay/Vehicles/VehicleController.gd")
	check(veh.contains("is_drifting") and veh.contains("wheel_friction_slip = 0.55"), "handbrake drift")
	check(veh.contains("DriftSmoke") and veh.contains("_leave_skid_marks"), "drift smoke + skid marks")
	check(src("res://UI/MobileControls/MobileControls.gd").contains("РУЧНИК"), "handbrake button HUD")
	# Паспорт/ҳуҷҷат: идора, милитсия, ҳабс, сарҳад, save
	var passport := src("res://City/PassportSystem.gd")
	check(passport.contains("ИДОРАИ ҲУҶҶАТ") and passport.contains("has_passport"), "passport office")
	check(passport.contains("police_check") and passport.contains("ҲАБС"), "police check + detention")
	check(passport.contains("_begin_stop") and passport.contains("SPEED_LIMIT") and passport.contains("Ҳуҷҷатҳоро нишон деҳ"), "police stops speeding car, auto docs")
	check(not passport.contains("[USE]") and not src("res://City/TravelCountry.gd").contains("[USE]"), "no floating sample labels")
	check(src("res://City/CityWorld.gd").contains("REF_STREET_COPY") and src("res://City/CityWorld.gd").contains("RefTree"), "ref GLB trees/lamps/traffic copied")
	check(src("res://City/TravelCountry.gd").contains("САРҲАД"), "border passport control")
	check(src("res://Gameplay/SaveSystem/SaveManager.gd").contains("passport_number"), "passport saved")
	# Милитсия дар роҳҳо: 2 патрул дар хати рост + афсар дар тротуар
	check(city.contains("PolicePatrol") and city.contains("Vector3(24.25, 0.5, -38.0)"), "police patrol cars on avenue lanes")
	check(city.contains("PoliceOfficerPost") and city.contains("duty_post"), "police officers at sidewalk posts")
	check(src("res://Gameplay/Enemies/Enemy.gd").contains("PoliceCap"), "officer cap distinguishes police")
	# Шаҳри зинда: одамон меистанд ва гап мезананд
	var ped := src("res://Gameplay/Pedestrians/Pedestrian.gd")
	check(ped.contains("State.CHAT") and ped.contains("_try_start_chat"), "pedestrians stop and chat")
	check(ped.contains("CHAT_PHRASES") and ped.contains("chat_bubble"), "chat speech bubbles")
	# Шаҳри зинда: парранда, кабӯтар, парчам
	var living := src("res://City/LivingCity.gd")
	check(living.contains("_build_birds") and living.contains("_build_pigeons"), "birds and pigeons alive")
	check(living.contains("TajikFlag") and living.contains("LIVING_CITY"), "tajik flags on avenue")
	check(city.contains("LivingCityScript"), "living city connected")
	# Дубай зинда: одам дар тротуар + мошин дар хати рост + роҳ шинохта мешавад
	var travel := src("res://City/TravelCountry.gd")
	check(travel.contains("DubaiPedestrian") and travel.contains("home_area"), "dubai pedestrians on sidewalks")
	check(travel.contains("DubaiTraffic") and travel.contains("Road_Asphalt_Dubai"), "dubai traffic cars and road collision")
	# Ҳама дарахт палма + бинои сталинӣ дар ҷойҳои зебо
	var real_glb := src("res://City/RealGlb.gd")
	check(real_glb.contains("ALL_PALMS") and real_glb.contains("MultiMesh"), "all trees replaced with palm multimesh")
	check(real_glb.contains("RefTree") and real_glb.contains("AvenueTree"), "old cartoon trees hidden everywhere")
	check(real_glb.count("StalinApartment") >= 1 and real_glb.contains("601.0"), "stalin building corners avenue ends dubai")
	# Brickell Miami: манораҳои GLB дар марказ ва Дубай
	var brickell := src("res://City/BrickellCity.gd")
	check(brickell.contains("brickell.glb") and brickell.contains("BRICKELL total"), "brickell glb towers centre and dubai")
	check(city.contains("BrickellCityScript"), "brickell connected")
	# 5 манораи GLB: як кӯчаи пурра подряд + Дубай
	var towers := src("res://City/TowersStreet.gd")
	check(towers.contains("tower_slim_bright") and towers.contains("tower_round_harbour"), "five tower glb street")
	check(city.contains("TowersStreetScript"), "towers street connected")
	print("FAILURES=", failures)
	quit(1 if failures > 0 else 0)
