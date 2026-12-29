class_name EffectRegistry
extends RefCounted
## Les effets des cartes, retrouvés par l'id de la carte (CLAUDE.md, règle 6), et ceux des
## commandants, par leur id et leur ligne. Une carte sans texte d'effet n'y figure pas. Le texte de
## chaque carte est rappelé au-dessus de son enregistrement.

static var _effects: Dictionary[String, CardEffect] = {}
static var _front_effects: Dictionary[String, CardEffect] = {}
static var _back_effects: Dictionary[String, CardEffect] = {}


static func effect_of(card_id: String) -> CardEffect:
	if _effects.is_empty():
		_register_all()
	return _effects.get(card_id)


## L'effet du commandant sur cette ligne, ou null.
static func commander_effect_of(commander_id: String, line: Board.Line) -> CardEffect:
	if _effects.is_empty():
		_register_all()
	var effects: Dictionary[String, CardEffect] = _front_effects if line == Board.Line.FRONT else _back_effects
	return effects.get(commander_id)


static func _register_all() -> void:
	_register_batrachians()
	_register_birds()
	_register_bandits()
	_register_commanders()
	_register_heroes()


static func _register_batrachians() -> void:
	# « Quand cette créature meurt, piochez une carte. »
	_effects["grenouille_sentinelle"] = DrawOnDeathEffect.new()
	# « Engager : infligez 1 dégât à une créature adverse. »
	_effects["rainette_lanceuse"] = ActivatedAbility.new(
		DamageCreatureEffect.new(1, CardEffect.CreatureTarget.ENEMY)
	)
	# « Fin de votre tour : cette créature récupère 1 PV. Si cette créature est dans votre défausse,
	# vous pouvez l'invoquer en détruisant un jeton Têtard. »
	_effects["axolotl_regenerant"] = RegenerationEffect.new(1)
	# « Engager : engagez une créature adverse jusqu'à la fin du prochain tour. » (T39 : elle ne coûte
	# plus 1 PV.) Activée pendant le tour de son propriétaire, elle a l'effet de Brume du Marais : la
	# créature adverse ne se dégage pas au début de son prochain tour, le tour suivant.
	_effects["troubadour_batracien"] = ActivatedAbility.new(TapAndLockEffect.new())
	# « Les créatures adverses qui peuvent attaquer cette créature doivent l'attaquer en priorité. »
	# (T39, la phrase du Hoplite.)
	_effects["salamandre_gardienne"] = MustBeAttackedFirstEffect.new()
	# « Engager : soignez 3 PV à l'une de vos créatures. »
	_effects["pretresse_de_la_couveuse"] = ActivatedAbility.new(HealCreatureEffect.new(3))
	# « Les créatures adverses qui peuvent attaquer cette créature doivent l'attaquer en priorité. »
	_effects["crapaud_buffle"] = MustBeAttackedFirstEffect.new()
	# « Tant que cette créature est en jeu, vos autres Batraciens ont +1/0. »
	_effects["grande_salamandre_ancestrale"] = RaceAuraEffect.new("Batracien", 1, 0)
	# « Engager : invoquez un jeton Têtard 0/0 (1 PV). »
	_effects["grappe_d_oeufs_du_grand_etang"] = ActivatedAbility.new(CreateTadpolesEffect.new(1))
	# « Engager : l'une de vos créatures gagne +0/+2 jusqu'à la fin du tour adverse. »
	_effects["palissade_de_roseaux"] = ActivatedAbility.new(
		BuffCreatureEffect.new(0, 2, 0, BuffCreatureEffect.Duration.UNTIL_END_OF_OPPONENT_TURN)
	)
	# « Engagez une créature adverse : elle ne se dégage pas au début du prochain tour de son
	# propriétaire. »
	_effects["brume_du_marais"] = TapAndLockEffect.new()
	# « Changez de ligne l'une de vos créatures ; elle gagne +0/+2 jusqu'à la fin du tour. »
	_effects["repli_dans_le_grand_etang"] = MoveCreatureEffect.new(CardEffect.CreatureTarget.OWN, 2)
	# « Invoquez un jeton Têtard 0/0 (1 PV), puis piochez une carte. »
	_effects["eclosion"] = CreateTadpolesEffect.new(1, 1)


