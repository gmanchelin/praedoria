# T39 — Le Hoplite et la Salamandre moins centraux : la proposition

Le 22 décembre 2026. La proposition est **codée sur cette branche** (cartes, effets, textes, GDD,
tests) et mesurée sur le code de la branche. **Validée par Gabriel le 23 décembre** : oui aux 10
questions de la section 6 ; la règle de la question 1 est écrite dans le GDD.

Ta demande (réponse 6 au bilan) : « J'aimerais que les parties soient moins centralisées sur ces
créatures [le Hoplite Crapaud-Buffle et le Soldat Salamandre Ancestrale], il faudrait potentiellement les
nerf (stats du Hoplite moins élevées quitte à réduire son coût) et améliorer les autres avec des effets
plus impactants, tout en gardant le % de win de base (50 sans Marécage, 70 à 75 avec). »

Tous les chiffres viennent de la simulation IA contre IA (`src/ai/simulate.gd --statistiques`). Sur
5 000 parties, un taux se lit à ± 1,5 point près ; sur 2 000, à ± 2 points ; sur 1 000, à ± 3 points.

## En bref

- **Sept cartes changent, toutes chez les Batraciens.** Le Hoplite est raboté (coût 4, 2/3/5). La
  Salamandre Ancestrale perd 1 de Défense (4/3/6). La Salamandre Gardien prend la phrase du Hoplite
  (« doit être attaquée en priorité »). Le Troubadour ne perd plus de PV pour s'engager. Trois petites
  cartes sont renforcées : le Crapaud à Peau Toxique (2/2/3), l'Axolotl (2/1/3), la Rainette (2/0/3).
- **Aucune règle nouvelle, aucun effet nouveau.** La priorité existe déjà, et l'IA la lit déjà. L'IA
  n'a rien appris.
- **Les taux restent dans les cibles**, sur 5 000 parties de chaque sorte, sans aucun nul ni erreur :
  **51,5 %** sans terrain (cible 48 à 52 %), **72,4 %** sur le Marécage (cible 70 à 75 %). Sur 2 000
  graines neuves de chaque sorte, jouées après la relecture : 52,6 % et 73,1 %, avec **un nul** sur le
  Marécage (une partie bloquée, voir plus bas).
- **Le Hoplite pèse beaucoup moins.** Avoir un Hoplite dans ses 10 premières cartes donnait 16,7 points
  de victoire de plus sans terrain, et 20,8 sur le Marécage. Maintenant : **12,1 et 7,7 points**. Pour
  la Salamandre Ancestrale : de 11,3 à 5,9 sans terrain, de 14,8 à 12,0 sur le Marécage.
- **Le but de 10 points n'est pas atteint pour le Hoplite sans terrain** (12,1). Une autre version
  l'atteint (8,1), mais elle fait tout reposer sur la Salamandre Gardien (section 5) : je ne la propose
  pas.
- **Sans terrain, le poids passe du Hoplite au Gardien.** Avoir une Salamandre Gardien tôt donne
  maintenant **17,0 points** (11,0 avant) : autant que le Hoplite avant T39 (16,7). Sans terrain, la
  dépendance au tirage n'a donc pas baissé : elle a changé de carte. Sur le Marécage, non : le Gardien
  reste à 7,0 points (6,9 avant). C'est le prix de sa priorité (section 4, question 10).
- **La durée ne bouge presque pas** : 19,7 tours sans terrain (18,1 avant), 24,8 sur le Marécage (23,9
  avant).
- **Il reste des parties bloquées sur le Marécage** : 3 sur 5 000 font 60 tours ou plus (4 sur 2 000
  avant). Sur 2 000 graines neuves, 3 de plus, dont une qui va jusqu'à la limite de 200 tours : un nul
  (graine 71241). Tu as dit oui à un ticket pour l'IA des Batraciens dans ce cas : **il faut l'ouvrir**
  (section 4).

