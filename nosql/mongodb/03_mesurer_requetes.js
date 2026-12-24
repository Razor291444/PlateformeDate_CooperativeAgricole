// D6 : pour chaque cle, combien de shards MongoDB interroge selon la question.
const coop = db.getSiblingDB("coop");
// Index sur le site, pour comparer a armes egales (les deux autres cles l'ont deja).
coop.cmd_hache.createIndex({ id_site: 1 });

const questions = [
  ["Commande 555", { _id: 555 }],
  ["Commandes de Laval", { id_site: 3 }]
];
["cmd_hache", "cmd_site", "cmd_site_commande"].forEach(nom => {
  print("\n" + nom);
  questions.forEach(([titre, filtre]) => {
    const plan = coop[nom].find(filtre).explain("executionStats");
    const shards = plan.queryPlanner.winningPlan.shards.map(s => s.shardName).sort();
    print("  " + titre.padEnd(18) + " : " + shards.length + " shard(s) interroge(s), " + plan.executionStats.nReturned + " resultat(s)");
  });
});