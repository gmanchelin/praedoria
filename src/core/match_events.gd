class_name MatchEvents
extends RefCounted
## Les événements émis par le moteur (CLAUDE.md, règle 3). Objectifs, effets et UI s'y abonnent
## au lieu de fouiller l'état du match. C'est Match qui les émet.
##
## Un abonné ne doit pas appeler l'API du match pendant qu'il reçoit un événement : l'action
## s'intercalerait au milieu de celle en cours. L'IA, par exemple, joue dans sa propre boucle.
##
## Ordre au début du match : match_started, puis les card_drawn des mains de départ (phase encore
## NOT_STARTED), puis le premier tour. Ordre d'un tour : turn_started, entity_untapped,
## commander_untapped, resources_changed (la recharge précède la pioche), phase_changed(DRAW),
## card_drawn (et deck_reshuffled si le deck s'est vidé), la fenêtre de
## pioche (decision_required(PHASE_WINDOW) et les sorts rapides, si un joueur peut en lancer), puis
## phase_changed(MAIN) et, sur le Marécage, decision_required(TERRAIN_TOKEN) puis token_created si le
## joueur invoque son Têtard. Ensuite phase_changed(COMBAT), combat_phase_ended, phase_changed(END),
## les dégâts du poison, avant tout le reste (damage_dealt(POISON), entity_destroyed(POISON)), la
## fenêtre de fin de tour, les effets « Fin de votre tour » (entity_healed de l'Axolotl Régénérant), la
## fin des bonus du tour (entity_stats_changed), la défausse éventuelle au-delà de 8 cartes, et enfin
## turn_ended.
##
## Objectifs : objective_progressed est émis pendant l'événement qui fait progresser le compteur
## (entity_destroyed, combat_phase_ended, turn_ended). Si le seuil est atteint, match_ended suit, une
## fois l'attaque résolue, la phase de combat ou le tour terminés : plus rien ne se passe ensuite. La
## Déroute monte à chaque mort, quelle qu'en soit la cause : match_ended suit alors une fois résolu ce
## qui a tué (le sort et sa réponse, la capacité, l'effet du commandant, le poison de la fin de tour),
## avancée automatique comprise, et aucune fenêtre ne s'ouvre ensuite.
##
## Ordre d'une attaque : entity_tapped, attack_declared, puis la réponse éventuelle du défenseur
## (decision_required(RESPOND), spell_cast, spell_resolved), puis damage_dealt (attaque, puis riposte),
## les statuts (entity_poisoned, entity_hemorrhaging), entity_destroyed, les effets d'une mort au
## combat (card_drawn de la Pie-grièche, entity_untapped de l'Aigle Royal, puis celui du Seigneur des
## Serres), attack_ended, et enfin entity_moved(AUTO_ADVANCE) si une ligne de front s'est vidée. Une
## attaque ratée émet attack_missed au lieu des dégâts ; un replay émet
## decision_required(NEW_ATTACK_TARGET), puis attack_retargeted, ou attack_missed si l'attaquant
## renonce.
##
## Ordre d'un sort : resources_changed, spell_cast, la réponse éventuelle (qui se résout d'abord),
## puis les effets du sort et spell_resolved (ou spell_fizzled s'il n'a plus de cible valide).
##
## Ordre d'une capacité « Engager : » : entity_tapped, le coût en PV éventuel (damage_dealt(COST)),
## ability_activated, puis ses effets. Personne ne peut y répondre.
##
## Ordre de l'effet d'un commandant : resources_changed s'il coûte des ressources, commander_activated,
## puis ses effets. S'il demande un choix, decision_required(EFFECT_DISCARD) ou deck_top_looked puis
## decision_required(DECK_ORDER), et la suite de l'effet une fois le choix fait (card_discarded,
## deck_reordered, deck_top_put_under si la carte regardée va sous le deck, ou deck_top_kept si une seule
## reste dessus).

