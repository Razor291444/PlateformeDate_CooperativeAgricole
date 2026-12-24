# 24/12/2026 : A6, dénormalisation mesurée

**Demande :** Ahmed Moubarak LAHLYAL, directement sur `main`, pour la tâche A6 seulement.

**Fait**

- Lecture du sujet (L3), du modèle, du schéma et du travail d'Amine au commit `5a7e679` de `l5-performance`. Aucune contribution A6 n'existait dans `main`, où la case était déjà cochée.
- Valeurs d'Amine vérifiées dans ses deux captures : toutes confirmées.
- Base Oracle 26ai neuve, `coop-a6`, schéma `COOP_A6`, sans lien avec les autres bases. Les scripts d'Amine y ont été rejoués, puis les scripts A6 exécutés.
- Quatre fichiers d'Amine repris à l'identique ; sa branche n'est ni fusionnée ni modifiée.

**Problèmes rencontrés**

- Le compte d'essai ne pouvait pas lire les plans réels : droits de lecture ajoutés dans la base d'essai, par un script séparé.
- La première version du test d'échec laissait trois vues C6 à recompiler. Le contrôle final de l'installation l'a signalé ; le test les recompile désormais, et tout a été rejoué.
- Les premières exécutions ont servi à régler les scripts et les fenêtres de capture. Les preuves publiées viennent toutes de la dernière exécution photographiée, sauf le contexte et le rejeu des scripts d'Amine, faits avant.

**Ajout du même jour :** le passage du rapport a été converti en section LaTeX (`docs/rapport/sections/`) par l'assistant IA, puis compilé avec Tectonic dans un document d'essai non publié. Aucune mesure n'a été refaite.

**Reste à faire :** relecture par Amine et Ruben ; décision sur la fréquence d'actualisation. Aucune réunion ni validation collective n'a eu lieu pour cette tâche.

## Assistance IA

Un assistant IA (Claude, d'Anthropic, via Claude Code) a été utilisé, à la demande d'Ahmed.

- **Par l'assistant :** lecture du dépôt, scripts A6, tests, exécution sur Oracle, captures des fenêtres de terminal par script, calculs de seuil, rédaction de la documentation et du passage du rapport, commits sous l'identité Git d'Ahmed.
- **Par Ahmed :** choix de la vue d'Amine, périmètre, exigences de mesure, de test et de sécurité.
- **Repris d'Amine :** définition de la vue et mesures d'origine.

Les traces et les images sont des sorties réelles ; seule la marge vide des images a été rognée. Ahmed doit relire ces textes avant de les reprendre. La déclaration pour C1 à C8 et l'ADR-02 est dans la branche `feat/Fiabilité&sécurité` (`docs/fiabilite/note_assistance_IA_C1_C2.md`).
