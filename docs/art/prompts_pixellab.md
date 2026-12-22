# Prompts PixelLab

Les prompts du POC, à générer sur PixelLab comme Torita (T27), ou sur un générateur gratuit comme
Perchance : les 20 créatures, les 10 sorts et artéfacts (T32), les 3 commandants à refaire (Litoria,
Eprex, Bubos ; Torita est fait) et l'Oracle. Chaque prompt est complet : on le copie tel quel. La
version anglaise est celle à coller ; la française dit la même chose.

## Mode d'emploi

- **Taille : 128×128**, à régler dans PixelLab. Claude y découpe, sans rien réduire, l'illustration
  **112×96** (la carte zoomée, **120×168**) et la vignette **36×36** (la mini-carte, **40×56**). Pour une
  créature, il faut donc un personnage en entier, centré, avec une grosse tête (environ un tiers de la
  largeur de l'image) : c'est elle qui remplit la vignette.
- **Les sorts et les artéfacts** : pas de personnage en entier (au plus une partie d'une créature, une
  serre, des pattes, ou une silhouette lointaine), mais un objet ou une petite scène qui dit l'effet de
  la carte. Le sujet, en grand au milieu de l'image, doit se lire dans la vignette 36×36 recadrée au
  centre, et ne pas toucher le bas de l'image : la carte zoomée d'un artéfact dont le type tient sur deux
  lignes rogne l'illustration de 4 pixels par le bas. Claude les dessine aussi de son côté (T33) : Gabriel
  comparera.
- **Les commandants et l'Oracle** : en scène, de trois quarts, en légère contre-plongée pour les chefs,
  une pose dynamique qui dit leur caractère, jamais raides ni de face (`docs/ART.md`, section 1, « Le
  cadrage des commandants » et « Les personnages »). Claude tire de l'image d'un commandant trois
  images, comme pour Torita : l'illustration en scène 112×96, le portrait 64×64 en buste et détouré (le
  personnage doit se détacher nettement du fond, en valeur), et la vignette 36×36 sur le visage.
- **Une image de référence** : si PixelLab permet de donner une image de style, lui donner Torita
  (`docs/art/sources/torita_pixellab.png`), pour que toutes les cartes se ressemblent ; pour les
  commandants, c'est le modèle à suivre.
- **Choisir une variante**, puis déposer le PNG exporté (et, si possible, la planche des variantes)
  dans `docs/art/sources/`, nommé d'après l'id de la carte : `grenouille_sentinelle_pixellab.png`,
  `pretresse_du_grand_etang_pixellab.png` (l'id du commandant, dans `data/commanders.csv`) ; l'Oracle,
  qui n'est pas une carte : `crapaud_oracle_pixellab.png`. Claude fait la reprise (`tools/art/README.md`,
  « Reprendre une image générée »).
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
    Un sort ou un artéfact n'a pas de visage : pas de gros plan, sa vignette se recadre au centre.
  - Déposer les fichiers dans `docs/art/sources/` : `<id>_perchance.jfif` et
    `<id>_perchance_visage.jfif`. Claude les ramène à de vrais pixels (`tools/art/pixelise.py`, T35)
    avant la reprise.
  - Les conditions d'usage commercial de Perchance ne sont pas claires : à vérifier avant une sortie.
- **Ce que Claude ne peut pas rattraper** : une tête trop petite ou cachée, un personnage coupé, un fond
  trop chargé derrière la tête ; pour un sort ou un artéfact, un sujet trop petit, décentré ou noyé dans
  le fond, du texte ou des lettres dans l'image. Mieux vaut régénérer.
- **La longueur** : les prompts des sorts et des artéfacts font environ 1 000 caractères, ceux des
  commandants et de l'Oracle environ 1 300 (ceux des créatures, 800). Si PixelLab en refuse ou en coupe
  un, retirer d'abord la dernière phrase (« Derrière… »), puis les détails de tenue, jamais le style
  commun du début.
- Les styles communs (le début de chaque prompt) viennent de la bible (`docs/ART.md`, sections 1, 4 et
  7) : Batraciens vifs sur fond de marais sourd, Japon médiéval ; Oiseaux majestueux, acier gris clair,
  tissus rouges, plumage noir et blanc et fond de montagnes en clair-obscur pour les gros, plumage de
  leur espèce et scène propre à chacun pour les petits (coût 1 à 3). Selon la bible
  (proposition), les gros Oiseaux (coût 4 et plus) sont humanoïdes et tiennent leurs armes dans leurs
  mains ; les autres sont de vrais oiseaux, armes dans les serres. Les sorts et les artéfacts ajoutent
  au style commun une consigne pour la vignette ; les commandants et l'Oracle, celle du cadrage.

