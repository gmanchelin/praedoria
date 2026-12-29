# L'équipement et les maîtrises : proposition

29 décembre 2026. **Validée par Gabriel comme base de l'essai** : règles reprises dans le GDD, tickets T47 à T51. Rien
n'est encore codé. **Deux points restent à décider** : voir « Le second combat », section 4.

## En bref

- **Un commandant porte deux équipements**, un par ligne. Chacun donne l'effet de cette ligne.
- **Il a une seule maîtrise active**, qui améliore un effet ou en remplace un.
- **En match, rien ne change** : un effet par commandant et par tour, et l'échange des deux commandants.
- **La question de l'essai** : préparer ses héros donne-t-il envie de rejouer un combat autrement ?

## 1. Les règles

**L'équipement**
- Un commandant a deux emplacements : **ligne de front** et **ligne arrière**. L'équipement posé sur une ligne
  donne l'effet du commandant quand il s'y trouve.
- Tout équipement va sur n'importe quelle ligne et sur n'importe quel commandant.
- Un équipement est un objet unique : posé quelque part, il n'est plus disponible ailleurs.
- Un emplacement vide ne donne aucun effet.

**Pourquoi la ligne compte encore.** Deux commandants portent quatre effets, mais deux seulement sont actifs à la
fois. Répartir les équipements, c'est choisir quels effets vont ensemble, et lesquels arrivent après l'échange.

**La maîtrise**
- Un commandant apprend des maîtrises, et n'en active **qu'une** à la fois.
- Il en existe deux sortes :
  - une **amélioration** renforce un effet qu'il porte, sans en augmenter le coût ;
  - une **technique** est un effet appris : elle prend la place de l'équipement sur la ligne de son choix.
- Une maîtrise ne se prête pas. Chacune dit qui peut l'apprendre.

**Quand changer.** Partout hors combat, et sur l'écran d'avant-combat. **Sauf en embuscade** : on se bat avec ce
qu'on portait. C'est déjà la règle pour la position des commandants.

## 2. Ce que valent les effets

Mesuré dans l'embuscade des bandits, IA contre IA, 2 000 parties par ligne (graines 1 à 2 000). Un seul effet
change à chaque fois. L'incertitude est d'environ 2 points.

| Effet du guerrier, au front | Coût | Victoires |
| --- | --- | --- |
| +1/0 **(héros actuel)** | 1 | **75,7 %** |
| +1/0 | 0 | 80,0 % |
| +2/0 | 1 | 82,8 % |
| +2/0 | 0 | 90,7 % |
| +1 de portée | 0 | 67,7 % |
| +1/0 et +1 de portée | 0 | 70,0 % |
| +1/0 et +1 de portée | 1 | 68,8 % |

| Effet du lettré, à l'arrière | Coût | Victoires |
| --- | --- | --- |
| Soigner 1 PV **(héros actuel)** | 1 | **75,7 %** |
| Soigner 2 PV | 1 | 75,8 % |
| +0/+1, ou +0/+2, jusqu'à votre prochain tour | 1 | 75,7 % |
| Regarder la carte du dessus | 0 | 75,0 % |
| −1 de Défense à une créature adverse | 1 | 81,8 % |

**Ce qu'on en retient**
- **Le coût de 1 ressource compte.** Il sépare une bonne épée (+7 points) d'une épée de fin de jeu (+15).
- **Les arcs peuvent rester gratuits**, comme dans les exemples de Gabriel. L'IA s'en sert peu, environ une fois par
  partie : un joueur en tirera sans doute davantage.
- **Contre des bandits, la défense et le soin ne servent presque à rien** : ils volent au lieu de frapper. Ces
  équipements doivent briller dans d'autres combats. L'essai doit donc se jouer sur **deux objectifs
  différents**, sinon l'épée gagne toujours.

## 3. Le contenu de l'essai

**Huit équipements**

| Équipement | Effet | Rang |
| --- | --- | --- |
| Épée de bois | Engager, 1 ressource : l'une de vos créatures gagne +1/0 jusqu'à la fin du tour. | Départ, guerrier |
| Bouclier de bois | Engager, 1 ressource : l'une de vos créatures gagne +0/+1 jusqu'à votre prochain tour. | Départ, guerrier |
| Longue-vue | Engager : regardez la carte du dessus de votre deck ; vous pouvez la mettre en dessous. | Départ, lettré |
| Trousse de simples | Engager, 1 ressource : soignez 1 PV à l'une de vos créatures. | Départ, lettré |
| Arc de bois | Engager : l'une de vos créatures gagne +1 de portée jusqu'à la fin du tour. | À trouver |
| Épée de fer | Engager, 1 ressource : l'une de vos créatures gagne +2/0 jusqu'à la fin du tour. | À trouver |
| Bouclier de fer | Engager, 1 ressource : l'une de vos créatures gagne +0/+2 jusqu'à votre prochain tour. | À trouver |
| Arc de fer | Engager : l'une de vos créatures gagne +1/0 et +1 de portée jusqu'à la fin du tour. | À trouver |

