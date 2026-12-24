// D8 : que repond le cluster MongoDB quand un serveur (shard) est arrete ?
db = db.getSiblingDB("coop");

function essayer(titre, requete) {
  const debut = Date.now();
  let resultat;
  try {
    resultat = requete();
  } catch (erreur) {
    resultat = "ERREUR " + erreur.codeName;
  }
  print(titre + " : " + resultat + " (" + (Date.now() - debut) + " ms)");
}

// 1. Deux commandes, rangees par le hachage sur deux serveurs differents
essayer("Commande 555", () => db.cmd_hache.find({ _id: 555 }).maxTimeMS(5000).itcount() + " trouvee");
essayer("Commande 556", () => db.cmd_hache.find({ _id: 556 }).maxTimeMS(5000).itcount() + " trouvee");

// 2. Les commandes 1 a 30000, reponse complete exigee : il faut les trois serveurs
essayer("30000 commandes, complet exige", () => db.cmd_hache.find({ _id: { $lte: 30000 } }, { _id: 1 }).maxTimeMS(5000).itcount());

// 3. La meme question, en acceptant une reponse incomplete (tout en un seul envoi)
essayer("30000 commandes, partiel accepte", function () {
  const reponse = db.runCommand({ find: "cmd_hache", filter: { _id: { $lte: 30000 } }, projection: { _id: 1 }, batchSize: 30001, allowPartialResults: true, maxTimeMS: 5000 });
  return reponse.cursor.firstBatch.length + (reponse.cursor.partialResultsReturned ? " INCOMPLET" : " complet");
});

// 4. Le catalogue, qui n'est pas reparti : il tient sur un seul serveur
essayer("Catalogue des paniers", () => db.catalogue_paniers.find({}, { _id: 1 }).maxTimeMS(5000).itcount());
