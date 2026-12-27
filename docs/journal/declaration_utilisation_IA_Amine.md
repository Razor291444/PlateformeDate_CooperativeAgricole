# Déclaration d'utilisation de l'IA : Amine

**Auteur :** Mohamed-Amine, membre D (performance L5, distribution L6, NoSQL L7).

**Outil :** Claude (Anthropic), utilisé du 23 au 27 décembre 2026.

## Pour quoi faire

| Tâche | Ce que l'IA a fait | Ce que j'ai fait |
|---|---|---|
| Scripts SQL, MongoDB et Neo4j | Proposé la plupart des scripts et les a testés sur une base séparée | Construit une partie des requêtes pas à pas, créé les fichiers, tout exécuté sur mon ordinateur |
| Mesures et captures | Indiqué quoi mesurer et vérifié mes résultats | Lancé les mesures et pris toutes les captures |
| Choix techniques | Présenté les options et leurs conséquences | Choisi les requêtes à optimiser, la clé de sharding et le comportement en cas de panne |
| Rapport, ADR-03 et journal | Rédigé les brouillons à partir de mes mesures | Fourni les mesures, les captures et les choix techniques, puis relu tous les textes ; ils restent pour l'essentiel ceux proposés par l'IA |
| Explications | Expliqué les notions et posé des questions de compréhension | Répondu aux questions au fil des étapes et mis en pratique les notions : index, vue matérialisée, fragmentation par site, vue globale, clé de sharding, panne d'un serveur |

## Ce que j'ai gardé et corrigé

- **Gardé :** les scripts dont les résultats correspondaient aux valeurs attendues sur ma base.
- **Corrigé :** les références des clients de Laval et du Mans, qui pointaient vers Angers dans la version que j'avais adaptée.
- **Discuté :** j'ai choisi le numéro haché comme clé MongoDB. L'échange m'a fait préciser son inconvénient : lire un site interroge les trois serveurs.

## Un cas où l'IA s'est trompée

Pour afficher le graphe, l'IA m'a dit d'ouvrir la page de Neo4j et de choisir une connexion sans authentification. En suivant ses instructions, je suis arrivé sur un formulaire qui demandait un mot de passe que je n'avais pas. Je l'ai signalé. L'IA a alors testé la page elle-même et constaté que l'adresse proposée utilisait aussi un mauvais port. Elle a donné la bonne adresse, `bolt://localhost:17687`, et le graphe s'est affiché.

**Ce que j'en retiens :** une instruction qui semble correcte doit être essayée. L'IA n'avait pas testé cette page avant de me la donner.

## Vérifications et responsabilité

- Les captures de `docs/preuves/amine/` viennent de mon ordinateur.
- Les totaux ont été comparés à la base d'origine : 369 745 commandes, 0 différence.
- Aucun mot de passe n'est écrit dans les scripts.
- Je reste responsable du travail rendu sous mon nom.
