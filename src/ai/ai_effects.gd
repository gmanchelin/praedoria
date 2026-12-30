class_name AiEffects
extends RefCounted
## Ce que vaut pour l'IA un effet (sort, capacité, commandant) joué maintenant sur ces cibles (score),
## et ce que vaut l'effet d'un commandant laissé sur sa ligne pour les tours suivants
## (standing_value). Les notes suivent AiWeights ; un effet que l'IA ne sait pas estimer vaut 0.


static func score(view: AiView, effect: CardEffect, targets: EffectTargets, source: CardInstance) -> float:
	if effect is ResourceCostEffect:
		# L'effet d'un héros qui coûte des ressources (T43) : ce que vaut l'effet, moins ce qu'il coûte.
		var paid: ResourceCostEffect = effect as ResourceCostEffect
		return score(view, paid.effect, targets, source) - paid.resource_cost * AiWeights.SPELL_COST_WEIGHT
	if effect is FollowUpEffect:
		# Un effet et sa suite sur la même cible (T49, Garde haute : l'épée, puis +0/+1) : les deux comptent.
		var chained: FollowUpEffect = effect as FollowUpEffect
		return score(view, chained.effect, targets, source) + score(view, chained.follow_up, targets, source)
	var shape: CardEffect = _chosen_shape(effect, targets)
	if shape is DamageCreatureEffect:
		return _damage_score(view, shape as DamageCreatureEffect, targets.creature)
	if shape is HealCreatureEffect:
		return _heal_score(view, shape as HealCreatureEffect, targets.creature)
	if shape is BuffCreatureEffect:
		return _buff_score(view, shape as BuffCreatureEffect, targets.creature, source)
	if shape is MoveCreatureEffect:
		return _move_score(view, shape as MoveCreatureEffect, targets, source)
	if shape is TapAndLockEffect:
		return _lock_score(view, targets.creature, source)
	if shape is CreateTadpolesEffect:
		return _tadpoles_score(view, shape as CreateTadpolesEffect, targets.places)
	if shape is SacrificeTadpoleToDrawEffect:
		return draw_value(view) - AiWeights.TADPOLE_VALUE
	if shape is DrawThenDiscardEffect or shape is LookAtTopOfDeckEffect:
		return AiWeights.FILTER_VALUE
	if shape is RaceBoostEffect:
		return _race_boost_score(view, shape as RaceBoostEffect)
	if shape is AttackBonusDamageEffect:
		return _attack_bonus_score(view, source.data.race if source != null else "")
	if shape is UntapNextKillerEffect:
		return _untap_score(view, (shape as UntapNextKillerEffect).race)
	if shape is UntapCreatureEffect:
		return _untap_creature_score(view, targets.creature)
	if shape is WeakenAttackerEffect:
		return _weaken_attacker_score(view, shape as WeakenAttackerEffect)
	return 0.0


## Ce que vaut un jeton posé sur `line` s'il reste ensuite `free_slots_after` emplacements libres :
## au-dessous de AiWeights.FREE_SLOTS_KEPT, il prendrait la place des créatures de la main.
static func token_value(free_slots_after: int, line: Board.Line) -> float:
	if free_slots_after < AiWeights.FREE_SLOTS_KEPT:
		return -AiWeights.TADPOLE_VALUE
	var value: float = AiWeights.TADPOLE_VALUE
	if line == Board.Line.BACK:
		value += AiWeights.BACK_LINE_TOKEN_BONUS
	return value


## Piocher une carte, ou seulement trier sa main si elle est déjà pleine (il faudra défausser).
static func draw_value(view: AiView) -> float:
	if view.me.hand.size() >= RulesConfig.MAX_HAND_SIZE:
		return AiWeights.FILTER_VALUE
	return AiWeights.DRAW_VALUE


