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
	# « Infligez 2 dégâts à une créature. »
	_effects["serres_lacerantes"] = DamageCreatureEffect.new(2)
	# « Engagez une créature adverse : elle ne se dégage pas au début du prochain tour de son
	# propriétaire. »
	_effects["brume_du_marais"] = TapAndLockEffect.new()
	# Le même texte, en sort rapide.
	_effects["ombre_des_ailes"] = TapAndLockEffect.new()
	# « Changez de ligne l'une de vos créatures ; elle gagne +0/+2 jusqu'à la fin du tour. »
	_effects["repli_dans_le_grand_etang"] = MoveCreatureEffect.new(CardEffect.CreatureTarget.OWN, 2)
