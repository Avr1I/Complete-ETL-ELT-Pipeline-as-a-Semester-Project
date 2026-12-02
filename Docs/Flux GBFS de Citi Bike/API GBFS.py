#!/usr/bin/env python3
"""
Collecte d'instantanés du flux GBFS de Citi Bike (station_information + station_status).

Le flux ne conserve pas d'historique : on enregistre donc un fichier JSON
par instantané, toutes les 15 minutes.

Usage :
    python collect_citibike.py                  # boucle infinie, toutes les 15 min
    python collect_citibike.py --once           # un seul instantané (pour cron)
    python collect_citibike.py --out data --interval 900

Exemple cron (toutes les 15 min) :
    */15 * * * * /usr/bin/python3 /chemin/collect_citibike.py --once --out /chemin/data

Dépendances : aucune (bibliothèque standard uniquement).
"""
import argparse
import json
import time
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

DEFAULT_OUT = r"C:\Users\fingx\OneDrive\Dokumente\University\DB engineering\Projet-Semestre-SGBD\Docs\Flux GBFS de Citi Bike"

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


def take_snapshot(out_dir: Path, wanted):
    feeds = discover_feeds()
    now = datetime.now(timezone.utc)
    snapshot = {"collected_at_utc": now.isoformat()}
    for name in wanted:
        snapshot[name] = fetch_json(feeds[name])

    # Les noms ne sont que dans station_information : on s'en sert pour
    # ajouter "station_name" en tête de chaque station du statut.
    if "station_status" in wanted:
        info = snapshot.get("station_information") or fetch_json(feeds["station_information"])
        names = {s["station_id"]: s.get("name") for s in info["data"]["stations"]}
        snapshot["station_status"]["data"]["stations"] = [
            {"station_name": names.get(s["station_id"]), **s}
            for s in snapshot["station_status"]["data"]["stations"]
        ]
    out_dir.mkdir(parents=True, exist_ok=True)
    path = out_dir / f"citibike_snapshot_{now.strftime('%Y%m%dT%H%M%SZ')}.json"
    with open(path, "w", encoding="utf-8") as f:
        json.dump(snapshot, f, ensure_ascii=False, indent=2)
    counts = ", ".join(f"{len(snapshot[n]['data']['stations'])} ({n})" for n in wanted)
    print(f"[ok] {path.name} — stations : {counts}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=DEFAULT_OUT, help="dossier de sortie")
    ap.add_argument("--interval", type=int, default=900, help="secondes entre deux instantanés (défaut 900 = 15 min)")
    ap.add_argument("--once", action="store_true", help="un seul instantané puis quitter")
    ap.add_argument(
        "--feeds",
        nargs="+",
        default=["station_status"],
        choices=["station_status", "station_information"],
        help="flux à enregistrer (défaut : station_status uniquement)",
    )
    args = ap.parse_args()
    out_dir = Path(args.out)

    while True:
        start = time.time()
        try:
            take_snapshot(out_dir, args.feeds)
        except Exception as e:
            print(f"[erreur] {e}")
        if args.once:
            break
        # Maintient une cadence régulière malgré la durée de la collecte
        time.sleep(max(0, args.interval - (time.time() - start)))


if __name__ == "__main__":
    main()