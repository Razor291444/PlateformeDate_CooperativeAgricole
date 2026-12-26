# Note sur l'assistance IA : C1 à C8 et ADR-02

Un assistant IA (Claude, d'Anthropic, via Claude Code) a été utilisé pour cette contribution, à la demande d'Ahmed Moubarak LAHLYAL.

**Réalisé avec l'assistant**

- lecture du dépôt et des travaux de Ruben et Yasmine ;
- rédaction des scripts SQL et PL/SQL, des tests et de la documentation C1-C2 ;
- exécution des tests sur Oracle et enregistrement des sorties ;
- configuration, vérification et documentation de l'environnement `docker/storage-data` ;
- pour C3 : analyse et réécriture de `TRG_CMD_CAPACITE`, tests, preuves, documentation et note à Ruben ;
- pour C4 : conception et exécution de la démonstration à deux sessions, variante non protégée, documentation et passage proposé pour le rapport ;
- pour C5 : analyse de la couverture existante, tests d'erreur et d'annulation, documentation et passage proposé pour le rapport ;
- pour C6 : lecture du sujet et du guide, proposition des profils et de la matrice, scripts de rôles et de vues, tests avec des comptes jetables, documentation et passage proposé pour le rapport ;
- pour C7 : comparaison des mécanismes proposés par le sujet, choix de la sécurité par ligne, scripts, tests, documentation et passage proposé pour le rapport ;
- pour C8 : examen des branches, fusion de l'ADR de Ruben, lanceur d'installation, base neuve, tests, documentation, manifeste et passage proposé pour le rapport ;
- pour l'ADR-02 : lecture des consignes, du code et des preuves, vérification de trois points dans la documentation Oracle, rédaction du texte et mise en page ;
- pour l'intégration du 24/12/2026 : fusion des branches, extension de l'installeur aux parties d'Amine, contrôles des copies, tests d'ensemble, sections LaTeX L4, L5 sécurité et C8, documentation ;
- captures C1 à C8 : l'assistant a lancé les commandes et photographié les fenêtres de terminal par script.

**Défini par Ahmed**

- périmètre, exigences, contrat transactionnel et scénarios de test ;
- règles de travail sur le dépôt.

**Fiabilité des résultats**

Les fichiers de `docs/preuves/ahmed/` sont des sorties réelles, non retouchées. Les tests ont révélé deux erreurs dans la première version du code, corrigées ensuite : un code d'erreur de verrouillage propre à Oracle 26ai et un nom trop long pour Oracle 11g. La revue a ensuite identifié un nettoyage de test trop large, corrigé lui aussi. La revue de C6 a relevé que le script de création de compte copiait le mot de passe dans une chaîne PL/SQL ; il a été réécrit et testé. Le même correctif a été appliqué aux tests C4 et C5, et l'assistant a changé le mot de passe local de `COOP` dans les deux bases, à la demande d'Ahmed, sans l'afficher. Pendant C7, un test C6 d'arrêt brutal s'est révélé peu fiable ; il a été corrigé et relancé. Pendant C8, les essais ont révélé plusieurs erreurs du nouveau lanceur (contrôle des prérequis sauté sans être signalé, connexion à SQL\*Loader, mot de passe trop court accepté) ; elles ont été corrigées avant les résultats publiés, sauf le contrôle du mot de passe, ajouté après l'installation photographiée et testé sur une autre base neuve. La revue de C8 a relevé que la reprise après une création partielle de rôles ou de comptes était documentée à tort comme possible ; le lanceur la refuse désormais. L'assistant a écrit ce correctif, ses tests d'interruption et leur documentation.

L'ADR-02 est une proposition : les appréciations marquées d'un astérisque ne sont pas mesurées, et le seuil de réexamen comme la durée de conservation sont à valider. Ahmed doit le relire, puis Ruben.

Les captures sont des images de fenêtres réelles, sans retouche ; seule la marge vide a été rognée. Les profils et les données visibles par chaque rôle C6, ainsi que le mécanisme retenu pour C7, sont une proposition, à valider par l'équipe. Les passages du rapport sont des propositions : Ahmed doit les relire et se les approprier.

Pendant l'intégration du 24/12/2026, l'assistant s'est trompé trois fois, et les essais l'ont montré. Il envoyait d'avance les trois mots de passe demandés par le script d'Amine : SQL\*Plus n'en gardait qu'un, et l'étape 23 a échoué (`ORA-01741`). En retirant un mot de passe de la ligne de commande, il a ajouté une ligne vide qui faisait échouer à tort les tests C4 à C7. Enfin, ses contrôles prenaient l'état normal de la vue matérialisée pour une erreur. Les trois points sont corrigés et toutes les suites ont été rejouées. L'ajout de Neo4j a révélé deux autres erreurs de l'assistant, une requête de totaux refusée par Oracle et une commande de démarrage de MongoDB qui échouait la première fois, corrigées aussi avant l'essai de référence. Le 26/12/2026, l'assistant a fusionné `main` dans la branche d'Ahmed, corrigé le contrôle de connexion de `executer_non_regression.sh`, écrit un test des corrections de Yasmine et préparé la demande de fusion. Sa première comparaison des exports ne prouvait rien, car l'outil `diff` manquait dans le conteneur ; elle a été refaite par empreinte.

A5 et A6 ont leur propre déclaration, dans `docs/journal/`.

Pour C3, les tests n'ont été faits qu'avec une seule session, et une limite connue sur `MERGE` est documentée.

Les commits portent l'identité Git d'Ahmed, responsable de cette contribution. Cette attribution ne remplace pas la présente déclaration. La relecture par un autre membre reste à faire.
