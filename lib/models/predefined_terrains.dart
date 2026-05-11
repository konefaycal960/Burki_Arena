import 'terrain.dart';

// Terrains populaires prédéfinis au Burkina Faso
List<Map<String, dynamic>> getPredefinedTerrains() {
  return [
    // OUAGADOUGOU
    {
      'name': 'Stade du 4-Août',
      'sport': 'Football',
      'address': 'Avenue Loudun, Ouagadougou',
      'latitude': 12.3714,
      'longitude': -1.5197,
      'city': 'Ouagadougou',
      'region': 'Centre',
      'description': 'Stade national, capacité 35 000 places',
      'isPublic': true,
    },
    {
      'name': 'Complexe Sportif Ouaga 2000',
      'sport': 'Football',
      'address': 'Ouaga 2000, Ouagadougou',
      'latitude': 12.3378,
      'longitude': -1.4643,
      'city': 'Ouagadougou',
      'region': 'Centre',
      'description': 'Terrain moderne avec éclairage',
      'isPublic': true,
    },
    {
      'name': 'Terrain de Gounghin',
      'sport': 'Football',
      'address': 'Gounghin, Ouagadougou',
      'latitude': 12.3889,
      'longitude': -1.5053,
      'city': 'Ouagadougou',
      'region': 'Centre',
      'description': 'Terrain de quartier populaire',
      'isPublic': true,
    },
    {
      'name': 'Palais des Sports',
      'sport': 'Basketball',
      'address': 'Ouaga 2000, Ouagadougou',
      'latitude': 12.3355,
      'longitude': -1.4680,
      'city': 'Ouagadougou',
      'region': 'Centre',
      'description': 'Salle couverte, basket et handball',
      'isPublic': true,
    },
    {
      'name': 'Stade Municipal de Ouagadougou',
      'sport': 'Athlétisme',
      'address': 'Centre-ville, Ouagadougou',
      'latitude': 12.3686,
      'longitude': -1.5275,
      'city': 'Ouagadougou',
      'region': 'Centre',
      'description': 'Piste d\'athlétisme et terrain central',
      'isPublic': true,
    },

    // BOBO-DIOULASSO
    {
      'name': 'Stade de la SONABEL',
      'sport': 'Football',
      'address': 'Bobo-Dioulasso',
      'latitude': 11.1770,
      'longitude': -4.2905,
      'city': 'Bobo-Dioulasso',
      'region': 'Hauts-Bassins',
      'description': 'Stade principal de Bobo, capacité 15 000',
      'isPublic': true,
    },
    {
      'name': 'Complexe Sportif de Kodéni',
      'sport': 'Football',
      'address': 'Kodéni, Bobo-Dioulasso',
      'latitude': 11.1850,
      'longitude': -4.2980,
      'city': 'Bobo-Dioulasso',
      'region': 'Hauts-Bassins',
      'description': 'Terrain moderne avec vestiaires',
      'isPublic': true,
    },
    {
      'name': 'Gymnase Municipal',
      'sport': 'Basketball',
      'address': 'Centre-ville, Bobo-Dioulasso',
      'latitude': 11.1813,
      'longitude': -4.2924,
      'city': 'Bobo-Dioulasso',
      'region': 'Hauts-Bassins',
      'description': 'Salle couverte multisports',
      'isPublic': true,
    },

    // KOUDOUGOU
    {
      'name': 'Stade Municipal de Koudougou',
      'sport': 'Football',
      'address': 'Koudougou',
      'latitude': 12.2529,
      'longitude': -2.3622,
      'city': 'Koudougou',
      'region': 'Centre-Ouest',
      'description': 'Stade régional',
      'isPublic': true,
    },

    // OUAHIGOUYA
    {
      'name': 'Stade Municipal de Ouahigouya',
      'sport': 'Football',
      'address': 'Ouahigouya',
      'latitude': 13.5828,
      'longitude': -2.4214,
      'city': 'Ouahigouya',
      'region': 'Nord',
      'description': 'Terrain synthétique',
      'isPublic': true,
    },

    // BANFORA
    {
      'name': 'Stade de Banfora',
      'sport': 'Football',
      'address': 'Banfora',
      'latitude': 10.6333,
      'longitude': -4.7667,
      'city': 'Banfora',
      'region': 'Cascades',
      'description': 'Stade avec tribune',
      'isPublic': true,
    },

    // DÉDOUGOU
    {
      'name': 'Stade Municipal de Dédougou',
      'sport': 'Football',
      'address': 'Dédougou',
      'latitude': 12.4639,
      'longitude': -3.4606,
      'city': 'Dédougou',
      'region': 'Boucle du Mouhoun',
      'description': 'Terrain en gazon naturel',
      'isPublic': true,
    },

    // FADA N'GOURMA
    {
      'name': 'Stade de Fada N\'Gourma',
      'sport': 'Football',
      'address': 'Fada N\'Gourma',
      'latitude': 12.0614,
      'longitude': 0.3581,
      'city': 'Fada N\'Gourma',
      'region': 'Est',
      'description': 'Stade régional',
      'isPublic': true,
    },
  ];
}