Les équipements de départ redonnent exactement les deux héros que Gabriel vient de jouer.

**Quatre maîtrises**

| Maîtrise | Sorte | Effet | Qui | Mentor |
| --- | --- | --- | --- | --- |
| Garde haute | Amélioration | La créature que renforce votre épée gagne aussi +0/+1 jusqu'à votre prochain tour. | Le guerrier | Torita |
| Feinte | Technique | Engager, 1 ressource : une créature adverse a −1 de Défense jusqu'à la fin du tour. | Les deux | Torita |
| Main douce | Amélioration | Vos soins rendent 1 PV de plus. | Le lettré | Litoria |
| Œil vif | Amélioration | Votre Longue-vue regarde 2 cartes : remettez-en une dessus, l'autre dessous. | Le lettré | Litoria |

## 4. L'essai

- Un bouton **Équipement** sur l'écran d'avant-combat. Tout est disponible : ni boutique, ni sauvegarde.
- Trois combats : l'attaque des bandits, l'embuscade, et un combat où la défense compte (voir plus bas).
- Pour l'embuscade, l'équipement se choisit avant de lancer le combat, depuis l'écran titre.
- Les commandants du POC gardent leurs effets : le match du POC ne change pas.

**Hors périmètre** : achat, fabrication, matériaux, changement de visuel, équipement des adversaires.

**Le second combat : mesuré après la validation, à décider**

L'invasion du Grand-Étang jouée avec les deux héros ne convient pas telle quelle. Trois versions, IA contre IA :
A, l'invasion du POC (3 Paix, 8 Conquêtes) ; B, 2 Paix ; C, 2 Paix et 10 Conquêtes. A et B sur 1 000 parties, C sur
500 (environ 4 points d'incertitude), à partir de la graine 1.

| Ce qui change par rapport à l'équipement de départ | A | B | C |
| --- | --- | --- | --- |
| Rien | 18,3 % | 34,3 % | 46,0 % |
| Épée de fer à la place de l'Épée de bois | 31,5 % | 47,4 % | 64,8 % |
| Bouclier de fer (1 ressource) à la place de la Trousse | 23,0 % | 39,0 % | 53,2 % |
| Bouclier de fer **gratuit** à la place de la Trousse | | | 63,8 % |
| Épée de fer et Bouclier de fer gratuit | | | **73,0 %** |

- **A est trop dure** pour des héros débutants, quel que soit leur équipement.
- **À 1 ressource, le Bouclier de fer reste derrière l'épée**, même quand il faut défendre. Gratuit, il l'égale.
- **Proposé** : la version C comme second combat, et le Bouclier de fer gratuit. Mal préparé, on perd une fois sur
  deux ; bien préparé, on gagne trois fois sur quatre. Le bouclier gratuit reste à mesurer contre les bandits.

## 5. Comment on saura que c'est réussi

**En simulation**

| Mesure | Cible |
| --- | --- |
| Embuscade, avec l'équipement de départ | 75 à 80 % de victoires, comme aujourd'hui |
| Embuscade, avec le meilleur équipement | 90 % au plus |
| Meilleur équipement | différent entre les bandits et le second combat |
| Match du POC | identique à graines égales |

**En jeu, par Gabriel**
- As-tu changé d'équipement entre deux combats, et pour une bonne raison ?
- Comprends-tu l'effet de chaque objet sans aide ?
- As-tu eu envie de rejouer un combat avec un autre équipement ?

## 6. Risques

- **L'épée partout.** L'Attaque aide dans presque tous les combats. Si l'essai le confirme, il faudra des
  effets de défense plus forts, ou des objectifs qui les demandent.
- **Trop de réglages avant un combat court.** Quatre équipements et deux maîtrises : si les choisir prend plus d'une
  minute, c'est trop.
- **Les héros sont faibles dans l'invasion.** Ils y remplacent Torita et Litoria, bien plus forts : c'est mesuré, voir
  la section 4.

## 7. Validé par Gabriel le 29 décembre 2026

1. Deux équipements par commandant, un par ligne, sans restriction de ligne.
2. Une seule maîtrise active par commandant : amélioration ou technique.
3. Équipement libre hors combat, figé en embuscade.
4. L'Épée de bois coûte 1 ressource, alors que l'exemple de Gabriel est gratuit : c'est le prix du héros qu'il a joué.
5. Les huit équipements et les quatre maîtrises comme contenu de l'essai.
