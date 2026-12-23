# Manifeste du rapport

Ce que le dépôt contient déjà pour le rapport (12 pages au plus hors annexes), et ce qui manque. Yasmine assemble le rapport ; ce fichier sert à coordonner, il ne le remplace pas. État au 23/12/2026.

| Livrable | Texte | Schémas et figures | Preuves | Manque |
|---|---|---|---|---|
| L1 modélisation | [modèle relationnel](../modelisation/02_modele_relationnel.md), [dictionnaire](../modelisation/03_dictionnaire_donnees.md) | [MCD](../modelisation/MCD.png) | `tests/validation/oracle_*.sql`, CI | - |
| L2 chargement, requêtes | [README_L2](../chargement/README_L2.md), [audit](../chargement/audit_B1_B2.md) | [C8_03](../preuves/ahmed/c8/C8_03_chargement_et_controles.png), en complément | [contrôles](../preuves/ahmed/c8/oracle26ai_chargement_et_controles.txt) | Neuf captures C1 à C9 |
| L3 normalisation | Section 5 du modèle relationnel | - | - | Fichier à plat, dénormalisation et mesure |
| L4 transactions | Documents C1 à C3, passages [C4](passage_rapport_C4.md) et [C5](passage_rapport_C5.md) | C4_02, C4_04, C5_02, C5_04 | `c1/` à `c5/` | Passage C1 à C3 à rédiger |
| L5 sécurité | Passages [C6](passage_rapport_C6.md) et [C7](passage_rapport_C7.md) | C6_01, C6_03, C6_04, C7_04 | `c6/`, `c7/` | - |
| L5 performance | - | - | - | Tout |
| L6 distribution, MongoDB | - | - | - | Tout |
| L7 NoSQL | - | - | - | Tout |
| L8 ADR | [ADR-01](../adr/ADR-01-relationnelle.md) | - | - | Deuxième ADR, avec Ahmed ou Amine |
| Installation | [Passage C8](passage_rapport_C8.md), [document C8](C8_installation_integree.md) | C8_01, C8_02, C8_05, C8_06 | `c8/` | Étapes L5 à L7 |
| Déclaration IA | [Note d'Ahmed](note_assistance_IA_C1_C2.md) | - | - | Déclaration des autres membres |
| Journal de bord | - | - | - | Tout, à dater par chaque membre |

Index des figures d'Ahmed, avec légendes : [index_captures.md](../preuves/ahmed/index_captures.md). Les preuves citées par leur dossier sont dans `docs/preuves/ahmed/`.

Renvois à garder : C4 et C5 citent le package de C2 ; C7 complète la matrice de C6 ; C8 reprend les valeurs C1 à C9 de Yasmine. Ces valeurs portent les mêmes noms que les tâches C1 à C8 d'Ahmed : préciser « contrôle C1 » ou « tâche C1 ».
