"""Fabrique les sons de `data/audio/` à partir des packs CC0 téléchargés et de `synthese.py`.

Usage, depuis la racine du projet (Python 3.10+, numpy, Pillow, ffmpeg sur le PATH) :
    python -I -B tools/audio/fabriquer_sons.py --sources <dossier des packs> [--png <dossier>] [--seul nom]
puis `godot --headless --path . --import`, et contrôle avec `tools/audio/mesurer.py`.

`--sources` contient un sous-dossier par pack, nommé comme les clés de SOURCES ci-dessous : le
contenu du zip tel quel pour Kenney (page du pack, « Download », « Continue without donating » ;
ex. `<sources>/kenney_casino-audio/Audio/card-slide-1.ogg`), le fichier WAV de la page pour
OpenGameArt. Rien n'est téléchargé par ce script. Les WAV produits sont identiques d'une
fabrication à l'autre ; les Ogg aussi, à version de ffmpeg égale.

Pour changer un son : modifier sa recette dans RECIPES (fichier source, gain, coupe, intensité), le
refabriquer avec `--seul`, et mettre sa ligne de `data/audio/CREDITS.md` à jour.

Pour chaque son : décodage à 44,1 kHz, choix ou mélange des canaux, couches éventuelles, retrait du
continu (passe-haut 30 Hz), coupe du silence en tête et en queue, fondus (pas de clic), gain pour
atteindre l'intensité visée (« M max », voir audio_lib), plafonnée à −3 dBFS de crête, puis écriture
en WAV 16 bits mono (bruitages) ou en Ogg Vorbis stéréo (jingles, musique). Les niveaux visés
suivent la fréquence d'écoute : ce qu'on entend trente fois par match est discret, ce qui est rare
peut être plus fort.

Une musique en boucle garde ses bords intacts (ni filtre, ni coupe du silence, ni fondu). Si sa
recette a un point de reprise (`loop_start`, `loop_end`), la boucle est cousue ici (`bake_loop`) et
le script affiche le `loop_offset` à recopier dans le `.import` du fichier.
"""
from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import audio_lib as al  # noqa: E402
import synthese  # noqa: E402

SR = al.SAMPLE_RATE
PEAK_CEILING_DBFS = -3.0
TRUE_PEAK_CEILING_DBTP = -2.5

# Packs et pages d'origine (licence vérifiée à la source : CC0 pour tous).
SOURCES = {
    "kenney_casino-audio": "https://kenney.nl/assets/casino-audio",
    "kenney_rpg-audio": "https://kenney.nl/assets/rpg-audio",
    "kenney_impact-sounds": "https://kenney.nl/assets/impact-sounds",
    "kenney_interface-sounds": "https://kenney.nl/assets/interface-sounds",
    "kenney_ui-audio": "https://kenney.nl/assets/ui-audio",
    "oga_medieval-victory-theme": "https://opengameart.org/content/medieval-victory-theme",
    "oga_game-over-sad-short-music-clips": "https://opengameart.org/content/game-over-sad-short-music-clips",
    "oga_medieval-the-bards-tale": "https://opengameart.org/content/medieval-the-bards-tale",
    "oga_medieval-battle": "https://opengameart.org/content/medieval-battle",
}


def layer(path: str, gain_db: float = 0.0, offset: float = 0.0, channel: str = "mix",
          start: float | None = None, end: float | None = None) -> dict:
    return {"path": path, "gain_db": gain_db, "offset": offset, "channel": channel,
            "start": start, "end": end}


# Coupe serrée : le son démarre sur son attaque (réactivité), avec une entrée douce de 4 ms.
NEAR_ONSET = {"trim_db": -32.0, "pre_roll": 0.006, "fade_in": 0.004}

