// D7 : recherche dans le catalogue, avant puis apres la creation d'un index.
// Question : quels paniers de legumes a Angers, a 25 euros maximum, avec des places, des le 1er decembre 2026 ?
const catalogue = db.getSiblingDB("coop").catalogue_paniers;
const filtre = {
  categorie: "légumes",
  "site.ville": "Angers",
  prix: { $lte: 25 },
  debut: { $gte: ISODate("2026-12-01") },
  "places.restantes": { $gt: 0 }
};
const mesurer = titre => {
  const s = catalogue.find(filtre).sort({ debut: 1 }).explain("executionStats").executionStats;
  print(titre + " : " + s.totalDocsExamined + " fiches lues pour " + s.nReturned + " trouvees");
};

catalogue.dropIndexes();
print("Catalogue : " + catalogue.countDocuments() + " paniers");
mesurer("Sans index");
catalogue.createIndex({ categorie: 1, "site.ville": 1, debut: 1, prix: 1 });
mesurer("Avec index");

print("\nLes 5 premiers paniers :");
catalogue.find(filtre).sort({ debut: 1 }).limit(5).forEach(p =>
  print("  " + p.debut.toISOString().slice(0, 16) + "  " + p.libelle + "  " + p.prix + " euros  " + p.places.restantes + " place(s)"));