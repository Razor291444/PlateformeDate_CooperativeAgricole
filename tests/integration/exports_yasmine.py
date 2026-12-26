#!/usr/bin/env python3
"""exports_yasmine.py (Ahmed Moubarak LAHLYAL)

Compare les exports de Yasmine (data/exports/) aux donnees chargees, prises dans le
fichier a plat A5, lui-meme verifie contre Oracle. Lecture seule, sans base.
    python tests/integration/exports_yasmine.py        depuis la racine du depot
"""
import csv, gzip, io, json, sys
from collections import Counter, defaultdict
from decimal import Decimal

SITES = {"2": "angers", "3": "laval", "4": "lemans"}
attendu = defaultdict(set)
stats = defaultdict(lambda: [0, Decimal(0), set(), set()])
courriel = {}
with gzip.open("data/processed/a5/a5_commandes_a_plat.csv.gz") as z:
    for r in csv.DictReader(io.TextIOWrapper(z, encoding="utf-8", newline="")):
        attendu[r["panier_site_id"]].add((r["id_commande"], r["id_client_source"], r["id_panier"], r["id_groupe"],
            r["commande_date"], r["commande_nb_places"], Decimal(r["commande_montant"]), r["commande_statut"]))
        s = stats[r["id_personne"]]
        courriel[r["id_personne"]] = r["personne_courriel_normalise"] or None
        s[0] += 1; s[1] += Decimal(r["commande_montant"]); s[2].add(r["panier_site_id"]); s[3].add(r["panier_categorie"])
ko = 0
for site, nom in SITES.items():
    with open("data/exports/par_site/commandes_site_%s.csv" % nom, encoding="utf-8", newline="") as f:
        lignes = [(l[0], l[1], l[2], l[3], l[4], l[5], Decimal(l[6]), l[7]) for l in list(csv.reader(f))[1:]]
    manque, trop = len(attendu[site] - set(lignes)), len(set(lignes) - attendu[site])
    ko += manque + trop + (len(lignes) != len(attendu[site]))
    print("commandes_site_%-7s %6d lignes, %d manquantes, %d en trop" % (nom, len(lignes), manque, trop))
# id_personne change a chaque chargement : la comparaison porte sur le courriel et les statistiques.
def cle(c, n, m, s, k): return (c, n, Decimal(str(m)), s, k)
voulu = Counter(cle(courriel[p], v[0], v[1], len(v[2]), len(v[3])) for p, v in stats.items())
with open("data/exports/mongodb/clients_avec_commandes.json", encoding="utf-8") as f:
    docs = [json.loads(l) for l in f if l.strip()]
eu = Counter(cle(d["email"], d["nb_commandes"], d["montant_total"], d["nb_sites"], d["nb_categories"]) for d in docs)
d = sum(((voulu - eu) + (eu - voulu)).values()); ko += d
print("clients_avec_commandes.json %d documents, %d differences (hors id_personne)" % (len(docs), d))
print("Champs personnels dans cet export : email" if any(x["email"] for x in docs) else "Aucun courriel")
print("EXPORTS YASMINE : " + ("ECART" if ko else "conformes aux donnees chargees"))
sys.exit(ko > 0)
