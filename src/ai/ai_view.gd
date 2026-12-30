class_name AiView
extends RefCounted
## Ce que l'IA voit de la table quand elle décide : les plateaux et défausses des deux joueurs, les
## compteurs, et sa propre main. Jamais la main adverse : AiView ne la montre pas, et les notes de
## l'IA ne passent que par lui. Il estime aussi ce que vaudrait une attaque, avec les règles du
## combat (CombatRules) et les caractéristiques du moment que donne le moteur.

var game: Match
var me: PlayerState
var opponent: PlayerState


func _init(match_game: Match, player_index: int) -> void:
	game = match_game
	me = game.state.players[player_index]
	opponent = game.state.opponent_of(player_index)


func is_my_turn() -> bool:
	return game.state.active_player_index == me.index


## C'est mon tour, avant la fin de ma phase de combat : mes créatures peuvent encore attaquer.
func before_my_attacks_end() -> bool:
	return is_my_turn() and game.state.phase in [MatchState.Phase.MAIN, MatchState.Phase.COMBAT]


## Mon objectif rapporte un point par créature adverse tuée au combat (Décimer l'ennemi).
func counts_kills() -> bool:
	return game.objective_of(me.index) is DecimateObjective


## Mon objectif rapporte un point par créature adverse détruite, quelle que soit la cause (Mettre en
## fuite, dans une escarmouche).
func counts_any_kill() -> bool:
	return game.objective_of(me.index) is RoutObjective


## Mon objectif est de Détrousser (les bandits d'une escarmouche).
func wants_loot() -> bool:
	return game.objective_of(me.index) is LootObjective


## L'adversaire veut Détrousser : chaque voleur que je lui laisse lui rapporte un Butin.
func opponent_wants_loot() -> bool:
	return game.objective_of(opponent.index) is LootObjective


## Mon objectif demande de ne pas être blessé (Contenir l'invasion).
func avoids_wounds() -> bool:
	return game.objective_of(me.index) is ContainInvasionObjective


## L'adversaire veut Contenir l'invasion, et je n'ai pas encore brisé sa Paix pendant ce combat.
func peace_to_break() -> bool:
	var objective: ContainInvasionObjective = game.objective_of(opponent.index) as ContainInvasionObjective
	return objective != null and not objective.is_peace_broken_this_combat()


## Ce que vaut une entité : ce qu'on gagne à la tuer, ce qu'on perd si elle meurt.
func value_of(entity: CardInstance) -> float:
	var value: float = game.defense_of(entity) + game.remaining_hp_of(entity)
	if entity.data.is_creature():
		value += game.attack_of(entity)
		if game.range_of(entity) > RulesConfig.MIN_ATTACK_RANGE:
			value += AiWeights.RANGED_BONUS
	return value


## Mon objectif est Contenir l'invasion et ma Paix tient encore : une blessure la briserait.
func my_peace_at_stake() -> bool:
	var objective: ContainInvasionObjective = game.objective_of(me.index) as ContainInvasionObjective
	return objective != null and not objective.is_peace_broken_this_combat()


## T40 : mon plateau est plein et ma main aussi. Plus aucune carte ne s'invoque tant que rien ne meurt
## de mon côté, et chaque pioche en fait défausser une : la partie n'avance plus.
func board_and_hand_full() -> bool:
	return me.board.free_slot_count() == 0 and me.hand.size() >= RulesConfig.MAX_HAND_SIZE


## Ma créature n'atteint aucune ligne adverse d'où elle est : une portée 1 en ligne arrière (GDD,
## Portée et lignes).
func cannot_attack_from_its_line(creature: CardInstance) -> bool:
	var line: Board.Line = me.board.line_of(creature)
	return line == Board.Line.BACK and game.range_of(creature) <= RulesConfig.MIN_ATTACK_RANGE


## C'est ma phase de combat : un dégât que j'inflige maintenant brise la Paix adverse.
func in_my_combat() -> bool:
	return is_my_turn() and game.state.phase == MatchState.Phase.COMBAT


## Mes ressources maximum au début de mon prochain tour : celles de départ du scénario si je n'ai pas
## encore joué (3 dans une escarmouche), une de plus qu'à ce tour sinon.
func next_turn_resources() -> int:
	if me.turns_started == 0:
		return game.starting_resources()
	return mini(me.max_resources + 1, RulesConfig.MAX_RESOURCES)


