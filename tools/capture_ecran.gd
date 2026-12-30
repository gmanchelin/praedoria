extends SceneTree
## Captures de l'écran du match (T14), pour juger le rendu sans jouer. À lancer en fenêtre (pas en
## headless, qui ne dessine rien), depuis la racine du projet :
##   godot --path . -s res://tools/capture_ecran.gd -- --dossier=C:/chemin/des/captures
## Option : --etats=debut,milieu pour ne capturer que ces états (voir STATES).
##
## L'outil monte l'écran du match avec une graine fixe, l'amène dans chaque état de STATES, puis
## enregistre l'image du viewport (640×360 natifs) dans `<état>.png`, et la même agrandie ×3 sans
## lissage dans `<état>_x3.png` (ce que voit le joueur en 1080p). Il est déterministe : la graine,
## les choix des deux camps (l'IA du jeu joue aussi le joueur) et les cartes posées pour l'occasion
## sont fixes. Il n'écrit aucun journal de partie, ne lit ni n'écrit les réglages du joueur, et
## coupe le son.
##
## Ajouter un état : une entrée dans STATES (son nom de fichier et la méthode qui le prépare), et
## cette méthode, qui reçoit un écran neuf, son match lancé ou non selon l'état.

const FOLDER_ARGUMENT: String = "--dossier="
const STATES_ARGUMENT: String = "--etats="
const MAIN_SCENE: String = "res://src/ui/main.tscn"
const SEED: int = 3
const BATRACHIANS: int = 0
const BIRDS: int = 1
## Les images à laisser passer avant une capture : les conteneurs se placent, les fenêtres s'ouvrent.
const SETTLE_FRAMES: int = 6
## Le temps de laisser finir les animations courtes (flèche d'une attaque, survol).
const ANIMATION_SECONDS: float = 0.5
## L'agrandissement de la seconde image : ×3, un pixel du jeu en 1080p.
const UPSCALE: int = 3
## La fenêtre de l'outil : assez petite pour ne pas couvrir l'écran ; la capture n'en dépend pas.
const WINDOW_SIZE: Vector2i = Vector2i(1280, 720)
## Garde-fou des boucles qui font avancer le match.
const MAX_STEPS: int = 3000
## Le tour où l'état « milieu » s'arrête, au début de la phase principale du joueur.
const MIDDLE_TURN: int = 8
## L'écran titre (T31) : le temps de laisser vivre son ambiance avant la capture.
const TITLE_AMBIENCE_SECONDS: float = 2.0

## Chaque état : son nom de fichier, puis la méthode qui le prépare. L'ordre est celui des captures.
const STATES: Array[Array] = [
	["titre", "_prepare_title"],
	["titre_reglages", "_prepare_title_settings"],
	["avant_combat", "_prepare_pre_combat"],
	["debut", "_prepare_start"],
	["milieu", "_prepare_middle"],
	["survol", "_prepare_hover"],
	["texte_long", "_prepare_long_text"],
	["statuts", "_prepare_statuses"],
	["attaque", "_prepare_attack"],
	["reponse", "_prepare_response"],
	["choix", "_prepare_choice"],
	["defausse", "_prepare_discard"],
	["grand_duc", "_prepare_deck_order"],
	["fin", "_prepare_end"],
	["menu", "_prepare_menu"],
	["tetard", "_prepare_token"],
	["echange", "_prepare_swap"],
	["couchees", "_prepare_lying"],
	["journal", "_prepare_log"],
	["planche_cartes", "_prepare_card_sheet"],
	["t22_commandant_front", "_prepare_commander_front"],
	["t22_commandant_arriere", "_prepare_commander_back"],
	["t22_liens", "_prepare_links"],
	["t22_lien_race", "_prepare_race_popup"],
	["t22_lien_allegeance", "_prepare_allegiance_popup"],
	["t22_lien_oiseaux", "_prepare_bird_allegiance_popup"],
	["t22_lien_bord", "_prepare_popup_at_the_edge"],
	["t29_verrou", "_prepare_lock"],
	["t38_main_choisie", "_prepare_choice_in_hand"],
	["t38_attaquant_cible", "_prepare_attacker_and_target"],
	["t29_infobulle_epinglee", "_prepare_pinned_popup"],
	["t30_accueil_tactile", "_prepare_touch_welcome"],
	["t30_zones_tactiles", "_prepare_touch_areas"],
	["t30_appui_long", "_prepare_long_press"],
	["t44_titre_combats", "_prepare_title_scenarios"],
	["t44_avant_combat_embuscade", "_prepare_ambush_pre_combat"],
	["t44_avant_combat_attaque", "_prepare_attack_pre_combat"],
	["t44_debut_embuscade", "_prepare_ambush_start"],
	["t44_voleur", "_prepare_thief"],
	["t44_voleur_texte", "_prepare_thief_text"],
	["t44_heros", "_prepare_heroes"],
	["t44_lettre", "_prepare_scholar"],
	["t44_butin", "_prepare_loot_counters"],
	["t44_fin_victoire", "_prepare_skirmish_victory"],
	["t44_fin_defaite", "_prepare_skirmish_defeat"],
	["t50_titre_equipement", "_prepare_title_equipment_button"],
	["t50_equipement", "_prepare_equipment"],
	["t50_choix_en_cours", "_prepare_equipment_choice"],
	["t50_equipement_change", "_prepare_equipment_changed"],
	["t50_refus", "_prepare_equipment_refusal"],
	["t50_maitrises", "_prepare_masteries"],
	["t50_avant_combat_attaque", "_prepare_equipped_attack_pre_combat"],
	["t50_avant_combat_embuscade", "_prepare_equipped_ambush_pre_combat"],
]
## T50 : les deux héros (data/commanders.csv).
const WARRIOR: String = "heros_guerrier"
const SCHOLAR: String = "heros_lettre"
## T30 : la couleur dont l'outil cerne les zones de toucher des petits boutons (le jeu ne les dessine pas).
const TOUCH_AREA_COLOR: Color = Color(1.0, 0.0, 1.0)
## La planche des cartes (T21) : chaque genre de carte de chaque peuple, mini et zoomée, debout et
## couchée, saine, blessée, renforcée, empoisonnée, en hémorragie, volante, avec et sans illustration ;
## sur le décor, dans une image plus grande que l'écran.
const SHEET_SIZE: Vector2i = Vector2i(1000, 508)
const SHEET_MINI_STEP: int = 62
const SHEET_ZOOM_STEP: int = 124

