# Prompts PixelLab

Les prompts du POC, à générer sur PixelLab comme Torita (T27), ou sur un générateur gratuit comme
Perchance : les 20 créatures, les 10 sorts et artéfacts (T32, revus pour Perchance le 22 décembre, au
format de la Grappe d'Œufs de Gabriel), les 3 commandants à refaire (Litoria, Eprex, Bubos ; Torita est
fait) et l'Oracle. Chaque prompt est complet : on le copie tel quel. La version anglaise est celle à
coller ; la française dit la même chose. Un sort ou un artéfact a deux blocs anglais à coller, le prompt
et l'anti description, puis leur traduction française pour mémoire.

## Mode d'emploi

- **Taille : 128×128**, à régler dans PixelLab. Claude y découpe, sans rien réduire, l'illustration
  **112×96** (la carte zoomée, **120×168**) et la vignette **36×36** (la mini-carte, **40×56**). Pour une
  créature, il faut donc un personnage en entier, centré, avec une grosse tête (environ un tiers de la
  largeur de l'image) : c'est elle qui remplit la vignette.
- **Les sorts et les artéfacts** : aucun personnage, pas même une partie (une patte, une serre, une
  tête) : un objet, un élément (l'eau, la brume, la lumière) ou une trace (des griffures, des plumes)
  qui dit l'effet de la carte. Une créature sur un sort se lit comme une carte de créature, et un rapace
  sur un sort des Batraciens comme une carte des Oiseaux (la Brume du Marais de T33). Le sujet, en grand
  au milieu de l'image, doit se lire dans la vignette 36×36 recadrée au centre, et ne pas toucher le bas
  de l'image : la carte zoomée d'un artéfact dont le type tient sur deux lignes rogne l'illustration de
  4 pixels par le bas. Leurs images actuelles sont dessinées par script (T33) ; Gabriel les refait sur
  Perchance (décidé le 22 décembre ; la Grappe d'Œufs, la Brume du Marais, le Repli dans le Grand-Étang
  et l'Éclosion sont faits, et le Têtard refait).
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
  grid, large clean pixels, flat colors, no gradients, no anti-aliasing » (pour un sort ou un artéfact,
  « no gradients, no anti-aliasing » passent dans l'anti description).
  - **Les deux champs de Perchance.** Le **prompt** va dans le champ principal : ce qu'on veut voir,
    court et concret. L'**anti description** va dans le champ des exclusions (un prompt négatif) : tout
    ce qu'on ne veut pas, « no characters, no gradients, no text, no anti-aliasing », puis les défauts
    propres à la carte (« no bird » sur un sort des Batraciens…). Une exclusion écrite dans le prompt
    principal risque au contraire d'y faire penser le générateur : mieux vaut la mettre dans l'anti
    description. Les sorts et les artéfacts ont leurs deux blocs prêts ; une créature, un commandant ou
    l'Oracle n'a qu'un bloc, à coller dans le champ principal (ses « no … » peuvent passer dans l'anti
    description).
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
  - **Ce que Perchance nous a appris** (T37, 24 images) : il dessine bien un sujet simple et connu, mal
    un détail rare (le crâne de kappa de l'Oracle) ; un fond chargé brouille la vignette (le Balbuzard) ;
    une image sombre donne une vignette illisible (la Salamandre Ancestrale) ; certaines couleurs virent
    en passant à la palette du jeu (des montagnes au mauve). À qui demande une partie d'un animal, un
    générateur risque de dessiner l'animal entier. Les prompts des sorts et des artéfacts en tiennent
    compte : un seul sujet, des objets plutôt que des animaux, un fond simple, un sujet clair sur un
    fond plus sombre ou l'inverse, peu de couleurs, nommées simplement (la pierre des Oiseaux est
    « grise et froide »).
  - **Ce que la Grappe d'Œufs de Gabriel a appris** (22 décembre, l'image retenue) : un prompt court,
    environ 600 caractères, et très concret : combien (une vingtaine d'œufs), quelle forme (parfaitement
    ronds), quelle taille (tous pareils, tout petits), quel détail exact (un seul point sombre par œuf) ;
    et tout ce qu'on ne veut pas rangé dans l'anti description. Les neuf autres sorts et artéfacts
    suivent ce format : le même début que le sien, un fond en quelques mots, puis le sujet (combien,
    quelle forme, quelle taille, quelle matière, quelles couleurs simples), entre 600 et 700 caractères.
  - **Générer un sort ou un artéfact** : sur Perchance, format **carré** (768×768) ; coller le bloc
    « Prompt » de la carte dans le champ principal, et son bloc « Anti description » dans le champ des
    exclusions ; générer, choisir l'image où le sujet, seul et en grand au centre, se lit le mieux.
  - **Déposer les images d'un sort ou d'un artéfact** : une image par carte, le JFIF gardé tel quel, sans
    le convertir ni le réenregistrer, renommé `<id>_perchance.jfif` avec l'id du tableau
    (`eclosion_perchance.jfif`, `curee_perchance.jfif`…), dans `docs/art/sources/`. Pas de gros plan.
    Claude la pixelise en 128×128, y cadre l'illustration 112×96 et, au centre, la vignette 36×36 (dans
    une pixelisation plus grossière de la même image si le sujet ne tient pas), ramène ses couleurs à la
    palette, remplace l'image dessinée de T33 (`data/images/cartes/<id>.png` et `<id>_vignette.png`), la
    crédite et montre à Gabriel l'avant et l'après. Une carte sans image de Perchance garde celle de
    T33 : on peut en déposer une seule ou les dix.
  - Les conditions d'usage commercial de Perchance ne sont pas claires : à vérifier avant une sortie.
- **Ce que Claude ne peut pas rattraper** : une tête trop petite ou cachée, un personnage coupé, un fond
  trop chargé derrière la tête ; pour un sort ou un artéfact, un sujet trop petit, décentré ou noyé dans
  le fond, un personnage ou un animal, une image trop sombre, du texte ou des lettres dans l'image.
  Mieux vaut régénérer.
- **La longueur** : les prompts des sorts et des artéfacts font environ 600 caractères (700 au plus),
  plus leur anti description ; ceux des commandants et de l'Oracle environ 1 300 (ceux des créatures,
  800). Si PixelLab en refuse ou en coupe un, retirer d'abord la dernière phrase (« Derrière… »), puis
  les détails de tenue, jamais le style commun du début.
