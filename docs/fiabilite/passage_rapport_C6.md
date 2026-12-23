# Passage proposé pour le rapport : droits d'accès (C6)

> **Chacun ne voit que ce dont il a besoin**
>
> Nous avons défini quatre rôles : analyste, agent de site, opérateur et auditeur. Aucun n'a de droit sur les tables. Chaque rôle passe par des vues en lecture seule, qui n'exposent que les colonnes utiles (figure C6_01).
>
> L'analyste consulte des ventes agrégées et les disponibilités, sans aucune donnée client (figure C6_02). S'il interroge directement la table des clients, Oracle refuse (figure C6_03). L'agent de site voit les commandes et les paniers de son site seulement : avec les mêmes requêtes, les comptes d'Angers et de Laval obtiennent des lignes différentes (figure C6_04). Ni courriel ni téléphone ne leur sont accessibles.
>
> L'opérateur est le seul à pouvoir réserver, et uniquement avec notre package (figure C6_05). Une écriture directe lui est refusée, comme l'appel du package aux autres comptes (figure C6_06). Le package couvre plusieurs sites : nous ne l'avons donc pas donné aux agents de site.
>
> Les droits réels, lus dans le dictionnaire Oracle, correspondent exactement à notre matrice : 13 droits, aucun écart. Les tests utilisent de vraies connexions et réussissent sur Oracle 26ai et 11g (figure C6_07). Une limite demeure sur 11g : un lecteur peut y verrouiller une table, ce que le privilège `READ` empêche sur 26ai.

**Matrice à joindre :** section 2 de [C6_droits_acces.md](C6_droits_acces.md). **Traces à citer :** `docs/preuves/ahmed/c6/oracle26ai_tests_c6.txt` et `oracle11g_tests_c6.txt`. **Figures et légendes :** [index des captures](../preuves/ahmed/index_captures.md).
