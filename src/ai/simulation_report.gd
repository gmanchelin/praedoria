class_name SimulationReport
extends RefCounted
## Le bilan d'une simulation IA contre IA (T09) : les victoires par allégeance, les matchs nuls avec
## leur graine, pour les rejouer (un nul est un bug à étudier : GDD, Matchs nuls), et les parties qui
## n'ont pas pu aller au bout (action refusée, partie sans fin).

## Le terrain des parties jouées, si on le sait.
const NO_TERRAIN: String = "aucun"
## T39 : les deux cartes dont dépendaient les victoires des Batraciens (Hoplite Crapaud-Buffle, Soldat
## Salamandre Ancestrale). Avec les statistiques, le bilan donne le taux de victoire de leur camp selon
## celles qu'il a jouées dans la partie : c'est la centralisation du deck.
const CENTRAL_CARDS: Array[String] = [CardIds.HOPLITE, CardIds.ANCESTRAL_SALAMANDER]
## Les cas de la centralisation. L'indice d'un cas : 1 si le Hoplite a été joué, plus 2 si la
## Salamandre l'a été (le bit de chaque carte de CENTRAL_CARDS). Affichés dans l'ordre
## CENTRAL_CASE_ORDER.
const CENTRAL_CASES: Array[String] = [
	"ni l'un ni l'autre", "le Hoplite seul", "la Salamandre seule", "les deux"
]
const CENTRAL_CASE_ORDER: Array[int] = [3, 1, 2, 0]
## T39 : le tirage. Une carte de EARLY_DRAW_CARDS arrive « tôt » si l'un de ses exemplaires est parmi
## les N premières cartes du deck mélangé du camp des CENTRAL_CARDS, N étant la profondeur de même
## indice (EARLY_DRAW_DEPTHS). C'est la mesure de la centralisation qui ne dépend pas de la durée de la
## partie (une carte chère n'est jouée que si la partie dure) : elle est lue sur le deck, avant la
## donne. La Salamandre Gardien y est aussi : T39 lui donne la priorité du Hoplite, le poids du deck ne
## doit pas glisser sur elle.
const EARLY_DRAW_CARDS: Array[String] = [
	CardIds.HOPLITE, CardIds.ANCESTRAL_SALAMANDER, CardIds.GUARDIAN_SALAMANDER
]
const EARLY_DRAW_DEPTHS: Array[int] = [10, 12, 10]
## T39 : une partie de ce nombre de tours ou plus (ceux des deux joueurs) est longue, souvent un
## plateau bloqué (docs/propositions/T34_cartes.md, « Le match nul de la graine 5291 »).
const LONG_GAME_TURNS: int = 60
## T43 : une escarmouche vise une dizaine de tours ; au-delà de ce nombre de tours, la partie est trop
## longue (docs/propositions/escarmouche_bandits.md, section 6 : moins de 5 % des parties).
const SKIRMISH_LONG_GAME_TURNS: int = 16
## T43 : le bilan d'une escarmouche liste ce nombre de parties, les plus longues, avec leur graine.
const LONGEST_GAMES_LISTED: int = 5

