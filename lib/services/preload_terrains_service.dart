import '../models/terrain.dart';

class PreloadTerrainsService {
  static List<Terrain> getPreloadedTerrains() {
    return [
      Terrain(
        name: "Stade du 4-Août",
        sport: "Football",
        address: "Avenue de l'Indépendance, Ouagadougou",
        latitude: 12.3686,
        longitude: -1.5275,
        description: "Stade national principal du Burkina Faso.",
        createdBy: null,
        createdAt: DateTime.now().toIso8601String(),
        isPublic: true,
        contactInfo: "+226 25 30 62 73",
      ),
      Terrain(
        name: "Stade Municipal de Ouagadougou",
        sport: "Football",
        address: "Boulevard Kadiogo, Ouagadougou",
        latitude: 12.3714,
        longitude: -1.5197,
        description: "Terrain de football municipal.",
        createdBy: null,
        createdAt: DateTime.now().toIso8601String(),
        isPublic: true,
      ),
      Terrain(
        name: "Stade de Bobo-Dioulasso",
        sport: "Football",
        address: "Avenue de la République, Bobo-Dioulasso",
        latitude: 11.1770,
        longitude: -4.2979,
        description: "Principal stade de Bobo-Dioulasso.",
        createdBy: null,
        createdAt: DateTime.now().toIso8601String(),
        isPublic: true,
      ),
      Terrain(
        name: "Palais des Sports",
        sport: "Basketball",
        address: "Avenue Charles de Gaulle, Ouagadougou",
        latitude: 12.3728,
        longitude: -1.5267,
        description: "Salle couverte multi-sports.",
        createdBy: null,
        createdAt: DateTime.now().toIso8601String(),
        isPublic: true,
      ),
    ];
  }

  static Future<void> preloadTerrainsIfNeeded(dynamic dbHelper) async {
    try {
      final existingTerrains = await dbHelper.getAllTerrains();
      if (existingTerrains.isEmpty) {
        print("Chargement des terrains...");
        final terrains = getPreloadedTerrains();
        for (var terrain in terrains) {
          await dbHelper.insertTerrain(terrain);
        }
        print("${terrains.length} terrains chargés !");
      }
    } catch (e) {
      print("Erreur lors du pré-chargement des terrains: $e");
    }
  }
}