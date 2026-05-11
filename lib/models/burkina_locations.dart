// Liste des 13 régions du Burkina Faso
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

// Villes par région
const Map<String, List<String>> villesByRegion = {
  'Boucle du Mouhoun': [
    'Dédougou',
    'Nouna',
    'Tougan',
    'Toma',
    'Boromo',
    'Solenzo',
  ],
  'Cascades': [
    'Banfora',
    'Sindou',
    'Mangodara',
    'Niangoloko',
  ],
  'Centre': [
    'Ouagadougou',
    'Kombissiri',
    'Saponé',
    'Ziniaré',
  ],
  'Centre-Est': [
    'Tenkodogo',
    'Koupéla',
    'Ouargaye',
    'Garango',
  ],
  'Centre-Nord': [
    'Kaya',
    'Boussouma',
    'Kongoussi',
    'Boulsa',
  ],
  'Centre-Ouest': [
    'Koudougou',
    'Réo',
    'Saboué',
    'Léo',
    'Ténado',
  ],
  'Centre-Sud': [
    'Manga',
    'Kombissiri',
    'Pô',
  ],
  'Est': [
    'Fada N\'Gourma',
    'Diapaga',
    'Bogandé',
    'Gayéri',
  ],
  'Hauts-Bassins': [
    'Bobo-Dioulasso',
    'Houndé',
    'Dano',
    'Orodara',
  ],
  'Nord': [
    'Ouahigouya',
    'Yako',
    'Gourcy',
    'Thiou',
  ],
  'Plateau-Central': [
    'Ziniaré',
    'Zorgho',
    'Absouya',
  ],
  'Sahel': [
    'Dori',
    'Djibo',
    'Gorom-Gorom',
    'Sebba',
  ],
  'Sud-Ouest': [
    'Gaoua',
    'Diébougou',
    'Batié',
  ],
};

// Fonction pour obtenir toutes les villes
List<String> getAllVilles() {
  List<String> allVilles = [];
  villesByRegion.forEach((region, villes) {
    allVilles.addAll(villes);
  });
  allVilles.sort();
  return allVilles;
}

// Fonction pour obtenir les villes d'une région
List<String> getVillesByRegion(String region) {
  return villesByRegion[region] ?? [];
}