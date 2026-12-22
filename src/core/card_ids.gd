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
## Le terrain Marécage, celui du scénario du POC (Grand Balbuzard Pêcheur y a +1/0).
const SWAMP_TERRAIN: String = "marecage"
## Les types d'objectifs de data/scenarios.csv (voir ObjectiveFactory).
## Contenir l'invasion : les Pacifistes gagnent des compteurs Paix.
const CONTAIN_INVASION_OBJECTIVE: String = "contenir_l_invasion"
## Décimer l'ennemi : l'Armée des prédateurs gagne des compteurs Conquête.
const DECIMATE_OBJECTIVE: String = "decimer_l_ennemi"
