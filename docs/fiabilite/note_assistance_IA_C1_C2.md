# Note sur l'assistance IA : C1 à C5

Un assistant IA (Claude, d'Anthropic, via Claude Code) a été utilisé pour cette contribution, à la demande d'Ahmed Moubarak LAHLYAL.

**Réalisé avec l'assistant**

- lecture du dépôt et des travaux de Ruben et Yasmine ;
- rédaction des scripts SQL et PL/SQL, des tests et de la documentation C1-C2 ;
- exécution des tests sur Oracle et enregistrement des sorties ;
- configuration, vérification et documentation de l'environnement `docker/storage-data` ;
- pour C3 : analyse et réécriture de `TRG_CMD_CAPACITE`, tests, preuves, documentation et note à Ruben ;
- pour C4 : conception et exécution de la démonstration à deux sessions, variante non protégée, documentation et passage proposé pour le rapport ;
- pour C5 : analyse de la couverture existante, tests d'erreur et d'annulation, documentation et passage proposé pour le rapport ;
- captures C1 à C5 : l'assistant a lancé les commandes et photographié les fenêtres de terminal par script.

**Défini par Ahmed**

- périmètre, exigences, contrat transactionnel et scénarios de test ;
- règles de travail sur le dépôt.

**Fiabilité des résultats**

Les fichiers de `docs/preuves/ahmed/` sont des sorties réelles, non retouchées. Les tests ont révélé deux erreurs dans la première version du code, corrigées ensuite : un code d'erreur de verrouillage propre à Oracle 26ai et un nom trop long pour Oracle 11g. La revue a ensuite identifié un nettoyage de test trop large, corrigé lui aussi.

Les captures sont des images de fenêtres réelles, sans retouche ; seule la marge vide a été rognée. Les passages du rapport sont des propositions : Ahmed doit les relire et se les approprier.

Pour C3, les tests n'ont été faits qu'avec une seule session, et une limite connue sur `MERGE` est documentée.

Les commits portent l'identité Git d'Ahmed, responsable de cette contribution. Cette attribution ne remplace pas la présente déclaration. La relecture par un autre membre reste à faire.