var games: int = 0
## Le nom du terrain des parties (NO_TERRAIN sans terrain), vide si on ne le sait pas.
var terrain_name: String = ""
## T43 : le nom de l'escarmouche jouée ; vide pour un autre scénario (celui du POC). Avec lui, le bilan
## donne aussi les mesures d'une escarmouche (voir _skirmish_measures).
var skirmish_name: String = ""
## Les allégeances des camps, dans l'ordre des joueurs.
var allegiances: Array[String] = []
var wins: Dictionary[String, int] = {}
var tie_seeds: Array[int] = []
## « graine N : raison », une ligne par partie qui n'a pas pu aller au bout.
var failures: Array[String] = []
## Les tours joués (ceux des deux joueurs) dans les parties terminées.
var total_turns: int = 0
## T39 : les parties terminées de LONG_GAME_TURNS tours ou plus, et la plus longue, avec sa graine
## (-1 si on ne la connaît pas).
var long_games: int = 0
## Les graines et les tours de ces parties longues, dans l'ordre où elles ont été jouées.
var long_game_seeds: Array[int] = []
var long_game_turns: Array[int] = []
var longest_game_turns: int = 0
var longest_game_seed: int = -1
## Par allégeance : la somme de ses compteurs d'objectif à la fin des parties qu'elle a perdues, le
## nombre de ces parties, et son seuil. Son compteur moyen dans ses défaites dit si elle est passée
## près de la victoire (T11).
var defeat_counter_totals: Dictionary[String, int] = {}
var defeats: Dictionary[String, int] = {}
var thresholds: Dictionary[String, int] = {}
## T43 : le nom des compteurs de chaque allégeance (Déroute, Butin…), quand on le sait.
var counter_names: Dictionary[String, String] = {}
## T43 : les tours et la graine de chaque partie terminée, dans l'ordre où elles ont été jouées.
var game_turns: Array[int] = []
var game_seeds: Array[int] = []
## T34 : la simulation compte aussi, carte par carte, les exemplaires piochés, joués (invoqués ou
## lancés) et les capacités « Engager : » activées, pour voir quelles cartes l'IA joue.
var collects_card_statistics: bool = false
var cards_drawn: Dictionary[String, int] = {}
var cards_played: Dictionary[String, int] = {}
var abilities_activated: Dictionary[String, int] = {}
## Le nom affiché de chaque carte comptée, par id.
var card_names: Dictionary[String, String] = {}
## T39, avec les statistiques : par carte, les parties terminées où le camp de la carte l'a jouée au
## moins une fois, et celles qu'il a gagnées.
var games_with_card: Dictionary[String, int] = {}
var wins_with_card: Dictionary[String, int] = {}
## T39 : pour chaque cas de CENTRAL_CASES, les parties terminées et celles que le camp des CENTRAL_CARDS
## a gagnées. Puis les parties où elles ont été en jeu en même temps.
var central_games: Array[int] = [0, 0, 0, 0]
var central_wins: Array[int] = [0, 0, 0, 0]
var together_games: int = 0
var together_wins: int = 0
## T39 : pour chaque carte de EARLY_DRAW_CARDS, les parties terminées et celles que le camp des
## CENTRAL_CARDS a gagnées, selon qu'elle est arrivée tôt ou non.
var early_games: Array[int] = [0, 0, 0]
var early_wins: Array[int] = [0, 0, 0]
var late_games: Array[int] = [0, 0, 0]
var late_wins: Array[int] = [0, 0, 0]
## La partie en cours : les ids des cartes jouées par chaque joueur, le joueur qui a CENTRAL_CARDS
## dans son deck (-1 : aucun), et s'il les a eues en jeu en même temps.
var _played_this_game: Array[Dictionary] = []
var _central_player: int = -1
var _central_together: bool = false
## Pour chaque carte de CENTRAL_CARDS, si elle arrive tôt dans la partie en cours ; vide si on ne connaît
## pas le tirage (set_draw_order).
var _early_this_game: Array[bool] = []
## T49 : par effet de commandant (voir MatchSimulation.commander_effect_label), le nombre de fois où il
## a été activé, toutes parties confondues.
var commander_effects: Dictionary[String, int] = {}
## T49 : ce que portent les héros des parties jouées, une ligne par héros (SimulationOutfit.describe) ;
## vide si aucun commandant ne porte d'équipement (le POC).
var outfit: Array[String] = []
## T49 : par allégeance, le nombre d'échanges de ses deux commandants pendant les parties.
var commander_swaps: Dictionary[String, int] = {}
## Les activations et les échanges de la partie en cours, versés au bilan si elle se termine.
var _pending_commander_effects: Dictionary[String, int] = {}
var _pending_commander_swaps: Dictionary[String, int] = {}


func set_allegiances(names: Array[String]) -> void:
	if not allegiances.is_empty():
		return
	allegiances = names.duplicate()
	for allegiance: String in allegiances:
		wins[allegiance] = 0


func add_victory(allegiance: String, turns: int, seed_value: int = -1) -> void:
	games += 1
	_close_commander_game(true)
	wins[allegiance] = wins.get(allegiance, 0) + 1
	_add_turns(turns, seed_value)


func add_tie(seed_value: int, turns: int) -> void:
	games += 1
	_close_commander_game(true)
	tie_seeds.append(seed_value)
	_add_turns(turns, seed_value)


func _add_turns(turns: int, seed_value: int) -> void:
	total_turns += turns
	game_turns.append(turns)
	game_seeds.append(seed_value)
	if turns >= LONG_GAME_TURNS:
		long_games += 1
		long_game_seeds.append(seed_value)
		long_game_turns.append(turns)
	if turns > longest_game_turns:
		longest_game_turns = turns
		longest_game_seed = seed_value