## L'Attaque que gagnerait cette créature en changeant de ligne avant d'attaquer (Piqué).
func dive_bonus_after_move(creature: CardInstance) -> int:
	var dive: DiveEffect = EffectRegistry.effect_of(creature.data.id) as DiveEffect
	return dive.attack if dive != null and not creature.has_changed_line else 0


## La créature peut encore attaquer ce tour-ci : dégagée, ou engagée par un changement de ligne
## avec Vol (GDD, Vol).
func can_still_attack(creature: CardInstance) -> bool:
	if not creature.data.is_creature() or not me.board.contains(creature) or creature.has_attacked:
		return false
	if not creature.tapped:
		return true
	return creature.has_changed_line and game.has_trait(creature, CardIds.FLYING_TRAIT)


## Les entités adverses que cette créature atteindrait depuis `from_line`, avec `extra_range` de
## portée en plus. Les créatures qui doivent être attaquées en priorité (Hoplite Crapaud-Buffle,
## Salamandre Gardien), s'il y en a à portée, sont les seules cibles.
func reachable_targets(creature: CardInstance, from_line: Board.Line, extra_range: int = 0) -> Array[CardInstance]:
	return _in_reach(opponent.board, from_line, game.range_of(creature) + extra_range, null)


## Mes entités que l'attaquant adverse pourrait viser au replay, si `leaving`, sa cible, sortait de sa
## portée (GDD, Cible qui change pendant une attaque).
func replay_targets(attacker: CardInstance, leaving: CardInstance) -> Array[CardInstance]:
	return _in_reach(me.board, opponent.board.line_of(attacker), game.range_of(attacker), leaving)


## Cette créature est la seule entité de la ligne de front de son propriétaire : si elle recule, la
## ligne de front vide, sa ligne arrière avance aussitôt, et elle avec (GDD, Portée et lignes).
static func empties_front_line(owner: PlayerState, creature: CardInstance) -> bool:
	return owner.board.line_of(creature) == Board.Line.FRONT and owner.board.entities_in(Board.Line.FRONT).size() == 1


## Les dégâts qu'infligerait cette attaque (Attaque − Défense, Piqué, Curée, Buse Chasseresse), avec `extra_attack` pour
## l'attaquant et `defense_change` pour la cible.
func attack_damage(
	attacker: CardInstance, target: CardInstance, extra_attack: int = 0, defense_change: int = 0
) -> int:
	var attack: int = game.attack_of(attacker) + extra_attack
	var effect: CardEffect = EffectRegistry.effect_of(attacker.data.id)
	if effect != null:
		attack += effect.attack_bonus_when_attacking(attacker)
	var defense: int = maxi(game.defense_of(target) + defense_change, 0)
	var amount: int = CombatRules.damage(attack, defense)
	return amount + game.extra_combat_damage(attacker, target, amount, MatchEvents.DamageKind.ATTACK)


## La note d'une attaque (voir AiWeights) : tuer, sinon blesser ; briser la Paix adverse ; moins ce
## que coûtent la riposte (Contre-attaque) et le poison (Peau toxique). Dans une escarmouche (T43) :
## une mort de plus pour Mettre en fuite, un voleur de moins (loot_denial_value), le poison qui tuera
## pour moi ; et pour les bandits, ce que coûte une créature perdue (my_death_cost).
func attack_score(
	attacker: CardInstance, target: CardInstance, extra_attack: int = 0, defense_change: int = 0
) -> float:
	var damage: int = attack_damage(attacker, target, extra_attack, defense_change)
	if is_doomed(target):
		return 0.0
	var poisoning: float = _poisoning_value(attacker, target)
	if damage <= 0 and poisoning <= 0.0:
		return AiWeights.USELESS_ATTACK
	var kills: bool = damage >= game.remaining_hp_of(target)
	if not target.data.is_creature():
		var artifact_score: float = value_of(target) + AiWeights.KILL_BONUS if kills else float(damage)
		var freed: float = loot_denial_value(target) if kills else 0.0
		return artifact_score * AiWeights.ARTIFACT_WEIGHT + freed
	var score: float = float(damage)
	if kills:
		score = AiWeights.KILL_BONUS + value_of(target)
		if counts_kills() and not target.is_token:
			score += AiWeights.OBJECTIVE_KILL_BONUS
		score += rout_reward(target) + loot_denial_value(target)
	elif _poison_finishes(attacker, target, damage):
		score += rout_reward(target) + loot_denial_value(target)
	else:
		score += poisoning
	if peace_to_break():
		score += AiWeights.PEACE_BREAK_BONUS
	if game.has_trait(target, CardIds.TOXIC_SKIN_TRAIT) and not attacker.poisoned:
		score -= AiWeights.POISON_PENALTY + my_death_cost(attacker)
	if not kills and game.has_trait(target, CardIds.COUNTER_ATTACK_TRAIT):
		var riposte: int = CombatRules.damage(game.attack_of(target), game.defense_of(attacker))
		riposte += game.extra_combat_damage(target, attacker, riposte, MatchEvents.DamageKind.RIPOSTE)
		if riposte >= game.remaining_hp_of(attacker):
			score -= value_of(attacker) + my_death_cost(attacker)
		else:
			score -= riposte * AiWeights.RIPOSTE_DAMAGE_WEIGHT
	return score


