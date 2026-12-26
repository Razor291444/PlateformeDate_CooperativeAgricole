# Journal du 26/12/2026 : préparer la fusion vers `main`

Journal de bord d'Ahmed Moubarak LAHLYAL, membre C.

**Réalisé**

- `main` (PR 83 de Yasmine) fusionnée dans `feat/Fiabilité&sécurité`, sans conflit. Ses fichiers sont repris à l'identique.
- Contrôle de connexion de `executer_non_regression.sh` corrigé.
- Nouveau test des corrections de Yasmine : `tests/integration/executer_corrections_chargement.sh`.
- Installation et suites rejouées dans un projet neuf, `coop-pr` ([résultats et preuves](../fiabilite/C8_installation_integree.md#5-résultats)).

**Constats**

| Constat | Cause | Suite donnée |
|---|---|---|
| Q7 donne un autre résultat pour 325 paniers | Elle cumule maintenant les places par client | Nouvelle requête validée ; mesures d'Amine signalées comme portant sur l'ancienne |
| `SP2-0751` en tête des traces du 24/12 | Un échec de la première connexion était ignoré | Le script s'arrête ; vérifié avec un mot de passe faux et un service absent |
| Première comparaison des exports sans valeur | `diff` n'existe pas dans le conteneur : « 0 différence » s'affichait toujours | Comparaison refaite par empreinte |

**Restant à fournir :** CAP/PACELC, justification de la clé de sharding et texte L6-L7 (Amine) ; assemblage du rapport (Yasmine) ; relecture de l'ADR-02 et de A5 (Ruben) ; journaux, déclarations IA et revue croisée (tous) ; essai sur un autre ordinateur.

Cette fusion n'est pas une relecture collective : aucune n'a encore eu lieu.
