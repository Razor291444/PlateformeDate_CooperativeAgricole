# Passage proposé pour le rapport : dénormalisation (L3)

**Une copie calculée, assumée et mesurée**

Notre modèle est en troisième forme normale : le site d'une commande se trouve dans son panier, pas dans la commande. Comparer les sites mois par mois oblige donc à joindre trois tables et à regrouper 340 714 commandes confirmées à chaque consultation. Nous avons gardé ce modèle comme source de vérité et ajouté une vue matérialisée, `MV_CA_SITE_MOIS`. Elle enregistre le chiffre d'affaires et le nombre de commandes par mois et par site, soit 78 lignes.

| Meilleur site de chaque mois | Calcul direct | Vue matérialisée |
|---|---:|---:|
| Lectures logiques | 2 464 | 2 |
| Temps du plan | 0,44 s | 0,01 s |
| Durée affichée par SQL\*Plus | 0,57 s | 0,02 s |

*Mesures d'Amine, Oracle 26ai. Rejouées sur un autre poste, elles donnent les mêmes lectures (2 464 et 2) et 0,18 s contre 0,02 s dans SQL\*Plus.*

**Même résultat.** Les 78 lignes sont identiques au calcul direct, comparées dans les deux sens.

**Le prix à payer.** La vue et son index occupent 128 Ko. Chaque actualisation refait tout le calcul (0,82 s chez Amine, 0,20 s en médiane sur l'autre poste). La vue devient rentable à partir de deux ou trois consultations entre deux actualisations. Surtout, elle ne se met pas à jour seule : après une commande d'essai de 1 000, le calcul direct a changé, pas la vue, jusqu'à son actualisation. Si une actualisation échoue, les anciens chiffres restent en place, sans alerte.

**Notre règle.** Nous proposons d'actualiser après chaque chargement, puis chaque nuit, et d'afficher la date des chiffres. Cette tâche n'est pas encore programmée. La vue sert au suivi commercial, jamais au calcul des places disponibles. Comme elle échappe à la sécurité par ligne, aucun compte métier n'y a accès.

**Limites.** Une seule session de mesure, pas de test de charge. La vue regroupe par nom de site : deux sites de même nom seraient confondus.

**À citer :** `docs/modelisation/04_denormalisation_mesuree.md`, scripts `sql/05_normalization/01` à `05`.

**Figures**

| Figure | Fichier | Auteur de la mesure |
|---|---|---|
| Avant | `docs/preuves/amine/l5_07_vue_materialisee_avant.png` | Amine |
| Après | `docs/preuves/amine/l5_08_vue_materialisee_apres.png` | Amine |
| Fraîcheur | `docs/preuves/a6/A6_05_fraicheur.png` | Ahmed |
| Échec et accès (annexe) | `docs/preuves/a6/A6_06_echec_et_acces.png` | Ahmed |
