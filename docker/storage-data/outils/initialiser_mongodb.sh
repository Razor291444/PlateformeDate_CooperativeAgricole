#!/bin/bash
# Initialise le cluster MongoDB sharde, comme init-cluster.sh du kit du cours.
# Peut etre relance sans dommage. Ne cree ni base, ni collection, ni cle de shard.
set -euo pipefail

attendre() {
  for _ in $(seq 1 60); do
    mongosh --quiet --host "$1" --eval 'db.adminCommand({ ping: 1 }).ok' >/dev/null 2>&1 && return
    sleep 2
  done
  echo "ECHEC : $1 ne repond pas. Lancer d'abord : docker compose --profile mongodb up -d" >&2
  exit 1
}

initier() {   # initier <hote:port> <nom du replica set> <est un serveur de configuration>
  attendre "$1"
  mongosh --quiet --host "$1" --eval "
    try { rs.status(); print('Deja initialise : $2'); }
    catch (e) {
      if (e.codeName !== 'NotYetInitialized') throw e;
      const config = { _id: '$2', members: [{ _id: 0, host: '$1' }] };
      if ($3) config.configsvr = true;
      rs.initiate(config);
      print('Initialise : $2');
    }
    while (!db.hello().isWritablePrimary) sleep(500);"
}

initier configsvr1:27017 cfg-rs    true
initier shard1a:27018    shard1-rs false
initier shard2a:27019    shard2-rs false
initier shard3a:27020    shard3-rs false

attendre mongos:27017
mongosh --quiet --host mongos:27017 --eval '
  const presents = db.adminCommand({ listShards: 1 }).shards.map(s => s._id);
  [["shard1-rs", "shard1a:27018"], ["shard2-rs", "shard2a:27019"], ["shard3-rs", "shard3a:27020"]]
    .forEach(([rs, hote]) => { if (!presents.includes(rs)) sh.addShard(rs + "/" + hote); });
  print("Shards : " + db.adminCommand({ listShards: 1 }).shards.map(s => s._id).join(", "));'