## 1. L'état mesuré, avant T39

2 000 parties de chaque sorte, graines 1 à 2 000, sur `epic/poc` avec T38.

| | Sans terrain | Marécage |
| --- | --- | --- |
| Victoires des Batraciens | 49,2 % | 70,0 % |
| Nuls, erreurs | 0, 0 | 0, 0 |
| Durée moyenne | 18,1 tours | 23,9 tours |
| Parties de 60 tours ou plus | 0 | 4 (graines 314, 1203, 287, 1968 : 167 tours) |
| Part des parties où le Hoplite est joué | 80,7 % | 91,2 % |

Le Hoplite était la pièce maîtresse : sans lui, les Batraciens gagnaient 1 partie sur 5 sans terrain,
et à peine plus d'1 sur 3 sur le Marécage. Le détail est dans la section 4.

## 2. Les cartes changées

Seul `data/deck_batrachians.csv` change. Les ids, les noms et le nombre d'exemplaires ne bougent pas.
Stats : Attaque / Défense / PV.

| Carte (exemplaires) | Avant | Après | Pourquoi |
| --- | --- | --- | --- |
| **Hoplite Crapaud-Buffle** (2) | coût 5, 2/4/5 | **coût 4, 2/3/5** | Sa Défense 4 faisait le mur. À 3, un Oiseau de 3 d'Attaque le blesse avec un seul bonus. Le coût 4 suit ton idée : un 2/3/5 à 5 serait trop cher. Texte inchangé. |
| **Soldat Salamandre Ancestrale** (1) | 4/4/6 | **4/3/6** | Plus aucun mur à 4 de Défense. Son aura (+1/0 aux autres Batraciens) ne change pas. |
| **Salamandre Gardien** (3) | 2/3/3, Contre-attaque | 2/3/3, Contre-attaque, et **« Les créatures adverses qui peuvent attaquer cette créature doivent l'attaquer en priorité. »** | Elle prend une part du rôle du Hoplite : trois cartes à 3 au lieu de deux cartes chères. Elle arrive plus souvent, et plus tôt. |
| **Troubadour Batracien** (2) | « Engager et perdre 1 PV : engagez une créature adverse jusqu'à la fin du prochain tour. » | **« Engager : engagez une créature adverse jusqu'à la fin du prochain tour. »** | L'effet « plus impactant » demandé : il peut retenir un Oiseau à chaque tour, sans s'user. |
| **Crapaud à Peau Toxique** (3) | 1/1/3 | **2/2/3** | Avec 1 d'Attaque, il ne blessait pas un Oiseau de Défense 1 : l'IA n'attaquait pas, et il n'empoisonnait jamais. Avec 2 de Défense, il tient le premier coup d'une Crécerelle ou d'une Pie-grièche. |
| **Axolotl Régénérant** (2) | 1/1/3 | **2/1/3** | À 4 ressources, son corps ne faisait rien. |
| **Magicienne Rainette** (2) | 2/0/2 | **2/0/3** | Elle survit au premier coup d'une Crécerelle. Son texte reste celui de T38. |

Inchangées : Sentinelle, Archer Dendrobate, Guérisseuse, Grappe d'Œufs, Palissade, Brume, Repli,
Éclosion. Tout le deck des Oiseaux. Les commandants, le terrain, les objectifs (Conquête 8).

**Le Hoplite en jeu, sur le Marécage** : 2/3/6 (2/4/6 avant). Avec la Salamandre Ancestrale : 3/3/6.
Avec la Salamandre et Torita en ligne arrière (+1/+1) : 4/4/7 au plus (4/5/7 avant).

## 3. Ce que l'IA a appris, et le reste du code

- **L'IA : rien.** Elle lit déjà la priorité sur toute carte qui la porte (le Hoplite depuis T05b), et
  elle note déjà une capacité sans coût en PV. Les stats et les coûts sont des données.
