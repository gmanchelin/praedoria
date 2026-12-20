"""Mesure des fichiers audio (tableau texte) et, en option, leurs spectrogrammes PNG.

Usage, depuis la racine du projet :
    python -I -B tools/audio/mesurer.py data/audio/sfx/*.wav --png <dossier hors du dépôt>

Colonnes : durée, crête, crête vraie, intensité M max (LUFS), RMS actif, décalage continu,
échantillons écrêtés, silence en tête/queue (ms), centroïde spectral (Hz), niveau du premier et du
dernier échantillon (dB : très bas = pas de clic), corrélation gauche/droite pour un fichier stéréo.
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import audio_lib as al  # noqa: E402


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser()
    parser.add_argument("files", nargs="+")
    parser.add_argument("--png", default="", help="dossier où écrire un spectrogramme par fichier")
    args = parser.parse_args()
    head = (f"{'fichier':38} {'dur s':>6} {'crete':>6} {'tp':>6} {'Mmax':>6} {'rms':>6} {'dc':>8} "
            f"{'ecr':>4} {'tete':>6} {'queue':>6} {'centr':>6} {'deb':>5} {'fin':>5} {'corr':>5}")
    print(head)
    for f in args.files:
        p = Path(f)
        st = al.decode(p, channels=2)
        corr = float(np.corrcoef(st[:, 0], st[:, 1])[0, 1]) if st[:, 0].std() > 0 and st[:, 1].std() > 0 else 1.0
        x = al.decode(p, channels=1)
        # un fichier stéréo se mesure en stéréo ; un mono, comme joué sur les deux haut-parleurs
        mm = al.measure(st if al.native_channels(p) == 2 else x)
        print(f"{p.name[:38]:38} {mm['duree_s']:6.2f} {mm['crete_dbfs']:6.1f} {mm['crete_vraie_dbtp']:6.1f} "
              f"{mm['m_max_lufs']:6.1f} {mm['rms_actif_dbfs']:6.1f} {mm['dc']:8.5f} {mm['ecretes']:4d} "
              f"{mm['silence_tete_ms']:6.1f} {mm['silence_queue_ms']:6.1f} {mm['centroide_hz']:6.0f} "
              f"{mm['attaque_db']:5.0f} {mm['fin_db']:5.0f} {corr:5.2f}")
        if args.png:
            out = Path(args.png)
            out.mkdir(parents=True, exist_ok=True)
            al.spectrogram_png(x[:, 0], out / (p.stem + ".png"), p.name)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