static func _register_birds() -> void:
	# « Engager : une créature adverse a −1 de Défense jusqu'à la fin du tour. »
	_effects["crecerelle_eclaireuse"] = ActivatedAbility.new(
		BuffCreatureEffect.new(0, -1, 0, BuffCreatureEffect.Duration.THIS_TURN, CardEffect.CreatureTarget.ENEMY)
	)
	# « Cette créature inflige 1 dégât de plus aux créatures déjà blessées. »
	_effects["buse_chasseresse"] = BonusDamageToWoundedEffect.new(1)
	# « Quand cette créature tue une créature au combat, piochez une carte. »
	_effects["pie_grieche_ecorcheuse"] = DrawOnCombatKillEffect.new()
	# « Piqué : si cette créature a changé de ligne avant d'attaquer ce tour, elle gagne +2/0 pour
	# cette attaque. »
	_effects["faucon_pelerin"] = DiveEffect.new(2)
	# « Sur le terrain Marécage, cette créature a +1/0. »
	_effects["balbuzard_pecheur"] = TerrainBonusEffect.new(CardIds.SWAMP_TERRAIN, 1, 0)
	# « Engager : changez de ligne une créature adverse. »
	_effects["chouette_tacticienne"] = ActivatedAbility.new(
		MoveCreatureEffect.new(CardEffect.CreatureTarget.ENEMY, 0)
	)
	# « Une fois par tour, quand cette créature tue une créature au combat, elle se dégage. »
	_effects["aigle_royal"] = UntapOnCombatKillEffect.new()
	# « Engager : l'une de vos créatures gagne +1 de portée jusqu'à la fin du tour. »
	_effects["nid_de_guet"] = ActivatedAbility.new(
		BuffCreatureEffect.new(0, 0, 1, BuffCreatureEffect.Duration.THIS_TURN)
	)
	# « Engager : l'une de vos créatures gagne +1/0 jusqu'à la fin du tour. »
	_effects["autel_des_serres_lacerantes"] = ActivatedAbility.new(
		BuffCreatureEffect.new(1, 0, 0, BuffCreatureEffect.Duration.THIS_TURN)
	)
	# « L'une de vos créatures gagne +2/0 jusqu'à la fin du tour. » (race Oiseau)
	_effects["cri_de_chasse"] = BuffCreatureEffect.new(2, 0, 0, BuffCreatureEffect.Duration.THIS_TURN)
	# « Infligez 2 dégâts à une créature. »
	_effects["serres_lacerantes"] = DamageCreatureEffect.new(2)
	# « Jusqu'à la fin du tour, quand l'attaque de l'une de vos créatures inflige des dégâts, elle en
	# inflige 1 de plus. » (race Oiseau)
	_effects["curee"] = AttackBonusDamageEffect.new(1)


## Le deck des bandits d'une escarmouche (GDD, Escarmouche : les bandits) : ses bonus visent
## l'allégeance Détrousseurs, qui réunit trois races (Rongeur, Mustélidé, Oiseau).
static func _register_bandits() -> void:
	# « Quand cette créature meurt, piochez une carte. »
	_effects["rat_passeur"] = DrawOnDeathEffect.new()
	# « Engager : l'une de vos autres créatures Détrousseurs gagne +1/0 jusqu'à la fin du tour. »
	_effects["fouine_guetteuse"] = ActivatedAbility.new(
		BuffCreatureEffect.new(1, 0, 0, BuffCreatureEffect.Duration.THIS_TURN)
		.for_allegiance(CardIds.ROBBERS_ALLEGIANCE)
		.for_another_creature()
	)
	# « Tant que cette créature est en jeu, vos autres Détrousseurs ont +1/0. »
	_effects["glouton_chef_de_bande"] = AllegianceAuraEffect.new(CardIds.ROBBERS_ALLEGIANCE, 1, 0)
	# « Pendant votre phase de combat : dégagez l'une de vos créatures Détrousseurs engagées. » Le sort
	# porte l'allégeance Détrousseurs : il ne cible qu'une créature de cette allégeance (TargetRules).
	_effects["main_leste"] = UntapCreatureEffect.new(CardEffect.PlayWindow.OWN_COMBAT_PHASE)
	# « En réponse à une attaque adverse : l'attaquant a −2/0 jusqu'à la fin du tour. »
	_effects["poudre_aux_yeux"] = WeakenAttackerEffect.new(2)
	# « Engager : l'une de vos créatures Détrousseurs gagne +0/+1 jusqu'à votre prochain tour. »
	_effects["planque"] = ActivatedAbility.new(
		BuffCreatureEffect.new(0, 1, 0, BuffCreatureEffect.Duration.UNTIL_END_OF_OPPONENT_TURN)
		.for_allegiance(CardIds.ROBBERS_ALLEGIANCE)
	)


