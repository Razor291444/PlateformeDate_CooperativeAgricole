#!/usr/bin/env python3
"""a5_courriel_brut.py (Ahmed Moubarak LAHLYAL)

A5 : compare les attributs client du fichier a plat a data/raw/clients.csv, caractere
par caractere. Lecture seule. A lancer depuis la racine du depot :
    python tests/validation/a5_courriel_brut.py
Rend 1 si une difference autre que l'espace initial du courriel est trouvee.
"""
import csv, gzip, io, sys

COLONNES = {"nom": "client_nom", "prenom": "client_prenom", "email": "client_email_source",
            "telephone": "client_telephone", "ville": "client_ville"}
with open("data/raw/clients.csv", encoding="utf-8", newline="") as f:
    brut = {r["id_client"]: r for r in csv.DictReader(f)}
lignes = dict.fromkeys(COLONNES, 0)
clients = {c: set() for c in COLONNES}
autres = 0
with gzip.open("data/processed/a5/a5_commandes_a_plat.csv.gz") as z:
    for r in csv.DictReader(io.TextIOWrapper(z, encoding="utf-8", newline="")):
        source = brut[r["id_client_source"]]
        for c, plat in COLONNES.items():
            if source[c] != r[plat]:
                lignes[c] += 1
                clients[c].add(r["id_client_source"])
                autres += not (c == "email" and source[c].lstrip(" ") == r[plat])
courriels = [r["email"] for r in brut.values() if r["email"]]
print("CSV brut : %d courriels avec espace initial, %d avec espace final"
      % (sum(e.startswith(" ") for e in courriels), sum(e.endswith(" ") for e in courriels)))
for c in COLONNES:
    print("%-10s %4d clients et %4d lignes du fichier a plat different du brut" % (c, len(clients[c]), lignes[c]))
if clients["email"]:
    i = min(clients["email"], key=int)
    print("Exemple, client %s, brut : %r" % (i, brut[i]["email"]))
print("Differences autres que l'espace initial du courriel :", autres)
sys.exit(autres > 0)