## Pourquoi une entité a été détruite. Les objectifs en ont besoin : seules les morts au combat
## rapportent un compteur Conquête.
enum DestructionCause {
	## Détruite pour payer un coût : le Têtard de Batramorphose ou de l'Axolotl Régénérant, le
	## Troubadour Batracien qui perd son dernier PV.
	COST,
	## Tuée par une attaque ou par une riposte.
	COMBAT,
	## Tuée par un sort ou un effet de carte.
	EFFECT,
	## Tuée par le poison, en fin de tour.
	POISON,
}

enum DamageKind {
	ATTACK,
	## Contre-attaque : le défenseur qui survit riposte.
	RIPOSTE,
	## Un sort ou un effet de carte : ces dégâts ignorent la Défense.
	EFFECT,
	## Le poison, en fin de tour : la source vaut null.
	POISON,
	## Un coût payé en PV (Troubadour Batracien) : la source est la créature elle-même.
	COST,
}

enum MoveCause {
	## La créature a changé de ligne en phase de combat.
	LINE_CHANGE,
	## La ligne de front s'est vidée : la ligne arrière avance d'elle-même.
	AUTO_ADVANCE,
	## Un effet de carte l'a déplacée (Repli dans le Grand-Étang…).
	EFFECT,
}

@warning_ignore_start("unused_signal")

