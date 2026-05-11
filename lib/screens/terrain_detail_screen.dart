import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/user_provider.dart';
import '../models/terrain.dart';
import '../models/user.dart';
import '../database/supabase_helper.dart';
import '../services/location_service.dart';

class TerrainDetailScreen extends StatefulWidget {
  final Terrain terrain;
  final Position? userPosition;

  const TerrainDetailScreen({
    super.key,
    required this.terrain,
    this.userPosition,
  });

  @override
  State<TerrainDetailScreen> createState() => _TerrainDetailScreenState();
}

class _TerrainDetailScreenState extends State<TerrainDetailScreen> {
  final SupabaseHelper _dbHelper = SupabaseHelper();
  AppUser? creator;

  @override
  void initState() {
    super.initState();
    _loadCreator();
  }

  Future<void> _loadCreator() async {
    if (widget.terrain.createdBy == null) return;
    final users = await _dbHelper.getUsers();
    final creatorMap = users.firstWhere(
          (u) => u['id'] == widget.terrain.createdBy,
      orElse: () => {},
    );
    if (creatorMap.isNotEmpty) {
      setState(() => creator = AppUser.fromMap(creatorMap));
    }
  }

  /// Retourne le bon ImageProvider selon le chemin (URL ou local)
  ImageProvider? _getImageProvider(String? path) {
    if (path == null) return null;
    if (path.startsWith('http')) return NetworkImage(path);
    final file = File(path);
    if (file.existsSync()) return FileImage(file);
    return null;
  }

  void _openInMaps() async {
    final url =
        'https://www.google.com/maps/search/?api=1&query=${widget.terrain.latitude},${widget.terrain.longitude}';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
  }

  void _callContact() async {
    if (widget.terrain.contactInfo != null) {
      final url = 'tel:${widget.terrain.contactInfo}';
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url));
      }
    }
  }

  Future<void> _deleteTerrain() async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    if (userProvider.currentUser?.id != widget.terrain.createdBy) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Supprimer le terrain"),
        content: const Text("Voulez-vous vraiment supprimer ce terrain ?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Annuler")),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Supprimer"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _dbHelper.deleteTerrain(widget.terrain.id!);
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Terrain supprimé")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final isOwner = userProvider.currentUser?.id == widget.terrain.createdBy;

    double? distance;
    if (widget.userPosition != null) {
      distance = widget.terrain.distanceFrom(
        widget.userPosition!.latitude,
        widget.userPosition!.longitude,
      );
    }

    final terrainImageProvider = _getImageProvider(widget.terrain.imagePath);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            backgroundColor: Colors.deepOrange,
            flexibleSpace: FlexibleSpaceBar(
              background: terrainImageProvider != null
                  ? Image(image: terrainImageProvider, fit: BoxFit.cover)
                  : Container(
                color: Colors.grey[300],
                child: Icon(Icons.stadium,
                    size: 100, color: Colors.grey[500]),
              ),
            ),
            actions: [
              if (isOwner)
                PopupMenuButton(
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(children: [
                        Icon(Icons.delete, color: Colors.red),
                        SizedBox(width: 8),
                        Text("Supprimer"),
                      ]),
                    ),
                  ],
                  onSelected: (value) {
                    if (value == 'delete') _deleteTerrain();
                  },
                ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(widget.terrain.name,
                            style: const TextStyle(
                                fontSize: 24, fontWeight: FontWeight.bold)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.deepOrange[100],
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(widget.terrain.sport,
                            style: const TextStyle(
                                color: Colors.deepOrange,
                                fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (distance != null)
                    Row(children: [
                      const Icon(Icons.directions_walk,
                          size: 20, color: Colors.deepOrange),
                      const SizedBox(width: 8),
                      Text(LocationService.formatDistance(distance),
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.deepOrange)),
                    ]),
                  const SizedBox(height: 16),
                  _buildInfoCard(
                      Icons.location_on, "Adresse", widget.terrain.address),
                  const SizedBox(height: 12),
                  _buildInfoCard(
                    widget.terrain.isPublic ? Icons.public : Icons.lock,
                    "Type",
                    widget.terrain.isPublic ? "Terrain public" : "Terrain privé",
                  ),
                  const SizedBox(height: 12),
                  if (widget.terrain.description != null) ...[
                    const Text("Description",
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(12)),
                      child: Text(widget.terrain.description!,
                          style:
                          const TextStyle(fontSize: 15, height: 1.5)),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (widget.terrain.contactInfo != null) ...[
                    _buildInfoCard(Icons.phone, "Contact",
                        widget.terrain.contactInfo!,
                        onTap: _callContact),
                    const SizedBox(height: 16),
                  ],
                  if (creator != null) ...[
                    const Text("Ajouté par",
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(12)),
                      child: Row(children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundImage:
                          _getImageProvider(creator!.profileImagePath),
                          child: creator!.profileImagePath == null
                              ? const Icon(Icons.person)
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Text("${creator!.firstName} ${creator!.lastName}",
                            style:
                            const TextStyle(fontWeight: FontWeight.w600)),
                      ]),
                    ),
                    const SizedBox(height: 24),
                  ],
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _openInMaps,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepOrange,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.directions),
                      label: const Text("Obtenir l'itinéraire",
                          style: TextStyle(fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(IconData icon, String label, String value,
      {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            Icon(icon, color: Colors.deepOrange),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500)),
                  const SizedBox(height: 4),
                  Text(value,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            if (onTap != null) const Icon(Icons.arrow_forward_ios, size: 16),
          ],
        ),
      ),
    );
  }
}