## Ce que vaut l'effet d'un commandant laissé sur une ligne, pour les tours qui viennent : sert à
## décider d'échanger les commandants. Estimé sans cible précise : les créatures en jeu ne comptent que
## pour un effet qui ne touche qu'elles (Torita, Shogun Kaeru, ligne arrière) ou qui les soigne.
static func standing_value(view: AiView, effect: CardEffect) -> float:
	if effect == null:
		return 0.0
	if effect is ResourceCostEffect:
		var paid: ResourceCostEffect = effect as ResourceCostEffect
		# Un effet payant qui ne vaut pas son prix ne s'active pas : il vaut 0, pas moins.
		return maxf(standing_value(view, paid.effect) - paid.resource_cost * AiWeights.SPELL_COST_WEIGHT, 0.0)
	if effect is FollowUpEffect:
		var chained: FollowUpEffect = effect as FollowUpEffect
		return standing_value(view, chained.effect) + standing_value(view, chained.follow_up)
	if not effect.modes().is_empty():
		var best: float = -INF
		for mode: CardEffect in effect.modes():
			best = maxf(best, standing_value(view, mode))
		return best
	if effect is CreateTadpolesEffect:
		var tadpoles: CreateTadpolesEffect = effect as CreateTadpolesEffect
		return tadpoles.tadpole_count * AiWeights.TADPOLE_VALUE + tadpoles.cards_to_draw * AiWeights.DRAW_VALUE
	if effect is SacrificeTadpoleToDrawEffect:
		return AiWeights.DRAW_VALUE - AiWeights.TADPOLE_VALUE
	if effect is DrawThenDiscardEffect or effect is LookAtTopOfDeckEffect:
		return AiWeights.FILTER_VALUE
	if effect is UntapNextKillerEffect:
		return AiWeights.STANDING_UNTAP_VALUE
	if effect is HealCreatureEffect:
		return mini((effect as HealCreatureEffect).amount, _most_damage(view.me)) * AiWeights.HEAL_VALUE
	if effect is RaceBoostEffect:
		var boost: RaceBoostEffect = effect as RaceBoostEffect
		return creatures_of(view.me, boost.race).size() * _stat_value(view, boost.attack, boost.defense, 0)
	if effect is BuffCreatureEffect:
		return _standing_buff_value(view, effect as BuffCreatureEffect)
	return 0.0


## Ce que gagnerait l'échange des commandants : la valeur des effets dans l'autre disposition, moins
## celle de la disposition actuelle.
static func swap_gain(view: AiView) -> float:
	var front: CommanderData = view.me.front_commander.data
	var back: CommanderData = view.me.back_commander.data
	var current: float = (
		standing_value(view, front.effect_on(Board.Line.FRONT))
		+ standing_value(view, back.effect_on(Board.Line.BACK))
	)
	var swapped: float = (
		standing_value(view, back.effect_on(Board.Line.FRONT))
		+ standing_value(view, front.effect_on(Board.Line.BACK))
	)
	return swapped - current


## Ce que l'échange doit rapporter au moins : AiWeights.SWAP_MARGIN. Rien de tel (T49) si l'autre
## disposition remplit un emplacement vide : elle donne un effet de plus par tour, et le
## retour, qui en ferait perdre un, garde sa marge. Les commandants du POC ont toujours leurs
## deux effets.
static func swap_margin(view: AiView) -> float:
	var front: CommanderData = view.me.front_commander.data
	var back: CommanderData = view.me.back_commander.data
	var current: int = _effect_count(front, back)
	return 0.0 if _effect_count(back, front) > current else AiWeights.SWAP_MARGIN


## Le nombre d'effets que donnent ces deux commandants, `front` devant et `back` derrière.
static func _effect_count(front: CommanderData, back: CommanderData) -> int:
	return int(front.effect_on(Board.Line.FRONT) != null) + int(back.effect_on(Board.Line.BACK) != null)


# --- Effets joués maintenant ----------------------------------------------------------------------


## L'effet qui agit : celui qu'enveloppe une capacité « Engager : », ou le mode choisi d'un effet à
## choix.
static func _chosen_shape(effect: CardEffect, targets: EffectTargets) -> CardEffect:
	var shape: CardEffect = effect
	if shape is ActivatedAbility:
		shape = (shape as ActivatedAbility).effect
	if not shape.modes().is_empty():
		shape = shape.modes()[targets.mode]
	return shape


