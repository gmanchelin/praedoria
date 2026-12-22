# T34 — Des cartes plus vivantes : la proposition

Nuit du 21 décembre 2026. La proposition est maintenant **codée sur cette branche** (cartes, effets, IA,
textes, GDD, tests) et mesurée sur le code de la branche : voir la section « Mesures », à la fin. Rien
n'est mergé : Gabriel valide d'abord.

Tous les chiffres viennent de la simulation IA contre IA (`src/ai/simulate.gd`), graines 1 à 1 000 ou
1 à 3 000. Les variantes ont été mesurées sur un prototype jetable, hors du dépôt (voir la fin du
document). Sur 1 000 parties, un taux se lit à ± 3 points près ; sur 3 000, à ± 2 points.

## En bref

- **Le verrou a trois causes**, et la plus grosse n'est pas une carte : l'IA des Oiseaux ne sait pas
  cumuler deux bonus sur une même attaque. Face à un Hoplite à 6 de Défense, Eprex (+1) seul ne
  suffit pas, Bubos (−1 de Défense) seul non plus : l'IA ne joue ni l'un ni l'autre, et n'attaque pas.
- **Neuf cartes changent** : les deux propositions de Gabriel (Éclosion, Curée), un effet ou un trait
  pour les cinq créatures qui n'en avaient pas, l'aura de la Salamandre Ancestrale (+1/0 au lieu de
  +0/+1 : elle ne s'empile plus sur le mur du Hoplite), le Balbuzard (+1/0 sur le Marécage au lieu de
  +2/0). **Le Hoplite ne change pas.**
- **L'IA apprend deux choses** : cumuler ses bonus, et, côté Oiseaux, refuser le Têtard du Marécage.
- **Un curseur bouge** : Conquête 7 → 8.
- **Résultat mesuré sur 3 000 parties** : sans terrain **49,3 %** pour les Batraciens (53,5 %
  aujourd'hui), sur le Marécage **73,4 %** (72,0 % aujourd'hui), aucun match nul. Le code de la branche
  redonne exactement ces chiffres (graines 1 à 3 000, section « Mesures »). La relecture a rejoué
  2 000 parties de chaque sorte sur d'autres graines : 48,0 % et 73,7 %, avec **1 match nul** sur le
  Marécage (section « Relecture »). Ce nul est corrigé dans l'IA, sans toucher une carte : 11 000
  parties sans nul, **48,9 %** sans terrain et **71,1 %** sur le Marécage (section « Le match nul de la
  graine 5291 »). La relecture du correctif l'a rejoué sur 15 000 autres parties : aucun nul, 48,5 %
  et 71,0 % ; des parties de 60 à 95 tours restent possibles (13 sur 10 000 sur le Marécage).
- **Éclosion et Curée se jouent** : Curée passe de 4 % à 61 % des exemplaires piochés sans terrain, de
  23 % à 77 % sur le Marécage ; Éclosion de 3 % à 24 % sans terrain, mais de 0 % à 5 % seulement sur le
  Marécage (l'IA la défausse : section 1). Face au Hoplite et à la
  Salamandre réunis, les Oiseaux blessent une créature 6 tours sur 10 au lieu de 5, et tuent un tiers de
  créature par tour au lieu d'un quart.
- **Le prix** : des parties plus longues, 24 tours au lieu de 20 sur le Marécage (2 tours de plus par
  joueur).

## 1. L'état actuel, mesuré

| 1 000 parties, graines 1 à 1 000 | Batraciens | Oiseaux | Nuls | Durée moyenne |
| --- | --- | --- | --- | --- |
| Sans terrain | 53,5 % | 46,5 % | 0 | 14,7 tours |
| Marécage | 72,0 % | 28,0 % | 0 | 20,3 tours |

### Les cartes qui décident

Le taux de victoire du camp quand la carte a été jouée au moins une fois dans la partie, à comparer à la
moyenne du camp.

| Carte | Sans terrain | Marécage |
| --- | --- | --- |
| *Moyenne des Batraciens* | *53,5 %* | *72,0 %* |
| Hoplite Crapaud-Buffle | 67,1 % | 77,6 % |
| Soldat Salamandre Ancestrale | 69,7 % | 81,6 % |
| Hoplite et Salamandre en jeu ensemble | 74,9 % | 85,9 % |
| Ni l'un ni l'autre en jeu | **18,6 %** | **3,8 %** |
| *Moyenne des Oiseaux* | *46,5 %* | *28,0 %* |
| Aigle Royal | 62,5 % | 42,8 % |
| Hibou Grand-Duc | 48,0 % | 31,4 % |

Le deck des Batraciens tient sur deux cartes : sans Hoplite ni Salamandre, il perd presque toujours.
Sur le Marécage, les parties sont assez longues pour que les deux soient en jeu ensemble dans 57 % des
parties (29 % sans terrain).

### Les cartes que l'IA ne joue pas

La part des exemplaires piochés qui sont joués.

| Carte | Sans terrain | Marécage |
| --- | --- | --- |
| Éclosion | 3 % | 0 % |
| Repli dans le Grand-Étang | 2 % | 1 % |
| Curée | 4 % | 23 % |
| Palissade de Roseaux | 23 % | 8 % |
| Grappe d'Œufs du Grand-Étang | 24 % | 28 % |
| Brume du Marais | 20 % | 28 % |
| Magicienne Rainette | 44 % | 34 % |
| Crapaud à Peau Toxique | 44 % | 35 % |
| Grenouille Sentinelle | 50 % | 46 % |

Deux raisons, qui ne tiennent pas aux cartes :

- **L'IA défausse d'abord ses cartes les moins chères.** Litoria (piochez, puis défaussez) s'active 8,5
  fois par partie sur le Marécage : à chaque fois, la carte la moins chère de la main part à la
  défausse. Éclosion, Repli, la Sentinelle et la Palissade sont jetés avant d'avoir servi.
- **L'IA invoque d'abord sa carte la plus chère** : les petites cartes passent après, s'il reste des
  ressources et de la place.

Les petites cartes pèsent donc moins dans la simulation que dans la main d'un joueur.

### D'où vient la Paix

Pourquoi les Oiseaux finissent une phase de combat sans blesser (500 parties, Marécage) :

| Cause | Part des compteurs Paix |
| --- | --- |
| Un mur : aucun Oiseau en jeu ne peut blesser une cible qu'il a le droit d'attaquer | 54 % |
| Aucun Oiseau en jeu | 38 % |
| Un Oiseau pouvait blesser et n'a pas attaqué, ou son attaque a été parée | 8 % |

Dans 90 % des murs, le Hoplite est en jeu ; dans 92 %, un bonus temporaire de Défense aussi (presque
toujours Torita en ligne arrière). Sans terrain, le mur pèse encore plus : 65 % des compteurs Paix.

### Pourquoi le Hoplite et la Salamandre verrouillent la partie

1. **Trois bonus de Défense s'empilent sur une cible obligatoire.** Le Hoplite a 4 de Défense ; la
   Salamandre Ancestrale lui donne +1, Torita en ligne arrière +1 : 6. Les Oiseaux de portée 1 en
   ligne de front doivent l'attaquer. Leurs Attaques : 2 (Crécerelle, Pie-grièche, Chouette), 3 (Buse,
   Milan, Faucon, Balbuzard), 4 (Hibou), 5 (Aigle, Faucon en Piqué, Balbuzard sur le Marécage). Aucun
   ne blesse un 6 de Défense. Les autres Batraciens ont +2 aussi : une Sentinelle à 4, un Gardien à 5.
   La Guérisseuse rend 3 PV par tour à ce qui passe quand même.