## La meilleure attaque que cette créature pourrait faire ce tour-ci depuis `from_line`, 0 si elle n'en
## a aucune d'utile.
func best_attack_score(
	attacker: CardInstance, from_line: Board.Line, extra_attack: int = 0, extra_range: int = 0
) -> float:
	if not can_still_attack(attacker):
		return 0.0
	var best: float = 0.0
	for target: CardInstance in reachable_targets(attacker, from_line, extra_range):
		best = maxf(best, attack_score(attacker, target, extra_attack))
	return best


## Ce que gagnerait la meilleure attaque de mes créatures contre cette cible, si sa Défense changeait
## de `defense_change` ou si elle passait sur la ligne `target_line`. `without` n'attaquera pas : la
## créature qui s'engage pour produire l'effet.
func best_attack_on(
	target: CardInstance, target_line: Board.Line, defense_change: int = 0, without: CardInstance = null
) -> float:
	var best: float = 0.0
	for creature: CardInstance in me.board.entities():
		if creature == without or not can_still_attack(creature):
			continue
		var from_line: Board.Line = me.board.line_of(creature)
		if not CombatRules.is_in_range(from_line, target_line, game.range_of(creature)):
			continue
		if _is_forced_elsewhere(creature, from_line, target):
			continue
		best = maxf(best, attack_score(creature, target, 0, defense_change))
	return best


## Ce que valent ensemble mes attaques de ce tour, réparties au mieux : chaque créature attaque une fois,
## chaque cible est comptée une fois (T49). `weakened` : une cible dont la Défense changerait de
## `defense_change`. best_attack_on, lui, ne regarde qu'une cible : il compte une blessure que personne
## n'infligera si l'attaquant a mieux à faire, et oublie la seconde créature quand une première tue déjà.
func best_attacks_total(weakened: CardInstance = null, defense_change: int = 0) -> float:
	var targets: Array[CardInstance] = opponent.board.entities()
	# totals[prises] : le mieux que valent les attaques déjà réparties sur ces cibles, un bit par cible.
	var totals: Array[float] = []
	totals.resize(1 << targets.size())
	for creature: CardInstance in me.board.entities():
		if not can_still_attack(creature):
			continue
		var before: Array[float] = totals.duplicate()
		for target: CardInstance in reachable_targets(creature, me.board.line_of(creature)):
			var change: int = defense_change if target == weakened else 0
			var value: float = attack_score(creature, target, 0, change)
			var bit: int = 1 << targets.find(target)
			for taken: int in before.size():
				if taken & bit == 0:
					totals[taken | bit] = maxf(totals[taken | bit], before[taken] + value)
	return totals.max()


## Les dégâts que la pire attaque adverse infligerait à ma créature, depuis les lignes du moment.
func threat_to(creature: CardInstance) -> int:
	var line: Board.Line = me.board.line_of(creature)
	var worst: int = 0
	for enemy: CardInstance in opponent.board.entities():
		if not enemy.data.is_creature():
			continue
		if CombatRules.is_in_range(opponent.board.line_of(enemy), line, game.range_of(enemy)):
			worst = maxi(worst, attack_damage(enemy, creature))
	return worst


