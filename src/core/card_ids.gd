class_name CardIds
extends RefCounted
## Les identifiants et mots-clés de data/ que les règles du moteur citent par leur nom. S'ils changent
## dans les données, c'est ici qu'il faut les changer.

## Mot-clé des Batraciens : détruire un de ses jetons Têtard réduit le coût d'invocation.
const GROWTH_KEYWORD: String = "Croissance"
## Mot-clé des Oiseaux : attaquer et changer de ligne en s'engageant une seule fois.
const FLYING_KEYWORD: String = "Vol"
## Le défenseur qui survit riposte avec le même calcul de dégâts.
const COUNTER_ATTACK_KEYWORD: String = "Contre-attaque"
## Le jeton Têtard, dans data/tokens.csv.
const TADPOLE_TOKEN: String = "tetard"