var _folder: String = ""
var _wanted: Array[String] = []
var _screen: MatchScreen = null
var _cards: Dictionary[String, CardData] = {}
## La planche en cours, capturée à la place de l'écran.
var _sheet: SubViewport = null


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(FOLDER_ARGUMENT):
			_folder = argument.trim_prefix(FOLDER_ARGUMENT)
		elif argument.begins_with(STATES_ARGUMENT):
			_wanted.assign(argument.trim_prefix(STATES_ARGUMENT).split(",", false))
	if _folder == "":
		printerr("Indiquez le dossier des captures : -- --dossier=C:/chemin/des/captures")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(_folder)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), true)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(WINDOW_SIZE)
	for path: String in ["res://data/deck_batrachians.csv", "res://data/deck_birds.csv", "res://data/deck_bandits.csv"]:
		for card: CardData in CardLoader.new().load_file(path):
			_cards[card.id] = card
	_run.call_deferred()


func _run() -> void:
	var saved: int = 0
	for state: Array in STATES:
		var file_name: String = state[0]
		if not _wanted.is_empty() and not _wanted.has(file_name):
			continue
		await _new_screen()
		await call(state[1])
		await _settle()
		_save(file_name)
		saved += 1
	print("Captures : %d image(s) dans %s" % [saved, _folder])
	quit(0)


# --- États ---------------------------------------------------------------------------------------


## L'écran titre (T31), avec son ambiance : l'ambiance ne vit qu'à une échelle de temps non nulle, l'écran
## la prend le temps qu'une luciole s'allume.
func _prepare_title() -> void:
	_screen.animation_queue().time_scale = AnimationSettings.TIME_SCALE
	_screen.open_title()
	await create_timer(TITLE_AMBIENCE_SECONDS).timeout


## La fenêtre des réglages de l'écran titre : le plein écran et les volumes.
func _prepare_title_settings() -> void:
	await _prepare_title()
	_screen.title_screen().open_settings()


## L'écran d'avant-combat : l'Oracle, les objectifs et les commandants.
func _prepare_pre_combat() -> void:
	_screen.start_new_match(SEED)


## Le début du match : l'IA a joué son premier tour, le joueur a la main.
func _prepare_start() -> void:
	_launch()
	_let_ai_play()


## Le milieu du match : les deux camps jouent (l'IA du jeu joue aussi le joueur) jusqu'au tour
## MIDDLE_TURN, au début de la phase principale du joueur.
func _prepare_middle() -> void:
	_launch()
	_play_until(func(game: Match) -> bool:
		return (
			game.state.turn_number >= MIDDLE_TURN and game.state.phase == MatchState.Phase.MAIN
			and game.state.active_player_index == BATRACHIANS and _awaits_human(MatchState.Decision.PLAY)
		)
	)


## Le milieu du match, la souris sur une créature du joueur : sa carte zoomée et son texte complet.
func _prepare_hover() -> void:
	_prepare_middle()
	var target: CardView = _first_occupied_slot(BATRACHIANS)
	if target == null:
		target = _screen.hand_views(BATRACHIANS)[0]
	await _hover(target)


## La souris sur la carte au texte le plus long : effet, traits et glossaire dans la boîte de texte.
func _prepare_long_text() -> void:
	_launch()
	_let_ai_play()
	_click(ActionKeys.PASS_BUTTON)
	var batrachians: PlayerState = _screen.game.state.players[BATRACHIANS]
	batrachians.hand.append(CardInstance.new(_cards["axolotl_regenerant"]))
	batrachians.hand.append(CardInstance.new(_cards["dendrobate"]))
	_refresh()
	var hand: Array[CardView] = _screen.hand_views(BATRACHIANS)
	await _hover(hand[hand.size() - 2])


## Des créatures blessées, renforcées, affaiblies, empoisonnées, en hémorragie et engagées, des deux
## côtés, et des artéfacts : tout ce que montre une mini-carte.
func _prepare_statuses() -> void:
	_launch()
	_let_ai_play()
	_click(ActionKeys.PASS_BUTTON) # refuse le Têtard : sa fenêtre cacherait les lignes de front (T20)
	var game: Match = _screen.game
	var batrachians: PlayerState = game.state.players[BATRACHIANS]
	var birds: PlayerState = game.state.players[BIRDS]
	_clear_board(batrachians)
	_clear_board(birds)
	var toad: CardInstance = _put(batrachians, "crapaud_a_peau_toxique", Board.Line.FRONT, 0)
	toad.damage = 2
	var guard: CardInstance = _put(batrachians, "salamandre_gardienne", Board.Line.FRONT, 1)
	guard.poisoned = true
	guard.tapped = true
	var buffalo: CardInstance = _put(batrachians, "crapaud_buffle", Board.Line.FRONT, 2)
	buffalo.hemorrhaging = true
	buffalo.damage = 1
	_put(batrachians, "palissade_de_roseaux", Board.Line.BACK, 0)
	_put(batrachians, "grande_salamandre_ancestrale", Board.Line.BACK, 2)
	var kite: CardInstance = _put(birds, "milan_depeceur", Board.Line.FRONT, 0)
	kite.poisoned = true
	kite.hemorrhaging = true
	kite.tapped = true
	_put(birds, "balbuzard_pecheur", Board.Line.FRONT, 1)
	var eagle: CardInstance = _put(birds, "aigle_royal", Board.Line.FRONT, 2)
	eagle.damage = 5
	_put(birds, "nid_de_guet", Board.Line.BACK, 1)
	_put(birds, "hibou_grand_duc", Board.Line.BACK, 2)
	_refresh()
	await _hover(_screen.slot_view(BIRDS, Board.Line.FRONT, 0))


