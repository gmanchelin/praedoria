# T51 — L'équipement et les maîtrises : les mesures, et ce qu'il reste à essayer

30 décembre 2026. Simulations IA contre IA, 2 000 parties par ligne et par combat (graines 1 à 2 000), avec l'IA de T49.
**Aucun chiffre n'est changé dans `data/` ni dans le GDD : le choix revient à Gabriel.**

## En bref

- **L'embuscade tient ses deux cibles** : 75,6 % de victoires avec l'équipement de départ (cible : 75 à 80 %), 88,9 %
  avec la meilleure tenue essayée (cible : 90 % au plus).
- **L'attaque est trop facile** : 90,1 % au départ, 98,2 % avec la meilleure tenue. Elle l'était déjà avant
  l'équipement (T45), et l'équipement aggrave le problème.
- **Contre les bandits, seule l'Attaque compte.** Les deux épées et Feinte font gagner. Les boucliers, les soins et la
  Longue-vue ne changent rien de mesurable : les bandits volent au lieu de frapper.
- **Deux épées, une par héros, c'est très fort** : 86,7 % en embuscade, sans aucune maîtrise.

## À essayer dans le jeu

Lancer le jeu, puis « Nouvelle partie ». Le bouton **Équipement** est sous les trois combats.

1. Jouer l'embuscade avec l'équipement de départ.
2. Changer de tenue par l'écran d'équipement, puis rejouer l'embuscade. Pendant l'avant-combat d'une embuscade, on ne
   peut plus rien changer.
3. Jouer l'attaque des bandits. Là, le bouton Équipement est aussi sur l'avant-combat.
4. Essayer au moins une fois Feinte et Œil vif : ce sont les deux maîtrises qui changent le plus la façon de jouer.

La tenue est gardée d'un combat à l'autre, jusqu'à la fermeture du jeu.

**Trois questions à se poser en jouant**
- As-tu changé d'équipement entre deux combats, et pour une bonne raison ?
- Comprends-tu l'effet de chaque objet sans aide ? Choisir prend-il moins d'une minute ?
- As-tu eu envie de rejouer un combat avec un autre équipement ?

## Les mesures

Chaque ligne part de l'équipement de départ : le guerrier devant avec l'Épée de bois, le lettré derrière avec la
Trousse de simples. L'incertitude est d'environ 2 points en embuscade et 1,5 point en attaque : un écart plus petit
ne veut rien dire.

### Un seul changement

| Ce qui change | Embuscade | Attaque |
| --- | --- | --- |
| **Rien (équipement de départ)** | **75,6 %** | **90,1 %** |
| Épée de fer au lieu de l'Épée de bois (guerrier, devant) | 82,8 % | 95,7 % |
| Arc de bois au lieu de l'Épée de bois | 67,5 % | 84,8 % |
| Arc de fer au lieu de l'Épée de bois | 69,8 % | 86,1 % |
| Épée de fer au lieu de la Trousse (lettré, derrière) | 86,8 % | 97,7 % |
| Arc de fer au lieu de la Trousse | 77,4 % | 91,1 % |
| Bouclier de bois au lieu de la Trousse | 75,5 % | 90,1 % |
| Bouclier de fer au lieu de la Trousse | 75,4 % | 90,1 % |
| Longue-vue au lieu de la Trousse | 75,0 % | 90,2 % |
| Garde haute (guerrier) | 75,1 % | 89,3 % |
| Main douce (lettré) | 75,8 % | 90,3 % |
| Feinte au lieu de la Trousse (lettré, derrière) | 81,7 % | 94,8 % |
| Feinte au lieu de l'Épée de bois (guerrier, devant) | 78,1 % | 91,7 % |

### Plusieurs changements

| Tenue | Embuscade | Attaque |
| --- | --- | --- |
| Longue-vue derrière, avec Œil vif | 74,5 % | 90,8 % |
| Épée de fer devant, Arc de fer derrière | 83,6 % | 96,0 % |
| Épée de fer devant, Épée de bois derrière | 86,7 % | 97,5 % |
| Les mêmes, avec Garde haute | 87,3 % | 97,7 % |
| Épée de fer devant, Feinte derrière | 87,8 % | 98,0 % |
| **Les mêmes, avec Garde haute (la meilleure essayée)** | **88,9 %** | **98,2 %** |

