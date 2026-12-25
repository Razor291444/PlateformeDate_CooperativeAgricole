OPTIONS (SKIP=1, ERRORS=0, DIRECT=FALSE)
LOAD DATA
CHARACTERSET AL32UTF8
INFILE 'paniers.csv'
INTO TABLE STG_PANIERS
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
    id_panier,
    libelle,
    categorie,
    id_ferme,
    debut,
    duree_minutes,
    capacite,
    prix_unitaire
)