## Les dégâts d'un effet ignorent la Défense. Tuer par un sort ne compte pas pour Décimer, mais blesser
## pendant sa phase de combat brise la Paix adverse. Tuer ainsi compte pour Mettre en fuite (T43), et
## retire un voleur.
static func _damage_score(view: AiView, effect: DamageCreatureEffect, target: CardInstance) -> float:
	if view.me.board.contains(target):
		return AiWeights.HARMFUL
	if view.is_doomed(target):
		return 0.0
	var value: float = float(effect.amount)
	if effect.amount >= view.game.remaining_hp_of(target):
		value = AiWeights.KILL_BONUS + view.value_of(target)
		value += view.rout_reward(target) + view.loot_denial_value(target)
	if view.in_my_combat() and view.peace_to_break() and target.data.is_creature():
		value += AiWeights.PEACE_BREAK_BONUS
	return value


## T40, la boucle des soins : le plateau des Batraciens est plein, leur main aussi. Un Hoplite en ligne
## arrière, d'où il n'attaque pas, est blessé à chaque tour par un Oiseau de portée 2 et soigné à
## chaque tour par une Guérisseuse : la Paix est brisée à chaque tour, personne ne meurt, et les cartes
## de la main ne s'invoquent jamais (graine 71241 : un nul à 200 tours). Plateau et main pleins, l'IA ne
## soigne plus une créature qui n'attaque pas d'où elle est : elle finit par mourir, et sa place va à une
## carte de la main (une créature qui tire de derrière : voir AiPlayer._fills_board_idle). Seuls les
## Batraciens soignent. Les variantes mesurées : docs/TICKETS.md, T40.
static func _heal_score(view: AiView, effect: HealCreatureEffect, target: CardInstance) -> float:
	if not view.me.board.contains(target):
		return AiWeights.HARMFUL
	if view.board_and_hand_full() and view.cannot_attack_from_its_line(target):
		return 0.0
	return mini(effect.amount, target.damage) * AiWeights.HEAL_VALUE


static func _buff_score(
	view: AiView, effect: BuffCreatureEffect, target: CardInstance, source: CardInstance
) -> float:
	if view.me.board.contains(target):
		return own_buff_score(view, target, effect.attack, effect.defense, effect.attack_range, effect.duration)
	if effect.attack > 0 or effect.defense > 0 or effect.attack_range != 0:
		return AiWeights.HARMFUL
	if not view.before_my_attacks_end():
		return 0.0
	var gain: float = _malus_gain(view, target, effect.defense, source)
	if gain > 0.0:
		return gain
	# Le malus seul ne suffit pas : avec tous les bonus encore à réunir ce tour, peut-être.
	var others: int = boost_still_available(view) + effect.defense
	if others <= 0:
		return gain
	var planned: float = _malus_gain(view, target, effect.defense - others, source)
	return planned * AiWeights.COMBO_PLAN_FACTOR if planned > 0.0 else gain


## Ce que gagnent mes attaques si la Défense de cette créature adverse change de `defense_change`. T49,
## avec des équipements (Feinte) : ce que toutes mes attaques du tour y gagnent ensemble. Les commandants
## du POC gardent leur note.
static func _malus_gain(view: AiView, target: CardInstance, defense_change: int, source: CardInstance) -> float:
	if view.wears_equipment() and source == null:
		return view.best_attacks_total(target, defense_change) - view.best_attacks_total()
	var line: Board.Line = view.opponent.board.line_of(target)
	return view.best_attack_on(target, line, defense_change, source) - view.best_attack_on(target, line, 0, source)


