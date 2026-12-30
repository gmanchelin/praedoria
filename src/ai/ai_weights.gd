class_name AiWeights
extends RefCounted
## Les poids de l'IA adverse (T09), au même endroit pour l'équilibrage. Une note se compte à peu près
## en ressources : une action vaut d'être jouée si sa note dépasse 0, ce que valent finir la phase et
## passer.

# --- Combat ---------------------------------------------------------------------------------------

## Tuer une entité rapporte sa valeur (voir AiView.value_of), plus ce bonus.
const KILL_BONUS: float = 5.0
## Tuer au combat une créature qui n'est pas un jeton fait progresser Décimer l'ennemi.
const OBJECTIVE_KILL_BONUS: float = 5.0
## Blesser une créature de l'adversaire qui veut Contenir l'invasion brise sa Paix pour ce tour.
const PEACE_BREAK_BONUS: float = 4.0
## Une attaque qui n'inflige aucun dégât ne sert à rien.
const USELESS_ATTACK: float = -1.0
## Attaquer une Peau toxique empoisonne l'attaquant.
const POISON_PENALTY: float = 2.0
## Une riposte qui ne tue pas l'attaquant coûte une part de ses dégâts.
const RIPOSTE_DAMAGE_WEIGHT: float = 0.5
## Un artéfact ne compte ni pour Décimer, ni pour la Paix : le détruire vaut moins.
const ARTIFACT_WEIGHT: float = 0.5
## Une créature de portée 2 ou plus atteint des lignes que les autres n'atteignent pas.
const RANGED_BONUS: float = 1.0
## Changer de ligne sans attaquer, pour atteindre des cibles au prochain tour.
const REPOSITION_VALUE: float = 0.5

# --- Cartes et effets -----------------------------------------------------------------------------

## Une invocation passe avant le reste : elle occupe le plateau. La carte la plus chère d'abord.
const SUMMON_BASE: float = 10.0
## Une créature attaque dès son invocation ; un artéfact, jamais : à coût égal, la créature d'abord.
const CREATURE_SUMMON_BONUS: float = 1.0
## Placer la créature sur la ligne d'où elle attaque (portée 1 devant, portée 2 derrière).
const PREFERRED_LINE_BONUS: float = 0.5
## Une créature de portée 1 qui prendrait en ligne arrière, d'où elle n'attaque pas, le dernier
## emplacement libre du plateau (voir AiPlayer._fills_board_idle) : elle reste en main.
const IDLE_LAST_SLOT: float = -1.0
## Les ressources d'un sort pèsent un peu : il ne se lance que s'il rapporte plus.
const SPELL_COST_WEIGHT: float = 0.3
## Un jeton Têtard : un corps de plus, et de quoi payer Batramorphose.
const TADPOLE_VALUE: float = 1.0
## Le jeton du terrain n'est accepté que s'il reste au moins ce nombre d'emplacements libres après.
const FREE_SLOTS_KEPT: int = 2
## Un jeton créé en ligne arrière y est à l'abri.
const BACK_LINE_TOKEN_BONUS: float = 0.1
## Piocher une carte.
const DRAW_VALUE: float = 1.5
## Piocher puis défausser, ou regarder le dessus de son deck : trier ses cartes.
const FILTER_VALUE: float = 0.5
## Un PV soigné.
const HEAL_VALUE: float = 1.0
## Un point de Défense en plus, quand l'adversaire peut attaquer la créature.
const DEFENSE_VALUE: float = 0.75
## Le bonus de Défense qui empêche la mort d'une créature vaut en plus cette part de sa valeur (T49,
## commandants à équipement). Assez pour choisir la créature à sauver, pas assez pour passer avant une
## invocation.
const SAVED_CREATURE_FACTOR: float = 0.5
## Pour qui veut Contenir l'invasion, éviter les blessures compte davantage.
const CONTAIN_DEFENSE_FACTOR: float = 1.5
## Engager une créature adverse pour son prochain tour : chaque point de son Attaque.
const LOCK_VALUE_PER_ATTACK: float = 1.0
## Un PV payé pour activer une capacité (Troubadour Batracien).
const HP_COST_VALUE: float = 1.0
## Tirer une créature de l'attaque déclarée (Repli dans le Grand-Étang).
const DODGE_BONUS: float = 3.0
## Chacune de mes créatures dont l'attaque infligera un dégât de plus ce tour (Curée).
const BONUS_DAMAGE_VALUE: float = 1.5
## Un bonus qui ne rend pas seul une attaque utile, mais qui y parvient avec ceux que je peux encore
## réunir ce tour (T34) : il vaut cette part du gain final. Assez pour commencer la série, pas assez
## pour passer avant une invocation ; les bonus suivants se notent ensuite sur leur propre gain.
const COMBO_PLAN_FACTOR: float = 0.2
## Se dégager après une mise à mort (Eprex, Seigneur des Serres).
const UNTAP_VALUE: float = 1.5
## Blesser sa propre créature, ou viser l'adversaire avec un effet fait pour les siennes.
const HARMFUL: float = -10.0

