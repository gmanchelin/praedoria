class_name CardEffect
extends RefCounted
## L'effet d'une carte, retrouvé par son id (voir EffectRegistry). Chaque sous-classe ne redéfinit que
## ce que fait sa carte ; par défaut, un effet ne cible rien et ne fait rien.
##
## Un effet ne garde aucun état : il est partagé par tous les exemplaires de la carte, et ce qui
## change en jeu vit dans CardInstance. Il agit sur le match à travers un EffectContext.
##
## Selon la carte, l'effet est :
## - celui d'un sort, qui se résout quand on le lance (resolve) ;
## - une capacité « Engager : » (voir ActivatedAbility), qui se résout quand on l'active ;
## - l'effet d'un commandant sur l'une de ses lignes (voir Match.activate_commander) ;
## - un effet continu, actif tant que la carte est en jeu (continuous_bonus…) ;
## - un effet déclenché par un événement du match (on_combat_kill…). Le moteur appelle ces fonctions
##   avec un contexte dont la source est la carte en jeu, et le contrôleur son propriétaire.

## La créature que l'effet cible : aucune, l'une des siennes, une adverse, ou n'importe laquelle.
enum CreatureTarget { NONE, OWN, ENEMY, ANY }
## Les emplacements que l'effet demande : aucun, des emplacements libres de son plateau pour y créer
## des jetons, ou un emplacement libre de l'autre ligne de la créature ciblée, pour l'y déplacer.
enum PlaceTarget { NONE, FREE_SLOTS_FOR_TOKENS, OTHER_LINE_OF_TARGET }
## Le moment où un sort se joue, quand son texte le précise (GDD, Types de cartes) : n'importe quand
## selon sa vitesse, seulement pendant la phase de combat de celui qui le lance (Main Leste), ou
## seulement en réponse à une attaque adverse (Poudre aux Yeux). Match le vérifie.
enum PlayWindow { ANY, OWN_COMBAT_PHASE, RESPONSE_TO_ENEMY_ATTACK }


func creature_target() -> CreatureTarget:
	return CreatureTarget.NONE


func place_target() -> PlaceTarget:
	return PlaceTarget.NONE


## Nombre d'emplacements demandés, quand place_target() en demande.
func place_count() -> int:
	return 1 if place_target() != PlaceTarget.NONE else 0


## Les effets entre lesquels on choisit (« … ou … ») : le choix est EffectTargets.mode, et les cibles
## sont celles de l'effet choisi (voir ChooseOneEffect). Vide pour un effet sans choix.
func modes() -> Array[CardEffect]:
	return []


## La fenêtre où le sort se joue, en plus des règles de sa vitesse (voir PlayWindow). Seuls les sorts en
## ont une : une capacité ou un commandant suit les règles de son activation.
func window() -> PlayWindow:
	return PlayWindow.ANY


## Une condition de ciblage propre à la carte, vérifiée après les règles communes (TargetRules).
## Renvoie la raison du refus, ou "" si les cibles conviennent.
@warning_ignore("unused_parameter")
func why_targets_rejected(context: EffectContext) -> String:
	return ""


## Ce que fait le sort, une fois ses cibles vérifiées.
@warning_ignore("unused_parameter")
func resolve(context: EffectContext) -> void:
	pass


# --- Capacité « Engager : » -----------------------------------------------------------------------


## La carte a une capacité « Engager : » : elle s'active avec Match.activate().
func is_activated_ability() -> bool:
	return false


## Les PV que la créature perd, en plus de s'engager, pour activer sa capacité (Troubadour Batracien).
func activation_hp_cost() -> int:
	return 0


# --- Effet d'un commandant ------------------------------------------------------------------------


## Les ressources que l'effet d'un commandant coûte, en plus de l'engagement (voir ResourceCostEffect,
## et Match.activate_commander). Seuls les effets des commandants le paient : le coût d'une carte est
## celui de ses données.
func activation_resource_cost() -> int:
	return 0


# --- Effet enveloppé ------------------------------------------------------------------------------


## L'effet que celui-ci enveloppe pour lui ajouter un coût ou une suite (ActivatedAbility,
## ResourceCostEffect, FollowUpEffect), ou null. Une amélioration (MasteryImprovement) descend ainsi
## jusqu'à l'effet qu'elle renforce.
func wrapped_effect() -> CardEffect:
	return null


## Le même effet, autour de `inner` à la place de l'effet enveloppé : même coût, même suite.
@warning_ignore("unused_parameter")
func wrapping(inner: CardEffect) -> CardEffect:
	assert(false, "cet effet n'enveloppe rien.")
	return null


# --- Effets continus ------------------------------------------------------------------------------


## Le bonus que `source`, en jeu, donne à `entity` (elle-même ou une autre entité) tant qu'elle y
## reste, ou null (Soldat Salamandre Ancestrale, Grand Balbuzard Pêcheur).
@warning_ignore("unused_parameter")
func continuous_bonus(game: Match, source: CardInstance, entity: CardInstance) -> StatModifier:
	return null


## L'effet continu touche d'autres entités que sa carte : le moteur annonce alors leur changement de
## caractéristiques quand la carte arrive en jeu ou le quitte.
func affects_other_entities() -> bool:
	return false


## Le bonus d'Attaque de `attacker` pour l'attaque qu'elle est en train de faire (Chevalier Faucon Pèlerin).
@warning_ignore("unused_parameter")
func attack_bonus_when_attacking(attacker: CardInstance) -> int:
	return 0


## Les créatures adverses qui peuvent attaquer cette créature doivent la viser (Hoplite Crapaud-Buffle).
func must_be_attacked_first() -> bool:
	return false


## Les dégâts de plus que cette créature inflige au combat à une créature déjà blessée, si son coup en
## inflige déjà (Buse Chasseresse).
func bonus_damage_to_wounded() -> int:
	return 0


## La carte peut s'invoquer depuis la défausse en détruisant un jeton Têtard (Axolotl Régénérant).
func can_be_summoned_from_discard() -> bool:
	return false


# --- Effets déclenchés ----------------------------------------------------------------------------


## La créature source vient de tuer `victim`, une créature, par une attaque ou une riposte.
@warning_ignore("unused_parameter")
func on_combat_kill(context: EffectContext, victim: CardInstance) -> void:
	pass


## La créature vient de mourir, quelle qu'en soit la cause (combat, sort, poison, coût) : elle a déjà
## quitté le plateau (Grenouille Sentinelle).
@warning_ignore("unused_parameter")
func on_death(context: EffectContext) -> void:
	pass


## Le tour du propriétaire de la carte se termine (« Fin de votre tour : … »).
@warning_ignore("unused_parameter")
func on_end_of_owner_turn(context: EffectContext) -> void:
	pass