## Un bonus pour l'une de mes créatures : ce que gagne sa meilleure attaque de ce tour (Attaque,
## portée), plus la Défense qui la protège si le bonus dure pendant le tour adverse.
static func own_buff_score(
	view: AiView, creature: CardInstance, attack: int, defense: int, attack_range: int,
	duration: BuffCreatureEffect.Duration
) -> float:
	var value: float = 0.0
	# T43 : le voleur que les bandits gardent dégagé n'attaquera pas, bonus ou non.
	var will_attack: bool = view.before_my_attacks_end() and creature != view.kept_thief()
	if (attack != 0 or attack_range != 0) and will_attack:
		var line: Board.Line = view.me.board.line_of(creature)
		var without_bonus: float = view.best_attack_score(creature, line)
		var gain: float = view.best_attack_score(creature, line, attack, attack_range) - without_bonus
		if gain <= 0.0 and attack > 0:
			# Le bonus seul ne suffit pas : avec tous ceux encore à réunir ce tour, peut-être.
			# Un bonus qui change la portée n'y est pas compté (voir _boost_of) : rien à en retirer.
			var others: int = boost_still_available(view) - (attack if attack_range == 0 else 0)
			if others > 0:
				var planned: float = (
					view.best_attack_score(creature, line, attack + others, attack_range) - without_bonus
				)
				if planned > 0.0:
					gain = planned * AiWeights.COMBO_PLAN_FACTOR
		value += gain
	var lasts_opponent_turn: bool = (
		duration == BuffCreatureEffect.Duration.UNTIL_END_OF_OPPONENT_TURN or not view.is_my_turn()
	)
	if defense > 0 and lasts_opponent_turn:
		value += _protection_value(view, creature, defense)
	return value


## La Défense qui protège ma créature pendant le tour adverse : chaque dégât évité. T49, si mes
## commandants portent des équipements : un ennemi qui ne pourra pas attaquer ne menace personne, et le
## bonus qui empêche une mort passe avant celui qui n'évite qu'une blessure. Les commandants du POC
## gardent leur note.
static func _protection_value(view: AiView, creature: CardInstance, defense: int) -> float:
	if not view.wears_equipment():
		return mini(defense, view.threat_to(creature)) * _defense_value(view)
	var threat: int = view.threat_next_turn(creature)
	var value: float = mini(defense, threat) * _defense_value(view)
	var hp: int = view.game.remaining_hp_of(creature)
	if threat >= hp and threat - defense < hp:
		value += view.value_of(creature) * AiWeights.SAVED_CREATURE_FACTOR
	return value


## Déplacer une créature adverse (Chouette Tacticienne) : ce que gagne ma meilleure attaque contre
## elle, sans la créature qui s'engage pour la déplacer. Déplacer l'une des miennes (Repli dans le
## Grand-Étang) : la tirer de l'attaque déclarée. Reculer la seule entité d'une ligne de front ne sert
## à rien : la ligne arrière avance aussitôt, et elle avec.
static func _move_score(
	view: AiView, effect: MoveCreatureEffect, targets: EffectTargets, source: CardInstance
) -> float:
	var creature: CardInstance = targets.creature
	var new_line: Board.Line = targets.places[0].line
	if view.me.board.contains(creature):
		return _dodge_score(view, creature, new_line, effect.defense_bonus)
	# Seule en ligne de front, la créature adverse y revient aussitôt, avec sa ligne arrière : rien à
	# gagner qu'on sache compter.
	if new_line == Board.Line.BACK and AiView.empties_front_line(view.opponent, creature):
		return 0.0
	if not view.before_my_attacks_end():
		return 0.0
	var line: Board.Line = view.opponent.board.line_of(creature)
	return view.best_attack_on(creature, new_line, 0, source) - view.best_attack_on(creature, line, 0, source)


## Ma créature visée par l'attaque adverse change de ligne, avec la Défense gagnée : ce que j'y gagne.
static func _dodge_score(view: AiView, creature: CardInstance, new_line: Board.Line, defense_bonus: int) -> float:
	var attacker: CardInstance = view.game.pending_attacker()
	if attacker == null or view.game.pending_attack_target() != creature:
		return 0.0
	var harm_now: float = _harm(view, creature, view.attack_damage(attacker, creature))
	var gain: float = harm_now - _harm_after_move(view, attacker, creature, new_line, defense_bonus)
	return gain + AiWeights.DODGE_BONUS if gain > 0.0 else gain