2. **L'IA des Oiseaux ne cumule pas ses bonus.** Eprex (+1), Bubos (−1 de Défense), Cri de Chasse
   (+2), l'Autel (+1) : ensemble, +5 sur une attaque. L'IA note chaque bonus seul. Si un bonus seul ne
   suffit pas à blesser, il vaut 0, elle ne le joue pas, et n'essaie pas le suivant. C'est la plus
   grosse cause : en corrigeant ce seul défaut, sans toucher une carte, les Oiseaux blessent 63 % du
   temps face au verrou au lieu de 48 %, et les Batraciens perdent 7 points sur le Marécage, 10 sans
   terrain.
3. **Les Oiseaux n'ont rien pour faire baisser une Défense**, sinon Bubos, une fois par tour.

Les chiffres du verrou (500 parties, Marécage) :

| Les Oiseaux, pendant leur phase de combat | Face au Hoplite et à la Salamandre | Face au Hoplite seul | Sinon |
| --- | --- | --- | --- |
| ne blessent aucune créature | 52 % | 27 % | 29 % |
| tuent, en moyenne par tour | 0,25 créature | 0,49 | 0,45 |

Face au verrou, les Oiseaux échouent à blesser une fois sur deux, et tuent deux fois moins.

Une remarque : l'IA des Batraciens fissure elle-même son mur. Elle accepte le Têtard du Marécage à
chaque tour, et 13 % des phases où la Paix est brisée ne blessent que des Têtards (9 Têtards tués par
partie). Un joueur ne fait pas ce cadeau : contre Gabriel, le verrou est plus dur que dans la
simulation.

## 2. Les cartes changées

Les ids, les noms, les statistiques et les 30 cartes de chaque deck ne changent pas. Ce qui change est
en gras.

### Batraciens

| Carte | Aujourd'hui | Proposé |
| --- | --- | --- |
| Éclosion (sort normal) | Coût 3. « Invoquez 2 jetons Têtard 0/0 (1 PV), puis piochez une carte. » | **Coût 1. « Invoquez un jeton Têtard 0/0 (1 PV), puis piochez une carte. »** |
| Grenouille Sentinelle (1, 1/2/2) | Aucun effet | **« Quand cette créature meurt, piochez une carte. »** |
| Magicienne Rainette (2, 2/0/2, portée 2) | Aucun effet | **« Engager : infligez 1 dégât à une créature. »** |
| Soldat Salamandre Ancestrale (7, 4/4/6) | « Tant que cette créature est en jeu, vos autres Batraciens ont +0/+1. » | « Tant que cette créature est en jeu, vos autres Batraciens ont **+1/0**. » |

**Éclosion** — la proposition de Gabriel, telle quelle. Raison : à 3 ressources pour deux jetons qui
prennent deux emplacements, elle ne se joue jamais. À 1, c'est une carte qui se remplace et laisse un
Têtard pour Batramorphose ou pour l'Axolotl. Mesurée seule : 54,5 % sans terrain (+1), 71,9 % sur le
Marécage (0) : dans le bruit. L'IA la joue 23 % du temps sans terrain, 6 % sur le Marécage, parce
qu'elle la défausse (voir section 1) ; elle la lance chaque fois qu'elle l'a en main avec 1 ressource et
un emplacement. Un seul exemplaire, comme aujourd'hui : un deuxième à la place d'une Grappe d'Œufs
ne change rien aux taux (section 6).

**Grenouille Sentinelle** — la sentinelle donne l'alerte en tombant. Raison : la carte à 1 des
Batraciens n'avait rien ; elle se remplace quand elle meurt, quelle que soit la cause (combat, sort,
poison). La bloquer ou la sacrifier ne coûte plus de carte. Mesurée seule : 56,3 % sans terrain (+3),
74,5 % sur le Marécage (+2,5). Rien à jouer pour l'IA.

**Magicienne Rainette** — une magicienne qui lance enfin quelque chose. Raison : une carte à 2 qui
pèse sur le plateau à chaque tour. 1 dégât qui ignore la Défense tue une Crécerelle (1 PV), achève un
Oiseau empoisonné ou blessé, et atteint n'importe quelle ligne. Elle s'engage : elle n'attaque pas ce
tour-là, et sa capacité ne se joue qu'en phase principale. Fragile (2/0/2). Mesurée seule : 55,7 % sans
terrain (+2), 72,6 % sur le Marécage (+0,5). L'IA s'en sert : 150 activations pour 291 Rainettes
invoquées (500 parties, Marécage).

**Soldat Salamandre Ancestrale** — c'est elle qui casse l'empilement : elle ne donne plus de Défense.
Avec elle et Torita, le Hoplite reste à 5 de Défense au lieu de 6, une Sentinelle à 3 au lieu de 4. En
échange, les Batraciens frappent plus fort : un Gardien riposte à 3 (4 avec Torita), le Hoplite attaque
à 3. Le mur devient une ligne qui rend les coups. Raison : c'est le changement le plus léger qui défait
la paire nommée par Gabriel, et il ne touche pas l'équilibre sans terrain. Mesurée seule : 53,5 % sans
terrain (0), 64,1 % sur le Marécage (−8). Le Hoplite garde son texte : mesuré, changer sa priorité coûte
bien plus cher (section 6).

