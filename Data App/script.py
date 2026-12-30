import glob, os, re, subprocess, time
from pathlib import Path
import pyodbc

INTERVALLE = 15 * 60

# Procédures à lancer, dans l'ordre, pour chaque base
ETAPES = {
    "stg": ["EXEC creation_insertion1", "EXEC update_stgStation_state"],
    "ods": [
        "EXEC creation_insertion2",
        "EXEC update_odsStation_state",
        "ALTER TABLE odsRIDE ADD started_hour TIME(3), ended_hour TIME(3)",
        "ALTER TABLE odsWEATHER ADD weather_hour TIME(3)",
        "ALTER TABLE odsTECHNICAL_INCIDENT ADD log_hour TIME(3)",
        "EXEC date_hour_separation",
        "EXEC clean_ods_table",
        "EXEC cleaning_odsStation_state",
    ],
    "dw": ["EXEC create_dw_tables", "EXEC load_dimensions", "EXEC load_facts"],
}


def executer(cn, requete):
    cur = cn.execute(requete)
    while cur.nextset():  # sans cela, certaines erreurs passent inaperçues
        pass


def lire_procedures(base):
    """Extrait les CREATE OR ALTER PROCEDURE du fichier .sql et adapte les chemins."""
    brut = Path(f"/sql/{base.upper()}.sql").read_bytes()
    encodage = "utf-16" if brut[:2] in (b"\xff\xfe", b"\xfe\xff") else "utf-8-sig"
    sql = brut.decode(encodage, errors="replace")
    # Chemins Windows -> dossier /raw du conteneur
    sql = re.sub(r"C:\\Users\\[^'\n]*\\Raw 12-2-2026\\", "/raw/", sql)
    # CODEPAGE n'est pas accepté par SQL Server sous Linux
    sql = re.sub(r",\s*CODEPAGE\s*=\s*'65001'", "", sql)

    procedures = []
    for lot in re.split(r"(?im)^\s*GO\s*;?\s*$", sql):
        debut = re.search(r"(?i)CREATE\s+OR\s+ALTER\s+PROCEDURE", lot)
        if debut:
            procedures.append(lot[debut.start():])
    return procedures


def preparer():
    cn = pyodbc.connect(os.environ["DB_CONN"], autocommit=True)
    for base in ETAPES:
        executer(cn, f"IF DB_ID('{base}') IS NULL CREATE DATABASE {base}")
        executer(cn, f"USE {base}")
        for procedure in lire_procedures(base):
            executer(cn, procedure)
    cn.close()


def collecter():
    script = glob.glob("/etl/**/API*GBFS.py", recursive=True)[0]
    subprocess.run(["python", "-u", script, "--once", "--out", "/raw"], check=True)


def charger():
    cn = pyodbc.connect(os.environ["DB_CONN"], autocommit=True)
    for base, requetes in ETAPES.items():
        executer(cn, f"USE {base}")
        for requete in requetes:
            print(f"[{base}] {requete}")
            executer(cn, requete)
    cn.close()


if __name__ == "__main__":
    pret = False
    while True:
        debut = time.time()
        try:
            if not pret:
                preparer()
                pret = True
            collecter()
            charger()
            print("Chargement terminé")
        except Exception as e:
            print("Échec :", e)
        time.sleep(max(60, INTERVALLE - (time.time() - debut)))
