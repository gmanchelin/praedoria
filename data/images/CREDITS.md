# Crédits des images

## Interface et décor du Marécage (T18a)

- Fichiers : `interface/` (cadres de cartes, dos, emplacements, fenêtres, boutons, icônes, compteurs,
  emblèmes, fonds de portrait) et `decors/marecage.png`.
- Auteur : générées par Claude (IA, Anthropic) avec les scripts de `tools/art/interface/`, pour Praedoria.
- Licence : celle du projet Praedoria.
- Palette : `docs/art/praedoria.gpl`, aucune couleur ajoutée.
- Pour les refaire : `python tools/art/interface/generer.py`, puis vérifier avec
  `python tools/art/interface/verifier.py`.
- Ajouts de T20 (mêmes auteur, licence et palette) : `interface/icones/journal.png` et
  `interface/icones/reglages.png` (les boutons du journal et du menu) ; `decors/marecage.png` suit le
  plateau recentré (dalle et pierre déplacées, mêmes éléments de décor).
- Refaits en T21, selon l'anatomie de la bible (mêmes auteur, licence et palette, aucune couleur
  ajoutée ; scripts `cartes.py`, `cellules.py`, `icones.py` et le nouveau `statuts.py`) : les cadres de
  carte (variantes `_commandant` et `_2lignes` en plus), le dos unique `interface/carte_dos.png` (il
  remplace `carte_dos_batraciens.png` et `carte_dos_oiseaux.png`), les cases et les cartouches de
  `interface/cellules/` (`mini_cout.png`, `zoom_cout.png`, `zoom_pv.png`, `mini_<stat>_<peuple>.png`,
  `zoom_<stat>_<peuple>.png`, `cartouche_double_<peuple>.png`, `cartouche_simple_<peuple>.png` ; les
  anciennes cases `mini_cout_<peuple>`, `mini_vide_<peuple>` et `zoom_vide_<peuple>` sont retirées), les
  icônes `portee` (un œil), `ressource` et `ressource_vide` (le rond orange clair du coût), `poison` (un
  crâne dans un cercle vert) et `hemorragie` (une goutte dans un cercle noir), et les marqueurs animés
  de la carte zoomée, `interface/statuts/poison.png`, `hemorragie.png` (4 images chacun), `vol.png` et
  `engage.png`.

## Particules (T19)

- Fichiers : `particules/plumes.png`, `particules/bulles.png`, `particules/luciole.png`.
- Auteur : générées par Claude (IA, Anthropic) avec `tools/art/particules.py`, pour Praedoria.
- Licence : celle du projet Praedoria.
- Palette : `docs/art/praedoria.gpl`, aucune couleur ajoutée.
- Pour les refaire : `python tools/art/particules.py` (avec `--apercu DOSSIER` pour des aperçus ×8,
  hors du dépôt).

## Cartes, commandants et originaux de Gabriel (T18b)

| Image | Auteur | Source | Licence |
|---|---|---|---|
| `praedoria-art/portrait_crapaud_general.png` (Tritus, uniforme Empire) | Gabriel Manchelin | dessiné par script : `praedoria-art/portrait_crapaud_general.py` | propriété du projet |
| `praedoria-art/portrait_crapaud_oracle.png` (l'Oracle) | Gabriel Manchelin | dessiné par script : `praedoria-art/portrait_crapaud_oracle.py` | propriété du projet |
| `gabarits/*` (gabarits et planches annotées) | Gabriel Manchelin | `gabarits/make_gabarits.py` | propriété du projet |
| `portraits/general_batracien.png`, `portraits/general_batracien_vignette.png` (Tritus redessiné) | Claude (IA, Anthropic), d'après le visage du portrait de Gabriel | `tools/art/portraits/general_batracien.py` | propriété du projet |
| `cartes/crapaud_buffle.png`, `cartes/crapaud_buffle_vignette.png` | Claude (IA, Anthropic) | `tools/art/cartes/crapaud_buffle.py` | propriété du projet |
| `cartes/faucon_pelerin.png`, `cartes/faucon_pelerin_vignette.png` | Claude (IA, Anthropic) | `tools/art/cartes/faucon_pelerin.py` | propriété du projet |
| `portraits/pretresse_du_grand_etang.png`, `portraits/pretresse_du_grand_etang_vignette.png` (Litoria) | Claude (IA, Anthropic) | `tools/art/portraits/pretresse_du_grand_etang.py` | propriété du projet |
| `portraits/seigneur_des_serres.png`, `portraits/seigneur_des_serres_vignette.png` (Eprex) | Claude (IA, Anthropic) | `tools/art/portraits/seigneur_des_serres.py` | propriété du projet |
| `portraits/grand_duc_stratege.png`, `portraits/grand_duc_stratege_vignette.png` (Bubos) | Claude (IA, Anthropic) | `tools/art/portraits/grand_duc_stratege.py` | propriété du projet |
| `cartes/grenouille_sentinelle.png`, `cartes/grenouille_sentinelle_vignette.png` | Claude (IA, Anthropic) | `tools/art/cartes/grenouille_sentinelle.py` | propriété du projet |
| `cartes/crecerelle_eclaireuse.png`, `cartes/crecerelle_eclaireuse_vignette.png` | Claude (IA, Anthropic) | `tools/art/cartes/crecerelle_eclaireuse.py` | propriété du projet |

**Images générées par IA.** Les images signées Claude ont été produites le 20 décembre 2026 par Claude
(IA), qui a écrit les scripts Python de `tools/art/` ; chaque image se régénère à l'identique avec
`python tools/art/build.py <id>`. Ce sont des propositions : Gabriel peut les reprendre ou les redessiner
à la main quand il le souhaite. Steam demande de déclarer le contenu généré par IA : voir `docs/ART.md`,
section 10.
