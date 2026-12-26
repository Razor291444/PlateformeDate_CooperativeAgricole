// D6 : trois collections identiques, une par cle de sharding a comparer.
// Relancer ce script vide les trois collections.
const coop = db.getSiblingDB("coop");
coop.cmd_site.drop();
coop.cmd_site_commande.drop();
coop.cmd_hache.drop();

// Morceaux de 4 Mo au lieu de 128 : nos donnees (environ 70 Mo) sont trop petites sinon.
db.getSiblingDB("config").settings.updateOne({ _id: "chunksize" }, { $set: { value: 4 } }, { upsert: true });

// Cle 1 : le site seul
sh.shardCollection("coop.cmd_site", { id_site: 1 });
// Cle 2 : le site, puis le numero de commande
sh.shardCollection("coop.cmd_site_commande", { id_site: 1, _id: 1 });
// Cle 3 : le numero de commande hache
sh.shardCollection("coop.cmd_hache", { _id: "hashed" });

print("Collections shardees :");
db.getSiblingDB("config").collections.find({ _id: /^coop\./ }).sort({ _id: 1 }).forEach(c => print("  " + c._id + "  cle " + JSON.stringify(c.key)));