import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import '../providers/user_provider.dart';
import '../models/terrain.dart';
import '../models/sports_list.dart';
import '../database/supabase_helper.dart';
import '../services/location_service.dart';

class AddTerrainScreen extends StatefulWidget {
  const AddTerrainScreen({super.key});

  @override
  State<AddTerrainScreen> createState() => _AddTerrainScreenState();
}

class _AddTerrainScreenState extends State<AddTerrainScreen> {
  final _formKey = GlobalKey<FormState>();
  final SupabaseHelper _supabaseHelper = SupabaseHelper();
  final ImagePicker _picker = ImagePicker();

  final TextEditingController nameController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController contactController = TextEditingController();

  String? selectedSport;
  String? imagePath;
  Position? selectedPosition;
  bool isLoadingLocation = false;
  bool isPublic = true;
  bool useCurrentLocation = true;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    setState(() => isLoadingLocation = true);

    selectedPosition = await LocationService.getCurrentPosition();

    if (selectedPosition != null) {
      // Récupérer l'adresse automatiquement
      String address = await LocationService.getAddressFromCoordinates(
        selectedPosition!.latitude,
        selectedPosition!.longitude,
      );
      addressController.text = address;
    }

    setState(() => isLoadingLocation = false);
  }

  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );
    if (pickedFile != null) {
      setState(() => imagePath = pickedFile.path);
    }
  }

  Future<void> _saveTerrain() async {
    if (_formKey.currentState!.validate() && selectedSport != null) {
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      if (userProvider.currentUser == null) return;

      // Vérifier la position
      if (selectedPosition == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Veuillez activer la localisation ❌"),
          ),
        );
        return;
      }

      Terrain terrain = Terrain(
        name: nameController.text,
        sport: selectedSport!,
        address: addressController.text,
        latitude: selectedPosition!.latitude,
        longitude: selectedPosition!.longitude,
        description: descriptionController.text.isNotEmpty
            ? descriptionController.text
            : null,
        imagePath: imagePath,
        createdBy: userProvider.currentUser!.id!,
        createdAt: DateTime.now().toIso8601String(),
        isPublic: isPublic,
        contactInfo: contactController.text.isNotEmpty
            ? contactController.text
            : null,
      );

      await _supabaseHelper.insertTerrain(terrain);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Terrain ajouté avec succès ✅")),
      );

      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Veuillez remplir tous les champs obligatoires")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Ajouter un terrain"),
        backgroundColor: Colors.deepOrange,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Photo du terrain
              Center(
                child: GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    width: double.infinity,
                    height: 200,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: imagePath != null
                        ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        File(imagePath!),
                        fit: BoxFit.cover,
                      ),
                    )
                        : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_photo_alternate,
                            size: 50, color: Colors.grey[400]),
                        const SizedBox(height: 8),
                        Text(
                          "Ajouter une photo (optionnel)",
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Nom du terrain
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: "Nom du terrain *",
                  prefixIcon: Icon(Icons.stadium),
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                value!.isEmpty ? "Veuillez entrer le nom" : null,
              ),
              const SizedBox(height: 16),

              // Sport
              DropdownButtonFormField<String>(
                value: selectedSport,
                items: sportsAfrique
                    .map((sport) =>
                    DropdownMenuItem(value: sport, child: Text(sport)))
                    .toList(),
                onChanged: (value) => setState(() => selectedSport = value),
                decoration: const InputDecoration(
                  labelText: "Sport pratiqué *",
                  prefixIcon: Icon(Icons.sports),
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                value == null ? "Veuillez sélectionner un sport" : null,
              ),
              const SizedBox(height: 16),

              // Adresse
              TextFormField(
                controller: addressController,
                decoration: InputDecoration(
                  labelText: "Adresse *",
                  prefixIcon: const Icon(Icons.location_on),
                  border: const OutlineInputBorder(),
                  suffixIcon: isLoadingLocation
                      ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : IconButton(
                    icon: const Icon(Icons.my_location),
                    onPressed: _getCurrentLocation,
                    tooltip: "Ma position actuelle",
                  ),
                ),
                maxLines: 2,
                validator: (value) =>
                value!.isEmpty ? "Veuillez entrer l'adresse" : null,
              ),
              const SizedBox(height: 8),

              // Affichage coordonnées
              if (selectedPosition != null)
                Text(
                  "📍 Lat: ${selectedPosition!.latitude.toStringAsFixed(6)}, "
                      "Lon: ${selectedPosition!.longitude.toStringAsFixed(6)}",
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              const SizedBox(height: 16),

              // Description
              TextFormField(
                controller: descriptionController,
                decoration: const InputDecoration(
                  labelText: "Description (optionnel)",
                  prefixIcon: Icon(Icons.description),
                  border: OutlineInputBorder(),
                  helperText: "Décrivez le terrain, les équipements disponibles...",
                ),
                maxLines: 3,
                maxLength: 200,
              ),
              const SizedBox(height: 16),

              // Contact
              TextFormField(
                controller: contactController,
                decoration: const InputDecoration(
                  labelText: "Contact (optionnel)",
                  prefixIcon: Icon(Icons.phone),
                  border: OutlineInputBorder(),
                  helperText: "Numéro de téléphone ou email",
                ),
              ),
              const SizedBox(height: 16),

              // Type de terrain
              SwitchListTile(
                title: const Text("Terrain public"),
                subtitle: Text(
                  isPublic
                      ? "Accessible à tous"
                      : "Terrain privé (accès restreint)",
                  style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                ),
                value: isPublic,
                activeColor: Colors.deepOrange,
                onChanged: (value) => setState(() => isPublic = value),
              ),
              const SizedBox(height: 24),

              // Bouton enregistrer
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _saveTerrain,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepOrange,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.save),
                  label: const Text(
                    "Enregistrer le terrain",
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Note
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue[700]),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        "Votre position actuelle sera utilisée pour localiser le terrain",
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}