## Le compteur d'objectif de cette allégeance à la fin d'une partie qu'elle a perdue ; `counter_name` :
## le nom de ses compteurs, si on le sait.
func add_defeat_counter(allegiance: String, counter: int, threshold: int, counter_name: String = "") -> void:
	if counter_name != "":
		counter_names[allegiance] = counter_name
	defeat_counter_totals[allegiance] = defeat_counter_totals.get(allegiance, 0) + counter
	defeats[allegiance] = defeats.get(allegiance, 0) + 1
	thresholds[allegiance] = threshold


func add_failure(seed_value: int, reason: String) -> void:
	_close_commander_game(false)
	failures.append("graine %d : %s" % [seed_value, reason])


## Un exemplaire de cette carte a été pioché (main de départ comprise).
func add_card_drawn(card: CardData) -> void:
	_count(cards_drawn, card)


## Un exemplaire de cette carte a été joué : invoqué (de la main ou de la défausse) ou lancé. Le
## joueur, s'il est donné, compte pour la partie en cours (voir begin_game).
func add_card_played(card: CardData, player_index: int = -1) -> void:
	_count(cards_played, card)
	if player_index >= 0 and player_index < _played_this_game.size():
		_played_this_game[player_index][card.id] = true


## T39 : une partie commence. `central_player` a les cartes de CENTRAL_CARDS dans son deck (-1 : aucun).
func begin_game(central_player: int) -> void:
	_played_this_game.clear()
	for _player: int in RulesConfig.PLAYER_COUNT:
		_played_this_game.append({})
	_central_player = central_player
	_central_together = false
	_early_this_game.clear()


## T39 : l'ordre dans lequel le camp des CENTRAL_CARDS va piocher son deck mélangé (ids des cartes, la
## première piochée d'abord). Note, pour chaque carte de EARLY_DRAW_CARDS, si elle arrive tôt.
func set_draw_order(card_ids: Array[String]) -> void:
	_early_this_game.clear()
	for index: int in EARLY_DRAW_CARDS.size():
		var first_cards: Array[String] = card_ids.slice(0, EARLY_DRAW_DEPTHS[index])
		_early_this_game.append(first_cards.has(EARLY_DRAW_CARDS[index]))


## T39 : le plateau de ce joueur vient de recevoir une entité. Note si les cartes de CENTRAL_CARDS y
## sont en même temps.
func add_board_seen(player_index: int, board: Board) -> void:
	if player_index != _central_player or _central_together:
		return
	var on_board: Dictionary[String, bool] = {}
	for entity: CardInstance in board.entities():
		on_board[entity.data.id] = true
	_central_together = CENTRAL_CARDS.all(func(card_id: String) -> bool: return on_board.has(card_id))


## T39 : la partie commencée par begin_game est terminée ; `winner_index` l'a gagnée (-1 : match nul).
## Elle compte pour le taux de victoire de chaque carte jouée, et pour la centralisation.
func end_game(winner_index: int) -> void:
	for player_index: int in _played_this_game.size():
		var won: int = 1 if player_index == winner_index else 0
		for card_id: String in _played_this_game[player_index]:
			games_with_card[card_id] = games_with_card.get(card_id, 0) + 1
			wins_with_card[card_id] = wins_with_card.get(card_id, 0) + won
	if _central_player < 0 or _central_player >= _played_this_game.size():
		return
	var central_won: int = 1 if winner_index == _central_player else 0
	var central_case: int = 0
	for bit: int in CENTRAL_CARDS.size():
		if _played_this_game[_central_player].has(CENTRAL_CARDS[bit]):
			central_case += 1 << bit
	central_games[central_case] += 1
	central_wins[central_case] += central_won
	if _central_together:
		together_games += 1
		together_wins += central_won
	for index: int in _early_this_game.size():
		if _early_this_game[index]:
			early_games[index] += 1
			early_wins[index] += central_won
		else:
			late_games[index] += 1
			late_wins[index] += central_won


## T39 : la part des parties où le camp de cette carte l'a jouée, et qu'il a gagnées ; 0 sans partie.
func win_rate_with_card(card_id: String) -> float:
	return _rate(wins_with_card.get(card_id, 0), games_with_card.get(card_id, 0))


## T39 : le taux de victoire du camp des CENTRAL_CARDS dans ce cas de CENTRAL_CASES.
func central_win_rate(central_case: int) -> float:
	return _rate(central_wins[central_case], central_games[central_case])


## T39 : le taux de victoire du camp des CENTRAL_CARDS quand elles ont été en jeu en même temps.
func together_win_rate() -> float:
	return _rate(together_wins, together_games)