### Oiseaux

| Carte | Aujourd'hui | Proposé |
| --- | --- | --- |
| Curée (sort normal, race Oiseau) | Coût 4. « Jusqu'à la fin du tour, vos créatures infligent 1 dégât de plus aux créatures déjà blessées. » | **Coût 2. « Jusqu'à la fin du tour, quand l'attaque de l'une de vos créatures inflige des dégâts, elle en inflige 1 de plus. »** |
| Crécerelle Éclaireuse (1, 2/0/1) | Aucun effet | **« Engager : une créature adverse a −1 de Défense jusqu'à la fin du tour. »** |
| Buse Chasseresse (3, 3/1/3) | Aucun effet | **« Cette créature inflige 1 dégât de plus aux créatures déjà blessées. »** |
| Hibou Grand-Duc (5, 4/2/4, portée 2) | Aucun trait | **Trait : Contre-attaque** |
| Grand Balbuzard Pêcheur (4, 3/1/3) | « Sur le terrain Marécage, cette créature a +2/0. » | « Sur le terrain Marécage, cette créature a **+1/0**. » |

**Curée** — la proposition de Gabriel. Elle ne demande plus une créature déjà blessée, la condition
qui la rendait injouable. Coût proposé : **2**. La simulation ne départage pas 1, 2 et 3 (section 6) :
à 2, elle coûte un peu plus qu'un Cri de Chasse (1 ressource, +2 pour une seule créature) et vaut
davantage dès que deux Oiseaux attaquent. Un écart : Gabriel disait « vos Oiseaux
en jeu » ; je propose « vos créatures » (le sort est de race Oiseau, donc vos Oiseaux), y compris un
Oiseau invoqué après le sort : c'est ce que fait déjà le moteur pour la Curée actuelle, et la différence
ne se voit presque jamais. Le bonus vaut pour les attaques, pas pour les ripostes, contre une créature
ou un artéfact ; deux Curées se cumulent. Mesurée seule à 2 : 53,1 % sans terrain, 72,1 % sur le
Marécage (0). L'IA la joue 62 % du temps sans terrain et 81 % sur le Marécage (4 % et 23 %
aujourd'hui), dès qu'un Oiseau peut blesser.

**Crécerelle Éclaireuse** — l'éclaireuse repère la faille. Raison : la carte à 1 des Oiseaux devient
leur ouvre-boîte, la même phrase que Bubos en ligne arrière. Trois Crécerelles et Bubos retirent 4 de
Défense à un Hoplite. Elle s'engage : elle n'attaque pas, et meurt à la première pichenette de la
Rainette (1 PV) : chaque camp a une petite carte qui répond à l'autre. Mesurée seule : 51,9 % sans
terrain (−1,5), 70,8 % sur le Marécage (−1). L'IA s'en sert : 365 activations pour 889 Crécerelles invoquées (500
parties, Marécage).

**Buse Chasseresse** — la chasseresse achève les blessés. Raison : l'ancienne Curée, devenue le
talent d'une carte à 3, garde le mécanisme que le moteur sait déjà résoudre. Le bonus s'ajoute à un coup
qui inflige déjà au moins 1 dégât, et se cumule avec la Curée. Mesurée seule : 53,4 % sans terrain,
71,5 % sur le Marécage (dans le bruit). Rien à jouer pour l'IA, qui en tient compte dans ses attaques.