signal match_started
signal turn_started(player_index: int, turn_number: int)
signal phase_changed(player_index: int, phase: MatchState.Phase)
signal card_drawn(player_index: int, card: CardInstance)
## Le deck s'est vidé : la défausse a été mélangée pour former un nouveau deck.
signal deck_reshuffled(player_index: int)
## Le joueur regarde les cartes du dessus de son deck, celle du dessus d'abord (Bubos, Grand-Duc Stratège).
## Information cachée : l'UI ne les montre qu'à lui.
signal deck_top_looked(player_index: int, cards: Array[CardInstance])
## Le joueur a remis les cartes regardées sur son deck, dans l'ordre de son choix.
signal deck_reordered(player_index: int)
## Le joueur a mis sous son deck la carte qu'il regardait (le lettré).
signal deck_top_put_under(player_index: int)
## Le joueur a remis l'une des cartes regardées sur son deck, et mis les autres dessous (Œil vif).
signal deck_top_kept(player_index: int)
signal resources_changed(player_index: int, resources: int, max_resources: int)
## Le joueur a trop de cartes en main en fin de tour : il doit en défausser `count` de son choix.
signal hand_limit_discard_required(player_index: int, count: int)
signal card_discarded(player_index: int, card: CardInstance)
## La carte quitte la défausse pour être invoquée (Axolotl Régénérant).
signal card_left_discard(player_index: int, card: CardInstance)
## Une créature ou un artéfact arrive en jeu, depuis la main ou depuis la défausse (Axolotl
## régénérant, précédé alors de card_left_discard).
signal entity_summoned(player_index: int, entity: CardInstance, line: Board.Line, slot: int)
## Un jeton créé par un effet arrive en jeu.
signal token_created(player_index: int, token: CardInstance, line: Board.Line, slot: int)
## L'entité a quitté le plateau : en défausse, ou disparue si c'est un jeton.
signal entity_destroyed(player_index: int, entity: CardInstance, cause: DestructionCause)
signal entity_tapped(player_index: int, entity: CardInstance)
## Au début du tour de son propriétaire, ou par un effet.
signal entity_untapped(player_index: int, entity: CardInstance)
## Un effet (Brume du Marais) empêche l'entité, engagée, de se dégager au début du prochain tour de son
## propriétaire. Elle saute ce dégagement sans événement entity_untapped.
signal entity_untap_skipped_next_turn(player_index: int, entity: CardInstance)
## La créature arrive sur ce nouvel emplacement.
signal entity_moved(player_index: int, entity: CardInstance, line: Board.Line, slot: int, cause: MoveCause)
## player_index : le joueur qui attaque ; la cible appartient à son adversaire.
signal attack_declared(player_index: int, attacker: CardInstance, target: CardInstance)
## player_index : le propriétaire de la cible, qui perd `amount` PV (toujours au moins 1).
## dealer_index : le joueur qui inflige ces dégâts (celui de l'attaquant ou du défenseur qui riposte, le
## lanceur du sort, le joueur dont la carte produit l'effet ou paie le coût) ; -1 pour le poison.
signal damage_dealt(
	player_index: int, target: CardInstance, amount: int, source: CardInstance, kind: DamageKind,
	dealer_index: int
)
## Après une réponse, l'attaque est ratée : l'attaquant a quitté le plateau, ou sa cible n'est plus
## éligible sans replay possible, ou il a renoncé au replay. L'attaquant reste engagé.
signal attack_missed(player_index: int, attacker: CardInstance, target: CardInstance)
## Replay : l'attaquant a choisi sa nouvelle cible.
signal attack_retargeted(player_index: int, attacker: CardInstance, target: CardInstance)
## L'attaque est résolue, riposte et morts comprises. L'avancée automatique vient ensuite.
signal attack_ended(player_index: int, attacker: CardInstance, target: CardInstance)
## Le moteur attend une décision de ce joueur, autre que jouer librement son tour : répondre, jouer
## dans une fenêtre de phase, ou choisir la nouvelle cible d'une attaque (MatchState.Decision).
signal decision_required(player_index: int, decision: MatchState.Decision)
## Le sort quitte la main pour la zone de résolution ; ses ressources sont déjà dépensées.
signal spell_cast(player_index: int, card: CardInstance, targets: EffectTargets)
## Le sort a produit son effet, puis est parti en défausse.
signal spell_resolved(player_index: int, card: CardInstance)
## Ses cibles n'étaient plus valides : le sort part en défausse sans effet, son coût reste payé.
signal spell_fizzled(player_index: int, card: CardInstance)
## Une capacité « Engager : » a été activée, ses coûts payés ; ses effets suivent.
signal ability_activated(player_index: int, source: CardInstance, targets: EffectTargets)
## Le commandant de cette ligne s'est engagé pour produire son effet ; ses effets suivent.
signal commander_activated(player_index: int, commander: Commander, line: Board.Line, targets: EffectTargets)
## Au début du tour de son propriétaire.
signal commander_untapped(player_index: int, commander: Commander)
## Les deux commandants ont échangé leur position : voici les nouveaux commandants de front et
## d'arrière.
signal commanders_swapped(player_index: int, front_commander: Commander, back_commander: Commander)
## La créature récupère `amount` PV (toujours au moins 1).
signal entity_healed(player_index: int, entity: CardInstance, amount: int)
## La créature subit Hémorragie (Serres coupantes) : elle ne peut plus être soignée.
signal entity_hemorrhaging(player_index: int, entity: CardInstance)
## La créature est empoisonnée (Peau toxique).
signal entity_poisoned(player_index: int, entity: CardInstance)
## Un bonus temporaire a été ajouté à l'entité, ou a expiré : ses caractéristiques ont changé.
signal entity_stats_changed(player_index: int, entity: CardInstance)
## La phase de combat du joueur actif se termine. `creatures_controlled` donne, par index de joueur, le
## nombre de créatures qu'il contrôle, jetons compris : les objectifs s'en servent (Paix, Conquête).
## `controls_thief` : le joueur actif contrôle un voleur, c'est-à-dire une créature dégagée, sur sa
## ligne de front, en jeu depuis le début du tour (Butin ; GDD, Escarmouche : les bandits).
signal combat_phase_ended(player_index: int, creatures_controlled: Array[int], controls_thief: bool)
## Le compteur d'objectif de ce joueur a progressé (Paix, Conquête, Déroute, Butin).
signal objective_progressed(player_index: int, counter: int, threshold: int)
signal turn_ended(player_index: int, turn_number: int)
## Un objectif a atteint son seuil (VICTORY), ou la limite de tours est dépassée (TIE). winner_index
## vaut -1 en cas de match nul.
signal match_ended(outcome: MatchState.Outcome, winner_index: int)

@warning_ignore_restore("unused_signal")