static func _rate(won: int, played: int) -> float:
	return float(won) / played if played > 0 else 0.0


## La capacité « Engager : » de cette carte a été activée.
func add_ability_activated(card: CardData) -> void:
	_count(abilities_activated, card)


## La part des exemplaires piochés de cette carte qui ont été joués, entre 0 et 1 ; 0 si aucun ne l'a été.
func play_rate(card_id: String) -> float:
	var drawn: int = cards_drawn.get(card_id, 0)
	return float(cards_played.get(card_id, 0)) / drawn if drawn > 0 else 0.0


## Les statistiques des cartes, une ligne par carte piochée, par ordre alphabétique des ids : la part
## des exemplaires piochés qui ont été joués, et les capacités activées par partie.
func card_statistics() -> String:
	var lines: Array[String] = ["Cartes jouées / piochées (capacités activées par partie) :"]
	var ids: Array[String] = []
	ids.assign(cards_drawn.keys())
	ids.sort()
	for card_id: String in ids:
		var line: String = "  %s : %s %% (%d / %d)" % [
			card_names[card_id], _decimal(play_rate(card_id) * 100.0), cards_played.get(card_id, 0),
			cards_drawn[card_id]
		]
		if abilities_activated.has(card_id) and games > 0:
			line += ", %s activations par partie" % _decimal(float(abilities_activated[card_id]) / games)
		lines.append(line)
	if not games_with_card.is_empty():
		lines.append(_card_win_rates())
	if central_games.any(func(count: int) -> bool: return count > 0):
		lines.append(_centralization())
	return "\n".join(lines)


## T39 : le taux de victoire du camp de chaque carte quand il l'a jouée, à comparer à sa moyenne.
func _card_win_rates() -> String:
	var lines: Array[String] = ["Victoires du camp de la carte quand il l'a jouée (victoires / parties) :"]
	var ids: Array[String] = []
	ids.assign(games_with_card.keys())
	ids.sort()
	for card_id: String in ids:
		lines.append(_rate_line(
			card_names.get(card_id, card_id), wins_with_card[card_id], games_with_card[card_id]
		))
	return "\n".join(lines)


## T39 : le taux de victoire du camp des CENTRAL_CARDS selon celles qu'il a jouées.
func _centralization() -> String:
	var names: Array[String] = []
	for card_id: String in CENTRAL_CARDS:
		names.append(card_names.get(card_id, card_id))
	var lines: Array[String] = [
		"Centralisation, victoires du camp selon qu'il a joué %s (victoires / parties) :" % " et ".join(names)
	]
	for central_case: int in CENTRAL_CASE_ORDER:
		lines.append(_rate_line(
			CENTRAL_CASES[central_case], central_wins[central_case], central_games[central_case]
		))
	lines.append(_rate_line("les deux en jeu en même temps", together_wins, together_games))
	if _sum(early_games) + _sum(late_games) > 0:
		lines.append(_early_draws())
	return "\n".join(lines)


## T39 : le taux de victoire du camp des CENTRAL_CARDS selon que chaque carte de EARLY_DRAW_CARDS est
## arrivée tôt ou non.
func _early_draws() -> String:
	var lines: Array[String] = [
		"Tirage, victoires du camp selon que la carte est parmi les premières de son deck mélangé"
			+ " (victoires / parties) :"
	]
	for index: int in EARLY_DRAW_CARDS.size():
		var card_name: String = card_names.get(EARLY_DRAW_CARDS[index], EARLY_DRAW_CARDS[index])
		var depth: int = EARLY_DRAW_DEPTHS[index]
		lines.append(_rate_line(
			"%s dans les %d premières" % [card_name, depth], early_wins[index], early_games[index]
		))
		lines.append(_rate_line(
			"%s pas dans les %d premières" % [card_name, depth], late_wins[index], late_games[index]
		))
	return "\n".join(lines)


## T39 : l'écart, en points, entre le taux de victoire du camp quand cette carte de EARLY_DRAW_CARDS
## arrive tôt et quand elle n'arrive pas tôt.
func early_draw_gap(index: int) -> float:
	return (_rate(early_wins[index], early_games[index]) - _rate(late_wins[index], late_games[index])) * 100.0


static func _sum(counts: Array[int]) -> int:
	var total: int = 0
	for count: int in counts:
		total += count
	return total


static func _rate_line(label: String, won: int, played: int) -> String:
	return "  %s : %s %% (%d / %d)" % [label, _decimal(_rate(won, played) * 100.0), won, played]


