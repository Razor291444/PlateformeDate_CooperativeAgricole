# Audit des données — B1 Inspection + B2 Anomalies

**Date** : 22/12/2026  
**Membre** : Yasmine (B)

## B1 — Inspection des 4 CSV

### fermes.csv (4 lignes)
- Colonnes : `id_ferme, nom, ville, role`
- id_ferme : {1, 2, 3, 4} — tous distincts
- Rôles bruts : `siège` (1), `site` (3) → à normaliser en `SIEGE`/`SITE`
- Aucun client ni panier rattaché au siège (id_ferme=1) : normal, le siège administre

### clients.csv (20 537 lignes)
- Colonnes : `id_client, nom, prenom, email, telephone, ville, id_ferme, date_inscription`
- **id_client** : tous uniques, aucun doublon
- **Répartition par site** : Angers (9 307), Laval (4 630), Le Mans (6 600)
- **Emails vides** : 34 clients sans email → chacun = 1 personne distincte
- **Doublons email** : 65 emails apparaissent 2 fois (130 lignes) → déduplication PERSONNE
- **Emails avec espaces** : 32 (ex : ` Eva.durand19346@example.org `)
- **Emails en majuscules** : 65 (ex : `LEA.FRANCOIS6430@EXAMPLE.ORG`)
- **Dates d'inscription** : toutes parsables au format `YYYY-MM-DD`
- **id_ferme invalides** : 0 (tous référencent un site existant)

### paniers.csv (22 857 lignes)
- Colonnes : `id_panier, libelle, categorie, id_ferme, debut, duree_minutes, capacite, prix_unitaire`
- **id_panier** : tous uniques
- **Catégories** : fromage (4 620), fruits (4 596), légumes (4 550), mixte (4 497), viande (4 594)
- **Capacité** : min=20, max=80, moyenne=50.1
- **Prix unitaire** : min=15, max=45, moyenne=30.0
- **Durées** : {45, 60, 90, 120} minutes uniquement
- **id_ferme invalides** : 0

### commandes.csv (370 099 lignes)
- Colonnes : `id_commande, id_client, id_panier, date_commande, nb_places, montant, statut, id_groupe`
- **id_commande** : tous uniques
- **Statuts** : CONFIRMEE (341 033), ANNULEE (29 066)
- **nb_places** : {1, 2, 3} uniquement
- **Montants** : min=-132, max=135
- **Groupes** : 7 603 commandes dans 2 515 groupes distincts ; 362 496 commandes hors groupe
- **id_client invalides** : 0 (tous existent dans clients.csv)

## B2 — Anomalies détectées

### Commandes rejetées (354 au total, sans chevauchement)

| Motif | Nombre | Détail |
|---|---|---|
| PANIER_INEXISTANT | 260 | id_panier > 22857 (hors plage) |
| MONTANT_NEGATIF | 30 | montant = -abs(nb_places × prix_unitaire) |
| DATE_APRES_DEBUT_PANIER | 64 | date_commande postérieure au début du panier |

**Aucun chevauchement** entre les 3 motifs : chaque commande a un seul motif.

Les 30 montants négatifs correspondent exactement à `−(nb_places × prix_unitaire)` : ce sont des inversions de signe, pas des remboursements partiels.

### Anomalies constatées mais non rejetées

| Anomalie | Nombre | Traitement |
|---|---|---|
| Sur-réservation (places confirmées > capacité) | 31 paniers | Chargé tel quel (donnée historique), compté dans C7 |
| Doublons email (même email, 2 inscriptions) | 65 emails (130 lignes) | 2 CLIENT_SOURCE → 1 PERSONNE |
| Emails avec espaces/majuscules | 32 + 65 | Normalisés par LOWER(TRIM()) |

### Fichier de rejets
→ `mon-travail/rejets/commandes_rejetees.csv` (354 lignes + header)
Colonnes : id_commande, id_client, id_panier, date_commande, nb_places, montant, statut, id_groupe, motif_rejet

## Comptages de référence

| Donnée | Valeur |
|---|---|
| Lignes STG_COMMANDES | 370 099 |
| Commandes rejetées | 354 |
| Commandes chargées | 369 745 |
| Personnes distinctes (C1) | 20 472 |
