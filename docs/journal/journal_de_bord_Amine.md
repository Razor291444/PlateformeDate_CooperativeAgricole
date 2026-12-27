# Journal de bord d'Amine

Mohamed-Amine, membre D : performance (L5), distribution (L6) et NoSQL (L7).

## 23 décembre 2026 : performance (L5)

| Sujet | Décision | Difficulté ou erreur | Résolution |
|---|---|---|---|
| Choix des requêtes | Mesurer d'abord les requêtes métier, puis choisir | Plusieurs lignes vides au premier lancement | Script relancé, tableau complet |
| Résumé des rejets | Réécrire avec une jointure externe | 4 min 02 s et 95 millions de blocs lus | 0,48 s et 3 087 blocs, mêmes 354 rejets |
| Meilleur client par panier | Utiliser une fonction de fenêtrage | 6,2 millions de lignes intermédiaires | 0 différence avec l'ancien résultat |
| Quantité vendue d'un panier | Créer un index | Toute la table était lue | De 2 266 à 3 blocs |
| Meilleur site par mois | Créer une vue matérialisée | Elle doit être actualisée | 78 totaux, 0 différence |
| Passage du rapport | Rédiger une page | Mise en forme abîmée par le Bloc-notes | Fichier corrigé (`68f5016`) |

## 24 décembre 2026 : distribution (L6)

| Sujet | Décision | Difficulté ou erreur | Résolution |
|---|---|---|---|
| Fragments par site | Un schéma Oracle par site, avec des liens et une vue globale | Première capture prise après la copie, donc inutile comme témoin | Capture refaite (`848e497`) |
| Clients | Avec l'accord de Ruben : fiche complète au site d'origine, copie réduite partout | Dans mon script, Laval et Le Mans pointaient encore vers `SITE_ANGERS` | Références corrigées, 20 537 clients retrouvés |
| Panne de Laval | Verrouiller le compte, puis le déverrouiller | `ORA-28000` sur Laval et sur toute la vue globale : erreur attendue | 369 745 commandes retrouvées, 0 différence |
| Lancement du script de panne | - | `SP2-0734` : j'avais mis des guillemets autour du chemin | Guillemets retirés dans SQL*Plus |
| Clé de sharding | Numéro de commande haché | La clé « site » laissait tout sur un seul serveur | 33,3 / 33,3 / 33,4 % avec le numéro haché |
| Panne d'un serveur MongoDB | Refuser pour le paiement et le total ; répondre pour le catalogue et les recommandations | `MaxTimeMSExpired` sur les données du serveur arrêté | Tout revient après le redémarrage |

## 24 décembre 2026 : NoSQL (L7)

| Sujet | Décision | Difficulté ou erreur | Résolution |
|---|---|---|---|
| Choix des moteurs | Avec l'accord du groupe : MongoDB pour le catalogue, Neo4j pour la recommandation | - | - |
| Catalogue | Une fiche par panier et un index | Fichier introuvable : j'étais dans le mauvais dossier | Commande relancée depuis `docker\storage-data` |
| Neo4j | Un fichier Docker séparé | `compose.neo4j.yaml` introuvable : j'avais sauté sa création | Fichier créé, 340 340 achats chargés |
| Affichage du graphe | Pas de mot de passe en local | La page demandait un mot de passe et proposait un mauvais port | Adresse `bolt://localhost:17687` précisée |

## 27 décembre 2026 : rapport

- Lecture de l'intégration d'Ahmed : mes scripts sont dans `main` et ont été relancés dans son installation commune.
- La requête du meilleur client par panier a été modifiée par la PR 83 : mes mesures du 23 décembre portaient sur l'ancienne version. Je l'ai remesurée à la demande du groupe, avec des scripts préparés par l'IA : de 1,22 million à 2 265 blocs et de 9,29 s à 0,66 s, 108 023 lignes, 0 différence. Le rapport utilise ces nouvelles mesures.
- Préparation du passage L6/L7, de ce journal et de ma déclaration d'usage de l'IA avec l'aide de l'IA, puis relecture de tous ces textes.
- ADR-03 sur la répartition par site, rédigé à partir de mes mesures du 24 décembre avec l'aide de l'IA. J'y ajoute une mesure : 6,3 % des commandes viennent d'un client d'un autre site.

## Restant à faire

- Relecture de ma partie par un autre membre.
- Assemblage du rapport par Yasmine.