## Les commandants s'engagent pour produire leur effet : leurs effets ne sont donc pas enveloppés
## dans une ActivatedAbility (voir Match.activate_commander).
static func _register_commanders() -> void:
	# Front : « Engager : invoquez un jeton Têtard 0/0 (1 PV), ou détruisez un jeton Têtard pour
	# piocher une carte. »
	_front_effects["general_batracien"] = ChooseOneEffect.new(
		[CreateTadpolesEffect.new(1), SacrificeTadpoleToDrawEffect.new()] as Array[CardEffect]
	)
	# Arrière : « Engager : vos Batraciens en jeu gagnent +1/+1 jusqu'à votre prochain tour. »
	_back_effects["general_batracien"] = RaceBoostEffect.new("Batracien", 1, 1)
	# Front : « Engager : piochez une carte, puis défaussez une carte. »
	_front_effects["pretresse_du_grand_etang"] = DrawThenDiscardEffect.new(1)
	# Arrière : « Engager : soignez 2 PV à l'une de vos créatures. »
	_back_effects["pretresse_du_grand_etang"] = HealCreatureEffect.new(2)
	# Front : « Engager : l'une de vos créatures Oiseau gagne +1/0 jusqu'à la fin du tour. »
	_front_effects["seigneur_des_serres"] = BuffCreatureEffect.new(
		1, 0, 0, BuffCreatureEffect.Duration.THIS_TURN, CardEffect.CreatureTarget.OWN, "Oiseau"
	)
	# Arrière : « Engager : ce tour, la première de vos créatures Oiseau qui tue une créature au combat
	# se dégage. »
	_back_effects["seigneur_des_serres"] = UntapNextKillerEffect.new("Oiseau")
	# Front : « Engager : regardez les 3 cartes du dessus de votre deck et remettez-les dans l'ordre de
	# votre choix. »
	_front_effects["grand_duc_stratege"] = LookAtTopOfDeckEffect.new(3)
	# Arrière : « Engager : une créature adverse a −1 de Défense jusqu'à la fin du tour. »
	_back_effects["grand_duc_stratege"] = BuffCreatureEffect.new(
		0, -1, 0, BuffCreatureEffect.Duration.THIS_TURN, CardEffect.CreatureTarget.ENEMY
	)


## Les deux héros provisoires du joueur d'une escarmouche (GDD, Escarmouche : les bandits), des
## commandants plus faibles que ceux du POC. « Engager, 1 ressource : » : l'effet coûte 1 ressource en
## plus de l'engagement (ResourceCostEffect).
static func _register_heroes() -> void:
	# Front : « Engager, 1 ressource : l'une de vos créatures gagne +1/0 jusqu'à la fin du tour. »
	_front_effects["heros_guerrier"] = ResourceCostEffect.new(
		BuffCreatureEffect.new(1, 0, 0, BuffCreatureEffect.Duration.THIS_TURN), 1
	)
	# Arrière : « Engager, 1 ressource : l'une de vos créatures gagne +0/+1 jusqu'à votre prochain
	# tour. »
	_back_effects["heros_guerrier"] = ResourceCostEffect.new(
		BuffCreatureEffect.new(0, 1, 0, BuffCreatureEffect.Duration.UNTIL_END_OF_OPPONENT_TURN), 1
	)
	# Front : « Engager : regardez la carte du dessus de votre deck ; vous pouvez la mettre en
	# dessous. »
	_front_effects["heros_lettre"] = LookAtTopOfDeckEffect.new(1, true)
	# Arrière : « Engager, 1 ressource : soignez 1 PV à l'une de vos créatures. »
	_back_effects["heros_lettre"] = ResourceCostEffect.new(HealCreatureEffect.new(1), 1)
