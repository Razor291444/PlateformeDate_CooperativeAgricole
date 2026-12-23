-- C7 : meme compte, memes droits, memes requetes, avant puis apres activation
SET FEEDBACK 1
SELECT id_commande, id_panier, nb_places, statut FROM COOP_C7.COMMANDE ORDER BY 1;
SELECT prenom_source AS prenom, email_source, telephone_source FROM COOP_C7.CLIENT_SOURCE;
SELECT COUNT(*) AS trouve_par_courriel FROM COOP_C7.CLIENT_SOURCE
 WHERE email_source = 'camille@example.test';