## La planche des cartes (T21) : deux rangées de mini-cartes (une par peuple, le jeton et les dos au
## bout), puis deux rangées de cartes zoomées. Les états qu'un match met du temps à montrer (un bonus, un
## nombre à deux chiffres) se posent sur la face affichée, comme le fait la file d'animations.
func _prepare_card_sheet() -> void:
	_launch()
	_let_ai_play()
	var game: Match = _screen.game
	var glossary: CardGlossary = _screen.get("_glossary")
	_screen.visible = false
	_sheet = SubViewport.new()
	_sheet.size = SHEET_SIZE
	_sheet.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_sheet.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(_sheet)
	for x: int in [0, ScreenLayout.BACKDROP_SIZE.x]:
		var backdrop := TextureRect.new()
		backdrop.texture = ImageLibrary.backdrop(CardIds.SWAMP_TERRAIN)
		backdrop.position = Vector2(x, 0)
		backdrop.size = Vector2(ScreenLayout.BACKDROP_SIZE)
		_sheet.add_child(backdrop)
	var batrachians: PlayerState = game.state.players[BATRACHIANS]
	var birds: PlayerState = game.state.players[BIRDS]
	_clear_board(batrachians)
	_clear_board(birds)
	var commanders := CommanderLoader.new().load_file("res://data/commanders.csv")
	var people_rows: Array[Array] = [
		[BATRACHIANS, batrachians, "grenouille_sentinelle", "crapaud_a_peau_toxique", "palissade_de_roseaux", "brume_du_marais", "general_batracien"],
		[BIRDS, birds, "faucon_pelerin", "aigle_royal", "nid_de_guet", "serres_lacerantes", "seigneur_des_serres"],
	]
	for row: int in people_rows.size():
		var entry: Array = people_rows[row]
		var owner: int = entry[0]
		var player: PlayerState = entry[1]
		var top: int = 4 + row * 66
		var minis: Array[Dictionary] = [
			{"id": entry[2]}, {"id": entry[3], "damage": 2}, {"id": entry[2], "buff": 1},
			{"id": entry[3], "poisoned": true}, {"id": entry[2], "hemorrhaging": true},
			{"id": entry[3], "poisoned": true, "hemorrhaging": true}, {"id": entry[2], "two_digits": true},
			{"id": entry[2], "tapped": true, "poisoned": true}, {"id": entry[4]}, {"id": entry[4], "tapped": true},
			{"id": entry[5]},
		]
		for index: int in minis.size():
			var view := CardView.new(glossary)
			view.position = Vector2(4 + index * SHEET_MINI_STEP, top)
			_sheet.add_child(view)
			_show_on_sheet(view, game, player, owner, minis[index], glossary)
		var commander := Commander.new(CommanderLoader.find(commanders, entry[6]))
		for lying: int in 2:
			commander.tapped = lying == 1
			var view := CardView.new(glossary)
			view.position = Vector2(4 + (minis.size() + lying) * SHEET_MINI_STEP, top)
			_sheet.add_child(view)
			view.show_commander(commander, Board.Line.FRONT, owner)
			commander = Commander.new(commander.data)
		var back := CardView.new(glossary)
		back.position = Vector2(4 + (minis.size() + 2) * SHEET_MINI_STEP, top)
		_sheet.add_child(back)
		back.show_back(owner)
		var token := CardView.new(glossary)
		token.position = Vector2(4 + (minis.size() + 3) * SHEET_MINI_STEP, top)
		_sheet.add_child(token)
		var tadpole: CardInstance = _put_token(player, row)
		tadpole.tapped = row == 1
		token.show_card(game, tadpole, owner, true)
	# Les cartes zoomées : une rangée par peuple.
	var zooms: Array[Array] = [
		[BATRACHIANS, batrachians, [
			{"id": "grenouille_sentinelle", "poisoned": true, "hemorrhaging": true}, {"id": "crapaud_a_peau_toxique", "damage": 2, "buff": 1},
			{"id": "grappe_d_oeufs_du_grand_etang"}, {"id": "brume_du_marais"}, {"commander": "general_batracien"},
			{"commander": "pretresse_du_grand_etang", "tapped": true}, {"token": true}, {"id": "crapaud_buffle", "long_race": true},
		]],
		[BIRDS, birds, [
			{"id": "faucon_pelerin", "tapped": true}, {"id": "milan_depeceur", "poisoned": true, "hemorrhaging": true, "two_digits": true},
			{"id": "nid_de_guet", "damage": 1}, {"id": "cri_de_chasse"}, {"commander": "seigneur_des_serres"},
			{"commander": "grand_duc_stratege"}, {"id": "autel_des_serres_lacerantes"}, {"id": "crecerelle_eclaireuse", "buff": -1},
		]],
	]
	for row: int in zooms.size():
		var owner: int = zooms[row][0]
		var player: PlayerState = zooms[row][1]
		var cards: Array = zooms[row][2]
		for index: int in cards.size():
			var spec: Dictionary = cards[index]
			var big := BigCardView.new(glossary)
			big.animation_queue = _screen.animation_queue() # à l'échelle 0 : la première image des marqueurs
			big.position = Vector2(4 + index * SHEET_ZOOM_STEP, 140 + row * 184)
			_sheet.add_child(big)
			if spec.has("commander"):
				var commander := Commander.new(CommanderLoader.find(commanders, spec["commander"]))
				commander.tapped = spec.get("tapped", false)
				big.show_commander(commander, Board.Line.FRONT, owner)
			elif spec.get("token", false):
				big.show_card(game, _put_token(player, 2), owner, true)
			else:
				_show_on_sheet(big, game, player, owner, spec, glossary)
	await _settle()


## Pose cette carte en jeu, dans l'état décrit, et la montre sur la vue (mini ou zoomée).
func _show_on_sheet(view: Control, game: Match, player: PlayerState, owner: int, spec: Dictionary, glossary: CardGlossary) -> void:
	var data: CardData = _cards[spec["id"]]
	if spec.get("long_race", false):
		var copy := CardData.new()
		for property: String in ["id", "display_name", "card_type", "cost", "attack", "defense", "hp", "attack_range", "traits"]:
			copy.set(property, data.get(property))
		copy.race = "Grand Batracien des Marais Profonds"
		data = copy
	var card := CardInstance.new(data)
	if data.is_creature() or data.is_artifact():
		var slot: int = RulesConfig.SLOTS_PER_LINE - 1
		var existing: CardInstance = player.board.entity_at(Board.Line.BACK, slot)
		if existing != null:
			player.board.remove(existing)
		player.board.place(card, Board.Line.BACK, slot)
	card.damage = spec.get("damage", 0)
	card.poisoned = spec.get("poisoned", false)
	card.hemorrhaging = spec.get("hemorrhaging", false)
	card.tapped = spec.get("tapped", false)
	var in_play: bool = data.is_creature() or data.is_artifact()
	var face: CardFace = CardFace.of(game, card, owner, in_play, glossary)
	var buff: int = spec.get("buff", 0)
	if buff != 0 and face.stats.has(CardFace.Stat.ATTACK):
		face.values[CardFace.Stat.ATTACK] += buff
		face.colors[CardFace.Stat.ATTACK] = PixelTheme.STAT_RAISED if buff > 0 else PixelTheme.STAT_LOWERED
	if spec.get("two_digits", false):
		for stat: CardFace.Stat in [CardFace.Stat.DEFENSE, CardFace.Stat.HP]:
			if face.stats.has(stat):
				face.values[stat] = 10
				face.colors[stat] = PixelTheme.STAT_RAISED
	if view is CardView:
		(view as CardView).show_card(game, card, owner, in_play, face)
	else:
		(view as BigCardView).show_card(game, card, owner, in_play, face)
	if in_play:
		player.board.remove(card)