# --- Commandants ----------------------------------------------------------------------------------

## Un point d'Attaque durable donné par un commandant, sans savoir encore sur quelle cible.
const STANDING_ATTACK_VALUE: float = 1.0
## Un point de portée durable donné par un commandant.
const STANDING_RANGE_VALUE: float = 0.5
## Se dégager après une mise à mort (Eprex, Seigneur des Serres), sans savoir encore s'il y en aura une.
const STANDING_UNTAP_VALUE: float = 0.5
## Échanger les commandants si l'autre disposition vaut au moins ceci de plus (voir
## AiEffects.standing_value et swap_margin) : sans marge, l'IA les échangerait à chaque tour.
const SWAP_MARGIN: float = 0.5

# --- Escarmouche (T43) ----------------------------------------------------------------------------

## L'action qui remplit mon objectif, ou qui empêche l'adversaire de remplir le sien à son prochain
## tour : elle passe avant tout.
const DECISIVE_VALUE: float = 1000.0
## Détrousser : le Butin que rapporte un voleur gardé dégagé sur la ligne de front. Le dernier voleur
## n'attaque (ou ne s'engage) que pour mieux.
const LOOT_VALUE: float = 20.0
## Mettre en fuite : empêcher le prochain Butin adverse, en tuant ou en engageant le dernier voleur
## possible.
const LOOT_DENIAL_VALUE: float = 20.0
## Tuer un voleur possible quand il en restera d'autres : un pas vers un tour sans Butin.
const THIEF_KILL_BONUS: float = 2.0
## Mettre en fuite compte toute créature adverse détruite, quelle que soit la cause.
const ROUT_KILL_BONUS: float = 5.0
## Main Leste gardée en main : elle pourra faire frapper puis voler la même créature. Elle ne sert à
## frapper une seconde fois que si ce coup vaut plus (une mise à mort).
const UNTAP_SPELL_KEPT_VALUE: float = 4.0
## Le lettré : une carte que je ne connais pas vaut mieux, sur le dessus de mon deck, qu'une carte que
## je ne pourrai pas payer au prochain tour (AiWeights.FILTER_VALUE), et moins qu'une carte payable.
const UNKNOWN_CARD_VALUE: float = 1.0
## Mettre en fuite : empoisonner une créature adverse (Peau toxique), que le poison tuera sans autre
## attaque.
const POISONED_PREY_VALUE: float = 3.0
## Mettre en fuite : une créature à Peau toxique empoisonne tout ce qu'elle attaque et tout ce qui
## l'attaque. Contre des créatures à peu de PV, elle s'invoque avant une carte un peu plus chère.
const TOXIC_SUMMON_BONUS: float = 3.0
## Détrousser : le nombre de créatures que les bandits gardent en jeu. Une de plus qu'il n'en faut pour
## voler : si l'une meurt, l'autre vole au tour suivant.
const BANDITS_EXPOSED: int = 2
## Une créature que les bandits gardent en main plutôt que de l'exposer (voir BANDITS_EXPOSED).
const KEPT_IN_HAND: float = -1.0
## Détrousser : les bandits exposent d'abord leurs créatures les plus sûres, celles que le joueur aura
## le plus de mal à tuer. Un point de Défense y compte comme ce nombre de PV.
const THIEF_DEFENSE_WEIGHT: float = 2.0