| Peuple | Genre | Carte | Id | Coût | Att/Déf/PV |
|---|---|---|---|---|---|
| Batraciens | Créature | Grenouille Sentinelle | `grenouille_sentinelle` | 1 | 1/2/2 |
| Batraciens | Créature | Crapaud à Peau Toxique | `crapaud_a_peau_toxique` | 2 | 1/1/3 |
| Batraciens | Créature | Magicienne Rainette | `rainette_lanceuse` | 2 | 2/0/2 |
| Batraciens | Créature | Salamandre Gardien | `salamandre_gardienne` | 3 | 2/3/3 |
| Batraciens | Créature | Troubadour Batracien | `troubadour_batracien` | 3 | 1/1/2 |
| Batraciens | Créature | Axolotl Régénérant | `axolotl_regenerant` | 4 | 1/1/3 |
| Batraciens | Créature | Archer Dendrobate | `dendrobate` | 4 | 2/1/3 |
| Batraciens | Créature | Guérisseuse de la Couveuse | `pretresse_de_la_couveuse` | 4 | 0/2/3 |
| Batraciens | Créature | Hoplite Crapaud-Buffle | `crapaud_buffle` | 5 | 2/4/5 |
| Batraciens | Créature | Soldat Salamandre Ancestrale | `grande_salamandre_ancestrale` | 7 | 4/4/6 |
| Batraciens | Jeton | Têtard (jeton) | `tetard` | – | 0/0/1 |
| Batraciens | Artéfact biologique | Grappe d'Œufs du Grand-Étang | `grappe_d_oeufs_du_grand_etang` | 4 | –/1/4 |
| Batraciens | Artéfact technologique | Palissade de Roseaux | `palissade_de_roseaux` | 2 | –/2/3 |
| Batraciens | Sort normal | Brume du Marais | `brume_du_marais` | 2 | – |
| Batraciens | Sort rapide | Repli dans le Grand-Étang | `repli_dans_le_grand_etang` | 1 | – |
| Batraciens | Sort normal | Éclosion | `eclosion` | 3 | – |
| Batraciens | Commandant | Litoria, Prêtresse du Grand-Étang | `pretresse_du_grand_etang` | – | – |
| Batraciens | Personnage | L'Oracle (le crapaud oracle) | – | – | – |
| Oiseaux | Créature | Crécerelle Éclaireuse | `crecerelle_eclaireuse` | 1 | 2/0/1 |
| Oiseaux | Créature | Pie-grièche Assassine | `pie_grieche_ecorcheuse` | 2 | 2/1/2 |
| Oiseaux | Créature | Buse Chasseresse | `buse_chasseresse` | 3 | 3/1/3 |
| Oiseaux | Créature | Chevalier Faucon Pèlerin | `faucon_pelerin` | 3 | 3/0/2 |
| Oiseaux | Créature | Grand Balbuzard Pêcheur | `balbuzard_pecheur` | 4 | 3/1/3 |
| Oiseaux | Créature | Chouette Tacticienne | `chouette_tacticienne` | 4 | 2/1/3 |
| Oiseaux | Créature | Saigneur Milan | `milan_depeceur` | 4 | 3/1/3 |
| Oiseaux | Créature | Hibou Grand-Duc | `hibou_grand_duc` | 5 | 4/2/4 |
| Oiseaux | Créature | Aigle Royal | `aigle_royal` | 7 | 5/2/6 |
| Oiseaux | Artéfact technologique | Nid de Guet | `nid_de_guet` | 2 | –/1/3 |
| Oiseaux | Artéfact religieux | Autel des Serres Lacérantes | `autel_des_serres_lacerantes` | 3 | –/1/4 |
| Oiseaux | Sort rapide | Cri de Chasse | `cri_de_chasse` | 1 | – |
| Oiseaux | Sort normal | Serres Lacérantes | `serres_lacerantes` | 3 | – |
| Oiseaux | Sort normal | Curée | `curee` | 4 | – |
| Oiseaux | Commandant | Eprex, Seigneur des Serres | `seigneur_des_serres` | – | – |
| Oiseaux | Commandant | Bubos, Grand-Duc Stratège | `grand_duc_stratege` | – | – |

---

## Batraciens

### Grenouille Sentinelle (`grenouille_sentinelle`)

La plus jouée (3 exemplaires) : une petite recrue qui monte la garde ; quand elle tombe, elle donne
l'alerte (on pioche une carte).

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

Portée 2 : elle frappe de loin, par la magie bleue de l'étang ; en s'engageant, elle inflige 1 dégât
à une créature.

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

La plus chère (7) : tant qu'il est en jeu, les autres Batraciens ont +1/0.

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

Les quatre petits Oiseaux (coût 1 à 3) gardent le plumage naturel de leur espèce, et chacun a sa
silhouette, sa pose, sa scène et sa lumière : on les distingue d'un coup d'œil (décidé par Gabriel le
21 décembre, ils se ressemblaient trop). L'acier et le tissu rouge restent la marque de leur peuple. Les
gros Oiseaux (coût 4 et plus) gardent le plumage noir et blanc.

### Crécerelle Éclaireuse (`crecerelle_eclaireuse`)

