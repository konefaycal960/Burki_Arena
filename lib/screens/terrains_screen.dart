import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/user_provider.dart';
import '../models/terrain.dart';
import '../models/sports_list.dart';
import '../database/supabase_helper.dart';
import '../services/location_service.dart';
import '../services/preload_terrains_service.dart';
import 'add_terrain_screen.dart';
import 'terrain_detail_screen.dart';

class TerrainsScreen extends StatefulWidget {
  const TerrainsScreen({super.key});

  @override
  State<TerrainsScreen> createState() => _TerrainsScreenState();
}

class _TerrainsScreenState extends State<TerrainsScreen> with SingleTickerProviderStateMixin {
  final SupabaseHelper _supabaseHelper = SupabaseHelper();
  List<Terrain> allTerrains = [];
  List<Terrain> filteredTerrains = [];
  Position? userPosition;
  bool isLoading = true;
  String? selectedSport;
  double maxDistance = 50.0; // km

  late TabController _tabController;
  List<String> availableSports = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);

    // Pré-charger les terrains Google Maps si nécessaire
    await PreloadTerrainsService.preloadTerrainsIfNeeded(_supabaseHelper);

    // Obtenir la position
    userPosition = await LocationService.getCurrentPosition();

    // Charger les terrains
    final terrainsMap = await _supabaseHelper.getAllTerrains();
    allTerrains = terrainsMap.map((t) => Terrain.fromMap(t)).toList();

    // Extraire les sports disponibles
    availableSports = allTerrains.map((t) => t.sport).toSet().toList();
    availableSports.sort();

    // Initialiser le TabController
    _tabController = TabController(
      length: availableSports.length + 1, // +1 pour "Tous"
      vsync: this,
    );
    _tabController.addListener(_onTabChanged);

    _filterTerrains();

    setState(() => isLoading = false);
  }

  void _onTabChanged() {
    if (_tabController.index == 0) {
      // Onglet "Tous"
      selectedSport = null;
    } else {
      selectedSport = availableSports[_tabController.index - 1];
    }
    _filterTerrains();
  }

  void _filterTerrains() {
    filteredTerrains = allTerrains.where((terrain) {
      // Filtre par sport si sélectionné
      if (selectedSport != null && terrain.sport != selectedSport) {
        return false;
      }

      // Filtre par distance si position disponible
      if (userPosition != null) {
        double distance = terrain.distanceFrom(
          userPosition!.latitude,
          userPosition!.longitude,
        );
        if (distance > maxDistance) return false;
      }

      return true;
    }).toList();

    // Trier par distance
    if (userPosition != null) {
      filteredTerrains.sort((a, b) {
        double distA = a.distanceFrom(userPosition!.latitude, userPosition!.longitude);
        double distB = b.distanceFrom(userPosition!.latitude, userPosition!.longitude);
        return distA.compareTo(distB);
      });
    }

    setState(() {});
  }

  void _openInMaps(Terrain terrain) async {
    final url = 'https://www.google.com/maps/search/?api=1&query=${terrain.latitude},${terrain.longitude}';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Terrains"),
        backgroundColor: Colors.deepOrange,
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            onPressed: _showFilterDialog,
            tooltip: "Filtrer",
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
        bottom: isLoading ? null : TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: Colors.white,
          tabs: [
            const Tab(text: "Tous"),
            ...availableSports.map((sport) => Tab(
              child: Row(
                children: [
                  _getSportIcon(sport),
                  const SizedBox(width: 8),
                  Text(sport),
                ],
              ),
            )),
          ],
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          // Info localisation
          if (userPosition == null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: Colors.orange[100],
              child: Row(
                children: [
                  const Icon(Icons.location_off, color: Colors.orange, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "Activez la localisation pour voir les distances",
                      style: TextStyle(color: Colors.orange[900], fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),

          // Compteur
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(Icons.stadium, color: Colors.deepOrange, size: 20),
                const SizedBox(width: 8),
                Text(
                  "${filteredTerrains.length} terrain(s)",
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (maxDistance < 50)
                  Chip(
                    avatar: const Icon(Icons.explore, size: 16),
                    label: Text("< ${maxDistance.toInt()} km"),
                    deleteIcon: const Icon(Icons.close, size: 16),
                    onDeleted: () {
                      setState(() => maxDistance = 50);
                      _filterTerrains();
                    },
                  ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Liste des terrains
          Expanded(
            child: filteredTerrains.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: filteredTerrains.length,
              itemBuilder: (context, index) {
                final terrain = filteredTerrains[index];
                double? distance;
                if (userPosition != null) {
                  distance = terrain.distanceFrom(
                    userPosition!.latitude,
                    userPosition!.longitude,
                  );
                }

                return Card(
                  elevation: 2,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TerrainDetailScreen(
                            terrain: terrain,
                            userPosition: userPosition,
                          ),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          // Image/Icône
                          Container(
                            width: 70,
                            height: 70,
                            decoration: BoxDecoration(
                              color: Colors.deepOrange[50],
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: terrain.imagePath != null
                                ? ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.file(
                                File(terrain.imagePath!),
                                fit: BoxFit.cover,
                              ),
                            )
                                : Icon(Icons.stadium,
                                size: 35,
                                color: Colors.deepOrange[300]),
                          ),
                          const SizedBox(width: 12),

                          // Infos
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  terrain.name,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    _getSportIcon(terrain.sport),
                                    const SizedBox(width: 4),
                                    Text(
                                      terrain.sport,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey[700],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(Icons.location_on,
                                        size: 14, color: Colors.grey[600]),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        terrain.address,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[600],
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                if (distance != null) ...[
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(Icons.directions_walk,
                                          size: 14, color: Colors.deepOrange),
                                      const SizedBox(width: 4),
                                      Text(
                                        LocationService.formatDistance(distance),
                                        style: const TextStyle(
                                          color: Colors.deepOrange,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),

                          // Bouton directions
                          IconButton(
                            icon: const Icon(Icons.directions,
                                color: Colors.deepOrange),
                            onPressed: () => _openInMaps(terrain),
                            tooltip: "Itinéraire",
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddTerrainScreen()),
          );
          _loadData();
        },
        backgroundColor: Colors.deepOrange,
        icon: const Icon(Icons.add_location_alt),
        label: const Text("Ajouter"),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.stadium_outlined, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              "Aucun terrain trouvé",
              style: TextStyle(fontSize: 18, color: Colors.grey[600], fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              selectedSport != null
                  ? "Aucun terrain de $selectedSport dans ce rayon"
                  : "Élargissez la zone de recherche",
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  maxDistance = 100;
                });
                _filterTerrains();
              },
              icon: const Icon(Icons.explore),
              label: const Text("Élargir à 100 km"),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange),
            ),
          ],
        ),
      ),
    );
  }

  Icon _getSportIcon(String sport) {
    switch (sport) {
      case 'Football':
        return const Icon(Icons.sports_soccer, size: 18, color: Colors.deepOrange);
      case 'Basketball':
        return const Icon(Icons.sports_basketball, size: 18, color: Colors.deepOrange);
      case 'Volleyball':
        return const Icon(Icons.sports_volleyball, size: 18, color: Colors.deepOrange);
      case 'Tennis':
        return const Icon(Icons.sports_tennis, size: 18, color: Colors.deepOrange);
      case 'Handball':
        return const Icon(Icons.sports_handball, size: 18, color: Colors.deepOrange);
      default:
        return const Icon(Icons.sports, size: 18, color: Colors.deepOrange);
    }
  }

  void _showFilterDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.tune, color: Colors.deepOrange),
                  const SizedBox(width: 12),
                  const Text(
                    "Filtrer les terrains",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text("Distance maximale", style: TextStyle(fontWeight: FontWeight.w600)),
              Slider(
                value: maxDistance,
                min: 1,
                max: 100,
                divisions: 99,
                label: "${maxDistance.toInt()} km",
                activeColor: Colors.deepOrange,
                onChanged: (value) {
                  setModalState(() => maxDistance = value);
                },
              ),
              Text("Rayon: ${maxDistance.toInt()} km", style: TextStyle(color: Colors.grey[600])),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _filterTerrains();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepOrange,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text("Appliquer", style: TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}