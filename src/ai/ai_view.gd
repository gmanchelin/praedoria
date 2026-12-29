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


## Mes ressources maximum au début de mon prochain tour.
func next_turn_resources() -> int:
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
## que coûtent la riposte (Contre-attaque) et le poison (Peau toxique).
func attack_score(
	attacker: CardInstance, target: CardInstance, extra_attack: int = 0, defense_change: int = 0
) -> float:
	var damage: int = attack_damage(attacker, target, extra_attack, defense_change)
	if damage <= 0:
		return AiWeights.USELESS_ATTACK
	var kills: bool = damage >= game.remaining_hp_of(target)
	if not target.data.is_creature():
		var artifact_score: float = value_of(target) + AiWeights.KILL_BONUS if kills else float(damage)
		return artifact_score * AiWeights.ARTIFACT_WEIGHT
	var score: float = float(damage)
	if kills:
		score = AiWeights.KILL_BONUS + value_of(target)
		if counts_kills() and not target.is_token:
			score += AiWeights.OBJECTIVE_KILL_BONUS
	if peace_to_break():
		score += AiWeights.PEACE_BREAK_BONUS
	if game.has_trait(target, CardIds.TOXIC_SKIN_TRAIT) and not attacker.poisoned:
		score -= AiWeights.POISON_PENALTY
	if not kills and game.has_trait(target, CardIds.COUNTER_ATTACK_TRAIT):
		var riposte: int = CombatRules.damage(game.attack_of(target), game.defense_of(attacker))
		riposte += game.extra_combat_damage(target, attacker, riposte, MatchEvents.DamageKind.RIPOSTE)
		if riposte >= game.remaining_hp_of(attacker):
			score -= value_of(attacker)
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