# Une recette par fichier produit. target = intensité « M max » visée (LUFS, un son mono étant
# compté comme joué sur les deux haut-parleurs).
RECIPES: dict[str, dict] = {
    # --- Cartes et interface : fréquents, donc discrets et courts ---
    "sfx/carte_piochee": {"layers": [layer("kenney_casino-audio/Audio/card-slide-1.ogg")],
                          "target": -25.0, "max_len": 0.16, "fade_out": 0.06, **NEAR_ONSET},
    "sfx/carte_jouee": {"layers": [layer("kenney_casino-audio/Audio/card-place-1.ogg")],
                        "target": -23.0, "max_len": 0.18, "fade_out": 0.06, **NEAR_ONSET},
    "sfx/bouton": {"layers": [layer("kenney_interface-sounds/Audio/click_001.ogg")],
                   "target": -27.0, "max_len": 0.09, "fade_in": 0.0005, "fade_out": 0.02},
    "sfx/survol": {"layers": [layer("kenney_ui-audio/Audio/rollover5.ogg")],
                   "target": -37.0, "max_len": 0.06, "fade_out": 0.02, **NEAR_ONSET},
    "sfx/phase": {"layers": [layer("kenney_rpg-audio/Audio/cloth4.ogg")],
                  "target": -26.0, "max_len": 0.38, "fade_out": 0.08, "trim_db": -40.0},
    # --- Combat ---
    "sfx/invocation": {"layers": [layer("kenney_rpg-audio/Audio/bookPlace1.ogg")],
                       "target": -19.0, "max_len": 0.25, "fade_out": 0.08, **NEAR_ONSET},
    "sfx/coup_blesse": {"layers": [layer("kenney_impact-sounds/Audio/impactPunch_medium_001.ogg")],
                        "target": -17.0, "max_len": 0.3, "fade_in": 0.001, "fade_out": 0.1},
    # Le choc sur la plaque a une attaque très pointue : le limiteur en rogne 6 dB au plus, pour
    # que le coup paré ne soit pas beaucoup plus faible que le coup qui blesse (et le choc s'en
    # trouve plus sourd, ce qu'on cherche).
    "sfx/coup_sans_degat": {"layers": [layer("kenney_impact-sounds/Audio/impactPlate_medium_004.ogg")],
                            "target": -19.0, "max_len": 0.38, "fade_in": 0.001, "fade_out": 0.15,
                            "limit_db": 6.0},
    # Coup lourd, puis le corps qui tombe (cuir lâché, canal gauche : les deux canaux s'annulent
    # en partie quand on les mélange).
    "sfx/creature_tuee": {"layers": [
        layer("kenney_impact-sounds/Audio/impactPunch_heavy_002.ogg"),
        layer("kenney_rpg-audio/Audio/dropLeather.ogg", gain_db=-10.0, offset=0.08, channel="left"),
    ], "target": -16.0, "max_len": 0.6, "fade_in": 0.001, "fade_out": 0.2, "limit_db": 2.0},
    "sfx/plume": {"layers": [layer("kenney_rpg-audio/Audio/bookFlip2.ogg")],
                  "target": -25.0, "max_len": 0.3, "fade_out": 0.1, "trim_db": -40.0,
                  "lowpass_hz": 7000.0},
    # --- Synthétisés (synthese.py) ---
    "sfx/sort": {"layers": [layer("synth:sort")], "target": -18.0, "max_len": 0.9, "fade_out": 0.15},
    "sfx/poison": {"layers": [layer("synth:poison")], "target": -20.0, "max_len": 0.8, "fade_out": 0.08},
    "sfx/soin": {"layers": [layer("synth:soin")], "target": -20.0, "max_len": 1.2, "fade_out": 0.3},
    "sfx/compteur_objectif": {"layers": [layer("synth:compteur_objectif")],
                              "target": -18.0, "max_len": 0.75, "fade_out": 0.25},
    # --- Jingles et musique (stéréo, Ogg Vorbis) ---
    # Victoire : l'introduction du thème de RandomMind (0 à 6,75 s), qui retombe d'elle-même vers
    # 6,1 s ; la reprise attaque à 6,85 s, hors de l'extrait.
    "victoire": {"layers": [layer("oga_medieval-victory-theme/victory.wav", start=0.0, end=6.75)],
                 "target": -16.0, "max_len": 6.75, "fade_out": 0.5, "stereo": True, "trim_db": -60.0},
    # Défaite : la phrase de Robin Lamb (do mineur, do-ré-mib-fa-ré-do), coupée pendant le do tenu
    # final avec un long fondu.
    "defaite": {"layers": [layer("oga_game-over-sad-short-music-clips/sadending1.wav", start=0.0, end=6.6)],
                "target": -17.0, "max_len": 6.6, "fade_out": 1.4, "stereo": True, "trim_db": -60.0},
    # Avant-combat : la version en boucle de « The Bard's Tale » de RandomMind, gardée entière
    # (ni coupe ni fondu : la boucle est faite par l'auteur). Intensité intégrée visée.
    "avant_combat": {"layers": [layer("oga_medieval-the-bards-tale/Loop_The_Bards_Tale.wav")],
                     "target_integrated": -18.0, "stereo": True, "loop": True},
    # Combat : « Medieval: Battle » de RandomMind, 105 bpm en 4/4 (une mesure = 100 800 échantillons ;
    # la mesure n commence à 2,019 s + n × 2,286 s). La pièce : une anacrouse (0 à 2 s), une intro de
    # trois mesures sur l'accord de do (mesures 0 à 2), une partie A (3 à 18), une transition (19), une
    # partie B sur d'autres accords (20 à 26), la cadence (27, 28) et l'accord final (29), puis le
    # silence. La boucle joue tout, de la mesure 0 jusqu'à juste avant l'accord final : la cadence
    # retombe sur le do qui ouvre l'intro (accord final et mesure 0 : similarité harmonique 0,90 ; une
    # boucle dans le corps sauterait de B en A sans transition, ou laisserait B de côté). Les deux
    # points sont 12 ms avant l'attaque de leur mesure, et séparés de 29 mesures moins 16 échantillons :
    # l'écart des deux attaques, mesuré par corrélation. Les 40 dernières ms se fondent dans ce qui
    # précède la mesure 0 (bake_loop). Même intensité intégrée que la musique d'avant-combat.
    "battle_music": {"layers": [layer("oga_medieval-battle/battle.wav")],
                     "target_integrated": -18.0, "stereo": True, "loop": True,
                     "loop_start": 89_267, "loop_end": 89_267 + 2_923_184, "loop_crossfade": 0.04},
}