func _count(table: Dictionary[String, int], card: CardData) -> void:
	table[card.id] = table.get(card.id, 0) + 1
	card_names[card.id] = card.display_name


## La part des parties terminées que cette allégeance a gagnées, entre 0 et 1.
func win_rate(allegiance: String) -> float:
	return float(wins.get(allegiance, 0)) / games if games > 0 else 0.0


func average_turns() -> float:
	return float(total_turns) / games if games > 0 else 0.0


## Le compteur d'objectif moyen de cette allégeance à la fin des parties qu'elle a perdues.
func average_defeat_counter(allegiance: String) -> float:
	var defeat_count: int = defeats.get(allegiance, 0)
	return float(defeat_counter_totals.get(allegiance, 0)) / defeat_count if defeat_count > 0 else 0.0


func is_clean() -> bool:
	return tie_seeds.is_empty() and failures.is_empty()


## Le bilan, en français, prêt à afficher.
func summary() -> String:
	var lines: Array[String] = []
	lines.append("Simulation IA contre IA : %d parties terminées." % games)
	if skirmish_name != "":
		lines.append("Scénario : " + skirmish_name)
	if terrain_name != "":
		lines.append("Terrain : " + terrain_name)
	for outfit_line: String in outfit:
		lines.append("Équipement, " + outfit_line)
	for allegiance: String in allegiances:
		var line: String = "%s : %d victoires (%s %%)" % [
			allegiance, wins[allegiance], _decimal(win_rate(allegiance) * 100.0)
		]
		if defeats.get(allegiance, 0) > 0:
			line += ", compteur moyen dans ses défaites : %s / %d" % [
				_decimal(average_defeat_counter(allegiance)), thresholds[allegiance]
			]
		lines.append(line)
	var tie_list: Array[String] = []
	for seed_value: int in tie_seeds:
		tie_list.append(str(seed_value))
	if tie_seeds.is_empty():
		lines.append("Matchs nuls : 0")
	else:
		lines.append("Matchs nuls : %d, graines à rejouer : %s" % [tie_seeds.size(), ", ".join(tie_list)])
	lines.append("Durée moyenne : %s tours (ceux des deux joueurs)" % _decimal(average_turns()))
	var longest: String = ""
	if longest_game_turns > 0:
		longest = " (la plus longue : %d tours%s)" % [
			longest_game_turns, ", graine %d" % longest_game_seed if longest_game_seed >= 0 else ""
		]
	lines.append("Parties de %d tours ou plus : %d%s" % [LONG_GAME_TURNS, long_games, longest])
	if long_games > 0:
		var long_list: Array[String] = []
		for index: int in long_game_seeds.size():
			long_list.append("%d (%d tours)" % [long_game_seeds[index], long_game_turns[index]])
		lines.append("  graines : " + ", ".join(long_list))
	if skirmish_name != "":
		lines.append_array(_skirmish_measures())
	lines.append("Parties en erreur : %d" % failures.size())
	for failure: String in failures:
		lines.append("  " + failure)
	return "\n".join(lines)


## Un nombre à une décimale, avec la virgule française.
static func _decimal(value: float) -> String:
	return ("%.1f" % value).replace(".", ",")


# --- Escarmouche (T43) ----------------------------------------------------------------------------


## Les parties terminées de plus de `turns` tours (ceux des deux joueurs).
func games_longer_than(turns: int) -> int:
	var count: int = 0
	for game_length: int in game_turns:
		if game_length > turns:
			count += 1
	return count


## Les indices, dans game_turns et game_seeds, des `count` parties les plus longues : la plus longue
## d'abord, et à durée égale la première jouée.
func longest_games(count: int) -> Array[int]:
	var indices: Array[int] = []
	indices.assign(range(game_turns.size()))
	indices.sort_custom(func(a: int, b: int) -> bool:
		return game_turns[a] > game_turns[b] or (game_turns[a] == game_turns[b] and a < b)
	)
	return indices.slice(0, count)


## Le nombre de parties terminées par durée (tours des deux joueurs).
func games_by_turns() -> Dictionary[int, int]:
	var counts: Dictionary[int, int] = {}
	for game_length: int in game_turns:
		counts[game_length] = counts.get(game_length, 0) + 1
	return counts