## Le pire que me ferait l'attaque une fois ma créature déplacée, avec sa Défense gagnée. Encore à
## portée, elle la subit ; hors de portée, l'attaquant la rejoue sur une autre de mes entités à sa
## portée, la pire pour moi, ou la rate s'il n'y en a aucune. Si elle quitte seule la ligne de front,
## ma ligne arrière avance aussitôt, et elle avec (GDD, avancée automatique) : voir _harm_after_advance.
static func _harm_after_move(
	view: AiView, attacker: CardInstance, creature: CardInstance, new_line: Board.Line, defense_bonus: int
) -> float:
	if new_line == Board.Line.BACK and AiView.empties_front_line(view.me, creature):
		return _harm_after_advance(view, attacker, creature, defense_bonus)
	var attacker_line: Board.Line = view.opponent.board.line_of(attacker)
	if CombatRules.is_in_range(attacker_line, new_line, view.game.range_of(attacker)):
		return _harm(view, creature, view.attack_damage(attacker, creature, 0, defense_bonus))
	var harm: float = 0.0
	for other: CardInstance in view.replay_targets(attacker, creature):
		harm = maxf(harm, _harm(view, other, view.attack_damage(attacker, other)))
	return harm


## Ma créature, seule en ligne de front, recule : elle revient aussitôt en ligne de front avec mes
## créatures de ligne arrière ; mes artéfacts restent. L'attaque se poursuit sur elle, ou, si une autre
## créature est arrivée sur la ligne visée, se rejoue sur la pire de mes entités à portée. (Mes
## artéfacts, restés en ligne arrière, ne sont pas à portée : l'attaquant atteignait ma ligne de front.)
static func _harm_after_advance(
	view: AiView, attacker: CardInstance, creature: CardInstance, defense_bonus: int
) -> float:
	var attacker_line: Board.Line = view.opponent.board.line_of(attacker)
	var attack_range: int = view.game.range_of(attacker)
	var harm: float = _harm(view, creature, view.attack_damage(attacker, creature, 0, defense_bonus))
	for entity: CardInstance in view.me.board.entities():
		if entity == creature:
			continue
		var line: Board.Line = Board.Line.FRONT if entity.data.is_creature() else view.me.board.line_of(entity)
		if CombatRules.is_in_range(attacker_line, line, attack_range):
			harm = maxf(harm, _harm(view, entity, view.attack_damage(attacker, entity)))
	return harm


## Le mal que me ferait une attaque qui inflige `damage` à mon entité : sa mort, ou ses dégâts ; pour
## une créature, ma Paix brisée en plus. Un artéfact compte moins (AiWeights.ARTIFACT_WEIGHT).
static func _harm(view: AiView, entity: CardInstance, damage: int) -> float:
	if damage <= 0:
		return 0.0
	var harm: float = float(damage)
	if damage >= view.game.remaining_hp_of(entity):
		harm = AiWeights.KILL_BONUS + view.value_of(entity) + view.my_death_cost(entity)
	if not entity.data.is_creature():
		return harm * AiWeights.ARTIFACT_WEIGHT
	if view.my_peace_at_stake():
		harm += AiWeights.PEACE_BREAK_BONUS
	return harm


## Engager une créature adverse pour son prochain tour : elle n'attaquera pas ; et, contre des bandits
## (T43), elle ne volera pas (AiView.lock_denial_value). `source` s'engage pour l'effet, ou null.
static func _lock_score(view: AiView, target: CardInstance, source: CardInstance) -> float:
	if view.me.board.contains(target):
		return AiWeights.HARMFUL
	if target.stays_tapped or not target.data.is_creature() or view.is_doomed(target):
		return 0.0
	var tapper: CardInstance = source if source != null and view.me.board.contains(source) else null
	return (
		view.game.attack_of(target) * AiWeights.LOCK_VALUE_PER_ATTACK * _wound_factor(view)
		+ view.lock_denial_value(target, tapper)
	)