def _highpass_30(x: np.ndarray) -> np.ndarray:
    """Passe-haut Butterworth d'ordre 2 à 30 Hz (retire le continu et les grondements inutiles)."""
    f0, q = 30.0, 1.0 / math.sqrt(2.0)
    w0 = 2.0 * math.pi * f0 / SR
    alpha = math.sin(w0) / (2.0 * q)
    cw = math.cos(w0)
    a0 = 1.0 + alpha
    b = np.array([(1.0 + cw) / 2.0, -(1.0 + cw), (1.0 + cw) / 2.0]) / a0
    a = np.array([1.0, -2.0 * cw / a0, (1.0 - alpha) / a0])
    return al._apply_biquads_fft(x, SR, [(b, a)])


def load_layer(sources: Path, spec: dict, stereo: bool) -> np.ndarray:
    path = spec["path"]
    if path.startswith("synth:"):
        x = synthese.GENERATEURS[path[6:]]()[:, None]
        x = np.repeat(x, 2, axis=1) if stereo else x
    else:
        st = al.decode(sources / path, channels=2)
        if spec["channel"] == "left":
            x = st[:, :1]
        elif spec["channel"] == "right":
            x = st[:, 1:]
        elif stereo:
            x = st
        else:
            x = st.mean(axis=1, keepdims=True)
        if stereo and x.shape[1] == 1:
            x = np.repeat(x, 2, axis=1)
    if spec["start"] is not None or spec["end"] is not None:
        s = int((spec["start"] or 0.0) * SR)
        e = int(spec["end"] * SR) if spec["end"] is not None else len(x)
        x = x[s:e]
    return x * 10.0 ** (spec["gain_db"] / 20.0)


def mix_layers(sources: Path, recipe: dict) -> np.ndarray:
    stereo = recipe.get("stereo", False)
    parts = [(load_layer(sources, s, stereo), s["offset"]) for s in recipe["layers"]]
    length = max(int(off * SR) + len(p) for p, off in parts)
    out = np.zeros((length, parts[0][0].shape[1]))
    for p, off in parts:
        i = int(off * SR)
        out[i:i + len(p)] += p
    return out


def fade(n: int, length_s: float) -> np.ndarray:
    k = max(1, min(n, int(length_s * SR)))
    return 0.5 - 0.5 * np.cos(np.linspace(0.0, math.pi, k))


