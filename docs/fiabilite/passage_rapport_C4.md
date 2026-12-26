# Passage proposé pour le rapport : concurrence (C4)

> **Réserver la dernière place à deux**
>
> Deux clients peuvent demander la dernière place d'un panier au même moment. Nous avons reproduit ce cas avec deux sessions Oracle distinctes, au niveau d'isolation `READ COMMITTED`, dans un compte de démonstration séparé des données du projet.
>
> Dans une variante sans protection, chaque session lit une place restante, puis réserve. Les deux réservations sont validées et le panier compte 6 places confirmées pour une capacité de 5 (figures C4_01 et C4_02).
>
> Avec notre package de commande groupée, la première session verrouille le panier. La seconde attend (figure C4_03). Quand la première valide, la seconde relit le nombre de places et sa demande est refusée avec l'erreur `ORA-20107`. Le panier reste à 5 places sur 5, et le groupe refusé ne laisse ni commande ni trace d'audit (figure C4_04).
>
> Si la première session annule, la seconde obtient la place (figure C4_05). Si la première garde le verrou, la seconde abandonne après 10 secondes avec l'erreur `ORA-20108` (figure C4_06). Le trigger de capacité assure la même protection pour une écriture qui ne passe pas par le package (figure C4_08).
>
> Les cinq scénarios donnent les mêmes résultats sur Oracle 26ai et Oracle 11g. La démonstration porte sur deux sessions ; elle ne constitue pas un test de charge.

**Traces à citer :** `docs/preuves/ahmed/c4/oracle26ai_*.txt` et `oracle11g_*.txt`. **Figures et légendes :** [index des captures](../preuves/ahmed/index_captures.md).