static func _tadpoles_score(view: AiView, effect: CreateTadpolesEffect, places: Array[BoardPlace]) -> float:
	var value: float = effect.cards_to_draw * draw_value(view)
	var free_slots: int = view.me.board.free_slot_count()
	for place: BoardPlace in places:
		free_slots -= 1
		value += token_value(free_slots, place.line)
	return value


static func _race_boost_score(view: AiView, effect: RaceBoostEffect) -> float:
	var value: float = 0.0
	for creature: CardInstance in creatures_of(view.me, effect.race):
		value += own_buff_score(
			view, creature, effect.attack, effect.defense, 0, BuffCreatureEffect.Duration.UNTIL_END_OF_OPPONENT_TURN
		)
	return value


## Curée : chacune de mes créatures (de la race du sort) qui peut encore blesser ce tour, depuis l'une
## ou l'autre ligne (avec Vol, elle peut en changer avant d'attaquer).
static func _attack_bonus_score(view: AiView, race: String) -> float:
	if not view.before_my_attacks_end():
		return 0.0
	var value: float = 0.0
	for creature: CardInstance in creatures_of(view.me, race):
		if _can_wound(view, creature):
			value += AiWeights.BONUS_DAMAGE_VALUE
	return value


static func _can_wound(view: AiView, creature: CardInstance) -> bool:
	if not view.can_still_attack(creature):
		return false
	for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
		for target: CardInstance in view.reachable_targets(creature, line):
			if view.attack_damage(creature, target) > 0:
				return true
	return false


## T34, cumuler ses bonus : les points d'Attaque, ou de Défense adverse en moins, que je peux encore
## réunir ce tour sur une même attaque. Mes commandants dégagés et mes créatures à capacité « Engager : »
## dégagées (en phase principale seulement), mes artéfacts dégagés, et les sorts de bonus de ma main que
## je peux payer, tant que mes ressources suffisent.
static func boost_still_available(view: AiView) -> int:
	var total: int = 0
	var in_main: bool = view.is_my_turn() and view.game.state.phase == MatchState.Phase.MAIN
	var resources: int = view.me.resources
	if in_main and view.me.has_commanders():
		for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
			var commander: Commander = view.me.commander_on(line)
			var effect: CardEffect = commander.data.effect_on(line)
			# Un héros d'une escarmouche paie son effet en ressources (T43).
			var cost: int = effect.activation_resource_cost() if effect != null else 0
			if not commander.tapped and cost <= resources and _boost_of(effect) > 0:
				total += _boost_of(effect)
				resources -= cost
	for entity: CardInstance in view.me.board.entities():
		if entity.tapped or (entity.data.is_creature() and not in_main):
			continue
		var ability: ActivatedAbility = EffectRegistry.effect_of(entity.data.id) as ActivatedAbility
		if ability != null:
			total += _boost_of(ability.effect)
	for card: CardInstance in view.me.hand:
		if not card.data.is_spell() or card.data.cost > resources:
			continue
		var boost: int = _boost_of(EffectRegistry.effect_of(card.data.id))
		if boost > 0:
			total += boost
			resources -= card.data.cost
	return total


## Ce qu'un effet ajoute à une attaque : l'Attaque d'un bonus pour l'une de mes créatures, la Défense
## retirée par un malus pour une créature adverse ; 0 pour tout autre effet. 0 aussi pour un bonus qui
## change la portée (l'Arc de fer) : la portée est exacte, il ne s'ajoute pas à une attaque sur la cible
## que la créature atteint déjà.
static func _boost_of(effect: CardEffect) -> int:
	if effect is ResourceCostEffect:
		return _boost_of((effect as ResourceCostEffect).effect)
	if effect is FollowUpEffect:
		return _boost_of((effect as FollowUpEffect).effect)
	var buff: BuffCreatureEffect = effect as BuffCreatureEffect
	if buff == null or buff.attack_range != 0:
		return 0
	if buff.target == CardEffect.CreatureTarget.ENEMY:
		return maxi(-buff.defense, 0)
	return maxi(buff.attack, 0)