## Mes commandants portent des équipements (GDD, L'équipement et les maîtrises) ; pas ceux du POC, dont
## les effets sont fixes.
func wears_equipment() -> bool:
	return me.has_commanders() and (
		me.front_commander.data.carries_equipment or me.back_commander.data.carries_equipment
	)


## La même menace, pour le prochain tour adverse, vue de mon tour : sans les ennemis qui resteront
## engagés (Troubadour, Brume du Marais) ni ceux que le poison tuera d'ici là.
func threat_next_turn(creature: CardInstance) -> int:
	var line: Board.Line = me.board.line_of(creature)
	var worst: int = 0
	for enemy: CardInstance in opponent.board.entities():
		if not enemy.data.is_creature() or enemy.stays_tapped or is_doomed(enemy):
			continue
		if CombatRules.is_in_range(opponent.board.line_of(enemy), line, game.range_of(enemy)):
			worst = maxi(worst, attack_damage(enemy, creature))
	return worst


## Les entités de `board` qu'une attaque de cette portée atteint depuis `from_line`, sans `excluded` :
## celles qui doivent être attaquées en priorité (Hoplite Crapaud-Buffle, Salamandre Gardien), s'il y
## en a à portée.
func _in_reach(
	board: Board, from_line: Board.Line, attack_range: int, excluded: CardInstance
) -> Array[CardInstance]:
	var in_range: Array[CardInstance] = []
	var first: Array[CardInstance] = []
	for entity: CardInstance in board.entities():
		if entity == excluded or not CombatRules.is_in_range(from_line, board.line_of(entity), attack_range):
			continue
		in_range.append(entity)
		var effect: CardEffect = EffectRegistry.effect_of(entity.data.id)
		if effect != null and effect.must_be_attacked_first():
			first.append(entity)
	return first if not first.is_empty() else in_range


## Une autre entité adverse à portée doit être attaquée en priorité (Hoplite Crapaud-Buffle, Salamandre
## Gardien).
func _is_forced_elsewhere(creature: CardInstance, from_line: Board.Line, target: CardInstance) -> bool:
	for entity: CardInstance in opponent.board.entities():
		if entity == target:
			continue
		var effect: CardEffect = EffectRegistry.effect_of(entity.data.id)
		if effect == null or not effect.must_be_attacked_first():
			continue
		if CombatRules.is_in_range(from_line, opponent.board.line_of(entity), game.range_of(creature)):
			return true
	return false


# --- Escarmouche (T43) ----------------------------------------------------------------------------
# Les bandits veulent Détrousser : un Butin à la fin de leur phase de combat s'ils contrôlent un
# voleur, une créature dégagée sur leur ligne de front, en jeu depuis le début du tour. Le joueur veut
# les Mettre en fuite : une Déroute par créature adverse non-jeton détruite (GDD, Escarmouche : les
# bandits). Tout ce qui suit vaut 0, ou rien, hors d'une escarmouche : l'IA du POC n'en voit rien.


## Ma créature volerait à la fin de ma phase de combat si elle y restait dégagée : sur ma ligne de
## front, en jeu depuis le début du tour.
func could_steal(creature: CardInstance) -> bool:
	if not creature.data.is_creature() or not me.board.contains(creature):
		return false
	if me.board.line_of(creature) != Board.Line.FRONT:
		return false
	return creature.entered_play_on_turn < game.state.turn_number


## Mes voleurs prêts : ceux qui voleraient si ma phase de combat se terminait maintenant.
func ready_thieves() -> Array[CardInstance]:
	var thieves: Array[CardInstance] = []
	for creature: CardInstance in me.board.entities_in(Board.Line.FRONT):
		if could_steal(creature) and not creature.tapped:
			thieves.append(creature)
	return thieves


## Le voleur que je garde dégagé : parmi mes voleurs prêts, celui dont l'attaque vaut le moins (il ne
## risque ni riposte ni poison, et les autres frappent). null si je ne veux pas de Butin, si ce n'est
## plus le moment, ou si personne ne peut voler : alors tout le monde attaque.
func kept_thief() -> CardInstance:
	if not wants_loot() or not before_my_attacks_end():
		return null
	var kept: CardInstance = null
	var lowest: float = INF
	for thief: CardInstance in ready_thieves():
		var attack_value: float = best_attack_score(thief, Board.Line.FRONT)
		if attack_value < lowest:
			kept = thief
			lowest = attack_value
	return kept


