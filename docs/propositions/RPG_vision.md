# Praedoria, le RPG : la vision

29 décembre 2026. Document de travail, issu des échanges avec Gabriel. **Rien ici n'est encore une règle
du jeu** : `docs/GDD.md` fait foi. Chaque partie sépare ce que Gabriel a décidé de ce que Claude propose.
Les questions ouvertes sont regroupées à la fin.

## En bref

Praedoria devient un RPG d'exploration dont tous les affrontements sont des matchs de cartes. Le joueur
parcourt une carte du monde, des villages et des donjons, à la manière de Final Fantasy 1. Il contrôle deux
commandants, les fait progresser, et rallie d'autres peuples à sa cause.

## 1. Les héros

**Décidé**
- Deux jeunes héros du Peuple du Grand-Étang, nouveaux, au style plus épuré. Litoria et Torita restent les
  commandants du POC.
- Le personnage qu'on déplace est le commandant de première ligne.
- Des commandants d'autres peuples se rallient. Ils sont jouables, déplaçables et améliorables comme les héros.
- Les effets des commandants du POC sont déjà puissants : ce ne sont pas des effets de départ.

**Piste retenue** : Litoria et Torita en mentors des deux héros.

## 2. L'exploration

**Décidé**
- Une carte du monde, des villages et des points d'intérêt (cavernes, donjons…).
- **Passage par l'environnement** : un allié ouvre certaines zones (une taupe, les souterrains). L'avoir
  en réserve suffit, il n'a pas besoin d'être aligné.
- **Passage par l'entente** : un village accueille ou rejette le groupe selon son commandant de première
  ligne. Le village des insectes est hostile à un Batracien.
- **Les donjons** contiennent des énigmes et récompensent l'exploration par des matériaux rares. Un ennemi
  dangereux, aux règles spéciales, peut les garder.

**À l'étude** : deux familles d'énigmes, qui peuvent coexister d'un donjon à l'autre.
- Énigmes de déplacement, dans le décor du donjon.
- Énigmes en cartes : un plateau imposé et un but, par exemple « gagnez ce tour-ci ».

**Proposé** : régler l'entente peuple par peuple, et non par grande famille. Une taupe mange aussi des
insectes ; un lapin dévot n'a aucune raison de leur faire peur.

## 3. Les affrontements

**Décidé**
- Pas de rencontre aléatoire. Les combats viennent de dialogues, de gardiens, du scénario et de bandits
  visibles sur la carte, qui poursuivent le joueur s'ils le voient de près.
- La durée d'un combat se règle par ses objectifs de victoire.
- La difficulté monte avec des decks aux commandants puissants et des terrains contraignants.
- Vaincre un bandit rapporte de l'or et des ressources. Perdre coûte un peu d'or et des matériaux communs,
  jamais de matériaux rares ou uniques.
- **Embuscade** (idée retenue, détail proposé) : un bandit qui rattrape le joueur joue en premier, et le
  joueur ne peut pas échanger ses commandants avant le combat.

**Proposé**
- Les règles complètes de ce combat : voir `escarmouche_bandits.md`.
- Un objectif de bandit, le **Butin** : chaque compteur gagné par le bandit coûte un peu d'or au joueur,
  même s'il finit par gagner. À un certain nombre de compteurs, le bandit s'enfuit : c'est la défaite.
- Pouvoir fuir le bandit sur la carte, et limiter sa réapparition.

Repère : un match du POC dure environ 25 tours sur le Marécage, les deux joueurs confondus (simulation IA
contre IA).

## 4. L'équipement et les maîtrises

**Décidé**

| | Équipement | Maîtrise |
| --- | --- | --- |
| Rôle | Donne un effet interchangeable | Apprend un effet, ou en améliore un sans en augmenter le coût |
| Partage | Passe d'un commandant à l'autre | Propre à un commandant |
| Limites | Les plus forts ont un coût d'activation | Tous les commandants ne peuvent pas tout apprendre |
| Pose | S'assigne | S'assigne aussi : les maîtrises ne se cumulent pas, ou peu |
| Source | Achat, fabrication, donjons | Mentors : maître d'armes, maître de dojo… |

- Seuls certains équipements et certaines maîtrises changent le visuel du commandant.
- Un équipement plus fort demande en général des ressources en plus de l'engagement. En fin de jeu, quelques
  grosses pièces donnent mieux, ou autant sans coût.

**Exemples de Gabriel**

