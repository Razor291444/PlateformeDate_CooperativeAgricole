# Passage proposé pour le rapport : installation reproductible (C8)

> **Remplacé le 24/12/2026** par [`docs/rapport/sections/C8_integration.tex`](../rapport/sections/C8_integration.tex), qui couvre aussi les parties d'Amine. Ce texte décrit la première installation, à 21 étapes. Il est gardé comme historique.

> **Installer tout le projet avec une seule commande**
>
> Le schéma, le chargement et la sécurité ont été écrits par des personnes différentes. Pour vérifier qu'ils fonctionnent ensemble, nous les installons dans une base Oracle 26ai neuve, avec l'image du kit (figure C8_01). Un lanceur exécute 21 étapes dans l'ordre et s'arrête à la première erreur (figure C8_02).
>
> L'ordre compte. Le chargement désactive deux triggers pendant son travail : il passe donc avant l'audit et le contrôle de capacité. Les numéros automatiques partent ensuite du plus grand identifiant chargé. La sécurité par ligne est activée en dernier, une fois les comptes et leurs sites enregistrés.
>
> Après installation, les 370 099 commandes du fichier se répartissent en 369 745 chargées et 354 rejetées, et les neuf valeurs de contrôle sont retrouvées (figure C8_03). Avec les vrais comptes, l'opérateur réserve sur trois sites, une demande impossible est refusée en entier, et chaque agent ne voit que son site (figure C8_05).
>
> Relancer l'installation ne change rien : elle est refusée. Après une coupure, elle reprend si c'est sans risque ; si des rôles, des comptes ou des données ont déjà été créés, elle refuse et demande une base neuve, sans rien effacer. Les données et les comptes sont conservés après un redémarrage (figure C8_06).

À compléter quand les parties distribution, MongoDB et NoSQL seront livrées : cette installation ne les contient pas.

**Traces à citer :** `docs/preuves/ahmed/c8/oracle26ai_installation.txt` et `oracle26ai_tests_metier.txt`. **Figures et légendes :** [index des captures](../preuves/ahmed/index_captures.md).
