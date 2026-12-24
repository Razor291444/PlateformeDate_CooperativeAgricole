# 24/12/2026 : A5, fichier à plat et normalisation

**Demande :** Ahmed Moubarak LAHLYAL, directement sur `main`, pour la tâche A5 seulement.

**Fait**

- Lecture du modèle et du dictionnaire de Ruben, du chargement de Yasmine et des quatre CSV. La case A5 était déjà cochée ; le modèle décrivait la relation à plat, sans fichier ni test.
- Base Oracle 26ai neuve, `coop-a5`, schéma `COOP_A5`, sans lien avec les autres bases.
- Export du fichier à plat, rechargement, tests, décomposition, reconstruction, nettoyage. Seconde exécution complète sur la base d'essai d'A6.

**Constats**

- `id_personne` change d'une installation à l'autre, car le chargement l'attribue sans ordre fixe. Une empreinte sans cette colonne a été ajoutée : elle est la même sur les deux bases.
- Le montant vaut toujours quantité × prix, mais aucune règle ne le dit : dépendance observée, non retenue.
- Seul le siège manque au fichier à plat ; il est dans un complément.

**Reste à faire :** relecture par Ruben et Yasmine. Aucune réunion ni validation collective n'a eu lieu pour cette tâche.

## Assistance IA

Un assistant IA (Claude, d'Anthropic, via Claude Code) a été utilisé, à la demande d'Ahmed.

- **Par l'assistant :** lecture du dépôt, scripts, tests, exécution sur Oracle, captures des fenêtres de terminal par script, schéma, documentation, section LaTeX, commits sous l'identité Git d'Ahmed.
- **Par Ahmed :** périmètre, grain, exigences de démonstration et de test.
- **Repris de Ruben et Yasmine :** règles, schéma, premières dépendances, données chargées.

Les traces et les images sont des sorties réelles ; seule la marge vide des images a été rognée. Le schéma de décomposition est un dessin explicatif. Ahmed doit relire ces textes avant de les reprendre.
