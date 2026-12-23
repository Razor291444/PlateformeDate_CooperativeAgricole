# Index des captures C1 à C4 (Ahmed)

Ces captures concernent les tâches **C1 à C4 du membre C**. Elles n'ont pas de rapport avec les contrôles C1 à C9 de Yasmine.

Ce sont des images de vraies fenêtres Windows Terminal, prises pendant l'exécution le 23 décembre 2026 sur **Oracle AI Database 26ai Free 23.26.4**. Seule la marge vide autour de la fenêtre a été rognée. Les heures affichées sont en UTC (heure de Paris moins une heure).

Chaque image a sa trace texte de la même exécution (`oracle26ai_…txt`), et l'équivalent sur 11g (`oracle11g_…txt`), dans le même dossier. Les traces de `C4_07` sont dans `c4/*_non_regression.txt`.

| Fichier | Scénario | Ce que l'image démontre | Légende proposée |
|---|---|---|---|
| [c1/C1_01_audit.png](c1/C1_01_audit.png) | Audit | Un `INSERT`, deux `UPDATE` et un `DELETE` laissent quatre traces, avec anciennes et nouvelles valeurs | Journal d'audit : une trace par opération sur `COMMANDE` |
| [c1/C1_02_rollback.png](c1/C1_02_rollback.png) | Audit et `ROLLBACK` | 1 commande et 2 traces dans la transaction, 0 et 0 après `ROLLBACK` | L'annulation retire la commande et ses traces |
| [c2/C2_01_groupe_accepte.png](c2/C2_01_groupe_accepte.png) | Groupe accepté | Un seul groupe, trois commandes à Angers, Laval et Le Mans ; annulées ensuite pour ne rien laisser | Commande groupée sur trois sites |
| [c2/C2_02_groupe_refuse.png](c2/C2_02_groupe_refuse.png) | Groupe refusé | `ORA-20107` à Laval ; mêmes totaux avant et après, rien à Angers | Tout ou rien : un panier trop plein refuse tout le groupe |
| [c3/C3_01_capacite.png](c3/C3_01_capacite.png) | Capacité | 3 places acceptées sur 3, puis `ORA-20003` pour une de plus | Capacité atteinte, puis dépassement refusé |
| [c3/C3_02_annulation_historique.png](c3/C3_02_annulation_historique.png) | Sur-réservation historique | Panier 530, capacité 72 : l'annulation fait passer de 75 à 74 places ; reconfirmer est refusé ; tout est annulé ensuite | Un panier sur-réservé peut diminuer, pas remonter |
| [c4/C4_01_avant_lectures.png](c4/C4_01_avant_lectures.png) | `avant` | A et B, deux SID différents, lisent chacune 1 place restante | Sans protection : deux sessions lisent la même dernière place |
| [c4/C4_02_avant_depassement.png](c4/C4_02_avant_depassement.png) | `avant` | Les deux `COMMIT` passent : 6 places confirmées pour une capacité de 5 | Sans protection : la place est vendue deux fois |
| [c4/C4_03_apres_attente.png](c4/C4_03_apres_attente.png) | `apres` | A garde sa transaction ouverte ; Oracle indique que B attend A | Avec protection : B attend le verrou de A |
| [c4/C4_04_apres_refus.png](c4/C4_04_apres_refus.png) | `apres` | A valide, B reçoit `ORA-20107`, 5 places pour 5, rien de partiel | Avec protection : une seule réservation acceptée |
| [c4/C4_05_rollback_premiere_session.png](c4/C4_05_rollback_premiere_session.png) | `annulation` | A annule, B obtient la place et valide | La place libérée revient à la session en attente |
| [c4/C4_06_delai_verrou.png](c4/C4_06_delai_verrou.png) | `delai` | B abandonne après 10,0 s avec `ORA-20108`, sans réservation partielle | L'attente est limitée à 10 secondes |
| [c4/C4_07_non_regression.png](c4/C4_07_non_regression.png) | Non-régression | C1, C2, C3 et N1 à N3 relancés avec succès | Tests précédents toujours réussis |
| [c4/C4_08_trigger_seul.png](c4/C4_08_trigger_seul.png) | `trigger` (ajout) | Même code non protégé, triggers actifs : B reçoit `ORA-20003` | Le trigger protège aussi une écriture directe |

**Pour le rapport :** `C4_02` et `C4_04` suffisent à montrer l'avant et l'après. Les images C4 sont larges ; prévoir une page en paysage.