| Équipement | Effet |
| --- | --- |
| Épée de bois | Engager : une créature gagne +1/0 |
| Épée de fer | Engager, 1 ressource : une créature gagne +2/0 |
| Arc de bois | Engager : une créature gagne +1 de portée |
| Arc de fer | Engager : une créature gagne +1/0 et +1 de portée |

**Points à surveiller**
- **L'Épée de bois est déjà forte.** C'est l'effet avant d'Eprex, sans la limite aux Oiseaux, et celui de
  l'Autel des Serres Lacérantes, un artéfact à 3 ressources. L'Arc de bois fait ce que fait le Nid de Guet, à
  2 ressources. Pour un vrai départ, on peut ajouter une condition ou un coût (« Engager, 1 ressource : +1/0 »).
- **L'Arc de fer domine l'Arc de bois** et n'a pas de coût : il rejoint plutôt la fin de jeu.
- **La portée est une distance exacte.** Avec +1, une créature de portée 1 en ligne de front atteint la ligne
  arrière, mais plus la ligne de front. Une créature de portée 2 en ligne de front n'atteint plus rien. L'arc
  est donc un outil tactique, pas un bonus pur. **C'est voulu** (Gabriel).
- **De petits écarts pèsent lourd.** Passer le bonus arrière du Général de +1/+2 à +1/+1 avait fait tomber les
  Batraciens à 26 % de victoires sans terrain et 41 % sur le Marécage, avant compensation. Chaque effet devra
  passer par la simulation.

## 5. Les decks : l'allégeance avant la race

**Décidé**
- La race donne les traits propres à la créature (Batramorphose, Vol…).
- L'allégeance porte les effets croisés : chercher une carte de la même allégeance, renforcer ses créatures…
  C'est elle qui permet les decks mêlant plusieurs peuples.
- Les decks d'une seule race sont surtout ceux des adversaires.
- Le joueur enregistre plusieurs decks.

**Ce que cela implique.** Aujourd'hui, l'allégeance ne joue presque aucun rôle : chacune ne regroupe qu'une
race, et aucune carte ne s'appuie sur elle. Le moteur sait déjà limiter les cibles d'un sort à une
allégeance ; les autres effets sont à écrire. Les effets qui visent « vos Batraciens » (Torita en ligne
arrière, la Salamandre Ancestrale) freinent les decks mixtes. Ils conviennent bien à un deck adverse ou de
spécialiste. Les cartes actuelles ne servent qu'au POC : d'autres viendront (Gabriel).

## 6. L'économie

**Décidé** : deux ressources, aux usages différents.

| | S'obtient par | Sert à |
| --- | --- | --- |
| **Or** | Combats, bandits | Acheter des matériaux, de l'équipement rudimentaire, des créatures mercenaires, des formations de base |
| **Matériaux** | Exploration, donjons, combats, achat | Fabriquer des artéfacts et de l'équipement puissant, troquer des maîtrises avancées |

Les améliorations puissantes demandent des matériaux rares : répéter des combats pour l'or ne suffit pas,
il faut explorer.

L'or n'achète que des matériaux **communs**. Les rares et les uniques
ne se vendent nulle part.

## 7. Par où commencer (proposé)

Viser d'abord **une heure de jeu complète** : un village, une petite zone de carte, un donjon, 3 ou 4 combats,
quelques équipements, une maîtrise, un allié à rallier. Elle répond à une question : explorer donne-t-il
envie de livrer le combat suivant, et inversement ?

1. **Le combat court**, contre un bandit, avec l'objectif Butin. S'il n'est pas amusant, la carte du monde
   ne tient pas. **Fait** : validé en jeu par Gabriel le 29 décembre 2026 (T41 à T45).
2. **L'équipement et les maîtrises** : des effets de commandant qu'on assigne avant le match. Proposition :
   `equipement_maitrises.md`.
3. **Les decks** : composition, enregistrement, premières cartes d'allégeance, et la sauvegarde.
4. **L'exploration** : carte, village, dialogues, donjon.

## 8. Questions ouvertes

1. Combien d'effets un commandant porte-t-il par ligne, et combien d'emplacements d'équipement et de maîtrise ?
2. L'équipement et les maîtrises agissent-ils en ligne avant, en ligne arrière, ou dans les deux ?
3. Avec quels effets les deux héros commencent-ils ?
4. Peut-on changer d'équipement et de deck partout, ou seulement dans certains lieux ?
5. Les 25 chapitres prévus au GDD restent-ils l'objectif ?
6. Que se passe-t-il après une défaite contre un gardien de donjon ou dans l'histoire principale ?
