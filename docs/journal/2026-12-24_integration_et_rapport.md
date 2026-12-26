# 23 et 24/12/2026 : fiabilité, sécurité, intégration (Ahmed)

Journal de bord d'Ahmed Moubarak LAHLYAL, membre C. Les tâches A5 et A6 ont leur propre page dans ce dossier.

## 23/12 : C1 à C8

| Sujet | Décision | Impasse ou erreur | Résolution |
|---|---|---|---|
| C1-C2 | Audit dans la transaction, package tout ou rien | Le nettoyage des tests supprimait trop large | Seuls les groupes inscrits par les tests sont supprimés |
| C3 | Refuser les hausses, permettre les baisses | 17 annulations sur 31 refusées à tort par le premier trigger | Contrôle de la variation, pas seulement du total |
| C6 | Vues en lecture seule, un rôle par profil | Un mot de passe spécial cassait le script de création | Saisie par la commande `PASSWORD` d'Oracle |
| C7 | Sécurité par ligne | Absente d'Oracle 11g XE (`ORA-00439`) | Limite documentée |
| C8 | Un seul lanceur, 21 étapes | Reprise possible, à tort, après des comptes créés en partie | Refus, code 4 |

## 24/12 : intégration commune

**Réalisé**

- Fusion de `main`, `Yasmine-Branch` et `l6-distribution` dans `feat/Fiabilité&sécurité`. Deux conflits, dans le README et un `.gitattributes`.
- Installeur étendu à 27 étapes, chargement MongoDB, contrôles des copies.
- Sections LaTeX L4, L5 sécurité et C8, avec leurs annexes.

**Exécuté et validé,** dans des projets Docker neufs : installation complète, MongoDB, accès, panne, C1 à C7, A5, A6, 82 contrôles de reprise.

**Erreurs rencontrées**

| Message ou constat | Cause | Résolution |
|---|---|---|
| `ORA-01741: illegal zero-length identifier`, étape 23 | SQL\*Plus vide son entrée après une saisie masquée | Répondre à chaque invite, une par une |
| `ECART apres nettoyage` | La vue matérialisée devient « à recompiler » à chaque écriture | Contrôles adaptés à ce seul état |
| `donnees du projet modifiees ou empreinte illisible`, C4 à C7 | Ligne vide ajoutée par la nouvelle saisie du mot de passe | Ligne retirée ; données identiques |
| `Input/output error` pendant A5 | Docker arrêté pendant les tests | Redémarrage, nettoyage A5, toutes les suites rejouées |
| Docker Desktop : `initializing Secrets Engine` | Dossier local de socket bloqué | Dossier renommé, aucune donnée perdue |

**Neo4j, ajouté ensuite.** Amine l'a livré pendant l'intégration. Ahmed a autorisé le téléchargement de l'image officielle `neo4j:5.26-community`. Le graphe et la recommandation sont identiques aux valeurs d'Oracle, et toutes les suites ont été rejouées dans un nouveau projet neuf.

| Message ou constat | Cause | Résolution |
|---|---|---|
| `ORA-00937`, étape 26 | Requête de totaux mal écrite | Corrigée ; `reprendre` repart de l'étape 26 |
| `mongos` en mauvaise santé au premier démarrage | Le mode d'emploi attendait un cluster pas encore initialisé | Commande corrigée |
| `all predefined address pools have been fully subnetted` | Trop de réseaux Docker d'essai | Réseau de l'essai `coop-coeur` retiré ; conteneur et volume gardés |

**Disponible, mais pas validé ensemble :** `clients_avec_commandes.json` de Yasmine, vérifié mais non importé dans MongoDB.

**Restant à fournir :** CAP/PACELC, justification de la clé de sharding et texte L6-L7 (Amine) ; captures C1 à C9 complètes et assemblage du rapport (Yasmine) ; relecture de l'ADR-02 et de A5 (Ruben) ; journaux, déclarations IA et revue croisée (tous).

Aucune réunion ni validation collective n'a eu lieu pour cette intégration. C8 reste ouverte.