- **Le moteur** : aucune règle nouvelle. La Salamandre Gardien reçoit l'effet du Hoplite
  (`MustBeAttackedFirstEffect`) ; le Troubadour perd son coût en PV. Le coût en PV reste possible pour
  une capacité (un test le garde), si tu veux le rendre au Troubadour.
- **La simulation mesure la centralisation** (`--statistiques`) :
  - le taux de victoire des Batraciens selon qu'ils ont joué le Hoplite et la Salamandre Ancestrale
    (les deux, l'un, l'autre, aucun) ;
  - **le tirage** : selon qu'un Hoplite est dans les 10 premières cartes du deck mélangé, la Salamandre
    Ancestrale dans les 12 premières, et une Salamandre Gardien dans les 10 premières. C'est la mesure
    qui fait foi : elle ne dépend pas de la durée de la partie (une carte chère n'est jouée que si la
    partie dure) ;
  - le bilan de toute simulation donne les graines des parties de 60 tours ou plus.
- **Un défaut d'animation corrigé.** Quand le défenseur pouvait répondre à une attaque, la file
  d'animations pouvait se vider pendant que l'attaquant pivotait encore. Le pivot s'achève maintenant
  avec la flèche de l'attaque. Les nouvelles parties le faisaient apparaître dans un test.
- **L'écran** : rien à changer. La carte zoomée (120×168) ne porte pas le texte ; le panneau de droite
  affiche celui du Gardien et défile, comme pour le Hoplite.
- **L'outil de capture** : la scène `pivot_mort` filmait le Troubadour qui paie son dernier PV et meurt
  couché. Le temps de la scène, il reprend son ancienne capacité : la scène montre encore une mort.

## 4. Les mesures finales : avant → après

Le code de la branche, **5 000 parties de chaque sorte** : graines 1 à 4 000, et 30 001 à 31 000. Les
graines 1 à 2 000 ont servi au réglage ; les graines 2 001 à 4 000 et 30 001 à 31 000, jamais (tableau
du bas).

### Taux, durée, parties longues

| | Sans terrain, avant | Sans terrain, après | Marécage, avant | Marécage, après |
| --- | --- | --- | --- | --- |
| Victoires des Batraciens | 49,2 % | **51,5 %** (2 573 / 5 000) | 70,0 % | **72,4 %** (3 620 / 5 000) |
| Nuls, erreurs | 0, 0 | **0, 0** | 0, 0 | **0, 0** |
| Durée moyenne | 18,1 tours | 19,7 tours | 23,9 tours | 24,8 tours |
| Parties de 60 tours ou plus | 0 sur 2 000 | 0 sur 5 000 | 4 sur 2 000 | **3 sur 5 000** |
| La plus longue | 51 tours (graine 549) | 49 tours (graine 30563) | 167 tours (graine 1968) | 71 tours (graine 1573) |
| Compteur des Batraciens quand ils perdent | 0,86 / 3 | 0,90 / 3 | 1,03 / 3 | 1,17 / 3 |
| Compteur des Oiseaux quand ils perdent | 4,75 / 8 | 4,73 / 8 | 4,64 / 8 | 4,68 / 8 |

| Graines | Sans terrain | Marécage |
| --- | --- | --- |
| 1 à 2 000 (réglage) | 51,9 % | 71,5 % |
| 2 001 à 4 000 | 51,1 % | 72,5 % |
| 30 001 à 31 000 | 51,4 % | 73,8 % |