## Les mesures d'une escarmouche qui ne sont pas déjà dans le bilan (victoires, durée moyenne, nuls) :
## les parties trop longues, la répartition des durées, les plus longues avec leur graine, et le
## compteur moyen du perdant sous son nom (le Butin pris lors d'une victoire du joueur).
func _skirmish_measures() -> Array[String]:
	var lines: Array[String] = []
	var too_long: int = games_longer_than(SKIRMISH_LONG_GAME_TURNS)
	lines.append("Parties de plus de %d tours : %d (%s %%)" % [
		SKIRMISH_LONG_GAME_TURNS, too_long, _decimal(_rate(too_long, games) * 100.0)
	])
	var by_turns: Dictionary[int, int] = games_by_turns()
	var lengths: Array[int] = by_turns.keys()
	lengths.sort()
	var spread: Array[String] = []
	for game_length: int in lengths:
		spread.append("%d : %d" % [game_length, by_turns[game_length]])
	if not spread.is_empty():
		lines.append("Durées (tours : parties) : " + ", ".join(spread))
	var longest: Array[String] = []
	for index: int in longest_games(LONGEST_GAMES_LISTED):
		longest.append("graine %d (%d tours)" % [game_seeds[index], game_turns[index]])
	if not longest.is_empty():
		lines.append("Les plus longues : " + ", ".join(longest))
	for index: int in allegiances.size():
		var loser: String = allegiances[index]
		if allegiances.size() != RulesConfig.PLAYER_COUNT or defeats.get(loser, 0) == 0:
			continue
		var winner: String = allegiances[(index + 1) % RulesConfig.PLAYER_COUNT]
		lines.append("%s lors d'une victoire de %s : %s / %d en moyenne" % [
			counter_names.get(loser, "Compteur"), winner, _decimal(average_defeat_counter(loser)),
			thresholds[loser]
		])
	return lines


# --- Effets des commandants (T49) -----------------------------------------------------------------


## L'effet de commandant de ce libellé (le commandant et sa ligne, ou l'équipement ou la maîtrise qui
## le donne) a été activé une fois.
func add_commander_effect(label: String) -> void:
	_pending_commander_effects[label] = _pending_commander_effects.get(label, 0) + 1


## Un commandant des parties jouées a cet effet : le bilan le cite même s'il ne sert jamais.
func note_commander_effect(label: String) -> void:
	if not commander_effects.has(label):
		commander_effects[label] = 0


## Cette allégeance a échangé une fois ses deux commandants pendant une partie.
func add_commander_swap(allegiance: String) -> void:
	_pending_commander_swaps[allegiance] = _pending_commander_swaps.get(allegiance, 0) + 1


## La partie en cours se termine : ses activations et ses échanges comptent si elle est allée au bout
## (`finished`), pas si elle s'est arrêtée sur une erreur, puisque les moyennes sont par partie terminée.
func _close_commander_game(finished: bool) -> void:
	if finished:
		for label: String in _pending_commander_effects:
			commander_effects[label] = commander_effects.get(label, 0) + _pending_commander_effects[label]
		for allegiance: String in _pending_commander_swaps:
			commander_swaps[allegiance] = commander_swaps.get(allegiance, 0) + _pending_commander_swaps[allegiance]
	_pending_commander_effects.clear()
	_pending_commander_swaps.clear()


## Le nombre moyen d'activations de cet effet par partie terminée ; 0 sans partie.
func commander_effect_rate(label: String) -> float:
	return float(commander_effects.get(label, 0)) / games if games > 0 else 0.0


## Combien de fois chaque effet de commandant a servi, par partie, une ligne par effet dans l'ordre
## alphabétique (un effet porté qui n'a jamais servi : 0), puis les échanges de commandants de chaque
## allégeance. Vide si aucun commandant n'a d'effet.
func commander_statistics() -> String:
	if commander_effects.is_empty() and commander_swaps.is_empty():
		return ""
	var lines: Array[String] = ["Effets des commandants (activations par partie) :"]
	var labels: Array[String] = []
	labels.assign(commander_effects.keys())
	labels.sort()
	for label: String in labels:
		lines.append("  %s : %s (%d)" % [label, _two_decimals(commander_effect_rate(label)), commander_effects[label]])
	for allegiance: String in allegiances:
		if commander_swaps.has(allegiance):
			var swaps: int = commander_swaps[allegiance]
			lines.append("  Échanges des commandants, %s : %s (%d)" % [
				allegiance, _two_decimals(float(swaps) / games if games > 0 else 0.0), swaps
			])
	return "\n".join(lines)


## Un nombre à deux décimales, avec la virgule française.
static func _two_decimals(value: float) -> String:
	return ("%.2f" % value).replace(".", ",")