**Hibou Grand-Duc** — un trait qui existe déjà, aucun texte nouveau. Raison : les Oiseaux perdent 8
créatures au combat par partie sur le Marécage, ripostes et attaques des Batraciens confondues ; le
Hibou (4 d'Attaque) rend le coup. Il compte davantage avec la nouvelle Salamandre, qui pousse les Batraciens
à attaquer. Mesuré seul : 52,8 % sans terrain (−0,5), 70,2 % sur le Marécage (−2).

**Grand Balbuzard Pêcheur** — le retour à sa valeur d'avant T11. Raison : le +2 avait été donné pour
percer le mur du Marécage ; le mur est moins haut, et le Marécage doit rester à l'avantage des
Batraciens. Sans effet hors du Marécage. Mesuré dans le paquet : +3,6 points pour les Batraciens sur
le Marécage (69,8 % → 73,4 %, 3 000 parties).

### Le scénario

| | Aujourd'hui | Proposé |
| --- | --- | --- |
| Décimer l'ennemi, `data/scenarios.csv` | 7 compteurs Conquête | **8 compteurs Conquête** |

Raison : une IA des Oiseaux qui cumule ses bonus perce presque tous les murs ; les Batraciens perdent
alors 10 points sans terrain. Le seuil de Conquête est le curseur prévu pour cela (T11). Mesuré dans le
paquet : +9 points sans terrain, +11 sur le Marécage. C'est lui qui allonge les parties.

## 3. Ce que l'IA doit apprendre

Sans ces deux points, les chiffres de la section 4 ne tiennent pas.

1. **Cumuler ses bonus** (`AiEffects`). Quand un bonus d'Attaque pour l'une de ses créatures, ou un
   malus de Défense pour une créature adverse, ne suffit pas seul à rendre une attaque utile, l'IA
   compte ce qu'elle peut encore réunir ce tour-ci : ses commandants dégagés et ses créatures à
   capacité (phase principale), ses artéfacts dégagés, ses sorts de bonus payables. Si le total rend
   l'attaque utile, le premier bonus vaut une fraction du gain final (0,2 dans le prototype) : assez
   pour commencer la série, pas assez pour passer avant une invocation. Les bonus suivants se notent
   comme aujourd'hui.
2. **Les Oiseaux refusent le Têtard du Marécage** (`AiPlayer`). Aujourd'hui, l'IA des Oiseaux en
   prend un à chaque tour tant qu'il lui reste de la place. Ils remplissent sa ligne arrière : ses
   créatures de portée 2 restent coincées en ligne de front, d'où elles n'atteignent que la ligne
   arrière adverse, et sa main ne se vide plus. Avec une IA qui brise la Paix à chaque tour, ces
   positions ne finissent pas : ce sont les deux matchs nuls du paquet sur 3 000 parties (graines 1038
   et 2291). Règle proposée : l'IA ne prend le Têtard du terrain que si son objectif est Contenir
   l'invasion. Le GDD le dit déjà : pour l'envahisseur, ces jetons sont des créatures inutiles.

   Ce choix pèse lourd, et il y en a trois (paquet complet, Marécage, 3 000 parties) :

   | L'IA des Oiseaux prend le Têtard | Batraciens | Nuls |
   | --- | --- | --- |
   | à chaque tour (aujourd'hui) | 67,2 % | 2 |
   | **jamais (proposé)** | **73,4 %** | 0 |
   | un seul à la fois | 65,1 % | 0 |

   Un seul Têtard sert les Oiseaux : en ligne de front, il fait écran, et leurs créatures de portée 2
   s'invoquent derrière lui, hors d'atteinte. C'est le meilleur jeu pour eux, mais il sort le Marécage
   des cibles : il faudrait alors rendre 7 points aux Batraciens sur le Marécage.

Et, pour jouer les cartes changées :

- **Curée** : une note par Oiseau qui peut encore blesser ce tour-ci, depuis l'une ou l'autre ligne.
- **Buse, Curée** : `AiView.attack_damage` doit compter leurs dégâts de plus.
- **Crécerelle, Rainette** : rien à écrire, leurs effets ont déjà leur note (malus de Défense, dégâts).

Vu en passant, hors du paquet et sans effet net mesuré : l'IA défausse d'abord ses cartes les moins
chères (section 1) ; elle ne déplace pas le Hoplite avec la Chouette pour libérer ses attaques ; elle
n'attaque pas avec le Milan pour poser Hémorragie sur un Hoplite qu'on soigne.

## 4. Le résultat du paquet

Neuf cartes, Conquête 8, les deux points d'IA.

| 3 000 parties, graines 1 à 3 000 | Batraciens | Nuls | Durée moyenne | Cible |
| --- | --- | --- | --- | --- |
| Sans terrain | **49,3 %** | 0 | 18,1 tours | ≈ 50 % |
| Marécage | **73,4 %** | 0 | 23,9 tours | 70 à 75 % |

Le verrou (500 parties, Marécage, mêmes graines qu'en section 1) :

| | Aujourd'hui | Paquet |
| --- | --- | --- |
| Batraciens, toutes parties | 74,6 % | 74,4 % |
| Batraciens, quand le Hoplite et la Salamandre ont été en jeu ensemble | 86,5 % | 81,7 % |
| Face aux deux, phases de combat des Oiseaux sans blesser | 52 % | 40 % |
| Face aux deux, créatures tuées par tour des Oiseaux | 0,25 | 0,33 |
| Compteurs Paix gagnés derrière un mur | 54 % | 30 % |
| Compteurs Paix gagnés parce qu'il n'y a plus d'Oiseau en jeu | 38 % | 67 % |

Le verrou est entamé, pas supprimé : avec les deux cartes en jeu, les Batraciens gagnent encore 8 fois
sur 10. Mais la Paix se gagne maintenant deux fois sur trois parce que les Oiseaux n'ont plus de
créature en jeu, et moins d'une fois sur trois derrière un mur ; aujourd'hui, le mur en donne plus de la
moitié.

Comment on y arrive (1 000 parties par ligne, sauf mention) :

| Étape | Sans terrain | Marécage |
| --- | --- | --- |
| Aujourd'hui | 53,5 % | 72,0 % |
| L'IA cumule ses bonus, aucune carte changée | 43,4 % | 65,2 % |
| + Éclosion, Sentinelle, Rainette, Curée, Crécerelle, Buse, Hibou | 42,3 % | 59,1 % |
| + Conquête 8 | 51,6 % | 70,2 % |
| + Salamandre Ancestrale à +1/0 | 49,9 % | 62,1 % |
| + Balbuzard à +1/0 sur le Marécage (3 000 parties) | 49,3 % | 67,2 %, 2 nuls |
| + les Oiseaux refusent le Têtard (3 000 parties) | 49,3 % | 73,4 %, 0 nul |

## 5. Ce que la proposition coûte

- **Des parties plus longues** : 23,9 tours au lieu de 20,3 sur le Marécage, 18,1 au lieu de 14,7 sans
  terrain. Les Oiseaux doivent tuer 8 créatures, et ils brisent la Paix plus souvent.
- **Le verrou reste fort** quand il est en place (81,7 %). Aller plus loin demande de toucher au
  Hoplite, et de redonner beaucoup aux Batraciens ailleurs (section 6).
- **L'équilibre dépend de l'IA.** Les deux points de la section 3 pèsent plus que toutes les cartes
  réunies : 10 points pour le cumul des bonus, 6 à 8 pour le Têtard des Oiseaux. Toute retouche de l'IA
  demandera de relancer les deux simulations.

## 6. Ce que j'ai mesuré et écarté

| Piste | Mesure (sans terrain / Marécage) | Pourquoi non |
| --- | --- | --- |
| Hoplite : « Les créatures adverses **de portée 1** qui peuvent attaquer cette créature doivent l'attaquer en priorité. » | Seul : 46,1 % / 58,7 % | Coûte 13 points sur le Marécage. Avec les sept premières cartes et l'IA qui cumule : 34,2 % / 42,4 %. Il faut alors Conquête 9 : 27 tours par partie et 4 matchs nuls sur 1 000. |
| La même, sans toucher l'IA, avec le Marécage à +1/+0/+1 | 46,8 % / 71,8 % (3 000 parties) | Dans les cibles, mais le verrou ne bouge pas : 56 % de phases sans blessure face aux deux cartes. |
| Salamandre : « vos autres Batraciens ont Contre-attaque » | Seule : 49,9 % / 60,0 % | Plus chère que +1/0 (64,1 % sur le Marécage) et touche l'équilibre sans terrain. |
| Marécage à +0/+0/+2 | +23 points sur le Marécage, 1 nul | Trop gros d'un coup. Chaque point de bonus du terrain vaut une vingtaine de points. |
| Sentinelle : « vos jetons Têtard ne peuvent pas être attaqués » | 45,3 % / 49,2 %, contre 47,5 % / 53,1 % avec la pioche | Aucun gain. |
| Éclosion en 2 exemplaires, à la place d'une Grappe d'Œufs | 47,7 % / 54,3 %, contre 47,5 % / 53,1 % avec un seul | Aucun écart. |
| Curée à 1 ou à 3 | Voir ci-dessous | La simulation ne les départage pas. |
| L'IA des Batraciens refuse le Têtard quand son mur tient | +1 point | Dans le bruit. |
| L'IA garde ses sorts quand elle défausse | +5 points sans terrain, Marécage inchangé, 1 nul | Déplace l'équilibre : à reprendre à part. |

Le coût de Curée, dans le paquet (1 000 parties à 1 et à 3, 3 000 à 2) :

| Coût | Sans terrain | Marécage | Exemplaires piochés qui sont joués (Marécage) |
| --- | --- | --- | --- |
| 1 | 49,4 % | 73,9 % | 85 % |
| **2** | 49,3 % | 73,4 % | 81 % |
| 3 | 51,0 % | 74,3 % | 75 % |

Les écarts sont dans le bruit : à ces coûts, Curée ne décide pas des parties, et l'IA la joue.

## 7. Pour le code

Ce que le ticket devait faire : c'est fait sur la branche (section « Mesures »).

**Données**
- `data/deck_batrachians.csv` : Éclosion (coût 1, texte), Grenouille Sentinelle (texte), Magicienne
  Rainette (texte), Soldat Salamandre Ancestrale (texte).
- `data/deck_birds.csv` : Curée (coût 2, texte), Crécerelle Éclaireuse (texte), Buse Chasseresse
  (texte), Hibou Grand-Duc (colonne `traits` : Contre-attaque), Grand Balbuzard Pêcheur (texte).
- `data/scenarios.csv` : seuil de Décimer l'ennemi à 8.

**Moteur** — presque tout existe déjà.
- Éclosion : `CreateTadpolesEffect.new(1, 1)`. Salamandre : `RaceAuraEffect.new("Batracien", 1, 0)`.
  Balbuzard : `TerrainBonusEffect` à 1. Rainette : `ActivatedAbility` autour de `DamageCreatureEffect.new(1)`.
  Crécerelle : `ActivatedAbility` autour du `BuffCreatureEffect` de Bubos. Hibou : rien.
- Sentinelle : un moment nouveau, « quand cette créature meurt » (`CardEffect.on_death`), appelé par
  `Match._destroy_entity` après `entity_destroyed`. La pioche suit la mort : l'écran a déjà les deux
  animations.
- Curée : `Match._deal_combat_damage` ajoute le bonus à toute attaque (pas une riposte) qui inflige au
  moins 1 dégât, sans regarder si la cible est blessée.
- Buse : un effet passif lu au même endroit (« 1 dégât de plus aux créatures déjà blessées »).

**GDD** — Périmètre du POC (Conquête 8, précisions sur Curée, la Sentinelle, la Rainette, la Crécerelle,
la Buse), Types de cartes (Éclosion ne demande plus qu'un emplacement), traits (Contre-attaque portée
par le Hibou Grand-Duc).

**Tests** — un par règle : la Sentinelle pioche en mourant d'une attaque, d'un sort et du poison ; la
Rainette ne s'active qu'en phase principale et ses dégâts ignorent la Défense ; la Salamandre donne
+1/0 à ses autres Batraciens, pas aux Têtards ; Curée s'ajoute à une attaque qui blesse, pas à une
attaque à 0 ni à une riposte, et deux Curées se cumulent ; la Crécerelle s'engage et son malus expire à
la fin du tour ; la Buse n'ajoute rien contre une créature intacte ; l'IA cumule Eprex et Bubos pour
blesser un Hoplite à 6 de Défense ; l'IA des Oiseaux refuse le Têtard.

## 8. Ce que Gabriel doit décider

1. Le paquet tel quel ?
2. Conquête 8 et des parties de 24 tours sur le Marécage : acceptable ?
3. Curée : coût 2 ? Et « vos créatures », Oiseaux invoqués après le sort compris, plutôt que « vos
   Oiseaux en jeu » ?
4. La Rainette vise « une créature », comme Serres Lacérantes, donc aussi l'une des siennes : garder,
   ou écrire « une créature adverse » ?
5. L'IA des Oiseaux refuse le Têtard du Marécage : d'accord, ou préfères-tu qu'elle en garde un en
   écran (elle joue mieux, et il faut alors redonner 7 points aux Batraciens sur le Marécage) ?
6. Le Hoplite reste tel quel : faut-il aller plus loin, quitte à rééquilibrer tout le deck des
   Batraciens dans un ticket à part ?

## Mesures (code de la branche)

Le paquet complet de la section 4, codé sur la branche : `data/` (9 cartes, Conquête 8), les effets
(`src/core/effects/`), l'IA (cumul des bonus, refus du Têtard par l'envahisseur, Curée, Buse). La
simulation a une nouvelle option, `--statistiques`, qui donne pour chaque carte la part des
exemplaires piochés qui ont été joués (main de départ comprise, une carte remélangée et repiochée
compte à nouveau) et ses capacités activées par partie :

`godot --headless --path . -s res://src/ai/simulate.gd -- --parties=1000 --graine=1 --statistiques`

« Avant » : le code d'`epic/poc` (6a16f50), avec seulement cette option de statistiques ajoutée.

### Tour 1 : le paquet tel que proposé

Une seule passe a suffi : les deux cibles sont tenues du premier coup, aucun chiffre n'a été retouché.

| 1 000 parties | Sans terrain | Marécage |
| --- | --- | --- |
| Avant, graines 1 à 1 000 | 53,5 %, 14,7 tours | 72,0 %, 20,3 tours |
| Graines 1 à 1 000 | 49,9 %, 17,9 tours | 73,7 %, 23,8 tours |
| Graines 1 001 à 2 000 | 48,9 %, 18,3 tours | 73,3 %, 24,1 tours |
| Graines 2 001 à 3 000 | 49,2 %, 18,1 tours | 73,3 %, 23,9 tours |
| **Total, 3 000 parties** | **49,3 %** | **73,4 %** |

Aucun match nul, aucune partie en erreur. Les chiffres sont exactement ceux du prototype : à graine
égale, la branche joue les mêmes parties.

### Les cartes jouées

Part des exemplaires piochés qui sont joués (invoqués ou lancés) ; pour une capacité « Engager : »,
ses activations par partie. Avant : 1 000 parties ; après : 3 000.

| Carte | Sans terrain, avant | Sans terrain, après | Marécage, avant | Marécage, après |
| --- | --- | --- | --- | --- |
| **Éclosion** | 3,1 % | **24,3 %** | 0,0 % | **5,2 %** |
| **Curée** | 4,1 % | **60,6 %** | 23,3 % | **76,5 %** |
| Grenouille Sentinelle | 49,9 % | 43,6 % | 46,2 % | 40,8 % |
| Magicienne Rainette | 44,3 % | 39,8 %, 0,31 activation par partie | 34,4 % | 30,7 %, 0,34 activation |
| Crécerelle Éclaireuse | 92,0 % | 96,0 %, 0,65 activation par partie | 97,2 % | 99,5 %, 0,69 activation |
| Buse Chasseresse | 89,4 % | 93,9 % | 97,2 % | 99,4 % |
| Hibou Grand-Duc | 96,7 % | 98,5 % | 99,9 % | 99,8 % |
| Soldat Salamandre Ancestrale | 60,5 % | 79,4 % | 86,7 % | 88,4 % |
| Grand Balbuzard Pêcheur | 91,0 % | 95,9 % | 98,9 % | 99,8 % |

Curée est devenue une carte que l'IA joue. Éclosion se joue sans terrain, presque pas sur le Marécage :
l'IA des Batraciens prend le Têtard du terrain à chaque tour, et défausse sa carte la moins chère quand
Litoria la fait piocher puis défausser (section 1). Corriger cette défausse déplace l'équilibre
(section 6) : c'est un autre ticket.

### Ce que le code a changé en route

- **L'écran** : une carte qui s'engage par une capacité, sans attaque derrière (la Crécerelle, l'Autel
  que l'IA engage désormais pour cumuler), pouvait finir son pivot une image après que la file
  d'animations s'était vidée : le minuteur de l'étape et l'animation de la carte, de même durée,
  finissent dans la même image, le minuteur parfois le premier. Le test de la partie entière
  (`test_card_pivot.gd`) l'a vu. La file pose désormais la carte à son angle d'arrivée au bout de
  l'étape (`CardView.finish_pivot`).
- **Curée et Buse** : un seul calcul, `Match.extra_combat_damage`, pour le moteur et pour l'IA.
- **La Sentinelle** : un nouveau moment, « quand cette créature meurt » (`CardEffect.on_death`), appelé
  après la destruction ; la pioche suit la mort dans le journal et à l'écran.

### Relecture : deux nouvelles graines

La relecture a rejoué 1 000 parties avec et sans terrain sur deux graines que la mesure n'avait pas
vues (5 001 et 9 001), avec `--statistiques`.

| 1 000 parties | Sans terrain | Marécage |
| --- | --- | --- |
| Graines 5 001 à 6 000 | 47,4 %, 18,3 tours | 73,2 %, 23,9 tours, **1 match nul** (graine 5291) |
| Graines 9 001 à 10 000 | 48,5 %, 18,2 tours | 74,2 %, 23,7 tours |
| **Total avec les 3 000 premières, 5 000 parties** | **48,8 %** | **73,5 %**, 1 nul |

Les deux cibles tiennent : sans terrain, les Batraciens sont un peu sous les 50 % (47,4 % et 48,5 %,
à ± 3 points près chacun) ; le Marécage reste entre 70 et 75 %. Aucune partie en erreur.

**« Aucun nul » ne tient pas tout à fait : 1 match nul sur 5 000 parties sur le Marécage.** La graine
5291 atteint la limite de 200 tours. Le plateau des Oiseaux est plein (trois créatures devant, l'Autel
et deux Nids de Guet derrière) ; à chaque tour, leur Aigle Royal, aidé d'Eprex, de Bubos et de l'Autel,
blesse un Hoplite de la ligne arrière, ce qui brise la Paix ; à chaque tour, deux Guérisseuses le
soignent. Personne ne meurt, et aucun des deux plateaux pleins ne peut recevoir de renfort. C'est une
limite des deux IA, pas une erreur du moteur : un joueur ne reste pas 200 tours dans cette boucle.
Pour la rejouer : `--parties=1 --graine=5291`. Corrigé depuis : voir la section suivante.

Les cartes jouées, sur ces deux graines : Curée 60,7 % et 63,3 % sans terrain, 77,8 % et 79,0 % sur le
Marécage ; Éclosion 22,5 % et 22,8 % sans terrain, 3,6 % et 4,9 % sur le Marécage ; la Crécerelle
s'active 0,6 fois par partie, la Rainette 0,3 fois. Ce sont les chiffres de la mesure.

Ce que la relecture a corrigé :

- **Le compteur de Conquête à l'écran** n'avait que 7 icônes pour un seuil de 8 : la huitième mise à
  mort gagnait la partie sans jamais s'afficher. Les icônes d'un compteur se resserrent maintenant pour
  tenir dans la largeur des compteurs (`ScreenLayout.objective_step` : 14 px jusqu'à 7 icônes, 12 px
  pour 8).
- **Le texte de la Salamandre Ancestrale** s'écrit « +1/0 », comme les autres cartes (« +2/0 » du Cri
  de Chasse, « +1/0 » de l'Autel et du Balbuzard), et non « +1/+0 ».
- **Buse Chasseresse** : deux tests de plus (rien contre un artéfact abîmé ; son bonus vaut aussi pour
  une riposte).

## Le match nul de la graine 5291

Nuit du 22 décembre 2026. La relecture demandait « aucun nul » : il est corrigé dans l'IA, sans changer
une carte, un chiffre du paquet ni une règle du GDD.

### Ce qui se passe

Du tour 31 au tour 200, les deux plateaux sont pleins. Les Batraciens ont deux Guérisseuses et un
Hoplite devant, un Hoplite et deux Axolotls Régénérants derrière ; les Oiseaux, trois Oiseaux devant,
l'Autel et deux Nids de Guet derrière. À chaque tour, l'Aigle Royal (portée 2, en ligne de front), aidé
de l'Autel, d'Eprex et de Bubos, ôte 3 PV au Hoplite de la ligne arrière ; les Guérisseuses les lui
rendent. Le Hoplite de front tue un tour sur deux l'Oiseau posé à côté de l'Aigle ; les Oiseaux en
invoquent un autre. Les Oiseaux restent à 2 compteurs Conquête sur 8, la Paix est brisée à chaque tour.

**Les Oiseaux jouent juste.** Leur attaque n'est pas inutile : c'est elle qui brise la Paix, et sans
elle les Batraciens gagneraient en trois tours. Le Hoplite les oblige à le viser ; pour tuer un Hoplite
à 6 PV que deux Guérisseuses soignent, il leur faudrait Cri de Chasse et Curée dans la même main.

**Le moteur applique le GDD.** Portées, priorité du Hoplite, soins, Paix et Conquête : le journal de la
partie suit les règles, rien à corriger de ce côté.

**Les Batraciens sont bloqués par leur propre plateau.** Ils ne gagnent que par un tour sans blessure :
il faudrait abattre l'Aigle et le Hibou, ou les engager (Troubadour, Brume du Marais). Mais sur six
créatures, une seule attaque. Les Guérisseuses s'engagent pour soigner, et trois créatures de portée 1
sont en ligne arrière (le Hoplite, les deux Axolotls), d'où une portée 1 n'atteint aucune ligne (GDD,
Portée et lignes). Leur plateau est plein depuis le tour 14 : l'IA a invoqué un Axolotl sur le dernier
emplacement libre de la ligne arrière, puis un second à la place d'un Têtard. Pendant les 170 tours
suivants, plus rien ne s'invoque : elle défausse ses Rainettes et ses Troubadours (qui engageraient
l'Aigle et le Hibou), et garde en main deux Archers Dendrobates et la Salamandre Ancestrale.

### La cause

L'IA invoque toute créature qu'elle peut payer, là où il reste de la place : une invocation vaut 10
plus le coût de la carte, que la créature puisse attaquer d'où elle arrive ou non. Une créature de
portée 1 posée en ligne arrière n'attaque jamais tant que la ligne de front reste occupée ; si elle
prend la dernière place, le plateau est plein et la main ne sert plus à rien tant que rien ne meurt.
Le Têtard du terrain avait déjà cette garde (`AiWeights.FREE_SLOTS_KEPT`) : pas les créatures.

### Le correctif

`AiPlayer._fills_board_idle` : **une créature de portée 1 ne prend pas en ligne arrière le dernier
emplacement libre du plateau.** Elle reste en main jusqu'à ce qu'une place se libère devant ; la
dernière place va à une créature qui attaque de derrière (Rainette, Archer, Troubadour…) ou à un
artéfact. Un Têtard détruit pour payer l'invocation (l'Axolotl depuis la défausse) libère son
emplacement : il compte. La règle vaut pour les deux IA.

Rejouée, la graine 5291 se termine au tour 25 : au tour 14, la place libre reçoit deux Troubadours,
qui engagent les deux Hiboux, et les Batraciens gagnent par la Paix.

Tests (`tests/test_ai_player.gd`) : la graine 5291 du POC a un vainqueur ; sur le plateau de la graine
(deux Guérisseuses et un Hoplite devant, un Hoplite derrière), l'Axolotl ne prend pas la dernière
place, il en prend une quand il en reste deux, la Rainette prend la dernière à sa place, et l'Axolotl
qui remplace un Têtard laisse la place libre.

### Ce que j'ai mesuré et écarté

1 000 parties par case : graines 1 à 1 000 sans terrain ; graines 1 à 1 000, puis 5 001 à 6 000, sur
le Marécage. Avant le correctif : 49,9 % ; 73,7 % et 73,2 % avec le nul.

| Règle d'invocation essayée | Sans terrain | Marécage | Graine 5291 |
| --- | --- | --- | --- |
| Jamais de créature de portée 1 en ligne arrière | 54,5 % | 71,8 % et 70,2 % | gagnée |
| La même, sauf le Hoplite (il protège la ligne arrière) | 55,1 % | 78,7 % et 80,7 % | gagnée |
| La même, sauf les créatures qui servent de derrière (Hoplite, capacité « Engager : », aura) | 54,6 % | 81,8 % et 82,5 % | gagnée |
| Celle-ci, pour les seuls Batraciens | 54,7 % | 81,7 % et 83,3 % | gagnée |
| Celle-ci, pour les seuls Oiseaux | 50,3 % | 74,3 % et 72,9 %, 1 nul | **nulle** |
| Pas en ligne arrière s'il resterait moins de 2 places libres (la garde du Têtard), mêmes exceptions | 53,6 % | 80,7 % et 81,7 % | gagnée |
| La même, sans exception | 51,3 % | 76,8 % et 74,6 % | gagnée |
| **Retenue : pas sur la dernière place libre** | **50,2 %** | **70,3 % et 71,9 %** | gagnée |

Interdire la ligne arrière aux créatures de portée 1 change la façon de jouer des Batraciens : ils
gardent leurs places pour leurs tireurs. Sans terrain, ils y gagnent 4 à 5 points quelles que soient
les exceptions ; sur le Marécage, de −3 à +10 points selon elles. C'est peut-être un meilleur jeu,
mais il déplace l'équilibre de T34, qu'il faudrait reprendre carte par carte. La règle retenue est la
plus petite : elle ne joue que sur la dernière place, et c'est la seule qui garde les deux cibles.

### Mesures

Le code de la branche, avec `--statistiques`.

| 1 000 parties | Sans terrain | Marécage |
| --- | --- | --- |
| Graines 1 à 1 000 | 50,2 %, 18,0 tours | 70,3 %, 23,8 tours |
| Graines 1 001 à 2 000 | 48,2 %, 18,2 tours | 69,7 %, 24,0 tours |
| Graines 2 001 à 3 000 | 50,1 %, 18,1 tours | 71,3 %, 23,9 tours |
| Graines 3 001 à 4 000 | 48,6 %, 17,9 tours | 71,9 %, 24,0 tours |
| Graines 4 001 à 5 000 | 47,5 %, 18,1 tours | 71,3 %, 23,4 tours |
| Graines 5 001 à 6 000 (celles du nul) | | 71,9 %, 23,6 tours |
| **Total** | **48,9 %, 5 000 parties** | **71,1 %, 6 000 parties** |

**Aucun match nul, aucune partie en erreur**, sur 11 000 parties. Les deux cibles tiennent : sans
terrain ≈ 50 % (48,9 %), Marécage entre 70 et 75 % (71,1 % ; 73,4 % avant le correctif : les
Batraciens y perdent 2 points, ils restaient dans le haut de la cible).

Curée et Éclosion ne bougent pas : Curée 60,0 % des exemplaires piochés sans terrain (60,6 % avant),
77,3 % sur le Marécage (76,5 %) ; Éclosion 23,9 % sans terrain (24,3 %), 5,8 % sur le Marécage
(5,2 %). D'autres cartes des Batraciens bougent : voir « Relecture du correctif ».

Tests : 68 scripts, 1 058 tests, tous passent.

### Relecture du correctif

Nuit du 22 décembre 2026, par un autre relecteur, sur le code du correctif.

**La cause est la bonne.** Avant le correctif, la graine 5291 rejouée finit nulle au tour 200 ; après,
les Batraciens la gagnent au tour 25. Le journal d'avant montre bien les deux Axolotls du tour 14 (le
premier sur la dernière place libre, le second à la place d'un Têtard), puis plus aucune invocation des
Batraciens. Les quatre tests de la règle échouent sur le code d'avant.

**Les cibles tiennent, sans nul, sur des graines neuves.** Avec `--statistiques` :

| 1 000 parties | Sans terrain | Marécage |
| --- | --- | --- |
| Graines 7 001 à 8 000 | 48,5 %, 18,1 tours | 70,0 %, 23,9 tours |
| Graines 8 001 à 9 000 | 49,4 %, 18,5 tours | 71,0 %, 23,8 tours |
| **Total, 2 000 parties** | **49,0 %** | **70,5 %** |

Et 10 000 parties de plus sur le Marécage (graines 9 001 à 19 000) : 71,1 %, aucun nul ; 1 000 sans
terrain (graines 9 001 à 10 000) : 47,7 %. Avec les mesures du correctif : **18 000 parties sur le
Marécage, 71,0 %, et 8 000 sans terrain, 48,8 %, sans un nul ni une partie en erreur.** Le Marécage
est dans le bas de la cible : sur les graines 9 001 à 10 000, 74,2 % avant le correctif, 70,8 % après.

**Les Batraciens ne jouent plus tout à fait les mêmes cartes.** Les Oiseaux ne bougent presque pas
(Cri de Chasse perd 2 points sur le Marécage, le reste moins de 1). Part des exemplaires piochés qui
sont joués, graines 5 001 à 6 000, avant → après :

| Carte | Marécage | Sans terrain |
| --- | --- | --- |
| Axolotl Régénérant | 90,8 % → 75,9 % | 78,9 % → 71,3 % |
| Guérisseuse de la Couveuse | 71,3 % → 57,9 % (2,7 → 2,1 soins par partie) | 76,9 % → 69,6 % |
| Hoplite Crapaud-Buffle | 87,4 % → 80,0 % | 87,9 % → 85,4 % |
| Soldat Salamandre Ancestrale | 87,9 % → 81,8 % | 79,0 % → 75,9 % |
| Salamandre Gardien | 37,2 % → 30,0 % | 46,6 % → 43,2 % |
| Troubadour Batracien | 44,4 % → 59,6 % | 47,4 % → 53,7 % |
| Archer Dendrobate | 73,4 % → 81,5 % | 78,3 % → 79,7 % |
| Magicienne Rainette | 31,4 % → 40,6 % | 39,3 % → 42,5 % |
| Palissade de Roseaux | 6,7 % → 17,0 % | 21,6 % → 24,8 % |
| Grappe d'Œufs du Grand-Étang | 24,3 % → 58,7 % | 30,2 % → 46,1 % |

La dernière place va donc plus souvent à un tireur, ce que voulait le correctif, mais aussi à la
Grappe d'Œufs, qui n'y sert à rien : plateau plein, plus de place pour un Têtard (elle ne s'active
presque jamais sur le Marécage, avant comme après).

**Le blocage n'a pas disparu, il est plus rare et il finit.** Sur les 10 000 parties du Marécage, 13
durent 60 tours ou plus, la plus longue 95 (graine 12173) ; avant le correctif, 3 sur 1 000 (graines
9 001 à 10 000, la plus longue 89). Dans celles que j'ai relues (graines 9486 et 10371, 85 et 77 tours),
c'est le même dessin que la graine 5291 : le plateau des Batraciens est plein, avec une Grappe d'Œufs
ou une créature de portée 1 sur les dernières places de la ligne arrière, des tireurs plein la main,
et plus rien ne s'invoque pendant 35 à 60 tours, jusqu'à ce qu'un Hoplite meure. Aucune n'approche les
200 tours, mais rien ne prouve qu'aucune ne les atteindra : 0 nul sur 18 000 parties, contre 1 sur
5 000 avant.

Deux variantes de plus, mesurées et écartées (Marécage : graines 1, 5 001, 9 001 et 10 001, 4 000
parties ; sans terrain : graines 1 à 1 000) :

| Règle | Sans terrain | Marécage | Parties de 60 tours ou plus |
| --- | --- | --- | --- |
| **Retenue** | 50,2 % | 70,9 % | 4 sur 2 000 (graines 9 001 et 10 001), 85 tours au plus |
| La même, et pas de Grappe d'Œufs sur la dernière place | 49,5 % | 70,0 % | 2 sur 4 000, 69 tours au plus |
| La même, sauf les créatures à capacité « Engager : » (Guérisseuse) | 50,3 % | 71,4 % | 10 sur 4 000, 107 tours au plus |

La première raccourcit les blocages, mais pose le Marécage sur le bord de la cible (70,0 %). La seconde
les rallonge : des Guérisseuses derrière, c'est la boucle des soins. La règle du correctif reste.

Ce que la relecture a corrigé : trois tests de plus (la dernière place en ligne de front reste
permise ; l'Axolotl de la défausse ne remplace pas un Têtard de la ligne arrière sur un plateau plein,
c'était le second Axolotl de la graine 5291 ; il le remplace en ligne de front), le commentaire de
`_fills_board_idle` (« n'attaque jamais » était faux avec un Nid de Guet) et la phrase « les cartes
jouées ne bougent pas ». Tests : 68 scripts, 1 061 tests, tous passent.

## Le prototype

Les variantes ont été jouées sur une copie du projet, hors du dépôt, où chaque changement s'allume en
ligne de commande. Le correctif du prototype, les scripts et toutes les sorties de simulation sont dans
`%USERPROFILE%\.claude\projects\c--Users-gmanc-Documents-Projets-praedoria\nuit-2026-12-21\T34\`
(`prototype_T34.patch`, `analyse.gd`, `sim.sh`, `runs/`). C'est du code jetable : il sert de mesure, pas
de base au ticket.