**Les trois parties longues** (Marécage) : graines 1573 (71 tours), 862 (67 tours) et 1403 (61 tours).
Les deux premières rejouent le dessin de la graine 1968 : le plateau des Batraciens est plein (deux
Guérisseuses devant, un Hoplite en ligne arrière, une Grappe d'Œufs sur la dernière place), le Hibou
blesse le Hoplite de derrière à chaque tour, une Guérisseuse le soigne, la Paix est brisée à chaque
tour, la main est pleine. Sur ces 5 000 parties, les blocages sont moins longs (71 tours au plus au
lieu de 167).

Mais sur 2 000 graines neuves (70 001 à 72 000), jouées après la relecture, trois autres parties
dépassent 60 tours : 70633 (99 tours), 70854 (81 tours) et **71241, qui va jusqu'à la limite de 200
tours et finit nulle**. La graine 71241 rejoue le même dessin : deux Hoplites, l'un devant, l'autre
derrière, blessés par les Oiseaux à chaque tour et soignés par la Guérisseuse, la Paix brisée à chaque
tour, la main pleine. Sur les 9 000 parties jouées sur le Marécage avec T39 (les miennes et celles de la
relecture), 6 dépassent 60 tours : 1 sur 1 500, au lieu d'1 sur 500 avant. Plus rares, donc, mais pas
moins longues. **Ces blocages restent : le ticket pour l'IA des Batraciens est à ouvrir**, comme tu
l'as accepté.

### La centralisation

**Le tirage** (la mesure qui fait foi). Victoires des Batraciens selon que la carte est arrivée tôt
(dans les 10 premières cartes du deck mélangé ; 12 pour la Salamandre Ancestrale) ou non. Le but : 10
points d'écart ou moins pour le Hoplite.

| Écart « tôt » − « pas tôt » | Sans terrain, avant | Sans terrain, après | Marécage, avant | Marécage, après |
| --- | --- | --- | --- | --- |
| Hoplite | 16,7 (56,6 % − 39,8 %) | **12,1** (56,9 % − 44,8 %) | 20,8 (79,1 % − 58,4 %) | **7,7** (75,8 % − 68,2 %) |
| Salamandre Ancestrale | 11,3 (55,9 % − 44,6 %) | **5,9** (55,0 % − 49,1 %) | 14,8 (78,7 % − 64,0 %) | **12,0** (79,6 % − 67,6 %) |
| Salamandre Gardien | 11,0 (52,2 % − 41,2 %) | **17,0** (56,2 % − 39,3 %) | 6,9 (71,9 % − 65,0 %) | **7,0** (74,4 % − 67,4 %) |

« Avant » pour le Gardien : mesuré à part, sur les mêmes graines 1 à 2 000. Le Gardien a 3 exemplaires :
il arrive tôt dans 7 parties sur 10 (le Hoplite, dans 5 à 6 sur 10). Sans terrain, ne pas en avoir un tôt
coûte cher : les Batraciens ne gagnent alors que 39,3 % de leurs parties. Sur le Marécage, non.

**Sans terrain, le poids a glissé, il n'a pas baissé.** Le Hoplite passe de 16,7 à 12,1 points, la
Salamandre Ancestrale de 11,3 à 5,9, mais le Gardien monte de 11,0 à 17,0 : autant que le Hoplite avant
T39. Le plan demandait justement que la centralisation ne glisse pas sur le Gardien. Sur le Marécage, la
baisse est réelle : aucune des trois cartes ne dépasse 12 points (le Hoplite pesait 20,8).

**Le contrôle sur des graines neuves.** La relecture a rejoué 2 000 parties de chaque sorte sur les
graines 60 001 à 62 000 ; j'en ai rejoué 2 000 de plus, graines 70 001 à 72 000. Écarts du tirage, en
points :

| Graines (parties de chaque sorte) | Gardien, sans terrain | Hoplite, sans terrain | Salamandre Ancestrale, sans terrain | Gardien, Marécage | Hoplite, Marécage | Salamandre Ancestrale, Marécage |
| --- | --- | --- | --- | --- | --- | --- |
| 1 à 4 000, 30 001 à 31 000 (5 000) | 17,0 | 12,1 | 5,9 | 7,0 | 7,7 | 12,0 |
| 60 001 à 62 000 (2 000, la relecture) | 16,9 | 9,2 | 8,4 | 9,8 | 8,3 | 11,9 |
| 70 001 à 72 000 (2 000) | **16,8** (57,4 % − 40,5 %) | 15,1 | 12,5 | 7,8 | 11,6 | 9,4 |

Le Gardien sans terrain ne bouge pas d'une série à l'autre (16,8 à 17,0) : ce n'est pas du bruit. Les
autres écarts bougent jusqu'à 7 points entre deux séries ; sur les 9 000 parties, le Hoplite reste à
environ 12 points sans terrain et 9 sur le Marécage. Les taux de victoire sur les graines 70 001 à
72 000 : **52,6 %** sans terrain (1 053 / 2 000), **73,1 %** sur le Marécage (1 462 / 2 000), avec un
nul (graine 71241, plus haut). Durée : 19,5 et 24,9 tours.

**Les cartes jouées.** Victoires des Batraciens selon les cartes qu'ils ont jouées dans la partie (entre
parenthèses : la part des parties). Ce sont des corrélations : une carte chère n'est jouée que dans les
parties longues, et la case « ni l'un ni l'autre » rassemble beaucoup de parties courtes.