## Ce que vaut mon prochain Butin : tout, s'il remplit mon objectif.
func loot_value() -> float:
	var objective: Objective = game.objective_of(me.index)
	if objective.counter + 1 >= objective.threshold:
		return AiWeights.DECISIVE_VALUE
	return AiWeights.LOOT_VALUE


## Ce que je perds à engager cette créature maintenant (capacité, changement de ligne) : le Butin de ce
## tour, si elle est le voleur que je garde.
func loot_given_up_by(creature: CardInstance) -> float:
	return loot_value() if creature == kept_thief() else 0.0


## Ce que je perds à attaquer avec cette créature : le Butin de ce tour, si elle est le voleur que je
## garde. Si Main Leste peut la dégager ensuite, et si la riposte ne la tue pas, elle frappe puis
## vole : je n'y perds que le sort, gardé pour un coup qui en vaut la peine.
func loot_given_up_by_attack(attacker: CardInstance, target: CardInstance) -> float:
	if attacker != kept_thief():
		return 0.0
	if can_untap_by_spell(attacker) and not _dies_attacking(attacker, target):
		return AiWeights.UNTAP_SPELL_KEPT_VALUE
	return loot_value()


## J'ai en main, et je peux payer, un sort qui dégagerait cette créature pendant ma phase de combat
## (Main Leste, qui ne vise qu'une créature de son allégeance).
func can_untap_by_spell(creature: CardInstance) -> bool:
	for card: CardInstance in me.hand:
		if not card.data.is_spell() or card.data.cost > me.resources:
			continue
		if not EffectRegistry.effect_of(card.data.id) is UntapCreatureEffect:
			continue
		if card.data.allegiance == "" or creature.data.is_of_allegiance(card.data.allegiance):
			return true
	return false


## La riposte de la cible (Contre-attaque), si elle survit à l'attaque, tuerait l'attaquant.
func _dies_attacking(attacker: CardInstance, target: CardInstance) -> bool:
	if not game.has_trait(target, CardIds.COUNTER_ATTACK_TRAIT):
		return false
	if attack_damage(attacker, target) >= game.remaining_hp_of(target):
		return false
	var riposte: int = CombatRules.damage(game.attack_of(target), game.defense_of(attacker))
	riposte += game.extra_combat_damage(target, attacker, riposte, MatchEvents.DamageKind.RIPOSTE)
	return riposte >= game.remaining_hp_of(attacker)


## La meilleure attaque que ferait ma créature engagée si un effet la dégageait (Main Leste) : elle
## retrouve ses actions de combat.
func best_attack_score_once_untapped(creature: CardInstance) -> float:
	if not creature.data.is_creature() or not me.board.contains(creature):
		return 0.0
	var best: float = 0.0
	for target: CardInstance in reachable_targets(creature, me.board.line_of(creature)):
		best = maxf(best, attack_score(creature, target))
	return best


## Ce que me coûte, en plus de sa valeur, la mort de l'une de mes créatures : une Déroute pour
## l'adversaire qui veut me Mettre en fuite, et le match si c'est sa dernière.
func my_death_cost(entity: CardInstance) -> float:
	var objective: RoutObjective = game.objective_of(opponent.index) as RoutObjective
	if objective == null or not entity.data.is_creature() or entity.is_token:
		return 0.0
	if objective.counter + 1 >= objective.threshold:
		return AiWeights.DECISIVE_VALUE
	return AiWeights.ROUT_KILL_BONUS


## Ce que rapporte, en plus, la mort de cette créature adverse à qui veut Mettre en fuite : une Déroute,
## et le match si c'est la dernière.
func rout_reward(target: CardInstance) -> float:
	var objective: RoutObjective = game.objective_of(me.index) as RoutObjective
	if objective == null or not target.data.is_creature() or target.is_token:
		return 0.0
	if objective.counter + 1 >= objective.threshold:
		return AiWeights.DECISIVE_VALUE
	return AiWeights.ROUT_KILL_BONUS


