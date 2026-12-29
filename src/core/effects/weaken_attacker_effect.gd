class_name WeakenAttackerEffect
extends CardEffect
## En réponse à une attaque adverse : l'attaquant a −N/0 jusqu'à la fin du tour (Poudre aux Yeux).
## Le sort ne cible rien : il touche la créature qui attaque. Son Attaque ne descend pas sous 0 (GDD,
## Combat) ; le malus reste jusqu'à la fin du tour, même si elle se dégage et attaque de nouveau.

var attack_loss: int


func _init(lost_attack: int) -> void:
	attack_loss = lost_attack


func window() -> PlayWindow:
	return PlayWindow.RESPONSE_TO_ENEMY_ATTACK


func resolve(context: EffectContext) -> void:
	var attacker: CardInstance = context.game.pending_attacker()
	if attacker != null:
		context.boost(attacker, -attack_loss, 0, 0, context.end_of_this_turn())
