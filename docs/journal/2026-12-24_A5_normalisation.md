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

**Correctif du même jour,** après revue du commit `101b443`

- Nettoyage : il se fiait aux noms des objets. Il vérifie maintenant leur identité avec un registre, et la démonstration refuse les noms déjà pris. Cinq scénarios testés. Un premier essai a révélé qu'Oracle peut redonner le même `OBJECT_ID` à une vue recréée : la date et le texte sont donc vérifiés aussi.
- Dictionnaire : `client_email_source` était décrit à tort comme la valeur brute. L'espace initial de 32 courriels est retiré par SQL\*Loader. Ni le chargement ni les données n'ont été modifiés.
- BCNF : analyse par relation, sur les règles. Exception trouvée dans `CLIENT_SOURCE` pour les courriels présents ; elle touche aussi la 3NF sur ces lignes, ce que la première version ne disait pas clairement. Décomposition essayée sur des copies, non appliquée.
- Fichier à plat inchangé ; anciennes preuves conservées.

**Second correctif du même jour,** après revue du commit `9e5bdea`

- Le test de la décomposition BCNF affichait la comparaison complète, mais n'échouait que pour l'identifiant, la personne et deux règles entre tables. Une différence sur un autre attribut aurait laissé écrire « reconstruite à l'identique ».
- Toutes les comparaisons sont maintenant des assertions. Trois tests négatifs prouvent que le contrôle sait échouer. Le résultat ne change pas : 0 différence.
- Modèle, chargement, fichier à plat et empreintes inchangés.

**Reste à faire :** relecture par Ruben et Yasmine ; avis de Ruben sur la règle du montant et sur la description de `email_source` dans son dictionnaire. Aucune réunion ni validation collective n'a eu lieu pour cette tâche.

## Assistance IA

Un assistant IA (Claude, d'Anthropic, via Claude Code) a été utilisé, à la demande d'Ahmed.

- **Par l'assistant :** lecture du dépôt, scripts, tests, exécution sur Oracle, captures des fenêtres de terminal par script, analyse BCNF, correctifs du nettoyage et du test BCNF, avec leurs tests, schéma, documentation, section LaTeX, commits sous l'identité Git d'Ahmed.
- **Par Ahmed :** périmètre, grain, exigences de démonstration et de test ; revue ayant relevé le nettoyage par nom et l'écart des courriels, puis l'assertion BCNF incomplète.
- **Repris de Ruben et Yasmine :** règles, schéma, premières dépendances, données chargées.

Les traces et les images sont des sorties réelles ; seule la marge vide des images a été rognée. Le schéma de décomposition est un dessin explicatif. Ahmed doit relire ces textes avant de les reprendre.