| | Sans terrain, avant | Sans terrain, après | Marécage, avant | Marécage, après |
| --- | --- | --- | --- | --- |
| Les deux | 63,0 % (50 %) | 59,1 % (52 %) | 77,9 % (65 %) | 75,6 % (60 %) |
| Le Hoplite seul | 45,4 % (31 %) | 48,2 % (27 %) | 61,3 % (26 %) | 66,7 % (24 %) |
| La Salamandre seule | 28,0 % (5 %) | 43,1 % (7 %) | 42,6 % (6,5 %) | 70,6 % (11 %) |
| Ni l'un ni l'autre | 16,8 % (14 %) | 32,5 % (13 %) | 21,3 % (2,4 %) | 65,4 % (4,6 %) |
| **Écart Hoplite joué − non joué** | **36,6 points** | **19,1 points** | **36,3 points** | **3,9 points** |
| **Écart les deux − ni l'un ni l'autre** | **46,2 points** | **26,6 points** | **56,7 points** | **10,2 points** |

### Les cartes changées, jouées

Victoires quand jouée : à comparer à la moyenne des Batraciens, 49,2 % → 51,5 % sans terrain, 70,0 % →
72,4 % sur le Marécage.

| Carte | Jouées / piochées, sans terrain | Jouées / piochées, Marécage | Victoires quand jouée, sans terrain | Victoires quand jouée, Marécage |
| --- | --- | --- | --- | --- |
| Hoplite Crapaud-Buffle | 86,3 % → 74,3 % | 80,1 % → 63,7 % | 56,3 % → 55,4 % | 73,2 % → 73,0 % |
| Soldat Salamandre Ancestrale | 76,2 % → 77,8 % | 82,7 % → 80,0 % | 59,8 % → 57,1 % | 74,8 % → 74,8 % |
| Salamandre Gardien | 41,7 % → 36,3 % | 30,2 % → 25,5 % | 53,2 % → 56,6 % | 68,5 % → 74,6 % |
| Troubadour Batracien | 54,9 % → 51,9 % | 57,6 % → 57,5 % | 48,2 % → 48,0 % | 66,1 % → 68,4 % |
| Crapaud à Peau Toxique | 36,7 % → 36,5 % | 25,9 % → 25,8 % | 45,6 % → 53,8 % | 68,3 % → 73,9 % |
| Axolotl Régénérant | 71,1 % → 73,3 % | 74,1 % → 73,8 % | 45,4 % → 47,7 % | 64,1 % → 68,3 % |
| Magicienne Rainette | 42,2 % → 44,4 % | 39,6 % → 40,9 % | 44,8 % → 46,1 % | 64,7 % → 67,7 % |

