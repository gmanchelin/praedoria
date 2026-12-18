class_name EffectRegistry
extends RefCounted
## Les effets des cartes, retrouvés par l'id de la carte (CLAUDE.md, règle 6). Une carte sans texte
## d'effet n'y figure pas. Le texte de chaque carte est rappelé au-dessus de son enregistrement.

static var _effects: Dictionary[String, CardEffect] = {}


static func effect_of(card_id: String) -> CardEffect:
	if _effects.is_empty():
		_register_all()
	return _effects.get(card_id)


static func _register_all() -> void:
	_register_batrachians()
	_register_birds()


static func _register_batrachians() -> void:
	# « Fin de votre tour : cette créature récupère 1 PV. Si cette créature est dans votre défausse,
	# vous pouvez l'invoquer en détruisant un jeton Têtard. »
	_effects["axolotl_regenerant"] = RegenerationEffect.new(1)
	# « Engager et perdre 1 PV : engagez une créature adverse jusqu'à la fin du prochain tour. »
	# Activée pendant le tour de son propriétaire, elle a l'effet de Brume du marais : la créature
	# adverse ne se dégage pas au début de son prochain tour, le tour suivant.
	_effects["troubadour_batracien"] = ActivatedAbility.new(TapAndLockEffect.new(), 1)
	# « Engager : soignez 3 PV à l'une de vos créatures. »
	_effects["pretresse_de_la_couveuse"] = ActivatedAbility.new(HealCreatureEffect.new(3))
	# « Les créatures adverses qui peuvent attaquer cette créature doivent l'attaquer en priorité. »
	_effects["crapaud_buffle"] = MustBeAttackedFirstEffect.new()
	# « Tant que cette créature est en jeu, vos autres Batraciens ont +0/+1. »
	_effects["grande_salamandre_ancestrale"] = RaceAuraEffect.new("Batracien", 0, 1)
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
	# « Invoquez 2 jetons Têtard 0/0 (1 PV), puis piochez une carte. »
	_effects["eclosion"] = CreateTadpolesEffect.new(2, 1)


static func _register_birds() -> void:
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
	# « Les créatures blessées par cette créature ne peuvent plus être soignées. »
	_effects["milan_depeceur"] = ForbidHealingEffect.new()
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
	# « Engagez une créature adverse : elle ne se dégage pas au début du prochain tour de son
	# propriétaire. »
	_effects["ombre_des_ailes"] = TapAndLockEffect.new()
	# « Jusqu'à la fin du tour, vos créatures infligent 1 dégât de plus aux créatures déjà blessées. »
	_effects["curee"] = BonusDamageToWoundedEffect.new(1)