- Les styles communs (le début de chaque prompt) viennent de la bible (`docs/ART.md`, sections 1, 4 et
  7) : Batraciens vifs sur fond de marais sourd, Japon médiéval ; Oiseaux majestueux, acier gris clair,
  tissus rouges, plumage noir et blanc et fond de montagnes en clair-obscur pour les gros, plumage de
  leur espèce et scène propre à chacun pour les petits (coût 1 à 3). Selon la bible
  (proposition), les gros Oiseaux (coût 4 et plus) sont humanoïdes et tiennent leurs armes dans leurs
  mains ; les autres sont de vrais oiseaux, armes dans les serres. Les sorts et les artéfacts, au
  format de Gabriel, ne gardent du début que le pixel art et la consigne de composition (un seul sujet,
  en grand au centre, lisible en vignette, un contraste franc) ; le style de leur peuple passe en
  quelques mots dans le fond et le sujet (la corde de paille, l'estampe japonaise ; l'acier gris clair,
  le tissu rouge, les plumes noires et blanches, la pierre grise et froide). Les commandants et l'Oracle
  ajoutent au style commun la consigne du cadrage.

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
| Batraciens | Sort normal | Éclosion | `eclosion` | 1 | – |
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
| Oiseaux | Sort normal | Curée | `curee` | 2 | – |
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

Des objets et des scènes, sans aucun personnage. Depuis le 22 décembre, au format de la Grappe d'Œufs que
Gabriel a réussie sur Perchance : un prompt court (environ 600 caractères) et une anti description. Le
prompt commence comme le sien (le pixel art, un seul sujet en grand au centre, lisible en vignette 36×36,
un contraste franc), puis le fond en quelques mots, puis le sujet décrit très concrètement : combien,
quelle forme, quelle taille, quelle matière, quelles couleurs simples. Tout ce qu'on ne veut pas va dans
l'anti description. La magie de l'étang est une lueur bleue (`docs/ART.md`, section 1). Une ambiance par
carte : sous l'eau verte (la Grappe), matin couvert (la Palissade), matin calme (la Brume), plein jour
(le Repli), sous l'eau verte comme la Grappe (Éclosion).

