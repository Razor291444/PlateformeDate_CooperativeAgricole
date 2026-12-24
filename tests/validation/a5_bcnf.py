#!/usr/bin/env python3
"""a5_bcnf.py (Ahmed Moubarak LAHLYAL)

A5 / L3 : BCNF et 3NF relation par relation, PAR CALCUL sur les dependances issues des
regles metier. Aucune donnee n'est lue : c'est un raisonnement, pas un test du jeu.

Pour chaque relation, toutes les parties X de ses attributs sont essayees (512 au plus).
La fermeture X+ utilise TOUTES les dependances du modele, puis est restreinte a la
relation : c'est la projection exacte. X viole la BCNF si X+ apporte un attribut sans
que X soit une supercle ; il viole aussi la 3NF si cet attribut n'est dans aucune cle.

    python tests/validation/a5_bcnf.py
"""
from itertools import combinations

RELATIONS = {
    "SITE": "id_site nom ville role",
    "PERSONNE": "id_personne courriel_normalise id_personne_parrain",
    "CLIENT_SOURCE": "id_client_source id_site_origine id_personne nom_source prenom_source email_source "
                     "telephone_source ville_source date_inscription_source",
    "PANIER": "id_panier id_site_panier libelle categorie debut duree_minutes capacite prix_unitaire",
    "GROUPE": "id_groupe",
    "COMMANDE": "id_commande id_client_source id_panier id_groupe date_commande nb_places montant statut",
}
# D1 a D6. Les deux roles de SITE gardent des noms distincts, comme dans le fichier a plat.
REGLES = [
    ("id_commande", "id_client_source id_panier id_groupe date_commande nb_places montant statut"),
    ("id_client_source", "id_site_origine id_personne nom_source prenom_source email_source telephone_source "
                         "ville_source date_inscription_source"),
    ("id_personne", "courriel_normalise id_personne_parrain"),
    ("id_panier", "id_site_panier libelle categorie debut duree_minutes capacite prix_unitaire"),
    ("id_site", "nom ville role"),
    ("id_site_origine", "origine_nom origine_ville origine_role"),
    ("id_site_panier", "site_panier_nom site_panier_ville site_panier_role"),
]
# Regle R03, vraie seulement pour les lignes dont le courriel est present
COURRIEL = [("email_source", "courriel_normalise"), ("courriel_normalise", "id_personne")]
# HYPOTHESE, absente des regles : le montant serait toujours calcule
TARIF = [("id_panier nb_places", "montant")]
# Decomposition proposee pour CLIENT_SOURCE
PROPOSITION = {
    "CLIENT (essai)": "id_client_source id_site_origine nom_source prenom_source email_source telephone_source "
                      "ville_source date_inscription_source",
    "COURRIEL (essai)": "email_source id_personne",
}


def fermeture(x, df):
    f, change = set(x), True
    while change:
        change = False
        for g, d in df:
            if set(g.split()) <= f and not set(d.split()) <= f:
                f |= set(d.split())
                change = True
    return f


def analyser(attributs, df):
    r = attributs.split()
    parties = [set(c) for n in range(1, len(r) + 1) for c in combinations(r, n)]
    fermes = [(x, fermeture(x, df) & set(r)) for x in parties]
    cles = []
    for x, f in fermes:                                  # parties triees par taille
        if f == set(r) and not any(c <= x for c in cles):
            cles.append(x)
    premiers = set().union(*cles)
    violations = []
    for x, f in fermes:
        if f != x and f != set(r) and not any(v <= x for v, _ in violations):
            violations.append((x, f - x))
    troisieme = all(d <= premiers for _, d in violations)
    return cles, violations, troisieme


def afficher(titre, relations, df):
    print("\n=== %s ===" % titre)
    for nom, attributs in relations.items():
        cles, violations, troisieme = analyser(attributs, df)
        print("%-17s cle(s) : %-38s BCNF : %-4s 3NF : %s" % (
            nom, " | ".join(", ".join(sorted(c)) for c in cles), "non" if violations else "oui", "oui" if troisieme else "non"))
        for x, d in violations:
            print("%-17s   violation : %s -> %s" % ("", ", ".join(sorted(x)), ", ".join(sorted(d))))


print("A5, analyse BCNF par calcul des fermetures (theorie, sans donnees)")
afficher("1. Regles sans condition : toutes les lignes", RELATIONS, REGLES)
afficher("2. Lignes dont le courriel est present : regle R03 en plus", RELATIONS, REGLES + COURRIEL)
afficher("3. Decomposition proposee, lignes dont le courriel est present", PROPOSITION, REGLES + COURRIEL)
afficher("4. HYPOTHESE non retenue : montant fixe par le panier et la quantite", {"COMMANDE": RELATIONS["COMMANDE"]}, REGLES + TARIF)
