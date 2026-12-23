# Index des captures C1 à C5 (Ahmed)

Ces captures concernent les tâches **C1 à C5 du membre C**. Elles n'ont pas de rapport avec les contrôles C1 à C9 de Yasmine.

Ce sont des images de vraies fenêtres Windows Terminal, prises pendant l'exécution le 23 décembre 2026 sur **Oracle AI Database 26ai Free 23.26.4**. Seule la marge vide autour de la fenêtre a été rognée. Les heures affichées sont en UTC (heure de Paris moins une heure).

Chaque image a sa trace texte de la même exécution (`oracle26ai_…txt`), et l'équivalent sur 11g (`oracle11g_…txt`), dans le même dossier. Les traces de `C4_07` et `C5_06` sont dans `c4/` et `c5/`, fichiers `*_non_regression.txt`. Les tests complets de C5 sont dans `c5/*_tests_c5.txt`.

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
| [c5/C5_01_groupe_refuse.png](c5/C5_01_groupe_refuse.png) | Groupe refusé | 4 places demandées au Mans pour 3 : `ORA-20107` ; rien à Angers ni à Laval, avant tout `ROLLBACK` | Une ligne impossible refuse tout le groupe |
| [c5/C5_02_erreur_pendant_creation.png](c5/C5_02_erreur_pendant_creation.png) | Erreur pendant la création | Au moment de l'erreur : 1 groupe, 1 commande, 1 trace. Après : 0, 0, 0 | Erreur après une première écriture : tout est annulé |
| [c5/C5_03_rollback_appelant.png](c5/C5_03_rollback_appelant.png) | `ROLLBACK` de l'appelant | Groupe présent dans la transaction, absent après `ROLLBACK`, places rendues | L'appelant peut annuler une réservation non validée |
| [c5/C5_04_annulation_metier.png](c5/C5_04_annulation_metier.png) | Annulation métier | 3 commandes `ANNULEE`, places libérées, 3 traces `UPDATE` ; rien n'est supprimé | Annuler un groupe validé en gardant son historique |
| [c5/C5_05_operation_anterieure_preservee.png](c5/C5_05_operation_anterieure_preservee.png) | Opération antérieure | Le groupe échoue ; la commande écrite avant, sa trace et le point de sauvegarde sont intacts | L'échec du groupe ne touche pas au travail de l'appelant |
| [c5/C5_06_non_regression.png](c5/C5_06_non_regression.png) | Non-régression | C1, C2, C3, N1 à N3 et les cinq scénarios C4 relancés avec succès | Tests précédents toujours réussis |

**Pour le rapport :** `C4_02` et `C4_04` suffisent à montrer l'avant et l'après. Les images C4 sont larges ; prévoir une page en paysage. Pour C5, `C5_02` et `C5_04` sont les plus parlantes.
