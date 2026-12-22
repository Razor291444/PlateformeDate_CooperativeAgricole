OPTIONS (SKIP=1, ERRORS=0, DIRECT=FALSE)
LOAD DATA
CHARACTERSET AL32UTF8
INFILE 'commandes.csv'
INTO TABLE STG_COMMANDES
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
    id_commande,
    id_client,
    id_panier,
    date_commande,
    nb_places,
    montant DECIMAL EXTERNAL,
    statut,
    id_groupe
)
