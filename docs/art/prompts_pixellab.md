# Prompts PixelLab des créatures

Les prompts des 20 créatures du POC, à générer sur PixelLab comme Torita (T27), ou sur un générateur
gratuit comme Perchance. Chaque prompt est complet : on le copie tel quel. La version anglaise est
celle à coller ; la française dit la même chose.

## Mode d'emploi

- **Taille : 128×128**, à régler dans PixelLab. Claude y découpe, sans rien réduire, l'illustration
  **112×96** (la carte zoomée, **120×168**) et la vignette **36×36** (la mini-carte, **40×56**). Il
  faut donc un personnage en entier, centré, avec une grosse tête (environ un tiers de la largeur de
  l'image) : c'est elle qui remplit la vignette.
- **Une image de référence** : si PixelLab permet de donner une image de style, lui donner Torita
  (`docs/art/sources/torita_pixellab.png`), pour que toutes les cartes se ressemblent.
- **Choisir une variante**, puis déposer le PNG exporté (et, si possible, la planche des variantes)
  dans `docs/art/sources/`, nommé d'après l'id de la carte : `grenouille_sentinelle_pixellab.png`.
  Claude fait la reprise (`tools/art/README.md`, « Reprendre une image générée »).
- **Avec un générateur gratuit** ([Perchance](https://perchance.org/ai-pixel-art-generator) ou un
  autre) : ces générateurs imitent le pixel art sur une grande image au lieu de poser de vrais pixels.
  Sur Perchance, choisir le format **carré** (768×768) : ses faux pixels y font environ 6 px, ce qui redonne
  exactement 128×128. Le début de chaque prompt est écrit pour eux : « pixel art on a 128×128
  grid, large clean pixels, flat colors, no gradients, no anti-aliasing ».
  - Perchance ne télécharge qu'en **JFIF** (un JPEG) : garder le fichier tel quel, sans le convertir ni
    le réenregistrer (chaque enregistrement en JPEG brouille un peu plus les pixels). Claude nettoie la
    compression. Si un autre site propose le PNG, le prendre.
  - Pour la vignette **36×36**, générer aussi un gros plan du visage du même personnage, en ajoutant à
    la fin du prompt : « Close-up portrait of the face, head only, same character. » Sur l'image en
    entier, la tête est trop grande pour tenir dans 36×36 sans être réduite.
  - Déposer les fichiers dans `docs/art/sources/` : `<id>_perchance.jfif` et
    `<id>_perchance_visage.jfif`. Claude les ramène à de vrais pixels (`tools/art/pixelise.py`, T35)
    avant la reprise.
  - Les conditions d'usage commercial de Perchance ne sont pas claires : à vérifier avant une sortie.
- **Ce que Claude ne peut pas rattraper** : une tête trop petite ou cachée, un personnage coupé, un fond
  trop chargé derrière la tête. Mieux vaut régénérer.
- Les styles communs (le début de chaque prompt) viennent de la bible (`docs/ART.md`, sections 1, 4 et
  7) : Batraciens vifs sur fond de marais sourd, Japon médiéval ; Oiseaux majestueux, plumage noir et
  blanc, acier gris clair, tissus rouges, sur fond de montagnes en clair-obscur. Selon la bible
  (proposition), les gros Oiseaux (coût 4 et plus) sont humanoïdes et tiennent leurs armes dans leurs
  mains ; les autres sont de vrais oiseaux, armes dans les serres.

| Peuple | Carte | Id | Coût | Att/Déf/PV |
|---|---|---|---|---|
| Batraciens | Grenouille Sentinelle | `grenouille_sentinelle` | 1 | 1/2/2 |
| Batraciens | Crapaud à Peau Toxique | `crapaud_a_peau_toxique` | 2 | 1/1/3 |
| Batraciens | Magicienne Rainette | `rainette_lanceuse` | 2 | 2/0/2 |
| Batraciens | Salamandre Gardien | `salamandre_gardienne` | 3 | 2/3/3 |
| Batraciens | Troubadour Batracien | `troubadour_batracien` | 3 | 1/1/2 |
| Batraciens | Axolotl Régénérant | `axolotl_regenerant` | 4 | 1/1/3 |
| Batraciens | Archer Dendrobate | `dendrobate` | 4 | 2/1/3 |
| Batraciens | Guérisseuse de la Couveuse | `pretresse_de_la_couveuse` | 4 | 0/2/3 |
| Batraciens | Hoplite Crapaud-Buffle | `crapaud_buffle` | 5 | 2/4/5 |
| Batraciens | Soldat Salamandre Ancestrale | `grande_salamandre_ancestrale` | 7 | 4/4/6 |
| Batraciens | Têtard (jeton) | `tetard` | – | 0/0/1 |
| Oiseaux | Crécerelle Éclaireuse | `crecerelle_eclaireuse` | 1 | 2/0/1 |
| Oiseaux | Pie-grièche Assassine | `pie_grieche_ecorcheuse` | 2 | 2/1/2 |
| Oiseaux | Buse Chasseresse | `buse_chasseresse` | 3 | 3/1/3 |
| Oiseaux | Chevalier Faucon Pèlerin | `faucon_pelerin` | 3 | 3/0/2 |
| Oiseaux | Grand Balbuzard Pêcheur | `balbuzard_pecheur` | 4 | 3/1/3 |
| Oiseaux | Chouette Tacticienne | `chouette_tacticienne` | 4 | 2/1/3 |
| Oiseaux | Saigneur Milan | `milan_depeceur` | 4 | 3/1/3 |
| Oiseaux | Hibou Grand-Duc | `hibou_grand_duc` | 5 | 4/2/4 |
| Oiseaux | Aigle Royal | `aigle_royal` | 7 | 5/2/6 |

---

## Batraciens

### Grenouille Sentinelle (`grenouille_sentinelle`)

La plus jouée (3 exemplaires) : une petite recrue qui monte la garde.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions rondes et trapues, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs. Personnage en entier, centré, le visage bien visible. Un royaume des marais dans le Japon médiéval, comme une estampe de samouraï. Fond de marécage verdâtre aux couleurs sourdes, avec des roches blanches et de la mousse, pour que les couleurs vives du personnage ressortent. Une jeune grenouille sentinelle à la peau vert feuille vif, parcourue d'épais tatouages turquoise, en armure légère de fantassin laquée de rouge, coiffée d'un jingasa (chapeau conique laqué). Elle monte la garde, une longue lance yari dressée, attentive et un peu nerveuse, les yeux grands ouverts. Derrière elle, une tour de guet en bois parmi les roseaux.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: round, stocky proportions, a big head (about a third of the image width), large expressive eyes. Full body, centered, the face clearly visible. A medieval Japanese swamp kingdom, like a samurai woodblock print. Muted greenish swamp background with white rocks and moss, so the character's vivid colors stand out. A young frog sentry with bright leaf-green skin and thick turquoise tattoo lines, wearing light red lacquered foot-soldier armor and a conical lacquered jingasa hat. Standing guard, holding a long yari spear upright, alert and a little nervous, eyes wide open. Behind, a wooden watchtower among the reeds.
```

### Crapaud à Peau Toxique (`crapaud_a_peau_toxique`)

Peau toxique : qui le frappe s'empoisonne.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions rondes et trapues, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs. Personnage en entier, centré, le visage bien visible. Un royaume des marais dans le Japon médiéval, comme une estampe de samouraï. Fond de marécage verdâtre aux couleurs sourdes, avec des roches blanches et de la mousse, pour que les couleurs vives du personnage ressortent. Un crapaud dodu et verruqueux, à la peau olive sombre couverte de taches d'avertissement orange et jaunes, un mucus toxique qui luit sur les verrues, d'épais tatouages violets. Bagarreur torse nu, une simple ceinture de corde et les poings bandés, bras croisés, sourire narquois, de petites bulles de poison vertes qui montent autour de lui. Derrière, une mare trouble aux bulles vertes.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: round, stocky proportions, a big head (about a third of the image width), large expressive eyes. Full body, centered, the face clearly visible. A medieval Japanese swamp kingdom, like a samurai woodblock print. Muted greenish swamp background with white rocks and moss, so the character's vivid colors stand out. A plump warty toad with dark olive skin covered in bright orange and yellow warning spots, toxic slime glistening on the warts, thick purple tattoo lines. A bare-chested brawler with a simple rope belt and bandaged fists, arms crossed, smug grin, small green poison bubbles rising around. Behind, a murky pool with green bubbles.
```

### Magicienne Rainette (`rainette_lanceuse`)

Portée 2 : elle frappe de loin, par la magie bleue de l'étang.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions rondes et trapues, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs. Personnage en entier, centré, le visage bien visible. Un royaume des marais dans le Japon médiéval, comme une estampe de samouraï. Fond de marécage verdâtre aux couleurs sourdes, avec des roches blanches et de la mousse, pour que les couleurs vives du personnage ressortent. Une rainette magicienne aux yeux rouges : peau vert vif, grands yeux rouges, flancs bleus et jaunes, élégants tatouages jaunes. Longue robe indigo aux manches amples, un bâton de bois surmonté d'un nénuphar à la lueur bleue ; elle lance un sort : une petite sphère d'eau bleue de l'étang flotte au-dessus de sa main ouverte. Derrière, des nénuphars sur une eau calme.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: round, stocky proportions, a big head (about a third of the image width), large expressive eyes. Full body, centered, the face clearly visible. A medieval Japanese swamp kingdom, like a samurai woodblock print. Muted greenish swamp background with white rocks and moss, so the character's vivid colors stand out. A red-eyed tree frog mage: bright green skin, big red eyes, blue and yellow flanks, elegant yellow tattoo lines. Long flowing indigo robes with wide sleeves, holding a wooden staff topped with a glowing blue water lily, casting a spell: a small orb of blue pond water floats above her open hand. Behind, lily pads on still water.
```

### Salamandre Gardien (`salamandre_gardienne`)

Contre-attaque : il riposte quand on le frappe.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions rondes et trapues, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs. Personnage en entier, centré, le visage bien visible. Un royaume des marais dans le Japon médiéval, comme une estampe de samouraï. Fond de marécage verdâtre aux couleurs sourdes, avec des roches blanches et de la mousse, pour que les couleurs vives du personnage ressortent. Un gardien trapu, une salamandre tachetée : peau noire luisante aux taches jaune vif, longue queue, épais tatouages jaunes. Lourde armure de samouraï laquée rouge et noir, laçages de soie orange, une naginata tenue en garde basse, prêt à riposter, calme et vigilant. Derrière, un pont de pierre sur le marais et une petite lanterne de pierre.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: round, stocky proportions, a big head (about a third of the image width), large expressive eyes. Full body, centered, the face clearly visible. A medieval Japanese swamp kingdom, like a samurai woodblock print. Muted greenish swamp background with white rocks and moss, so the character's vivid colors stand out. A sturdy fire salamander guard: glossy black skin with bright yellow spots, a long tail, thick yellow tattoo lines. Heavy red and black lacquered samurai armor with orange silk lacing, holding a naginata in a low defensive stance, ready to strike back, calm and watchful. Behind, a stone bridge over the swamp and a small stone lantern.
```

### Troubadour Batracien (`troubadour_batracien`)

Il engage une créature adverse par son chant, au prix d'1 PV.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions rondes et trapues, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs. Personnage en entier, centré, le visage bien visible. Un royaume des marais dans le Japon médiéval, comme une estampe de samouraï. Fond de marécage verdâtre aux couleurs sourdes, avec des roches blanches et de la mousse, pour que les couleurs vives du personnage ressortent. Un barde batracien vagabond, à la peau jaune soleil et aux épais tatouages orange, coiffé d'un large chapeau de paille (kasa), en cape de voyage rapiécée. Il joue du biwa (luth japonais) et chante un air envoûtant, les yeux mi-clos, un peu fatigué et pâle de l'effort ; des notes de musique lumineuses flottent dans l'air. Derrière, des lanternes de papier suspendues au-dessus du marais, au crépuscule.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: round, stocky proportions, a big head (about a third of the image width), large expressive eyes. Full body, centered, the face clearly visible. A medieval Japanese swamp kingdom, like a samurai woodblock print. Muted greenish swamp background with white rocks and moss, so the character's vivid colors stand out. A wandering frog bard with sunny yellow skin and thick orange tattoo lines, a wide straw kasa hat and a patched travel cloak. Playing a biwa lute and singing a haunting song, eyes half closed, a little tired and pale from the effort; glowing musical notes drift through the air. Behind, paper lanterns hanging over the swamp at dusk.
```

### Axolotl Régénérant (`axolotl_regenerant`)

Il récupère 1 PV à chaque fin de tour et peut revenir de la défausse.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions rondes et trapues, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs. Personnage en entier, centré, le visage bien visible. Un royaume des marais dans le Japon médiéval, comme une estampe de samouraï. Fond de marécage verdâtre aux couleurs sourdes, avec des roches blanches et de la mousse, pour que les couleurs vives du personnage ressortent. Un axolotl rose et doux, aux branchies rouges en plumeau, un large sourire et de petits yeux ronds, de fins tatouages turquoise. En kimono simple et léger, assis en tailleur dans l'eau peu profonde, il médite ; une douce lueur bleue de guérison enveloppe son corps et sa queue. Derrière, un étang sacré aux fleurs de lotus et un petit torii rouge.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: round, stocky proportions, a big head (about a third of the image width), large expressive eyes. Full body, centered, the face clearly visible. A medieval Japanese swamp kingdom, like a samurai woodblock print. Muted greenish swamp background with white rocks and moss, so the character's vivid colors stand out. A gentle pink axolotl with feathery red external gills, a wide smile and small round eyes, thin turquoise tattoo lines. Wearing a simple light kimono, sitting cross-legged in shallow water, meditating, a soft blue healing glow wrapping its body and tail. Behind, a sacred pond with lotus flowers and a small red torii.
```

### Archer Dendrobate (`dendrobate`)

Portée 2 et Peau toxique : des flèches empoisonnées.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions rondes et trapues, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs. Personnage en entier, centré, le visage bien visible. Un royaume des marais dans le Japon médiéval, comme une estampe de samouraï. Fond de marécage verdâtre aux couleurs sourdes, avec des roches blanches et de la mousse, pour que les couleurs vives du personnage ressortent. Un archer dendrobate : peau bleu cobalt vif tachetée de noir, épais tatouages noirs. Vêtu en archer de kyūdō : haut blanc (keikogi), l'épaule gauche dénudée, hakama sombre plissé ; il bande un grand arc yumi asymétrique, la pointe de la flèche luisante de poison vert, concentré, un œil plissé. Derrière, de hauts roseaux dans la brume.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: round, stocky proportions, a big head (about a third of the image width), large expressive eyes. Full body, centered, the face clearly visible. A medieval Japanese swamp kingdom, like a samurai woodblock print. Muted greenish swamp background with white rocks and moss, so the character's vivid colors stand out. A poison dart frog archer: vivid cobalt-blue skin with black spots, thick black tattoo lines. Dressed as a kyudo archer: white keikogi top with the left shoulder bared, dark pleated hakama, drawing a tall asymmetric yumi bow, the arrowhead glistening with green poison, focused, one eye narrowed. Behind, tall reeds in the mist.
```

### Guérisseuse de la Couveuse (`pretresse_de_la_couveuse`)

Elle soigne 3 PV ; la Couveuse abrite les œufs, au fond de l'étang sacré.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions rondes et trapues, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs. Personnage en entier, centré, le visage bien visible. Un royaume des marais dans le Japon médiéval, comme une estampe de samouraï. Fond de marécage verdâtre aux couleurs sourdes, avec des roches blanches et de la mousse, pour que les couleurs vives du personnage ressortent. Une grenouille prêtresse, guérisseuse de la Couveuse : peau jaune pâle et douce, épais tatouages turquoise, un sourire chaleureux. Longs tissus fins blancs et bleu pâle qui laissent les bras nus, un collier de grosses perles de moine en bois, un long bâton nyoibō au bout duquel luit un nénuphar bleu, une main levée pour une bénédiction qui soigne. Derrière, des grappes d'œufs de grenouille lumineux dans les profondeurs sombres de l'étang sacré.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: round, stocky proportions, a big head (about a third of the image width), large expressive eyes. Full body, centered, the face clearly visible. A medieval Japanese swamp kingdom, like a samurai woodblock print. Muted greenish swamp background with white rocks and moss, so the character's vivid colors stand out. A kind frog priestess, healer of the Hatchery: soft pale yellow skin, thick turquoise tattoo lines, a warm gentle smile. Long thin white and pale-blue robes that leave the arms bare, a necklace of large wooden monk prayer beads, a long nyoibo staff with a glowing blue water lily at its tip, one hand raised in a healing blessing. Behind, clusters of glowing frog eggs in the dark depths of the sacred pond.
```

### Hoplite Crapaud-Buffle (`crapaud_buffle`)

On doit l'attaquer en priorité : un mur qui nargue l'ennemi.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions rondes et trapues, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs. Personnage en entier, centré, le visage bien visible. Un royaume des marais dans le Japon médiéval, comme une estampe de samouraï. Fond de marécage verdâtre aux couleurs sourdes, avec des roches blanches et de la mousse, pour que les couleurs vives du personnage ressortent. Un énorme fantassin lourd, un crapaud-buffle : corps massif, peau brun-olive très verruqueuse, d'énormes glandes parotoïdes derrière les yeux, des crêtes osseuses au-dessus des yeux, d'épais tatouages rouges. Lourde armure de samouraï de laque noire, larges épaulières, laçages de soie rouge, campé comme un mur, une grosse massue de fer (kanabō) sur les épaules ; il nargue l'ennemi, sourire de défi, menton levé. Derrière, la porte en bois d'une forteresse du marais.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: round, stocky proportions, a big head (about a third of the image width), large expressive eyes. Full body, centered, the face clearly visible. A medieval Japanese swamp kingdom, like a samurai woodblock print. Muted greenish swamp background with white rocks and moss, so the character's vivid colors stand out. A huge cane toad heavy infantryman: massive body, very warty brown-olive skin, enormous parotoid glands behind the eyes, bony ridges over the eyes, thick red tattoo lines. Heavy black lacquered samurai armor with wide shoulder plates and red silk lacing, planted firmly like a wall, a big iron kanabo club resting across the shoulders, taunting the enemy with a defiant grin and a raised chin. Behind, the wooden gate of a swamp fortress.
```

### Soldat Salamandre Ancestrale (`grande_salamandre_ancestrale`)

La plus chère (7) : tant qu'il est en jeu, les autres Batraciens ont +0/+1.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions rondes et trapues, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs. Personnage en entier, centré, le visage bien visible. Un royaume des marais dans le Japon médiéval, comme une estampe de samouraï. Fond de marécage verdâtre aux couleurs sourdes, avec des roches blanches et de la mousse, pour que les couleurs vives du personnage ressortent. Un guerrier ancestral, une salamandre géante du Japon : immense, tête large et plate, petits yeux sages, peau brune marbrée et ridée, épais tatouages dorés comme d'anciennes runes. Vieille armure de samouraï ouvragée, couverte de mousse, un long sabre nodachi planté pointe en bas devant lui, les deux mains sur le pommeau, une aura calme et protectrice de douce lumière bleue. Derrière, un sanctuaire ancien couvert de mousse sous un arbre géant.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: round, stocky proportions, a big head (about a third of the image width), large expressive eyes. Full body, centered, the face clearly visible. A medieval Japanese swamp kingdom, like a samurai woodblock print. Muted greenish swamp background with white rocks and moss, so the character's vivid colors stand out. An ancient Japanese giant salamander warrior: huge, wide flat head, small wise eyes, wrinkled mottled brown skin, thick gold tattoo lines like old runes. Old ornate samurai armor covered in moss, a long nodachi sword planted point-down in front, both hands on the pommel, a calm protective aura of soft blue light. Behind, an ancient moss-covered shrine under a giant tree.
```

### Têtard (`tetard`)

Le jeton 0/0 (1 PV) : un bébé batracien, faible et inoffensif.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions rondes et trapues, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs. Personnage en entier, centré, le visage bien visible. Un royaume des marais dans le Japon médiéval, comme une estampe de samouraï. Fond de marécage verdâtre aux couleurs sourdes, avec des roches blanches et de la mousse, pour que les couleurs vives du personnage ressortent. Un minuscule têtard tout mignon : corps rond olive sombre qui n'est presque qu'une tête, d'énormes yeux brillants, une petite queue qui frétille, un fin trait de tatouage turquoise sur la tête. Il nage joyeusement dans une eau claire et peu profonde, entouré de petites bulles. Derrière, une grappe d'œufs de grenouille et un nénuphar.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: round, stocky proportions, a big head (about a third of the image width), large expressive eyes. Full body, centered, the face clearly visible. A medieval Japanese swamp kingdom, like a samurai woodblock print. Muted greenish swamp background with white rocks and moss, so the character's vivid colors stand out. A tiny cute tadpole: a round dark olive body that is almost all head, huge shiny eyes, a small wiggly tail, a thin turquoise tattoo line on the head. Swimming happily in clear shallow water, small bubbles around. Behind, a cluster of frog eggs and a lily pad.
```

---

## Oiseaux

### Crécerelle Éclaireuse (`crecerelle_eclaireuse`)

La moins chère (1) : une éclaireuse rapide et fragile.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions compactes, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs, formes anguleuses et pointues. Personnage en entier, centré, le visage bien visible. Style majestueux, presque divin : plumage noir et blanc, armure finement ciselée d'acier gris clair, tissus rouges drapés sur l'armure, bec et serres dorés. Fond de pics montagneux escarpés, en clair-obscur marqué. Une petite crécerelle éclaireuse, un vrai oiseau, pas un humanoïde : un casque léger d'acier, un foulard rouge qui flotte au vent. Perchée sur un éperon rocheux, la tête tournée, l'œil perçant qui scrute l'horizon, une courte dague dans les serres. Derrière, des pics déchiquetés et une vallée profonde.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: compact proportions, a big head (about a third of the image width), large expressive eyes, sharp angular shapes. Full body, centered, the face clearly visible. Majestic, almost divine style: black and white plumage, finely chiseled light grey steel armor, red cloth draped over the armor, golden beak and talons. Background of steep rocky mountain peaks in strong chiaroscuro. A small kestrel scout, a real bird, not humanoid: a light steel helmet, a red scarf fluttering in the wind. Perched on a rocky outcrop, head turned, sharp eyes scanning the horizon, a short dagger held in its talons. Behind, jagged peaks and a deep valley.
```

### Pie-grièche Assassine (`pie_grieche_ecorcheuse`)

Quand elle tue au combat, on pioche : une tueuse froide. La violence se suggère.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions compactes, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs, formes anguleuses et pointues. Personnage en entier, centré, le visage bien visible. Style majestueux, presque divin : plumage noir et blanc, armure finement ciselée d'acier gris clair, tissus rouges drapés sur l'armure, bec et serres dorés. Fond de pics montagneux escarpés, en clair-obscur marqué. Une pie-grièche assassine, un vrai oiseau, pas un humanoïde : plumage noir, blanc et gris, le masque noir naturel de la pie-grièche sur les yeux, une capuche rouge, une fine lame courbe dans les serres. Perchée sur une branche épineuse, ramassée, prête à frapper, le regard froid et calculateur. Une petite plume piquée sur une épine suggère ses victimes. Derrière, des falaises sombres sous une lune pâle.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: compact proportions, a big head (about a third of the image width), large expressive eyes, sharp angular shapes. Full body, centered, the face clearly visible. Majestic, almost divine style: black and white plumage, finely chiseled light grey steel armor, red cloth draped over the armor, golden beak and talons. Background of steep rocky mountain peaks in strong chiaroscuro. A shrike assassin, a real bird, not humanoid: black, white and grey plumage, the shrike's natural black mask across the eyes, a red hood, a thin curved blade held in its talons. Perched on a thorny branch, crouched and ready to strike, cold calculating eyes. A single small feather pinned on a thorn hints at its victims. Behind, dark cliffs under a pale moon.
```

### Buse Chasseresse (`buse_chasseresse`)

Une chasseuse solide, sans effet : la lisibilité avant tout.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions compactes, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs, formes anguleuses et pointues. Personnage en entier, centré, le visage bien visible. Style majestueux, presque divin : plumage noir et blanc, armure finement ciselée d'acier gris clair, tissus rouges drapés sur l'armure, bec et serres dorés. Fond de pics montagneux escarpés, en clair-obscur marqué. Une buse chasseresse, un vrai oiseau, pas un humanoïde : larges ailes arrondies à demi ouvertes, un plastron d'acier léger barré d'une écharpe rouge, une courte lance de chasse dans les serres. Debout sur une corniche rocheuse, penchée en avant, le regard perçant fixé sur une proie en contrebas. Derrière, des pentes montagneuses abruptes.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: compact proportions, a big head (about a third of the image width), large expressive eyes, sharp angular shapes. Full body, centered, the face clearly visible. Majestic, almost divine style: black and white plumage, finely chiseled light grey steel armor, red cloth draped over the armor, golden beak and talons. Background of steep rocky mountain peaks in strong chiaroscuro. A buzzard huntress, a real bird, not humanoid: broad rounded wings half spread, a light steel breastplate crossed by a red sash, a short hunting spear held in its talons. Standing on a rocky ledge, leaning forward, piercing gaze fixed on prey below. Behind, steep mountain slopes.
```

### Chevalier Faucon Pèlerin (`faucon_pelerin`)

Piqué : +2 en Attaque s'il change de ligne avant d'attaquer. Il est sur le point de piquer.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions compactes, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs, formes anguleuses et pointues. Personnage en entier, centré, le visage bien visible. Style majestueux, presque divin : plumage noir et blanc, armure finement ciselée d'acier gris clair, tissus rouges drapés sur l'armure, bec et serres dorés. Fond de pics montagneux escarpés, en clair-obscur marqué. Un chevalier faucon pèlerin, un vrai oiseau, pas un humanoïde : la « moustache » noire sous l'œil, des joues blanches, la poitrine blanche rayée, des ailes pointues, un heaume de chevalier en acier à plumet rouge, une petite lance dans les serres. Perché tout au bord d'un pic, ailes à demi ouvertes, penché en avant, prêt à piquer. Derrière, un vide vertigineux et des sommets en contrebas.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: compact proportions, a big head (about a third of the image width), large expressive eyes, sharp angular shapes. Full body, centered, the face clearly visible. Majestic, almost divine style: black and white plumage, finely chiseled light grey steel armor, red cloth draped over the armor, golden beak and talons. Background of steep rocky mountain peaks in strong chiaroscuro. A peregrine falcon knight, a real bird, not humanoid: a black moustache stripe under the eye, white cheeks, a barred white chest, pointed wings, a steel knight's helmet with a red plume, a small lance held in its talons. Perched on the very edge of a peak, wings half open, leaning forward, about to dive. Behind, a vertiginous drop and peaks far below.
```

### Grand Balbuzard Pêcheur (`balbuzard_pecheur`)

+2 en Attaque sur le Marécage : le pêcheur qui chasse dans le marais.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions compactes, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs, formes anguleuses et pointues. Personnage en entier, centré, le visage bien visible. Style majestueux, presque divin : plumage noir et blanc, armure finement ciselée d'acier gris clair, tissus rouges drapés sur l'armure, bec et serres dorés. Fond de pics montagneux escarpés, en clair-obscur marqué. Un grand balbuzard guerrier, humanoïde, debout sur deux pattes : poitrine et tête blanches, un bandeau sombre à travers l'œil, un long harpon barbelé tenu à deux mains. Debout sur un rocher au-dessus d'une eau sombre, prêt à frapper une proie dans le marais, le regard sûr du chasseur. Derrière, un lac de montagne au pied de falaises abruptes.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: compact proportions, a big head (about a third of the image width), large expressive eyes, sharp angular shapes. Full body, centered, the face clearly visible. Majestic, almost divine style: black and white plumage, finely chiseled light grey steel armor, red cloth draped over the armor, golden beak and talons. Background of steep rocky mountain peaks in strong chiaroscuro. A great osprey warrior, humanoid, standing on two legs: white chest and head, a dark stripe through the eye, holding a long barbed harpoon in both hands. Standing on a rock above dark water, ready to strike at prey in the marsh, a confident hunter's gaze. Behind, a mountain lake at the foot of steep cliffs.
```

### Chouette Tacticienne (`chouette_tacticienne`)

Portée 2 ; elle change de ligne une créature adverse : une stratège.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions compactes, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs, formes anguleuses et pointues. Personnage en entier, centré, le visage bien visible. Style majestueux, presque divin : plumage noir et blanc, armure finement ciselée d'acier gris clair, tissus rouges drapés sur l'armure, bec et serres dorés. Fond de pics montagneux escarpés, en clair-obscur marqué. Une chouette effraie tacticienne, humanoïde : visage blanc en forme de cœur, une longue cape rouge sur des épaulières d'acier léger ; elle tient une carte de bataille déroulée d'une main et pointe devant elle un fin bâton de commandement de l'autre, calme et calculatrice. Derrière, une table de guerre sur une terrasse de montagne qui domine la vallée.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: compact proportions, a big head (about a third of the image width), large expressive eyes, sharp angular shapes. Full body, centered, the face clearly visible. Majestic, almost divine style: black and white plumage, finely chiseled light grey steel armor, red cloth draped over the armor, golden beak and talons. Background of steep rocky mountain peaks in strong chiaroscuro. A barn owl tactician, humanoid: a white heart-shaped face, a long red cloak over light steel pauldrons, holding an unrolled battle map in one hand and pointing ahead with a slim command baton in the other, calm and calculating. Behind, a war table on a mountain terrace overlooking the valley.
```

### Saigneur Milan (`milan_depeceur`)

Serres coupantes : ses coups font saigner. Des taches de sang, jamais d'effusion.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions compactes, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs, formes anguleuses et pointues. Personnage en entier, centré, le visage bien visible. Style majestueux, presque divin : plumage noir et blanc, armure finement ciselée d'acier gris clair, tissus rouges drapés sur l'armure, bec et serres dorés. Fond de pics montagneux escarpés, en clair-obscur marqué. Un milan noir seigneur de guerre, humanoïde : queue fourchue, un demi-masque d'acier sur le bec, une cape rouge en lambeaux, de longues lames d'acier courbes comme des griffes aux deux mains, quelques petites taches de sang sur les lames, sans effusion. Posture menaçante, lames croisées, yeux étroits et cruels. Derrière, des pics déchiquetés sous un ciel rouge sang.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: compact proportions, a big head (about a third of the image width), large expressive eyes, sharp angular shapes. Full body, centered, the face clearly visible. Majestic, almost divine style: black and white plumage, finely chiseled light grey steel armor, red cloth draped over the armor, golden beak and talons. Background of steep rocky mountain peaks in strong chiaroscuro. A black kite warlord, humanoid: a forked tail, a steel half-mask over the beak, a tattered red cloak, long curved steel claw-blades on both hands, a few small blood stains on the blades, no gore. Menacing stance, blades crossed, cruel narrow eyes. Behind, jagged peaks under a blood-red sky.
```

### Hibou Grand-Duc (`hibou_grand_duc`)

4/2/4 et portée 2 : un archer massif. À distinguer de Bubos, le commandant, lui aussi grand-duc.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions compactes, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs, formes anguleuses et pointues. Personnage en entier, centré, le visage bien visible. Style majestueux, presque divin : plumage noir et blanc, armure finement ciselée d'acier gris clair, tissus rouges drapés sur l'armure, bec et serres dorés. Fond de pics montagneux escarpés, en clair-obscur marqué. Un grand hibou grand-duc guerrier, humanoïde et massif : hautes aigrettes de plumes, d'énormes yeux orange ardent, lourde armure d'acier et cape rouge ; il bande un grand arc long. Debout sur un rocher sous la lune, imposant et silencieux. Derrière, des sommets sous la pleine lune.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: compact proportions, a big head (about a third of the image width), large expressive eyes, sharp angular shapes. Full body, centered, the face clearly visible. Majestic, almost divine style: black and white plumage, finely chiseled light grey steel armor, red cloth draped over the armor, golden beak and talons. Background of steep rocky mountain peaks in strong chiaroscuro. A great eagle-owl warrior, humanoid and massive: tall feather ear tufts, huge fiery orange eyes, heavy steel armor and a red cloak, drawing a great longbow. Standing on a moonlit crag, imposing and silent. Behind, peaks under a full moon.
```

### Aigle Royal (`aigle_royal`)

La plus chère (7) : le roi. Quand il tue au combat, il se dégage.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions compactes, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs, formes anguleuses et pointues. Personnage en entier, centré, le visage bien visible. Style majestueux, presque divin : plumage noir et blanc, armure finement ciselée d'acier gris clair, tissus rouges drapés sur l'armure, bec et serres dorés. Fond de pics montagneux escarpés, en clair-obscur marqué. Un aigle royal, roi des oiseaux, humanoïde, majestueux et divin : armure d'acier ciselée d'or, un casque en forme de couronne, une longue cape royale rouge, les ailes grandes ouvertes dans le dos, une longue lance à la main. Debout sur le plus haut sommet, fier et souverain, le soleil qui jaillit derrière lui. Derrière, une mer de sommets.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: compact proportions, a big head (about a third of the image width), large expressive eyes, sharp angular shapes. Full body, centered, the face clearly visible. Majestic, almost divine style: black and white plumage, finely chiseled light grey steel armor, red cloth draped over the armor, golden beak and talons. Background of steep rocky mountain peaks in strong chiaroscuro. A royal eagle king, humanoid, majestic and divine: steel armor chiseled with gold, a crown-shaped helmet, a long red royal cape, wings spread wide behind, holding a long spear in one hand. Standing on the highest summit, proud and commanding, sunlight bursting from behind. Behind, a sea of peaks.
```