Toutes les séries : aucun match nul, aucune erreur, 0,5 % au plus de parties de plus de 16 tours, et 9,5 à 11,2 tours en
moyenne. Toutes les tenues possibles n'ont pas été essayées : une meilleure peut exister.

## Ce que vaut chaque objet et chaque maîtrise

| Objet ou maîtrise | Contre les bandits |
| --- | --- |
| Épée de fer | Le meilleur objet : +6 à +11 points |
| Épée de bois | Bonne, surtout en seconde épée |
| Feinte | La meilleure maîtrise : +5 à +6 points derrière |
| Arc de fer | Moins bon qu'une épée devant, un petit gain au mieux derrière |
| Arc de bois | Moins bon que l'Épée de bois devant ; non essayé derrière |
| Garde haute, Main douce, Œil vif | Aucun effet mesurable |
| Bouclier de bois, Bouclier de fer, Trousse, Longue-vue | Aucune différence mesurable entre les quatre derrière |

**Ceux qui attendent un combat de défense** : les deux boucliers, la Trousse de simples, Main douce et Garde haute. Il
leur faut un adversaire qui frappe. Dans l'essai de l'invasion avec les deux héros, le Bouclier de fer à la place de la
Trousse apportait 5 à 7 points (`equipement_maitrises.md`, section 4).

**Ceux que l'IA juge mal** : la Longue-vue et Œil vif. Elle garde la carte la plus chère qu'elle peut payer, sans
plan. Un joueur en tirera sans doute plus.

## Limites de ces mesures

- C'est l'IA qui joue les deux camps. Elle n'échange jamais ses héros avec ces tenues : seuls le front du guerrier et
  l'arrière du lettré sont mesurés.
- Elle paie des boucliers contre des ennemis qui ne frapperont pas. Leur usage est surestimé, pas leur valeur.
- J'ai aussi lancé deux séries avec un emplacement vide, pour isoler l'épée et la Trousse. Elles ne mesurent pas cela :
  l'IA échange ses héros pour retrouver un second effet. On joue alors Bouclier et Longue-vue : 66 à 67 % en embuscade,
  83,7 % en attaque.
- L'attaque avec un seuil de 4 Butins et le nouvel équipement n'a pas été mesurée. Sans équipement nouveau : 82,4 % (T45).

## Décisions à prendre

**1. L'attaque des bandits, trop facile.** Recommandation : passer son seuil de Butin de 5 à 4, après l'avoir jouée au
moins une fois. L'embuscade ne changerait pas.

**2. Deux épées à la fois.** Recommandation : ne rien changer maintenant. L'embuscade reste sous les 90 %, et des combats
qui demandent de se défendre rendront les autres objets utiles.

**3. Le nom des deux héros** : ils s'appellent toujours « Le guerrier » et « Le lettré ».

## Choix pris pendant le développement, à confirmer

Le GDD ne disait rien sur ces points. Chacun peut être changé.

**Règles**
1. Main douce ne renforce que la Trousse de simples, pas les soins des cartes du deck. Son texte, « Vos soins », peut se
   lire plus largement.
2. Garde haute vaut pour les deux épées, pas pour l'Arc de fer, qui donne pourtant +1 d'Attaque.
3. Les deux héros peuvent avoir Feinte en même temps.
4. Retirer Feinte laisse sa ligne vide : l'équipement d'avant ne revient pas tout seul.
5. Œil vif avec une seule carte dans le deck : elle revient dessus.

**Écran**
1. Cliquer un objet déjà porté ailleurs l'échange, sans demander de confirmation.
2. En embuscade, l'avant-combat nomme la maîtrise sans redire son effet, faute de place.
3. Le texte d'un effet renforcé est celui de l'objet, suivi de celui de la maîtrise. Pour Œil vif, les deux phrases se
   contredisent un peu : il faudrait un texte propre.
4. Les objets n'ont pas d'image, et les deux héros gardent leur portrait provisoire.

**À savoir**
- Le journal d'une partie ne note pas l'équipement : la graine seule ne suffit plus pour rejouer une partie équipée.

## Refaire une mesure

`godot --headless --path . -s res://src/ai/simulate.gd -- --parties=2000 --graine=1 --scenario=embuscade_des_bandits
--equipement=heros_guerrier:front:epee_de_fer --maitrises=heros_lettre:feinte:arriere`
