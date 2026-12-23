# Index des captures C1 à C7 (Ahmed)

Ces captures concernent les tâches **C1 à C7 du membre C**. Elles n'ont pas de rapport avec les contrôles C1 à C9 de Yasmine.

Ce sont des images de vraies fenêtres Windows Terminal, prises pendant l'exécution le 23 décembre 2026 sur **Oracle AI Database 26ai Free 23.26.4**. Seule la marge vide autour de la fenêtre a été rognée. Les heures affichées sont en UTC (heure de Paris moins une heure).

Chaque image a sa trace texte de la même exécution (`oracle26ai_…txt`), et l'équivalent sur 11g (`oracle11g_…txt`), dans le même dossier. C7 n'existe pas sur 11g : `c7/oracle11g_indisponible.txt` le constate. Les traces de `C7_01` et `C7_04` viennent d'une réexécution faite juste après les captures. Les traces de `C4_07` et `C5_06` sont dans `c4/` et `c5/`, fichiers `*_non_regression.txt`. Les tests complets de C5 et C6 sont dans `c5/*_tests_c5.txt` et `c6/*_tests_c6.txt`. Pour `C6_09`, voir `c4/`, `c5/` et `c6/`, fichiers `*_correctif_comptes.txt` (même exécution). `C6_08` montre une version antérieure du script de création de compte. Pour `C6_08`, voir `c6/*_correctif_mdp_1_avant.txt` et `_2_apres.txt` : mêmes tests, exécutés juste avant la capture. Pour `C6_01`, la trace vient de la même commande, relancée juste après la capture.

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
| [c6/C6_01_roles_et_privileges.png](c6/C6_01_roles_et_privileges.png) | Droits installés | 13 droits réels identiques à la matrice ; cinq comptes, un rôle chacun, aucun droit direct | Les droits réels correspondent à la matrice |
| [c6/C6_02_consultation_autorisee.png](c6/C6_02_consultation_autorisee.png) | Analyste, lecture autorisée | Ventes agrégées et disponibilités ; deux vues accessibles, aucune colonne personnelle | L'analyste lit des statistiques sans données client |
| [c6/C6_03_acces_direct_refuse.png](c6/C6_03_acces_direct_refuse.png) | Analyste, accès direct | Tables refusées par `ORA-00942`, même en changeant de schéma courant ; sans son rôle, la vue est refusée aussi | Les tables sources restent inaccessibles |
| [c6/C6_04_restriction_donnees.png](c6/C6_04_restriction_donnees.png) | Agents d'Angers et de Laval | Mêmes requêtes, lignes différentes ; courriel et vue de tous les sites refusés | Chaque agent ne voit que son site |
| [c6/C6_05_package_autorise.png](c6/C6_05_package_autorise.png) | Opérateur, package | Groupe créé à Angers, Laval et Le Mans, sans droit sur les tables | L'opérateur réserve avec le package |
| [c6/C6_06_package_ou_ecriture_refuse.png](c6/C6_06_package_ou_ecriture_refuse.png) | Analyste et opérateur, refus | À gauche, package refusé à l'analyste ; à droite, écritures directes refusées à l'opérateur | Aucun autre chemin d'écriture |
| [c6/C6_07_bilan_tests.png](c6/C6_07_bilan_tests.png) | Bilan | Contrôles de chaque compte, matrice sans écart, aucun compte restant, données du projet inchangées | Tests C6 réussis et environnement nettoyé |
| [c6/C6_08_mots_de_passe.png](c6/C6_08_mots_de_passe.png) | Création de comptes | Apostrophe et caractères spéciaux acceptés, connexion et rôle vérifiés ; refus clairs, sans compte restant ; aucun secret retrouvé | Un mot de passe spécial ne casse ni ne révèle rien |
| [c6/C6_09_synthese_c4_c5_c6.png](c6/C6_09_synthese_c4_c5_c6.png) | Synthèse après le correctif des comptes | C4, C5 et C6 relancés avec des mots de passe propres à chaque compte ; aucun secret retrouvé ; données inchangées | C4, C5 et C6 réussis après la sécurisation des mots de passe |
| [c7/C7_01_configuration.png](c7/C7_01_configuration.png) | Configuration | Oracle 26ai, option présente, quatre politiques actives et conformes, sites autorisés par compte | La sécurité par ligne est active |
| [c7/C7_02_acces_autorise.png](c7/C7_02_acces_autorise.png) | Opérateur, accès autorisé | Réservation sur trois sites avec le package, C7 active ; annulée ensuite | L'usage autorisé continue de fonctionner |
| [c7/C7_03_acces_restreint_ou_refuse.png](c7/C7_03_acces_restreint_ou_refuse.png) | Agent d'Angers, droits abusifs | Une seule commande visible, 0 ligne modifiée ailleurs, `ORA-28115`, package refusé pour Laval | Des droits donnés par erreur ne suffisent plus |
| [c7/C7_04_effet_protection.png](c7/C7_04_effet_protection.png) | Avant et après | Même compte, mêmes requêtes : à gauche 4 commandes et les coordonnées ; à droite 1 commande et des coordonnées vides | L'effet de la sécurité par ligne et du masquage |
| [c7/C7_05_bilan_tests.png](c7/C7_05_bilan_tests.png) | Bilan | C7, puis C1 à C6 et N1 à N3 réussis ; aucun compte C7 restant | C7 ne casse aucune protection précédente |
| [c8/C8_01_environnement_neuf.png](c8/C8_01_environnement_neuf.png) | Environnement neuf | Le volume n'existe pas, puis il est créé ; schéma vide, aucun rôle ni compte métier | La base de départ est vide |
| [c8/C8_02_installation.png](c8/C8_02_installation.png) | Installation | 21 étapes réussies en 98 s ; une deuxième installation est refusée | Tout le projet s'installe en une commande |
| [c8/C8_03_chargement_et_controles.png](c8/C8_03_chargement_et_controles.png) | Chargement | Quatre fichiers chargés, 354 rejets, 0 différence avec le staging, contrôles C1 à C9 retrouvés | Les données installées correspondent aux fichiers |
| [c8/C8_04_objets_et_securite.png](c8/C8_04_objets_et_securite.png) | Objets et sécurité | Objets et triggers valides, 13 droits conformes, quatre politiques actives | L'installation est complète et protégée |
| [c8/C8_05_test_metier_integre.png](c8/C8_05_test_metier_integre.png) | Usage réel | Opérateur, agents, analyste et auditeur avec C7 active ; données identiques après nettoyage | Chaque compte fait son travail, et rien de plus |
| [c8/C8_06_bilan_final.png](c8/C8_06_bilan_final.png) | Bilan | Même empreinte après un redémarrage, tests métier repassés, relance refusée | Les données et les comptes sont conservés |

**Pour le rapport :** `C4_02` et `C4_04` suffisent à montrer l'avant et l'après. Les images C4 sont larges ; prévoir une page en paysage. Pour C5, `C5_02` et `C5_04` sont les plus parlantes ; pour C6, `C6_01`, `C6_03` et `C6_04` ; pour C7, `C7_04` suffit à montrer l'effet ; pour C8, `C8_02` et `C8_05`.