### Grappe d'Œufs du Grand-Étang (`grappe_d_oeufs_du_grand_etang`)

Artéfact biologique (coût 4, –/1/4) : engagée, elle invoque un jeton Têtard. Les œufs sacrés de l'étang,
gardés comme une relique. **Image retenue** : générée par Gabriel le 22 décembre avec le prompt et l'anti
description ci-dessous, copiés mot pour mot (`docs/art/sources/grappe_d_oeufs_du_grand_etang_perchance.jfif`,
768×768) : une vingtaine d'œufs ronds, blanc bleuté et translucides, chacun avec un point noir, serrés
dans une corde shimenawa de paille dorée, sur un fond sous-marin vert qui fonce vers le bas. Ce qui a
marché : un prompt court et très concret (le nombre, la forme, la taille, un seul point par œuf), et tout
ce qu'il ne voulait pas rangé dans l'anti description. C'est le modèle des neuf autres cartes.

Prompt (champ principal) :

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, limited palette. A single object or a small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36 icon cropped from the center; strong value contrast between the subject and the background. greenish underwater background. A big cluster of around twenty perfectly round shaped white translucent frog eggs with all the same extra tiny size, each with a single small dark dot at its heart, gathered and wrapped together in a sacred shimenawa rope of braided straw wraps around the cluster like a relic.
```

Anti description (champ des exclusions) :

```
No characters,no gradients, no text, no anti-aliasing,no animal, no species, no other shape than perfectly round (360° circle) eggs, not more or less than 1 dark dot on each egg
```

> En français, pour mémoire. **Prompt** : Pixel art sur une grille de 128×128, gros pixels nets, aplats
> de couleur, palette limitée. Un seul objet ou une petite scène, en grand et centré, qui remplit le
> milieu de l'image et se lit encore en toute petite icône de 36×36 recadrée au centre ; un contraste de
> valeur franc entre le sujet et le fond. Fond sous-marin verdâtre. Une grosse grappe d'une vingtaine
> d'œufs de grenouille blancs et translucides, parfaitement ronds, tous de la même toute petite taille,
> chacun avec un seul petit point sombre en son cœur, rassemblés et serrés ensemble dans une corde sacrée
> shimenawa de paille tressée qui entoure la grappe comme une relique. **Anti description** : pas de
> personnage, pas de dégradés, pas de texte, pas d'anticrénelage, pas d'animal, pas d'espèce, aucune
> autre forme que des œufs parfaitement ronds (un cercle à 360°), ni plus ni moins d'un point sombre sur
> chaque œuf.

### Palissade de Roseaux (`palissade_de_roseaux`)

Artéfact technologique (coût 2, –/2/3) : engagée, elle donne +0/+2 à l'une de vos créatures jusqu'à la
fin du tour adverse. Un rempart qui encaisse : un court pan de palissade vu de face, et au centre un
bouclier rouge où les flèches se sont arrêtées (la vignette). Le bouclier est uni : un emblème sur du
rouge rappelait la Croix-Rouge (T33) ; l'anti description écarte l'emblème, la croix et tout symbole. Le
bouclier rouge, sombre, se détache sur la brume pâle.

Prompt (champ principal) :

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, limited palette. A single object or a small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36 icon cropped from the center; strong value contrast between the subject and the background. Misty swamp background, pale grey-green, on an overcast morning. A short section of palisade seen from the front: about eight thick stakes of reed and bamboo sharpened to points, packed side by side, lashed with two straw ropes, planted in shallow water. In its middle, one large round shield of red lacquered wood, plain, rimmed with gold. Three arrows with black and white feathers are stuck in the shield.
```

Anti description (champ des exclusions) :

```
No characters, no gradients, no text, no anti-aliasing, no soldier, no animal, no bird, no emblem, no cross, no symbol on the shield
```