def shape(x: np.ndarray, recipe: dict) -> np.ndarray:
    """Coupe du silence, fondus d'entrée et de sortie."""
    a, b = al.active_bounds(x, recipe.get("trim_db", -50.0))
    pre = int(recipe.get("pre_roll", 0.003) * SR)
    start = max(0, a - pre)
    end = min(len(x), b + int(0.02 * SR))
    if "max_len" in recipe:
        end = min(end, start + int(recipe["max_len"] * SR))
    y = x[start:end].copy()
    fi = fade(len(y), recipe.get("fade_in", 0.002))
    y[: len(fi)] *= fi[:, None]
    fo = fade(len(y), recipe.get("fade_out", 0.03))[::-1]
    y[len(y) - len(fo):] *= fo[:, None]
    return y


def bake_loop(x: np.ndarray, recipe: dict) -> np.ndarray:
    """Coud la boucle : garde [0, loop_end[ et fond sa dernière tranche (fondu à puissance constante)
    dans ce qui précède loop_start. Le dernier échantillon du fichier est alors celui qui précède
    loop_start : quand la lecture reprend à loop_start, elle enchaîne sans clic ni trou."""
    start, end = recipe["loop_start"], recipe["loop_end"]
    n = int(recipe["loop_crossfade"] * SR)
    y = x[:end].copy()
    ramp = np.arange(1, n + 1) / n * (math.pi / 2.0)
    y[end - n:] = (x[end - n:end] * np.cos(ramp)[:, None]
                   + x[start - n:start] * np.sin(ramp)[:, None])
    return y


def normalise(x: np.ndarray, recipe: dict) -> tuple[np.ndarray, str]:
    if "target_integrated" in recipe:
        current = al.integrated_loudness(x)
        gain_db = recipe["target_integrated"] - current
    else:
        current = float(al.momentary_loudness(x).max())
        gain_db = recipe["target"] - current
    y = x * 10.0 ** (gain_db / 20.0)
    if "limit_db" in recipe:
        overshoot = al.db(float(np.abs(y).max())) - PEAK_CEILING_DBFS
        if overshoot > 0:
            y *= 10.0 ** (-max(0.0, overshoot - recipe["limit_db"]) / 20.0)
            y = al.limit(y, 10.0 ** ((PEAK_CEILING_DBFS - 0.1) / 20.0))
    peak_db = al.db(float(np.abs(y).max()))
    tp_db = al.db(al.true_peak(y))
    over = max(peak_db - PEAK_CEILING_DBFS, tp_db - TRUE_PEAK_CEILING_DBTP, 0.0)
    note = ""
    if over > 0:
        y *= 10.0 ** (-over / 20.0)
        note = f"plafonné à la crête (−{over:.1f} dB sous la cible)"
    return y, note


def build(name: str, recipe: dict, sources: Path, out_root: Path, png: Path | None) -> None:
    x = mix_layers(sources, recipe)
    x = x - x.mean(axis=0)
    if not recipe.get("loop", False):
        # une boucle garde ses bords intacts : le filtre romprait la jointure
        x = _highpass_30(x)
        if "lowpass_hz" in recipe:
            x = al.lowpass(x, recipe["lowpass_hz"])
        x = shape(x, recipe)
    elif "loop_start" in recipe:
        x = bake_loop(x, recipe)
        # une demi-période de plus : Godot tronque loop_offset × fréquence en un numéro d'échantillon
        print(f"{name:24} : loop_offset={(recipe['loop_start'] + 0.5) / SR:.9f} dans son .import")
    y, note = normalise(x, recipe)
    stereo = recipe.get("stereo", False)
    target = out_root / (name + (".ogg" if stereo else ".wav"))
    target.parent.mkdir(parents=True, exist_ok=True)
    if stereo:
        al.write_ogg(target, y, quality=6 if not recipe.get("loop") else 5)
    else:
        al.write_wav16(target, y, seed=16)
    if png is not None:
        png.mkdir(parents=True, exist_ok=True)
        al.spectrogram_png(al.decode(target, 1)[:, 0], png / (Path(name).name + ".png"), target.name)
    print(f"{name:24} -> {target.name:24} {note}")


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser()
    parser.add_argument("--sources", required=True)
    parser.add_argument("--out", default="data/audio")
    parser.add_argument("--png", default="")
    parser.add_argument("--seul", default="", help="ne fabriquer que ce son (ex. sfx/poison)")
    args = parser.parse_args()
    sources = Path(args.sources)
    png = Path(args.png) if args.png else None
    for name, recipe in RECIPES.items():
        if args.seul and name != args.seul:
            continue
        build(name, recipe, sources, Path(args.out), png)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