- Le Troubadour s'active bien plus souvent : 0,98 fois par partie sans terrain (0,59 avant), 1,75 sur le
  Marécage (1,24 avant). La Rainette aussi : 0,62 et 0,68 (0,30 et 0,36 avant).
- Le Hoplite est moins joué : à 4, il est à égalité avec quatre autres cartes, et l'IA invoque d'abord
  la carte la plus chère. Un joueur le posera plus tôt.
- Le Crapaud à Peau Toxique passe au-dessus de la moyenne (il était en dessous).

## 5. Ce qui a été essayé et écarté

Quatre tours de réglage, puis les mesures finales. Le tirage : sans terrain, puis Marécage.

| Variante | Parties (graines) | Sans terrain | Marécage | Tirage Hoplite | Tirage Gardien | Verdict |
| --- | --- | --- | --- | --- | --- | --- |
| **S** : le plan (Hoplite, Salamandre, Gardien à priorité, Troubadour, Crapaud 2/1/3, Archer 3/1/3, Axolotl 2/1/3, Rainette 2/0/3) | 5 000 (1 à 4 000, 20 001 à 21 000) | **46,4 %** | 73,2 % | 12,0 et 10,4 | 18,7 et 10,5 (1 à 1 998) | sans terrain trop bas |
| **V1** : S + Gardien 3/3/3 | 3 000 (1 à 3 000) | **54,0 %** | **77,6 %** | 6,6 et 7,2 | — | trop haut des deux côtés |
| **V2b** : V1 + Archer 2/1/3 | 2 000 (1 à 2 000) | 51,8 % | **75,3 %** | 5,3 et 6,3 | — | Marécage trop haut |
| **V2a** : V1 + Archer 2/1/3, Rainette 2/0/2, Axolotl 1/1/3 | 5 000 (1 à 4 000, 30 001 à 31 000) | 48,8 % | 72,0 % | **8,1 et 7,0** | **26,7 et 17,9** (1 à 2 000) | taux bons, mais tout repose sur le Gardien |
| **C2** : S + Crapaud 2/2/3 | 2 000 (1 à 1 998) | **55,4 %** | 74,9 % | 12,3 et 10,4 | 15,4 et 10,7 | sans terrain trop haut |
| **C3** : S + Crapaud 2/2/3, Archer 2/1/3 | 5 000 (1 à 4 000, 30 001 à 31 000) | **51,5 %** | **72,4 %** | 12,1 et 7,7 | 17,0 et 7,0 | **retenue** |

**S, mesuré sur 1 000 parties**, donnait 48,7 % et 72,1 % : dans les cibles. Sur 5 000, il tombe à
46,4 % sans terrain. Une variante se mesure donc sur 2 000 parties au moins.

**V2a contre C3.** V2a atteint le but de 10 points pour le Hoplite sur les deux terrains, mais le
Gardien à 3/3/3 avec la priorité devient la nouvelle pièce maîtresse : sans Gardien dans les 10
premières cartes, les Batraciens ne gagnent plus que 30,5 % de leurs parties sans terrain (57,1 % avec).
C'est pire que le Hoplite avant T39. V2a reprend aussi les renforts des petites cartes. C3 garde le
Gardien à 2/3/3 et renforce les petites cartes. Mais sans terrain, C3 n'échappe pas non plus au
glissement : le Gardien y pèse 17,0 points (39,3 % sans Gardien tôt), autant que le Hoplite avant T39
(16,7 ; 39,8 % sans Hoplite tôt). C'est moins que V2a (26,7), pas moins qu'avant (question 10).