## Un Têtard en jeu, de ce joueur, sur la ligne arrière.
func _put_token(player: PlayerState, slot: int) -> CardInstance:
	var tokens: Array[CardData] = TokenLoader.new().load_file("res://data/tokens.csv")
	var tadpole := CardInstance.new(tokens[0])
	tadpole.is_token = true
	var existing: CardInstance = player.board.entity_at(Board.Line.BACK, slot)
	if existing != null:
		player.board.remove(existing)
	player.board.place(tadpole, Board.Line.BACK, slot)
	return tadpole


## Une attaque de l'IA, sa flèche tracée, que le joueur ne peut pas contrer.
func _prepare_attack() -> void:
	_prepare_middle()
	var game: Match = _screen.game
	var frog: CardInstance = _ensure_creature(game.state.players[BATRACHIANS], "grenouille_sentinelle")
	var bird: CardInstance = _ensure_creature(game.state.players[BIRDS], "buse_chasseresse")
	game.state.players[BIRDS].hand.clear()
	_refresh()
	_click(ActionKeys.END_PHASE_BUTTON)
	for action: MatchAction in _screen.picker.actions:
		if action.kind == MatchAction.Kind.ATTACK and action.card == frog and action.target == bird:
			_screen.perform(action)
			break
	_let_ai_play()
	await create_timer(ANIMATION_SECONDS).timeout


## La question de la réponse : l'IA attaque, le joueur a un sort rapide en main.
func _prepare_response() -> void:
	_prepare_middle()
	var game: Match = _screen.game
	var batrachians: PlayerState = game.state.players[BATRACHIANS]
	_ensure_creature(batrachians, "grenouille_sentinelle")
	_ensure_creature(game.state.players[BIRDS], "buse_chasseresse")
	batrachians.hand.append(CardInstance.new(_cards["repli_dans_le_grand_etang"]))
	_refresh()
	# Le joueur finit son tour sans rien jouer, et passe chaque fenêtre jusqu'à une attaque adverse.
	for _step: int in MAX_STEPS:
		if game.state.is_over() or (_awaits_human(MatchState.Decision.RESPOND) and game.pending_attacker() != null):
			break
		if _awaits_human(MatchState.Decision.PLAY):
			batrachians.resources = maxi(batrachians.resources, 1)
			_click(ActionKeys.END_PHASE_BUTTON)
		elif _screen.is_ai_thinking():
			_screen.finish_ai_thinking()
		else:
			_click(ActionKeys.PASS_BUTTON)
	await create_timer(ANIMATION_SECONDS).timeout