## Eprex, Seigneur des Serres : utile si l'une de mes créatures de cette race peut tuer ce tour.
static func _untap_score(view: AiView, race: String) -> float:
	if not view.before_my_attacks_end():
		return 0.0
	for creature: CardInstance in creatures_of(view.me, race):
		if _can_kill(view, creature):
			return AiWeights.UNTAP_VALUE
	return 0.0


static func _can_kill(view: AiView, creature: CardInstance) -> bool:
	if not view.can_still_attack(creature):
		return false
	for target: CardInstance in view.reachable_targets(creature, view.me.board.line_of(creature)):
		if target.data.is_creature() and view.attack_damage(creature, target) >= view.game.remaining_hp_of(target):
			return true
	return false


## Main Leste (T43) : dégager l'une de mes créatures engagées pendant ma phase de combat. Si je veux un
## Butin et que je n'ai plus de voleur prêt, elle le redevient : elle a frappé, elle vole. Sinon elle
## frappe de nouveau, si ce coup vaut plus que le sort gardé en main.
static func _untap_creature_score(view: AiView, target: CardInstance) -> float:
	if not view.me.board.contains(target):
		return AiWeights.HARMFUL
	if not view.in_my_combat():
		return 0.0
	if view.wants_loot() and view.could_steal(target) and view.ready_thieves().is_empty():
		return view.loot_value()
	return view.best_attack_score_once_untapped(target) - AiWeights.UNTAP_SPELL_KEPT_VALUE


## Poudre aux Yeux (T43) : en réponse à une attaque adverse, l'attaquant perd de l'Attaque. Elle ne
## sert que si elle sauve l'entité visée : une blessure qui ne tue pas attend la prochaine attaque.
static func _weaken_attacker_score(view: AiView, effect: WeakenAttackerEffect) -> float:
	var attacker: CardInstance = view.game.pending_attacker()
	var target: CardInstance = view.game.pending_attack_target()
	if attacker == null or target == null or not view.me.board.contains(target):
		return 0.0
	var hp: int = view.game.remaining_hp_of(target)
	var lost_attack: int = mini(effect.attack_loss, view.game.attack_of(attacker))
	if view.attack_damage(attacker, target) < hp or view.attack_damage(attacker, target, -lost_attack) >= hp:
		return 0.0
	return _harm(view, target, hp) - _harm(view, target, view.attack_damage(attacker, target, -lost_attack))


# --- Outils ---------------------------------------------------------------------------------------


## Mes créatures en jeu de cette race (toutes si `race` est vide).
static func creatures_of(player: PlayerState, race: String) -> Array[CardInstance]:
	var result: Array[CardInstance] = []
	for entity: CardInstance in player.board.entities():
		if entity.data.is_creature() and (race == "" or entity.data.is_of_race(race)):
			result.append(entity)
	return result


static func _most_damage(player: PlayerState) -> int:
	var most: int = 0
	for entity: CardInstance in player.board.entities():
		most = maxi(most, entity.damage)
	return most


## Un bonus durable d'Attaque, de Défense et de portée, sans savoir encore sur quelles cibles.
static func _stat_value(view: AiView, attack: int, defense: int, attack_range: int) -> float:
	return (
		attack * AiWeights.STANDING_ATTACK_VALUE + defense * _defense_value(view)
		+ attack_range * AiWeights.STANDING_RANGE_VALUE
	)


## Un bonus pour l'une de mes créatures, ou un malus pour une créature adverse : un point de Défense
## en moins chez l'adversaire vaut un point d'Attaque de plus chez moi.
static func _standing_buff_value(view: AiView, effect: BuffCreatureEffect) -> float:
	if effect.target == CardEffect.CreatureTarget.ENEMY:
		return _stat_value(view, -effect.defense, -effect.attack, -effect.attack_range)
	return _stat_value(view, effect.attack, effect.defense, effect.attack_range)


static func _defense_value(view: AiView) -> float:
	return AiWeights.DEFENSE_VALUE * _wound_factor(view)


## Qui veut Contenir l'invasion craint davantage les blessures.
static func _wound_factor(view: AiView) -> float:
	return AiWeights.CONTAIN_DEFENSE_FACTOR if view.avoids_wounds() else 1.0
