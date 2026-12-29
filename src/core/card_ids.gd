class_name CardIds
extends RefCounted
## Les identifiants et traits de data/ que le code cite par leur nom (les règles du moteur, et l'UI
## pour les statuts). S'ils changent dans les données, c'est ici qu'il faut les changer.

## Trait de la race Batracien : détruire un de ses jetons Têtard réduit le coût d'invocation.
const BATRAMORPHOSIS_TRAIT: String = "Batramorphose"
## Trait de la race Oiseau : attaquer et changer de ligne en s'engageant une seule fois.
const FLYING_TRAIT: String = "Vol"
## Le défenseur qui survit riposte avec le même calcul de dégâts.
const COUNTER_ATTACK_TRAIT: String = "Contre-attaque"
## Une créature qui attaque celle-ci, ou qu'elle attaque, est empoisonnée.
const TOXIC_SKIN_TRAIT: String = "Peau toxique"
## À l'issue d'un combat, la créature attaquée subit Hémorragie : elle ne peut plus être soignée.
const SHARP_TALONS_TRAIT: String = "Serres coupantes"
## Les statuts d'une créature, décrits dans data/traits.csv : leur marqueur sur la carte affiche
## leur effet en infobulle.
const POISONED_STATUS: String = "Empoisonné"
const HEMORRHAGE_STATUS: String = "Hémorragie"
## Le jeton Têtard, dans data/tokens.csv.
const TADPOLE_TOKEN: String = "tetard"
## Hoplite Crapaud-Buffle et Soldat Salamandre Ancestrale : la simulation mesure combien les victoires
## des Batraciens dépendent de ces deux cartes (T39, SimulationReport.CENTRAL_CARDS).
const HOPLITE: String = "crapaud_buffle"
const ANCESTRAL_SALAMANDER: String = "grande_salamandre_ancestrale"
## La Salamandre Gardien, qui porte depuis T39 la priorité du Hoplite : la simulation suit aussi son
## tirage (SimulationReport.EARLY_DRAW_CARDS).
const GUARDIAN_SALAMANDER: String = "salamandre_gardienne"
## Le terrain Marécage, celui du scénario du POC (Grand Balbuzard Pêcheur y a +1/0).
const SWAMP_TERRAIN: String = "marecage"
## Les types d'objectifs de data/scenarios.csv (voir ObjectiveFactory).
## Contenir l'invasion : les Pacifistes gagnent des compteurs Paix.
const CONTAIN_INVASION_OBJECTIVE: String = "contenir_l_invasion"
## Décimer l'ennemi : l'Armée des prédateurs gagne des compteurs Conquête.
const DECIMATE_OBJECTIVE: String = "decimer_l_ennemi"
## Mettre en fuite : le joueur d'une escarmouche gagne des compteurs Déroute.
const ROUT_OBJECTIVE: String = "mettre_en_fuite"
## Détrousser : les bandits d'une escarmouche gagnent des compteurs Butin.
const LOOT_OBJECTIVE: String = "detrousser"
## L'allégeance des bandits d'une escarmouche : leurs bonus la visent, pas une race (Glouton, Fouine
## Guetteuse, Planque).
const ROBBERS_ALLEGIANCE: String = "Détrousseurs"