## Je veux Mettre en fuite, et le poison tuera cette créature adverse à la fin de ce tour : inutile de
## l'attaquer, de la viser ou de l'engager, elle ne volera plus.
func is_doomed(creature: CardInstance) -> bool:
	if not counts_any_kill() or not is_my_turn() or not creature.poisoned:
		return false
	return opponent.board.contains(creature) and game.remaining_hp_of(creature) <= RulesConfig.POISON_DAMAGE


## Je veux Mettre en fuite, et cette attaque empoisonne une créature adverse (ma Peau toxique) sans la
## tuer : le poison la tuera pour moi, à raison d'un dégât à la fin de chaque tour.
func _poisoning_value(attacker: CardInstance, target: CardInstance) -> float:
	if not counts_any_kill() or target.poisoned or target.is_token or not target.data.is_creature():
		return 0.0
	if not game.has_trait(attacker, CardIds.TOXIC_SKIN_TRAIT):
		return 0.0
	return AiWeights.POISONED_PREY_VALUE


## Je veux Mettre en fuite, et cette attaque laisse à une créature adverse empoisonnée (elle l'est déjà,
## ou ma Peau toxique l'empoisonne) si peu de PV que le poison la tuera à la fin de ce tour : c'est
## une mise à mort, à une phase près.
func _poison_finishes(attacker: CardInstance, target: CardInstance, damage: int) -> bool:
	if not counts_any_kill() or not is_my_turn() or not target.data.is_creature():
		return false
	if not target.poisoned and not game.has_trait(attacker, CardIds.TOXIC_SKIN_TRAIT):
		return false
	return game.remaining_hp_of(target) - damage <= RulesConfig.POISON_DAMAGE


## Les créatures adverses qu'il faudrait toutes tuer ou engager pour que l'adversaire ne prenne pas de
## Butin à son prochain combat, si `removed` quittait le jeu et si `locked` restait engagée (l'un, l'autre ou aucun). Ce sont
## celles de sa ligne de front qui se dégageront au début de son tour ; et, si rien d'autre ne tient
## cette ligne (une créature qui reste engagée, un artéfact), celles de sa ligne arrière aussi, qui
## avanceront dès qu'elle sera vide (GDD, avancée automatique). Une créature invoquée d'ici là ne
## volera pas. Ce que l'IA ne voit pas : Main Leste, dans la main adverse, qui dégage une créature.
func possible_thieves(removed: CardInstance = null, locked: CardInstance = null) -> Array[CardInstance]:
	var front: Array[CardInstance] = []
	var back: Array[CardInstance] = []
	var front_is_held: bool = false
	for entity: CardInstance in opponent.board.entities():
		if entity == removed or is_doomed(entity):
			continue
		var steals: bool = entity.data.is_creature() and entity != locked and not entity.stays_tapped
		if opponent.board.line_of(entity) == Board.Line.BACK:
			if steals:
				back.append(entity)
		elif steals:
			front.append(entity)
		else:
			front_is_held = true
	if not front_is_held:
		front.append_array(back)
	return front


## Une entité tient ma ligne de front sans pouvoir voler : une créature engagée (pendant ma phase
## principale : le joueur l'a engagée pour ce tour, ou elle vient de s'engager pour sa capacité : la
## Fouine ; l'IA ne distingue pas les deux), ou un artéfact. Tant qu'elle y reste, mes créatures
## de la ligne arrière n'avancent pas, et ne volent pas.
func my_front_is_held() -> bool:
	for entity: CardInstance in me.board.entities_in(Board.Line.FRONT):
		if not entity.data.is_creature() or entity.tapped:
			return true
	return false


## Mes voleurs à venir : mes créatures dégagées de la ligne de front ; et celles de la ligne arrière si
## rien ne tient la ligne de front, puisqu'elles avanceront dès qu'elle sera vide. Ce sont les créatures
## que j'expose pour voler, à ce tour ou au suivant.
func my_thieves_to_come() -> Array[CardInstance]:
	var thieves: Array[CardInstance] = []
	var held: bool = my_front_is_held()
	for entity: CardInstance in me.board.entities():
		if not entity.data.is_creature() or entity.tapped:
			continue
		if me.board.line_of(entity) == Board.Line.FRONT or not held:
			thieves.append(entity)
	return thieves


