// Régions du Burkina Faso
const List<String> regionsBurkinaFaso = [
  'Boucle du Mouhoun',
  'Cascades',
  'Centre',
  'Centre-Est',
  'Centre-Nord',
  'Centre-Ouest',
  'Centre-Sud',
  'Est',
  'Hauts-Bassins',
  'Nord',
  'Plateau-Central',
  'Sahel',
  'Sud-Ouest',
];

// Principales villes par région
const Map<String, List<String>> villesByRegion = {
  'Boucle du Mouhoun': ['Dédougou', 'Nouna', 'Tougan', 'Toma', 'Boromo'],
  'Cascades': ['Banfora', 'Sindou', 'Mangodara', 'Niangoloko'],
  'Centre': ['Ouagadougou', 'Komsilga', 'Saaba', 'Tanghin-Dassouri'],
  'Centre-Est': ['Tenkodogo', 'Koupéla', 'Garango', 'Bittou'],
  'Centre-Nord': ['Kaya', 'Barsalogho', 'Boulsa', 'Bourzanga'],
  'Centre-Ouest': ['Koudougou', 'Réo', 'Léo', 'Sabou'],
  'Centre-Sud': ['Manga', 'Kombissiri', 'Pô', 'Sapouy'],
  'Est': ['Fada N\'Gourma', 'Diapaga', 'Bogandé', 'Gayéri'],
  'Hauts-Bassins': ['Bobo-Dioulasso', 'Houndé', 'Orodara', 'Dano'],
  'Nord': ['Ouahigouya', 'Yako', 'Thiou', 'Gourcy'],
  'Plateau-Central': ['Ziniaré', 'Zorgho', 'Oubritenga', 'Absouya'],
  'Sahel': ['Dori', 'Djibo', 'Gorom-Gorom', 'Sebba'],
  'Sud-Ouest': ['Gaoua', 'Diébougou', 'Batié', 'Kampti'],
};

// Liste de toutes les villes (pour la recherche)
List<String> getAllCities() {
  List<String> allCities = [];
  villesByRegion.forEach((region, cities) {
    allCities.addAll(cities);
  });
  allCities.sort();
  return allCities;
}