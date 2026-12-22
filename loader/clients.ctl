OPTIONS (SKIP=1, ERRORS=0, DIRECT=FALSE)
LOAD DATA
CHARACTERSET AL32UTF8
INFILE 'clients.csv'
INTO TABLE STG_CLIENTS
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
    id_client,
    nom,
    prenom,
    email,
    telephone,
    ville,
    id_ferme,
    date_inscription
)
