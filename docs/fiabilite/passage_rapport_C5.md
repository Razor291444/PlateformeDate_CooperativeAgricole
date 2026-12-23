# Passage proposé pour le rapport : erreurs et annulations (C5)

> **Tout ou rien, même en cas d'erreur**
>
> Une commande groupée réserve plusieurs paniers sur plusieurs sites. Si une seule ligne est impossible, tout le groupe est refusé : aucune commande, aucune place et aucune trace d'audit ne subsistent (figure C5_01).
>
> Nous avons aussi provoqué une erreur après l'écriture de la première commande. À ce moment, le groupe, la commande et sa trace existaient dans la transaction. Le package les a tous annulés (figure C5_02), sans toucher aux opérations faites auparavant par l'appelant (figure C5_05). Si la réservation réussit mais que l'appelant fait `ROLLBACK`, tout disparaît également (figure C5_03).
>
> L'annulation métier est différente. Un groupe déjà validé n'est pas supprimé : ses commandes passent à l'état `ANNULEE`, leurs places sont libérées et le journal garde l'ancien et le nouveau statut (figure C5_04). Cette annulation doit se faire en une seule instruction, ou sous un point de sauvegarde, pour ne jamais être partielle.
>
> Les 85 contrôles réussissent sur Oracle 26ai et Oracle 11g. Notre package ne propose pas encore de procédure d'annulation métier ; les tests utilisent une instruction SQL explicite.

**Traces à citer :** `docs/preuves/ahmed/c5/oracle26ai_tests_c5.txt` et `oracle11g_tests_c5.txt`. **Figures et légendes :** [index des captures](../preuves/ahmed/index_captures.md).
