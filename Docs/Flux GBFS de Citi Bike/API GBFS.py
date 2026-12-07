#!/usr/bin/env python3
"""
Collecte d'instantanés du flux GBFS de Citi Bike (station_information + station_status).

Le flux ne conserve pas d'historique : on ajoute donc un instantané toutes les
15 minutes dans UN SEUL fichier JSON (toujours le même, mis à jour à chaque fois).

Chaque station contient : nom, latitude, longitude + les champs de statut
(vélos disponibles, bornes libres, etc.).

Usage :
    python API_GBFS.py                  # boucle infinie, toutes les 15 min
    python API_GBFS.py --once           # un seul instantané (pour cron)
    python API_GBFS.py --latest-only    # le fichier ne garde que le dernier instantané

Dépendances : aucune (bibliothèque standard uniquement).
"""
import argparse
import json
import os
import time
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

DEFAULT_OUT = r"C:\Users\fingx\Documents\University\DB engineering\Complete-ETL-ELT-Pipeline-as-a-Semester-Project\Raw 12-2-2026"
DEFAULT_FILENAME = "citibike_snapshots.json"

GBFS_ROOT = "https://gbfs.citibikenyc.com/gbfs/gbfs.json"
# URLs de secours si la découverte via gbfs.json échoue
FALLBACK = {
    "station_information": "https://gbfs.citibikenyc.com/gbfs/en/station_information.json",
    "station_status": "https://gbfs.citibikenyc.com/gbfs/en/station_status.json",
}


def fetch_json(url, timeout=30):
    req = urllib.request.Request(url, headers={"User-Agent": "citibike-snapshot/1.0"})
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.load(resp)


def discover_feeds():
    """Lit gbfs.json pour trouver les URLs courantes des deux flux."""
    try:
        root = fetch_json(GBFS_ROOT)
        data = root["data"]
        lang = "en" if "en" in data else next(iter(data))
        feeds = {f["name"]: f["url"] for f in data[lang]["feeds"]}
        return {
            "station_information": feeds["station_information"],
            "station_status": feeds["station_status"],
        }
    except Exception as e:
        print(f"[warn] découverte GBFS impossible ({e}), utilisation des URLs de secours")
        return FALLBACK


def build_snapshot():
    """Récupère les deux flux et fusionne nom + position dans chaque station du statut."""
    feeds = discover_feeds()
    now = datetime.now(timezone.utc)

    info = fetch_json(feeds["station_information"])
    status = fetch_json(feeds["station_status"])

    # Nom et position ne sont que dans station_information
    infos = {s["station_id"]: s for s in info["data"]["stations"]}

    stations = []
    for s in status["data"]["stations"]:
        i = infos.get(s["station_id"], {})
        # Ordre : station_name, puis les champs du statut dans leur ordre d'origine,
        # puis lat / lon à la fin
        stations.append({
            "station_name": i.get("name"),
            **s,
            "lat": i.get("lat"),
            "lon": i.get("lon"),
        })

    # On garde la structure d'origine : le flux station_status complet,
    # dont la liste des stations est remplacée par la version enrichie
    status["data"]["stations"] = stations
    return {
        "collected_at_utc": now.isoformat(),
        "station_status": status,
    }


def update_file(path: Path, snapshot: dict, latest_only: bool):
    """Ajoute l'instantané au fichier unique (ou le remplace si latest_only)."""
    path.parent.mkdir(parents=True, exist_ok=True)

    nb_stations = len(snapshot["station_status"]["data"]["stations"])

    if latest_only:
        # Le fichier contient un seul instantané, dans la structure d'origine
        content = snapshot
        total = 1
    else:
        # Le fichier contient une liste d'instantanés, chacun dans la structure d'origine
        snapshots = []
        if path.exists():
            try:
                with open(path, "r", encoding="utf-8") as f:
                    existing = json.load(f)
                # Accepte aussi un ancien fichier contenant un seul instantané
                snapshots = existing if isinstance(existing, list) else [existing]
            except Exception as e:
                print(f"[warn] fichier existant illisible ({e}), il sera recréé")
        snapshots.append(snapshot)
        content = snapshots
        total = len(snapshots)

    # Écriture atomique : on écrit dans un fichier temporaire puis on remplace,
    # pour ne jamais corrompre le fichier si le script est interrompu.
    tmp = path.with_suffix(path.suffix + ".tmp")
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(content, f, ensure_ascii=False, indent=2)
    os.replace(tmp, path)

    print(f"[ok] {path.name} mis à jour — {nb_stations} stations, "
          f"{total} instantané(s) au total")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=DEFAULT_OUT, help="dossier de sortie")
    ap.add_argument("--file", default=DEFAULT_FILENAME, help="nom du fichier JSON unique")
    ap.add_argument("--interval", type=int, default=900, help="secondes entre deux instantanés (défaut 900 = 15 min)")
    ap.add_argument("--once", action="store_true", help="un seul instantané puis quitter")
    ap.add_argument("--latest-only", action="store_true",
                    help="écrase le fichier à chaque fois (ne garde que le dernier instantané)")
    args = ap.parse_args()
    path = Path(args.out) / args.file

    while True:
        start = time.time()
        try:
            update_file(path, build_snapshot(), args.latest_only)
        except Exception as e:
            print(f"[erreur] {e}")
        if args.once:
            break
        # Maintient une cadence régulière malgré la durée de la collecte
        time.sleep(max(0, args.interval - (time.time() - start)))


if __name__ == "__main__":
    main()