## Parmi ces voleurs possibles, ceux que mes créatures ne tueront pas toutes ce tour-ci : chacune de
## mes créatures qui peut encore attaquer en tue un au plus, à sa portée ; `without` n'attaquera pas (la
## créature qui s'engage pour un effet). Les voleurs de la ligne arrière sont comptés sur la ligne de
## front si tous ceux de devant meurent : ils avancent. Pas tant qu'une autre entité tient cette ligne
## pendant mon combat : une créature que le poison ne tuera qu'à la fin du tour.
func thieves_left_after_my_attacks(
	thieves: Array[CardInstance], without: CardInstance = null
) -> Array[CardInstance]:
	var attackers: Array[CardInstance] = []
	for creature: CardInstance in me.board.entities():
		if creature != without and can_still_attack(creature):
			attackers.append(creature)
	var left: Array[CardInstance] = []
	var front_emptied: bool = true
	for entity: CardInstance in opponent.board.entities_in(Board.Line.FRONT):
		if not thieves.has(entity):
			front_emptied = false
	for thief: CardInstance in thieves:
		var line: Board.Line = opponent.board.line_of(thief)
		var from_front: bool = line == Board.Line.FRONT
		if front_emptied:
			line = Board.Line.FRONT
		var killer: CardInstance = _weakest_killer(attackers, thief, line)
		if killer != null:
			attackers.erase(killer)
			continue
		left.append(thief)
		if from_front:
			front_emptied = false
	return left


## Celle de ces créatures, la plus faible, qui tuerait `thief` d'une attaque s'il était sur `line`.
func _weakest_killer(attackers: Array[CardInstance], thief: CardInstance, line: Board.Line) -> CardInstance:
	var killer: CardInstance = null
	for creature: CardInstance in attackers:
		if not CombatRules.is_in_range(me.board.line_of(creature), line, game.range_of(creature)):
			continue
		if attack_damage(creature, thief) < game.remaining_hp_of(thief):
			continue
		if killer == null or game.attack_of(creature) < game.attack_of(killer):
			killer = creature
	return killer


## Ce que vaut d'empêcher le prochain Butin adverse : tout, s'il remplissait son objectif.
func loot_denial_stake() -> float:
	var objective: Objective = game.objective_of(opponent.index)
	if objective.counter + 1 >= objective.threshold:
		return AiWeights.DECISIVE_VALUE
	return AiWeights.LOOT_DENIAL_VALUE


## Ce que je gagne, contre un adversaire qui veut Détrousser, à détruire `removed` pendant mon tour : le
## prochain Butin empêché s'il ne lui reste aucun voleur possible, un pas vers cela s'il lui en reste
## moins. Et ce que j'y perds : ce Butin, si `removed` tenait seule sa ligne de front sans pouvoir voler
## (une créature qui reste engagée, un artéfact) : sa ligne arrière avance et vole à sa place.
func loot_denial_value(removed: CardInstance) -> float:
	if not opponent_wants_loot() or not is_my_turn():
		return 0.0
	var before: Array[CardInstance] = possible_thieves()
	var after: Array[CardInstance] = possible_thieves(removed)
	if before.is_empty() and not after.is_empty():
		return -loot_denial_stake()
	if not before.has(removed):
		return 0.0
	if after.is_empty():
		return loot_denial_stake()
	if after.size() < before.size():
		return AiWeights.THIEF_KILL_BONUS
	return 0.0


## Ce que je gagne à engager ce voleur possible pour son prochain tour (Troubadour Batracien, Brume du
## Marais) : le prochain Butin empêché, si mes attaques de ce tour ne peuvent pas le tuer et tuent
## tous les autres. `source` s'engage pour l'effet : elle n'attaquera pas. Engager un voleur quand il
## en reste un autre ne retire aucun Butin.
func lock_denial_value(target: CardInstance, source: CardInstance) -> float:
	if not opponent_wants_loot() or not is_my_turn():
		return 0.0
	var before: Array[CardInstance] = possible_thieves()
	if not before.has(target):
		return 0.0
	if not thieves_left_after_my_attacks(before, source).has(target):
		return 0.0
	var others: Array[CardInstance] = possible_thieves(null, target)
	if thieves_left_after_my_attacks(others, source).is_empty():
		return loot_denial_stake()
	return 0.0
