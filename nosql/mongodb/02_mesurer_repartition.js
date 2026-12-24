// D6 : nombre de commandes et de morceaux sur chaque shard, pour les trois cles.
const config = db.getSiblingDB("config");
db.getSiblingDB("admin").aggregate([
  { $shardedDataDistribution: {} },
  { $match: { ns: /^coop\.cmd_/ } },
  { $sort: { ns: 1 } }
]).forEach(c => {
  const total = c.shards.reduce((s, x) => s + Number(x.numOwnedDocuments), 0);
  const uuid = config.collections.findOne({ _id: c.ns }).uuid;
  print("\n" + c.ns + " : " + total + " commandes");
  ["shard1-rs", "shard2-rs", "shard3-rs"].forEach(nom => {
    const x = c.shards.find(s => s.shardName === nom);
    const n = x ? Number(x.numOwnedDocuments) : 0;
    const morceaux = config.chunks.countDocuments({ uuid: uuid, shard: nom });
    print("  " + nom + " : " + String(n).padStart(6) + " commandes, " + (100 * n / total).toFixed(1).padStart(5) + " %, " + morceaux + " morceau(x)");
  });
  print("  Repartition terminee : " + (sh.balancerCollectionStatus(c.ns).balancerCompliant ? "oui" : "non, relancer dans une minute"));
});