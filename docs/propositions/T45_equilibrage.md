# T45 — Équilibrage de l'escarmouche : les mesures

29 décembre 2026. Simulations IA contre IA, avec l'IA de T43. **Rien n'est changé dans `data/` ni dans le GDD :
le choix revient à Gabriel.**

## En bref

- **L'embuscade atteint toutes les cibles** avec le réglage actuel (5 Déroutes, 5 Butins, 3 ressources).
- **L'attaque du joueur est trop facile** : 91 % de victoires pour une cible de 75 à 80 %. Jouer en premier
  vaut environ 15 points.
- **Recommandation** : garder le réglage actuel pour les deux combats, et faire jouer Gabriel avant de décider.
  Si l'attaque lui paraît trop facile, passer son seuil de Butin à 4 (82 %).

## Le réglage actuel, sur 3 000 parties par combat (graines 1 à 3 000)

| Mesure | Cible | Embuscade | Attaque |
| --- | --- | --- | --- |
| Victoires du joueur | 75 à 80 % | 75,9 % | **90,8 %** |
| Durée moyenne | 9 à 11 tours | 10,7 | 10,4 |
| Parties de plus de 16 tours | moins de 5 % | 0,2 % | 0,3 % |
| Butin lors d'une victoire du joueur | 2 à 3 | 2,7 | **1,7** |
| Matchs nuls, erreurs | 0 | 0 | 0 |

## Les réglages essayés

Seuil de Déroute / seuil de Butin / ressources de départ. 1 000 parties chacun (graines 1 à 1 000), sauf les
lignes marquées d'un astérisque : 3 000 (graines 1 à 3 000). Sur 1 000 parties, l'incertitude est d'environ
3 points.

| Réglage | Embuscade : victoires | tours | Butin | Attaque : victoires | tours | Butin |
| --- | --- | --- | --- | --- | --- | --- |
| **5 / 5 / 3 (actuel)** * | 75,9 % | 10,7 | 2,7 | 90,8 % | 10,4 | 1,7 |
| 5 / 5 / 2 | 71,4 % | 11,3 | 2,5 | 90,0 % | 11,4 | 1,6 |
| 5 / 5 / 4 | 76,2 % | 10,5 | 2,8 | 89,8 % | 10,1 | 1,9 |
| 6 / 5 / 3 | 67,4 % | 11,8 | 2,9 | 87,6 % | 11,8 | 1,9 |
| 4 / 5 / 3 | 85,6 % | 9,5 | 2,6 | 94,1 % | 9,0 | 1,4 |
| 5 / 4 / 3 | 51,4 % | 10,0 | 2,2 | 82,4 % * | 10,2 * | 1,5 * |
| 6 / 4 / 3 | 42,6 % | 10,7 | 2,3 | 76,3 % * | 11,3 * | 1,6 * |
| 4 / 4 / 3 | 66,5 % | 9,0 | 2,2 | 90,5 % | 8,9 | 1,3 |
| 6 / 6 / 3 | 81,8 % | 12,4 | 3,3 | 92,6 % | 12,0 | 2,1 |

Aucun match nul et aucune erreur dans toutes ces parties.

**Ce qu'on en lit**
- Aucun réglage essayé ne convient aux deux combats à la fois : ce qui durcit l'attaque casse l'embuscade.
- Pour l'attaque seule, 6 / 4 atteint la cible de victoires, mais dépasse un peu la durée visée et donne aux
  deux combats des seuils différents à retenir. 5 / 4 ne change qu'un nombre.
- Aucun réglage essayé n'atteint à la fois, pour l'attaque, la cible de victoires et celle de Butin.

## Les parties les plus longues

Embuscade, graine 2388 (21 tours) et attaque, graine 1337 (20 tours). Même cause : deux Troubadours engagent
chacun un voleur à chaque tour, sans rien payer. L'horloge ralentit mais ne s'arrête pas : les bandits posent
d'autres voleurs, et gagnent les deux parties.

## Limites

- Ces chiffres opposent deux IA. Un joueur humain, ou des bandits qui gardent des ressources pour Main Leste,
  peuvent donner d'autres résultats.
- La simulation n'échange jamais les héros avant l'attaque, alors que le joueur le peut.
- Le critère le plus important reste à vérifier en jouant : trois combats de suite, moins de 7 minutes chacun,
  et l'envie d'un quatrième.

## Refaire les mesures

`godot --headless --path . -s res://src/ai/simulate.gd -- --parties=1000 --graine=1 --scenario=embuscade_des_bandits`
(ou `attaque_des_bandits`). Les seuils et les ressources sont dans `data/scenarios.csv`.
