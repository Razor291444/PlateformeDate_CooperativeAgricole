# Note pour Ruben : remplacement de `TRG_CMD_CAPACITE`

De : Ahmed Moubarak LAHLYAL (membre C). Ton fichier et ta branche ne sont pas modifiés.

**Constat.** Ton trigger bloque bien les nouvelles sur-réservations. Il refuse aussi des opérations qui réduisent un dépassement existant, car il compare seulement le total final à la capacité. Sur les 31 paniers déjà sur-réservés, 17 annulations sur 31 sont refusées, ainsi que toute insertion d'une commande `ANNULEE`.

**Correctif.** `sql/06_transactions/06_c3_trg_cmd_capacite.sql` remplace le trigger sous le même nom. Le total n'est contrôlé que si l'instruction augmente les places confirmées du panier.

| Conservé | Modifié |
|---|---|
| Nom, événements, code `-20003` et message | Calcul de la variation par panier, dans une section `AFTER EACH ROW` |
| Verrou `FOR UPDATE` sur le panier d'arrivée | Contrôle final limité aux paniers dont la variation est positive |
| Tables, colonnes, contraintes et autres triggers | |

**Vérifié** sur Oracle 26ai et 11g : 30 contrôles réussis, contre 8 écarts avec le trigger initial. Détails dans [C3_capacite_paniers.md](C3_capacite_paniers.md).

**À savoir**

- Réexécuter `sql/01_schema/` remet ton trigger initial. Relancer ensuite `08_installer_c3.sql`.

**Proposé, non fait**

- Reprendre cette version dans `01_schema_oracle.sql` et dans la version 11g, si tu es d'accord. Le remplacement séparé deviendrait inutile.
- `TRG_PANIER_GARDE` semble avoir le même comportement : à la lecture, augmenter la capacité d'un panier sur-réservé est refusé tant que la nouvelle capacité ne couvre pas tout le dépassement. Je ne l'ai ni testé ni modifié ; c'est à toi de dire si c'est voulu.
