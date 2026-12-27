# Passage proposé pour le rapport : performance (L5)

**Moins de lectures, à résultat identique**

Nous avons mesuré les dix requêtes métier, le résumé des rejets et le contrôle du stock, puis retenu trois requêtes lentes ou très répétées. Le classement mensuel des sites sert à la vue matérialisée. Les mesures sont faites sur Oracle 26ai, avec 369 745 commandes et 22 857 paniers. Les blocs et les durées viennent des plans réels, relevés pendant l'exécution.

| Requête | Changement | Blocs avant | Blocs après | Durée avant | Durée après | Résultat |
|---|---|---:|---:|---:|---:|---|
| Résumé des rejets | Jointure externe | 95 millions | 3 087 | 4 min 02 s | 0,48 s | 354 rejets dans les deux cas |
| Meilleur client par panier | Fonction de fenêtrage | 1,22 million | 2 265 | 9,29 s | 0,66 s | 108 023 lignes, 0 différence |
| Quantité vendue d'un panier | Index | 2 266 | 3 | 0,20 s | 0,01 s | 43 paniers dans les deux cas |
| Meilleur site par mois | Vue matérialisée | 2 464 | 2 | 0,44 s | 0,01 s | 78 totaux, 0 différence |

**Résumé des rejets.** Pour presque chaque commande, Oracle relisait toute la table des paniers, soit environ 400 000 lectures complètes. Une jointure externe (`LEFT JOIN`) lit maintenant chaque table une seule fois.

**Meilleur client par panier.** La requête additionne les places de chaque client dans un panier, puis garde le plus grand total. Pour trouver ce maximum, Oracle recalculait les totaux d'un panier environ 216 000 fois, même avec l'index créé pour la requête suivante. La réécriture les calcule une seule fois, puis la fonction `MAX(SUM(...)) OVER (PARTITION BY id_panier)` retient le plus grand. Ces mesures du 27 décembre portent sur la version corrigée de la requête, avec toutes ses lignes mais sans les libellés. Elles remplacent celles du 23 décembre, faites sur l'ancienne version.

**Quantité vendue d'un panier.** Le trigger de capacité lance cette requête à chaque confirmation. Elle lisait toute la table pour trouver 21 lignes. Comme elle était déjà simple, nous ne l'avons pas réécrite : nous avons créé l'index `IX_CMD_PANIER_STATUT` sur `(id_panier, statut, nb_places)`. Il contient toutes les colonnes utiles, donc Oracle n'ouvre plus la table. En contrepartie, il occupe 12 Mo, pour une table de 18 Mo, et doit être mis à jour à chaque commande.

**Meilleur site par mois.** La vue matérialisée `MV_CA_SITE_MOIS` enregistre le chiffre d'affaires par site et par mois, soit 78 lignes. Son actualisation complète prend 0,82 s, contre 0,57 s pour la requête d'origine, affichage compris : elle est rentable dès deux consultations entre deux actualisations. Elle s'actualise à la demande. Nous recommandons de le faire chaque nuit, ce qui accepte un chiffre vieux d'un jour au plus.

**Limites.** Les durées dépendent du poste et du cache ; les blocs lus sont plus stables. Le ralentissement des écritures dû à l'index n'est pas mesuré, et l'actualisation de nuit n'est pas programmée. La vue matérialisée n'hérite pas de la sécurité par ligne : tout droit de lecture sur elle montrerait les chiffres de tous les sites.

**Scripts à citer :** `sql/07_performance/00` à `10`. Les scripts `03` et `04` portent sur l'ancienne version de la requête du meilleur client.

**Figures** (dossier `docs/preuves/amine/`) :

| Figure | Fichier |
|---|---|
| Mesure de départ | `l5_00_mesure_requetes.png` |
| Rejets, avant et après | `l5_01_rejets_avant_2_plan.png`, `l5_02_rejets_apres_2_plan.png` |
| Meilleur client, avant et après | `l5_09_q7_cumul_avant.png`, `l5_10_q7_cumul_apres.png` |
| Stock, avant et après | `l5_05_places_avant.png`, `l5_06_places_apres.png` |
| Vue matérialisée, avant et après | `l5_07_vue_materialisee_avant.png`, `l5_08_vue_materialisee_apres.png` |

