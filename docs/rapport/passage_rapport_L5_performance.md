\# Passage proposé pour le rapport : performance (L5)



\*\*Moins de lectures, à résultat identique\*\*



Nous avons mesuré les dix requêtes métier, le résumé des rejets et le contrôle du stock, puis retenu trois requêtes lentes ou très répétées. Le classement mensuel des sites sert à la vue matérialisée. Les mesures sont faites sur Oracle 26ai, avec 369 745 commandes et 22 857 paniers. Les blocs et les durées viennent des plans réels, relevés pendant l'exécution.



| Requête | Changement | Blocs avant | Blocs après | Durée avant | Durée après | Résultat |

|---|---|---:|---:|---:|---:|---|

| Résumé des rejets | Jointure externe | 95 millions | 3 087 | 4 min 02 s | 0,48 s | 354 rejets dans les deux cas |

| Meilleur client par panier | Fonction de fenêtrage | 4 971 | 2 369 | 8,57 s | 0,15 s | 109 349 commandes, 0 différence |

| Quantité vendue d'un panier | Index | 2 266 | 3 | 0,20 s | 0,01 s | 43 paniers dans les deux cas |

| Meilleur site par mois | Vue matérialisée | 2 464 | 2 | 0,44 s | 0,01 s | 78 totaux, 0 différence |



\*\*Résumé des rejets.\*\* Pour presque chaque commande, Oracle relisait toute la table des paniers, soit environ 400 000 lectures complètes. Une jointure externe (`LEFT JOIN`) lit maintenant chaque table une seule fois.



\*\*Meilleur client par panier.\*\* La requête croisait les commandes d'un même panier entre elles et produisait 6,2 millions de lignes intermédiaires. La fonction `MAX(...) OVER (PARTITION BY id\_panier)` calcule le maximum de chaque panier en une seule lecture des commandes. Le gain vient surtout du calcul évité : la durée baisse beaucoup plus que les blocs lus.



\*\*Quantité vendue d'un panier.\*\* Le trigger de capacité lance cette requête à chaque confirmation. Elle lisait toute la table pour trouver 21 lignes. Comme elle était déjà simple, nous ne l'avons pas réécrite : nous avons créé l'index `IX\_CMD\_PANIER\_STATUT` sur `(id\_panier, statut, nb\_places)`. Il contient toutes les colonnes utiles, donc Oracle n'ouvre plus la table. En contrepartie, il occupe 12 Mo, pour une table de 18 Mo, et doit être mis à jour à chaque commande.



\*\*Meilleur site par mois.\*\* La vue matérialisée `MV\_CA\_SITE\_MOIS` enregistre le chiffre d'affaires par site et par mois, soit 78 lignes. Son actualisation complète prend 0,82 s, contre 0,57 s pour la requête d'origine, affichage compris : elle est rentable dès deux consultations entre deux actualisations. Elle s'actualise à la demande. Nous recommandons de le faire chaque nuit, ce qui accepte un chiffre vieux d'un jour au plus.



\*\*Limites.\*\* Les durées dépendent du poste et du cache ; les blocs lus sont plus stables. Le ralentissement des écritures dû à l'index n'est pas mesuré, et l'actualisation de nuit n'est pas programmée. La vue matérialisée n'hérite pas de la sécurité par ligne : tout droit de lecture sur elle montrerait les chiffres de tous les sites.



\*\*Scripts à citer :\*\* `sql/07\_performance/00` à `08`.



\*\*Figures\*\* (dossier `docs/preuves/amine/`) :



| Figure | Fichier |

|---|---|

| Mesure de départ | `l5\_00\_mesure\_requetes.png` |

| Rejets, avant et après | `l5\_01\_rejets\_avant\_2\_plan.png`, `l5\_02\_rejets\_apres\_2\_plan.png` |

| Meilleur client, avant et après | `l5\_03\_q7\_avant.png`, `l5\_04\_q7\_apres.png` |

| Stock, avant et après | `l5\_05\_places\_avant.png`, `l5\_06\_places\_apres.png` |

| Vue matérialisée, avant et après | `l5\_07\_vue\_materialisee\_avant.png`, `l5\_08\_vue\_materialisee\_apres.png` |

