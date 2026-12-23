# Passage proposé pour le rapport : sécurité par ligne (C7)

> **Une deuxième barrière dans la base elle-même**
>
> Les rôles et les vues limitent ce que chacun voit, mais un droit donné par erreur sur une table suffit à les contourner. Nous avons donc ajouté la sécurité par ligne d'Oracle : la base filtre la table elle-même, quel que soit le chemin utilisé (figure C7_01).
>
> Pour le vérifier, nous avons donné exprès à l'agent d'Angers des droits complets sur la table des commandes. Sans la protection, il lit les 4 commandes de tous les sites, ainsi que les courriels et les téléphones des clients. Avec elle, les mêmes requêtes ne rendent que sa commande, et les coordonnées sont vides (figure C7_04). Ses tentatives sur les commandes de Laval ne touchent aucune ligne, et le package lui refuse une réservation hors de son site (figure C7_03).
>
> L'usage normal ne change pas : l'opérateur, autorisé sur tous les sites, continue de réserver (figure C7_02), et chaque vue donne le même résultat qu'avant.
>
> Cette protection ne s'applique ni au propriétaire du schéma ni aux administrateurs. Elle est disponible dans l'Oracle 26ai du kit, mais pas dans Oracle 11g XE, où seules les vues et les rôles protègent les données.

**Traces à citer :** `docs/preuves/ahmed/c7/oracle26ai_tests_c7.txt` et `oracle11g_indisponible.txt`. **Figures et légendes :** [index des captures](../preuves/ahmed/index_captures.md).