> En français, pour mémoire. **Prompt** : Pixel art sur une grille de 128×128, gros pixels nets, aplats
> de couleur, palette limitée. Un seul objet ou une petite scène, en grand et centré, qui remplit le
> milieu de l'image et se lit encore en toute petite icône de 36×36 recadrée au centre ; un contraste de
> valeur franc entre le sujet et le fond. Fond de marais brumeux, vert-gris pâle, un matin couvert. Un
> court pan de palissade vu de face : environ huit gros pieux de roseau et de bambou taillés en pointe,
> serrés côte à côte, liés par deux cordes de paille, plantés dans l'eau peu profonde. En son milieu, un
> seul grand bouclier rond en bois laqué rouge, uni, cerclé d'or. Trois flèches aux plumes noires et
> blanches sont fichées dans le bouclier. **Anti description** : pas de personnage, pas de dégradés, pas
> de texte, pas d'anticrénelage, pas de soldat, pas d'animal, pas d'oiseau, pas d'emblème, pas de croix,
> aucun symbole sur le bouclier.

### Brume du Marais (`brume_du_marais`)

Sort normal (coût 2) : engagez une créature adverse ; elle ne se dégage pas au début du prochain tour de
son propriétaire. La brume retient l'ennemi : un nœud de brume claire, au matin, où restent prises trois
plumes. Aucun oiseau : celui de T33 était sombre, et sa vignette ressemblait à une carte des Oiseaux ;
l'anti description écarte l'oiseau et les ailes. La brume est la chose la plus claire de l'image, sur un
ciel vert-gris de valeur moyenne : sur un vert pâle, le blanc se perdrait (d'où « no pale sky »).

Prompt (champ principal) :

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, limited palette. A single object or a small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36 icon cropped from the center; strong value contrast between the subject and the background. Calm morning swamp background: a mid-tone grey-green sky, dark green reeds on both sides, still water. One thick knot of bright white mist above the water, drawn as round Japanese woodblock cloud swirls with crisp outlines, a turquoise glow at its heart. Three small black and white feathers are caught in its outer swirls, frozen still.
```

Anti description (champ des exclusions) :

```
No characters, no gradients, no text, no anti-aliasing, no bird, no wings, no animal, no face, no pale sky, no night
```

> En français, pour mémoire. **Prompt** : Pixel art sur une grille de 128×128, gros pixels nets, aplats
> de couleur, palette limitée. Un seul objet ou une petite scène, en grand et centré, qui remplit le
> milieu de l'image et se lit encore en toute petite icône de 36×36 recadrée au centre ; un contraste de
> valeur franc entre le sujet et le fond. Fond de marais calme, le matin : un ciel vert-gris de valeur
> moyenne, des roseaux vert sombre des deux côtés, une eau immobile. Un seul nœud épais de brume blanche
> et lumineuse au-dessus de l'eau, dessiné en volutes de nuages rondes d'estampe japonaise aux contours
> nets, une lueur turquoise en son cœur. Trois petites plumes noires et blanches sont prises dans ses
> volutes du bord, immobiles. **Anti description** : pas de personnage, pas de dégradés, pas de texte,
> pas d'anticrénelage, pas d'oiseau, pas d'ailes, pas d'animal, pas de visage, pas de ciel pâle, pas de
> nuit.

### Repli dans le Grand-Étang (`repli_dans_le_grand_etang`)

Sort rapide (coût 1) : l'une de vos créatures change de ligne et gagne +0/+2 jusqu'à la fin du tour.
L'esquive : il ne reste que l'éclaboussure du plongeon, une bulle de lumière bleue qui s'enfonce, et la
plume d'un attaquant qui a raté. Pas de pattes de grenouille ni de serre : un morceau de personnage se
lit comme une carte de créature, et Perchance risquerait de dessiner l'animal entier ; l'anti description
écarte la grenouille, l'oiseau, le poisson, les pattes, les serres et les mains.

Prompt (champ principal) :

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, limited palette. A single object or a small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36 icon cropped from the center; strong value contrast between the subject and the background. Calm green pond background in broad daylight, a few reeds and white rocks. One big round splash in the middle of the pond, just after a dive: a crown of white droplets bursting up, three rings of ripples around it, and under the surface a bubble of blue light sinking down. Above the splash, a single black and white feather spins as it falls. Two lily pads rock on the ripples.
```

Anti description (champ des exclusions) :

```
No characters, no gradients, no text, no anti-aliasing, no frog, no bird, no fish, no animal, no legs, no claws, no hands
```

> En français, pour mémoire. **Prompt** : Pixel art sur une grille de 128×128, gros pixels nets, aplats
> de couleur, palette limitée. Un seul objet ou une petite scène, en grand et centré, qui remplit le
> milieu de l'image et se lit encore en toute petite icône de 36×36 recadrée au centre ; un contraste de
> valeur franc entre le sujet et le fond. Fond d'étang vert et calme en plein jour, quelques roseaux et
> des roches blanches. Une seule grande éclaboussure ronde au milieu de l'étang, juste après un
> plongeon : une couronne de gouttes blanches qui jaillit, trois cercles de vagues autour et, sous la
> surface, une bulle de lumière bleue qui s'enfonce. Au-dessus, une seule plume noire et blanche tombe en
> tournoyant. Deux nénuphars tanguent sur les vagues. **Anti description** : pas de personnage, pas de
> dégradés, pas de texte, pas d'anticrénelage, pas de grenouille, pas d'oiseau, pas de poisson, pas
> d'animal, pas de pattes, pas de serres, pas de mains.

### Éclosion (`eclosion`)

Sort normal (coût 1) : invoquez un jeton Têtard, puis piochez une carte. **Le premier prompt (22
décembre) donnait souvent des images hors sujet** : les mots « hatching », « pearl », « petals » et « burst
of light » font dessiner un œuf de poule qui se casse, une fleur, une perle ou une explosion de magie, et
« a dot with a tail » ne se lit pas comme un têtard. Le prompt du 23 décembre ne garde que ce qui se
voit : le même œuf que la Grappe (rond, blanc, translucide, en gelée), sur le même fond vert sous l'eau
qui a marché, déchiré en haut, et un seul petit têtard qui en sort la tête la première. L'anti
description écarte la coquille, les fissures, l'oiseau, la fleur et les pétales. À distinguer de la
Grappe : là-bas une vingtaine d'œufs serrés dans une corde ; ici un seul œuf, ouvert, et son têtard.

Prompt (champ principal) :

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, limited palette. A single object or a small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36 icon cropped from the center; strong value contrast between the subject and the background. greenish underwater background. One single big perfectly round white translucent frog egg made of soft clear jelly, torn open at the top. A tiny olive-green tadpole with a round head and two black eyes is wriggling out of the hole head first, its thin tail still inside the egg. A few small round bubbles rise above it.
```

Anti description (champ des exclusions) :

```
No characters, no gradients, no text, no anti-aliasing, no adult frog, no bird, no chicken egg, no eggshell, no cracks, no shell pieces, no nest, no flower, no petals, no fish, no hands, not more than one egg, not more than one tadpole
```

> En français, pour mémoire. **Prompt** : Pixel art sur une grille de 128×128, gros pixels nets, aplats
> de couleur, palette limitée. Un seul objet ou une petite scène, en grand et centré, qui remplit le
> milieu de l'image et se lit encore en toute petite icône de 36×36 recadrée au centre ; un contraste de
> valeur franc entre le sujet et le fond. Fond sous-marin verdâtre. Un seul gros œuf de grenouille
> parfaitement rond, blanc et translucide, en gelée douce et claire, déchiré en haut. Un tout petit
> têtard vert olive, à la tête ronde et aux deux yeux noirs, se tortille pour sortir du trou la tête la
> première, sa fine queue encore dans l'œuf. Quelques petites bulles rondes montent au-dessus de lui.
> **Anti description** : pas de personnage, pas de dégradés, pas de texte, pas d'anticrénelage, pas de
> grenouille adulte, pas d'oiseau, pas d'œuf de poule, pas de coquille, pas de fissures, pas de morceaux
> de coquille, pas de nid, pas de fleur, pas de pétales, pas de poisson, pas de mains, pas plus d'un œuf,
> pas plus d'un têtard.

**Si l'image part encore ailleurs**, un prompt plus simple encore : le têtard est encore dans l'œuf,
enroulé, et l'œuf commence à s'ouvrir. Même anti description.

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, limited palette. A single object or a small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36 icon cropped from the center; strong value contrast between the subject and the background. greenish underwater background. One single big perfectly round white translucent frog egg, like a clear jelly bubble. Inside it, a tiny olive-green tadpole curled in a C shape, with a round head and two black eyes. The jelly is starting to split open at the top, with a soft blue glow.
```

> En français : … Fond sous-marin verdâtre. Un seul gros œuf de grenouille parfaitement rond, blanc et
> translucide, comme une bulle de gelée claire. Dedans, un tout petit têtard vert olive enroulé en forme
> de C, à la tête ronde et aux deux yeux noirs. La gelée commence à s'ouvrir en haut, dans une douce
> lueur bleue.

---

## Sorts et artéfacts des Oiseaux

Le même format, avec le style des Oiseaux en quelques mots dans le sujet : acier gris clair, tissu rouge,
plumes noires et blanches, or en petites touches, pics de pierre « grise et froide » (en T37, des
montagnes viraient au mauve : l'anti description écarte aussi le violet). La violence se suggère : des
griffures, trois gouttes de sang, jamais d'effusion. Aucun oiseau, pas même une serre ou une tête :
seulement des objets, des plumes et des traces ; chaque anti description dit « no bird ». Une ambiance
par carte : matin clair (le Nid de Guet), crépuscule bleu (l'Autel), lumière dorée du matin (le Cri de
Chasse), orage (Serres Lacérantes), couchant doré (Curée).

### Nid de Guet (`nid_de_guet`)

Artéfact technologique (coût 2, –/1/3) : engagé, il donne +1 de portée à l'une de vos créatures jusqu'à
la fin du tour. Voir plus loin : un nid de guet au sommet d'une aiguille, et sa lunette tournée vers la
vallée. Le nid est dit « vide », et l'anti description écarte l'oiseau, l'oisillon et les œufs, pour que
Perchance n'y pose rien de vivant ; la lunette est posée sur le bord (un détail de moins que le pivot de
T32). Le marais minuscule tout en bas est retiré : un fond plus simple.

Prompt (champ principal) :

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, limited palette. A single object or a small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36 icon cropped from the center; strong value contrast between the subject and the background. Clear morning sky background, pale blue with two white clouds, cold grey stone peaks. In the middle of the image, one empty lookout nest on top of a short rocky spire: a large bowl of woven brown branches bound with light grey steel bands, a red pennant flying on a pole, three black and white feathers caught in the branches. A long steel and gold spyglass rests on the rim, pointing down toward the valley.
```

Anti description (champ des exclusions) :

```
No characters, no gradients, no text, no anti-aliasing, no bird, no chick, no eggs, no animal, no purple, no mauve mountains
```

> En français, pour mémoire. **Prompt** : Pixel art sur une grille de 128×128, gros pixels nets, aplats
> de couleur, palette limitée. Un seul objet ou une petite scène, en grand et centré, qui remplit le
> milieu de l'image et se lit encore en toute petite icône de 36×36 recadrée au centre ; un contraste de
> valeur franc entre le sujet et le fond. Fond de ciel du matin, bleu pâle avec deux nuages blancs, des
> pics de pierre grise et froide. Au milieu de l'image, sur une courte aiguille rocheuse, un seul nid de guet vide : une
> grande coupe de branches brunes tressées, cerclée de bandes d'acier gris clair, un fanion rouge qui
> flotte sur une hampe, trois plumes noires et blanches prises dans les branches. Une longue lunette
> d'approche d'acier et d'or, posée sur le bord, pointe vers le bas, vers la vallée. **Anti
> description** : pas de personnage, pas de dégradés, pas de texte, pas d'anticrénelage, pas d'oiseau,
> pas d'oisillon, pas d'œufs, pas d'animal, pas de violet, pas de montagnes mauves.

### Autel des Serres Lacérantes (`autel_des_serres_lacerantes`)

Artéfact religieux (coût 3, –/1/4) : engagé, il donne +1/0 à l'une de vos créatures jusqu'à la fin du
tour. Le culte des serres, qui rend la force. La serre est une sculpture d'acier, pas une patte : un
objet (l'anti description écarte l'animal vivant et la chair). Un ciel bleu moyen de crépuscule plutôt
qu'un ciel noir ou bleu profond, les pics sombres en bas seulement, des flammes orange plutôt que rouges
sur le tissu rouge, pour que la relique ressorte.

Prompt (champ principal) :

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, limited palette. A single object or a small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36 icon cropped from the center; strong value contrast between the subject and the background. Dusk background: a mid-tone blue sky, dark grey stone peaks at the bottom only. On a grey stone altar draped with bright red cloth stands one relic: a tall light grey steel sculpture of a single raised talon, three curved claws tipped with sharp gold, like an idol. Two bronze braziers burn with orange flames on either side; three black and white feathers lie at the foot of the altar.
```

Anti description (champ des exclusions) :

```
No characters, no gradients, no text, no anti-aliasing, no bird, no living animal, no flesh, no blood, no black sky, no purple
```

> En français, pour mémoire. **Prompt** : Pixel art sur une grille de 128×128, gros pixels nets, aplats
> de couleur, palette limitée. Un seul objet ou une petite scène, en grand et centré, qui remplit le
> milieu de l'image et se lit encore en toute petite icône de 36×36 recadrée au centre ; un contraste de
> valeur franc entre le sujet et le fond. Fond de crépuscule : un ciel bleu de valeur moyenne, des pics
> de pierre gris sombre, en bas seulement. Sur un autel de pierre grise drapé d'un tissu rouge vif se
> dresse une seule relique : une haute sculpture d'acier gris clair en forme de serre levée, trois
> griffes recourbées à la pointe d'or acérée, comme une idole. Deux braseros de bronze brûlent de flammes orange de chaque
> côté ; trois plumes noires et blanches sont posées au pied de l'autel. **Anti description** : pas de
> personnage, pas de dégradés, pas de texte, pas d'anticrénelage, pas d'oiseau, pas d'animal vivant, pas
> de chair, pas de sang, pas de ciel noir, pas de violet.

### Cri de Chasse (`cri_de_chasse`)

Sort rapide (coût 1) : l'une de vos créatures gagne +2/0 jusqu'à la fin du tour. Le signal de la chasse :
un grand cor d'alerte en acier, qui sonne entre les pics. Il remplace la tête de rapace de T33 : pas de
morceau de personnage, et un objet simple et connu. L'anti description écarte la tête d'oiseau, le bec,
la main et la bouche : personne ne souffle dans le cor.

Prompt (champ principal) :

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, limited palette. A single object or a small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36 icon cropped from the center; strong value contrast between the subject and the background. Background of cold grey stone peaks under a clear sky, low golden morning light. One large curved war horn of light grey steel with gold bands and a red cord with a tassel, mounted on a stone pedestal at the edge of a cliff, its wide flared mouth pointing at the sky. Three big rings of sound waves, red and white, burst from the horn's mouth; three black and white feathers fly off in the blast.
```

Anti description (champ des exclusions) :

```
No characters, no gradients, no text, no anti-aliasing, no bird, no bird head, no beak, no animal, no hand, no mouth, no bell, no purple, no mauve mountains
```

> En français, pour mémoire. **Prompt** : Pixel art sur une grille de 128×128, gros pixels nets, aplats
> de couleur, palette limitée. Un seul objet ou une petite scène, en grand et centré, qui remplit le
> milieu de l'image et se lit encore en toute petite icône de 36×36 recadrée au centre ; un contraste de
> valeur franc entre le sujet et le fond. Fond de pics de pierre grise et froide sous un ciel clair,
> lumière dorée et rasante du matin. Un seul grand cor de guerre recourbé, en acier gris clair cerclé
> d'or, une cordelière rouge à pompon, monté sur un socle de pierre au bord d'une falaise, le pavillon
> tourné vers le ciel. Trois grands anneaux d'ondes sonores, rouges et blancs, jaillissent du pavillon ;
> trois plumes noires et blanches s'envolent dans le souffle. **Anti description** : pas de personnage,
> pas de dégradés, pas de texte, pas d'anticrénelage, pas d'oiseau, pas de tête d'oiseau, pas de bec, pas
> d'animal, pas de main, pas de bouche, pas de cloche, pas de violet, pas de montagnes mauves.

### Serres Lacérantes (`serres_lacerantes`)

Sort normal (coût 3) : infligez 2 dégâts à une créature. Un seul coup : trois grandes griffures, sans la
serre qui les fait. Des griffures et trois gouttes, pas d'effusion. À distinguer de Curée (un
tourbillon). L'anti description écarte la serre, la patte et la main, mais pas le mot « claw » : il
désigne aussi les griffures (« claw marks ») qu'on veut voir.

Prompt (champ principal) :

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, limited palette. A single object or a small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36 icon cropped from the center; strong value contrast between the subject and the background. Dark grey storm sky background, dark peaks at the bottom. Three huge parallel claw marks tearing diagonally through the air from top left to bottom right: three long glowing white gashes edged with bright red, a cold glow behind them. Around them fly a few cut reed stems, three black and white feathers and three small drops of blood.
```

Anti description (champ des exclusions) :

```
No characters, no gradients, no text, no anti-aliasing, no talon, no bird foot, no paw, no hand, no bird, no animal, no gore, not more than three marks
```

> En français, pour mémoire. **Prompt** : Pixel art sur une grille de 128×128, gros pixels nets, aplats
> de couleur, palette limitée. Un seul objet ou une petite scène, en grand et centré, qui remplit le
> milieu de l'image et se lit encore en toute petite icône de 36×36 recadrée au centre ; un contraste de
> valeur franc entre le sujet et le fond. Fond de ciel d'orage gris sombre, des pics sombres en bas.
> Trois immenses griffures parallèles qui déchirent l'air en diagonale, du haut à gauche vers le bas à
> droite : trois longues entailles blanches et lumineuses, bordées de rouge vif, une lueur froide
> derrière elles. Autour volent quelques brins de roseau tranchés, trois plumes noires et blanches et
> trois petites gouttes de sang. **Anti description** : pas de personnage, pas de dégradés, pas de texte,
> pas d'anticrénelage, pas de serre, pas de patte d'oiseau, pas de patte, pas de main, pas d'oiseau, pas
> d'animal, pas d'effusion de sang, pas plus de trois griffures.

### Curée (`curee`)

Sort normal (coût 2) : jusqu'à la fin du tour, quand l'attaque de l'une de vos créatures inflige des
dégâts, elle en inflige 1 de plus. La meute qui fond ensemble sur sa proie : un tourbillon de plumes et
de rubans rouges, sans oiseau (Perchance risquerait de dessiner de grands oiseaux, et la vignette
serait celle d'une créature ; l'anti description écarte l'oiseau, les ailes et le bec). Le tourbillon
tourne au milieu du ciel, vu de face : pas de marais, dont le vert, au centre de la vignette, ferait une
carte des Batraciens (l'anti description écarte le marais, l'eau et le vert). Le seul couchant, orange
pâle et doré, pour que le rouge des rubans ressorte ; les pics, sombres, en bas seulement.

Prompt (champ principal) :

```
Pixel art on a 128×128 grid, large clean pixels, flat colors, limited palette. A single object or a small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36 icon cropped from the center; strong value contrast between the subject and the background. Sunset sky background, pale orange and golden, dark grey peaks at the bottom only. One whirlwind of black and white feathers and red cloth ribbons, seen from the front, spinning in a tight spiral in the middle of the sky; at its heart, a tight knot of white feathers, one red ribbon and three small drops of blood.
```

Anti description (champ des exclusions) :

```
No characters, no gradients, no text, no anti-aliasing, no bird, no wings, no beak, no animal, no swamp, no water, no green, no gore
```

> En français, pour mémoire. **Prompt** : Pixel art sur une grille de 128×128, gros pixels nets, aplats
> de couleur, palette limitée. Un seul objet ou une petite scène, en grand et centré, qui remplit le
> milieu de l'image et se lit encore en toute petite icône de 36×36 recadrée au centre ; un contraste de
> valeur franc entre le sujet et le fond. Fond de ciel de couchant, orange pâle et doré, des pics gris
> sombre en bas seulement. Un seul tourbillon de plumes noires et blanches et de rubans de tissu rouge, vu
> de face, qui tourne en spirale serrée au milieu du ciel ; en son cœur, un nœud serré de plumes
> blanches, un ruban rouge et trois petites gouttes de sang. **Anti description** : pas de personnage,
> pas de dégradés, pas de texte, pas d'anticrénelage, pas d'oiseau, pas d'ailes, pas de bec, pas
> d'animal, pas de marais, pas d'eau, pas de vert, pas d'effusion de sang.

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