La moins chère (1) : une éclaireuse rapide et fragile, qui repère la faille (en s'engageant, une
créature adverse a −1 de Défense jusqu'à la fin du tour). La seule en vol, minuscule dans un ciel
clair d'aube.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions compactes, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs, formes anguleuses et pointues. Personnage en entier, centré, le visage bien visible. Style majestueux, presque divin : le plumage naturel de son espèce, quelques pièces d'armure d'acier gris clair finement ciselé et un tissu rouge, la marque de son peuple, des serres dorées. Une petite crécerelle éclaireuse, un vrai oiseau, pas un humanoïde, minuscule et légère : le dos roux tacheté de noir, la tête gris bleuté, la queue grise barrée de noir au bout, une fine moustache noire sous l'œil. Juste un petit casque d'acier et un long ruban rouge qui flotte derrière elle. En vol stationnaire : ailes grandes ouvertes qui battent, queue en éventail, la tête immobile tournée vers le bas, l'œil perçant qui scrute la vallée. Seule dans un grand ciel clair d'aube, rose et doré, quelques nuages ; tout en bas, la vallée et les crêtes, minuscules.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: compact proportions, a big head (about a third of the image width), large expressive eyes, sharp angular shapes. Full body, centered, the face clearly visible. Majestic, almost divine style: the natural plumage of its species, a few pieces of finely chiseled light grey steel armor and a red cloth, the mark of its people, golden talons. A small kestrel scout, a real bird, not humanoid, tiny and light: a rufous back speckled with black, a blue-grey head, a grey tail with a black band at the tip, a thin black moustache stripe under the eye. Only a small steel helmet and a long red ribbon streaming behind it. Hovering in mid-air: wings spread wide and beating, tail fanned, head perfectly still and turned down, sharp eyes scanning the valley. Alone in a wide clear dawn sky, pink and gold, a few clouds; far below, the tiny valley and ridges.
```

### Pie-grièche Assassine (`pie_grieche_ecorcheuse`)

Quand elle tue au combat, on pioche : une tueuse froide. La violence se suggère. La seule de nuit, tapie dans les épines.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions compactes, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs, formes anguleuses et pointues. Personnage en entier, centré, le visage bien visible. Style majestueux, presque divin : le plumage naturel de son espèce, quelques pièces d'armure d'acier gris clair finement ciselé et un tissu rouge, la marque de son peuple, des serres dorées. Une pie-grièche assassine, un vrai oiseau, pas un humanoïde, petite et ramassée : la tête et la nuque gris cendré, un épais masque noir de bandit sur les yeux, le dos roux, la gorge blanche, la poitrine rose pâle, le bec crochu. Une cape rouge à capuche, une fine lame courbe dans les serres. La nuit, tapie au cœur d'un buisson d'épines noires, prête à bondir, le regard froid. Quelques petites plumes piquées sur les longues épines, son garde-manger, suggèrent ses victimes. Clair de lune bleu, ombres profondes, une lune pâle derrière les branches.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: compact proportions, a big head (about a third of the image width), large expressive eyes, sharp angular shapes. Full body, centered, the face clearly visible. Majestic, almost divine style: the natural plumage of its species, a few pieces of finely chiseled light grey steel armor and a red cloth, the mark of its people, golden talons. A shrike assassin, a real bird, not humanoid, small and compact: an ash-grey head and nape, a thick black bandit mask across the eyes, a rufous back, a white throat, a pale pink breast, a hooked beak. A hooded red cloak, a thin curved blade held in its talons. At night, crouched deep inside a black thorn bush, ready to pounce, cold eyes. A few small feathers pinned on the long thorns, its larder, hint at its victims. Blue moonlight, deep shadows, a pale moon behind the branches.
```

### Buse Chasseresse (`buse_chasseresse`)

Une chasseuse solide qui achève les blessés (1 dégât de plus aux créatures déjà blessées). La plus
trapue, à l'orée d'une forêt, en lumière chaude.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions compactes, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs, formes anguleuses et pointues. Personnage en entier, centré, le visage bien visible. Style majestueux, presque divin : le plumage naturel de son espèce, quelques pièces d'armure d'acier gris clair finement ciselé et un tissu rouge, la marque de son peuple, des serres dorées. Une buse chasseresse, un vrai oiseau, pas un humanoïde, trapue et lourde, la plus massive des petits oiseaux : un plumage brun chaud moucheté, une large bande crème en croissant sur la poitrine, la tête ronde, les yeux sombres et patients. Un plastron d'acier léger barré d'une écharpe rouge, une courte lance de chasse dans une serre, un filet roulé sur le dos. Posée bien d'aplomb sur une vieille souche, à l'orée d'une forêt de pins au pied des montagnes, elle guette la lisière, immobile et patiente. Lumière chaude et dorée de fin d'après-midi, feuilles d'automne au sol.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: compact proportions, a big head (about a third of the image width), large expressive eyes, sharp angular shapes. Full body, centered, the face clearly visible. Majestic, almost divine style: the natural plumage of its species, a few pieces of finely chiseled light grey steel armor and a red cloth, the mark of its people, golden talons. A buzzard huntress, a real bird, not humanoid, stocky and heavy, the bulkiest of the small birds: warm brown mottled plumage, a broad cream crescent band across the chest, a round head, dark patient eyes. A light steel breastplate crossed by a red sash, a short hunting spear in one talon, a rolled net on its back. Standing firmly on an old tree stump at the edge of a pine forest at the foot of the mountains, watching the forest edge, still and patient. Warm golden late-afternoon light, autumn leaves on the ground.
```

### Chevalier Faucon Pèlerin (`faucon_pelerin`)

Piqué : +2 en Attaque s'il change de ligne avant d'attaquer. Le seul en plein piqué, en diagonale à travers les nuages.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions compactes, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs, formes anguleuses et pointues. Personnage en entier, centré, le visage bien visible. Style majestueux, presque divin : le plumage naturel de son espèce, quelques pièces d'armure d'acier gris clair finement ciselé et un tissu rouge, la marque de son peuple, des serres dorées. Un chevalier faucon pèlerin, un vrai oiseau, pas un humanoïde, fin et fuselé : le dos et les ailes gris ardoise bleuté, la tête noire comme un capuchon, une épaisse moustache noire sous l'œil, les joues blanches, la poitrine crème finement rayée de noir, les pattes jaunes. Un heaume de chevalier en acier à plumet rouge, une petite lance de joute tenue en avant dans les serres, un fanion rouge qui claque. En plein piqué, la tête la première, ailes repliées contre le corps comme une flèche, en diagonale du haut à droite vers le bas à gauche, à travers une trouée de nuages ; des traînées de vent le long des ailes. Ciel bleu vif, grands nuages blancs, des sommets tout en bas.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: compact proportions, a big head (about a third of the image width), large expressive eyes, sharp angular shapes. Full body, centered, the face clearly visible. Majestic, almost divine style: the natural plumage of its species, a few pieces of finely chiseled light grey steel armor and a red cloth, the mark of its people, golden talons. A peregrine falcon knight, a real bird, not humanoid, slender and streamlined: slate blue-grey back and wings, a black hood-like head, a thick black moustache stripe under the eye, white cheeks, a cream chest finely barred with black, yellow feet. A steel knight's helmet with a red plume, a small jousting lance held forward in its talons, a red pennant snapping. In a full stoop, head first, wings folded tight against the body like an arrow, diagonally from top right to bottom left, through a gap in the clouds; wind streaks along the wings. Bright blue sky, big white clouds, peaks far below.
```

### Grand Balbuzard Pêcheur (`balbuzard_pecheur`)

+1 en Attaque sur le Marécage : le pêcheur qui chasse dans le marais.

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

4/2/4, portée 2 et Contre-attaque : un archer massif qui rend les coups. À distinguer de Bubos, le
commandant, lui aussi grand-duc.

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

---

## Sorts et artéfacts des Batraciens

Des objets et des scènes, sans personnage en entier : le style commun de la bible, puis une consigne
pour la vignette (un sujet en grand au centre, sans texte), puis le fond des Batraciens. La magie de
l'étang est une lueur bleue (`docs/ART.md`, section 1).

### Grappe d'Œufs du Grand-Étang (`grappe_d_oeufs_du_grand_etang`)

Artéfact biologique : engagée, elle donne un jeton Têtard. Les œufs sacrés de l'étang, gardés comme une
relique.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Pas de personnage en entier (au plus une partie d'une créature ou une silhouette lointaine), pas de texte : un seul objet ou une petite scène, en grand et centré, qui remplit le milieu de l'image et reste lisible même en toute petite vignette 36×36 recadrée au centre ; un contraste franc, en valeur, entre le sujet et le fond, la lumière venant du haut à gauche. Un royaume des marais dans le Japon médiéval, comme une estampe de samouraï. Fond de marécage verdâtre aux couleurs sourdes, avec des roches blanches et de la mousse, pour que les couleurs vives du sujet ressortent. Une grosse grappe d'œufs de grenouille sacrés, posée sur un large nénuphar au milieu de l'étang : des œufs ronds et translucides, chacun avec un petit point sombre en son cœur, qui luisent d'une douce lueur bleue. Une corde sacrée shimenawa en paille tressée, ornée de papiers blancs en zigzag, entoure la grappe comme une relique. Un têtard minuscule sort d'un œuf et frétille dans l'eau. Derrière, des roseaux et l'eau sombre de l'étang.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. No full character (at most part of a creature or a distant silhouette), no text: a single object or a small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36 icon cropped from the center; strong value contrast between the subject and the background, light from the top left. A medieval Japanese swamp kingdom, like a samurai woodblock print. Muted greenish swamp background with white rocks and moss, so the subject's vivid colors stand out. A big cluster of sacred frog eggs resting on a wide lily pad in the middle of the pond: round translucent eggs, each with a small dark dot at its heart, glowing with a soft blue light. A sacred shimenawa rope of braided straw with white zigzag paper streamers wraps around the cluster like a relic. A tiny tadpole wriggles out of one egg into the water. Behind, reeds and the dark water of the pond.
```

### Palissade de Roseaux (`palissade_de_roseaux`)

Artéfact technologique : engagée, elle donne +0/+2 à une créature jusqu'à la fin du tour adverse. Un
rempart qui encaisse.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Pas de personnage en entier (au plus une partie d'une créature ou une silhouette lointaine), pas de texte : un seul objet ou une petite scène, en grand et centré, qui remplit le milieu de l'image et reste lisible même en toute petite vignette 36×36 recadrée au centre ; un contraste franc, en valeur, entre le sujet et le fond, la lumière venant du haut à gauche. Un royaume des marais dans le Japon médiéval, comme une estampe de samouraï. Fond de marécage verdâtre aux couleurs sourdes, avec des roches blanches et de la mousse, pour que les couleurs vives du sujet ressortent. Une solide palissade de gros roseaux et de bambous taillés en pointe, serrés côte à côte et liés par des cordes de paille, plantée dans l'eau peu profonde du marais, avec un grand bouclier de bois laqué rouge accroché en son milieu. Quelques flèches ennemies aux plumes noires et blanches sont fichées dans les roseaux et dans le bouclier, sans les avoir traversés : la palissade tient bon. Derrière, la brume du marais et des roches blanches.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. No full character (at most part of a creature or a distant silhouette), no text: a single object or a small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36 icon cropped from the center; strong value contrast between the subject and the background, light from the top left. A medieval Japanese swamp kingdom, like a samurai woodblock print. Muted greenish swamp background with white rocks and moss, so the subject's vivid colors stand out. A sturdy palisade of thick reeds and bamboo stakes sharpened to points, packed side by side and lashed with straw ropes, planted in the shallow swamp water, with a large red lacquered wooden shield hung in its middle. A few enemy arrows with black and white fletching are stuck in the reeds and in the shield without getting through: the palisade holds firm. Behind, swamp mist and white rocks.
```

### Brume du Marais (`brume_du_marais`)

Sort normal : elle engage une créature adverse, qui ne se dégage pas au début de son prochain tour. La
brume retient l'ennemi prisonnier ; on n'en voit que la silhouette.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Pas de personnage en entier (au plus une partie d'une créature ou une silhouette lointaine), pas de texte : un seul objet ou une petite scène, en grand et centré, qui remplit le milieu de l'image et reste lisible même en toute petite vignette 36×36 recadrée au centre ; un contraste franc, en valeur, entre le sujet et le fond, la lumière venant du haut à gauche. Un royaume des marais dans le Japon médiéval, comme une estampe de samouraï. Fond de marécage verdâtre aux couleurs sourdes, avec des roches blanches et de la mousse, pour que les couleurs vives du sujet ressortent. Une épaisse brume pâle du marais, dessinée en volutes de nuages stylisées comme sur une estampe, qui s'enroule comme des cordes autour d'un oiseau de proie perché sur une branche morte : on n'en voit que la silhouette sombre, un bout de tissu rouge et ses deux yeux qui luisent ; alourdi et engourdi, il est prisonnier de la brume. Une faible lueur bleue de l'étang court dans les volutes. Derrière, des roseaux qui disparaissent dans le brouillard.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. No full character (at most part of a creature or a distant silhouette), no text: a single object or a small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36 icon cropped from the center; strong value contrast between the subject and the background, light from the top left. A medieval Japanese swamp kingdom, like a samurai woodblock print. Muted greenish swamp background with white rocks and moss, so the subject's vivid colors stand out. Thick pale swamp mist drawn as stylized woodblock-print cloud swirls, coiling like ropes around a bird of prey perched on a dead branch: only its dark silhouette, a scrap of red cloth and its two glinting eyes show; heavy and drowsy, it is trapped by the mist. A faint blue pond glow runs through the swirls. Behind, reeds fading into the fog.
```

### Repli dans le Grand-Étang (`repli_dans_le_grand_etang`)

Sort rapide : une créature change de ligne et gagne +0/+2 jusqu'à la fin du tour. L'esquive : la
grenouille plonge dans l'étang, la serre se referme sur le vide.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Pas de personnage en entier (au plus une partie d'une créature ou une silhouette lointaine), pas de texte : un seul objet ou une petite scène, en grand et centré, qui remplit le milieu de l'image et reste lisible même en toute petite vignette 36×36 recadrée au centre ; un contraste franc, en valeur, entre le sujet et le fond, la lumière venant du haut à gauche. Un royaume des marais dans le Japon médiéval, comme une estampe de samouraï. Fond de marécage verdâtre aux couleurs sourdes, avec des roches blanches et de la mousse, pour que les couleurs vives du sujet ressortent. Les deux longues pattes arrière d'une grenouille vert vif disparaissent dans l'eau de l'étang, au milieu d'une grande éclaboussure ronde et de cercles de vagues stylisés ; juste au-dessus, une serre d'oiseau gantée d'acier se referme sur le vide. Sous la surface, une douce lueur bleue protectrice enveloppe la forme de la grenouille qui s'enfuit. Autour, des nénuphars qui tanguent. Derrière, des roseaux et des roches blanches.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. No full character (at most part of a creature or a distant silhouette), no text: a single object or a small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36 icon cropped from the center; strong value contrast between the subject and the background, light from the top left. A medieval Japanese swamp kingdom, like a samurai woodblock print. Muted greenish swamp background with white rocks and moss, so the subject's vivid colors stand out. The two long hind legs of a bright green frog vanish into the pond in the middle of a big round splash and stylized rings of ripples; just above, a steel-gauntleted bird talon closes on empty air. Under the surface, a soft protective blue glow wraps the shape of the escaping frog. Around, rocking lily pads. Behind, reeds and white rocks.
```

### Éclosion (`eclosion`)

Sort normal (coût 1) : un jeton Têtard naît, puis on pioche une carte. Le prompt ne compte pas les
têtards : il reste juste. À distinguer de la Grappe d'Œufs (la relique, de loin) : ici, le moment de
l'éclosion, en gros plan.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Pas de personnage en entier (au plus une partie d'une créature ou une silhouette lointaine), pas de texte : un seul objet ou une petite scène, en grand et centré, qui remplit le milieu de l'image et reste lisible même en toute petite vignette 36×36 recadrée au centre ; un contraste franc, en valeur, entre le sujet et le fond, la lumière venant du haut à gauche. Un royaume des marais dans le Japon médiéval, comme une estampe de samouraï. Fond de marécage verdâtre aux couleurs sourdes, avec des roches blanches et de la mousse, pour que les couleurs vives du sujet ressortent. Gros plan sous l'eau sur quelques gros œufs de grenouille translucides qui éclosent tous à la fois dans un éclair de lumière bleue : la gelée s'ouvre, de petits têtards ronds aux grands yeux brillants en sortent en frétillant et nagent vers la surface, au milieu de petites bulles. Des rayons de lumière tombent d'en haut à travers l'eau. Derrière, des tiges de nénuphar, des roches blanches et de la mousse au fond sombre de l'étang.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. No full character (at most part of a creature or a distant silhouette), no text: a single object or a small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36 icon cropped from the center; strong value contrast between the subject and the background, light from the top left. A medieval Japanese swamp kingdom, like a samurai woodblock print. Muted greenish swamp background with white rocks and moss, so the subject's vivid colors stand out. Underwater close-up of a few big translucent frog eggs hatching all at once in a flash of blue light: the jelly bursts open, small round tadpoles with big shiny eyes wriggle out and swim up toward the surface among small bubbles. Light rays fall from above through the water. Behind, lily pad stems, white rocks and moss on the dark bottom of the pond.
```

---

## Sorts et artéfacts des Oiseaux

Le même modèle, avec le style des Oiseaux : plumes noires et blanches, acier gris clair ciselé, tissus
rouges, or en petites touches, sur des pics en clair-obscur. La violence se suggère : des griffures,
quelques gouttes de sang, jamais d'effusion.

### Nid de Guet (`nid_de_guet`)

Artéfact technologique : engagé, il donne +1 de portée à une créature. Voir plus loin.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Pas de personnage en entier (au plus une partie d'une créature ou une silhouette lointaine), pas de texte : un seul objet ou une petite scène, en grand et centré, qui remplit le milieu de l'image et reste lisible même en toute petite vignette 36×36 recadrée au centre ; un contraste franc, en valeur, entre le sujet et le fond, la lumière venant du haut à gauche. Style majestueux, presque divin : plumes noires et blanches, acier gris clair finement ciselé, tissus rouges, touches d'or. Fond de pics montagneux escarpés, en clair-obscur marqué. Un nid de guet perché au sommet d'une aiguille rocheuse : un grand nid de branches tressées, cerclé de bandes d'acier ciselé, un fanion rouge qui claque au vent, des plumes noires et blanches prises dans les branches. Une longue lunette d'approche d'acier et d'or, montée sur un pivot, pointe vers la vallée. Derrière, un vide immense et, tout en bas, le marais minuscule dans la brume.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. No full character (at most part of a creature or a distant silhouette), no text: a single object or a small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36 icon cropped from the center; strong value contrast between the subject and the background, light from the top left. Majestic, almost divine style: black and white feathers, finely chiseled light grey steel, red cloth, golden touches. Background of steep rocky mountain peaks in strong chiaroscuro. A lookout nest perched on top of a rocky spire: a large nest of woven branches bound with chiseled steel bands, a red pennant snapping in the wind, black and white feathers caught in the branches. A long steel and gold spyglass on a swivel mount points down at the valley. Behind, a vast drop and, far below, the tiny swamp in the mist.
```

### Autel des Serres Lacérantes (`autel_des_serres_lacerantes`)

Artéfact religieux : engagé, il donne +1/0 à une créature. Le culte des serres, qui rend la force.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Pas de personnage en entier (au plus une partie d'une créature ou une silhouette lointaine), pas de texte : un seul objet ou une petite scène, en grand et centré, qui remplit le milieu de l'image et reste lisible même en toute petite vignette 36×36 recadrée au centre ; un contraste franc, en valeur, entre le sujet et le fond, la lumière venant du haut à gauche. Style majestueux, presque divin : plumes noires et blanches, acier gris clair finement ciselé, tissus rouges, touches d'or. Fond de pics montagneux escarpés, en clair-obscur marqué. Un autel de pierre sombre sur une corniche de montagne, où repose une relique : une immense serre d'oiseau de proie en acier gris clair, aux griffes acérées dorées, dressée comme une idole. Des tissus rouges drapent l'autel, deux braseros brûlent de flammes rouges de chaque côté, des plumes noires et blanches sont posées en offrande à son pied. La lueur des flammes fait briller les griffes. Derrière, des pics noirs sous un ciel sombre.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. No full character (at most part of a creature or a distant silhouette), no text: a single object or a small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36 icon cropped from the center; strong value contrast between the subject and the background, light from the top left. Majestic, almost divine style: black and white feathers, finely chiseled light grey steel, red cloth, golden touches. Background of steep rocky mountain peaks in strong chiaroscuro. A dark stone altar on a mountain ledge, holding a relic: a huge bird-of-prey talon of light grey steel with sharp golden claws, raised like an idol. Red cloth drapes the altar, two braziers burn with red flames on either side, black and white feathers lie as offerings at its foot. The firelight makes the claws gleam. Behind, black peaks under a dark sky.
```

### Cri de Chasse (`cri_de_chasse`)

Sort rapide : un Oiseau gagne +2/0 jusqu'à la fin du tour. Le cri qui lance la chasse.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Pas de personnage en entier (au plus une partie d'une créature ou une silhouette lointaine), pas de texte : un seul objet ou une petite scène, en grand et centré, qui remplit le milieu de l'image et reste lisible même en toute petite vignette 36×36 recadrée au centre ; un contraste franc, en valeur, entre le sujet et le fond, la lumière venant du haut à gauche. Style majestueux, presque divin : plumes noires et blanches, acier gris clair finement ciselé, tissus rouges, touches d'or. Fond de pics montagneux escarpés, en clair-obscur marqué. Gros plan sur la tête d'un oiseau de proie, de profil, coiffée d'un casque d'acier ciselé : le bec doré grand ouvert sur un cri perçant, l'œil flamboyant. Des ondes sonores stylisées, en anneaux rouges et blancs, jaillissent du bec et résonnent entre les pics. Quelques plumes noires et blanches s'arrachent dans le vent. Derrière, des sommets dans la lumière rasante du soir.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. No full character (at most part of a creature or a distant silhouette), no text: a single object or a small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36 icon cropped from the center; strong value contrast between the subject and the background, light from the top left. Majestic, almost divine style: black and white feathers, finely chiseled light grey steel, red cloth, golden touches. Background of steep rocky mountain peaks in strong chiaroscuro. Close-up of a bird of prey's head in profile, wearing a chiseled steel helmet: golden beak wide open in a piercing cry, eye blazing. Stylized sound waves in red and white rings burst from the beak and echo between the peaks. A few black and white feathers tear away in the wind. Behind, summits in low evening light.
```

### Serres Lacérantes (`serres_lacerantes`)

Sort normal : 2 dégâts à une créature. Des griffures et quelques gouttes, pas d'effusion.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Pas de personnage en entier (au plus une partie d'une créature ou une silhouette lointaine), pas de texte : un seul objet ou une petite scène, en grand et centré, qui remplit le milieu de l'image et reste lisible même en toute petite vignette 36×36 recadrée au centre ; un contraste franc, en valeur, entre le sujet et le fond, la lumière venant du haut à gauche. Style majestueux, presque divin : plumes noires et blanches, acier gris clair finement ciselé, tissus rouges, touches d'or. Fond de pics montagneux escarpés, en clair-obscur marqué. Une serre d'oiseau de proie gantée d'acier qui fond du ciel, griffes dorées tendues, et trois grandes griffures lumineuses qui déchirent l'image en diagonale, nettes et blanches, bordées de rouge ; quelques petites gouttes de sang et des brins de roseau tranchés volent, sans effusion. Derrière, un ciel d'orage entre des pics sombres.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. No full character (at most part of a creature or a distant silhouette), no text: a single object or a small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36 icon cropped from the center; strong value contrast between the subject and the background, light from the top left. Majestic, almost divine style: black and white feathers, finely chiseled light grey steel, red cloth, golden touches. Background of steep rocky mountain peaks in strong chiaroscuro. A steel-gauntleted bird-of-prey talon swooping down from the sky, golden claws spread, and three large glowing slash marks tearing diagonally across the image, crisp and white with red edges; a few small blood drops and cut reed stems fly, no gore. Behind, a stormy sky between dark peaks.
```

### Curée (`curee`)

Sort normal (coût 2) : jusqu'à la fin du tour, chaque attaque des Oiseaux qui inflige des dégâts en
inflige 1 de plus : la meute qui fond ensemble sur sa proie.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Pas de personnage en entier (au plus une partie d'une créature ou une silhouette lointaine), pas de texte : un seul objet ou une petite scène, en grand et centré, qui remplit le milieu de l'image et reste lisible même en toute petite vignette 36×36 recadrée au centre ; un contraste franc, en valeur, entre le sujet et le fond, la lumière venant du haut à gauche. Style majestueux, presque divin : plumes noires et blanches, acier gris clair finement ciselé, tissus rouges, touches d'or. Fond de pics montagneux escarpés, en clair-obscur marqué. Une nuée d'oiseaux de proie noirs et blancs, petites silhouettes aux tissus rouges qui flottent derrière elles, fond ensemble en piqué, ailes repliées, en une spirale serrée vers un seul point du marais en contrebas. Des plumes tourbillonnent ; quelques gouttes de sang sur les roseaux, au centre de la spirale, sans effusion. Derrière, des pics noirs sous un ciel rouge sang.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. No full character (at most part of a creature or a distant silhouette), no text: a single object or a small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36 icon cropped from the center; strong value contrast between the subject and the background, light from the top left. Majestic, almost divine style: black and white feathers, finely chiseled light grey steel, red cloth, golden touches. Background of steep rocky mountain peaks in strong chiaroscuro. A flock of black and white birds of prey, small silhouettes with red cloth streaming behind them, diving together with folded wings in a tight spiral toward a single point in the marsh below. Feathers swirl; a few drops of blood on the reeds at the center of the spiral, no gore. Behind, black peaks under a blood-red sky.
```

---

## Commandants

Les trois commandants à refaire, comme Torita : le style des créatures de leur peuple, mais de trois
quarts, en légère contre-plongée, dans une pose dynamique et une vraie scène (`docs/ART.md`, section 1).
Leur caractère vient de leurs deux effets (`data/commanders.csv`).

### Litoria, Prêtresse du Grand-Étang (`pretresse_du_grand_etang`)

Front : piochez, puis défaussez ; arrière : soignez 2 PV. La guide spirituelle du peuple, sereine et
ferme. *Litoria* est le genre de la rainette de White, celle de son premier portrait : dodue, la peau
jade et lisse. Elle devient prêtresse-moine (tissus fins, collier de perles, long bâton) et perd la
capuche violette de l'Oracle (bible, section 1). Son bâton est un shakujō, le bâton à anneaux des moines,
pour la distinguer de la Guérisseuse de la Couveuse (nyoibō, peau jaune pâle, robes bleu pâle).

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions rondes et trapues, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs. Personnage en entier, de trois quarts, vu légèrement en contre-plongée comme un chef, dans une pose dynamique qui dit son caractère, jamais raide ni de face ; le visage bien visible. Un royaume des marais dans le Japon médiéval, comme une estampe de samouraï. Une vraie scène autour du personnage, aux couleurs sourdes et verdâtres du marécage, avec des roches blanches et de la mousse, pour que ses couleurs vives ressortent. Litoria, grande prêtresse du Grand-Étang : une rainette de White dodue, à la peau vert jade lisse, un pli de peau lourd au-dessus des yeux, de grands yeux dorés et calmes, d'épais tatouages bleu profond qui coulent comme de l'eau. En prêtresse-moine : de fins tissus blancs qui laissent les bras et les épaules nus, une étole vermillon sur une épaule comme le kesa d'un moine, un long collier de grosses perles de bois, quelques touches d'or. Pieds nus sur une pierre plate et blanche dans l'étang sacré, elle tient à son côté un grand bâton de moine shakujō aux anneaux d'or ; son autre main, ouverte au-dessus de l'eau, laisse tomber des gouttes de lumière bleue qui soignent et font éclore des fleurs de lotus. Sereine et ferme, les yeux mi-clos, un léger sourire. Derrière, un pavillon de sanctuaire sur pilotis et des lanternes de papier qui flottent, au crépuscule.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: round, stocky proportions, a big head (about a third of the image width), large expressive eyes. Full body, three-quarter view, seen slightly from below like a leader, in a dynamic pose that tells the character's personality, never stiff, never facing front; the face clearly visible. A medieval Japanese swamp kingdom, like a samurai woodblock print. A real scene around the character, in muted greenish swamp colors with white rocks and moss, so the character's vivid colors stand out. Litoria, high priestess of the Great Pond: a plump White's tree frog with smooth jade-green skin, a heavy skin fold above the eyes, large calm golden eyes, thick deep-blue tattoo lines flowing like water. Monk priestess clothes: thin white robes leaving the arms and shoulders bare, a vermilion stole over one shoulder like a monk's kesa, a long necklace of large wooden prayer beads, a few gold touches. Barefoot on a flat white stone in the sacred pond, she holds a tall shakujo monk's staff with golden rings at her side; her other hand, open over the water, lets drops of blue healing light fall that make lotus flowers bloom. Serene and firm, eyes half closed, a slight smile. Behind, a shrine pavilion on stilts and floating paper lanterns at dusk.
```

### Eprex, Seigneur des Serres (`seigneur_des_serres`)

Front : un Oiseau gagne +1/0 ; arrière : le premier Oiseau qui tue se dégage. Le chef de guerre qui
lance la chasse et ne la lâche plus. Une harpie féroce : de tous les aigles, celui qui a les plus grandes
serres, et un plumage naturellement gris, noir et blanc, celui de la bible ; elle le distingue de l'Aigle
Royal, une carte de son deck.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions compactes, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs, formes anguleuses et pointues. Personnage en entier, de trois quarts, vu légèrement en contre-plongée comme un chef, dans une pose dynamique qui dit son caractère, jamais raide ni de face ; le visage bien visible. Style majestueux, presque divin : plumage noir et blanc, armure finement ciselée d'acier gris clair, tissus rouges drapés sur l'armure, bec et serres dorés. Une vraie scène autour du personnage, sur fond de pics montagneux escarpés, en clair-obscur marqué. Eprex, seigneur de guerre des oiseaux, humanoïde : une harpie féroce à la tête grise, une double huppe de plumes noires qui sort de son casque, une bande noire sur la poitrine, le ventre blanc, d'énormes serres. Un casque d'acier ciselé à visière en forme de bec, qui montre ses yeux perçants, une armure d'acier fine aux épaulières pointues, une longue cape rouge qui claque au vent, des gantelets d'acier aux griffes dorées. Au bord d'un éperon rocheux, penché en avant, il lève une main griffue grande ouverte pour donner le signal de l'attaque, l'autre sur la poignée d'une longue épée à sa ceinture. Le regard froid et impitoyable du chasseur. Derrière, ses oiseaux de proie piquent en formation dans un ciel d'orage, entre des pics sombres.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: compact proportions, a big head (about a third of the image width), large expressive eyes, sharp angular shapes. Full body, three-quarter view, seen slightly from below like a leader, in a dynamic pose that tells the character's personality, never stiff, never facing front; the face clearly visible. Majestic, almost divine style: black and white plumage, finely chiseled light grey steel armor, red cloth draped over the armor, golden beak and talons. A real scene around the character, against steep rocky mountain peaks in strong chiaroscuro. Eprex, warlord of the birds, humanoid: a harpy eagle with a grey head, a double crest of black feathers rising from his helmet, a black band across the chest, a white belly, huge talons. A chiseled steel helmet with a beak-shaped visor showing his piercing eyes, fine steel armor with pointed pauldrons, a long red cloak snapping in the wind, steel gauntlets with golden claws. On the edge of a rocky spur, leaning forward, he raises one clawed hand wide open to signal the attack, the other on the hilt of a long sword at his belt. The cold, merciless gaze of a hunter. Behind, his birds of prey dive in formation through a stormy sky between dark peaks.
```

### Bubos, Grand-Duc Stratège (`grand_duc_stratege`)

Front : il regarde les 3 cartes du dessus de son deck et les remet dans l'ordre ; arrière : une créature
adverse perd 1 en Défense. Le stratège qui a toujours un coup d'avance et voit le point faible. Les trois
pièces qu'il choisit disent son effet ; il garde le monocle d'or de son premier portrait. À distinguer
du Hibou Grand-Duc (un archer) et de la Chouette Tacticienne (la carte de bataille et le bâton).

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions compactes, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs, formes anguleuses et pointues. Personnage en entier, de trois quarts, vu légèrement en contre-plongée comme un chef, dans une pose dynamique qui dit son caractère, jamais raide ni de face ; le visage bien visible. Style majestueux, presque divin : plumage noir et blanc, armure finement ciselée d'acier gris clair, tissus rouges drapés sur l'armure, bec et serres dorés. Une vraie scène autour du personnage, sur fond de pics montagneux escarpés, en clair-obscur marqué. Bubos, grand-duc stratège, humanoïde et noble : un hibou grand-duc aux hautes aigrettes, au plumage moucheté noir, blanc et gris, d'immenses yeux orange ardent, un monocle d'or sur un œil. Un gorgerin et des épaulières d'acier ciselé, un long manteau rouge à haut col. Au bord de la terrasse d'une forteresse, la tête un peu penchée, il tient levées entre ses doigts trois petites pièces de stratégie en bois sculpté, en éventail, et choisit laquelle jouer, l'autre main dans le dos. Calme et calculateur, toujours un coup d'avance. Derrière, une forteresse de montagne sous la pleine lune et, tout en bas dans la vallée, les petites lanternes du camp ennemi dans le marais.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: compact proportions, a big head (about a third of the image width), large expressive eyes, sharp angular shapes. Full body, three-quarter view, seen slightly from below like a leader, in a dynamic pose that tells the character's personality, never stiff, never facing front; the face clearly visible. Majestic, almost divine style: black and white plumage, finely chiseled light grey steel armor, red cloth draped over the armor, golden beak and talons. A real scene around the character, against steep rocky mountain peaks in strong chiaroscuro. Bubos, the strategist grand duke, humanoid and noble: an eagle-owl with tall ear tufts, mottled black, white and grey plumage, huge fiery orange eyes, a gold monocle over one eye. A chiseled steel gorget and pauldrons, a long red high-collared mantle. At the edge of a fortress terrace, head slightly tilted, he holds up three small carved wooden strategy pieces fanned between his fingers, choosing which to play, his other hand behind his back. Calm and calculating, always one move ahead. Behind, a mountain fortress under the full moon and, far below in the valley, the small lanterns of the enemy camp in the swamp.
```

---

## Personnages

### L'Oracle (le crapaud oracle)

Le crapaud oracle (GDD) annonce les objectifs avant chaque bataille. Ce n'est pas une carte : son image
donne son portrait 64×64 de l'écran d'avant-combat et sa vignette 36×36 (bible, section 1). Il garde son orbe, qui l'éclaire par en dessous ; un tissu drape son
corps et remonte un peu sur sa bouche ; le haut de son crâne est chauve, avec de petits cheveux blancs
tout autour, comme un kappa. Sa peau grise et ses yeux pâles viennent du portrait de Gabriel, l'indigo
du tissu de son ancienne capuche. Fichier : `docs/art/sources/crapaud_oracle_pixellab.png`.

**Note (22 décembre, Gabriel)** : Perchance ne savait pas dessiner le crâne chauve de kappa ; Gabriel a
remis la capuche pour générer l'image retenue (`docs/art/sources/crapaud_oracle_perchance.jfif`, T37).
L'Oracle garde donc sa capuche bleu nuit.

```
Pixel art sur une grille de 128×128, gros pixels nets, aplats de couleur, sans dégradés, sans anticrénelage, palette limitée, contours sombres francs, sans flou, sans cadre. Mignon mais sérieux : proportions rondes et trapues, grosse tête (environ un tiers de la largeur de l'image), grands yeux expressifs. Personnage en entier, de trois quarts, vu légèrement en contre-plongée, dans une pose qui dit son caractère, jamais raide ni de face ; le visage bien visible. Un royaume des marais dans le Japon médiéval, comme une estampe de samouraï. Une vraie scène autour du personnage, aux couleurs sourdes et verdâtres du marécage, avec des roches blanches et de la mousse. Le crapaud oracle, très vieux et mystérieux : une peau gris-olive ridée et verruqueuse, des yeux pâles et laiteux de voyant, le haut du crâne chauve et lisse, entouré de petits cheveux blancs ébouriffés, comme un kappa. Un long tissu indigo sombre drape tout son corps et remonte un peu sur sa bouche. Assis en tailleur sur une roche blanche et plate, il se penche sur une boule de cristal qu'il tient à deux mains, juste sous son menton : l'orbe brille d'une lueur bleue où tournoie une volute violette, seule lumière de la scène, qui éclaire par en dessous son visage, le tissu et l'eau. Il la fixe, grave, comme s'il y lisait l'avenir. Derrière, une grotte sous les racines d'un arbre géant au bord de l'étang, la nuit, des lucioles, le reflet de l'orbe sur l'eau sombre.
```

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, no gradients, no anti-aliasing, limited palette, clean dark outlines, no blur, no border. Cute but serious: round, stocky proportions, a big head (about a third of the image width), large expressive eyes. Full body, three-quarter view, seen slightly from below, in a pose that tells the character's personality, never stiff, never facing front; the face clearly visible. A medieval Japanese swamp kingdom, like a samurai woodblock print. A real scene around the character, in muted greenish swamp colors with white rocks and moss. The toad oracle, very old and mysterious: wrinkled, warty grey-olive skin, pale milky seer's eyes, a bald smooth skull top ringed by small tousled white hair, like a kappa. A long dark indigo cloth drapes his whole body and rises a little over his mouth. Sitting cross-legged on a flat white rock, he leans over a crystal ball held in both hands just under his chin: the orb glows blue with a violet swirl inside, the only light in the scene, lighting his face, the cloth and the water from below. He stares into it, solemn, as if reading the future. Behind, a cave under the roots of a giant tree by the pond at night, fireflies, the orb's reflection on the dark water.
```