## La question « Que voulez-vous faire ? » : le Troubadour, en ligne arrière, peut attaquer la Buse ou
## la viser de sa capacité (comme dans test_match_screen).
func _prepare_choice() -> void:
	_prepare_middle()
	var game: Match = _screen.game
	var batrachians: PlayerState = game.state.players[BATRACHIANS]
	var birds: PlayerState = game.state.players[BIRDS]
	_clear_board(batrachians)
	_put(batrachians, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var troubadour: CardInstance = _put(batrachians, "troubadour_batracien", Board.Line.BACK, 1)
	var target: CardInstance = _put(birds, "buse_chasseresse", Board.Line.FRONT, 1)
	_refresh()
	_click(ActionKeys.END_PHASE_BUTTON)
	var ability := MatchAction.new(MatchAction.Kind.ACTIVATE, BATRACHIANS)
	ability.card = troubadour
	ability.targets = EffectTargets.on(target)
	var actions: Array[MatchAction] = _screen.picker.actions.duplicate()
	actions.append(ability)
	_screen.picker = ActionPicker.new(actions, game)
	_screen.click_key(ActionKeys.card(troubadour))
	_screen.click_key(ActionKeys.card(target))


## La défausse du joueur, ouverte en grand : vingt cartes, plus que les trois rangées de la fenêtre.
func _prepare_discard() -> void:
	_launch()
	_let_ai_play()
	_click(ActionKeys.PASS_BUTTON)
	var batrachians: PlayerState = _screen.game.state.players[BATRACHIANS]
	var ids: Array[String] = _cards.keys()
	for index: int in 20:
		batrachians.discard.append(CardInstance.new(_cards[ids[index % ids.size()]]))
	_refresh()
	_open_discard(BATRACHIANS)


## La fenêtre où le joueur remet les cartes regardées sur son deck : il en a numéroté une.
func _prepare_deck_order() -> void:
	_launch()
	_let_ai_play()
	var game: Match = _screen.game
	var batrachians: PlayerState = game.state.players[BATRACHIANS]
	for id: String in ["eclosion", "crapaud_buffle", "grande_salamandre_ancestrale"]:
		batrachians.deck.append(CardInstance.new(_cards[id]))
	_click(ActionKeys.PASS_BUTTON)
	_look_at_deck(game)
	_let_ai_play()
	var views: Array[BigCardView] = _screen.deck_order_panel().card_views()
	if not views.is_empty():
		views[1].clicked.emit(views[1])


## La fin du match : les deux camps jouent jusqu'à la victoire de l'un d'eux.
func _prepare_end() -> void:
	_launch()
	_play_until(func(game: Match) -> bool: return game.state.is_over())


## Le menu (Échap) au début du match, avec les volumes de la musique et des effets (T16).
func _prepare_menu() -> void:
	_launch()
	_let_ai_play()
	_screen.open_menu()


# --- T44 : l'escarmouche contre les bandits ---------------------------------------------------------


## L'écran titre, « Nouvelle partie » cliqué : le choix entre les trois combats.
func _prepare_title_scenarios() -> void:
	await _prepare_title()
	_screen.title_screen().open_scenarios()


## L'avant-combat de l'embuscade : les deux objectifs en clair, « Aucun commandant. » du côté des bandits,
## pas de bouton d'échange.
func _prepare_ambush_pre_combat() -> void:
	_screen.start_scenario(MatchFactory.AMBUSH_SCENARIO, SEED)


## L'avant-combat de l'attaque du joueur : il joue en premier, et peut échanger ses héros.
func _prepare_attack_pre_combat() -> void:
	_screen.start_scenario(MatchFactory.ATTACK_SCENARIO, SEED)


## Le début d'une embuscade : les bandits ont joué leur premier tour, le joueur a la main.
func _prepare_ambush_start() -> void:
	_launch_skirmish(MatchFactory.AMBUSH_SCENARIO)
	_let_ai_play()


## Un plateau d'escarmouche, au tour du joueur : au front des bandits, un voleur dégagé (marqué), un voleur
## engagé qui se dégagera (marqué, couché) et une créature prise dans la Brume du Marais (pas de marque) ;
## derrière, deux créatures qui ne voleront pas. Deux Butins déjà volés, une Déroute.
func _prepare_thief() -> void:
	_set_up_thieves()
	_refresh()


## Le même plateau, la souris sur le voleur : le panneau de droite dit qu'il rapportera un Butin.
func _prepare_thief_text() -> void:
	_set_up_thieves()
	_refresh()
	await _hover(_screen.slot_view(BIRDS, Board.Line.FRONT, 0))


func _set_up_thieves() -> void:
	_launch_skirmish(MatchFactory.ATTACK_SCENARIO)
	_let_ai_play()
	var game: Match = _screen.game
	var bandits: PlayerState = game.state.players[BIRDS]
	var player: PlayerState = game.state.players[BATRACHIANS]
	_put(bandits, "belette_coupe_bourse", Board.Line.FRONT, 0)
	_put(bandits, "blaireau_cogneur", Board.Line.FRONT, 1).tapped = true
	var caught: CardInstance = _put(bandits, "rat_chapardeur", Board.Line.FRONT, 2)
	caught.tapped = true
	caught.stays_tapped = true
	_put(bandits, "hermine_arbaletriere", Board.Line.BACK, 0)
	_put(bandits, "pie_voleuse", Board.Line.BACK, 2)
	_put(player, "grenouille_sentinelle", Board.Line.FRONT, 0)
	_put(player, "crapaud_buffle", Board.Line.FRONT, 1)
	_put(player, "dendrobate", Board.Line.BACK, 1)
	game.objective_of(BIRDS).counter = 2
	game.objective_of(BATRACHIANS).counter = 1


## Le coût des héros : la case du coût sur leur mini-carte, sur la carte zoomée du guerrier survolé, dans
## son texte et dans la liste des actions (une créature à viser est en jeu).
func _prepare_heroes() -> void:
	_launch_skirmish(MatchFactory.ATTACK_SCENARIO)
	_let_ai_play()
	_put(_screen.game.state.players[BATRACHIANS], "grenouille_sentinelle", Board.Line.FRONT, 0)
	_refresh()
	var warrior: CardView = _screen.board_half(BATRACHIANS).commander_view(Board.Line.FRONT)
	_screen.click_key(warrior.key)
	await _hover(warrior)


## Le choix du lettré, passé devant : la carte du dessus de son deck, « Laisser dessus » ou « Mettre
## dessous ».
func _prepare_scholar() -> void:
	_launch_skirmish(MatchFactory.ATTACK_SCENARIO)
	_let_ai_play()
	var game: Match = _screen.game
	var player: PlayerState = game.state.players[BATRACHIANS]
	player.swap_commanders()
	player.deck.append(CardInstance.new(_cards["crapaud_buffle"]))
	_refresh()
	for action: MatchAction in ActionCatalog.legal_actions(game, BATRACHIANS):
		if action.kind == MatchAction.Kind.ACTIVATE_COMMANDER and action.commander_line == Board.Line.FRONT:
			_screen.perform(action)
			break
	_let_ai_play()


## Les compteurs Butin et Déroute, la souris sur ceux des bandits : leur détail dans le panneau de droite.
func _prepare_loot_counters() -> void:
	_set_up_thieves()
	_refresh()
	await _hover(_screen.counters(BIRDS))


## La fin d'une escarmouche gagnée avec 2 Butins volés : +30 or.
func _prepare_skirmish_victory() -> void:
	_launch_skirmish(MatchFactory.ATTACK_SCENARIO)
	_let_ai_play()
	var game: Match = _screen.game
	var bandits: PlayerState = game.state.players[BIRDS]
	var player: PlayerState = game.state.players[BATRACHIANS]
	bandits.hand.clear()
	player.hand.clear()
	var rat: CardInstance = _put(bandits, "rat_chapardeur", Board.Line.FRONT, 0)
	rat.damage = rat.data.hp - 1
	_put(bandits, "blaireau_cogneur", Board.Line.FRONT, 1)
	var frog: CardInstance = _put(player, "grenouille_sentinelle", Board.Line.FRONT, 0)
	game.objective_of(BIRDS).counter = 2
	game.objective_of(BATRACHIANS).counter = 4
	_refresh()
	_click(ActionKeys.END_PHASE_BUTTON)
	for action: MatchAction in ActionCatalog.legal_actions(game, BATRACHIANS):
		if action.kind == MatchAction.Kind.ATTACK and action.card == frog and action.target == rat:
			_screen.perform(action)
			break
	_let_ai_play()


## La fin d'une escarmouche perdue : les bandits volent leur cinquième Butin, −25 or.
func _prepare_skirmish_defeat() -> void:
	_launch_skirmish(MatchFactory.ATTACK_SCENARIO)
	_let_ai_play()
	var game: Match = _screen.game
	var bandits: PlayerState = game.state.players[BIRDS]
	bandits.hand.clear()
	game.state.players[BATRACHIANS].hand.clear()
	_put(bandits, "belette_coupe_bourse", Board.Line.FRONT, 0)
	game.objective_of(BIRDS).counter = 4
	game.objective_of(BATRACHIANS).counter = 3
	_refresh()
	for _step: int in 12:
		if game.state.is_over():
			break
		bandits.hand.clear()
		var button: String = ActionKeys.END_PHASE_BUTTON
		if game.awaited_decision() != MatchState.Decision.PLAY:
			button = ActionKeys.PASS_BUTTON
		_click(button)


# --- T50 : l'écran d'équipement ----------------------------------------------------------------------


## L'écran titre, « Nouvelle partie » cliqué : sous les trois combats, le bouton « Équipement ».
func _prepare_title_equipment_button() -> void:
	await _prepare_title()
	_screen.title_screen().open_scenarios()
	_screen.title_screen().equipment_button().grab_focus()


## L'écran d'équipement, ouvert depuis l'avant-combat de l'attaque des bandits : les deux héros avec
## leur équipement de départ, et les huit objets.
func _prepare_equipment() -> void:
	_screen.start_scenario(MatchFactory.ATTACK_SCENARIO, SEED)
	_screen.open_equipment()


## Un choix en cours : la ligne de front du guerrier est choisie, il reste à cliquer un objet.
func _prepare_equipment_choice() -> void:
	_prepare_equipment()
	_screen.equipment_screen().select_slot(WARRIOR, Board.Line.FRONT)


## Après quelques choix : l'Épée de fer au guerrier, l'Arc de bois au lettré, la Trousse retirée.
func _prepare_equipment_changed() -> void:
	_prepare_equipment()
	_change_equipment()
	_screen.equipment_screen().select_slot(SCHOLAR, Board.Line.BACK)


## Un refus : le moteur dit pourquoi, en rouge (un équipement sur la ligne qu'occupe une technique).
func _prepare_equipment_refusal() -> void:
	_prepare_equipment()
	var equipment: EquipmentScreen = _screen.equipment_screen()
	equipment.select_mastery_slot(WARRIOR)
	equipment.choose_mastery("feinte", Board.Line.BACK)
	equipment.select_slot(WARRIOR, Board.Line.BACK)
	equipment.choose_equipment("arc_de_fer")


## Les maîtrises que le lettré peut apprendre : son emplacement de maîtrise est choisi.
func _prepare_masteries() -> void:
	_prepare_equipment()
	_screen.equipment_screen().select_mastery_slot(SCHOLAR)


## L'avant-combat de l'attaque, l'équipement changé : chaque héros montre ce qu'il porte, et le bouton
## « Équipement » est à côté de l'échange.
func _prepare_equipped_attack_pre_combat() -> void:
	_prepare_equipment()
	_change_equipment()
	_screen.equipment_screen().close()


## L'avant-combat de l'embuscade, après avoir préparé ses héros depuis l'écran titre : il montre
## l'équipement, sans bouton pour en changer, et le moteur dit pourquoi.
func _prepare_equipped_ambush_pre_combat() -> void:
	_screen.open_title()
	_screen.title_screen().open_scenarios()
	_screen.open_title_equipment()
	_change_equipment()
	_screen.equipment_screen().close()
	_screen.title_screen().choose_scenario(MatchFactory.AMBUSH_SCENARIO)


## Quelques choix sur l'écran d'équipement ouvert, deux clics chacun.
func _change_equipment() -> void:
	var equipment: EquipmentScreen = _screen.equipment_screen()
	equipment.select_slot(WARRIOR, Board.Line.FRONT)
	equipment.choose_equipment("epee_de_fer")
	equipment.select_slot(SCHOLAR, Board.Line.FRONT)
	equipment.choose_equipment("arc_de_bois")
	equipment.select_mastery_slot(WARRIOR)
	equipment.choose_mastery("garde_haute")


## Lance ce scénario d'escarmouche (l'IA joue les bandits, le joueur du haut).
func _launch_skirmish(scenario: String) -> void:
	_screen.start_scenario(scenario, SEED)
	_screen.launch_combat()


## T20 : le Marécage propose un Têtard au joueur, dans la fenêtre au milieu du plateau.
func _prepare_token() -> void:
	_launch()
	_play_until(func(game: Match) -> bool: return _awaits_human(MatchState.Decision.TERRAIN_TOKEN))


## T20 : la phase de combat du joueur, le bouton Échanger entre ses commandants.
func _prepare_swap() -> void:
	_prepare_middle()
	_click(ActionKeys.END_PHASE_BUTTON)


## T20 : des cartes couchées (engagées) côte à côte sur les deux camps, un commandant engagé, pendant la
## phase de combat du joueur (le bouton Échanger entre ses commandants) ; la souris sur une carte couchée.
func _prepare_lying() -> void:
	_prepare_middle()
	var game: Match = _screen.game
	var batrachians: PlayerState = game.state.players[BATRACHIANS]
	var birds: PlayerState = game.state.players[BIRDS]
	_clear_board(batrachians)
	_clear_board(birds)
	for slot: int in RulesConfig.SLOTS_PER_LINE:
		_put(batrachians, ["grenouille_sentinelle", "crapaud_buffle", "salamandre_gardienne"][slot], Board.Line.FRONT, slot).tapped = true
	_put(batrachians, "crapaud_a_peau_toxique", Board.Line.BACK, 1).poisoned = true
	_put(birds, "buse_chasseresse", Board.Line.FRONT, 0)
	var kite: CardInstance = _put(birds, "milan_depeceur", Board.Line.FRONT, 1)
	kite.tapped = true
	kite.poisoned = true
	_put(birds, "aigle_royal", Board.Line.FRONT, 2).tapped = true
	_put(birds, "hibou_grand_duc", Board.Line.BACK, 0).tapped = true
	_put(birds, "balbuzard_pecheur", Board.Line.BACK, 1).tapped = true
	batrachians.back_commander.tapped = true
	birds.front_commander.tapped = true
	_refresh()
	_click(ActionKeys.END_PHASE_BUTTON)
	await _hover(_screen.slot_view(BATRACHIANS, Board.Line.FRONT, 1))


## T20 : le journal du combat ouvert, au milieu du match.
func _prepare_log() -> void:
	_prepare_middle()
	_screen.toggle_log()


## T22 : la souris sur le commandant de front du joueur : ses deux effets, celui de front en blanc.
func _prepare_commander_front() -> void:
	_prepare_middle()
	await _hover(_screen.board_half(BATRACHIANS).commander_view(Board.Line.FRONT))


## T22 : la souris sur le commandant arrière des Oiseaux : la ligne de front d'abord, en gris.
func _prepare_commander_back() -> void:
	_prepare_middle()
	await _hover(_screen.board_half(BIRDS).commander_view(Board.Line.BACK))


## T22 : le texte d'une créature du joueur, la race et l'allégeance soulignées, au repos.
func _prepare_links() -> void:
	_prepare_middle()
	await _hover(_first_occupied_slot(BATRACHIANS))


## T22 : la souris sur la race de la créature : la fenêtre de ses traits.
func _prepare_race_popup() -> void:
	await _prepare_links()
	await _hover_link(CardText.RACE_LINK, 0)


## T22 : la souris sur l'allégeance de la créature : la fenêtre de son lore.
func _prepare_allegiance_popup() -> void:
	await _prepare_links()
	await _hover_link(CardText.ALLEGIANCE_LINK, 0)


## T22 : une créature des Oiseaux, dont l'allégeance (« Armée des prédateurs ») passe à la ligne suivante
## de la ligne du type : la souris sur son dernier morceau ; la fenêtre ne cache pas la race.
func _prepare_bird_allegiance_popup() -> void:
	_prepare_middle()
	await _hover(_first_occupied_slot(BIRDS))
	await _hover_link(CardText.ALLEGIANCE_LINK, -1)


## T22 : la fenêtre d'un nom survolé tout en bas à droite de l'écran (posée à la main : dans le jeu, la
## ligne du type est toujours en haut de sa boîte) : elle reste dans l'écran, à côté de la souris.
func _prepare_popup_at_the_edge() -> void:
	_prepare_middle()
	var glossary: CardGlossary = _screen.get("_glossary")
	var text: String = CardText.of_link(CardText.ALLEGIANCE_LINK, "Armée des prédateurs", glossary)
	var anchor := Rect2(560, 348, 78, 11)
	var mouse := Vector2(632, 354)
	_screen.side_panel().glossary_popup().open(text, anchor, mouse)
	print("  souris (%d, %d), fenêtre %s" % [mouse.x, mouse.y, _screen.side_panel().glossary_popup().screen_rect()])


## T29 : une créature adverse cliquée, verrouillée dans le panneau de droite (son liseré clair, le cadenas
## à côté de la carte zoomée) ; la souris est passée sur une créature du joueur (son liseré gris de
## survol), sans changer le panneau.
func _prepare_lock() -> void:
	_prepare_middle()
	await _click_view(_first_occupied_slot(BIRDS))
	await _hover(_first_occupied_slot(BATRACHIANS))


## T38 : une carte de la main cliquée : choisie (bleue), sans verrou (choisir ne verrouille pas) ; les
## autres cartes jouables restent dorées. La souris est passée sur le commandant adverse : le panneau de
## droite le montre.
func _prepare_choice_in_hand() -> void:
	_prepare_middle()
	var hand: Array[CardView] = _screen.hand_views(BATRACHIANS)
	var chosen: CardView = hand[0]
	for view: CardView in hand:
		if view.highlight() == CardView.Highlight.CLICKABLE:
			chosen = view
			break
	await _click_view(chosen)
	await _hover(_screen.board_half(BIRDS).commander_view(Board.Line.FRONT))
	print("  choisis %s, verrouillée %s" % [_screen.picker.selected, _screen.is_locked()])


## T38, la question 9 du bilan : en phase de combat, une créature du joueur cliquée pour attaquer (bleue),
## sans verrou ; la souris passe sur une créature adverse, sa cible possible : le panneau de droite la
## montre, sans cadenas.
func _prepare_attacker_and_target() -> void:
	_prepare_middle()
	var game: Match = _screen.game
	var frog: CardInstance = _ensure_creature(game.state.players[BATRACHIANS], "grenouille_sentinelle")
	var bird: CardInstance = _ensure_creature(game.state.players[BIRDS], "buse_chasseresse")
	game.state.players[BIRDS].hand.clear()
	_refresh()
	_click(ActionKeys.END_PHASE_BUTTON)
	await _click_view(_view_of(frog))
	await _hover(_view_of(bird))
	print("  attaquant choisi %s, verrouillée %s, le panneau montre la cible %s" % [
		_screen.picker.selected, _screen.is_locked(), _screen.side_panel().zoom().card == bird,
	])


## T29 : la carte verrouillée, puis un clic sur sa race : sa fenêtre reste ouverte quand la souris s'en va
## (ici, sur le plateau), le nom reste clair.
func _prepare_pinned_popup() -> void:
	_prepare_middle()
	await _click_view(_first_occupied_slot(BATRACHIANS))
	await _hover_link(CardText.RACE_LINK, 0)
	var box: TextBox = _screen.side_panel().text_box()
	for piece: TextLinks.Piece in box.links().pieces():
		if piece.link == CardText.RACE_LINK and box.links().is_shown(piece):
			await _click_at(box.label.get_global_rect().position + Vector2(box.links().shown_rect(piece).get_center()))
			break
	await _hover(_first_occupied_slot(BIRDS))
	print("  fenêtre épinglée : %s, %s" % [_screen.side_panel().is_glossary_popup_pinned(), _screen.side_panel().glossary_popup().screen_rect()])


## T30 : le début du match sur un écran tactile : la boîte du texte dit de toucher les cartes, pas de les
## survoler.
func _prepare_touch_welcome() -> void:
	_prepare_start()
	_screen.side_panel().show_welcome(true)


## T30 : les zones où le doigt attrape les boutons du journal et du menu (16×16), cernées par l'outil (le jeu
## ne les dessine pas) : toute la hauteur de la bande du haut, jusqu'au milieu de l'écart entre eux.
func _prepare_touch_areas() -> void:
	_prepare_start()
	var outline := Control.new()
	outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outline.size = Vector2(ScreenLayout.SCREEN_SIZE)
	outline.draw.connect(func() -> void:
		for zone: Rect2i in [ScreenLayout.LOG_BUTTON_TOUCH, ScreenLayout.MENU_BUTTON_TOUCH]:
			outline.draw_rect(Rect2(zone), TOUCH_AREA_COLOR, false, 1.0)
	)
	_screen.add_child(outline)


## T30 : au doigt, en phase de combat : un toucher a choisi une Grenouille Sentinelle pour attaquer (bleue,
## sans verrou depuis T38), puis un appui long sur une Buse Chasseresse adverse la verrouille (liseré clair,
## cadenas, son texte à droite), sans l'attaquer.
func _prepare_long_press() -> void:
	_prepare_middle()
	var game: Match = _screen.game
	var frog: CardInstance = _ensure_creature(game.state.players[BATRACHIANS], "grenouille_sentinelle")
	var bird: CardInstance = _ensure_creature(game.state.players[BIRDS], "buse_chasseresse")
	game.state.players[BIRDS].hand.clear()
	_refresh()
	_click(ActionKeys.END_PHASE_BUTTON)
	await _finger_tap(_view_of(frog))
	var attacks_before: bool = frog.has_attacked
	await _finger_long_press(_view_of(bird))
	print("  appui long : verrouillée %s, choisis %s, la Grenouille a attaqué %s (avant : %s)" % [
		_screen.locked_view() == _view_of(bird), _screen.picker.selected, frog.has_attacked, attacks_before,
	])


# --- Outils --------------------------------------------------------------------------------------


## T30 : le doigt touche cette vue, comme sur un téléphone, et se lève aussitôt.
func _finger_tap(view: Control) -> void:
	await _settle()
	var where: Vector2 = view.get_global_rect().get_center()
	_finger(where, true)
	_finger(where, false)
	await create_timer(ANIMATION_SECONDS).timeout


## T30 : le doigt reste posé sur cette vue le temps d'un appui long, puis se lève.
func _finger_long_press(view: Control) -> void:
	await _settle()
	var where: Vector2 = view.get_global_rect().get_center()
	_finger(where, true)
	await create_timer(TouchSettings.LONG_PRESS_SECONDS + ANIMATION_SECONDS).timeout
	_finger(where, false)
	await create_timer(ANIMATION_SECONDS).timeout


## Le doigt se pose ou se lève à ce point : Godot appuie ou relâche le bouton de la souris qu'il imite avec
## le doigt, puis le dit au doigt lui-même.
func _finger(where: Vector2, pressed: bool) -> void:
	var button := InputEventMouseButton.new()
	button.device = InputEvent.DEVICE_ID_EMULATION
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = pressed
	button.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	button.position = where
	button.global_position = where
	root.push_input(button, true)
	var touch := InputEventScreenTouch.new()
	touch.pressed = pressed
	touch.position = where
	root.push_input(touch, true)


## La vue du plateau qui montre cette carte, ou null.
func _view_of(card: CardInstance) -> CardView:
	for player_index: int in [BATRACHIANS, BIRDS]:
		for view: CardView in _screen.board_half(player_index).views():
			if view.mode == CardView.Mode.CARD and view.card == card:
				return view
	return null


func _new_screen() -> void:
	if _sheet != null:
		_sheet.queue_free()
		_sheet = null
	if _screen != null:
		_screen.queue_free()
		await process_frame
	_screen = (load(MAIN_SCENE) as PackedScene).instantiate() as MatchScreen
	_screen.log_directory = ""
	_screen.animation_time_scale = 0.0
	_screen.settings_path = ""
	root.add_child(_screen)
	await process_frame


func _launch() -> void:
	_screen.start_new_match(SEED)
	_screen.launch_combat()


## Le joueur clique l'élément de cette clé ; puis l'IA joue jusqu'à ce qu'il ait de nouveau la main.
func _click(key: String) -> void:
	_screen.click_key(key)
	_let_ai_play()


## Le moteur attend du joueur cette décision.
func _awaits_human(decision: MatchState.Decision) -> bool:
	var game: Match = _screen.game
	return (
		not _screen.is_ai_thinking() and game.awaited_player() == BATRACHIANS and game.awaited_decision() == decision
	)


## L'IA joue jusqu'à ce que le joueur ait la main.
func _let_ai_play() -> void:
	for _step: int in MAX_STEPS:
		if not _screen.is_ai_thinking():
			return
		_screen.finish_ai_thinking()


## Les deux camps jouent jusqu'à ce que `done` soit vrai : l'IA du jeu choisit aussi pour le joueur,
## en jouant par l'écran, comme à la souris.
func _play_until(done: Callable) -> void:
	var human := AiPlayer.new(BATRACHIANS)
	for _step: int in MAX_STEPS:
		var game: Match = _screen.game
		if game.state.is_over() or done.call(game):
			return
		if _screen.is_ai_thinking():
			_screen.finish_ai_thinking()
			continue
		if _screen.is_response_question_open():
			_screen.answer_response()
		var action: MatchAction = human.choose_action(game)
		if action == null:
			return
		_screen.perform(action)
	printerr("L'état attendu n'est pas venu en %d actions." % MAX_STEPS)


## L'écran relit le moteur après une modification faite par l'outil.
func _refresh() -> void:
	_screen.call("_refresh")


func _open_discard(player_index: int) -> void:
	_screen.open_discard(player_index)


## Le joueur active, comme le Bubos, l'effet qui fait regarder les 3 cartes du dessus de son deck.
func _look_at_deck(game: Match) -> void:
	var batrachians: PlayerState = game.state.players[BATRACHIANS]
	var commanders := CommanderLoader.new().load_file("res://data/commanders.csv")
	var looking: CommanderData = CommanderLoader.find(commanders, "grand_duc_stratege")
	batrachians.front_commander = Commander.new(looking)
	for action: MatchAction in ActionCatalog.legal_actions(game, BATRACHIANS):
		if action.kind == MatchAction.Kind.ACTIVATE_COMMANDER and action.commander_line == Board.Line.FRONT:
			_screen.perform(action)
			return


## La souris se pose sur cette vue et la clique (T29), comme en jeu.
func _click_view(view: Control) -> void:
	await _hover(view)
	await _click_at(view.get_global_rect().get_center())
	print("  clic en %s : verrouillée %s" % [view.get_global_rect().get_center(), _screen.is_locked()])


## Un clic du bouton gauche à ce point de l'écran : il passe par l'écran (_input), puis par ce qu'il touche.
func _click_at(where: Vector2) -> void:
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		click.position = where
		click.global_position = where
		root.push_input(click, true)
	await create_timer(ANIMATION_SECONDS).timeout


## La souris se pose au centre de cette vue, comme un vrai survol.
func _hover(view: Control) -> void:
	await _settle()
	var motion := InputEventMouseMotion.new()
	motion.position = view.get_global_rect().get_center()
	motion.global_position = motion.position
	root.push_input(motion, true)
	await create_timer(ANIMATION_SECONDS + 0.4).timeout


## La souris se pose au milieu d'un morceau de lien du texte du panneau de droite (`which` : son rang
## parmi les morceaux visibles de ce lien, -1 pour le dernier), comme un vrai survol.
func _hover_link(link: String, which: int) -> void:
	await _settle()
	var box: TextBox = _screen.side_panel().text_box()
	var shown: Array[TextLinks.Piece] = []
	for piece: TextLinks.Piece in box.links().pieces():
		if piece.link == link and box.links().is_shown(piece):
			shown.append(piece)
	if shown.is_empty():
		printerr("Aucun lien « %s » dans le texte." % link)
		return
	var piece: TextLinks.Piece = shown[which]
	var motion := InputEventMouseMotion.new()
	motion.position = box.label.get_global_rect().position + Vector2(box.links().shown_rect(piece).get_center())
	motion.global_position = motion.position
	root.push_input(motion, true)
	print("  souris (%d, %d), fenêtre %s" % [motion.position.x, motion.position.y, _screen.side_panel().glossary_popup().screen_rect()])
	await create_timer(ANIMATION_SECONDS).timeout


func _first_occupied_slot(player_index: int) -> CardView:
	for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
		for slot: int in RulesConfig.SLOTS_PER_LINE:
			var view: CardView = _screen.slot_view(player_index, line, slot)
			if view.card != null:
				return view
	return null


func _clear_board(player: PlayerState) -> void:
	for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
		for slot: int in RulesConfig.SLOTS_PER_LINE:
			var entity: CardInstance = player.board.entity_at(line, slot)
			if entity != null:
				player.board.remove(entity)


func _put(player: PlayerState, id: String, line: Board.Line, slot: int) -> CardInstance:
	var existing: CardInstance = player.board.entity_at(line, slot)
	if existing != null:
		player.board.remove(existing)
	var card := CardInstance.new(_cards[id])
	player.board.place(card, line, slot)
	return card


## Une créature de ce joueur en ligne de front, posée au besoin.
func _ensure_creature(player: PlayerState, id: String) -> CardInstance:
	for slot: int in RulesConfig.SLOTS_PER_LINE:
		var entity: CardInstance = player.board.entity_at(Board.Line.FRONT, slot)
		if entity != null and entity.data.is_creature():
			return entity
	return _put(player, id, Board.Line.FRONT, 0)


func _settle() -> void:
	for _frame: int in SETTLE_FRAMES:
		await process_frame


func _save(file_name: String) -> void:
	var image: Image = (_sheet.get_texture() if _sheet != null else root.get_texture()).get_image()
	var path: String = _folder.path_join(file_name + ".png")
	image.save_png(path)
	var large: Image = image.duplicate() as Image
	large.resize(image.get_width() * UPSCALE, image.get_height() * UPSCALE, Image.INTERPOLATE_NEAREST)
	large.save_png(_folder.path_join(file_name + "_x%d.png" % UPSCALE))
	print("  %s (%d×%d)" % [path, image.get_width(), image.get_height()])
