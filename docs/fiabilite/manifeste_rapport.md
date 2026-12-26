# Manifeste du rapport

Ce que le dépôt contient déjà pour le rapport (12 pages au plus hors annexes), et ce qui manque. Yasmine assemble le rapport ; ce fichier sert à coordonner, il ne le remplace pas. État au 26/12/2026, après intégration des branches et de la PR 83 (détail et preuves : [C8, section 6](C8_installation_integree.md#6-contributions-intégrées)).

| Livrable | Texte | Schémas et figures | Preuves | Manque |
|---|---|---|---|---|
| L1 modélisation | [modèle relationnel](../modelisation/02_modele_relationnel.md), [dictionnaire](../modelisation/03_dictionnaire_donnees.md) | [MCD](../modelisation/MCD.png) | `tests/validation/oracle_*.sql`, CI | - |
| L2 chargement, requêtes | [README_L2](../chargement/README_L2.md), [audit](../chargement/audit_B1_B2.md) | [C8_03](../preuves/ahmed/c8/C8_03_chargement_et_controles.png), en complément | `docs/screens/` (Yasmine) ; [contrôles](../preuves/ahmed/c8/oracle26ai_chargement_et_controles.txt) | Captures C1 à C9 avec requête, résultat et connexion dans la même image |
| L3 normalisation | [A5](../rapport/sections/L3_normalisation.tex), [A6](../rapport/sections/L3_denormalisation.tex) | `fig:a5-…`, `fig:a6-…` | `docs/preuves/a5`, `a6`, `amine` | Relecture |
| L4 transactions | [L4_fiabilite.tex](../rapport/sections/L4_fiabilite.tex) | `fig:c1-…` à `fig:c5-…` | `c1/` à `c5/` | Relecture |
| L5 sécurité | [L5_securite.tex](../rapport/sections/L5_securite.tex) | `fig:c6-…`, `fig:c7-…` | `c6/`, `c7/` | Profils à valider |
| L5 performance | [Passage d'Amine](../rapport/passage_rapport_L5_performance.md) | `docs/preuves/amine/l5_*` | idem ; [relance](../preuves/ahmed/c8/C8_16_requetes_optimisees_amine.txt) | Version LaTeX ; mesures de Q7 à refaire ou à dater, car la requête a changé (PR 83) |
| L6 distribution, MongoDB | - | `docs/preuves/amine/l6_*` | idem ; C8_09 à C8_13, C8_21 | **Texte, clé de sharding justifiée, CAP/PACELC** (Amine) |
| L7 NoSQL | - | `docs/preuves/amine/l7_*` | idem ; C8_13, C8_23 | **Texte** (Amine) |
| L8 ADR | [ADR-01](../adr/ADR-01-relationnelle.md) de Ruben, [ADR-02](../adr/ADR-02-commandes-groupees.md) d'Ahmed ([PDF](../adr/ADR-02-commandes-groupees.pdf), 2 pages) | - | Citées dans chaque ADR | Relecture de l'ADR-02 par Ruben ; il reste « Proposé » |
| Installation | [C8_integration.tex](../rapport/sections/C8_integration.tex), [document C8](C8_installation_integree.md) | `fig:c8-…` | `c8/` | À rejouer avec les dernières contributions |
| Déclaration IA | [Note d'Ahmed](note_assistance_IA_C1_C2.md) | - | - | Déclaration des autres membres |
| Journal de bord | [Journaux d'Ahmed](../journal/) | - | - | Journal des autres membres |

**Relire la contribution d'Ahmed.** Un document de relecture réunit ses sections, ses annexes et l'ADR-02 : [contribution_ahmed.pdf](../rapport/contribution_ahmed.pdf). Ce n'est pas le rapport global.

**Longueur.** Corps d'Ahmed : environ deux pages et demie (L4, L5 sécurité, C8), auxquelles s'ajoutent A5 et A6, environ deux pages et leurs figures. À équilibrer dans les 12 pages.

**Intégrer l'ADR-02 au rapport.** Le rapport global n'existe pas encore dans le dépôt. Selon l'outil choisi :

- **Word ou PDF :** insérer les deux pages du [PDF](../adr/ADR-02-commandes-groupees.pdf).
- **LaTeX :** mettre `\newcommand{\ADRdansrapport}{}` avant `\begin{document}`, puis `\input{../adr/ADR-02-commandes-groupees}` dans L8. Le texte n'est pas recopié.

Compiler l'ADR seul, depuis `docs/adr/` : `tectonic ADR-02-commandes-groupees.tex`. Le PDF livré vient de cette commande (Tectonic 0.17.0) et l'inclusion a été essayée dans un document minimal. `latexmk -pdf` devrait aussi convenir, mais n'a pas été essayé. Le fichier Markdown et le fichier LaTeX ont le même texte : les modifier ensemble.

Index des figures d'Ahmed, avec légendes : [index_captures.md](../preuves/ahmed/index_captures.md). Les preuves citées par leur dossier sont dans `docs/preuves/ahmed/`.

Renvois à garder : C4 et C5 citent le package de C2 ; C7 complète la matrice de C6 ; C8 reprend les valeurs C1 à C9 de Yasmine. Ces valeurs portent les mêmes noms que les tâches C1 à C8 d'Ahmed : préciser « contrôle C1 » ou « tâche C1 ».