**Pourquoi je me suis écarté du plan.** Le plan voulait bouger un seul levier à la fois, dans l'ordre.
Le premier levier (« sans terrain sous 48 % : le Gardien à 3/3/3 ») a valu +7,7 points sans terrain et
+5,1 sur le Marécage, au lieu de +5 et 0 annoncés, et il a fait glisser la centralisation sur le Gardien,
ce que le plan demandait justement d'éviter. Je suis passé au deuxième levier (le Crapaud à 2/2/3), avec
le levier du Marécage (l'Archer remis à 2/1/3). Pour tenir en quatre tours, j'ai mesuré plusieurs
variantes à chaque tour, et parfois deux leviers ensemble. J'ai aussi ajouté le Gardien à la mesure du
tirage.

**Ce que le plan avait déjà écarté**, mesuré par trois propositions avant ce ticket :
- **La proposition 1 seule** (Hoplite 2/3/5 à 5, Gardien 3/3/3 sans priorité, Salamandre 4/4/6, les
  petites cartes renforcées) : 48,1 % et 72,9 % sur 3 000 parties. Elle ne décentralisait presque pas
  sur le Marécage (tirage du Hoplite 20,8 → 17,4).
- **La proposition 2** : deux règles nouvelles (un malus continu aux créatures empoisonnées, des Têtards
  toxiques). Le Marécage tombait en bas de cible (69,4 % sur une moitié des graines), avec les parties
  les plus longues (26,2 tours).
- **La proposition 3, en entier** : le Balbuzard vidé de son texte, trois cartes à priorité (8
  exemplaires), trois baisses de coût. On n'en garde que la priorité du Gardien et le Hoplite à 4.

## 6. Questions pour Gabriel

1. **Deux créatures à priorité à portée** (un Hoplite et un Gardien, ou deux Hoplites) : l'attaquant
   choisit laquelle il attaque ; les autres créatures restent protégées. Le moteur faisait déjà ainsi
   avec deux Hoplites. Cette phrase n'est pas encore dans le GDD : si tu dis oui, je l'y écris, dans
   les précisions sur la Salamandre Gardien. Je la garde ?
2. **Le Troubadour ne perd plus de PV.** Derrière un Gardien, il peut retenir le meilleur Oiseau à chaque
   tour. Si c'est trop fort en main, on lui rend « et perdre 1 PV ». Je le garde sans coût en PV ?
3. **Le Hoplite à 2/3/5 pour 4.** Je garde ce Hoplite ?
4. **La Salamandre Ancestrale à 4/3/6.** Je la garde ainsi ?
5. **La Salamandre Gardien porte la phrase du Hoplite** : 5 exemplaires à priorité dans le deck. Je la
   garde ainsi ?
6. **Le Crapaud à Peau Toxique à 2/2/3** (1/1/3 avant). Je le garde ainsi ?
7. **L'Axolotl Régénérant à 2/1/3** (1/1/3 avant). Je le garde ainsi ?
8. **La Magicienne Rainette à 2/0/3** (2/0/2 avant). Je la garde ainsi ?
9. **Le Hoplite pèse encore 12,1 points sans terrain**, au-dessus du but de 10. La seule version mesurée
   qui fait mieux (V2a) fait tout reposer sur le Gardien. Tu acceptes ces 12,1 points ?
10. **Sans terrain, avoir une Salamandre Gardien tôt pèse 17 points** : autant que le Hoplite avant
    T39. Elle a 3 exemplaires et arrive tôt 7 fois sur 10 ; sans elle, les Batraciens gagnent 39 % de
    leurs parties sans terrain. Sur le Marécage, elle ne pèse que 7 points. Tu acceptes ces 17 points
    sans terrain ?

## Pour rejouer les mesures

```
godot --headless --path . -s res://src/ai/simulate.gd -- --parties=1000 --graine=1 --statistiques
godot --headless --path . -s res://src/ai/simulate.gd -- --parties=1000 --graine=1 --sans-terrain --statistiques
```

Une graine rejoue toujours la même partie : `--parties=1 --graine=1573` rejoue la partie de 71 tours,
`--parties=1 --graine=71241` (sur le Marécage) la partie nulle de 200 tours.
